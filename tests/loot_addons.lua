-- Stand-ins for the addons the sources read (Sources\), in the shape those addons leave their data.
-- All three know Faldrim Anvilmar (261306) in the Hall of Thanes (instance 3065).

local M = {}

---ForeverDungeonJournal's namespace as its Data\ files leave it: bosses with npcID and loot rows,
---shared loot through GetBossSharedLoot, and the tables from the game's instance and encounter IDs.
local function FakeDungeonJournal()
    local fdj = {
        opened = {},
        DB = {
            ["Hall of Thanes"] = {
                level = "13-20",
                bosses = {
                    {
                        name = "Faldrim Anvilmar",
                        npcID = 261306,
                        loot = {
                            { 270227, "Ephemeral Choker", "Neck", 3 },
                            { 271096, "Aetherwisp Bracers", "Wrist, Cloth", 3 },
                        },
                    },
                    { name = "Plunder", npcID = 261311, rare = true, loot = { { 270228, "Golemheart Stave" } } },
                    -- The journal has no npcID for a few bosses: those go by their name.
                    { name = "Magmatus", loot = { { 270230, "Kindlegem Girdle", "Waist, Mail", 3 } } },
                    { name = "Trash", trash = true, loot = { { 1, "Trash drop" } } },
                    { name = "Magmatus's Guard", npcID = 5713, childOf = "Magmatus" },
                },
            },
            ["Monastery: Library"] = {
                level = "33-41",
                bosses = {
                    { name = "Houndmaster", npcID = 3974, loot = { { 7710, "Loksey's Stick" } } },
                    { name = "Summoned", npcID = 3975, trackerHidden = true },
                },
            },
            ["Monastery: Armory"] = { level = "36-44", bosses = { { name = "Herod", npcID = 3976 } } },
            -- The journal's own page with what a search found.
            __SEARCH__ = { bosses = { { name = "Found", npcID = 1 } } },
        },
        INSTANCE_ID_TO_DUNGEON = { [3065] = "Hall of Thanes", [189] = "Monastery" },
        RUNLOG_ENCOUNTERS = {
            [9001] = { "Hall of Thanes", "Faldrim Anvilmar" },
            [9003] = { "Hall of Thanes", "Magmatus" },
        },
    }
    function fdj.GetBossSharedLoot(dungeon, boss)
        if dungeon == "Hall of Thanes" and boss.name == "Faldrim Anvilmar" then
            return { { 252512, "Brawler's Leather Helm", "Head, Leather", 3 } }
        end
    end
    -- Which wing of an instance with several the player is in: fdj.wing, nil when not known yet.
    fdj.wing = "Monastery: Library"
    function fdj.CurrentDungeon()
        return select(8, GetInstanceInfo()) == 189 and fdj.wing or nil
    end
    function fdj.OpenItemSource(itemID)
        fdj.opened[#fdj.opened + 1] = itemID
        return true
    end
    return fdj
end

---AtlasLoot with its dungeon module unloaded until LoadAddOn: then ItemDB holds the module's
---contents, bosses with npcID (a number or a list) and rows per difficulty, and Droprate the
---Classic chances.
---@param client table
local function FakeAtlasLoot(client)
    local storage = {}
    local atlas = {
        Locales = { Trash = "Trash", ["Trash Mobs"] = "Trash Mobs" },
        ItemDB = {
            Get = function(_, name)
                return storage[name]
            end,
        },
        Data = {
            Droprate = {
                GetData = function(_, npcID, itemID)
                    return npcID == 261306 and itemID == 271096 and 12.5 or nil
                end,
            },
        },
    }
    client.loaded = {}
    C_AddOns.LoadAddOn = function(name)
        client.loaded[#client.loaded + 1] = name
        storage[name] = {
            __atlaslootdata = {},
            HallOfThanes = {
                name = "Hall of Thanes",
                InstanceID = 3065,
                LevelRange = { 10, 13, 18 },
                items = {
                    {
                        name = "Faldrim (AtlasLoot)",
                        npcID = 261306,
                        [1] = { { 1, 271096 }, { 2, 271099 }, { 16, "INV_Box_01", nil, "Forever" } },
                    },
                    { name = "Twins", npcID = { 500, 501 }, specialType = "rare", [1] = { { 1, 1111 } } },
                    { name = "Trash", ExtraList = true, [1] = { { 1, 1 }, { 2, 1111 } } },
                },
            },
            -- Two wings of one instance.
            MonasteryLibrary = {
                name = "Monastery - Library",
                InstanceID = 189,
                LevelRange = { 20, 29, 39 },
                items = { { name = "Houndmaster", npcID = 3974, [1] = { { 1, 7710 } } } },
            },
            MonasteryArmory = {
                name = "Monastery - Armory",
                InstanceID = 189,
                LevelRange = { 20, 32, 42 },
                items = { { name = "Herod", npcID = 3976, [1] = { { 1, 7717 } } } },
            },
            -- A raid has no name of its own and no levels; world bosses are in no dungeon.
            MoltenCore = {
                MapID = 2717,
                InstanceID = 409,
                items = { { name = "Lucifron", npcID = 12118, [1] = { { 1, 16800 } } } },
            },
            WorldBosses = { name = "World Bosses", items = { { name = "Azuregos", npcID = 6109, [1] = { { 1, 2 } } } } },
        }
        return true
    end
    return atlas
end

---LootDBLua's public API: the drops of a mob, best first, with drops and kills.
local function FakeLootDB()
    return {
        GetMobDrops = function(npcID)
            if npcID ~= 261306 then return nil end
            return {
                { itemID = 270227, chancePercent = 8.4, drops = 21, trials = 250 },
                { itemID = 271096, chancePercent = 3, drops = 1, trials = 30 },
            }
        end,
    }
end

---SourceSeekDB's public API: one source's chance for an item, with the drops and the samples.
local function FakeSourceSeek()
    return {
        GetDropChance = function(_, itemID, kind, id)
            if kind == "npc" and id == 261306 and itemID == 270227 then return 19.28, 966, 5011 end
        end,
    }
end

---LibForeverLoot's records: a boss's loot as { itemID, chance, … }, 0 for not known, with the kills in
---`seen`; the shared loot and that of ordinary mobs as records of their own.
local FOREVER_LOOT = {
    {
        map = 3065,
        name = "Hall of Thanes",
        kind = "dungeon",
        lfg = { 1984 },
        minLevel = 13,
        maxLevel = 20,
        bosses = {
            {
                kind = "boss",
                name = "Faldrim Anvilmar",
                encounter = 9001,
                creatures = { 261306 },
                seen = 24,
                loot = { 270227, 33.3, 271096, 0, 1, 0 },
            },
            { kind = "rare", name = "Plunder", creatures = { 261311 }, seen = 6, loot = { 270228, 66.7 } },
            { kind = "chest", name = "Tribute", objects = { 179564 }, seen = 1, loot = { 3001, 0 } },
            { kind = "boss", name = "Cinder", creatures = { 601 }, seen = 3, inShared = true, loot = {} },
            { kind = "boss", name = "Bolt", creatures = { 602 }, inShared = true, loot = {} },
            { kind = "trash", name = "Trash", loot = { 1, 28.57 } },
            { kind = "shared", name = "Shared", loot = { 2001, 100, 2002, 0 } },
        },
    },
    {
        map = 189,
        name = "Library",
        kind = "dungeon",
        lfg = { 1 },
        minLevel = 33,
        maxLevel = 41,
        bosses = {
            { kind = "boss", name = "Houndmaster", creatures = { 502, 503 }, loot = { 7710, 0, 1111, 0 } },
        },
    },
    {
        map = 189,
        name = "Armory",
        kind = "dungeon",
        lfg = { 2 },
        minLevel = 36,
        maxLevel = 44,
        bosses = { { kind = "boss", name = "Herod", creatures = { 3976 }, loot = { 7717, 0 } } },
    },
    {
        map = 0,
        name = "Azshara",
        kind = "world",
        lfg = {},
        minLevel = 60,
        maxLevel = 60,
        bosses = { { kind = "boss", name = "Azuregos", creatures = { 6109 }, loot = { 2, 0 } } },
    },
}

local FOREVER_LOOT_LIB = "LibForeverLoot-1.0"

---Takes the real LibForeverLoot, which the addon brings on Forever, out of the client that is there now.
local function RemoveForeverLoot()
    LibStub.libs[FOREVER_LOOT_LIB], LibStub.minors[FOREVER_LOOT_LIB] = nil, nil
end

---A stand-in for LibForeverLoot, in the client that is there now.
local function AddForeverLoot()
    local lib = LibStub:NewLibrary(FOREVER_LOOT_LIB, 1)
    function lib:GetInstances()
        return FOREVER_LOOT
    end
    function lib:GetInstancesForMap(mapID)
        local wings = {}
        for _, instance in ipairs(FOREVER_LOOT) do
            if instance.map == mapID then wings[#wings + 1] = instance end
        end
        return wings[1] and wings or nil
    end
    ---The first boss with this in a field.
    local function Find(field, value)
        for _, instance in ipairs(FOREVER_LOOT) do
            for _, boss in ipairs(instance.bosses) do
                local has = boss[field]
                if has == value or type(has) == "table" and tContains(has, value) then return boss, instance end
            end
        end
    end
    function lib:GetBossByCreature(npcID)
        return Find("creatures", npcID)
    end
    function lib:GetBossByEncounter(encounterID)
        return Find("encounter", encounterID)
    end
    function lib:GetInstanceName(instance)
        return instance.map == 3065 and instance.name .. " (local)" or instance.name
    end
    function lib:GetBossName(boss)
        return boss.encounter and "Faldrim (local)" or boss.name
    end
end

---The client clientWith made last.
---@type table
local current

---@return table Addon that client's
function M.addon()
    return current.Addon
end

---A logged-in client with the source addons asked for.
---@param with table<string, boolean|string> fdj, atlasloot, lootdb, sourceseek, foreverloot ("real": not the stand-in)
---@param opts table? NewClient options
---@return table client
function M.clientWith(with, opts)
    local client = NewClient(opts):login()
    current = client
    _G.ForeverDungeonJournal_NS = with.fdj and FakeDungeonJournal() or nil
    _G.AtlasLoot = with.atlasloot and FakeAtlasLoot(client) or nil
    _G.LootDBLua = with.lootdb and FakeLootDB() or nil
    _G.SourceSeekDB = with.sourceseek and FakeSourceSeek() or nil
    if with.foreverloot ~= "real" then RemoveForeverLoot() end
    if with.foreverloot == true then AddForeverLoot() end
    return client
end

---Takes the stand-ins away, after each test.
function M.remove()
    _G.ForeverDungeonJournal_NS, _G.AtlasLoot, _G.DLAPI = nil, nil, nil
    _G.LootDBLua, _G.SourceSeekDB, _G.DropTablesData = nil, nil, nil
end

return M
