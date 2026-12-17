local _, ns = ...

-- The auction house search on screen: the result list, or one opened item's
-- listings. Only reads what the game has already loaded. An addon sending
-- its own query is restricted, so the player searches and scrolls.

local Call, Num, Text = ns.Call, ns.Num, ns.Text

local AH = C_AuctionHouse or {} -- missing: nothing is on screen

local function Visible(frame)
    return type(frame) == "table" and Call(frame.IsVisible, frame) or false
end

-- What is on screen: "item" and its item key, "commodity" (a stackable,
-- sold by unit price) and its item key, "search" and the results, or nil.
local function OnScreen()
    local house = AuctionHouseFrame -- nil until the first visit
    if not Visible(house) then
        return nil
    end
    local item, commodity = house.ItemBuyFrame, house.CommoditiesBuyFrame
    if Visible(item) and type(item.itemKey) == "table" then
        return "item", item.itemKey
    end
    local display = Visible(commodity) and commodity.BuyDisplay
    local itemID = display and Num(Call(display.GetItemID, display))
    if itemID then
        return "commodity", { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
    end
    local results = Call(AH.GetBrowseResults)
    if type(results) == "table" and #results > 0 then
        return "search", results
    end
end

-- True if there is something to export, so a bare /cd opens this tab.
function ns.MarketOpen()
    return OnScreen() ~= nil
end

------------------------------------------------------------------------
-- The search that was sent
--
-- Noted as it is sent, by the game or by an addon such as Auctionator: the
-- search box and filter menu can be changed afterwards without searching.
------------------------------------------------------------------------

local sent -- the last search's lines for the export; nil if not known

-- "Weapons > Two-Handed > Two-Handed Maces" for the category whose class
-- filters were sent; nil for none.
local function CategoryPath(categories, filters)
    for _, category in ipairs(type(categories) == "table" and filters and categories or {}) do
        if category.filters == filters then
            return Text(category.name)
        end
        local below = CategoryPath(category.subCategories, filters)
        if below then
            return (Text(category.name) or "?") .. " > " .. below
        end
    end
end

-- Adds the ticked filters' names to facts. The qualities are all ticked by
-- default, and are named only when some are not.
local function AddTicked(facts, filters)
    local ticked, qualities, all = {}, {}, true
    for _, filter in ipairs(type(filters) == "table" and filters or {}) do
        ticked[filter] = true
    end
    local names, defaults = AUCTION_HOUSE_FILTER_STRINGS or {}, AUCTION_HOUSE_DEFAULT_FILTERS or {}
    for filter = 0, Enum.AuctionHouseFilterMeta and Num(Enum.AuctionHouseFilterMeta.MaxValue) or 13 do
        local name = Text(names[filter])
        if name and ticked[filter] then
            local list = defaults[filter] and qualities or facts
            list[#list + 1] = ns.StripCodes(name)
        elseif defaults[filter] then
            all = false
        end
    end
    if #qualities > 0 and not all then
        facts[#facts + 1] = "quality " .. table.concat(qualities, " or ")
    end
end

local function Note(query)
    sent = nil -- stays so if the query can't be read
    local facts = {}
    local path = CategoryPath(AuctionCategories, query.itemClassFilters)
    facts[#facts + 1] = path and ("category " .. path)
    local low, high = Num(query.minLevel) or 0, Num(query.maxLevel) or 0
    if low > 0 and high > 0 then
        facts[#facts + 1] = ("level %d to %d"):format(low, high)
    elseif low > 0 then
        facts[#facts + 1] = ("level %d and up"):format(low)
    elseif high > 0 then
        facts[#facts + 1] = ("level %d and below"):format(high)
    end
    AddTicked(facts, query.filters)
    local term = Text(query.searchString)
    sent = {
        "Search: " .. (term and ('"%s"'):format(term) or "(any name)"),
        "Filters: " .. (#facts > 0 and table.concat(facts, ", ") or "(none)"),
    }
end

local function OnSent(name, fn)
    if type(AH[name]) == "function" then
        hooksecurefunc(AH, name, function(...)
            Call(fn, ...)
        end)
    end
end
OnSent("SendBrowseQuery", Note)
OnSent("SearchForFavorites", function()
    sent = { "Search: your favourites" }
end)
OnSent("SearchForItemKeys", function() -- an addon's list of items: no term or filters
    sent = nil
end)

------------------------------------------------------------------------
-- The export
------------------------------------------------------------------------

-- The Pawn addon's score for an item on each of the player's scales, with
-- the upgrade over what they own: "Feral 43.1 (+21% upgrade)". Nil without
-- Pawn or a score. The second result is true while Pawn waits for the item.
-- No percentage is not a verdict: Pawn gives none for trinkets, or for a
-- one-handed weapon while a two-handed one is worn.
local function PawnScores(link)
    if not (link and Call(PawnIsReady) and Call(PawnCanItemHaveStats, link)) then
        return nil
    end
    local item = Call(PawnGetItemData, link)
    if type(item) ~= "table" or type(item.Values) ~= "table" then
        return nil, true
    end
    local upgrades, _, best = Call(PawnIsItemAnUpgrade, item)
    local notes = {}
    for scale in pairs(type(best) == "table" and best or {}) do
        notes[scale] = " (your best)"
    end
    for _, upgrade in ipairs(type(upgrades) == "table" and upgrades or {}) do
        local gain = Num(upgrade.PercentUpgrade) or 0
        -- Pawn's own cap, used for an empty slot
        notes[upgrade.ScaleName] = gain >= (Num(PawnBigUpgradeThreshold) or 100) and " (big upgrade)"
            or (" (+%.0f%% upgrade)"):format(gain * 100)
    end
    local scores = {}
    for _, value in ipairs(item.Values) do -- { scale, score, score unenchanted, name }
        local score = math.max(Num(value[2]) or 0, Num(value[3]) or 0)
        scores[#scores + 1] = ("%s %.1f%s"):format(ns.StripCodes(Text(value[4]) or Text(value[1]) or "?"), score, notes[value[1]] or "")
    end
    return #scores > 0 and table.concat(scores, ", ") or nil
end

-- Adds an item's tooltip and Pawn lines. Returns true while either loads.
local function AddDetails(out, tooltip, link)
    if tooltip and #tooltip > 0 then
        out[#out + 1] = "    " .. table.concat(tooltip, " | ")
    end
    local scores, waiting = PawnScores(link)
    if scores then
        out[#out + 1] = "    Pawn: " .. scores
    end
    return not tooltip or waiting
end

-- An item key's name (nil while loading), facts, tooltip lines (nil while
-- loading) and a listed item's link, if known. The tooltip is a listed item's where the game gives its link: an
-- item key's own tooltip leaves out the stats of a suffix ("of the Tiger").
local function DescribeKey(key)
    local info = Call(AH.GetItemKeyInfo, key)
    info = type(info) == "table" and info or {}
    local level, required = Num(key.itemLevel) or 0, Num(Call(AH.GetItemKeyRequiredLevel, key))
    local facts = {}
    if ns.Plain(info.isEquipment) and level > 0 then
        facts[#facts + 1] = "ilvl " .. level
    end
    if required and required > 0 then
        facts[#facts + 1] = "requires level " .. required
    end
    facts[#facts + 1] = ns.QUALITY[Num(info.quality) or -1]
    facts[#facts + 1] = "item " .. (Num(key.itemID) or "?")
    local link = Text(Call(AH.GetItemKeySampleLink, key))
    local tooltip = link and ns.TooltipLines(C_TooltipInfo.GetHyperlink, link)
        or ns.TooltipLines(C_TooltipInfo.GetItemKey, key.itemID, level, Num(key.itemSuffix) or 0, required)
    return Text(info.itemName), facts, tooltip, link
end

-- "37 results loaded", noting when the server has more.
local function Loaded(n, noun, full)
    return ns.Count(n, noun) .. " loaded" .. (full and "" or " (more on the server - scroll the list down, then Refresh)")
end

local function Search(out, results)
    for _, line in ipairs(sent or {}) do
        out[#out + 1] = line
    end
    out[#out + 1] = Loaded(#results, "result", Call(AH.HasFullBrowseResults))
    local loading = 0
    for _, result in ipairs(results) do
        local name, facts, tooltip, link = DescribeKey(result.itemKey)
        facts[#facts + 1] = (Num(result.totalQuantity) or "?") .. " available"
        local price = Num(result.minPrice)
        if price and price > 0 then
            facts[#facts + 1] = "from " .. ns.Money(price)
        end
        if ns.Plain(result.containsOwnerItem) then
            facts[#facts + 1] = "includes yours"
        end
        out[#out + 1] = ("- %s [%s]"):format(name or "(loading)", table.concat(facts, ", "))
        if AddDetails(out, tooltip, link) or not name then
            loading = loading + 1
        end
    end
    return loading
end

-- The opened item and how many listings are loaded. Returns that count and
-- how many things are still loading.
local function Heading(out, key, count, full)
    local name, facts, tooltip, link = DescribeKey(key)
    out[#out + 1] = ("%s [%s]"):format(name or "(loading)", table.concat(facts, ", "))
    local waiting = AddDetails(out, tooltip, link) or not name
    count = Num(count) or 0
    out[#out + 1] = Loaded(count, "listing", full)
    return count, (waiting and 1 or 0) + (count == 0 and not full and 1 or 0)
end

local function ItemListings(out, key)
    local count, loading = Heading(out, key, Call(AH.GetNumItemSearchResults, key), Call(AH.HasFullItemSearchResults, key))
    for i = 1, count do
        local info = Call(AH.GetItemSearchResultInfo, key, i)
        if type(info) == "table" then
            local facts = {}
            for _, field in ipairs({ { "buyoutAmount", "buyout" }, { "bidAmount", "current bid" }, { "minBid", "minimum bid" } }) do
                local amount = Num(info[field[1]])
                if amount and amount > 0 then
                    facts[#facts + 1] = field[2] .. " " .. ns.Money(amount)
                end
            end
            facts[#facts + 1] = ns.TIME_LEFT[Num(info.timeLeft)]
            if ns.Plain(info.containsOwnerItem) then
                facts[#facts + 1] = "yours"
            end
            -- enchants and rolled stats can differ between listings
            local link = Text(info.itemLink)
            out[#out + 1] = ("- %s x%d [%s]"):format(link and ns.LinkName(link) or "Listing", Num(info.quantity) or 1,
                table.concat(facts, ", "))
            if link and AddDetails(out, ns.TooltipLines(C_TooltipInfo.GetHyperlink, link), link) then
                loading = loading + 1
            end
        end
    end
    return loading
end

local function CommodityListings(out, key)
    local id = key.itemID
    local count, loading = Heading(out, key, Call(AH.GetNumCommoditySearchResults, id), Call(AH.HasFullCommoditySearchResults, id))
    for i = 1, count do
        local info = Call(AH.GetCommoditySearchResultInfo, id, i)
        if type(info) == "table" then
            out[#out + 1] = ("- %d at %s each%s"):format(Num(info.quantity) or 1, ns.Money(Num(info.unitPrice)),
                ns.Plain(info.containsOwnerItem) and " (includes yours)" or "")
        end
    end
    return loading
end

local VIEWS = { search = Search, item = ItemListings, commodity = CommodityListings }

local function Market(out)
    local view, data = OnScreen()
    if not view then
        out[#out + 1] = "(no search on screen - search at the auction house, then Refresh)"
        return 0
    end
    return VIEWS[view](out, data)
end

-- The market export's sections: the search, then the character to judge it by.
function ns.MarketSections()
    local sections = { { "AUCTION HOUSE SEARCH", Market } }
    for _, section in ipairs(ns.GearSections()) do
        sections[#sections + 1] = section
    end
    return sections
end
