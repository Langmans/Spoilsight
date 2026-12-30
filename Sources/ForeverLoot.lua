local _, ns = ...

-- Loot and drop chances from LibForeverLoot (Forever), a library made for other addons. A dungeon, or
-- each wing of one, is a record with its bosses; a boss has creatures (npcIDs), loot { itemID, chance,
-- itemID, chance, … } with 0 for a chance not known, and seen: the kills those rest on. What several
-- bosses share and what ordinary mobs drop are records among the bosses, each with a kind of its own.

---@type Addon
local Addon = ns

---The kinds of record in a dungeon.
local kinds = { boss = "boss", rare = "rare", chest = "chest", shared = "shared", trash = "trash" }
local WORLD = "world" -- the kind of what is no dungeon or raid

---@type table<number|string, SpoilsightFoundBoss>?
local byKey

---@return LibForeverLoot?
local function Lib()
    return LibStub("LibForeverLoot-1.0", true) --[[@as LibForeverLoot?]]
end

---Whether a record is something to loot, with a page of its own.
---@param boss LibForeverLootBoss
---@return boolean
local function HasPage(boss)
    return boss.kind ~= kinds.shared and boss.kind ~= kinds.trash
end

---@param record LibForeverLootBoss
---@return number[]
local function Items(record)
    local items = {}
    for i = 1, #record.loot, 2 do
        items[#items + 1] = record.loot[i]
    end
    return items
end

---Adds the bosses of a dungeon or wing to an index. Which bosses share an item is only known of those
---that have nothing else.
---@param index table<number|string, SpoilsightFoundBoss>
---@param lib LibForeverLoot
---@param instance LibForeverLootInstance
local function AddInstance(index, lib, instance)
    local origins = Addon.NewOrigins()
    local shared = {}
    for _, record in ipairs(instance.bosses) do
        if record.kind == kinds.shared then shared = Items(record) end
        if record.kind == kinds.trash then Addon.AddOrigins(origins, Items(record)) end
    end
    local dungeon = lib:GetInstanceName(instance)
    for _, boss in ipairs(instance.bosses) do
        if HasPage(boss) then
            local name = lib:GetBossName(boss)
            local found = {
                name = name,
                dungeon = dungeon,
                items = boss.inShared and shared or Items(boss),
                origins = origins,
            }
            Addon.AddOrigins(origins, found.items, name)
            for _, key in ipairs(boss.creatures or { name }) do
                index[key] = found
            end
        end
    end
end

---@param key number|string
---@return SpoilsightFoundBoss?
local function GetBoss(key)
    if not byKey then
        local lib = Lib() --[[@as LibForeverLoot]]
        byKey = {}
        for _, instance in ipairs(lib:GetInstances()) do
            AddInstance(byKey, lib, instance)
        end
    end
    return byKey[key]
end

---Adds the bosses of a dungeon or wing to a list.
---@param bosses SpoilsightDungeonBoss[]
---@param lib LibForeverLoot
---@param instance LibForeverLootInstance
---@return SpoilsightDungeonBoss[] bosses
local function AddBosses(bosses, lib, instance)
    for _, boss in ipairs(instance.bosses) do
        if HasPage(boss) then
            local name = lib:GetBossName(boss)
            bosses[#bosses + 1] = {
                key = boss.creatures and boss.creatures[1] or name,
                name = name,
                rare = boss.kind ~= kinds.boss or nil,
            }
        end
    end
    return bosses
end

---@return boolean
local function IsUsable()
    return Lib() ~= nil
end

Addon:RegisterSource(Addon.sourceKinds.loot, {
    key = "foreverloot",
    name = "LibForeverLoot",
    addon = "LibForeverLoot",
    forever = true,
    priority = 2,
    IsUsable = IsUsable,
    GetBoss = GetBoss,
    GetDungeon = function(instanceID)
        local lib = Lib() --[[@as LibForeverLoot]]
        local wings = lib:GetInstancesForMap(instanceID)
        if not wings then return nil end
        ---@type SpoilsightDungeonBoss[]
        local bosses = {}
        for _, wing in
            ipairs(wings --[[@as LibForeverLootInstance[] ]])
        do
            AddBosses(bosses, lib, wing)
        end
        local name = #wings == 1 and lib:GetInstanceName(wings[1]) or GetRealZoneText(instanceID)
        return { name = name, bosses = bosses }
    end,
    GetDungeons = function()
        local lib = Lib() --[[@as LibForeverLoot]]
        ---@type SpoilsightListedDungeon[]
        local list = {}
        for _, instance in ipairs(lib:GetInstances()) do
            if instance.kind ~= WORLD then
                list[#list + 1] = {
                    name = lib:GetInstanceName(instance),
                    bosses = AddBosses({}, lib, instance),
                    minLevel = instance.minLevel,
                    maxLevel = instance.maxLevel,
                }
            end
        end
        return list
    end,
    GetEncounter = function(encounterID)
        local lib = Lib() --[[@as LibForeverLoot]]
        local boss = lib:GetBossByEncounter(encounterID)
        if not boss then return nil end
        return lib:GetBossName(boss), boss.creatures and boss.creatures[1]
    end,
})

Addon:RegisterSource(Addon.sourceKinds.rate, {
    key = "foreverloot",
    name = "LibForeverLoot",
    addon = "LibForeverLoot",
    forever = true,
    priority = 3, -- fewer kills for a boss than Forever Drop Tables has
    IsUsable = IsUsable,
    GetChance = function(npcID, itemID)
        local boss = (Lib() --[[@as LibForeverLoot]]):GetBossByCreature(npcID)
        if not boss then return nil end
        local loot = boss.loot
        for i = 1, #loot, 2 do
            if loot[i] == itemID and loot[i + 1] > 0 then return loot[i + 1], nil, boss.seen end
        end
        return nil
    end,
})
