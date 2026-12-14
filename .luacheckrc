std = "lua51"
max_line_length = false
ignore = {
    "432/self", -- script handlers take their own self
    "542",      -- empty branches mark cases that are skipped on purpose
}

globals = {
    "ForeverCharacterDataExporterDB",
    "SLASH_FOREVERCHARACTERDATAEXPORTER1",
    "SLASH_FOREVERCHARACTERDATAEXPORTER2",
    "SlashCmdList",
}

-- WoW API the addon reads. Add new ones here as the code starts using them.
read_globals = {
    "C_AddOns", "C_ClassTalents", "C_Container", "C_Item", "C_QuestLog", "C_SkillInfo", "C_Spell",
    "C_Timer", "C_TooltipInfo", "C_TradeSkillUI", "C_Traits", "C_UnitAuras",
    "CollapseQuestHeader", "ExpandQuestHeader", "GetQuestsCompleted", "GetTime", "GetWeaponEnchantInfo",
    "CreateFrame", "DEFAULT_CHAT_FRAME", "Enum", "GameFontHighlight",
    "PanelTemplates_SetNumTabs", "PanelTemplates_SetTab", "PlaySound", "SOUNDKIT",
    "UIParent", "UISpecialFrames", "date", "strlenutf8", "tinsert",
    "GetBlockChance", "GetBuildInfo", "GetCritChance", "GetDodgeChance", "GetExpertise",
    "GetGuildInfo", "GetHitModifier", "GetInventoryItemCount", "GetInventoryItemLink",
    "GetManaRegen", "GetMeleeHaste", "GetMoney", "GetNormalizedRealmName", "GetParryChance",
    "GetRangedCritChance", "GetRealmName", "GetRealZoneText",
    "GetSpellBonusDamage", "GetSpellBonusHealing", "GetSpellCritChance", "GetSpellHitModifier",
    "GetSubZoneText", "GetXPExhaustion", "IsMacClient",
    "UnitArmor", "UnitAttackPower", "UnitAttackSpeed", "UnitClass",
    "UnitDamage", "UnitDefenseSkill", "UnitFactionGroup", "UnitHealthMax", "UnitLevel", "UnitName",
    "UnitPowerMax", "UnitPowerType", "UnitRace", "UnitRangedAttackPower", "UnitRangedDamage",
    "UnitResistance", "UnitStat", "UnitXP", "UnitXPMax",
}
