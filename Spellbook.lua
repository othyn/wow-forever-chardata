local _, ns = ...

-- Every spell in the spellbook by tab, each once at its highest rank, then
-- the spells the tab shows as not learned yet.

local Call, Num, Text, Plain = ns.Call, ns.Num, ns.Text, ns.Plain

local Book = C_SpellBook or {}

-- One spellbook tab's line, or nil if it holds no spells.
local function Tab(name, offset, size, bank, future)
    local spells, order, later, seen = {}, {}, {}, {}
    for index = offset + 1, offset + size do
        local item = Call(Book.GetSpellBookItemInfo, index, bank)
        local spell = type(item) == "table" and Text(item.name)
        if spell and Plain(item.itemType) == future then
            if not seen[spell] then
                seen[spell] = true
                later[#later + 1] = spell
            end
        elseif spell then
            local rank = tonumber((Text(item.subName) or ""):match("(%d+)"))
            local known = spells[spell]
            if not known then
                order[#order + 1] = spell
                spells[spell] = { rank = rank, passive = Plain(item.isPassive) }
            elseif rank and rank > (known.rank or 0) then
                known.rank = rank
            end
        end
    end
    if #order == 0 and #later == 0 then
        return nil
    end
    local list = {}
    for i, spell in ipairs(order) do
        local known = spells[spell]
        list[i] = spell .. (known.rank and (" rank " .. known.rank) or "") .. (known.passive and " (passive)" or "")
    end
    return ("%s: %s%s"):format(name, #list > 0 and table.concat(list, ", ") or "(none)",
        #later > 0 and (" | not learned yet: " .. table.concat(later, ", ")) or "")
end

local function Spells(out)
    local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local future = Enum.SpellBookItemType and Enum.SpellBookItemType.FutureSpell or 2
    local first = #out
    for line = 1, Num(Call(Book.GetNumSpellBookSkillLines)) or 0 do
        local info = Call(Book.GetSpellBookSkillLineInfo, line)
        if type(info) == "table" then
            local name, offset, size = Text(info.name), Num(info.itemIndexOffset), Num(info.numSpellBookItems)
            out[#out + 1] = name and offset and size and Tab(name, offset, size, bank, future) or nil
        end
    end
    if #out == first then
        out[#out + 1] = "(spellbook not readable)"
    end
end

-- The spellbook export's sections.
function ns.SpellSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "SPELLBOOK", Spells },
    }
end
