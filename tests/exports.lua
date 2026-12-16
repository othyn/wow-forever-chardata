-- Runs the character header, gear durability and the mail, auction, group,
-- reputation, spellbook and addon exports against a stubbed WoW API and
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
for _, file in ipairs({ "Core.lua", "Gather.lua", "Mail.lua", "Auctions.lua", "Group.lua", "Reputation.lua", "Spellbook.lua", "Addons.lua" }) do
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
