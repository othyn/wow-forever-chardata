-- Runs Mail.lua, Auctions.lua and Addons.lua against a stubbed WoW API and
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
C_Timer = { After = function(_, fn) fn() end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("CHAT", m) end }
Enum = { PlayerInteractionType = { MailInfo = 17, Auctioneer = 21 }, AuctionStatus = { Active = 0, Sold = 1 }, BagIndex = {} }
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

local ns = {}
for _, file in ipairs({ "Core.lua", "Gather.lua", "Mail.lua", "Auctions.lua", "Addons.lua" }) do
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
Fire("PLAYER_LOGIN")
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
print("exports: ok")
