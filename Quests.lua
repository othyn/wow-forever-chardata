local _, ns = ...

-- The quest log with each quest's objectives, and completed quests.

local Call, Num, Plain, Text = ns.Call, ns.Num, ns.Plain, ns.Text

-- Collapsed headers are opened while reading and closed again after, as in
-- the skills section.
local function Log(out)
    local log, first = C_QuestLog, #out
    local opened = {}
    local i = 1
    while i <= (Num(Call(log.GetNumQuestLogEntries)) or 0) do
        local info = Call(log.GetInfo, i)
        local title = type(info) == "table" and Text(info.title)
        if title and Plain(info.isHeader) then
            if Plain(info.isCollapsed) then
                Call(ExpandQuestHeader, i)
                opened[#opened + 1] = i
            end
            out[#out + 1] = "[" .. title .. "]"
        elseif title and not Plain(info.isHidden) then
            local questID, level = Num(info.questID), Num(info.level)
            local state = questID and (Call(log.IsFailed, questID) and "failed" or Call(log.IsComplete, questID) and "complete")
            local facts = { level and ("level " .. level) or nil }
            facts[#facts + 1] = questID and ("quest " .. questID) or nil
            facts[#facts + 1] = state or nil
            out[#out + 1] = ("- %s [%s]"):format(title, table.concat(facts, ", "))
            for _, objective in ipairs(questID and Call(log.GetQuestObjectives, questID) or {}) do
                local text = type(objective) == "table" and Text(objective.text)
                if text then
                    out[#out + 1] = ("    %s %s"):format(Plain(objective.finished) and "[x]" or "[ ]", text)
                end
            end
        end
        i = i + 1
    end
    for k = #opened, 1, -1 do
        Call(CollapseQuestHeader, opened[k])
    end
    if #out == first then
        out[#out + 1] = "(quest log empty)"
    end
end

-- Sorted IDs of every completed quest, or nil if the client won't say.
local function CompletedIDs()
    local ids = Call(C_QuestLog.GetAllCompletedQuestIDs)
    if type(ids) ~= "table" then
        local done = Call(GetQuestsCompleted) -- classic: { [questID] = true }
        if type(done) ~= "table" then
            return nil
        end
        ids = {}
        for id in pairs(done) do
            ids[#ids + 1] = id
        end
    end
    local sorted = {}
    for _, id in ipairs(ids) do
        sorted[#sorted + 1] = Num(id)
    end
    table.sort(sorted)
    return sorted
end

local function CompletedCount(out)
    local ids = CompletedIDs()
    out[#out + 1] = ids and ns.Count(#ids, "completed quest") or "(completed quests not readable)"
end

local function CompletedList(out)
    local ids = CompletedIDs()
    if not ids then
        out[#out + 1] = "(completed quests not readable)"
        return
    end
    out[#out + 1] = ns.Count(#ids, "completed quest")
    for _, id in ipairs(ids) do
        local title = Text(Call(C_QuestLog.GetTitleForQuestID, id))
        out[#out + 1] = title and ("- %d %s"):format(id, title) or ("- %d"):format(id)
    end
end

local function Who(out)
    out[#out + 1] = ns.Who()
end

-- The quests export's sections.
function ns.QuestSections()
    return {
        { "CHARACTER", Who },
        { "QUEST LOG", Log },
        { "COMPLETED QUESTS", CompletedCount },
    }
end

-- The completed quests export's sections (left out of the full export).
function ns.CompletedSections()
    return {
        { "CHARACTER", Who },
        { "COMPLETED QUESTS", CompletedList },
    }
end
