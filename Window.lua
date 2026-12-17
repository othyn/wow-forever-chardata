local _, ns = ...

-- The copy window, built from the game's own panel templates: a portrait
-- frame with red buttons and tabs under it, like the character panel.

local Window = {}
ns.Window = Window

local NAME = "ForeverCharacterDataExporterFrame"
local RETRY, MAX_TRIES = 0.5, 10 -- items not yet loaded are read again

-- Addons can't use CopyToClipboard.
local COPY_HINT = ("Press %s to copy."):format(ns.Call(IsMacClient) and "Cmd+C" or "Ctrl+C")

local MODES

-- The sections of every tab ticked on the options page, with one CHARACTER
-- section (the first tab's), and the gear once when Market shares it.
local function AllSections()
    local all, seen = {}, {}
    for i = 2, #MODES do
        for _, section in ipairs(ns.Option("all_" .. MODES[i].key) and MODES[i].sections() or {}) do
            local id = section[1] == "CHARACTER" and "CHARACTER" or section
            if not seen[id] then
                seen[id] = true
                all[#all + 1] = section
            end
        end
    end
    return all
end

-- In the order of their tabs; the first is the default.
MODES = {
    {
        key = "all",
        tab = "All",
        title = "Full export",
        hint = "Everything but the completed quest list.",
        sections = AllSections,
    },
    {
        key = "gear",
        tab = "Gear",
        title = "Character export",
        hint = "Character, talents, stats, gear and skills.",
        sections = ns.GearSections,
    },
    {
        key = "recipes",
        tab = "Recipes",
        title = "Recipe export",
        hint = "Known recipes.",
        sections = ns.RecipeSections,
    },
    {
        key = "inventory",
        tab = "Inventory",
        title = "Inventory export",
        hint = "Bags and last recorded bank snapshot.",
        sections = ns.InventorySections,
    },
    {
        key = "mail",
        tab = "Mail",
        title = "Mail export",
        hint = "Last recorded mailbox visit.",
        sections = ns.MailSections,
    },
    {
        key = "auctions",
        tab = "Auctions",
        title = "Auction export",
        hint = "Your auctions and bids, as last loaded at the auction house.",
        sections = ns.AuctionSections,
    },
    {
        key = "market",
        tab = "Market",
        title = "Auction house search export",
        hint = "The auction house search or item on screen, with your character and gear.",
        sections = ns.MarketSections,
    },
    {
        key = "boosts",
        tab = "Boosts",
        title = "Boosts export",
        hint = "Buffs, debuffs and temporary weapon enchants.",
        sections = ns.BoostSections,
    },
    {
        key = "group",
        tab = "Group",
        title = "Group export",
        hint = "Your party or raid, and the gear of members in inspect range.",
        sections = ns.GroupSections,
    },
    {
        key = "quests",
        tab = "Quests",
        title = "Quest export",
        hint = "Quest log with objectives.",
        sections = ns.QuestSections,
    },
    {
        key = "reputation",
        tab = "Reputation",
        title = "Reputation export",
        hint = "Standing with every faction in the reputation panel.",
        sections = ns.ReputationSections,
    },
    {
        key = "spells",
        tab = "Spells",
        title = "Spellbook export",
        hint = "Every spell at its highest rank, by spellbook tab.",
        sections = ns.SpellSections,
    },
    {
        key = "addons",
        tab = "Addons",
        title = "Addon export",
        hint = "Installed addons, their versions and whether each loaded.",
        sections = ns.AddonSections,
    },
    {
        key = "completed",
        tab = "Completed",
        title = "Completed quests export",
        hint = "Every completed quest.",
        sections = ns.CompletedSections,
    },
}
for i, spec in ipairs(MODES) do
    spec.id = i
    MODES[spec.key] = spec
end
ns.MODES = MODES

local function Button(parent, text, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(110, 22)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

function Window:Build()
    local frame = CreateFrame("Frame", NAME, UIParent, "ButtonFrameTemplate")
    frame:Hide()
    frame:SetSize(1150, 560) -- wide enough for the row of 14 tabs
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    tinsert(UISpecialFrames, NAME) -- Escape closes it
    self.frame = frame

    self.hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.hint:SetPoint("TOPLEFT", 64, -36)
    self.hint:SetPoint("TOPRIGHT", -16, -36)
    self.hint:SetJustifyH("LEFT")

    local inset = frame.Inset
    local scroll = CreateFrame("ScrollFrame", nil, inset, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -26, 8)

    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetMaxLetters(0)
    box:SetFontObject(GameFontHighlight)
    scroll:HookScript("OnSizeChanged", function(_, width)
        box:SetWidth(width)
    end)
    box:SetScript("OnEscapePressed", function()
        frame:Hide()
    end)
    box:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
    end)
    box:SetScript("OnMouseUp", function(self)
        self:HighlightText()
    end)
    -- read only: whatever is typed is put back
    box:SetScript("OnTextChanged", function(self, typed)
        if typed then
            self:SetText(Window.text or "")
            self:HighlightText()
        end
    end)
    -- keep the cursor in view when moving through the text with the keyboard
    box:SetScript("OnCursorChanged", function(_, _, y, _, h)
        y, h = -(ns.Num(y) or 0), ns.Num(h) or 0
        local top, height = ns.Num(scroll:GetVerticalScroll()) or 0, ns.Num(scroll:GetHeight()) or 0
        if y < top then
            scroll:SetVerticalScroll(y)
        elseif height > 0 and y + h > top + height then
            scroll:SetVerticalScroll(y + h - height)
        end
    end)
    scroll:SetScrollChild(box)
    inset:EnableMouse(true)
    inset:SetScript("OnMouseDown", function()
        box:SetFocus()
    end)
    self.box = box

    local selectAll = Button(frame, "Select all", function()
        box:SetFocus()
        box:HighlightText()
    end)
    selectAll:SetPoint("BOTTOMLEFT", 4, 4)
    local refresh = Button(frame, "Refresh", function()
        Window:Refresh()
    end)
    refresh:SetPoint("LEFT", selectAll, "RIGHT", 1, 0)

    self.status = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    self.status:SetPoint("TOPLEFT", refresh, "TOPRIGHT", 12, 0)
    self.status:SetPoint("BOTTOMRIGHT", -14, 4)
    self.status:SetJustifyH("RIGHT")

    for _, spec in ipairs(MODES) do
        local tab = CreateFrame("Button", nil, frame, "PanelTabButtonTemplate")
        tab:SetID(spec.id)
        tab:SetText(spec.tab)
        tab:SetScript("OnClick", function()
            PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
            Window:Open(spec.key)
        end)
    end
    frame.Tabs[1]:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 11, 2)
    PanelTemplates_SetNumTabs(frame, #MODES)

    frame:SetScript("OnShow", function()
        PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
        frame:SetPortraitToUnit("player")
        Window:Refresh()
    end)
    frame:SetScript("OnHide", function()
        PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
    end)
end

local tries, retryPending = 0, false

-- Writes the export again, repeating shortly while items are still
-- loading. retry: this is one of those repeats.
function Window:Refresh(retry)
    if not (self.frame and self.frame:IsShown()) then
        return
    end
    if not retry then
        tries = 0
    end
    local text, loading = ns.Compose(MODES[self.mode].sections())
    local changed = text ~= self.text
    if changed then
        self.text = text
        if type(ForeverCharacterDataExporterDB) == "table" then
            ForeverCharacterDataExporterDB.last = text -- on disk after /reload or logout, for when copying from the window fails
        end
        self.box:SetText(text)
    end
    -- a repeat leaves the focus where it is
    if not retry then
        self.box:SetFocus()
    end
    if (changed or not retry) and self.box:HasFocus() then
        self.box:HighlightText()
    end

    local characters = ns.Call(strlenutf8, text) or #text
    -- ponytail: tokens guessed at 3.5 characters each, as the game has no
    -- tokenizer; measure a real export against a tokenizer if it matters
    local status = ("%d lines, %d words, %d characters, about %d tokens."):format(select(2, text:gsub("\n", "")) + 1,
        select(2, text:gsub("%S+", "")), characters, math.ceil(characters / 3.5))
    if loading > 0 then
        status = status .. (" %s still loading..."):format(ns.Count(loading, "item"))
        if not retryPending and tries < MAX_TRIES then
            tries, retryPending = tries + 1, true
            C_Timer.After(RETRY, function()
                retryPending = false
                Window:Refresh(true)
            end)
        end
    end
    self.status:SetText(status)
end

-- mode: a MODES key; anything else opens the first tab.
function Window:Open(mode)
    if not self.frame then
        self:Build()
    end
    self.mode = MODES[mode] and mode or MODES[1].key
    local spec = MODES[self.mode]
    ForeverCharacterDataExporterDB.lastTab = self.mode
    self.frame:SetTitle(spec.title)
    self.hint:SetText(spec.hint .. " " .. COPY_HINT)
    PanelTemplates_SetTab(self.frame, spec.id)
    if self.frame:IsShown() then
        self:Refresh()
    else
        self.frame:Show()
    end
end
