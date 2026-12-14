local _, ns = ...

-- Installed addons: title, version, author and whether each loaded, with the
-- reason when it did not, worded as the game's AddOn list words it.

local Call, Num, Text, StripCodes = ns.Call, ns.Num, ns.Text, ns.StripCodes

local AddOns = C_AddOns

-- "DISABLED" -> "Disabled", "INTERFACE_VERSION" -> "Out of date"
local function Reason(reason)
    return Text(_G["ADDON_" .. reason]) or reason:lower():gsub("_", " ")
end

local function List(out)
    local rows, loadedCount = {}, 0
    for i = 1, Num(Call(AddOns.GetNumAddOns)) or 0 do
        local name, title, _, _, reason = Call(AddOns.GetAddOnInfo, i)
        name = Text(name)
        if name then
            local version = Text(Call(AddOns.GetAddOnMetadata, name, "Version"))
            local author = Text(Call(AddOns.GetAddOnMetadata, name, "Author"))
            local loaded = Call(AddOns.IsAddOnLoaded, name)
            reason = Text(reason)
            local state = loaded and "loaded"
                or reason and Reason(reason)
                or Call(AddOns.IsAddOnLoadOnDemand, name) and "loads when needed"
                or "not loaded"
            loadedCount = loadedCount + (loaded and 1 or 0)
            local label = StripCodes(Text(title) or name)
            if version and label:find(version, 1, true) then
                version = nil -- "Questie v12.20.0" already names its version
            end
            rows[#rows + 1] = {
                sort = label:lower(),
                text = ("- %s%s [%s%s]"):format(label, version and (" " .. version) or "",
                    author and ("by " .. StripCodes(author) .. ", ") or "", state),
            }
        end
    end
    table.sort(rows, function(a, b)
        return a.sort < b.sort
    end)
    out[#out + 1] = ("%s, %d loaded"):format(ns.Count(#rows, "addon"), loadedCount)
    for _, row in ipairs(rows) do
        out[#out + 1] = row.text
    end
end

-- The addons export's sections.
function ns.AddonSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "ADDONS", List },
    }
end
