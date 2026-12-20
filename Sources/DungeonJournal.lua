local _, ns = ...

-- Loot from Exehn's Dungeon Journal (ForeverDungeonJournal, Forever only). It has no API: its
-- namespace ForeverDungeonJournal_NS holds DB[dungeon].bosses = { name, npcID, loot = { {itemID,
-- name, type, quality} } }, plus loot several bosses share through GetBossSharedLoot. Indexed
-- once, by npcID, or by name for the few bosses without one.

---@type Addon
local Addon = ns

---@type table<number|string, SpoilsightFoundBoss>?
local byKey

---The journal's namespace, when it is loaded and has its data.
---@return ForeverDungeonJournalNS?
local function Journal()
    local fdj = ForeverDungeonJournal_NS
    return type(fdj) == "table" and type(fdj.DB) == "table" and fdj or nil
end

---The item IDs of a list of loot rows, added to items.
---@param items number[]
---@param rows ForeverDungeonJournalRow[]?
local function AddRows(items, rows)
    if type(rows) ~= "table" then return end
    for _, row in ipairs(rows) do
        ---@type number|string|nil
        local itemID = type(row) == "table" and row[1] or nil
        if type(itemID) == "number" then items[#items + 1] = itemID end
    end
end

---Every boss of the journal by its key.
---@param fdj ForeverDungeonJournalNS
---@return table<number|string, SpoilsightFoundBoss>
local function Index(fdj)
    local index = {}
    for dungeonName, dungeon in pairs(fdj.DB) do
        local bosses = type(dungeon) == "table" and dungeon.bosses
        local origins = Addon.NewOrigins()
        for place, boss in ipairs(type(bosses) == "table" and bosses or {}) do
            local key = boss.npcID or boss.name
            if key then
                local items = {}
                AddRows(items, boss.loot)
                if fdj.GetBossSharedLoot then AddRows(items, fdj.GetBossSharedLoot(dungeonName, boss)) end
                if not boss.recipeTab then Addon.AddOrigins(origins, items, not boss.trash and boss.name or nil) end
                index[key] = {
                    name = boss.name,
                    dungeon = dungeonName,
                    items = items,
                    origins = origins,
                    page = dungeonName,
                    place = place,
                }
            end
        end
    end
    return index
end

---The journal's name for an instance. One with several wings only has one for the player's own.
---@param fdj ForeverDungeonJournalNS
---@param instanceID integer
---@return string?
local function DungeonName(fdj, instanceID)
    local name = fdj.INSTANCE_ID_TO_DUNGEON[instanceID]
    if name and fdj.DB[name] then return name end
    if select(8, GetInstanceInfo()) == instanceID then return fdj.CurrentDungeon() end
    return nil
end

---@param dungeon ForeverDungeonJournalDungeon
---@return SpoilsightDungeonBoss[]
local function Bosses(dungeon)
    ---@type SpoilsightDungeonBoss[]
    local bosses = {}
    for _, boss in ipairs(dungeon.bosses or {}) do
        -- trackerHidden: summoned for a quest, so there only sometimes.
        if not (boss.trash or boss.recipeTab or boss.childOf) then
            bosses[#bosses + 1] = {
                key = boss.npcID or boss.name,
                name = boss.name,
                rare = (boss.rare or boss.optional or boss.trackerHidden) and true or nil,
            }
        end
    end
    return bosses
end

---@param key number|string
---@return SpoilsightFoundBoss?
local function GetBoss(key)
    byKey = byKey or Index(Journal() --[[@as ForeverDungeonJournalNS]])
    return byKey[key]
end

Addon:RegisterSource(Addon.sourceKinds.loot, {
    key = "fdj",
    name = "Dungeon Journal",
    addon = "Exehn's Dungeon Journal",
    forever = true,
    priority = 1,
    IsUsable = function()
        return Journal() ~= nil
    end,
    GetBoss = GetBoss,
    GetDungeon = function(instanceID)
        local fdj = Journal() --[[@as ForeverDungeonJournalNS]]
        local name = DungeonName(fdj, instanceID)
        return name and { name = name, bosses = Bosses(fdj.DB[name]) }
    end,
    GetDungeons = function()
        ---@type SpoilsightListedDungeon[]
        local list = {}
        for name, dungeon in
            pairs((Journal() --[[@as ForeverDungeonJournalNS]]).DB)
        do
            -- "13-20", or "60" for a raid; its page with what a search found has none.
            local low, high = (dungeon.level or ""):match("^(%d+)%-?(%d*)$")
            if low then
                local minLevel = tonumber(low) --[[@as integer]]
                local maxLevel = tonumber(high) or minLevel --[[@as integer]]
                list[#list + 1] = { name = name, bosses = Bosses(dungeon), minLevel = minLevel, maxLevel = maxLevel }
            end
        end
        return list
    end,
    GetEncounter = function(encounterID)
        local fdj = Journal() --[[@as ForeverDungeonJournalNS]]
        local encounter = fdj.RUNLOG_ENCOUNTERS[encounterID]
        return encounter and encounter[2]
    end,
    OpenItem = function(itemID)
        local fdj = Journal() --[[@as ForeverDungeonJournalNS]]
        fdj.OpenItemSource(itemID)
    end,
    GetWindow = function()
        return ForeverDungeonJournalFrame
    end,
    ShowBoss = function(key)
        local boss = GetBoss(key)
        if not boss then return end
        local fdj = Journal() --[[@as ForeverDungeonJournalNS]]
        fdj.OpenBossPage(boss.page --[[@as string]], boss.place --[[@as integer]])
    end,
})
