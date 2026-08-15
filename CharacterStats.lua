-- CharacterStats.lua — enhanced character stats list for AhjCharacterPanel.
-- Clean-room implementation: feature reference only (inspired by DCS's feature set);
-- DCS is All Rights Reserved, so no code is copied from it. All data comes from
-- public Blizzard APIs and localized global strings.
--
-- Replaces the default CharacterStatsPane with a scrollable, spec-filtered list:
--   General / Attributes / Offense / Enhancements / Defense / Ratings / Honor
-- No configuration UI: one fixed, sensible layout for every character.

local addonName, addon = ...;

-- luacheck: globals CharacterStatsPane PaperDollFrame_UpdateStats GameFontNormalSmall GameFontHighlightSmall GameFontNormalLarge AbbreviateLargeNumbers GetUnitSpeed UnitHealthMax UnitPowerMax UnitPowerType UnitStat UnitAttackPower UnitRangedAttackPower UnitDamage UnitAttackSpeed UnitSpellDamage UnitArmor GetCritChance GetHaste GetVersatilityBonus GetVersatility GetMasteryEffect GetLifesteal GetAvoidance GetDodgeChance GetParryChance GetBlockChance GetCombatRating GetSpecializationRole GetShapeshiftFormID UnitHonor UnitHonorMax UnitHonorLevel GetRuneCooldown UnitPowerRegen GetCoinTextureString GetInventoryItemDurability C_TooltipInfo GetInventoryItemLink C_PaperDollInfo CR_CRIT_MELEE CR_HASTE_MELEE CR_VERSATILITY_MELEE CR_MASTERY CR_LIFESTEAL CR_AVOIDANCE CR_DODGE CR_PARRY AhjCharacterPanelDB UIPanelButtonTemplate UICheckButtonTemplate UIPanelCloseButton

-- Account-wide stat visibility toggles (shared by every character).
local db = AhjCharacterPanelDB or {};
AhjCharacterPanelDB = db;
db.stats = db.stats or {};

local function StatEnabled(key)
	return db.stats[key] ~= false;
end

local ROW_HEIGHT = 13;
local MAX_ROWS = 48;

-- Localized category names (in AHJ_L via Locales.lua).
-- Entry names: prefer Blizzard global strings, fall back to AHJ_L, then raw key.
local function Label(key)
	return _G[key] or AHJ_L[key] or key;
end

local function Abbr(value)
	if AbbreviateLargeNumbers then
		return AbbreviateLargeNumbers(value);
	end
	return tostring(value);
end

local function Pct(v)
	return string.format("%.2f%%", v or 0);
end

local function Num(v)
	return string.format("%d", v or 0);
end

local function One(v)
	return string.format("%.1f", v or 0);
end

-- Convenience: read a tooltip's repair cost for the whole inventory.
local function InventoryRepairCost()
	local total = 0;
	for i = 1, 17 do
		local link = GetInventoryItemLink("player", i);
		if link then
			local data = C_TooltipInfo.GetInventoryItem("player", i);
			if data and data.repairCost then
				total = total + data.repairCost;
			end
		end
	end
	return total;
end

-- Average durability across equipped items.
local function AverageDurability()
	local sum, count = 0, 0;
	for i = 1, 17 do
		local cur, max = GetInventoryItemDurability(i);
		if cur and max and max > 0 then
			sum = sum + cur / max;
			count = count + 1;
		end
	end
	if count == 0 then return 100; end
	return sum / count * 100;
end

-- Movement speed percentage (base run speed is 7 yds/s).
local function MoveSpeed()
	local speed = GetUnitSpeed("player");
	return speed / 7 * 100;
end

-- Global cooldown estimate from haste (Druid cat form is 1.0s).
local function GlobalCooldown()
	local base = 1.5;
	if UnitClassBase("player") == "DRUID" and GetShapeshiftFormID and GetShapeshiftFormID() == 1 then
		base = 1.0;
	end
	return base / (1 + GetHaste() / 100);
end

-- Off-hand weapon DPS.
local function WeaponDps()
	local min, max = UnitDamage("player");
	local speed = UnitAttackSpeed("player");
	if not min or not max or not speed or speed == 0 then return 0; end
	return (min + max) / 2 / speed;
end

-- Ready runes for Death Knights.
local function ReadyRunes()
	local ready = 0;
	for i = 0, 5 do
		local _, _, isUsable = GetRuneCooldown(i);
		if isUsable then ready = ready + 1; end
	end
	return string.format("%d/6", ready);
end

-- Spec filters.
local function IsTank()
	local spec = GetSpecialization();
	return spec and GetSpecializationRole(spec) == "TANK";
end

local function ClassName()
	return UnitClassBase("player");
end

local function IsDruidCat()
	return ClassName() == "DRUID" and GetShapeshiftFormID and GetShapeshiftFormID() == 1;
end

-- Primary stat id of the current specialization (1=STR 2=AGI 3=INT).
local SPEC_PRIMARY_STAT = {
	-- Plate
	[71] = 1, [72] = 1, [73] = 1,
	[65] = 3, [66] = 1, [70] = 1,
	[250] = 1, [251] = 1, [252] = 1,
	-- Mail
	[253] = 2, [254] = 2, [255] = 2,
	[262] = 3, [263] = 2, [264] = 3,
	[1467] = 3, [1468] = 3, [1473] = 3,
	-- Leather
	[577] = 2, [581] = 2, [1480] = 3,
	[102] = 3, [103] = 2, [104] = 2, [105] = 3,
	[268] = 2, [269] = 2, [270] = 3,
	[259] = 2, [260] = 2, [261] = 2,
	-- Cloth
	[62] = 3, [63] = 3, [64] = 3,
	[256] = 3, [257] = 3, [258] = 3,
	[265] = 3, [266] = 3, [267] = 3,
};

local function primaryStat()
	local spec = GetSpecialization();
	return spec and SPEC_PRIMARY_STAT[spec];
end

--------------------------------------------------------------
-- Stat list definition
--------------------------------------------------------------

-- Each entry: { nameKey, get = fn() -> string|nil, show = fn() -> bool|nil }
local CATEGORIES = {
	{
		nameKey = "CS_Cat_General",
		entries = {
			{ nameKey = "CS_AvgIlvl", get = function() return One(C_PaperDollInfo.GetAverageItemLevel("player")); end },
			{ nameKey = "CS_Health", get = function() return Abbr(UnitHealthMax("player")); end },
			{ nameKey = "CS_Power", get = function()
				local pt = UnitPowerType("player");
				if pt == Enum.PowerType.Mana then
					return Abbr(UnitPowerMax("player", Enum.PowerType.Mana));
				end
				return Abbr(UnitPowerMax("player", pt));
			end },
			{ nameKey = "CS_MoveSpeed", get = function() return string.format("%.0f%%", MoveSpeed()); end },
			{ nameKey = "CS_AvgDurability", get = function() return string.format("%.0f%%", AverageDurability()); end },
			{ nameKey = "CS_RepairCost", get = function() return GetCoinTextureString(InventoryRepairCost()); end },
		},
	},
	{
		nameKey = "CS_Cat_Attributes",
		entries = {
			{ nameKey = "STRENGTH", get = function() return Num(UnitStat("player", 1)); end,
			  show = function() return primaryStat() == 1 or IsTank(); end },
			{ nameKey = "AGILITY", get = function() return Num(UnitStat("player", 2)); end,
			  show = function() return primaryStat() == 2 or IsTank(); end },
			{ nameKey = "INTELLECT", get = function() return Num(UnitStat("player", 3)); end,
			  show = function() return primaryStat() == 3; end },
			{ nameKey = "STAMINA", get = function() return Num(UnitStat("player", 4)); end },
		},
	},
	{
		nameKey = "CS_Cat_Offense",
		entries = {
			{ nameKey = "CS_AttackPower", get = function()
				local ap = UnitAttackPower("player");
				if not ap or ap == 0 then ap = UnitRangedAttackPower("player"); end
				return Num(ap);
			end, show = function() return primaryStat() ~= 3; end },
			{ nameKey = "CS_WeaponDps", get = function() return One(WeaponDps()); end,
			  show = function() return primaryStat() ~= 3; end },
			{ nameKey = "CS_SpellPower", get = function()
				local _, bonus = UnitSpellDamage("player");
				return Num(bonus);
			end, show = function() return primaryStat() == 3 or primaryStat() == 2; end },
			{ nameKey = "CS_ManaRegen", get = function()
				local regen = UnitPowerRegen and UnitPowerRegen("player") or 0;
				return string.format("%.1f/s", regen or 0);
			end, show = function() return primaryStat() == 3; end },
			{ nameKey = "CS_GlobalCooldown", get = function() return string.format("%.2f sec", GlobalCooldown()); end },
			{ nameKey = "CS_RuneRegen", get = ReadyRunes, show = function() return ClassName() == "DEATHKNIGHT"; end },
		},
	},
	{
		nameKey = "CS_Cat_Enhancements",
		entries = {
			{ nameKey = "CRIT_ABBR", get = function() return Pct(GetCritChance()); end },
			{ nameKey = "HASTE_ABBR", get = function() return Pct(GetHaste()); end },
			{ nameKey = "VERSATILITY_ABBR", get = function() return Pct((GetVersatilityBonus and GetVersatilityBonus()) or (GetVersatility and GetVersatility()) or 0); end },
			{ nameKey = "MASTERY_ABBR", get = function() return Pct(GetMasteryEffect()); end },
			{ nameKey = "LIFESTEAL_ABBR", get = function() return Pct(GetLifesteal()); end },
			{ nameKey = "AVOIDANCE_ABBR", get = function() return Pct(GetAvoidance()); end },
		},
	},
	{
		nameKey = "CS_Cat_Defense",
		entries = {
			{ nameKey = "ARMOR", get = function() return Num(UnitArmor("player")); end },
			{ nameKey = "DODGE_ABBR", get = function() return Pct(GetDodgeChance()); end,
			  show = function() return IsTank() or ClassName() == "ROGUE" or ClassName() == "HUNTER"; end },
			{ nameKey = "PARRY_ABBR", get = function() return Pct(GetParryChance()); end,
			  show = function() return IsTank(); end },
			{ nameKey = "BLOCK_ABBR", get = function() return Pct(GetBlockChance()); end,
			  show = function() return C_PaperDollInfo.OffhandHasShield and C_PaperDollInfo.OffhandHasShield(); end },
		},
	},
	{
		nameKey = "CS_Cat_Ratings",
		entries = {
			{ nameKey = "CS_Rating_Crit", get = function() return Num(GetCombatRating(CR_CRIT_MELEE)); end },
			{ nameKey = "CS_Rating_Haste", get = function() return Num(GetCombatRating(CR_HASTE_MELEE)); end },
			{ nameKey = "CS_Rating_Versatility", get = function() return Num(GetCombatRating(CR_VERSATILITY_MELEE)); end },
			{ nameKey = "CS_Rating_Mastery", get = function() return Num(GetCombatRating(CR_MASTERY)); end },
			{ nameKey = "CS_Rating_Lifesteal", get = function() return Num(GetCombatRating(CR_LIFESTEAL)); end },
			{ nameKey = "CS_Rating_Avoidance", get = function() return Num(GetCombatRating(CR_AVOIDANCE)); end },
			{ nameKey = "CS_Rating_Dodge", get = function() return Num(GetCombatRating(CR_DODGE)); end },
			{ nameKey = "CS_Rating_Parry", get = function() return Num(GetCombatRating(CR_PARRY)); end },
		},
	},
	{
		nameKey = "CS_Cat_Honor",
		entries = {
			{ nameKey = "CS_HonorProgress", get = function()
				return string.format("%s / %s", Abbr(UnitHonor("player")), Abbr(UnitHonorMax("player")));
			end, show = function() local lvl = UnitHonorLevel("player"); return lvl and lvl >= 1; end },
			{ nameKey = "CS_HonorLevel", get = function() return Num(UnitHonorLevel("player")); end,
			  show = function() local lvl = UnitHonorLevel("player"); return lvl and lvl >= 1; end },
		},
	},
};

local function primaryStat()
	local spec = GetSpecialization();
	return spec and SPEC_PRIMARY_STAT[spec];
end

--------------------------------------------------------------
-- UI
--------------------------------------------------------------

local scroll, content, rows;
local ready = false;
local ToggleConfig; -- forward declaration (assigned below)

local function MakeRow(parent)
	local row = CreateFrame("Frame", nil, parent);
	row:SetSize(1, ROW_HEIGHT);
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
	row.name:SetPoint("LEFT", row, "LEFT", 6, 0);
	row.value = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
	row.value:SetPoint("RIGHT", row, "RIGHT", -6, 0);
	return row;
end

local function Build()
	local pane = CharacterStatsPane;
	if ready or not pane then return; end
	ready = true;

	-- Hide the default pane but keep it as an anchor.
	pane:HookScript("OnShow", pane.Hide);

	scroll = CreateFrame("ScrollFrame", nil, pane:GetParent());
	scroll:SetPoint("TOPLEFT", pane, "TOPLEFT", -4, 0);
	scroll:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -4, 0);
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local min, max = self:GetVerticalScrollRange();
		local val = self:GetVerticalScroll() - delta * 16;
		self:SetVerticalScroll(math.max(0, math.min(max, val)));
	end);

	content = CreateFrame("Frame", nil, scroll);
	content:SetSize(scroll:GetWidth() or 200, 100);
	scroll:SetScrollChild(content);

	rows = {};
	for i = 1, MAX_ROWS do
		rows[i] = MakeRow(content);
		rows[i]:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -((i - 1) * ROW_HEIGHT));
		rows[i]:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -((i - 1) * ROW_HEIGHT));
		rows[i]:SetHeight(ROW_HEIGHT);
	end

	-- Button that opens the stat visibility picker.
	editButton = CreateFrame("Button", nil, scroll, "UIPanelButtonTemplate");
	editButton:SetSize(60, 20);
	editButton:SetText(AHJ_L.CS_EditStats);
	editButton:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 4);
	editButton:SetScript("OnClick", ToggleConfig);
end

local function Refresh()
	if not ready then return; end

	local line = 0;
	for _, cat in ipairs(CATEGORIES) do
		line = line + 1;
		local row = rows[line];
		row.name:SetFontObject(_G["GameFontNormalLarge"]);
		row.name:SetText(Label(cat.nameKey));
		row.value:SetText("");
		row:Show();

		for _, entry in ipairs(cat.entries) do
			if (not entry.show or entry.show()) and StatEnabled(entry.nameKey) then
				local value = entry.get();
				if value ~= nil then
					line = line + 1;
					local r = rows[line];
					r.name:SetFontObject("GameFontNormalSmall");
					r.name:SetText(Label(entry.nameKey));
					r.value:SetText(value);
					r:Show();
				end
			end
		end
	end

	for i = line + 1, MAX_ROWS do
		rows[i]:Hide();
	end

	-- Fit content height to visible rows; keep width in sync with the scroll viewport.
	content:SetSize(scroll:GetWidth() or content:GetWidth(), line * ROW_HEIGHT);
end

function addon:InitStatsPanel()
	Build();
	Refresh();
end

-- Refresh on spec change and whenever Blizzard rebuilds the stat pane.
hooksecurefunc("PaperDollFrame_UpdateStats", Refresh);

--------------------------------------------------------------
-- Stat visibility customization (account-wide, no per-character data)
--------------------------------------------------------------

local editButton, configWindow;

local function BuildConfigWindow()
	configWindow = CreateFrame("Frame", nil, UIParent);
	configWindow:SetSize(270, 420);
	configWindow:SetPoint("CENTER");
	configWindow:SetFrameStrata("DIALOG");
	configWindow:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32, insets = { left = 8, right = 8, top = 8, bottom = 8 } });
	configWindow:SetMovable(true);
	configWindow:EnableMouse(true);
	configWindow:RegisterForDrag("LeftButton");
	configWindow:SetScript("OnDragStart", configWindow.StartMoving);
	configWindow:SetScript("OnDragStop", configWindow.StopMovingOrSizing);
	configWindow:EnableKeyboard(true);
	configWindow:SetPropagateKeyboardInput(true);
	configWindow:SetScript("OnKeyDown", function(self, key)
		if key == "ESCAPE" then self:Hide(); end
	end);

	local title = configWindow:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge");
	title:SetPoint("TOP", configWindow, "TOP", 0, -10);
	title:SetText(AHJ_L.CS_StatsCustomize);

	local close = CreateFrame("Button", nil, configWindow, "UIPanelCloseButton");
	close:SetPoint("TOPRIGHT", configWindow, "TOPRIGHT", -4, -4);
	close:SetScript("OnClick", function() configWindow:Hide(); end);

	local list = CreateFrame("ScrollFrame", nil, configWindow);
	list:SetPoint("TOPLEFT", configWindow, "TOPLEFT", 12, -34);
	list:SetPoint("BOTTOMRIGHT", configWindow, "BOTTOMRIGHT", -12, 12);
	list:SetScript("OnMouseWheel", function(self, delta)
		local min, max = self:GetVerticalScrollRange();
		self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 16)));
	end);

	local content = CreateFrame("Frame", nil, list);
	list:SetScrollChild(content);

	local y = 0;
	for _, cat in ipairs(CATEGORIES) do
		local heading = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
		heading:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -y);
		heading:SetText(Label(cat.nameKey));
		y = y + 18;

		for _, entry in ipairs(cat.entries) do
			local box = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate");
			box:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -y);
			box:SetSize(22, 22);
			box:SetText(Label(entry.nameKey));
			box:SetWidth(240);
			box:SetChecked(StatEnabled(entry.nameKey));
			box:SetScript("OnClick", function(self)
				db.stats[entry.nameKey] = self:GetChecked() and true or false;
				Refresh();
			end);
			y = y + 22;
		end
	end
	content:SetSize(240, y);
end

ToggleConfig = function()
	if not configWindow then BuildConfigWindow(); end
	configWindow:SetShown(not configWindow:IsShown());
end
