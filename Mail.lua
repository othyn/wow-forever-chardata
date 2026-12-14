local _, ns = ...

-- The mailbox. The client only lists mail while a mailbox is open, so each
-- visit records it per character in ForeverCharacterDataExporterDB.mail, and
-- the Mail tab exports the last record. Letters are never opened, so none is
-- marked read.

local Call, Num, Plain, Text = ns.Call, ns.Num, ns.Plain, ns.Text

local DEBOUNCE = 0.3 -- the inbox fills in over several updates

local mailboxOpen, pending = false, false

local function Record()
    local saved = ns.Saved("mail")
    if not (mailboxOpen and saved) then
        return
    end
    local now = Num(Call(time)) or 0
    local shown, total = Call(GetInboxNumItems)
    shown = Num(shown) or 0
    local letters = {}
    for i = 1, shown do
        local _, _, sender, subject, money, cod, days, _, read, returned = Call(GetInboxHeaderInfo, i)
        local items = {}
        for slot = 1, Num(ATTACHMENTS_MAX_RECEIVE) or 16 do
            local link = Text(Call(GetInboxItemLink, i, slot))
            if link then
                local _, _, _, count = Call(GetInboxItem, i, slot)
                items[#items + 1] = { link = link, count = Num(count) or 1 }
            end
        end
        days = Num(days)
        letters[#letters + 1] = {
            sender = Text(sender) or "?",
            subject = Text(subject) or "",
            money = Num(money) or 0,
            cod = Num(cod) or 0,
            expires = days and now + days * 86400, -- a time, so the export can count down
            unread = not Plain(read),
            returned = Plain(returned) and true or false,
            items = items,
        }
    end
    saved[ns.CharacterKey()] = {
        at = Text(Call(date, "%Y-%m-%d %H:%M")),
        waiting = math.max(0, (Num(total) or shown) - shown), -- the inbox shows at most 50
        letters = letters,
    }
end

local function Changed()
    if not mailboxOpen or pending then
        return
    end
    pending = true
    C_Timer.After(DEBOUNCE, function()
        pending = false
        Record()
    end)
end

local MAILBOX = Enum.PlayerInteractionType.MailInfo

-- MAIL_CLOSED never fires on Forever; the interaction manager's HIDE does.
local HANDLERS = {
    PLAYER_INTERACTION_MANAGER_FRAME_SHOW = function(kind)
        if Plain(kind) == MAILBOX then
            mailboxOpen = true
            Changed()
        end
    end,
    PLAYER_INTERACTION_MANAGER_FRAME_HIDE = function(kind)
        if Plain(kind) == MAILBOX then
            Record()
            mailboxOpen = false
        end
    end,
    MAIL_INBOX_UPDATE = Changed,
}

local events = CreateFrame("Frame")
for event in pairs(HANDLERS) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, ...)
    HANDLERS[event](...)
end)

------------------------------------------------------------------------
-- The export
------------------------------------------------------------------------

-- Writes the last recorded inbox. Returns how many attachments are still
-- loading.
local function Letters(out)
    Record() -- an open mailbox is read fresh
    local record = (ns.Saved("mail") or {})[ns.CharacterKey()]
    if type(record) ~= "table" or type(record.letters) ~= "table" then
        out[#out + 1] = "(mailbox not recorded yet - open a mailbox once, then Refresh)"
        return 0
    end
    local now, loading = Num(Call(time)) or 0, 0
    out[#out + 1] = ("%s, recorded %s%s%s"):format(ns.Count(#record.letters, "letter"), record.at or "?",
        (record.waiting or 0) > 0 and (", %d more waiting on the server"):format(record.waiting) or "",
        mailboxOpen and " (open now)" or "")
    for _, letter in ipairs(record.letters) do
        local facts = {}
        local function Add(fact)
            if fact then
                facts[#facts + 1] = fact
            end
        end
        Add(letter.expires and (letter.expires > now and (ns.Duration(letter.expires - now) .. " left") or "expired"))
        Add(letter.unread and "unread")
        Add(letter.returned and "returned")
        Add(letter.money > 0 and ns.Money(letter.money))
        Add(letter.cod > 0 and ("COD " .. ns.Money(letter.cod)))
        out[#out + 1] = ("- From %s: %s [%s]"):format(letter.sender, letter.subject, table.concat(facts, ", "))
        for _, item in ipairs(letter.items) do
            local name, itemFacts = ns.DescribeItem(item.link)
            if not name then
                loading = loading + 1
            end
            out[#out + 1] = ("    %s%s [%s]"):format(name or ns.LinkName(item.link),
                item.count > 1 and (" x" .. item.count) or "", table.concat(itemFacts, ", "))
        end
    end
    return loading
end

-- The mail export's sections.
function ns.MailSections()
    return {
        { "CHARACTER", function(out)
            out[#out + 1] = ns.Who()
        end },
        { "MAIL", Letters },
    }
end
