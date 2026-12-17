local ADDON, ns = ...

ns.version = C_AddOns.GetAddOnMetadata(ADDON, "Version") or "?"

------------------------------------------------------------------------
-- Reading from the client
--
-- The Forever client can hand addons "secret" values. Every read goes
-- through Call (a missing or failing API gives nil) and Plain (a secret
-- value gives nil).
------------------------------------------------------------------------

local issecretvalue = _G.issecretvalue

function ns.Plain(value)
    if issecretvalue and issecretvalue(value) then
        return nil
    end
    return value
end

-- The first n values, each made plain.
local function Plains(n, value, ...)
    if n > 0 then
        return ns.Plain(value), Plains(n - 1, ...)
    end
end

local function Unwrap(ok, ...)
    if not ok then
        return nil
    end
    return Plains(select("#", ...), ...)
end

-- fn(...) with every result made plain; nil if fn is missing or errors.
function ns.Call(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    return Unwrap(pcall(fn, ...))
end

function ns.Num(value)
    return tonumber(ns.Plain(value))
end

-- A non-empty plain string, or nil.
function ns.Text(value)
    value = ns.Plain(value)
    return type(value) == "string" and value ~= "" and value or nil
end

-- Removes colour, link, texture and grammar escape codes; collapses spaces.
function ns.StripCodes(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
        :gsub("|H.-|h(.-)|h", "%1"):gsub("|4[^:]*:([^;]*);", "%1")
    return (text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " "))
end

-- 12 -> "12", 5.4321 -> "5.43"
function ns.Fmt(value)
    value = tonumber(value)
    if not value then
        return "?"
    end
    if value == math.floor(value) then
        return ("%d"):format(value)
    end
    return (("%.2f"):format(value):gsub("0+$", ""):gsub("%.$", ""))
end

-- 75 -> "1m 15s", 4000 -> "1h 6m", 200000 -> "2d 7h"
function ns.Duration(seconds)
    seconds = math.max(0, math.floor(seconds))
    local floor = math.floor
    if seconds >= 86400 then
        return ("%dd %dh"):format(floor(seconds / 86400), floor(seconds % 86400 / 3600))
    elseif seconds >= 3600 then
        return ("%dh %dm"):format(floor(seconds / 3600), floor(seconds % 3600 / 60))
    elseif seconds >= 60 then
        return ("%dm %ds"):format(floor(seconds / 60), seconds % 60)
    end
    return seconds .. "s"
end

-- 1, "item" -> "1 item"; 2, "item" -> "2 items"
function ns.Count(n, noun)
    return ("%d %s%s"):format(n, noun, n == 1 and "" or "s")
end

-- "Name-Realm", the key for data saved per character.
function ns.CharacterKey()
    local realm = ns.Text(ns.Call(GetNormalizedRealmName)) or ns.Text(ns.Call(GetRealmName)) or "?"
    return (ns.Text(ns.Call(UnitName, "player")) or "?") .. "-" .. realm
end

-- ForeverCharacterDataExporterDB[field] as a table (created if missing), or
-- nil before the saved data has loaded.
function ns.Saved(field)
    local db = ForeverCharacterDataExporterDB
    if type(db) ~= "table" then
        return nil
    end
    if type(db[field]) ~= "table" then
        db[field] = {}
    end
    return db[field]
end

-- Preferences, set on the game's Options > AddOns page (Options.lua) and
-- saved in ForeverCharacterDataExporterDB.options. all_<tab>: the tab is
-- part of the All tab.
ns.DEFAULTS = {
    all_gear = true, all_recipes = true, all_inventory = true, all_mail = true, all_auctions = true,
    all_boosts = true, all_group = true, all_quests = true, all_reputation = true, all_spells = true,
    all_market = false, all_addons = false, all_completed = false,
    tooltips = true, played = true, rememberTab = false, slashCD = true,
}

-- A preference's value, or its default if never set.
function ns.Option(key)
    local options = ns.Saved("options")
    local value = options and options[key]
    if value == nil then
        return ns.DEFAULTS[key]
    end
    return value
end

function ns.Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffCharacter Data Exporter|r: " .. tostring(text))
end

------------------------------------------------------------------------
-- Startup and slash command
------------------------------------------------------------------------

-- True if another addon has registered the slash command.
local function SlashTaken(command)
    for key in pairs(SlashCmdList) do
        if key ~= "FOREVERCHARACTERDATAEXPORTER" then
            local n = 1
            while _G["SLASH_" .. key .. n] do
                if _G["SLASH_" .. key .. n] == command then
                    return true
                end
                n = n + 1
            end
        end
    end
    return false
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == ADDON then
            -- saved data has loaded: the options page can read it
            if type(ForeverCharacterDataExporterDB) ~= "table" then
                ForeverCharacterDataExporterDB = {}
            end
            ns.Call(ns.RegisterOptions)
        end
        return
    end
    -- at login every addon has loaded, so a clash can be seen
    if ns.Option("slashCD") and not SlashTaken("/cd") then
        SLASH_FOREVERCHARACTERDATAEXPORTER2 = "/cd"
    end
end)

local ALIASES = {
    [""] = "all", all = "all", gear = "gear", recipes = "recipes", recipe = "recipes",
    inventory = "inventory", inv = "inventory", bags = "inventory", bank = "inventory",
    mail = "mail", auctions = "auctions", auction = "auctions", ah = "auctions",
    market = "market", search = "market", shop = "market",
    boosts = "boosts", buffs = "boosts", group = "group", party = "group", raid = "group",
    quests = "quests", quest = "quests", completed = "completed", done = "completed",
    reputation = "reputation", rep = "reputation", spells = "spells", spellbook = "spells", addons = "addons",
    options = "options", config = "options", settings = "options",
}

SLASH_FOREVERCHARACTERDATAEXPORTER1 = "/chardata"
SlashCmdList.FOREVERCHARACTERDATAEXPORTER = function(msg)
    local word = (msg or ""):lower():match("^%s*(.-)%s*$")
    local mode = ALIASES[word]
    if mode == "options" then
        ns.Call(ns.OpenOptions)
        return
    end
    if word == "" and ns.Call(ns.MarketOpen) then
        mode = "market"
    elseif word == "" and ns.Option("rememberTab") then
        mode = ForeverCharacterDataExporterDB.lastTab or mode
    end
    if not mode then
        ns.Print("/chardata" .. (SLASH_FOREVERCHARACTERDATAEXPORTER2 and " (or /cd)" or "") .. " - everything, or the auction house search on screen. Or one of: gear, recipes, inventory, mail, auctions, market, boosts, group, quests, reputation, spells, completed, addons, options.")
        return
    end
    local ok, err = pcall(ns.Window.Open, ns.Window, mode)
    if not ok then
        ns.Print("|cffff4040error|r " .. tostring(err))
    end
end
