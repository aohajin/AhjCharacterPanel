-- AhjCharacterPanel localization.
-- Built from scratch for the rewritten addon; English is the base locale,
-- other locales override individual keys and fall back to English.

local locale = GetLocale() or "enUS";

-- User-facing strings.
local L = {
	NoEnchant = "No Enchant",
};

-- Overrides per locale.
local overrides = {
	zhCN = {
		NoEnchant = "无附魔",
	},
	zhTW = {
		NoEnchant = "未附魔",
	},
};

for key, value in pairs(overrides[locale] or {}) do
	L[key] = value;
end

-- Enchantment display names -> short labels, per locale.
-- Keyed by the enchantment name as shown in the localized tooltip.
-- Lookup order: current locale -> enUS -> original text (no shortening).
local EnchantNames = {
	enUS = {
		["Minor Speed Increase"] = "Speed",
		["Homebound Speed"] = "Speed + HS Red.",
		["Plainsrunner's Breeze"] = "Speed",
		["Graceful Avoidance"] = "Avoid",
		["Regenerative Leech"] = "Leech",
		["Watcher's Loam"] = "Stam",
		["Rider's Reassurance"] = "Mount Speed",
		["Accelerated Agility"] = "Speed + Agi",
		["Reserve of Int"] = "Mana + Int",
		["Sustained Str"] = "Stam + Str",
		["Waking Stats"] = "Primary Stat",
		["Cavalry's March"] = "Mount Speed",
		["Scout's March"] = "Speed",
		["Defender's March"] = "Stam",
		["Stormrider's Agi"] = "Agi + Speed",
		["Council's Intellect"] = "Int + Mana",
		["Crystalline Radiance"] = "Primary Stat",
		["Oathsworn's Strength"] = "Str + Stam",
		["Chant of Armored Avoidance"] = "Avoid",
		["Chant of Armored Leech"] = "Leech",
		["Chant of Armored Speed"] = "Speed",
		["Chant of Winged Grace"] = "Avoid + FallDmg",
		["Chant of Leeching Fangs"] = "Leech + Recup",
		["Chant of Burrowing Rapidity"] = "Speed + HScd",
		["Cursed Haste"] = "Haste",
		["Cursed Crit"] = "Crit",
		["Cursed Mastery"] = "Mast",
		["Cursed Versatility"] = "Vers",
		["Shadowed Belt Clasp"] = "Stamina",
		["Incandescent Essence"] = "Essence",
		["Acuity of the Ren'dorei"] = "Proc Prim",
		["Arcane Mastery"] = "Proc Mast",
		["Berserker's Rage"] = "Proc Haste",
		["Flames of the Sin'dorei"] = "Dot->AoE",
		["Jan'alai's Precision"] = "Proc Crit",
		["Strength of Halazzi"] = "Bleed",
		["Worldsoul Aegis"] = "Shield->AoE",
		["Worldsoul Tenacity"] = "Proc Vers",
		["Empowered Blessing of Speed"] = "Speed+Vigor",
		["Blessing of Speed"] = "Speed",
		["Empowered Rune of Avoidance"] = "Avoid+MS",
		["Rune of Avoidance"] = "Avoid",
		["Empowered Hex of Leeching"] = "Leech",
		["Hex of Leeching"] = "Leech",
		["Akil'zon's Swiftness"] = "Speed",
		["Flight of the Eagle"] = "Speed",
		["Amirdrassil's Grace"] = "Avoid",
		["Nature's Grace"] = "Avoid",
		["Thalassian Recovery"] = "Leech",
		["Mark of Nalorakk"] = "Str + Stam",
		["Mark of the Magister"] = "Int + Mana",
		["Mark of the Rootwarden"] = "Agi + Speed",
		["Mark of the Worldsoul"] = "Primary Stat",
		["Arcanoweave Spellthread"] = "Int + Mana",
		["Blood Knight's Armor Kit"] = "Agi/Str + Armor",
		["Forest Hunter's Armor Kit"] = "Ag/Str + Stam",
		["Thalassian Scout Armor Kit"] = "Agi/Str",
		["Bright Linen Spellthread"] = "Int",
		["Shaladrassil's Roots"] = "Leech + Stam",
		["Silvermoon's Mending"] = "Leech",
		["Farstrider's Hunt"] = "Speed + Stam",
		["Lynx's Dexterity"] = "Avoid + Stam",
		["Eyes of the Eagle"] = "Crit%+",
		["Nature's Fury"] = "Crit",
		["Nature's Wrath"] = "Crit",
		["Silvermoon's Alacrity"] = "Haste%",
		["Thalassian Haste"] = "Haste",
		["Zul'jin's Mastery"] = "Mast",
		["Amani Mastery"] = "Mast",
		["Silvermoon's Tenacity"] = "Vers",
		["Thalassian Versatility"] = "Vers",
	},
	-- zhCN / zhTW: add localized enchantment names here when needed.
	-- Unknown names are shown verbatim (length-capped) instead of shortened.
	zhCN = {},
	zhTW = {},
};

-- Attribute short names come from the game itself (ITEM_MOD_*_SHORT is localized),
-- so no manual table is required for stat detection.
local StatShorts = {
	[ITEM_MOD_STRENGTH_SHORT] = 1,
	[ITEM_MOD_AGILITY_SHORT] = 2,
	[ITEM_MOD_INTELLECT_SHORT] = 4,
};

AHJ_L = L;
AHJ_ENCHANT_NAMES = EnchantNames;
AHJ_STAT_SHORTS = StatShorts;
