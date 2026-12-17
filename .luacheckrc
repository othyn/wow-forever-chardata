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
    "ATTACHMENTS_MAX_RECEIVE", "AUCTION_HOUSE_DEFAULT_FILTERS", "AUCTION_HOUSE_FILTER_STRINGS", "AuctionCategories", "AuctionHouseFrame", "C_AddOns", "C_AuctionHouse", "C_ClassTalents", "C_Container", "C_Item", "C_QuestLog", "C_Reputation", "C_SkillInfo", "C_Spell", "C_SpellBook",
    "C_Map", "C_PaperDollInfo", "C_PartyInfo", "C_Timer", "C_TooltipInfo", "C_TradeSkillUI", "C_Traits", "C_UnitAuras",
    "CanInspect", "ClearInspectPlayer", "GetNumGroupMembers", "GetRaidRosterInfo", "InCombatLockdown", "InspectFrame",
    "IsInGroup", "IsInRaid", "NotifyInspect", "PlayerSpellsFrame", "UnitGroupRolesAssigned", "UnitIsConnected",
    "UnitIsDeadOrGhost", "UnitIsGroupAssistant", "UnitIsGroupLeader", "UnitIsUnit", "UnitIsVisible",
    "CollapseQuestHeader", "ExpandQuestHeader", "GetQuestsCompleted", "GetTime", "hooksecurefunc", "GetWeaponEnchantInfo",
    "CreateFrame", "CreateSettingsListSectionHeaderInitializer", "Settings", "DEFAULT_CHAT_FRAME", "Enum", "GameFontHighlight",
    "PawnBigUpgradeThreshold", "PawnCanItemHaveStats", "PawnGetItemData", "PawnIsItemAnUpgrade", "PawnIsReady", -- the Pawn addon, if installed
    "PanelTemplates_SetNumTabs", "PanelTemplates_SetTab", "PlaySound", "SOUNDKIT",
    "UIParent", "UISpecialFrames", "date", "strlenutf8", "tinsert",
    "GetBlockChance", "GetBuildInfo", "GetCritChance", "GetDodgeChance", "GetExpertise",
    "CollapseFactionHeader", "ExpandFactionHeader", "GetBindLocation", "GetFactionInfo", "GetInventoryItemDurability",
    "GetNumFactions", "NUM_CHAT_WINDOWS", "RequestTimePlayed", "GetGuildInfo", "GetInboxHeaderInfo", "GetInboxItem", "GetInboxItemLink", "GetInboxNumItems", "GetHitModifier", "GetInventoryItemCount", "GetInventoryItemLink",
    "GetManaRegen", "GetMeleeHaste", "GetMoney", "GetNormalizedRealmName", "GetParryChance",
    "GetRangedCritChance", "GetRealmName", "GetRealZoneText",
    "GetSpellBonusDamage", "GetSpellBonusHealing", "GetSpellCritChance", "GetSpellHitModifier",
    "GetSubZoneText", "GetXPExhaustion", "IsMacClient",
    "UnitArmor", "UnitAttackPower", "UnitAttackSpeed", "UnitClass",
    "UnitDamage", "UnitGUID", "time", "UnitDefenseSkill", "UnitFactionGroup", "UnitHealthMax", "UnitLevel", "UnitName",
    "UnitPowerMax", "UnitPowerType", "UnitRace", "UnitRangedAttackPower", "UnitRangedDamage",
    "UnitResistance", "UnitStat", "UnitXP", "UnitXPMax",
}
