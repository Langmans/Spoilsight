local _, ns = ...

-- The rolls that go on now and what everybody in the group chose, from the game's loot history: per
-- encounter on Forever, one list of items on Era. UI\GroupRolls.lua and UI\RollFaces.lua show them;
-- docs\04-the-run.md says how long a roll stays.

---@type Addon
local Addon = ns

-- Events of its own: the addon object's handler for the loot history is in Core\Drops.lua.
local events = LibStub("AceEvent-3.0"):Embed({}) --[[@as AceEvent-3.0]]

local PLACES = 4 -- items beside a group frame at once
local STAY, FADE = 5, 1 -- seconds the result stays, and takes to fade away
local FORGET = 180 -- seconds after which a roll without a result is over too
local NEWEST = 20 -- how many items of Era's list are read; the newest come first
local MOMENT = 0.01 -- a timer can come a hair early

---What somebody can choose; nothing for who has not chosen yet.
Addon.choices = { need = "need", greed = "greed", pass = "pass", transmog = "transmog", disenchant = "disenchant" }
local choices = Addon.choices

local NEED_OFFSPEC = 1
---Enum.EncounterLootDropRollState -> the choice.
---@type table<integer, string>
local states = {
    [0] = choices.need,
    [NEED_OFFSPEC] = choices.need,
    [2] = choices.transmog,
    [3] = choices.greed,
    [5] = choices.pass,
}
---Era's roll types -> the choice.
---@type table<integer, string>
local rollTypes = { [0] = choices.pass, choices.need, choices.greed, choices.disenchant }

---The rolls that show, in the order they came.
---@type SpoilsightGroupRoll[]
local live = {}
---The keys of the rolls that are over: the history keeps them, but they do not come back.
---@type table<string, true>
local over = {}
---The group's units, by GUID and by name.
---@type table<string, string>
local units = {}

---Gives the rolls without a place the first ones that are free.
local function GivePlaces()
    for _, roll in ipairs(live) do
        for place = 1, roll.place and 0 or PLACES do
            local isTaken = false
            for _, other in ipairs(live) do
                isTaken = isTaken or other.place == place
            end
            if not isTaken then
                roll.place = place
                break
            end
        end
    end
end

---Lets go of the rolls that are over.
local function Sweep()
    local now = GetTime() + MOMENT
    for i = #live, 1, -1 do
        local roll = live[i]
        if now >= (roll.decidedAt and roll.decidedAt + STAY + FADE or roll.seenAt + FORGET) then
            over[roll.key] = true
            table.remove(live, i)
        end
    end
    Addon:UpdateGroupRolls()
end

---The live roll of a key, a new one when it was not there yet.
---@param key string
---@param link string
---@param isOld boolean it ended before it was seen here
---@return SpoilsightGroupRoll? roll nil for one that does not show
local function Take(key, link, isOld)
    for _, roll in ipairs(live) do
        if roll.key == key then return roll end
    end
    local itemID = Addon.LinkItem(link)
    if over[key] or isOld or not itemID then return nil end
    ---@type SpoilsightGroupRoll
    local roll = { key = key, link = link, itemID = itemID, seenAt = GetTime(), choices = {} }
    live[#live + 1] = roll
    C_Timer.After(FORGET, Sweep)
    return roll
end

---The table for somebody's choice, the same one each time.
---@param roll SpoilsightGroupRoll
---@param index integer
---@return SpoilsightRollChoice
local function ChoiceAt(roll, index)
    roll.choices[index] = roll.choices[index] or {}
    return roll.choices[index]
end

---Ends the reading of a roll: how many choices it has, and whether it has a result.
---@param roll SpoilsightGroupRoll
---@param count integer
---@param isDecided boolean
local function Finish(roll, count, isDecided)
    for i = #roll.choices, count + 1, -1 do
        roll.choices[i] = nil
    end
    if not isDecided or roll.decidedAt then return end
    roll.decidedAt = GetTime()
    C_Timer.After(STAY, function()
        Addon:DrawGroupRolls()
    end)
    C_Timer.After(STAY + FADE, Sweep)
end

---Reads a drop of Forever's history.
---@param encounterID integer
---@param drop SpoilsightHistoryDrop
local function ReadDrop(encounterID, drop)
    local IsSecret, link = Addon.IsSecret, drop.itemHyperlink
    if IsSecret(link) or IsSecret(drop.winner) or IsSecret(drop.allPassed) then return end
    local isDecided = drop.winner ~= nil or drop.allPassed == true
    -- Two items of a boss can have the same number, and so can those of the next time it dies.
    local item, started = tostring(Addon.LinkItem(link)), tostring(drop.startTime)
    local key = ("%d:%d:%s:%s"):format(encounterID, drop.lootListKey, item, started)
    ---@diagnostic disable-next-line: wrong-flavor-api
    local passed = C_LootHistory.GetLootHistoryTime() - drop.startTime
    local roll = Take(key, link, passed > 2 * drop.duration)
    if not roll then return end
    local count = 0
    for _, info in ipairs(drop.rollInfos) do
        if not Addon.IsRollHidden(info) then
            count = count + 1
            local choice = ChoiceAt(roll, count)
            choice.name, choice.class, choice.roll = info.playerName, info.playerClass, info.roll
            choice.guid = not IsSecret(info.playerGUID) and info.playerGUID or nil
            choice.kind, choice.isOffSpec = states[info.state], info.state == NEED_OFFSPEC
            choice.isWinner, choice.isSelf = info.isWinner, info.isSelf
        end
    end
    Finish(roll, count, isDecided)
end

---@param encounterID integer
local function ReadEncounter(encounterID)
    ---@diagnostic disable-next-line: wrong-flavor-api
    local drops = C_LootHistory.GetSortedDropsForEncounter(encounterID) --[[@as SpoilsightHistoryDrop[]?]]
    for _, drop in ipairs(drops or {}) do
        ReadDrop(encounterID, drop)
    end
end

---Era's calls, which the types of the newer clients do not have.
---@return SpoilsightEraHistory
local function EraHistory()
    return C_LootHistory --[[@as SpoilsightEraHistory]]
end

---Reads the newest items of Era's list.
local function ReadList()
    local history = EraHistory()
    for index = 1, math.min(history.GetNumItems(), NEWEST) do
        local rollID, link, count, isDone, _, isMasterLoot = history.GetItem(index)
        local roll = link and not isMasterLoot and Take("roll" .. rollID, link, isDone)
        if roll then
            roll.rollID = rollID
            for player = 1, count do
                local choice = ChoiceAt(roll, player)
                local name, class, rollType, number, isWinner, isSelf = history.GetPlayerInfo(index, player)
                choice.name, choice.class, choice.roll = name or "", class or "", number
                choice.kind, choice.isWinner, choice.isSelf = rollType and rollTypes[rollType], isWinner, isSelf
            end
            Finish(roll, count, isDone)
        end
    end
end

---@param key string?
---@param unit string
local function NoteUnit(key, unit)
    if key and not Addon.IsSecret(key) then units[key] = unit end
end

---Finds out which unit everybody is now.
local function FindUnits()
    wipe(units)
    for _, unit in ipairs(Addon.GetGroupUnits()) do
        NoteUnit(UnitGUID(unit), unit)
        -- Era's list has names only.
        if Addon.isEra then
            local name, realm = UnitName(unit)
            ---@diagnostic disable-next-line: secret-comparison
            NoteUnit(name and realm and realm ~= "" and name .. "-" .. realm or name, unit)
        end
    end
end

---Sets what is odd about a choice; nothing when that cannot be worked out.
---@param roll SpoilsightGroupRoll
---@param choice SpoilsightRollChoice
local function Judge(roll, choice)
    choice.odd, choice.reason = nil, nil
    if choice.kind ~= choices.need then return end
    local ok, odd, reason = pcall(Addon.JudgeNeed, roll.itemID, roll.link, choice)
    if ok then
        choice.odd, choice.reason = odd, reason
    else
        Addon.Log("rolls", "need", tostring(odd))
    end
end

---Works out the units and what is odd, and draws it all. The first ninja of a roll is heard.
function Addon:UpdateGroupRolls()
    GivePlaces()
    FindUnits()
    for _, roll in ipairs(live) do
        for _, choice in ipairs(roll.choices) do
            choice.unit = choice.isSelf and "player" or units[choice.guid or choice.name]
            Judge(roll, choice)
            if choice.odd == self.needs.ninja and not roll.isHeard then
                roll.isHeard = true
                self.PlayNinjaSound()
            end
        end
    end
    self:DrawGroupRolls()
    self:QueueRolls(0)
end

---@return SpoilsightGroupRoll[]
function Addon.GetGroupRolls()
    return live
end

---Whether a result has been there long enough, so it fades away.
---@param roll SpoilsightGroupRoll
---@return boolean
function Addon.IsLeaving(roll)
    return roll.decidedAt ~= nil and GetTime() + MOMENT >= roll.decidedAt + STAY
end

---What the group chose for the roll of a window. Forever's history does not say which roll it is, so
---there it goes by the item: the one that still goes on when it dropped twice.
---@param rollID integer?
---@param link string?
---@return SpoilsightGroupRoll?
function Addon.FindGroupRoll(rollID, link)
    local itemID = Addon.LinkItem(link)
    ---@type SpoilsightGroupRoll?
    local found
    for _, roll in ipairs(live) do
        if roll.rollID then
            if roll.rollID == rollID then return roll end
        elseif roll.itemID == itemID and (not found or found.decidedAt) then
            found = roll
        end
    end
    return found
end

---Reads the history; what breaks in it is logged and costs only that update.
---@param Read fun(encounterID: integer)
---@return fun(event: string, encounterID: integer)
local function Reader(Read)
    ---@param _ string the event
    ---@param encounterID integer
    local function OnChange(_, encounterID)
        local ok, problem = pcall(Read, encounterID)
        if not ok then Addon.Log("rolls", "history", tostring(problem)) end
        Addon:UpdateGroupRolls()
    end
    return OnChange
end

function Addon:SetupGroupRolls()
    if Addon.isEra then
        local OnChange = Reader(ReadList)
        for _, event in ipairs({
            "LOOT_HISTORY_ROLL_CHANGED",
            "LOOT_HISTORY_ROLL_COMPLETE",
            "LOOT_HISTORY_FULL_UPDATE",
        }) do
            events:RegisterEvent(event, OnChange)
        end
    else
        events:RegisterEvent("LOOT_HISTORY_UPDATE_DROP", Reader(ReadEncounter))
    end
    events:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if #live > 0 then self:UpdateGroupRolls() end
    end)
end
