local _, ns = ...

-- LibForeverData (Forever), the quest data of Polestar's makers for other addons: what a quest asks of
-- a character. Its records have the fields under the names used here. It cannot be asked which quest
-- an item starts, short of reading all quests.

---@type Addon
local Addon = ns

Addon:RegisterQuestSource({
    key = "libforeverdata",
    name = "LibForeverData",
    forever = true,
    IsUsable = function()
        return LibForeverData ~= nil
    end,
    GetQuest = function(questID)
        return (LibForeverData --[[@as LibForeverData]]).Quest(questID)
    end,
    GetQuestName = function(questID)
        return (LibForeverData --[[@as LibForeverData]]).Name("quest", questID)
    end,
})
