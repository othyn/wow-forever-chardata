local _, ns = ...

-- The party or raid: who is in it, and what the other members are wearing.
-- The client only knows another player's gear after inspecting them, so
-- writing the gear section inspects the members in range one at a time and
-- refreshes the window when done. Results are kept for the session only.

local Call, Num, Text = ns.Call, ns.Num, ns.Text

-- Seconds between inspect requests: the server drops them in bursts.
-- ponytail: no wait for each reply, and a dropped request is not repeated
-- until FRESH has passed; wait per reply if members are often missed
local GAP = 2
-- Seconds before a member is inspected again. Longer than a sweep of a full
-- raid, so the refresh at the end of a sweep never starts another.
local FRESH = 120

local function Now()
    return Num(Call(GetTime)) or 0
end

-- The unit tokens of everyone in the group, the player included.
local function Units()
    local units = {}
    if Call(IsInGroup) then
        local raid, count = Call(IsInRaid), Num(Call(GetNumGroupMembers)) or 0
        if not raid then
            units[1] = "player"
        end
        for i = 1, raid and count or count - 1 do
            units[#units + 1] = (raid and "raid" or "party") .. i
        end
    end
    return units
end

local function IsPlayer(unit)
    return unit == "player" or Call(UnitIsUnit, unit, "player")
end

------------------------------------------------------------------------
-- Roster
------------------------------------------------------------------------

local ROLES = { TANK = "tank", HEALER = "healer", DAMAGER = "damage" }

-- Enum.LootMethod's fields and the game's own names for them.
local LOOT = {
    Freeforall = "LOOT_FREE_FOR_ALL", Roundrobin = "LOOT_ROUND_ROBIN", Masterlooter = "MASTER_LOOTER",
    Group = "LOOT_GROUP_LOOT", Needbeforegreed = "LOOT_NEED_BEFORE_GREED", Personal = "DEFAULT",
}

local function LootMethod()
    local method = Call(C_PartyInfo and C_PartyInfo.GetLootMethod)
    for field, name in pairs(method and Enum.LootMethod and LOOT or {}) do
        if Enum.LootMethod[field] == method then
            return Text(_G[name]) or field
        end
    end
end

local function Zone(unit)
    local map = Call(C_Map.GetBestMapForUnit, unit)
    local info = map and Call(C_Map.GetMapInfo, map)
    return type(info) == "table" and Text(info.name) or nil
end

local function Roster(out)
    local units, raid = Units(), Call(IsInRaid)
    if #units == 0 then
        out[#out + 1] = "(not in a group)"
        return
    end
    local loot = LootMethod()
    out[#out + 1] = ("%s of %d%s"):format(raid and "Raid" or "Party", #units, loot and (", loot: " .. loot) or "")
    for i, unit in ipairs(units) do
        local facts = {}
        local function Add(fact)
            if fact then
                facts[#facts + 1] = fact
            end
        end
        local you = IsPlayer(unit)
        local subgroup = raid and Num((select(3, Call(GetRaidRosterInfo, i))))
        local guild, zone = Text(Call(GetGuildInfo, unit)), Zone(unit)
        Add(subgroup and ("group " .. subgroup))
        Add(Call(UnitIsGroupLeader, unit) and "leader")
        Add(Call(UnitIsGroupAssistant, unit) and "assistant")
        Add(ROLES[Call(UnitGroupRolesAssigned, unit) or ""])
        Add(you and "you")
        Add(Call(UnitIsConnected, unit) == false and "offline")
        Add(Call(UnitIsDeadOrGhost, unit) and "dead")
        Add(guild and ("guild " .. guild))
        Add(zone and ("in " .. zone))
        out[#out + 1] = ("- %s%s"):format(ns.Who(not you and unit or nil),
            #facts > 0 and (" [" .. table.concat(facts, ", ") .. "]") or "")
    end
end

------------------------------------------------------------------------
-- Inspecting
------------------------------------------------------------------------

local asked = {}     -- guid -> when last inspected
local inspected = {} -- guid -> { at = "20:31", ilvl = 28, links = { [slot] = link } }
local sweeping = false

-- True while inspecting would be pointless or would take over the game's
-- own inspect or talent window.
local function Blocked()
    local window, talents = ns.Window and ns.Window.frame, PlayerSpellsFrame
    return not (window and window:IsShown()) or Call(InCombatLockdown)
        or (InspectFrame and InspectFrame:IsShown())
        or (talents and talents.IsInspecting and Call(talents.IsInspecting, talents))
end

-- The next member to inspect and their GUID, or nil.
local function Next()
    local now = Now()
    for _, unit in ipairs(Units()) do
        local guid = Text(Call(UnitGUID, unit))
        if guid and not IsPlayer(unit) and not (asked[guid] and now - asked[guid] < FRESH)
            and Call(UnitIsVisible, unit) and Call(CanInspect, unit) then
            return unit, guid
        end
    end
end

local function Step()
    local unit, guid
    if not Blocked() then
        unit, guid = Next()
    end
    if not unit then
        sweeping = false
        ns.Window:Refresh(true)
        return
    end
    asked[guid] = Now()
    Call(ClearInspectPlayer)
    Call(NotifyInspect, unit)
    C_Timer.After(GAP, Step)
end

-- Fires several times per request as the gear arrives; the last one wins.
local events = CreateFrame("Frame")
events:RegisterEvent("INSPECT_READY")
events:SetScript("OnEvent", function(_, _, guid)
    guid = Text(guid)
    if not (guid and asked[guid]) then
        return
    end
    for _, unit in ipairs(Units()) do
        if Text(Call(UnitGUID, unit)) == guid then
            local links = {}
            for _, slot in ipairs(ns.SLOTS) do
                links[slot[1]] = Text(Call(GetInventoryItemLink, unit, slot[1]))
            end
            if next(links) then
                inspected[guid] = {
                    at = Text(Call(date, "%H:%M")) or "?",
                    ilvl = Num(Call(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel, unit)),
                    links = links,
                }
            end
            return
        end
    end
end)

-- Returns the number of items whose data has not loaded yet.
local function GroupGear(out)
    if not sweeping and not Blocked() and Next() then
        sweeping = true
        Step()
    end
    local now, loading, first = Now(), 0, #out
    for _, unit in ipairs(Units()) do
        if not IsPlayer(unit) then
            local guid = Text(Call(UnitGUID, unit))
            local record = guid and inspected[guid]
            local name, surname = Call(UnitName, unit)
            local header = "[" .. ns.FullName(name, surname) .. "]"
            if record then
                out[#out + 1] = ("%s %sinspected %s"):format(header, record.ilvl and record.ilvl > 0
                    and ("average item level %d, "):format(math.floor(record.ilvl)) or "", record.at)
                for _, slot in ipairs(ns.SLOTS) do
                    local link = record.links[slot[1]]
                    if link then
                        local item, facts = ns.DescribeItem(link)
                        loading = loading + (item and 0 or 1)
                        out[#out + 1] = ("- %s: %s [%s]"):format(slot[2], item or ns.LinkName(link), table.concat(facts, ", "))
                    end
                end
            else
                out[#out + 1] = header
                local waiting = sweeping and guid and (asked[guid] and now - asked[guid] < FRESH
                    or Call(UnitIsVisible, unit) and Call(CanInspect, unit))
                out[#out + 1] = waiting and "(inspecting - this text updates when done)"
                    or "(not inspected - offline, out of range, in combat or no reply. Refresh to try again)"
            end
        end
    end
    if #out == first then
        out[#out + 1] = "(none)"
    end
    return loading
end

-- The group export's sections.
function ns.GroupSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "GROUP", Roster },
        { "GROUP GEAR", GroupGear },
    }
end
