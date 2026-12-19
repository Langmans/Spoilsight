local _, ns = ...

-- What each dungeon has for the player, for the list (UI\Dungeons.lua): the wanted items, the
-- upgrades, and what is for the player at all. That is a thousand items or more, each with a tooltip
-- to read and an addon to ask, so the counting is spread over the frames, boss by boss.

---@type Addon
local Addon = ns

local BUDGET = 5 -- milliseconds a frame
-- Items the game still loads and upgrades not known yet are asked for again, until this many rounds in
-- a row bring nothing new: Pawn answers a few items each quarter of a second.
local RETRY_DELAY, MAX_IDLE = 0.3, 12

---The counted dungeons, by name; an old count stays until the new one is done.
---@type table<string, SpoilsightTally>
local tallies = {}

---The dungeons still to count, the last one first, and how far that one is.
---@type SpoilsightListedDungeon[]
local queue = {}
---@type SpoilsightTally?
local current
local nextBoss = 1

---The ones to count again, for what was not known.
---@type SpoilsightListedDungeon[]
local unsure = {}
---How many items were not known in this round and in the one before, and the rounds without news.
local unknown, lastUnknown, idle = 0, math.huge, 0
local isFirstRound = true
---What the upgrade addon said in this count, so it is asked once for each item.
---@type table<integer, boolean>
local answers = {}

---The count that goes on: a timer of an older one does nothing.
local serial = 0

---The items of the dungeon being counted that were there before, as bosses can share one.
---@type table<integer, true>
local seen = {}

---"13-20", or "60".
---@param dungeon SpoilsightListedDungeon
---@return string
function Addon.LevelText(dungeon)
    local low, high = dungeon.minLevel, dungeon.maxLevel
    return low == high and tostring(low) or low .. "-" .. high
end

---What a dungeon has for the player, as last counted.
---@param name string
---@return SpoilsightTally?
function Addon:GetTally(name)
    return tallies[name]
end

---Whether the first count still goes on; a later one only fills in what was not known.
---@return boolean
function Addon:IsCounting()
    return isFirstRound and #queue > 0
end

---@param tally SpoilsightTally
---@param item SpoilsightLootItem
---@param boss string
local function CountItem(tally, item, boss)
    local itemID = item.itemID
    if seen[itemID] then return end
    seen[itemID] = true
    local isWanted = Addon:IsWanted(itemID)
    local isForPlayer, isKnown = Addon:IsForPlayer(itemID)
    local isUpgrade = answers[itemID]
    if isUpgrade == nil and isKnown then
        isUpgrade = Addon:GetUpgrade(itemID)
        answers[itemID] = isUpgrade
    end
    if isUpgrade == nil then
        tally.isUnsure = true
        unknown = unknown + 1
    end
    if isForPlayer and isKnown then tally.mine = tally.mine + 1 end
    if isWanted then tally.wanted = tally.wanted + 1 end
    if isUpgrade then tally.upgrades = tally.upgrades + 1 end
    if isWanted or isUpgrade then
        tally.finds[#tally.finds + 1] =
            { itemID = itemID, boss = boss, chance = item.chance, isWanted = isWanted, isUpgrade = isUpgrade == true }
    end
end

---Counts the next boss of the queue.
---@return boolean isDone a dungeon is done with it
local function CountBoss()
    local dungeon = queue[#queue]
    if not current then
        current = { wanted = 0, upgrades = 0, mine = 0, finds = {}, isUnsure = false }
        nextBoss = 1
        wipe(seen)
    end
    local boss = dungeon.bosses[nextBoss]
    local loot = Addon:GetBossLoot(boss.key)
    for _, item in ipairs(loot and loot.items or {}) do
        CountItem(current, item, boss.name)
    end
    nextBoss = nextBoss + 1
    if dungeon.bosses[nextBoss] then return false end
    tallies[dungeon.name] = current
    if current.isUnsure then unsure[#unsure + 1] = dungeon end
    queue[#queue], current = nil, nil
    return true
end

---Counts for one frame's share, and draws the list when a dungeon is done.
local function Run()
    local number, stop, hasNew = serial, debugprofilestop() + BUDGET, false
    while #queue > 0 do
        hasNew = CountBoss() or hasNew
        if debugprofilestop() >= stop then break end
    end
    if hasNew then Addon:UpdateDungeons() end
    local isRoundDone = #queue == 0
    if isRoundDone then
        idle = unknown < lastUnknown and 0 or idle + 1
        if unknown == 0 or idle >= MAX_IDLE then return end
        lastUnknown, unknown, isFirstRound = unknown, 0, false
        queue, unsure = unsure, queue
    end
    C_Timer.After(isRoundDone and RETRY_DELAY or 0, function()
        if number == serial then Run() end
    end)
end

---Counts these dungeons, in place of what was still being counted.
---@param dungeons SpoilsightListedDungeon[]
function Addon:CountDungeons(dungeons)
    self:StopCounting()
    for i = #dungeons, 1, -1 do
        queue[#queue + 1] = dungeons[i]
    end
    Run()
end

function Addon:StopCounting()
    serial = serial + 1
    current, isFirstRound = nil, true
    unknown, lastUnknown, idle = 0, math.huge, 0
    wipe(queue)
    wipe(unsure)
    wipe(answers)
end
