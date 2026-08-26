-- CharacterStats.lua — enhanced character stats list for AhjCharacterPanel.
-- DCS-style: driven by Blizzard's public PAPERDOLL_STATINFO table plus a few
-- custom rows (durability, repair cost, ratings, honor) written against
-- verified 12.1 APIs. Interaction mirrors DCS: a lock button on the sidebar
-- toggles an in-panel edit mode with per-row checkboxes (no separate window),
-- and rows are hidden while stat values would be secret (combat / restricted
-- maps) to avoid "attempt to compare secret value" errors.
-- Clean-room implementation; no DCS source is copied (DCS is All Rights Reserved).

local addonName, addon = ...;

-- luacheck: globals CharacterStatsPane CharacterFrameInsetRight PaperDollSidebarTabs PaperDollFrame UIPanelScrollFrameTemplate PaperDollFrame_UpdateStats PaperDollFrame_SetLabelAndText hooksecurefunc PAPERDOLL_STATINFO PAPERDOLL_STATCATEGORIES GameFontNormal GameFontHighlight GameFontHighlightOutline22 GameFontNormalLarge GameTooltip C_SpecializationInfo GetSpecializationRoleEnum UnitClassBase UnitSex C_PaperDollInfo InCombatLockdown issecretvalue AbbreviateLargeNumbers GetAverageItemLevel GetInventoryItemDurability GetInventoryItemLink C_TooltipInfo GetCoinTextureString GetCombatRating GetCombatRatingBonus GetCritChance GetRangedCritChance GetSpellCritChance GetHaste GetVersatilityBonus GetMasteryEffect GetLifesteal GetAvoidance GetSpeed GetDodgeChance GetParryChance GetBlockChance MAX_SPELL_SCHOOLS UnitHonor UnitHonorMax UnitHonorLevel AhjCharacterPanelDB UIPanelButtonTemplate UICheckButtonTemplate CR_CRIT_MELEE CR_HASTE_MELEE CR_VERSATILITY_DAMAGE_DONE CR_MASTERY CR_LIFESTEAL CR_AVOIDANCE CR_SPEED CR_DODGE CR_PARRY C_Timer C_ChallengeMode print unpack

-- Account-wide stat visibility toggles (shared by every character).
-- Initialized in addon:InitDB() at our own ADDON_LOADED, when SavedVariables
-- are reliably available (binding earlier lets the game overwrite our table).
local db;

function addon:InitDB()
	db = AhjCharacterPanelDB or {};
	AhjCharacterPanelDB = db;
	db.stats = db.stats or {};
end

local function StatEnabled(key)
	if not db then return true; end
	return db.stats[key] ~= false;
end

local function Label(key)
	return _G[key] or AHJ_L[key] or key;
end

local function Abbr(value)
	if AbbreviateLargeNumbers then return AbbreviateLargeNumbers(value); end
	return tostring(value);
end

-- Average-ilvl color thresholds (same scheme as the inspect badge: 335/20).
local function IlvlColor(ilvl)
	if ilvl < 275 then return "fafafa"; end
	if ilvl < 295 then return "1eff00"; end
	if ilvl < 315 then return "0070dd"; end
	if ilvl < 335 then return "a335ee"; end
	return "ff8000";
end

-- Build a ratings entry: value = rating points, tooltip = points + the
-- rating-derived % bonus (labeled explicitly so it isn't mistaken for the
-- total stat, which also includes non-rating sources).
local function RatingEntry(key, ratingConst)
	return {
		key = key, labelKey = key,
		get = function() return tostring(GetCombatRating(ratingConst)); end,
		tooltip = function()
			local r = GetCombatRating(ratingConst);
			local b = GetCombatRatingBonus(ratingConst);
			if issecretvalue(r) or issecretvalue(b) then return nil; end
			return string.format("%s: %d (%s %.2f%%)", Label(key), r, Label("CS_RatingBonus"), b);
		end,
	};
end

--------------------------------------------------------------
-- Sections. Entries are PAPERDOLL_STATINFO statKeys, or custom rows
-- carrying { labelKey, get, numeric?, show? }.
-- Filters: primary / tank / healer / physical / caster / cls / shield / zero.
--------------------------------------------------------------

local SECTIONS = {
	{
		nameKey = "CS_Cat_General",
		stats = {
				{ key = "ITEMLEVEL", big = true, custom = function(row)
				local avg, equipped = GetAverageItemLevel();
				local min = C_PaperDollInfo.GetMinItemLevel();
				equipped = math.max(min or 0, equipped);
				row.Label:SetText("");
				row.Value:SetText(string.format("|cff%s%.2f / %.2f|r", IlvlColor(equipped), equipped, avg));
				row.numericValue = equipped;
				row:Show();
			end },
			{ key = "HEALTH" },
			{ key = "POWER" },
			{ key = "ALTERNATEMANA" },
			{ key = "MOVESPEED" },
			{ key = "CS_AvgDurability", labelKey = "CS_AvgDurability", get = function()
				local sum, count = 0, 0;
				for i = 1, 17 do
					local cur, max = GetInventoryItemDurability(i);
					if cur and max and max > 0 then
						sum = sum + cur / max;
						count = count + 1;
					end
				end
				return count > 0 and string.format("%.0f%%", sum / count * 100) or "--";
			end },
			{ key = "CS_RepairCost", labelKey = "CS_RepairCost", get = function()
				local total = 0;
				for i = 1, 17 do
					local link = GetInventoryItemLink("player", i);
					if link then
						local data = C_TooltipInfo.GetInventoryItem("player", i);
						if data and data.repairCost then total = total + data.repairCost; end
					end
				end
				return (GetCoinTextureString and GetCoinTextureString(total)) or tostring(total);
			end },
		},
	},
	{
		nameKey = "CS_Cat_Attributes",
		stats = {
			{ key = "STRENGTH", primary = 1 },
			{ key = "AGILITY", primary = 2 },
			{ key = "INTELLECT", primary = 3 },
			{ key = "STAMINA" },
			{ key = "ARMOR" },
			{ key = "STAGGER", tank = true, zero = true },
			{ key = "MANAREGEN", healer = true, zero = true },
		},
	},
	{
		nameKey = "CS_Cat_Offense",
		stats = {
			{ key = "ATTACK_DAMAGE", physical = true },
			{ key = "ATTACK_AP", physical = true },
			{ key = "ATTACK_ATTACKSPEED", physical = true },
			{ key = "ENERGY_REGEN", cls = "ROGUE" },
			{ key = "FOCUS_REGEN", cls = "HUNTER" },
			{ key = "RUNE_REGEN", cls = "DEATHKNIGHT" },
			{ key = "SPELLPOWER", caster = true },
		},
	},
	{
		nameKey = "CS_Cat_Enhancements",
		stats = {
			{ key = "CRITCHANCE", zero = true },
			{ key = "HASTE", zero = true },
			{ key = "MASTERY", zero = true },
			{ key = "VERSATILITY", zero = true },
			{ key = "LIFESTEAL", zero = true },
			{ key = "AVOIDANCE", zero = true },
			{ key = "SPEED", zero = true },
			{ key = "DODGE", tank = true, zero = true },
			{ key = "PARRY", tank = true, zero = true },
			{ key = "BLOCK", shield = true, zero = true },
		},
	},
	{
		nameKey = "CS_Cat_Ratings",
		stats = {
			RatingEntry("CS_Rating_Crit", CR_CRIT_MELEE),
			RatingEntry("CS_Rating_Haste", CR_HASTE_MELEE),
			RatingEntry("CS_Rating_Versatility", CR_VERSATILITY_DAMAGE_DONE),
			RatingEntry("CS_Rating_Mastery", CR_MASTERY),
			RatingEntry("CS_Rating_Lifesteal", CR_LIFESTEAL),
			RatingEntry("CS_Rating_Avoidance", CR_AVOIDANCE),
			RatingEntry("CS_Rating_Speed", CR_SPEED),
			RatingEntry("CS_Rating_Dodge", CR_DODGE),
			RatingEntry("CS_Rating_Parry", CR_PARRY),
		},
	},
};

local nameCache = {};

local function SpecInfo()
	local spec = C_SpecializationInfo.GetSpecialization();
	if not spec then return nil, nil; end
	local role = GetSpecializationRoleEnum(spec);
	local pstat = select(6, C_SpecializationInfo.GetSpecializationInfo(spec, false, false, nil, UnitSex("player")));
	return role, pstat;
end

local function ShouldShow(meta)
	local role, pstat = SpecInfo();
	local cls = UnitClassBase("player");
	if meta.primary and pstat ~= meta.primary then return false; end
	if meta.tank and role ~= Enum.LFGRole.Tank then return false; end
	if meta.healer and role ~= Enum.LFGRole.Healer then return false; end
	if meta.physical and pstat == 3 then return false; end
	if meta.caster and pstat ~= 3 then return false; end
	if meta.cls and cls ~= meta.cls then return false; end
	if meta.shield then
		local has = C_PaperDollInfo.OffhandHasShield;
		if not has or not has() then return false; end
	end
	if meta.show and not meta.show() then return false; end
	return true;
end

-- Stat values become secret under combat lockdown / restricted maps; comparing
-- them (numericValue == 0 etc.) would error, so we hide the whole panel then.
local function HasSecrets()
	if InCombatLockdown("player") then return true; end
	for i = 1, 4 do
		local _, effective, pos, neg = UnitStat("player", i);
		if issecretvalue(effective) or issecretvalue(pos) or issecretvalue(neg) then
			return true;
		end
	end
	return false;
end

-- Run a callback in pcall so a rendering error can never disable the calling
-- script (ticker / OnShow / update hook) and permanently wedge the panel.
-- Errors are printed once so the user can paste them back for diagnosis.
local lastError;
local function SafeCall(fn, ...)
	local results = { pcall(fn, ...) };
	if not results[1] then
		if results[2] ~= lastError then
			lastError = results[2];
			print("|cffff2020AhjCharacterPanel error:|r " .. tostring(results[2]));
		end
		return false;
	end
	return true, select(2, unpack(results));
end

--------------------------------------------------------------
-- Two-decimal enhancement stats (mirrors DCS's DCSDecimals approach).
-- We hook Blizzard's PaperDollFrame_Set* so the rows render percentages
-- like 25.30% instead of 26%. Hooking (not overwriting) keeps the paper doll
-- update path untainted: overwriting the globals tainted PaperDollFrame_UpdateStats,
-- which made Blizzard's own setters error on secret values (restricted areas /
-- combat) with "execution tainted by AhjCharacterPanel".
--------------------------------------------------------------

local function DecimalPctHook(funcName, getter, labelKey)
	hooksecurefunc(funcName, function(statFrame, unit)
		if HasSecrets() then return; end
		local ok, value = SafeCall(getter);
		if not ok or type(value) ~= "number" or issecretvalue(value) then return; end
		PaperDollFrame_SetLabelAndText(statFrame, Label(labelKey), string.format("%.2f%%", value), false, value);
	end);
end

-- Crit mirrors Blizzard's paper doll: the displayed crit is the highest of
-- melee / ranged / spell crit, where spell crit is the lowest across spell
-- schools (so every school reaches the shown value).
local function GetMaxCritChance()
	local minSpell = GetSpellCritChance(2);
	for school = 3, MAX_SPELL_SCHOOLS do
		minSpell = math.min(minSpell, GetSpellCritChance(school));
	end
	return math.max(minSpell, GetRangedCritChance(), GetCritChance());
end

DecimalPctHook("PaperDollFrame_SetCritChance", GetMaxCritChance, "CRIT_ABBR");
DecimalPctHook("PaperDollFrame_SetHaste", GetHaste, "HASTE_ABBR");
-- Versatility differs from crit/haste/mastery: GetVersatilityBonus() only
-- returns the non-rating portion (talents/buffs etc.), so the rating-derived
-- bonus must be added explicitly to match the 12.x paper doll formula.
DecimalPctHook("PaperDollFrame_SetVersatility", function()
	return GetCombatRatingBonus(CR_VERSATILITY_DAMAGE_DONE) + GetVersatilityBonus(CR_VERSATILITY_DAMAGE_DONE);
end, "VERSATILITY_ABBR");
DecimalPctHook("PaperDollFrame_SetMastery", GetMasteryEffect, "MASTERY_ABBR");
DecimalPctHook("PaperDollFrame_SetLifesteal", GetLifesteal, "LIFESTEAL_ABBR");
DecimalPctHook("PaperDollFrame_SetAvoidance", GetAvoidance, "AVOIDANCE_ABBR");
DecimalPctHook("PaperDollFrame_SetSpeed", GetSpeed, "SPEED_ABBR");
DecimalPctHook("PaperDollFrame_SetDodge", GetDodgeChance, "DODGE_ABBR");
DecimalPctHook("PaperDollFrame_SetParry", GetParryChance, "PARRY_ABBR");
DecimalPctHook("PaperDollFrame_SetBlock", GetBlockChance, "BLOCK_ABBR");

--------------------------------------------------------------
-- UI
--------------------------------------------------------------

local COLUMN_WIDTH = 191;
local MAX_ROWS = 80;

local scroll, content, rows;
local ready = false;
local editButton;
local configMode = false;
local Refresh; -- forward declaration (assigned below)

local function MakeRow(parent)
	local row = CreateFrame("Frame", nil, parent);
	row:EnableMouse(true);
	row:SetScript("OnEnter", function(self)
		if self.tooltipText then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
			GameTooltip:AddLine(self.tooltipText, 1, 1, 1);
			GameTooltip:Show();
		end
	end);
	row:SetScript("OnLeave", function() GameTooltip:Hide(); end);

	row.Background = row:CreateTexture(nil, "BACKGROUND");
	row.Background:SetAllPoints(row);
	row.Background:SetColorTexture(1, 1, 1, 0.04);
	row.Background:Hide();

	row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate");
	row.check:SetSize(14, 14);
	row.check:SetPoint("LEFT", row, "LEFT", 2, 0);
	row.check:Hide();
	row.check:SetScript("OnClick", function(self)
		db.stats[row.key] = self:GetChecked() and true or false;
		SafeCall(Refresh);
	end);

	row.Label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal");
	row.Label:SetPoint("LEFT", row, "LEFT", 6, 0);
	row.Value = row:CreateFontString(nil, "OVERLAY", "GameFontNormal");
	row.Value:SetPoint("RIGHT", row, "RIGHT", -6, 0);
	return row;
end

local function Build()
	local pane = CharacterStatsPane;
	if ready or not pane then return; end
	ready = true;

	pane:HookScript("OnShow", pane.Hide);

	local host = CharacterFrameInsetRight or pane:GetParent();
	scroll = CreateFrame("ScrollFrame", nil, host, "UIPanelScrollFrameTemplate");
	scroll:ClearAllPoints();
	scroll:SetPoint("TOPLEFT", host, "TOPLEFT", 5, -6);
	scroll:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 3);
	-- Mouse wheel: compute the scroll range from content vs viewport height
	-- (GetVerticalScrollRange returns max=nil in 12.1, so we can't rely on it).
	local function OnWheel(self, delta)
		local contentH = content:GetHeight();
		local viewH = scroll:GetHeight();
		if not contentH or not viewH then return; end
		local max = math.max(0, contentH - viewH);
		if max <= 0 then return; end
		local val = scroll:GetVerticalScroll() - delta * 20;
		scroll:SetVerticalScroll(math.max(0, math.min(max, val)));
	end
	scroll:SetScript("OnMouseWheel", OnWheel);
	scroll:EnableMouse(true);
	scroll:EnableMouseWheel(true);
	scroll:SetFrameLevel(scroll:GetFrameLevel() + 10);
	scroll:HookScript("OnScrollRangeChanged", function(self, xrange, yrange)
		self.ScrollBar:SetShown(yrange and floor(yrange) ~= 0 or false);
	end);

	content = CreateFrame("Frame", nil, scroll);
	content:SetWidth(COLUMN_WIDTH);
	scroll:SetScrollChild(content);

	rows = {};
	for i = 1, MAX_ROWS do
		rows[i] = MakeRow(content);
	end

	-- Edit button on the sidebar (text button; toggles the in-panel edit mode).
	editButton = CreateFrame("Button", nil, PaperDollSidebarTabs or host, "UIPanelButtonTemplate");
	editButton:SetSize(60, 22);
	editButton:SetText(AHJ_L.CS_EditStats);
	editButton:SetPoint("BOTTOMRIGHT", PaperDollSidebarTabs or host, "TOPRIGHT", -10, 4);
	editButton:SetFrameStrata("TOOLTIP");
	editButton:SetScript("OnClick", function()
		configMode = not configMode;
		editButton:SetText(configMode and AHJ_L.CS_Done or AHJ_L.CS_EditStats);
		SafeCall(Refresh);
	end);

	-- Visibility = sidebar tab is the first one (paper doll) AND the paper-doll
	-- pane itself is shown (main CharacterFrame tabs) AND the player isn't in a
	-- Mythic+ challenge AND isn't in combat: during a Mythic+ key or in combat
	-- the stats panel is hidden entirely instead of showing a blank list.
	-- Other instances (raids, normal/heroic dungeons) stay visible out of combat.
	local sidebarActive = 1;
	local inChallenge = false;

	local function Sync()
		local shown = sidebarActive == 1
			and (not PaperDollFrame or PaperDollFrame:IsVisible())
			and not inChallenge
			and not InCombatLockdown();
		scroll:SetShown(shown);
		editButton:SetShown(shown);
	end

	-- Sidebar tabs (Titles / Equipment Manager etc.) switch via this Blizzard hook.
	hooksecurefunc("PaperDollFrame_SetSidebar", function(self, index)
		sidebarActive = index;
		Sync();
	end);

	-- Every time the panel is opened, check whether a Mythic+ challenge is active
	-- and re-render so the rows can never stay blank after leaving one. A delayed
	-- second pass covers frames where Blizzard's layout isn't ready yet.
	local showTimerPending = false;
	if PaperDollFrame then
		PaperDollFrame:HookScript("OnShow", function()
			inChallenge = C_ChallengeMode.IsChallengeModeActive();
			SafeCall(Refresh);
			Sync();
			if not showTimerPending then
				showTimerPending = true;
				C_Timer.After(0.1, function()
					showTimerPending = false;
					if PaperDollFrame:IsShown() then
						inChallenge = C_ChallengeMode.IsChallengeModeActive();
						SafeCall(Refresh);
						Sync();
					end
				end);
			end
		end);
		PaperDollFrame:HookScript("OnHide", Sync);
	end

	-- Mythic+ start/end and combat start/end aren't observable via OnShow (the
	-- panel may stay open across the transition), so listen for the events
	-- instead. No polling.
	local eventFrame = CreateFrame("Frame");
	eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD");
	eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA");
	eventFrame:RegisterEvent("CHALLENGE_MODE_START");
	eventFrame:RegisterEvent("CHALLENGE_MODE_RESET");
	eventFrame:RegisterEvent("CHALLENGE_MODE_COMPLETED");
	eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED");
	eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
	eventFrame:SetScript("OnEvent", function()
		inChallenge = C_ChallengeMode.IsChallengeModeActive();
		Sync();
		-- Leaving a challenge or leaving combat re-enables the panel: re-render
		-- so it shows rows instead of staying blank.
		if not inChallenge and not InCombatLockdown() then SafeCall(Refresh); end
	end);
end

Refresh = function()
	if not ready then return; end

	if HasSecrets() then
		for i = 1, MAX_ROWS do rows[i]:Hide(); end
		content:SetSize(COLUMN_WIDTH, 0);
		return;
	end

	local idx = 0;
	local y = 0;
	for _, section in ipairs(SECTIONS) do
		local numShown = 0;

		-- Category row (section-level visibility toggle in edit mode).
		local sectionKey = section.nameKey;
		local sectionOn = StatEnabled(sectionKey);
		if not configMode and not sectionOn then
			-- Whole section hidden; skip without occupying rows or height.
		else
			idx = idx + 1;
			local catRow = rows[idx];
			catRow:ClearAllPoints();
			catRow:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y);
			catRow:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y);
			catRow:SetHeight(20);
			catRow.Background:SetColorTexture(1, 1, 1, 0.10);
			catRow.Background:Show();
			catRow.Label:SetFontObject(_G["GameFontHighlight"]);
			catRow.Label:ClearAllPoints();
			if configMode then
				catRow.Label:SetPoint("LEFT", catRow.check, "RIGHT", 4, 0);
			else
				catRow.Label:SetPoint("LEFT", catRow, "LEFT", 4, 0);
			end
			catRow.Label:SetText(Label(sectionKey));
			catRow.Value:SetText("");
			catRow.key = sectionKey;
			if configMode then
				catRow.check:Show();
				catRow.check:SetChecked(sectionOn);
				catRow:SetAlpha(sectionOn and 1 or 0.32);
			else
				catRow.check:Hide();
				catRow:SetAlpha(1);
			end
			catRow:Show();
			y = y + 20;

			if configMode or sectionOn then
			for _, meta in ipairs(section.stats) do
			if ShouldShow(meta) then
				local statDef = PAPERDOLL_STATINFO[meta.key];
				if (statDef and statDef.updateFunc) or meta.custom or meta.get then
					idx = idx + 1;
					local row = rows[idx];
					row:ClearAllPoints();
					row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y);
					row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y);
					row.key = meta.key;
					if meta.tooltip then
						local ok, tip = SafeCall(meta.tooltip);
						row.tooltipText = ok and tip or nil;
					else
						row.tooltipText = nil;
					end
					row.Label:SetFontObject(_G["GameFontNormal"]);

					if configMode then
						-- Show every relevant row, dimmed when hidden; label moves right
						-- of the checkbox so text is not covered.
						row:Show();
						if meta.custom then
							meta.custom(row);
						elseif statDef and statDef.updateFunc then
							statDef.updateFunc(row, "player");
						else
							row.Label:SetText(Label(meta.labelKey));
							row.Value:SetText(meta.get());
							row.numericValue = meta.numeric and meta.numeric() or 0;
						end
						row.check:Show();
						row.check:SetChecked(StatEnabled(meta.key));
						row.Label:ClearAllPoints();
						row.Label:SetPoint("LEFT", row.check, "RIGHT", 4, 0);
						row.Background:Hide();
						row:SetAlpha(StatEnabled(meta.key) and sectionOn and 1 or 0.32);
						row:SetHeight(15);
						numShown = numShown + 1;
						y = y + 15;
					else
						if StatEnabled(meta.key) then
							row:Show();
							if meta.custom then
								meta.custom(row);
							elseif statDef and statDef.updateFunc then
								statDef.updateFunc(row, "player");
							else
								row.Label:SetText(Label(meta.labelKey));
								row.Value:SetText(meta.get());
								row.numericValue = meta.numeric and meta.numeric() or 0;
							end
							if row.Label and row.Label:GetText() then
								nameCache[meta.key] = row.Label:GetText();
							end
							if (meta.zero and row.numericValue == 0) or not row:IsShown() then
								row:Hide();
								idx = idx - 1;
							else
								row.check:Hide();
								row.Label:ClearAllPoints();
								row.Label:SetPoint("LEFT", row, "LEFT", 6, 0);
								row:SetAlpha(1);
								if meta.big then
									row.Value:SetFontObject(_G["GameFontHighlightOutline22"]);
									row.Value:ClearAllPoints();
									row.Value:SetPoint("CENTER", row, "CENTER", 0, 0);
									row:SetHeight(22);
									y = y + 22;
								else
									row.Value:SetFontObject(_G["GameFontNormal"]);
									row.Value:ClearAllPoints();
									row.Value:SetPoint("RIGHT", row, "RIGHT", -6, 0);
									row:SetHeight(15);
									row.Background:SetColorTexture(1, 1, 1, 0.04);
									row.Background:SetShown((numShown % 2) == 0);
									y = y + 15;
								end
								numShown = numShown + 1;
							end
						else
							row:Hide();
							idx = idx - 1;
						end
					end
				end
			end
			end
			end

			catRow:SetShown(numShown > 0);
		end
	end

	for i = idx + 1, MAX_ROWS do
		rows[i]:Hide();
	end

	content:SetSize(COLUMN_WIDTH, y);
end

function addon:InitStatsPanel()
	addon:InitDB();
	SafeCall(Build);
	SafeCall(Refresh);
end

-- Refresh on Blizzard's own stat rebuilds and on spec change.
hooksecurefunc("PaperDollFrame_UpdateStats", function() SafeCall(Refresh); end);
