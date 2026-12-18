-- AhjCharacterPanel.lua
-- Community-maintained character & inspect panel overhaul.
-- This file was rewritten from scratch (clean-room): the original BetterCharacterPanel
-- source is intentionally not copied; only gameplay facts (spec/armor/enchant data)
-- and public Blizzard API calls are shared, which are not subject to copyright.
--
-- Features:
--   * item level on each gear slot (colored by item quality)
--   * enchantment label + quality icon per slot, "No Enchant" warning at level cap
--   * gem sockets (filled gems and expected-but-empty sockets)
--   * durability bar (green -> red)
--   * wrong-armor / wrong-primary-stat detection (red X + desaturated icon)
--   * inspect support: same overlays for other players + overall ilvl badge
--   * localized strings (enUS base, zhCN/zhTW overrides)

local addonName, addon = ...;

-- luacheck: globals InspectFrame InspectPaperDollItemsFrame InspectPaperDollFrameMixin InspectPaperDollFrame_SetLevel CharacterFrame C_PaperDollInfo C_TooltipInfo TooltipUtil C_Item C_Map C_SpecializationInfo InspectFrameTab3 GetInspectSpecialization GetSpecialization GetItemInfoInstant GetDetailedItemLevelInfo GetItemQualityColor GetInventoryItemQuality GetInventoryItemDurability GetInventoryItemLink GetExpansionForLevel UnitClassBase UnitIsUnit UnitLevel GetLocale GameFontHighlightOutline GameFontHighlightOutline22 GameFontNormalSmall GameFontHighlightSmall GetMaxLevelForPlayerExpansion GetMaxPlayerLevel IsLevelAtEffectiveMaxLevel GetCoinTextureString

local print = function(...)
	local parts = {};
	for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)); end
	_G.print("|cff6600ccAhjCharacterPanel|r: " .. GetTime() .. " :", table.concat(parts, " "));
end

-- Item info helpers with C_Item fallbacks (kept defensive across patches).
local ItemLevelOf = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo;
local QualityColorOf = (C_Item and C_Item.GetItemQualityColor) or GetItemQualityColor;
local InstantInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfo;
local DurabilityOf = (C_Item and C_Item.GetInventoryItemDurability) or GetInventoryItemDurability;
local SlotQualityOf = (C_Item and C_Item.GetInventoryItemQuality) or GetInventoryItemQuality;

--------------------------------------------------------------
-- Static gameplay data (facts; organized fresh for this addon)
--------------------------------------------------------------

-- Specialization id -> primary stat id (1=STR, 2=AGI, 4=INT).
local SPEC_PRIMARY = {
	-- Plate
	[71] = 1, [72] = 1, [73] = 1,          -- Warrior
	[65] = 4, [66] = 1, [70] = 1,          -- Paladin
	[250] = 1, [251] = 1, [252] = 1,       -- Death Knight
	-- Mail
	[253] = 2, [254] = 2, [255] = 2,       -- Hunter
	[262] = 4, [263] = 2, [264] = 4,       -- Shaman
	[1467] = 4, [1468] = 4, [1473] = 4,    -- Evoker
	-- Leather
	[577] = 2, [581] = 2, [1480] = 4,      -- Demon Hunter
	[102] = 4, [103] = 2, [104] = 2, [105] = 4, -- Druid
	[268] = 2, [269] = 2, [270] = 4,       -- Monk
	[259] = 2, [260] = 2, [261] = 2,       -- Rogue
	-- Cloth
	[62] = 4, [63] = 4, [64] = 4,          -- Mage
	[256] = 4, [257] = 4, [258] = 4,       -- Priest
	[265] = 4, [266] = 4, [267] = 4,       -- Warlock
};

-- Class -> armor subclass id.
local ARMOR_CLASS = {
	WARRIOR = Enum.ItemArmorSubclass.Plate,
	PALADIN = Enum.ItemArmorSubclass.Plate,
	DEATHKNIGHT = Enum.ItemArmorSubclass.Plate,
	HUNTER = Enum.ItemArmorSubclass.Mail,
	SHAMAN = Enum.ItemArmorSubclass.Mail,
	EVOKER = Enum.ItemArmorSubclass.Mail,
	ROGUE = Enum.ItemArmorSubclass.Leather,
	DRUID = Enum.ItemArmorSubclass.Leather,
	MONK = Enum.ItemArmorSubclass.Leather,
	DEMONHUNTER = Enum.ItemArmorSubclass.Leather,
	MAGE = Enum.ItemArmorSubclass.Cloth,
	PRIEST = Enum.ItemArmorSubclass.Cloth,
	WARLOCK = Enum.ItemArmorSubclass.Cloth,
};

-- Expansion level (from GetExpansionForLevel) -> slot rules.
local TIER_CONFIG = {
	[11] = { -- Midnight
		enchantable = { [INVSLOT_MAINHAND] = true, [INVSLOT_HEAD] = true, [INVSLOT_SHOULDER] = true, [INVSLOT_CHEST] = true, [INVSLOT_LEGS] = true, [INVSLOT_FEET] = true, [INVSLOT_FINGER1] = true, [INVSLOT_FINGER2] = true },
		requiredSockets = { [INVSLOT_NECK] = 1, [INVSLOT_FINGER1] = 1, [INVSLOT_FINGER2] = 1 },
	},
	[10] = { -- The War Within
		enchantable = { [INVSLOT_BACK] = true, [INVSLOT_CHEST] = true, [INVSLOT_WRIST] = true, [INVSLOT_LEGS] = true, [INVSLOT_FEET] = true, [INVSLOT_MAINHAND] = true, [INVSLOT_FINGER1] = true, [INVSLOT_FINGER2] = true },
		requiredSockets = { [INVSLOT_NECK] = 2, [INVSLOT_FINGER1] = 2, [INVSLOT_FINGER2] = 2 },
	},
	[9] = { -- Dragonflight
		enchantable = { [INVSLOT_HEAD] = true, [INVSLOT_BACK] = true, [INVSLOT_CHEST] = true, [INVSLOT_WRIST] = true, [INVSLOT_WAIST] = true, [INVSLOT_LEGS] = true, [INVSLOT_FEET] = true, [INVSLOT_MAINHAND] = true, [INVSLOT_FINGER1] = true, [INVSLOT_FINGER2] = true },
		requiredSockets = { [INVSLOT_NECK] = 3 },
	},
};

-- Which slots we validate primary stats for (armor that carries main stats).
local STAT_CHECKED = {
	[INVSLOT_HEAD] = true, [INVSLOT_SHOULDER] = true, [INVSLOT_CHEST] = true,
	[INVSLOT_BACK] = true, [INVSLOT_WRIST] = true, [INVSLOT_HAND] = true,
	[INVSLOT_WAIST] = true, [INVSLOT_LEGS] = true, [INVSLOT_FEET] = true,
	[INVSLOT_MAINHAND] = true, [INVSLOT_OFFHAND] = true,
};

-- Slot -> overlay anchor side.
local SLOT_SIDE = {
	[INVSLOT_HEAD] = "L", [INVSLOT_NECK] = "L", [INVSLOT_SHOULDER] = "L",
	[INVSLOT_BACK] = "L", [INVSLOT_CHEST] = "L", [INVSLOT_WRIST] = "L",
	[INVSLOT_HAND] = "R", [INVSLOT_WAIST] = "R", [INVSLOT_LEGS] = "R",
	[INVSLOT_FEET] = "R", [INVSLOT_FINGER1] = "R", [INVSLOT_FINGER2] = "R",
	[INVSLOT_TRINKET1] = "R", [INVSLOT_TRINKET2] = "R",
	[INVSLOT_MAINHAND] = "C", [INVSLOT_OFFHAND] = "C",
};

local GEM_ROW_CAP = 4;
local ENCHANT_LABEL_CAP = 18;
local COLOR_WRAP_LEN = strlen("|cffffffff|r");

-- Stat word replacements applied inside enchant labels (English base).
local STAT_WORD_LABEL = {
	["Stamina"] = "Stam",
	["Intellect"] = "Int",
	["Agility"] = "Agi",
	["Strength"] = "Str",
	["Mastery"] = "Mast",
	["Versatility"] = "Vers",
	["Critical Strike"] = "Crit",
	["Avoidance"] = "Avoid",
};

-- Word fragments stripped from the front of enchant names.
local ENCHANT_STRIP = {
	["Enchant "] = "",
	["Weapon %- "] = "",
	["Shoulders %- "] = "",
	["Chest %- "] = "",
	["Ring %- "] = "",
	["Boots %- "] = "",
	["Helm %- "] = "",
	["%+"] = "",
};

local ENCHANT_LINE_PATTERN = ENCHANTED_TOOLTIP_LINE:gsub("%%s", "(.*)");
local ATLAS_INLINE = "(.*)%s*|A:(.*):20:20|a";
local COLOR_WRAP = "|cn(.*):(.*)|r";

-- Level-cap check with fallbacks (IsLevelAtEffectiveMaxLevel was removed in 12.1).
local function AtLevelCap(unit)
	local level = UnitLevel(unit);
	if IsLevelAtEffectiveMaxLevel then
		return IsLevelAtEffectiveMaxLevel(level);
	elseif GetMaxLevelForPlayerExpansion then
		return level >= GetMaxLevelForPlayerExpansion();
	end
	return level >= GetMaxPlayerLevel();
end

-- Smooth color ramp helper (used by the durability bar).
local function Ramp(ratio, ...)
	local n = select("#", ...) / 3;
	if ratio <= 0 then local r, g, b = ...; return r, g, b; end
	if ratio >= 1 then local r, g, b = select(n * 3 - 2, ...); return r, g, b; end
	local seg, rel = math.modf(ratio * (n - 1));
	local r1, g1, b1, r2, g2, b2 = select(seg * 3 + 1, ...);
	return r1 + (r2 - r1) * rel, g1 + (g2 - g1) * rel, b1 + (b2 - b1) * rel;
end

local function WearColor(ratio)
	return Ramp(ratio, 1, 0, 0, 1, 1, 0, 0, 1, 0);
end

--------------------------------------------------------------
-- Tooltip parsing
--------------------------------------------------------------

-- Reduce an enchant name to a compact label (locale-aware, capped length).
local function ShortenEnchant(name)
	local table = AHJ_ENCHANT_NAMES[GetLocale()] or AHJ_ENCHANT_NAMES.enUS;
	for full, label in pairs(table) do
		name = string.gsub(name, full, label);
	end
	for word, short in pairs(STAT_WORD_LABEL) do
		name = string.gsub(name, word, short);
	end
	for fragment, replacement in pairs(ENCHANT_STRIP) do
		name = string.gsub(name, fragment, replacement);
	end

	local hasColor = string.find(name, "|c") ~= nil;
	local cap = ENCHANT_LABEL_CAP + (hasColor and COLOR_WRAP_LEN or 0);
	name = string.sub(name, 1, cap);
	return name;
end

-- Returns atlas (string|nil) and short label (string|nil) for a slot's enchant.
local function ReadEnchant(unit, slot)
	local data = C_TooltipInfo.GetInventoryItem(unit, slot);
	if not data then return nil, nil; end
	for _, line in ipairs(data.lines) do
		local left = line.leftText;
		if left then
			local capture = string.match(left, ENCHANT_LINE_PATTERN);
			if capture then
				local wrappedColor, inner = string.match(capture, COLOR_WRAP);
				if wrappedColor then
					return nil, ShortenEnchant(inner);
				end
				local plain, atlas = string.match(capture, ATLAS_INLINE);
				return atlas, ShortenEnchant(plain or capture);
			end
		end
	end
	return nil, nil;
end

-- Collect sockets and primary stat values from the tooltip.
local function GatherSlotInfo(unit, slot)
	local data = C_TooltipInfo.GetInventoryItem(unit, slot);
	local info = { gems = {}, stats = {} };
	if not data then return info; end
	for _, line in ipairs(data.lines) do
		if line.type == 3 then -- socket row
			if line.gemIcon then
				table.insert(info.gems, line.gemIcon);
			else
				table.insert(info.gems, string.format("Interface\\ItemSocketingFrame\\UI-EmptySocket-%s", line.socketType));
			end
		elseif line.type == 0 then -- text row
			local value, stat = string.match(line.leftText or "", "%+(%d+) (.*)");
			if stat and AHJ_STAT_SHORTS[stat] then
				info.stats[AHJ_STAT_SHORTS[stat]] = value;
			end
		end
	end
	return info;
end

--------------------------------------------------------------
-- Overlay frames
--------------------------------------------------------------

local function GemRow(parent, count)
	local icons = {};
	for i = 1, count do
		icons[i] = parent:CreateTexture(nil, "OVERLAY");
		icons[i]:SetSize(14, 14);
	end
	return icons;
end

local function BuildOverlay(slotButton)
	local host = slotButton:GetParent();
	local box = CreateFrame("Frame", nil, host);
	box:SetSize(100, 60);

	box.ilvl = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline");
	box.enchant = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline");
	box.enchant:SetTextColor(0, 1, 0, 1);

	box.repair = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
	box.repair:SetTextColor(1, 0.82, 0, 1);
	box.repair:Hide();

	box.badge = slotButton:CreateTexture(nil, "OVERLAY");
	box.badge:SetPoint("CENTER", slotButton, "CENTER", 0, 0);
	box.badge:SetAtlas("common-icon-redx");
	box.badge:SetSize(18, 18);
	box.badge:Hide();

	box.wear = CreateFrame("StatusBar", nil, slotButton);
	box.wear:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");
	box.wear:SetMinMaxValues(0, 1);
	box.wear:Hide();

	box.gems = GemRow(box, GEM_ROW_CAP);
	return box;
end

local function PlaceGemsLeft(box)
	box.gems[1]:SetPoint("RIGHT", box.ilvl, "LEFT", -3, 1);
	for i = 2, GEM_ROW_CAP do
		box.gems[i]:SetPoint("RIGHT", box.gems[i - 1], "LEFT", -2, 0);
	end
end

local function PlaceGemsRight(box)
	box.gems[1]:SetPoint("LEFT", box.ilvl, "RIGHT", 3, 1);
	for i = 2, GEM_ROW_CAP do
		box.gems[i]:SetPoint("LEFT", box.gems[i - 1], "RIGHT", 2, 0);
	end
end

-- Anchor the overlay box next to its slot button based on SLOT_SIDE.
local function AnchorOverlay(box, slotButton, side)
	if side == "L" then
		box:SetPoint("TOPLEFT", slotButton, "TOPRIGHT");
		box:SetPoint("BOTTOMLEFT", slotButton, "BOTTOMRIGHT");
		box.ilvl:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 10, 2);
		box.enchant:SetPoint("TOPLEFT", box, "TOPLEFT", 10, -7);
		box.repair:SetPoint("TOPLEFT", box.enchant, "BOTTOMLEFT", 0, -2);
		box.wear:SetSize(1.2, 0);
		box.wear:SetOrientation("VERTICAL");
		box.wear:SetPoint("TOPLEFT", slotButton, "TOPLEFT", -6, 0);
		box.wear:SetPoint("BOTTOMLEFT", slotButton, "BOTTOMLEFT", -6, 0);
		PlaceGemsRight(box);
	elseif side == "R" then
		box:SetPoint("TOPRIGHT", slotButton, "TOPLEFT");
		box:SetPoint("BOTTOMRIGHT", slotButton, "BOTTOMLEFT");
		box.ilvl:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -10, 2);
		box.enchant:SetPoint("TOPRIGHT", box, "TOPRIGHT", -10, -7);
		box.repair:SetPoint("TOPRIGHT", box.enchant, "BOTTOMRIGHT", 0, -2);
		box.wear:SetSize(1.2, 0);
		box.wear:SetOrientation("VERTICAL");
		box.wear:SetPoint("TOPRIGHT", slotButton, "TOPRIGHT", 4, 0);
		box.wear:SetPoint("BOTTOMRIGHT", slotButton, "BOTTOMRIGHT", 4, 0);
		PlaceGemsLeft(box);
	else -- center (weapons)
		box:SetPoint("BOTTOMLEFT", slotButton, "BOTTOMLEFT", -100, 0);
		box:SetPoint("TOPRIGHT", slotButton, "TOPRIGHT", 0, -100);
		box.ilvl:SetPoint("BOTTOM", slotButton, "TOP", 0, 7);
		box.repair:SetPoint("TOP", box.ilvl, "BOTTOM", 0, -2);
		box.wear:SetSize(40, 2);
		box.wear:SetOrientation("HORIZONTAL");
		box.wear:SetPoint("BOTTOMLEFT", slotButton, "BOTTOMLEFT", 0, -2);
		box.wear:SetPoint("BOTTOMRIGHT", slotButton, "BOTTOMRIGHT", 0, -2);
		if slotButton:GetID() == INVSLOT_MAINHAND then
			box.enchant:SetPoint("BOTTOMRIGHT", slotButton, "BOTTOMLEFT", -5, 0);
			PlaceGemsLeft(box);
		else
			box.enchant:SetPoint("BOTTOMLEFT", slotButton, "BOTTOMRIGHT", 5, 0);
			PlaceGemsRight(box);
		end
	end
end

--------------------------------------------------------------
-- Rendering
--------------------------------------------------------------

-- Whether a slot may carry an enchant at the unit's current expansion.
local function SlotEnchantable(unit, slot)
	local tier = GetExpansionForLevel(UnitLevel(unit));
	local rules = tier and TIER_CONFIG[tier];
	if rules and rules.enchantable[slot] then
		return true;
	end
	if slot == INVSLOT_OFFHAND then
		local link = GetInventoryItemLink(unit, slot);
		if link then
			local equip = select(4, InstantInfo(link));
			return equip ~= "INVTYPE_HOLDABLE" and equip ~= "INVTYPE_SHIELD";
		end
	end
	return false;
end

-- Whether the equipped item's armor type mismatches the unit's class.
local function isWrongArmor(unit, slot)
	local link = GetInventoryItemLink(unit, slot);
	if not link then return false; end
	local itemClass, itemSub = select(6, InstantInfo(link));
	if itemClass ~= Enum.ItemClass.Armor then return false; end
	if itemSub == Enum.ItemArmorSubclass.Shield or itemSub == Enum.ItemArmorSubclass.Relic
		or itemSub == Enum.ItemArmorSubclass.Cosmetic or itemSub == Enum.ItemArmorSubclass.Generic then
		return false;
	end
	-- UnitClassBase can be a secret value for restricted unit identities.
	local class = UnitClassBase(unit);
	if issecretvalue and issecretvalue(class) then return false; end
	local want = ARMOR_CLASS[class];
	return want ~= nil and itemSub ~= want;
end

-- Primary stat expected for the unit's current specialization.
local function ExpectedStat(unit)
	local specId;
	if UnitIsUnit("player", unit) then
		local spec = C_SpecializationInfo.GetSpecialization();
		specId = spec and C_SpecializationInfo.GetSpecializationInfo(spec);
	elseif C_SpecializationInfo.GetInspectSpecialization then
		specId = C_SpecializationInfo.GetInspectSpecialization(unit);
	elseif GetInspectSpecialization then
		-- Pre-12.1 fallback only.
		specId = GetInspectSpecialization(unit);
	end
	if issecretvalue and issecretvalue(specId) then return nil; end
	return specId and SPEC_PRIMARY[specId];
end

local function RenderSlot(box, button, unit)
	if not box then return; end
	local slot = button:GetID();
	local link = GetInventoryItemLink(unit, slot);

	-- Item level, colored by quality (keep decimal precision).
	local levelText = "";
	if link then
		local ilvl = ItemLevelOf(link);
		if ilvl % 1 == 0 then
			ilvl = string.format("%d", ilvl);
		else
			ilvl = string.format("%.1f", ilvl);
		end
		local quality = SlotQualityOf(unit, slot);
		if quality then
			local hex = select(4, QualityColorOf(quality));
			levelText = "|c" .. hex .. ilvl .. "|r";
		else
			levelText = ilvl;
		end
	end
	box.ilvl:SetText(levelText);

	-- Enchant label + missing-enchant warning.
	local atlas, enchantLabel;
	if link then
		atlas, enchantLabel = ReadEnchant(unit, slot);
	end
	if not enchantLabel then
		local warn = SlotEnchantable(unit, slot) and link and AtLevelCap(unit);
		box.enchant:SetText(warn and ("|cffff0000" .. AHJ_L.NoEnchant .. "|r") or "");
	else
		local icon = atlas and ("|A:" .. atlas .. ":12:12|a") or "";
		if slot == INVSLOT_OFFHAND then
			box.enchant:SetText(icon .. enchantLabel);
		else
			box.enchant:SetText(enchantLabel .. icon);
		end
	end

	-- Gems: filled, or expected-but-empty in red.
	local info = GatherSlotInfo(unit, slot);
	local filled = #info.gems;
	for i = 1, GEM_ROW_CAP do
		local icon = box.gems[i];
		if i <= filled then
			icon:SetTexture(info.gems[i]);
			icon:SetVertexColor(1, 1, 1);
			icon:Show();
		else
			local tier = GetExpansionForLevel(UnitLevel(unit));
			local rules = tier and TIER_CONFIG[tier];
			local need = rules and rules.requiredSockets[slot];
			if need and i <= need then
				icon:SetTexture("Interface\\ItemSocketingFrame\\UI-EmptySocket-Red");
				icon:SetVertexColor(1, 0, 0);
				icon:Show();
			else
				icon:Hide();
			end
		end
	end

	-- Wrong gear detection (armor class / primary stat mismatch).
	local inspecting = not UnitIsUnit("player", unit);
	local skipStat = false;
	if inspecting then
		local here = C_Map.GetBestMapForUnit("player");
		local there = C_Map.GetBestMapForUnit(unit);
		skipStat = here ~= there;
	end

	local ok = true;
	-- Only flag wrong gear when the slot actually has an item (an empty
	-- off-hand under a two-handed weapon must not show the red X).
	if link and STAT_CHECKED[slot] and not skipStat then
		local want = ExpectedStat(unit);
		if want then
			local have = info.stats;
			local matched = false;
			for stat, _ in pairs(have) do
				if stat == want then matched = true; break; end
			end
			ok = matched;
		end
		ok = ok and (not isWrongArmor(unit, slot) or slot == INVSLOT_BACK);
	else
		ok = true;
	end

	if ok then
		box.badge:Hide();
		button.icon:SetDesaturated(false);
	else
		box.badge:Show();
		button.icon:SetDesaturated(true);
	end

	-- Durability bar (player only) + repair cost.
	local current, max = DurabilityOf(slot);
	local ratio = current and (current / max);
	if UnitIsUnit("player", unit) and ratio and ratio < 1 then
		box.wear:SetValue(ratio);
		box.wear:SetStatusBarColor(WearColor(ratio));
		box.wear:Show();
		local data = C_TooltipInfo.GetInventoryItem(unit, slot);
		local cost = data and data.repairCost;
		if cost and cost > 0 then
			box.repair:SetText(AHJ_CoinString(cost));
			box.repair:Show();
		else
			box.repair:Hide();
		end
	else
		box.wear:Hide();
		box.repair:Hide();
	end
end

--------------------------------------------------------------
-- Item data loading (async tooltip data)
--------------------------------------------------------------

local pending = {};

local function RefreshSlot(button, unit)
	if not SLOT_SIDE[button:GetID()] then return; end

	if not button.overlay then
		button.overlay = BuildOverlay(button);
		AnchorOverlay(button.overlay, button, SLOT_SIDE[button:GetID()]);
	end

	local link = GetInventoryItemLink(unit, button:GetID());
	if link then
		local id = InstantInfo(link);
		pending[id] = { button = button, unit = unit };
		C_Item.RequestLoadItemDataByID(id);
	else
		RenderSlot(button.overlay, button, unit);
	end
end

local function RefreshUnit(unit)
	local base = (unit == "player") and "Character" or "Inspect";
	local names = {
		"HeadSlot", "NeckSlot", "ShoulderSlot", "ChestSlot", "WaistSlot", "LegsSlot",
		"FeetSlot", "WristSlot", "HandsSlot", "Finger0Slot", "Finger1Slot",
		"Trinket0Slot", "Trinket1Slot", "BackSlot", "MainHandSlot", "SecondaryHandSlot",
	};
	for _, suffix in ipairs(names) do
		local button = _G[base .. suffix];
		if button then
			RefreshSlot(button, unit);
		end
	end
end

local function FlushPending(id, ok)
	local job = pending[id];
	if job then
		RenderSlot(job.button.overlay, job.button, job.unit);
		pending[id] = nil;
	end
end

--------------------------------------------------------------
-- Inspect panel: overall ilvl badge + talent tab relocation
--------------------------------------------------------------

local BADGE_BASE_ILVL = 335;
local BADGE_STEP = 20;

local function IlvlColor(ilvl)
	if ilvl < BADGE_BASE_ILVL - BADGE_STEP * 3 then return "fafafa"; end
	if ilvl < BADGE_BASE_ILVL - BADGE_STEP * 2 then return "1eff00"; end
	if ilvl < BADGE_BASE_ILVL - BADGE_STEP * 1 then return "0070dd"; end
	if ilvl < BADGE_BASE_ILVL then return "a335ee"; end
	return "ff8000";
end

local function EnsureBadge()
	local host = InspectPaperDollItemsFrame;
	if not host.badgeText then
		host.badgeText = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline22");
		host.badgeText:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, -20);
		host.badgeText:SetPoint("BOTTOMLEFT", host, "TOPRIGHT", -80, -67);
	end
end

local function RenderBadge(unit)
	local ilvl = C_PaperDollInfo.GetInspectItemLevel(unit);
	local color = IlvlColor(ilvl);
	InspectPaperDollItemsFrame.badgeText:SetText(string.format("|cff%s%d|r", color, ilvl));
end

-- Re-anchor the inspect talent button next to the third inspect tab.
local function RelocateTalentButton(button)
	if not button or not InspectFrameTab3 then return; end
	button:ClearAllPoints();
	button:SetPoint("LEFT", InspectFrameTab3, "RIGHT", 3, 0);
	button:SetSize(72, 32);
	button:SetNormalFontObject(GameFontNormalSmall);
	button:SetHighlightFontObject(GameFontHighlightSmall);
	if button.Text then
		button.Text:ClearAllPoints();
		button.Text:SetPoint("CENTER", 0, 2);
	end
end

--------------------------------------------------------------
-- Events & hooks
--------------------------------------------------------------

local watcher = CreateFrame("Frame");
watcher:SetScript("OnEvent", function(self, event, ...)
	if addon[event] then
		addon[event](addon, ...);
	end
end);
watcher:RegisterEvent("ADDON_LOADED");
watcher:RegisterEvent("SOCKET_INFO_UPDATE");
watcher:RegisterEvent("UNIT_INVENTORY_CHANGED");
watcher:RegisterEvent("ITEM_DATA_LOAD_RESULT");
watcher:RegisterEvent("PLAYER_LOGIN");

function addon:PLAYER_LOGIN()
	addon:InitStatsPanel();
end

local function RefreshInspectBadge()
	if not InspectFrame or not InspectFrame.unit then return; end
	EnsureBadge();
	RenderBadge(InspectFrame.unit);
end

local inspectReady = false;
function addon:SetupInspect()
	if inspectReady then return; end
	if not InspectPaperDollItemsFrame then return; end -- InspectUI not loaded yet; retried on ADDON_LOADED
	inspectReady = true;
	RelocateTalentButton(InspectPaperDollItemsFrame.InspectTalents);
	hooksecurefunc("InspectPaperDollItemSlotButton_Update", function(button)
		RefreshSlot(button, InspectFrame.unit);
	end);
	-- 12.1 moved the level refresh into InspectPaperDollFrameMixin:SetLevel;
	-- the old global InspectPaperDollFrame_SetLevel was removed.
	if InspectPaperDollFrameMixin and InspectPaperDollFrameMixin.SetLevel then
		hooksecurefunc(InspectPaperDollFrameMixin, "SetLevel", RefreshInspectBadge);
	elseif type(InspectPaperDollFrame_SetLevel) == "function" then
		hooksecurefunc("InspectPaperDollFrame_SetLevel", RefreshInspectBadge);
	end
end

function addon:ADDON_LOADED(name)
	if name == "AhjCharacterPanel" then
		addon:InitStatsPanel();
	elseif name == "Blizzard_InspectUI" then
		addon:SetupInspect();
	end
end

function addon:SOCKET_INFO_UPDATE()
	if CharacterFrame:IsShown() then
		RefreshUnit("player");
	end
end

function addon:UNIT_INVENTORY_CHANGED(unit)
	if unit == "player" then
		addon:SOCKET_INFO_UPDATE();
	end
end

function addon:ITEM_DATA_LOAD_RESULT(itemId)
	FlushPending(itemId);
end

hooksecurefunc("PaperDollItemSlotButton_Update", function(button)
	RefreshSlot(button, "player");
end);

-- Blizzard UI addons load before third-party addons, so hook directly at file
-- load time instead of waiting for ADDON_LOADED (which we would have missed).
addon:SetupInspect();
