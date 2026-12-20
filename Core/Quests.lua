local _, ns = ...

-- Whether an item starts a quest, or a quest in the log still needs it. The game says neither by
-- item ID. Which quest an item starts is in Data\StartQuests.lua; for a newer item there is the line
-- in its tooltip, which only Forever gives as data and which does not say which quest. What a quest
-- needs goes by the item's name in its objectives.

---@type Addon
local Addon = ns
local L = Addon.L

Addon.questUses = { starts = "starts", needs = "needs", done = "done" }
local uses = Addon.questUses

---The marks the game has over a quest giver; the one of a quest that is done is shown in grey.
Addon.questIcons = {
    starts = "Interface\\GossipFrame\\AvailableQuestIcon",
    needs = "Interface\\GossipFrame\\ActiveQuestIcon",
    done = "Interface\\GossipFrame\\AvailableQuestIcon",
}
---@type table<string, string>
Addon.questTexts = { starts = L.QUEST_STARTS, needs = L.QUEST_NEEDS, done = L.QUEST_DONE }

---The names of the items the quests in the log still ask for, made anew when the log changed.
---@type table<string, true>
local needed = {}
local isStale = true

---@param questID integer
local function ReadQuest(questID)
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
        local text = objective.text
        if objective.type == "item" and not objective.finished and text and not Addon.IsSecret(text) then
            -- "Name: 0/5" or "0/5 Name".
            needed[text:gsub("%s*:?%s*%d+%s*/%s*%d+%s*", "")] = true
        end
    end
end

local function ReadLog()
    isStale = false
    wipe(needed)
    if C_QuestLog.GetNumQuestLogEntries then
        for index = 1, C_QuestLog.GetNumQuestLogEntries() do
            ---@diagnostic disable-next-line: wrong-flavor-api
            local info = C_QuestLog.GetInfo(index)
            if info and not info.isHeader then ReadQuest(info.questID) end
        end
    else
        ---@diagnostic disable-next-line: wrong-flavor-api
        for index = 1, GetNumQuestLogEntries() do
            ---@diagnostic disable-next-line: wrong-flavor-api
            local _, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(index)
            if not isHeader then ReadQuest(questID) end
        end
    end
end

---Whether the player has done the quest an item starts.
---@param itemID integer
---@return boolean
function Addon.IsQuestDone(itemID)
    local questID = Addon.startQuests[itemID]
    return questID ~= nil and C_QuestLog.IsQuestFlaggedCompleted(questID)
end

---What an item is to the player's quests.
---@param itemID integer
---@return string? use a value of Addon.questUses
function Addon:GetQuestUse(itemID)
    if isStale then ReadLog() end
    local name = C_Item.GetItemInfo(itemID)
    if name and needed[name] then return uses.needs end
    if Addon.IsQuestDone(itemID) then return uses.done end
    if Addon.startQuests[itemID] then return uses.starts end
    return Addon.FindTooltipLine(itemID, ITEM_STARTS_QUEST) and uses.starts or nil
end

function Addon:SetupQuests()
    self:RegisterEvent("QUEST_LOG_UPDATE", function()
        isStale = true
        self:QueueWindow()
    end)
end
