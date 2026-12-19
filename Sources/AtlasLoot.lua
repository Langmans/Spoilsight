local _, ns = ...

-- Loot and Classic drop chances from AtlasLoot (AtlasLootClassic, "AtlasLoot Forever"; Era and
-- Forever). Its dungeons are in a LoadOnDemand module, loaded the first time a boss is asked for.
-- AtlasLoot.ItemDB:Get(module) then holds per dungeon { name, items = { boss } }, a boss with an
-- npcID (a number or a list) and rows { position, itemID or a header } per difficulty.
-- AtlasLoot.Data.Droprate:GetData(npcID, itemID) has the chances, from Classic.

---@type Addon
local Addon = ns

local MODULE = "AtlasLootClassic_DungeonsAndRaids"

---@type table<number, SpoilsightFoundBoss>?
local byNPC

---AtlasLoot, when it is loaded.
---@return AtlasLootLib?
local function Atlas()
    local atlas = AtlasLoot
    return type(atlas) == "table" and type(atlas.ItemDB) == "table" and atlas or nil
end

---The dungeon module's contents, loaded on first use.
---@param atlas AtlasLootLib
---@return table<string, AtlasLootDungeon>?
local function Module(atlas)
    if not atlas.ItemDB:Get(MODULE) then C_AddOns.LoadAddOn(MODULE) end
    return atlas.ItemDB:Get(MODULE)
end

---The item IDs of every difficulty of a boss, each once, in the order AtlasLoot lists them.
---@param boss AtlasLootBoss
---@return number[]
local function BossItems(boss)
    local items, seen = {}, {}
    for difficulty = 1, table.maxn(boss) do
        ---@type AtlasLootRow[]
        local rows = type(boss[difficulty]) == "table" and boss[difficulty] or {}
        for _, row in ipairs(rows) do
            ---@type number|string|nil
            local itemID = type(row) == "table" and row[2] or nil
            if type(itemID) == "number" and not seen[itemID] then
                seen[itemID] = true
                items[#items + 1] = itemID
            end
        end
    end
    return items
end

---npcID -> boss, built from the whole module. A boss with several npcIDs is found by each.
---@param module table<string, AtlasLootDungeon>
---@return table<number, SpoilsightFoundBoss>
local function Index(module)
    local index = {}
    for _, dungeon in pairs(module) do
        local bosses = type(dungeon) == "table" and dungeon.items
        for _, boss in ipairs(type(bosses) == "table" and bosses or {}) do
            local ids = type(boss) == "table" and boss.npcID or nil
            if type(ids) == "number" then ids = { ids } end
            if type(ids) == "table" then
                local found = { name = boss.name, dungeon = dungeon.name, items = BossItems(boss) }
                for _, npcID in ipairs(ids) do
                    index[npcID] = found
                end
            end
        end
    end
    return index
end

---@return boolean
local function IsAvailable()
    return Atlas() ~= nil
end

Addon:RegisterSource(Addon.sourceKinds.loot, {
    key = "atlasloot",
    name = "AtlasLoot",
    priority = 2,
    IsAvailable = IsAvailable,
    GetBoss = function(npcID)
        if not byNPC then
            local module = Module(Atlas() --[[@as AtlasLootLib]])
            if not module then return nil end
            byNPC = Index(module)
        end
        return byNPC[npcID]
    end,
})

Addon:RegisterSource(Addon.sourceKinds.rate, {
    key = "atlasloot",
    name = "AtlasLoot (Classic)",
    priority = 2,
    IsAvailable = IsAvailable,
    GetChance = function(npcID, itemID)
        local atlas = Atlas() --[[@as AtlasLootLib]]
        Module(atlas)
        return atlas.Data.Droprate:GetData(npcID, itemID)
    end,
})
