local _, ns = ...

-- The addon's page under the game's Options > AddOns, built from the game's
-- Settings panel. Values live in ForeverCharacterDataExporterDB.options;
-- ns.Option reads them with ns.DEFAULTS for the unset ones.

local category

local function Header(layout, text)
    if layout and CreateSettingsListSectionHeaderInitializer then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
    end
end

local function Checkbox(key, label, tooltip)
    local setting = Settings.RegisterAddOnSetting(category, "FOREVER_CHARDATA_" .. key:upper(), key,
        ns.Saved("options"), Settings.VarType.Boolean, label, ns.DEFAULTS[key])
    Settings.CreateCheckbox(category, setting, tooltip)
end

-- Called once the saved data has loaded (Core.lua, ADDON_LOADED).
function ns.RegisterOptions()
    if category or not (Settings and Settings.RegisterVerticalLayoutCategory) then
        return
    end
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory("Character Data Exporter")

    Header(layout, "Included in the All tab")
    for i = 2, #ns.MODES do
        local mode = ns.MODES[i]
        Checkbox("all_" .. mode.key, mode.tab, mode.hint)
    end

    Header(layout, "Export")
    Checkbox("tooltips", "Item and buff descriptions",
        "The tooltip text under each item and buff. Off makes the export shorter.")
    Checkbox("played", "Ask for time played",
        "Asks the server for /played once per session. The game's chat reply is hidden.")

    Header(layout, "Window")
    Checkbox("rememberTab", "Open on the last tab used",
        "/chardata on its own opens the tab you last looked at. Off: it opens All.")
    Checkbox("slashCD", "/cd opens the window",
        "Only when no other addon uses /cd. Takes effect after /reload.")

    Settings.RegisterAddOnCategory(category)
end

function ns.OpenOptions()
    if category then
        Settings.OpenToCategory(category:GetID())
    end
end
