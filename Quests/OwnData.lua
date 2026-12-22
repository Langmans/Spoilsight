local _, ns = ...

-- The quests items start from the game's own files (Data\StartQuests.lua), for who has no Questie.

---@type Addon
local Addon = ns

Addon:RegisterQuestSource({
    key = "own",
    name = Addon.NAME,
    IsUsable = function()
        return true
    end,
    GetStartQuest = function(itemID)
        return Addon.startQuests[itemID]
    end,
})
