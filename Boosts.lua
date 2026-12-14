local _, ns = ...

-- What is boosting (or hurting) the character right now: buffs, debuffs and
-- temporary weapon enchants such as poisons, oils and sharpening stones.

local Call, Num, Text, StripCodes = ns.Call, ns.Num, ns.Text, ns.StripCodes

-- 75 -> "1m 15s", 4000 -> "1h 6m"
local function Duration(seconds)
    seconds = math.max(0, math.floor(seconds))
    if seconds >= 3600 then
        return ("%dh %dm"):format(seconds / 3600, seconds % 3600 / 60)
    elseif seconds >= 60 then
        return ("%dm %ds"):format(seconds / 60, seconds % 60)
    end
    return seconds .. "s"
end

-- filter: "HELPFUL" or "HARMFUL".
local function Auras(filter)
    return function(out)
        local now, first = Num(Call(GetTime)) or 0, #out
        for i = 1, 255 do
            local aura = Call(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
            if type(aura) ~= "table" then
                break
            end
            local name = Text(aura.name)
            if name then
                local stacks, duration, expires = Num(aura.applications), Num(aura.duration), Num(aura.expirationTime)
                local spellID, source = Num(aura.spellId), Text(aura.sourceUnit)
                local facts = {}
                facts[#facts + 1] = duration and duration > 0 and expires and (Duration(expires - now) .. " left") or "no expiry"
                facts[#facts + 1] = spellID and ("spell " .. spellID) or nil
                facts[#facts + 1] = source and source ~= "player" and ("from " .. source) or nil
                out[#out + 1] = ("- %s%s [%s]"):format(name, stacks and stacks > 1 and (" x" .. stacks) or "",
                    table.concat(facts, ", "))
                local tooltip = ns.TooltipLines(C_TooltipInfo.GetUnitAura, "player", i, filter)
                local description = tooltip and #tooltip > 0 and table.concat(tooltip, " | ")
                    or Text(spellID and Call(C_Spell.GetSpellDescription, spellID))
                if description then
                    out[#out + 1] = "    " .. StripCodes(description)
                end
            end
        end
        if #out == first then
            out[#out + 1] = "(none)"
        end
    end
end

local WEAPONS = { { 16, "Main hand" }, { 17, "Off hand" }, { 18, "Ranged" } }

local function WeaponEnchants(out)
    -- has, milliseconds left, charges, enchant ID; once per weapon
    local info, first = { Call(GetWeaponEnchantInfo) }, #out
    for i, weapon in ipairs(WEAPONS) do
        local has, left, charges, enchantID = info[i * 4 - 3], Num(info[i * 4 - 2]), Num(info[i * 4 - 1]), Num(info[i * 4])
        if has then
            local link = Text(Call(GetInventoryItemLink, "player", weapon[1]))
            local facts = { left and (Duration(left / 1000) .. " left") or nil }
            facts[#facts + 1] = charges and charges > 0 and ns.Count(charges, "charge") or nil
            facts[#facts + 1] = enchantID and ("enchant " .. enchantID) or nil
            out[#out + 1] = ("- %s: %s [%s]"):format(weapon[2], link and ns.LinkName(link) or "?", table.concat(facts, ", "))
        end
    end
    if #out == first then
        out[#out + 1] = "(none)"
    end
end

-- The boosts export's sections.
function ns.BoostSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "BUFFS", Auras("HELPFUL") },
        { "DEBUFFS", Auras("HARMFUL") },
        { "TEMPORARY WEAPON ENCHANTS", WeaponEnchants },
    }
end
