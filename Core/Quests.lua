local _, ns = ...

-- Whether an item starts a quest, or a quest still needs it. The game says neither by item ID. Which
-- quest an item starts, and whether the player can take it, comes from the adapters in Quests\; for
-- an item none of them knows there is the line in its tooltip, which only Forever gives as data and
-- which does not say which quest. What a quest in the log needs goes by the item's name in its
-- objectives.

---@type Addon
local Addon = ns
local L = Addon.L

---blocked: it starts a quest the player cannot take, or not yet.
Addon.questUses = { starts = "starts", needs = "needs", done = "done", blocked = "blocked" }
local uses = Addon.questUses

---The marks the game has over a quest giver. Those of a quest that is done or blocked are grey.
Addon.questIcons = {
    starts = "Interface\\GossipFrame\\AvailableQuestIcon",
    needs = "Interface\\GossipFrame\\ActiveQuestIcon",
    done = "Interface\\GossipFrame\\AvailableQuestIcon",
    blocked = "Interface\\GossipFrame\\AvailableQuestIcon",
}

---A race's place in a quest's mask of races, for those that do not have their ID minus one there: the
---Skyborne of either faction.
---@type table<integer, integer>
local raceBits = { [95] = 32, [96] = 33 }
---The places of the races of each faction.
---@type table<string, integer[]>
local factionBits = { Alliance = { 0, 2, 3, 6, 32 }, Horde = { 1, 4, 5, 7, 33 } }

local sources = Addon.NewAdapters("quests")

---@param source SpoilsightQuestSource
function Addon:RegisterQuestSource(source)
    sources:Add(source)
end

---What the first source that has an answer says.
---@param name "GetStartQuest"|"IsNeeded"|"GetQuest"|"GetQuestName"
---@param id integer an item's or a quest's
---@return SpoilsightAnswer answer
---@return string? source its name
local function Ask(name, id)
    for _, source in ipairs(sources.list) do
        local functions = source --[[@as table<string, function?>]]
        if functions[name] and sources:IsUsable(source) then
            local _, answer = sources:Call(source, name, id)
            if answer then return answer, source.name end
        end
    end
    return nil
end

---Item ID -> the quest it starts, and quest ID -> what it asks of a character; false for none. Neither
---changes while playing.
---@type table<integer, integer|false>, table<integer, SpoilsightQuest|false>
local startQuest, quests = {}, {}

---@param itemID integer
---@return integer|false
local function GetStartQuest(itemID)
    if startQuest[itemID] == nil then
        startQuest[itemID] = (Ask("GetStartQuest", itemID) or false) --[[@as integer|false]]
    end
    return startQuest[itemID]
end

---@param questID integer
---@return SpoilsightQuest|false
local function GetQuest(questID)
    if quests[questID] == nil then
        quests[questID] = (Ask("GetQuest", questID) or false) --[[@as SpoilsightQuest|false]]
    end
    return quests[questID]
end

---Whether a mask of races or classes has a place in it. No mask is for everyone. By division, as
---Forever's race masks are too long for the bit library.
---@param mask integer?
---@param place integer
---@return boolean
local function Allows(mask, place)
    return not mask or mask == 0 or math.floor(mask / 2 ^ place) % 2 == 1
end

---Why the player can never take a quest.
---@param quest SpoilsightQuest
---@return string? text
local function GetBar(quest)
    local races = quest.requiredRaces
    local _, _, raceID = UnitRace("player")
    if not Allows(races, raceBits[raceID] or raceID - 1) then
        for _, place in ipairs(factionBits[UnitFactionGroup("player")] or {}) do
            if Allows(races, place) then return L.QUEST_RACE end
        end
        return L.QUEST_FACTION
    end
    local _, _, classID = UnitClass("player")
    return not Allows(quest.requiredClasses, classID - 1) and L.QUEST_CLASS or nil
end

---The quest to do before another: one of preQuestSingle will do, all of preQuestGroup are needed.
---@param quest SpoilsightQuest
---@return integer?
local function FindMissing(quest)
    for _, questID in ipairs(quest.preQuestGroup or {}) do
        -- A negative one stands for a quest or any that excludes it: too little to say no on.
        if questID > 0 and not C_QuestLog.IsQuestFlaggedCompleted(questID) then return questID end
    end
    local single = quest.preQuestSingle or {}
    for _, questID in ipairs(single) do
        if C_QuestLog.IsQuestFlaggedCompleted(questID) then return nil end
    end
    return single[1]
end

---What the player still has to do for a quest.
---@param quest SpoilsightQuest
---@return string? text
local function GetWait(quest)
    local level = quest.requiredLevel
    if level and level > UnitLevel("player") then return L.QUEST_LEVEL:format(level) end
    local missing = FindMissing(quest)
    return missing and L.QUEST_FIRST:format(Ask("GetQuestName", missing) or L.QUEST_ANOTHER) or nil
end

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

---Whether an item starts a quest that the player has done or can never take.
---@param itemID integer
---@return boolean
function Addon.IsQuestClosed(itemID)
    local questID = GetStartQuest(itemID)
    if not questID then return false end
    local quest = GetQuest(questID)
    return C_QuestLog.IsQuestFlaggedCompleted(questID) or quest and GetBar(quest) ~= nil
end

---What an item is to the player's quests.
---@param itemID integer
---@return string? use a value of Addon.questUses
---@return string? text what to say of it
function Addon:GetQuestUse(itemID)
    if isStale then ReadLog() end
    local name = C_Item.GetItemInfo(itemID)
    if name and needed[name] then return uses.needs, L.QUEST_NEEDS end
    local isNeeded, source = Ask("IsNeeded", itemID)
    if isNeeded then return uses.needs, L.QUEST_NEEDS_BY:format(source) end
    local questID = GetStartQuest(itemID)
    if not questID then
        if Addon.FindTooltipLine(itemID, ITEM_STARTS_QUEST) then return uses.starts, L.QUEST_STARTS end
        return nil
    end
    if C_QuestLog.IsQuestFlaggedCompleted(questID) then return uses.done, L.QUEST_DONE end
    local quest = GetQuest(questID)
    local obstacle = quest and (GetBar(quest) or GetWait(quest))
    if obstacle then return uses.blocked, obstacle end
    return uses.starts, L.QUEST_STARTS
end

---Whether a use is only to be mentioned, in grey: there is nothing to do with the item now.
---@param use string?
---@return boolean
function Addon.IsIdleUse(use)
    return use == uses.done or use == uses.blocked
end

function Addon:SetupQuests()
    self:RegisterEvent("QUEST_LOG_UPDATE", function()
        isStale = true
        self:QueueWindow()
    end)
end
