local _, ns = ...

-- QuestieDB, the database of Questie (Forever and Era), through its interface for other addons: the
-- quest an item starts, and what that quest asks of a character. An older one only has the global
-- LibQuestieDB, which answers the same.

---@type Addon
local Addon = ns

local CONTRACT = 5 -- the version of QuestieDB's interface this is written for

---@type QuestieDBLibrary?
local lib
local isAsked = false

---Asked for once, as QuestieDB tells the player each time it refuses.
---@return QuestieDBLibrary?
local function Library()
    if not isAsked then
        isAsked = true
        lib = LibQuestieDB
        if GetLibQuestieDB then
            lib = GetLibQuestieDB(CONTRACT, Addon.NAME) --[[@as QuestieDBLibrary?]]
        end
    end
    return lib
end

Addon:RegisterQuestSource({
    key = "questie",
    name = "Questie",
    IsUsable = function()
        return Library() ~= nil
    end,
    GetStartQuest = function(itemID)
        local questID = (Library() --[[@as QuestieDBLibrary]]).Item.startQuest(itemID)
        return questID and questID > 0 and questID or nil
    end,
    GetQuest = function(questID)
        local quest = (Library() --[[@as QuestieDBLibrary]]).Quest
        if not quest.Exists(questID) then return nil end
        return {
            requiredLevel = quest.requiredLevel(questID),
            requiredRaces = quest.requiredRaces(questID),
            requiredClasses = quest.requiredClasses(questID),
            preQuestGroup = quest.preQuestGroup(questID),
            preQuestSingle = quest.preQuestSingle(questID),
        }
    end,
    GetQuestName = function(questID)
        return (Library() --[[@as QuestieDBLibrary]]).Quest.name(questID)
    end,
})
