local _, ns = ...

-- Loot and Classic drop chances from AtlasLoot (AtlasLootClassic, "AtlasLoot Forever"; Era and
-- Forever). Its dungeons are in a LoadOnDemand module, loaded the first time a boss is asked for.
-- AtlasLoot.ItemDB:Get(module) then holds per dungeon { name, items = { boss } }, a boss with an
-- npcID (a number or a list) and rows { position, itemID or a header } per difficulty.
-- AtlasLoot.Data.Droprate:GetData(npcID, itemID) has the chances, from Classic.

---@type Addon
local Addon = ns

local MODULE = "AtlasLootClassic_DungeonsAndRaids"
local ADDON = Addon.isEra and "AtlasLootClassic" or "AtlasLoot Forever"
local WORLD_BOSSES = "WorldBosses" -- the one page that is no dungeon
local RAID_LEVELS = { 60, 60, 60 } -- to enter, and the levels it is for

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
---@param trash table<string, true> the names of the pages with what ordinary mobs drop
---@return table<number, SpoilsightFoundBoss>
local function Index(module, trash)
    local index = {}
    for page, dungeon in pairs(module) do
        local bosses = type(dungeon) == "table" and dungeon.items
        local origins = Addon.NewOrigins()
        for place, boss in ipairs(type(bosses) == "table" and bosses or {}) do
            local ids = type(boss) == "table" and boss.npcID or nil
            if type(ids) == "number" then ids = { ids } end
            if type(ids) == "table" then
                local found = {
                    name = boss.name,
                    dungeon = dungeon.name,
                    items = BossItems(boss),
                    origins = origins,
                    page = page,
                    place = place,
                }
                Addon.AddOrigins(origins, found.items, boss.name)
                for _, npcID in ipairs(ids) do
                    index[npcID] = found
                end
            elseif type(boss) == "table" and trash[boss.name] then
                Addon.AddOrigins(origins, BossItems(boss))
            end
        end
    end
    return index
end

---Adds the bosses of a dungeon or wing to a list.
---@param bosses SpoilsightDungeonBoss[]
---@param dungeon AtlasLootDungeon
---@return SpoilsightDungeonBoss[] bosses
local function AddBosses(bosses, dungeon)
    for _, boss in ipairs(dungeon.items or {}) do
        local npcID = boss.npcID
        if type(npcID) == "table" then npcID = npcID[1] end
        if npcID and boss.name and not boss.ExtraList then
            bosses[#bosses + 1] = { key = npcID, name = boss.name, rare = boss.specialType == "rare" or nil }
        end
    end
    return bosses
end

---Every dungeon, wing and raid. A raid has no levels, and may have no name but its area's.
---@param module table<string, AtlasLootDungeon>
---@return SpoilsightListedDungeon[]
local function Dungeons(module)
    ---@type SpoilsightListedDungeon[]
    local list = {}
    for key, dungeon in pairs(module) do
        local isPage = type(dungeon) == "table" and key ~= WORLD_BOSSES
        local name = isPage and (dungeon.name or dungeon.MapID and C_Map.GetAreaInfo(dungeon.MapID))
        if name then
            local levels = dungeon.LevelRange or RAID_LEVELS
            list[#list + 1] =
                { name = name, bosses = AddBosses({}, dungeon), minLevel = levels[2], maxLevel = levels[3] }
        end
    end
    return list
end

---The bosses of an instance: those of every wing together, under the instance's own name.
---@param module table<string, AtlasLootDungeon>
---@param instanceID integer
---@return SpoilsightDungeon?
local function Dungeon(module, instanceID)
    ---@type string[]
    local wings = {}
    for key, dungeon in pairs(module) do
        if type(dungeon) == "table" and dungeon.InstanceID == instanceID then wings[#wings + 1] = key end
    end
    if #wings == 0 then return nil end
    table.sort(wings)
    ---@type SpoilsightDungeonBoss[]
    local bosses = {}
    for _, key in ipairs(wings) do
        AddBosses(bosses, module[key])
    end
    local name = #wings == 1 and module[wings[1]].name or GetRealZoneText(instanceID)
    return { name = name, bosses = bosses }
end

---@return boolean
local function IsUsable()
    return Atlas() ~= nil
end

---@param npcID number|string
---@return SpoilsightFoundBoss?
local function GetBoss(npcID)
    if not byNPC then
        local atlas = Atlas() --[[@as AtlasLootLib]]
        local module = Module(atlas)
        if not module then return nil end
        local names = atlas.Locales
        byNPC = Index(module, { [names["Trash"]] = true, [names["Trash Mobs"]] = true })
    end
    return byNPC[npcID]
end

---@return AtlasLootFrame?
local function GetWindow()
    local gui = (Atlas() --[[@as AtlasLootLib]]).GUI
    return gui and gui.frame
end

---Chooses the module, the dungeon and the boss, as its own "auto select" does. Its list has the
---dungeons of one game version only; without the dungeon the boss is left as it is.
---@param npcID number|string
local function ShowBoss(npcID)
    local boss, window = GetBoss(npcID), GetWindow()
    if not boss or not window then return end
    local selected = (Atlas() --[[@as AtlasLootLib]]).db.GUI.selected
    local page = boss.page --[[@as string]]
    if selected[1] ~= MODULE then window.moduleSelect:SetSelected(MODULE) end
    if selected[2] ~= page then window.subCatSelect:SetSelected(page) end
    if selected[2] == page then
        window.boss:SetSelected(boss.place --[[@as integer]])
    end
end

Addon:RegisterSource(Addon.sourceKinds.loot, {
    key = "atlasloot",
    name = "AtlasLoot",
    addon = ADDON,
    priority = 2,
    IsUsable = IsUsable,
    GetBoss = GetBoss,
    GetWindow = GetWindow,
    ShowBoss = ShowBoss,
    GetDungeon = function(instanceID)
        local module = Module(Atlas() --[[@as AtlasLootLib]])
        return module and Dungeon(module, instanceID)
    end,
    GetDungeons = function()
        return Dungeons(Module(Atlas() --[[@as AtlasLootLib]]) or {})
    end,
})

Addon:RegisterSource(Addon.sourceKinds.rate, {
    key = "atlasloot",
    name = "AtlasLoot (Classic)",
    addon = ADDON,
    priority = 4,
    IsUsable = IsUsable,
    GetChance = function(npcID, itemID)
        local atlas = Atlas() --[[@as AtlasLootLib]]
        Module(atlas)
        return atlas.Data.Droprate:GetData(npcID, itemID)
    end,
})
