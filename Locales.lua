-- AhjCharacterPanel localization.
-- Built from scratch for the rewritten addon; English is the base locale,
-- other locales override individual keys and fall back to English.

local locale = GetLocale() or "enUS";

-- User-facing strings.
local L = {
	NoEnchant = "No Enchant",
	-- Stat panel categories
	CS_Cat_General = "General",
	CS_Cat_Attributes = "Attributes",
	CS_Cat_Offense = "Offense",
	CS_Cat_Enhancements = "Enhancements",
	CS_Cat_Defense = "Defense",
	CS_Cat_Ratings = "Ratings",
	CS_Cat_Honor = "Honor",
	-- Stat panel entries
	CS_AvgIlvl = "Average Item Level",
	CS_Health = "Health",
	CS_Power = "Power",
	CS_MoveSpeed = "Move Speed",
	CS_AvgDurability = "Avg Durability",
	CS_RepairCost = "Repair Cost",
	CS_AttackPower = "Attack Power",
	CS_WeaponDps = "Weapon DPS",
	CS_SpellPower = "Spell Power",
	CS_ManaRegen = "Mana Regen",
	CS_GlobalCooldown = "Global Cooldown",
	CS_RuneRegen = "Rune Regen",
	CS_Rating_Crit = "Crit Rating",
	CS_Rating_Haste = "Haste Rating",
	CS_Rating_Versatility = "Versatility Rating",
	CS_Rating_Mastery = "Mastery Rating",
	CS_Rating_Lifesteal = "Leech Rating",
	CS_Rating_Avoidance = "Avoidance Rating",
	CS_Rating_Speed = "Speed Rating",
	CS_Rating_Dodge = "Dodge Rating",
	CS_Rating_Parry = "Parry Rating",
	CS_RatingBonus = "Rating bonus",
	CS_HonorProgress = "Honor Progress",
	CS_HonorLevel = "Honor Level",
	CS_EditStats = "Edit",
	CS_StatsCustomize = "Customize Stats",
	CS_Done = "Done",
	HASTE_ABBR = "Haste",
	MASTERY_ABBR = "Mastery",
	VERSATILITY_ABBR = "Versatility",
	LIFESTEAL_ABBR = "Leech",
	AVOIDANCE_ABBR = "Avoidance",
	DODGE_ABBR = "Dodge",
	PARRY_ABBR = "Parry",
	BLOCK_ABBR = "Block",
	SPEED_ABBR = "Speed",
};

-- Overrides per locale.
local overrides = {
	zhCN = {
		NoEnchant = "无附魔",
		CS_Cat_General = "常规",
		CS_Cat_Attributes = "属性",
		CS_Cat_Offense = "攻击",
		CS_Cat_Enhancements = "增强",
		CS_Cat_Defense = "防御",
		CS_Cat_Ratings = "评级",
		CS_Cat_Honor = "荣誉",
		CS_AvgIlvl = "平均装等",
		CS_Health = "生命值",
		CS_Power = "资源",
		CS_MoveSpeed = "移动速度",
		CS_AvgDurability = "平均耐久",
		CS_RepairCost = "修理费用",
		CS_AttackPower = "攻击强度",
		CS_WeaponDps = "武器DPS",
		CS_SpellPower = "法术强度",
		CS_ManaRegen = "法力回复",
		CS_GlobalCooldown = "公共冷却",
		CS_RuneRegen = "符文回复",
		CS_Rating_Crit = "暴击评级",
		CS_Rating_Haste = "急速评级",
		CS_Rating_Versatility = "全能评级",
		CS_Rating_Mastery = "精通评级",
		CS_Rating_Lifesteal = "吸血评级",
		CS_Rating_Avoidance = "闪避评级",
		CS_Rating_Speed = "速度评级",
		CS_Rating_Dodge = "躲闪评级",
		CS_Rating_Parry = "招架评级",
		CS_RatingBonus = "评级加成",
		CS_HonorProgress = "荣誉进度",
		CS_HonorLevel = "荣誉等级",
		CS_EditStats = "编辑",
		CS_StatsCustomize = "自定义统计",
		CS_Done = "完成",
		HASTE_ABBR = "急速",
		MASTERY_ABBR = "精通",
		VERSATILITY_ABBR = "全能",
		LIFESTEAL_ABBR = "吸血",
		AVOIDANCE_ABBR = "闪避",
		DODGE_ABBR = "躲闪",
		PARRY_ABBR = "招架",
		BLOCK_ABBR = "格挡",
		SPEED_ABBR = "速度",
	},
	zhTW = {
		NoEnchant = "未附魔",
		CS_Cat_General = "一般",
		CS_Cat_Attributes = "屬性",
		CS_Cat_Offense = "攻擊",
		CS_Cat_Enhancements = "增強",
		CS_Cat_Defense = "防禦",
		CS_Cat_Ratings = "評級",
		CS_Cat_Honor = "榮譽",
		CS_AvgIlvl = "平均裝等",
		CS_Health = "生命值",
		CS_Power = "資源",
		CS_MoveSpeed = "移動速度",
		CS_AvgDurability = "平均耐久",
		CS_RepairCost = "修理費用",
		CS_AttackPower = "攻擊強度",
		CS_WeaponDps = "武器DPS",
		CS_SpellPower = "法術強度",
		CS_ManaRegen = "法力回復",
		CS_GlobalCooldown = "公共冷卻",
		CS_RuneRegen = "符文回復",
		CS_Rating_Crit = "致命一擊評級",
		CS_Rating_Haste = "加速評級",
		CS_Rating_Versatility = "臨機應變評級",
		CS_Rating_Mastery = "精通評級",
		CS_Rating_Lifesteal = "汲取評級",
		CS_Rating_Avoidance = "閃避評級",
		CS_Rating_Speed = "速度評級",
		CS_Rating_Dodge = "閃躲評級",
		CS_Rating_Parry = "招架評級",
		CS_RatingBonus = "評級加成",
		CS_HonorProgress = "榮譽進度",
		CS_HonorLevel = "榮譽等級",
		CS_EditStats = "編輯",
		CS_StatsCustomize = "自訂統計",
		CS_Done = "完成",
		HASTE_ABBR = "加速",
		MASTERY_ABBR = "精通",
		VERSATILITY_ABBR = "臨機應變",
		LIFESTEAL_ABBR = "汲取",
		AVOIDANCE_ABBR = "閃避",
		DODGE_ABBR = "閃躲",
		PARRY_ABBR = "招架",
		BLOCK_ABBR = "格擋",
		SPEED_ABBR = "速度",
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

-- Money formatting. The global GetCoinTextureString was removed in 12.x and
-- replaced by C_CurrencyInfo.GetCoinTextureString; falling back to tostring()
-- would show the raw copper value (e.g. "11382138") instead of coin icons.
function AHJ_CoinString(amount)
	if issecretvalue and issecretvalue(amount) then return "--"; end
	local formatter = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString;
	if formatter then
		local ok, text = pcall(formatter, amount);
		if ok and text then return text; end
	end
	if GetCoinText then
		local ok, text = pcall(GetCoinText, amount, " ");
		if ok and text then return text; end
	end
	return tostring(amount);
end
