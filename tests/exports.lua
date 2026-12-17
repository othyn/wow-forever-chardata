-- Runs the character header, gear durability and the mail, auction, market,
-- group, reputation, spellbook and addon exports against a stubbed WoW API and
-- checks the export text. Usage: lua tests/exports.lua (from the repo root).
local repo = arg[1] or "."
local handlers = {}
function CreateFrame()
    local f = {}
    function f:RegisterEvent(e) handlers[e] = f end
    function f:SetScript(_, fn) f.fn = fn end
    return f
end
local function Fire(event, ...) handlers[event].fn(handlers[event], event, ...) end
local ADDONS = {
    { "Questie", "|cFFFFFFFFQuestie|r v12.20.0", true, nil, "12.20.0", "Aero" },
    { "Yield", "Yield", false, "DISABLED" },
    { "OldThing", "Old Thing", false, "INTERFACE_VERSION", "1.0" },
}
ADDON_DISABLED = "Disabled"
C_AddOns = {
    GetNumAddOns = function() return #ADDONS end,
    GetAddOnInfo = function(i) local a = ADDONS[i] return a[1], a[2], nil, a[3], a[4] end,
    IsAddOnLoaded = function(name) for _, a in ipairs(ADDONS) do if a[1] == name then return a[3] end end end,
    GetAddOnMetadata = function(name, field)
        for _, a in ipairs(ADDONS) do
            if a[1] == name then return field == "Version" and a[5] or field == "Author" and a[6] or nil end
        end
        return "test"
    end,
}
local later = {}
C_Timer = { After = function(delay, fn) if delay < 5 then fn() else later[#later + 1] = fn end end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("CHAT", m) end }
Enum = { PlayerInteractionType = { MailInfo = 17, Auctioneer = 21 }, AuctionStatus = { Active = 0, Sold = 1 }, BagIndex = {},
    SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1, FutureSpell = 2 } }
C_Item = {
    GetItemInfo = function(link) if link:find("2589") then return nil end return "Linen Cloth", nil, 1, 5, nil, "Trade Goods" end,
    GetDetailedItemLevelInfo = function() return 5 end,
    IsEquippableItem = function() return false end,
}
C_TooltipInfo = {}
NOW = 1000000
time = function() return NOW end
date = function() return "2026-12-14 10:30" end
UnitName = function() return "Wobbo" end
GetRealmName = function() return "Realm" end
UnitLevel = function() return 30 end
UnitClass = function() return "Druid" end
UnitRace = function() return "Night Elf" end
UnitFactionGroup = function() return "Alliance" end
UnitGUID = function() return "Player-1-ME" end
ATTACHMENTS_MAX_RECEIVE = 16
GetInboxNumItems = function() return 2, 53 end
GetInboxHeaderInfo = function(i)
    if i == 1 then return nil, nil, "Auction House", "Auction successful: Linen Cloth", 1234, 0, 29.5, nil, false, false end
    return nil, nil, "Alt", "Cloth", 0, 500, 0.25, 2, true, true
end
GetInboxItemLink = function(i, j) if i == 2 and j <= 2 then return ({ "|Hitem:2589::|h[Linen Cloth]|h", "|Hitem:4306::|h[Silk Cloth]|h" })[j] end end
GetInboxItem = function(_, j) return "x", 1, nil, j == 1 and 20 or 1 end
C_AuctionHouse = {
    SendBrowseQuery = function() end,
    SearchForFavorites = function() end,
    GetNumOwnedAuctions = function() return 2 end,
    GetOwnedAuctionInfo = function(i)
        if i == 1 then return { itemKey = { itemID = 4306 }, status = 0, quantity = 5, timeLeftSeconds = 7300, buyoutAmount = 25000 } end
        return { itemKey = { itemID = 4306 }, itemLink = "|Hitem:4306::|h[Silk Cloth]|h", status = 1, quantity = 1, bidAmount = 900 }
    end,
    GetNumBids = function() return 2 end,
    GetBidInfo = function(i)
        return { itemKey = { itemID = 4306 }, timeLeft = i == 1 and 0 or 3, bidAmount = 100, minBid = 120, bidder = i == 1 and "Player-1-ME" or "Player-1-OTHER" }
    end,
}
hooksecurefunc = function(t, name, fn)
    local original = t[name]
    t[name] = function(...) original(...) fn(...) end
end
GetTime = function() return 500 end
GetBindLocation = function() return "Stormwind City" end
GetInventoryItemLink = function(_, slot) if slot == 1 then return "|Hitem:4306::|h[Silk Cloth]|h" end end
GetInventoryItemDurability = function(slot) if slot == 1 then return 30, 40 end end
local chat = { listening = true }
function chat:IsEventRegistered() return self.listening end
function chat:UnregisterEvent() self.listening = false end
function chat:RegisterEvent() self.listening = true end
ChatFrame1 = chat
local asked = 0
RequestTimePlayed = function()
    assert(not chat.listening, "chat muted while /played is asked")
    asked = asked + 1
end
FACTION_STANDING_LABEL4, FACTION_STANDING_LABEL5 = "Neutral", "Friendly"
local FACTIONS = {
    { name = "Alliance", isHeader = true, isCollapsed = true },
    { name = "Stormwind", reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 4200 },
    { name = "Darnassus", reaction = 4, currentReactionThreshold = 0, nextReactionThreshold = 3000, currentStanding = 10, atWarWith = true },
}
local function Shown()
    local rows = {}
    local hidden = false
    for _, f in ipairs(FACTIONS) do
        if f.isHeader then rows[#rows + 1] = f hidden = f.isCollapsed elseif not hidden then rows[#rows + 1] = f end
    end
    return rows
end
C_Reputation = {
    GetNumFactions = function() return #Shown() end,
    GetFactionDataByIndex = function(i) return Shown()[i] end,
    ExpandFactionHeader = function(i) Shown()[i].isCollapsed = false end,
    CollapseFactionHeader = function(i) Shown()[i].isCollapsed = true end,
}
local SPELLS = {
    { name = "Claw", subName = "Rank 1", itemType = 1 }, { name = "Claw", subName = "Rank 3", itemType = 1 },
    { name = "Feline Grace", subName = "Passive", itemType = 1, isPassive = true }, { name = "Pounce", itemType = 2 },
}
C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { name = "Feral Combat", itemIndexOffset = 0, numSpellBookItems = #SPELLS } end,
    GetSpellBookItemInfo = function(i) return SPELLS[i] end,
}

local ns = {}
for _, file in ipairs({ "Core.lua", "Gather.lua", "Mail.lua", "Auctions.lua", "Market.lua", "Group.lua", "Reputation.lua", "Spellbook.lua", "Addons.lua" }) do
    assert(loadfile(repo .. "/" .. file))("test", ns)
end
local function Export(sections)
    return (ns.Compose(sections))
end
local function Expect(text, needle)
    if not text:find(needle, 1, true) then
        error(("expected %q in:\n%s"):format(needle, text), 2)
    end
end

Expect(Export(ns.MailSections()), "(mailbox not recorded yet")
Fire("ADDON_LOADED", "test")
assert(ns.Option("all_mail") == true and ns.Option("all_addons") == false, "defaults")
ForeverCharacterDataExporterDB.options.all_mail = false
assert(ns.Option("all_mail") == false, "a saved choice beats the default")
Fire("PLAYER_LOGIN")
assert(SLASH_FOREVERCHARACTERDATAEXPORTER2 == "/cd", "/cd registered by default")
Expect(Export(ns.AuctionSections()), "(auctions not recorded yet")
Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 17)
Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 17)
Fire("OWNED_AUCTIONS_UPDATED")
Fire("BIDS_UPDATED")
NOW = NOW + 3600 -- an hour later, the times count down

local text, loading = ns.Compose(ns.MailSections())
Expect(text, "2 letters, recorded 2026-12-14 10:30, 51 more waiting on the server")
Expect(text, "- From Auction House: Auction successful: Linen Cloth [29d 11h left, unread, 0g 12s 34c]")
Expect(text, "- From Alt: Cloth [5h 0m left, returned, COD 0g 5s 0c]")
Expect(text, "    Linen Cloth x20 [item 2589]")
assert(loading == 1, "one attachment still loading")

text = Export(ns.AuctionSections())
Expect(text, "- Linen Cloth x5 [Common, 1h 1m left, buyout 2g 50s 0c]")
Expect(text, "sold, money in the mail, bid 0g 9s 0c]")
Expect(text, "[Common, under 30m left, winning, your bid 0g 1s 0c, next bid 0g 1s 20c]")
Expect(text, "[Common, over 12h left, outbid,")

-- Market: closed, a search, then one item and one commodity opened
local opened
local function Frame(shown, fields)
    fields = fields or {}
    function fields.IsVisible() return shown end
    return fields
end
SlashCmdList.FOREVERCHARACTERDATAEXPORTER("bad word") -- prints the help
ns.Window = { Open = function(_, mode) opened = mode end }
local function Slash(msg) SlashCmdList.FOREVERCHARACTERDATAEXPORTER(msg) return opened end
assert(Slash("") == "all", "no auction house yet: /cd opens All")
Expect(Export(ns.MarketSections()), "(no search on screen")
local TIGER = { itemID = 7436, itemLevel = 35, itemSuffix = 5 }
local CLOTH = { itemID = 4306, itemLevel = 0, itemSuffix = 0 }
local results = {}
C_AuctionHouse.GetBrowseResults = function() return results end
C_AuctionHouse.HasFullBrowseResults = function() return false end
C_AuctionHouse.GetItemKeyInfo = function(key)
    return ({ [7436] = { itemName = "Twilight Cape of the Tiger", quality = 2, isEquipment = true },
        [4306] = { itemName = "Silk Cloth", quality = 1 } })[key.itemID]
end
C_AuctionHouse.GetItemKeySampleLink = function(key) return key == TIGER and "|Hitem:7436::|h[Cape]|h" or nil end
C_AuctionHouse.GetItemKeyRequiredLevel = function(key) return key == TIGER and 30 or 0 end
C_TooltipInfo.GetItemKey = function(_, _, suffix)
    return { lines = { { leftText = "Name" }, { leftText = suffix == 5 and "Back" or "Crafting Reagent" },
        { leftText = "Items in this group may vary in stats and appearance. Check the auction's tooltip before buying." } } }
end
C_TooltipInfo.GetHyperlink = function() return { lines = { { leftText = "Name" }, { leftText = "+7 Agility" } } } end
AuctionHouseFrame = Frame(true, { ItemBuyFrame = Frame(false), CommoditiesBuyFrame = Frame(false) })
assert(Slash("") == "all", "open without results: /cd opens All")
results = {
    { itemKey = TIGER, totalQuantity = 2, minPrice = 12000 },
    { itemKey = CLOTH, totalQuantity = 400, minPrice = 150, containsOwnerItem = true },
    { itemKey = { itemID = 99, itemLevel = 0, itemSuffix = 0 }, totalQuantity = 1, minPrice = 0 },
}
ForeverCharacterDataExporterDB.options.rememberTab = true
ForeverCharacterDataExporterDB.lastTab = "gear"
assert(Slash("") == "market", "a search on screen beats the last tab")
assert(Slash("mail") == "mail", "a named tab beats the search")
Expect(Export({ ns.MarketSections()[1] }), "== AUCTION HOUSE SEARCH ==\n3 results") -- no search seen: no search lines
AUCTION_HOUSE_FILTER_STRINGS = { [2] = "Usable Only", [8] = "|cff1eff00Uncommon|r", [9] = "|cff0070ddRare|r" }
AUCTION_HOUSE_DEFAULT_FILTERS = { [2] = false, [8] = true, [9] = true }
local MACES = {}
AuctionCategories = { { name = "Armor", filters = {} },
    { name = "Weapons", filters = {}, subCategories = { { name = "Two-Handed Maces", filters = MACES } } } }
C_AuctionHouse.SendBrowseQuery({ searchString = "", minLevel = 0, maxLevel = 0, filters = { 9, 8 } })
Expect(Export({ ns.MarketSections()[1] }), "Search: (any name)\nFilters: (none)\n3 results")
C_AuctionHouse.SendBrowseQuery({ searchString = "", minLevel = 28, filters = { 8, 9, 2 } })
Expect(Export({ ns.MarketSections()[1] }), "Filters: level 28 and up, Usable Only\n")
C_AuctionHouse.SearchForFavorites({})
Expect(Export({ ns.MarketSections()[1] }), "Search: your favourites\n3 results")
C_AuctionHouse.SendBrowseQuery({ searchString = "tiger", minLevel = 28, maxLevel = 32, filters = { 8 }, itemClassFilters = MACES })
text, loading = ns.Compose({ ns.MarketSections()[1] })
Expect(text, 'Search: "tiger"\nFilters: category Weapons > Two-Handed Maces, level 28 to 32, quality Uncommon\n3 results loaded (more on the server')
Expect(text, "- Twilight Cape of the Tiger [ilvl 35, requires level 30, Uncommon, item 7436, 2 available, from 1g 20s 0c]\n    +7 Agility\n")
Expect(text, "- Silk Cloth [Common, item 4306, 400 available, from 0g 1s 50c, includes yours]\n    Crafting Reagent\n")
Expect(text, "- (loading) [item 99, 1 available]")
assert(loading == 1, "one result still loading")
assert(ns.MarketSections()[2] == ns.GearSections()[1], "gear follows the search")

-- Pawn: scores, an upgrade, and an item it is still waiting for
local pawnItem
PawnIsReady = function() return true end
PawnCanItemHaveStats = function() return true end
PawnGetItemData = function() return pawnItem end
PawnBigUpgradeThreshold = 100
PawnIsItemAnUpgrade = function()
    return { { ScaleName = "cat", PercentUpgrade = 0.214 }, { ScaleName = "new", PercentUpgrade = 100 } }, nil, { bear = true }
end
text, loading = ns.Compose({ ns.MarketSections()[1] })
assert(loading == 2 and not text:find("Pawn:", 1, true), "waiting for Pawn counts as loading")
pawnItem = { Values = { { "cat", 43.12, 43.12, "|cffff0000Feral (Damage)|r" }, { "bear", 0, 30, "Feral (Tank)" },
    { "new", 5, 5, "New" }, { "other", 2, 2, "Other" } } }
text, loading = ns.Compose({ ns.MarketSections()[1] })
Expect(text, "+7 Agility\n    Pawn: Feral (Damage) 43.1 (+21% upgrade), Feral (Tank) 30.0 (your best), New 5.0 (big upgrade), Other 2.0\n- Silk")
assert(loading == 1, "only the unnamed item still loading")

AuctionHouseFrame.ItemBuyFrame = Frame(true, { itemKey = TIGER })
C_AuctionHouse.GetNumItemSearchResults = function() return 1 end
C_AuctionHouse.HasFullItemSearchResults = function() return true end
C_AuctionHouse.GetItemSearchResultInfo = function()
    return { itemLink = "|Hitem:7436::|h[Twilight Cape of the Tiger]|h", quantity = 1, buyoutAmount = 12000, minBid = 9000, timeLeft = 2 }
end
text = Export({ ns.MarketSections()[1] })
Expect(text, "1 listing loaded\n- Twilight Cape of the Tiger x1 [buyout 1g 20s 0c, minimum bid 0g 90s 0c, 2h to 12h left]\n    +7 Agility")

AuctionHouseFrame.ItemBuyFrame = Frame(false)
AuctionHouseFrame.CommoditiesBuyFrame = Frame(true, { BuyDisplay = { GetItemID = function() return 4306 end } })
C_AuctionHouse.GetNumCommoditySearchResults = function() return 2 end
C_AuctionHouse.HasFullCommoditySearchResults = function() return true end
C_AuctionHouse.GetCommoditySearchResultInfo = function(_, i) return { quantity = i * 20, unitPrice = 100 + i } end
text = Export({ ns.MarketSections()[1] })
Expect(text, "2 listings loaded\n- 20 at 0g 1s 1c each\n- 40 at 0g 1s 2c each")

AuctionHouseFrame.IsVisible = function() return false end
assert(Slash("") == "gear", "closed again: /cd opens the last tab")
ForeverCharacterDataExporterDB.options.rememberTab = false
ns.Window = nil

text = Export(ns.AddonSections())
Expect(text, "3 addons, 1 loaded")
Expect(text, "- Old Thing 1.0 [interface version]") -- no ADDON_ string: the reason, reworded
Expect(text, "- Questie v12.20.0 [by Aero, loaded]")
Expect(text, "- Yield [Disabled]")
assert(text:find("Old Thing", 1, true) < text:find("Questie", 1, true), "sorted by title")

local character = { ns.GearSections()[1], ns.GearSections()[4] }
text, loading = ns.Compose(character)
Expect(text, "Home (hearthstone): Stormwind City")
Expect(text, "Played: (asking the server")
assert(loading == 1 and asked == 1, "played asked once and counted as loading")
Fire("TIME_PLAYED_MSG", 90000, 3600)
assert(chat.listening, "chat listens again after the reply")
text, loading = ns.Compose(character)
Expect(text, "Played: 1d 1h total, 1h 0m this level")
Expect(text, "Head: Linen Cloth [Common, item 4306, durability 30/40]")
Expect(text, "Lowest durability: 75% (Head)")
assert(asked == 1, "played asked once")

text = Export(ns.ReputationSections())
Expect(text, "[Alliance]\n- Stormwind [Friendly, 1200/6000]\n- Darnassus [Neutral, 10/3000, at war]")
assert(FACTIONS[1].isCollapsed, "header collapsed again")

text = Export(ns.SpellSections())
Expect(text, "Feral Combat: Claw rank 3, Feline Grace (passive) | not learned yet: Pounce")

-- Group: solo, then a party of 4 (one offline, one out of range), then a raid
IsInGroup = function() return false end
IsInRaid = function() return false end
text = Export(ns.GroupSections())
Expect(text, "== GROUP ==\n(not in a group)")
Expect(text, "== GROUP GEAR ==\n(none)")

local MEMBERS = {
    player = { "Wobbo", "Shy", role = "HEALER" },
    party1 = { "Anna", "Stone", role = "DAMAGER", guild = "Foo", near = true },
    party2 = { "Borin", "Pike", role = "TANK", offline = true },
    party3 = { "Cass", role = "NONE", dead = true },
}
IsInGroup = function() return true end
GetNumGroupMembers = function() return 4 end
UnitName = function(u) return MEMBERS[u][1], MEMBERS[u][2] end
UnitGUID = function(u) return "Player-" .. MEMBERS[u][1] end
UnitIsUnit = function(a, b) return MEMBERS[a] == MEMBERS[b] end
UnitIsGroupLeader = function(u) return MEMBERS[u][1] == "Wobbo" end
UnitGroupRolesAssigned = function(u) return MEMBERS[u].role end
UnitIsConnected = function(u) return not MEMBERS[u].offline end
UnitIsDeadOrGhost = function(u) return MEMBERS[u].dead end
UnitIsVisible = function(u) return MEMBERS[u].near end
CanInspect = UnitIsVisible
GetGuildInfo = function(u) return MEMBERS[u].guild end
C_Map = {
    GetBestMapForUnit = function(u) return not MEMBERS[u].offline and 47 or nil end,
    GetMapInfo = function() return { name = "Duskwood" } end,
}
C_PartyInfo = { GetLootMethod = function() return 4 end }
Enum.LootMethod = { Freeforall = 0, Needbeforegreed = 4 }
LOOT_NEED_BEFORE_GREED = "Need Before Greed"
C_PaperDollInfo = { GetInspectItemLevel = function() return 28.6 end }
GetInventoryItemLink = function(u, slot) if u ~= "player" and slot == 1 then return "|Hitem:4306::|h[Silk Cloth]|h" end end
local clock, steps, requests, refreshes, shown, combat = 500, {}, {}, 0, true, false
GetTime = function() return clock end
InCombatLockdown = function() return combat end
C_Timer.After = function(_, fn) steps[#steps + 1] = fn end
NotifyInspect = function(u) requests[#requests + 1] = u end
ns.Window = { frame = { IsShown = function() return shown end }, Refresh = function() refreshes = refreshes + 1 end }
local function RunSteps()
    while #steps > 0 do
        clock = clock + 2
        table.remove(steps, 1)()
    end
end

text = Export(ns.GroupSections())
Expect(text, "Party of 4, loot: Need Before Greed")
Expect(text, "- Wobbo - level 30 Night Elf Druid (Alliance) [leader, healer, you, in Duskwood]")
Expect(text, "- Anna Stone - level 30 Night Elf Druid (Alliance) [damage, guild Foo, in Duskwood]")
Expect(text, "- Borin Pike - level 30 Night Elf Druid (Alliance) [tank, offline]")
Expect(text, "- Cass - level 30 Night Elf Druid (Alliance) [dead, in Duskwood]")
Expect(text, "[Anna Stone]\n(inspecting")
Expect(text, "[Borin Pike]\n(not inspected")
Fire("INSPECT_READY", "Player-Cass") -- another addon's inspect: ignored
Fire("INSPECT_READY", "Player-Anna")
RunSteps()
assert(refreshes == 1, "one refresh when the sweep ends")
text = Export(ns.GroupSections())
Expect(text, "[Anna Stone] average item level 28, inspected ")
Expect(text, "- Head: Linen Cloth [Common, item 4306]")
Expect(text, "[Cass]\n(not inspected")
assert(#requests == 1 and requests[1] == "party1" and #steps == 0, "only the member in range, only once")

MEMBERS.party1.near = false -- walked away: the record stays
clock = clock + 200
Expect(Export(ns.GroupSections()), "[Anna Stone] average item level 28")
MEMBERS.party1.near = true
combat = true
Export(ns.GroupSections())
assert(#requests == 1, "no inspecting in combat")
combat = false
MEMBERS.party3.near = true
Export(ns.GroupSections())
assert(#requests == 2, "inspected again once the record is old")
shown = false
RunSteps()
assert(#requests == 2, "closing the window stops the sweep")

IsInRaid = function() return true end
GetNumGroupMembers = function() return 2 end
MEMBERS.raid1, MEMBERS.raid2 = MEMBERS.party1, MEMBERS.player
GetRaidRosterInfo = function(i) return "x", 0, i + 2 end
UnitIsGroupAssistant = function(u) return u == "raid1" end
text = Export(ns.GroupSections())
Expect(text, "Raid of 2")
Expect(text, "(Alliance) [group 3, assistant, damage,")
Expect(text, "- Wobbo - level 30 Night Elf Druid (Alliance) [group 4, leader, healer, you,")
assert(not text:find("[Wobbo", 1, true), "own gear is left to the Gear tab")
print("exports: ok")
