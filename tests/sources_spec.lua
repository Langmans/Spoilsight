-- The loot and rate sources (Core\Sources.lua, Sources\): every checked source that is installed is
-- asked, the items merged by itemID, the drop chance from the first rate source that has one.

local lootAddons = require("tests.loot_addons")
local clientWith = lootAddons.clientWith

local ATLASLOOT_MODULE = "AtlasLootClassic_DungeonsAndRaids"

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
    after_each(lootAddons.remove)

    it("know nothing without a loot addon", function()
        local client = clientWith({})
        assert.is_nil(client.Addon:GetBossLoot(261306))
        local keys = {}
        for _, source in ipairs(client.Addon:GetSources("loot")) do
            keys[#keys + 1] = source.key
            assert.is_false(source.IsUsable())
        end
        assert.are.same({ "fdj", "foreverloot", "atlasloot" }, keys)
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
        -- Once: some questions are asked for every item.
        client.Addon:ForgetLoot()
        client.Addon:GetBossLoot(261306)
        assert.are.equal(1, #lines)
    end)

    it("ignore data in a shape they do not know", function()
        local client = clientWith({ fdj = true })
        _G.ForeverDungeonJournal_NS.DB = "not a table"
        assert.is_nil(client.Addon:GetBossLoot(261306))
        assert.are.same({}, client.errors)
        -- A source answering in the wrong shape counts as not knowing the boss.
        local addon = clientWith({ atlasloot = true }).Addon
        addon:GetSources("loot")[3].GetBoss = function()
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

describe("a dungeon's bosses", function()
    after_each(lootAddons.remove)

    it("come from the first source that knows the instance, without its trash", function()
        local dungeon = clientWith({ fdj = true, atlasloot = true }).Addon:GetDungeon(3065)
        assert.are.equal("Hall of Thanes", dungeon.name)
        assert.are.same({
            { key = 261306, name = "Faldrim Anvilmar" },
            { key = 261311, name = "Plunder", rare = true },
            { key = "Magmatus", name = "Magmatus" },
        }, dungeon.bosses)
    end)

    it("come from AtlasLoot by its instance ID, a boss with several npcIDs once", function()
        local dungeon = clientWith({ atlasloot = true }).Addon:GetDungeon(3065)
        assert.are.equal("Hall of Thanes", dungeon.name)
        assert.are.same({
            { key = 261306, name = "Faldrim (AtlasLoot)" },
            { key = 500, name = "Twins", rare = true },
        }, dungeon.bosses)
    end)

    it("are those of the wing the journal says the player is in", function()
        local client = clientWith({ fdj = true })
        -- Not inside: the journal's wing is of wherever the player is.
        assert.is_nil(client.Addon:GetDungeon(189))
        client.instanceID = 189
        local dungeon = client.Addon:GetDungeon(189)
        assert.are.equal("Monastery: Library", dungeon.name)
        assert.are.same(
            { { key = 3974, name = "Houndmaster" }, { key = 3975, name = "Summoned", rare = true } },
            dungeon.bosses
        )
    end)

    it("are those of every wing when only AtlasLoot knows them, under the game's name", function()
        local dungeon = clientWith({ atlasloot = true }).Addon:GetDungeon(189)
        assert.are.equal("Zone 189", dungeon.name)
        assert.are.same({ { key = 3976, name = "Herod" }, { key = 3974, name = "Houndmaster" } }, dungeon.bosses)
    end)

    it("are unknown for another instance, or when a source answers in another shape", function()
        local addon = clientWith({ atlasloot = true }).Addon
        assert.is_nil(addon:GetDungeon(1))
        addon:GetSources("loot")[3].GetDungeon = function()
            return { name = "no bosses" }
        end
        assert.is_nil(addon:GetDungeon(3065))
        assert.is_nil(clientWith({}).Addon:GetDungeon(3065))
        local client = clientWith({ atlasloot = true })
        C_AddOns.LoadAddOn = function()
            return false
        end
        assert.is_nil(client.Addon:GetDungeon(3065))
        client.Addon:GetSources("loot")[3].GetDungeon = error
        assert.is_nil(client.Addon:GetDungeon(3065))
        assert.are.same({}, client.errors)
    end)

    it("have loot by name when the journal has no npcID for them", function()
        local boss = clientWith({ fdj = true, lootdb = true }).Addon:GetBossLoot("Magmatus")
        assert.are.same({ 270230 }, ids(boss))
        assert.is_nil(boss.items[1].chance)
    end)

    it("are found from the game's encounter ID", function()
        local addon = clientWith({ fdj = true, atlasloot = true }).Addon
        assert.are.equal("Magmatus", addon:GetEncounterBoss(9003))
        assert.is_nil(addon:GetEncounterBoss(1))
        _G.ForeverDungeonJournal_NS.RUNLOG_ENCOUNTERS = nil
        assert.is_nil(addon:GetEncounterBoss(9003))
    end)

    it("have items that open in the journal", function()
        local client = clientWith({ fdj = true, atlasloot = true })
        local boss = client.Addon:GetBossLoot(261306)
        client.Addon:OpenItem(item(boss, 270227))
        assert.are.same({ 270227 }, _G.ForeverDungeonJournal_NS.opened)
        -- Only AtlasLoot has this one, which cannot open at an item.
        assert.is_nil(item(boss, 271099).opener)
        _G.ForeverDungeonJournal_NS.OpenItemSource = nil
        client.Addon:OpenItem(item(boss, 270227))
        assert.are.same({}, client.errors)
    end)
end)

describe("the drop chances", function()
    after_each(lootAddons.remove)

    it("come from the first rate source that has one, with its drops and kills", function()
        local boss = clientWith({ fdj = true, atlasloot = true, lootdb = true }).Addon:GetBossLoot(261306)
        local choker, bracers, helm = item(boss, 270227), item(boss, 271096), item(boss, 252512)
        assert.are.same({ 8.4, 21, 250, "lootdb" }, { choker.chance, choker.drops, choker.kills, choker.rateSource })
        assert.are.same({ 3, 1, 30, "lootdb" }, { bracers.chance, bracers.drops, bracers.kills, bracers.rateSource })
        assert.is_nil(helm.chance)
        assert.is_nil(helm.rateSource)
    end)

    it("come from Drop Tables with the corpses they rest on, not for what none of them had", function()
        local client = clientWith({ fdj = true, lootdb = true })
        _G.DropTablesData = {
            GetChance = function(npcID, itemID)
                assert.are.equal(261306, npcID)
                if itemID == 270227 then return 30.5, 59 end
                if itemID == 271096 then return 0, 59 end
            end,
        }
        local boss = client.Addon:GetBossLoot(261306)
        local choker, bracers = item(boss, 270227), item(boss, 271096)
        assert.are.same({ 30.5, 59, "droptables" }, { choker.chance, choker.kills, choker.rateSource })
        assert.is_nil(choker.drops)
        assert.are.equal("lootdb", bracers.rateSource)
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

    it("come from SourceSeekDB when it has one, else from the next source", function()
        local with = { fdj = true, atlasloot = true, lootdb = true, sourceseek = true }
        local boss = clientWith(with).Addon:GetBossLoot(261306)
        local choker, bracers = item(boss, 270227), item(boss, 271096)
        assert.are.same(
            { 19.28, 966, 5011, "sourceseek" },
            { choker.chance, choker.drops, choker.kills, choker.rateSource }
        )
        assert.are.equal("lootdb", bracers.rateSource)
    end)

    it("are listed with the source with the most kills first", function()
        local keys = {}
        for _, source in ipairs(clientWith({}).Addon:GetSources("rate")) do
            keys[#keys + 1] = source.key
        end
        assert.are.same({ "sourceseek", "droptables", "foreverloot", "lootdb", "atlasloot" }, keys)
        local addon = clientWith({}).Addon
        assert.are.equal("AtlasLoot (Classic)", addon:GetSourceName("rate", "atlasloot"))
        assert.are.equal("gone", addon:GetSourceName("rate", "gone"))
    end)
end)

describe("the sources' options", function()
    after_each(lootAddons.remove)

    ---The options of one kind of source, as AceConfig gets them.
    ---@param kind string
    ---@return table
    local function group(kind)
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.sources.args[kind]
    end

    it("have a checkbox per installed source", function()
        clientWith({ atlasloot = true })
        local loot = group("loot").args
        assert.is_true(loot.atlasloot.get())
        loot.atlasloot.set({}, false)
        assert.is_false(group("loot").args.atlasloot.get())
    end)

    it("have the sources to install below the others: grey, unticked, with what to look for", function()
        local client = clientWith({ atlasloot = true, lootdb = true })
        local L = client.Addon.L
        local loot, rate = group("loot").args, group("rate").args
        assert.is_true(loot.fdj.disabled)
        assert.is_false(loot.fdj.get())
        assert.are.equal("Dungeon Journal " .. L.SOURCE_MISSING, loot.fdj.name)
        assert.are.equal(L.SOURCE_INSTALL:format("Exehn's Dungeon Journal"), loot.fdj.desc)
        assert.is_true(loot.fdj.order > loot.atlasloot.order)
        assert.is_nil(loot.fdjUp)
        assert.is_nil(loot.fdjDown)
        assert.is_true(rate.sourceseek.order > rate.atlasloot.order)
        -- The only one there is has nowhere to go.
        assert.is_true(loot.atlaslootUp.disabled)
        assert.is_true(loot.atlaslootDown.disabled)
    end)

    it("leave out what there is only for Forever on Era", function()
        if not TOCS.era then return end
        clientWith({}, { era = true })
        assert.is_nil(group("loot").args.fdj)
        assert.is_nil(group("rate").args.sourceseek)
        assert.is_truthy(group("loot").args.atlasloot)
    end)

    it("move past a source that is not installed", function()
        local addon = clientWith({ atlasloot = true, sourceseek = true }).Addon
        group("rate").args.atlaslootUp.func()
        local keys = {}
        for i, source in ipairs(addon:GetSources("rate")) do
            keys[i] = source.key
        end
        assert.are.same({ "atlasloot", "droptables", "foreverloot", "lootdb", "sourceseek" }, keys)
        assert.is_true(group("rate").args.atlaslootUp.disabled)
        addon:MoveSource("rate", "atlasloot", -1)
        assert.are.equal("atlasloot", addon:GetSources("rate")[1].key)
    end)

    it("move a source up or down, and not past either end", function()
        local addon = clientWith({ fdj = true, atlasloot = true }).Addon
        local loot = group("loot").args
        assert.is_true(loot.fdjUp.disabled)
        assert.is_true(loot.atlaslootDown.disabled)
        loot.atlaslootUp.func()
        assert.are.equal("atlasloot", addon:GetSources("loot")[1].key)
        local moved = group("loot").args
        assert.is_true(moved.fdj.order > moved.atlasloot.order)
        group("loot").args.atlaslootDown.func()
        assert.are.equal("fdj", addon:GetSources("loot")[1].key)
    end)
end)
