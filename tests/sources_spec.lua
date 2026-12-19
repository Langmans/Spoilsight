-- The loot and rate sources (Core\Sources.lua, Sources\): every checked source that is installed is
-- asked, the items merged by itemID, the drop chance from the first rate source that has one.

local ATLASLOOT_MODULE = "AtlasLootClassic_DungeonsAndRaids"

---ForeverDungeonJournal's namespace as its Data\ files leave it: bosses with npcID and loot rows,
---shared loot through GetBossSharedLoot.
local function FakeDungeonJournal()
    local fdj = {
        opened = {},
        DB = {
            ["Hall of Thanes"] = {
                bosses = {
                    {
                        name = "Faldrim Anvilmar",
                        npcID = 261306,
                        loot = {
                            { 270227, "Ephemeral Choker", "Neck", 3 },
                            { 271096, "Aetherwisp Bracers", "Wrist, Cloth", 3 },
                        },
                    },
                    -- No npcID: it cannot be matched, so it is left out.
                    { name = "Magmatus", loot = { { 270230, "Kindlegem Girdle", "Waist, Mail", 3 } } },
                },
            },
        },
    }
    function fdj.GetBossSharedLoot(dungeon, boss)
        if dungeon == "Hall of Thanes" and boss.name == "Faldrim Anvilmar" then
            return { { 252512, "Brawler's Leather Helm", "Head, Leather", 3 } }
        end
    end
    function fdj.OpenItemSource(itemID)
        fdj.opened[#fdj.opened + 1] = itemID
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
                items = {
                    {
                        name = "Faldrim (AtlasLoot)",
                        npcID = 261306,
                        [1] = { { 1, 271096 }, { 2, 271099 }, { 16, "INV_Box_01", nil, "Forever" } },
                    },
                    { name = "Twins", npcID = { 500, 501 }, [1] = { { 1, 1111 } } },
                },
            },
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

---A logged-in client with the source addons asked for.
---@param with table<string, boolean> fdj, atlasloot, lootdb
---@param opts table? NewClient options
---@return table client
local function clientWith(with, opts)
    local client = NewClient(opts):login()
    _G.ForeverDungeonJournal_NS = with.fdj and FakeDungeonJournal() or nil
    _G.AtlasLoot = with.atlasloot and FakeAtlasLoot(client) or nil
    _G.LootDBLua = with.lootdb and FakeLootDB() or nil
    return client
end

---The item IDs of a boss's loot, in order.
---@param boss table?
---@return number[]
local function ids(boss)
    local list = {}
    for i, item in ipairs(boss and boss.items or {}) do
        list[i] = item.itemID
    end
    return list
end

---The item of a boss's loot with this ID.
---@param boss table
---@param itemID number
---@return table?
local function item(boss, itemID)
    for _, entry in ipairs(boss.items) do
        if entry.itemID == itemID then return entry end
    end
end

describe("the loot sources", function()
    after_each(function()
        _G.ForeverDungeonJournal_NS, _G.AtlasLoot, _G.LootDBLua, _G.DLAPI = nil, nil, nil, nil
    end)

    it("know nothing without a loot addon", function()
        local client = clientWith({})
        assert.is_nil(client.Addon:GetBossLoot(261306))
        local keys = {}
        for _, source in ipairs(client.Addon:GetSources("loot")) do
            keys[#keys + 1] = source.key
            assert.is_false(source.IsAvailable())
        end
        assert.are.same({ "fdj", "atlasloot" }, keys)
    end)

    it("give a boss's loot from the Dungeon Journal, shared loot included, by npcID", function()
        local boss = clientWith({ fdj = true }).Addon:GetBossLoot(261306)
        assert.are.equal("Faldrim Anvilmar", boss.name)
        assert.are.equal("Hall of Thanes", boss.dungeon)
        assert.are.same({ 270227, 271096, 252512 }, ids(boss))
        assert.are.equal("fdj", boss.items[1].source)
    end)

    it("load AtlasLoot's dungeon module once, and know every npcID of a boss", function()
        local client = clientWith({ atlasloot = true })
        local addon = client.Addon
        assert.are.same({ 271096, 271099 }, ids(addon:GetBossLoot(261306)))
        assert.are.same({ 1111 }, ids(addon:GetBossLoot(501)))
        assert.are.equal("Twins", addon:GetBossLoot(500).name)
        assert.are.same({ ATLASLOOT_MODULE }, client.loaded)
    end)

    it("merge by itemID: each item once, from the first source in the order that has it", function()
        local boss = clientWith({ fdj = true, atlasloot = true }).Addon:GetBossLoot(261306)
        assert.are.same({ 270227, 271096, 252512, 271099 }, ids(boss))
        assert.are.equal("Faldrim Anvilmar", boss.name)
        local both = item(boss, 271096)
        assert.are.equal("fdj", both.source)
        assert.are.same({ fdj = true, atlasloot = true }, both.sources)
        assert.are.equal("atlasloot", item(boss, 271099).source)
    end)

    it("follow the player's order and checkboxes", function()
        local addon = clientWith({ fdj = true, atlasloot = true }).Addon
        addon:GetBossLoot(261306)
        addon:MoveSource("loot", "atlasloot", -1)
        local boss = addon:GetBossLoot(261306)
        assert.are.equal("Faldrim (AtlasLoot)", boss.name)
        assert.are.same({ 271096, 271099, 270227, 252512 }, ids(boss))
        addon:SetSourceOn("loot", "atlasloot", false)
        assert.are.same({ 270227, 271096, 252512 }, ids(addon:GetBossLoot(261306)))
        assert.is_false(addon:IsSourceOn("loot", "atlasloot"))
        addon:MoveSource("loot", "gone", 1)
        assert.are.equal("atlasloot", addon:GetSources("loot")[1].key)
    end)

    it("follow the profile when it changes", function()
        local addon = clientWith({ fdj = true, atlasloot = true }).Addon
        addon:SetSourceOn("loot", "atlasloot", false)
        assert.are.same({ 270227, 271096, 252512 }, ids(addon:GetBossLoot(261306)))
        addon.db:SetProfile("other")
        assert.are.same({ 270227, 271096, 252512, 271099 }, ids(addon:GetBossLoot(261306)))
    end)

    it("leave out a source that fails, and log why", function()
        local lines = {}
        _G.DLAPI = {
            DebugLog = function(_, pattern, text)
                lines[#lines + 1] = pattern:format(text)
            end,
        }
        local client = clientWith({ fdj = true, atlasloot = true })
        _G.ForeverDungeonJournal_NS.GetBossSharedLoot = function()
            error("changed")
        end
        assert.are.same({ 271096, 271099 }, ids(client.Addon:GetBossLoot(261306)))
        assert.are.same({}, client.errors)
        assert.truthy(lines[1]:find("^WARN~sources~", 1))
        assert.truthy(lines[1]:find("fdj", 1, true))
    end)

    it("ignore data in a shape they do not know", function()
        local client = clientWith({ fdj = true })
        _G.ForeverDungeonJournal_NS.DB = "not a table"
        assert.is_nil(client.Addon:GetBossLoot(261306))
        assert.are.same({}, client.errors)
        -- A source answering in the wrong shape counts as not knowing the boss.
        local addon = clientWith({ atlasloot = true }).Addon
        addon:GetSources("loot")[2].GetBoss = function()
            return { name = "no items" }
        end
        assert.is_nil(addon:GetBossLoot(261306))
    end)

    for name, era in pairs(CLIENTS) do
        it("work the same on each client: " .. name, function()
            local boss = clientWith({ atlasloot = true }, { era = era }).Addon:GetBossLoot(261306)
            assert.are.same({ 271096, 271099 }, ids(boss))
        end)
    end
end)

describe("the drop chances", function()
    after_each(function()
        _G.ForeverDungeonJournal_NS, _G.AtlasLoot, _G.LootDBLua = nil, nil, nil
    end)

    it("come from the first rate source that has one, with its drops and kills", function()
        local boss = clientWith({ fdj = true, atlasloot = true, lootdb = true }).Addon:GetBossLoot(261306)
        local choker, bracers, helm = item(boss, 270227), item(boss, 271096), item(boss, 252512)
        assert.are.same({ 8.4, 21, 250, "lootdb" }, { choker.chance, choker.drops, choker.kills, choker.rateSource })
        assert.are.same({ 3, 1, 30, "lootdb" }, { bracers.chance, bracers.drops, bracers.kills, bracers.rateSource })
        assert.is_nil(helm.chance)
        assert.is_nil(helm.rateSource)
    end)

    it("prefer a source with a solid chance over one that rests on a few kills", function()
        local client = clientWith({ fdj = true, atlasloot = true, lootdb = true })
        _G.LootDBLua.GetMobDrops = function()
            return {
                { itemID = 271096, chancePercent = 50, drops = 1, trials = 2 },
                { itemID = 270227, chancePercent = 100, drops = 1, trials = 1 },
            }
        end
        local boss = client.Addon:GetBossLoot(261306)
        local bracers, choker = item(boss, 271096), item(boss, 270227)
        assert.are.same({ 12.5, "atlasloot" }, { bracers.chance, bracers.rateSource })
        assert.is_nil(bracers.kills)
        -- No other source has one: better a thin chance than none.
        assert.are.same({ 100, 1, "lootdb" }, { choker.chance, choker.kills, choker.rateSource })
    end)

    it("fall back to the next source when the first is unchecked", function()
        local addon = clientWith({ fdj = true, atlasloot = true, lootdb = true }).Addon
        addon:SetSourceOn("rate", "lootdb", false)
        local bracers = item(addon:GetBossLoot(261306), 271096)
        assert.are.same({ 12.5, "atlasloot" }, { bracers.chance, bracers.rateSource })
        assert.is_nil(bracers.kills)
    end)

    it("are listed LootDBLua first, then AtlasLoot", function()
        local keys = {}
        for _, source in ipairs(clientWith({}).Addon:GetSources("rate")) do
            keys[#keys + 1] = source.key
        end
        assert.are.same({ "lootdb", "atlasloot" }, keys)
    end)
end)

describe("the sources' options", function()
    after_each(function()
        _G.ForeverDungeonJournal_NS, _G.AtlasLoot, _G.LootDBLua = nil, nil, nil
    end)

    ---The options of one kind of source, as AceConfig gets them.
    ---@param kind string
    ---@return table
    local function group(kind)
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.sources.args[kind]
    end

    it("have a checkbox per source, greyed out when its addon is not installed", function()
        clientWith({ atlasloot = true })
        local loot = group("loot").args
        assert.is_true(loot.fdj.disabled())
        assert.are.equal(LibStub("AceLocale-3.0"):GetLocale(TOC_NAME).SOURCE_MISSING, loot.fdj.desc())
        assert.is_false(loot.atlasloot.disabled())
        assert.is_nil(loot.atlasloot.desc())
        assert.is_true(loot.atlasloot.get())
        loot.atlasloot.set({}, false)
        assert.is_false(group("loot").args.atlasloot.get())
    end)

    it("move a source up or down, and not past either end", function()
        local addon = clientWith({}).Addon
        local loot = group("loot").args
        assert.is_true(loot.fdjUp.disabled())
        assert.is_true(loot.atlaslootDown.disabled())
        loot.atlaslootUp.func()
        assert.are.equal("atlasloot", addon:GetSources("loot")[1].key)
        local moved = group("loot").args
        assert.is_true(moved.fdj.order > moved.atlasloot.order)
        group("loot").args.atlaslootDown.func()
        assert.are.equal("fdj", addon:GetSources("loot")[1].key)
    end)
end)
