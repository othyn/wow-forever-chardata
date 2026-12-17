local _, ns = ...

-- Standing with every faction in the reputation panel, under its headers.

local Call, Num, Text, Plain = ns.Call, ns.Num, ns.Text, ns.Plain

local Rep = C_Reputation or {}

-- Row i of the panel: name, isHeader, isCollapsed, hasStanding, standing,
-- the standing's low and high bounds, value and at war.
local function Row(i)
    if Rep.GetFactionDataByIndex then
        local d = Call(Rep.GetFactionDataByIndex, i)
        if type(d) ~= "table" then
            return nil
        end
        local header = Plain(d.isHeader)
        return Text(d.name), header, Plain(d.isCollapsed), not header or Plain(d.isHeaderWithRep), Num(d.reaction),
            Num(d.currentReactionThreshold), Num(d.nextReactionThreshold), Num(d.currentStanding), Plain(d.atWarWith)
    end
    local name, _, standing, low, high, value, atWar, _, header, collapsed, hasRep = Call(GetFactionInfo, i)
    return Text(name), header, collapsed, not header or hasRep, Num(standing), Num(low), Num(high), Num(value), atWar
end

-- Collapsed headers are opened while reading and closed again after.
local function Standings(out)
    local function Count()
        return Num(Call(Rep.GetNumFactions or GetNumFactions)) or 0
    end
    local expand = Rep.ExpandFactionHeader or ExpandFactionHeader
    local collapse = Rep.CollapseFactionHeader or CollapseFactionHeader
    local first, opened, i = #out, {}, 1
    while i <= Count() do
        local name, header, collapsed, hasStanding, standing, low, high, value, atWar = Row(i)
        if name then
            if header and collapsed then
                Call(expand, i)
                opened[#opened + 1] = i
            end
            if header then
                out[#out + 1] = "[" .. name .. "]"
            end
            if hasStanding and standing then
                local facts = { Text(_G["FACTION_STANDING_LABEL" .. standing]) or ("standing " .. standing) }
                if low and high and value and high > low then
                    facts[#facts + 1] = ("%d/%d"):format(value - low, high - low)
                end
                facts[#facts + 1] = atWar and "at war" or nil
                out[#out + 1] = ("- %s [%s]"):format(name, table.concat(facts, ", "))
            end
        end
        i = i + 1
    end
    for k = #opened, 1, -1 do
        Call(collapse, opened[k])
    end
    if #out == first then
        out[#out + 1] = "(reputation not readable)"
    end
end

-- The reputation export's sections.
function ns.ReputationSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "REPUTATION", Standings },
    }
end
