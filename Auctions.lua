local _, ns = ...

-- Your auctions and bids. The client lists them only after the auction
-- house's Auctions or Bids tab has asked the server. An addon asking itself
-- is restricted (C_AuctionHouse.QueryOwnedAuctions can break the auction
-- house), so each list is recorded whenever the game loads it, per character
-- in ForeverCharacterDataExporterDB.auctions.

local Call, Num, Text = ns.Call, ns.Num, ns.Text

local AH = C_AuctionHouse or {} -- missing: every list reads as empty
local SOLD = Enum.AuctionStatus and Enum.AuctionStatus.Sold or 1

-- Enum.AuctionHouseTimeLeftBand: Short, Medium, Long, VeryLong.
local BANDS = { [0] = "under 30m left", "30m to 2h left", "2h to 12h left", "over 12h left" }
ns.TIME_LEFT = BANDS

local function Store()
    local all = ns.Saved("auctions")
    if not all then
        return nil
    end
    local key = ns.CharacterKey()
    all[key] = all[key] or {}
    return all[key]
end

-- The item link, or for a commodity (which has none) an item string from
-- its item key.
local function Link(info)
    local itemID = type(info.itemKey) == "table" and Num(info.itemKey.itemID)
    return Text(info.itemLink) or (itemID and ("item:" .. itemID))
end

-- Reads count() entries with get(i) into a list of read(info, now) rows.
local function Snapshot(count, get, read)
    local now, list = Num(Call(time)) or 0, {}
    for i = 1, Num(Call(count)) or 0 do
        local info = Call(get, i)
        local link = type(info) == "table" and Link(info)
        if link then
            local row = read(info, now)
            row.link = link
            list[#list + 1] = row
        end
    end
    return { at = Text(Call(date, "%Y-%m-%d %H:%M")), list = list }
end

local function RecordOwned()
    local store = Store()
    if not store then
        return
    end
    store.owned = Snapshot(AH.GetNumOwnedAuctions, AH.GetOwnedAuctionInfo, function(info, now)
        local seconds = Num(info.timeLeftSeconds)
        return {
            quantity = Num(info.quantity) or 1,
            sold = Num(info.status) == SOLD,
            expires = seconds and now + seconds,
            band = Num(info.timeLeft),
            bid = Num(info.bidAmount),
            buyout = Num(info.buyoutAmount),
        }
    end)
end

local function RecordBids()
    local store = Store()
    if not store then
        return
    end
    local me = Text(Call(UnitGUID, "player"))
    store.bids = Snapshot(AH.GetNumBids, AH.GetBidInfo, function(info)
        local bidder = Text(info.bidder)
        return {
            band = Num(info.timeLeft),
            bid = Num(info.bidAmount),
            minBid = Num(info.minBid),
            buyout = Num(info.buyoutAmount),
            winning = bidder and bidder == me,
            outbid = bidder and bidder ~= me,
        }
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("OWNED_AUCTIONS_UPDATED")
events:RegisterEvent("BIDS_UPDATED")
events:SetScript("OnEvent", function(_, event)
    if event == "OWNED_AUCTIONS_UPDATED" then
        RecordOwned()
    else
        RecordBids()
    end
end)

------------------------------------------------------------------------
-- The export
------------------------------------------------------------------------

-- A section listing one recorded list. what: "auctions" or "bids";
-- tab: the auction house tab that loads it; Facts(row, now) describes a row.
-- The section returns how many items are still loading.
local function Listing(what, tab, Facts)
    return function(out)
        local store = Store() or {}
        local record = store[what == "auctions" and "owned" or what]
        if type(record) ~= "table" or type(record.list) ~= "table" then
            out[#out + 1] = ("(%s not recorded yet - open the auction house's %s tab once, then Refresh)"):format(what, tab)
            return 0
        end
        local now, loading = Num(Call(time)) or 0, 0
        out[#out + 1] = ("%d %s, recorded %s"):format(#record.list, what, record.at or "?")
        for _, row in ipairs(record.list) do
            local name, facts = ns.DescribeItem(row.link)
            if not name then
                loading = loading + 1
            end
            for _, fact in ipairs(Facts(row, now)) do
                facts[#facts + 1] = fact
            end
            out[#out + 1] = ("- %s%s [%s]"):format(name or ns.LinkName(row.link),
                (row.quantity or 1) > 1 and (" x" .. row.quantity) or "", table.concat(facts, ", "))
        end
        return loading
    end
end

local function TimeLeft(row, now)
    if row.expires then
        return row.expires > now and (ns.Duration(row.expires - now) .. " left") or "expired"
    end
    return BANDS[row.band]
end

-- first and second (either may be nil), then "label amount" for each amount
-- over zero.
local function Facts(row, first, second, amounts)
    local out = { first }
    out[#out + 1] = second
    for _, field in ipairs(amounts) do
        local amount = row[field[1]]
        if amount and amount > 0 then
            out[#out + 1] = field[2] .. " " .. ns.Money(amount)
        end
    end
    return out
end

local OWNED = Listing("auctions", "Auctions", function(row, now)
    return Facts(row, row.sold and "sold, money in the mail" or TimeLeft(row, now), nil,
        { { "bid", "bid" }, { "buyout", "buyout" } })
end)

local BIDS = Listing("bids", "Bids", function(row, now)
    return Facts(row, TimeLeft(row, now), row.winning and "winning" or row.outbid and "outbid" or nil,
        { { "bid", "your bid" }, { "minBid", "next bid" }, { "buyout", "buyout" } })
end)

-- The auctions export's sections.
function ns.AuctionSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "YOUR AUCTIONS", OWNED },
        { "YOUR BIDS", BIDS },
    }
end
