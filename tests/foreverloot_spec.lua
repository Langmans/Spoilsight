-- LibForeverLoot as a source of loot and of chances (Sources\ForeverLoot.lua), on a stand-in.

local lootAddons = require("tests.loot_addons")
local clientWith = lootAddons.clientWith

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

describe("LibForeverLoot", function()
    after_each(lootAddons.remove)

    it("gives a boss's loot by each of its npcIDs, under its name in the game's language", function()
        local addon = clientWith({ foreverloot = true }).Addon
        local boss = addon:GetBossLoot(261306)
        assert.are.equal("Faldrim (local)", boss.name)
        assert.are.equal("Hall of Thanes (local)", boss.dungeon)
        assert.are.same({ 270227, 271096, 1 }, ids(boss))
        assert.are.equal("foreverloot", boss.items[1].source)
        assert.are.same({ 7710, 1111 }, ids(addon:GetBossLoot(502)))
        assert.are.same({ 7710, 1111 }, ids(addon:GetBossLoot(503)))
        assert.is_nil(addon:GetBossLoot(1))
    end)

    it("has the shared loot for a boss with nothing of its own, marked with who shares it", function()
        local addon = clientWith({ foreverloot = true }).Addon
        local boss = addon:GetBossLoot(601)
        assert.are.same({ 2001, 2002 }, ids(boss))
        assert.are.same({ "Cinder", "Bolt" }, boss.items[1].bosses)
        -- What the others have in common is not on a boss's own page: which ones is not known.
        assert.is_nil(addon:GetBossLoot(261306).items[1].bosses)
    end)

    it("marks what ordinary mobs drop too, and has no page for them or for the shared loot", function()
        local addon = clientWith({ foreverloot = true }).Addon
        local items = addon:GetBossLoot(261306).items
        assert.is_nil(items[1].isTrash)
        assert.is_true(items[3].isTrash)
        assert.is_nil(addon:GetBossLoot("Trash"))
        assert.is_nil(addon:GetBossLoot("Shared"))
    end)

    it("lists the bosses of an instance, one without an npcID by its name", function()
        local dungeon = clientWith({ foreverloot = true }).Addon:GetDungeon(3065)
        assert.are.equal("Hall of Thanes (local)", dungeon.name)
        assert.are.same({
            { key = 261306, name = "Faldrim (local)" },
            { key = 261311, name = "Plunder", rare = true },
            { key = "Tribute", name = "Tribute", rare = true },
            { key = 601, name = "Cinder" },
            { key = 602, name = "Bolt" },
        }, dungeon.bosses)
        assert.are.same({ 3001 }, ids(lootAddons.addon():GetBossLoot("Tribute")))
    end)

    it("lists every wing of an instance together, under the game's name", function()
        local dungeon = clientWith({ foreverloot = true }).Addon:GetDungeon(189)
        assert.are.equal("Zone 189", dungeon.name)
        assert.are.same({ { key = 502, name = "Houndmaster" }, { key = 3976, name = "Herod" } }, dungeon.bosses)
        assert.is_nil(lootAddons.addon():GetDungeon(1))
    end)

    it("has every dungeon with its levels, a wing apart, and no world bosses", function()
        local names = {}
        for i, dungeon in ipairs(clientWith({ foreverloot = true }).Addon:GetDungeons()) do
            names[i] = dungeon.name .. " " .. dungeon.minLevel .. "-" .. dungeon.maxLevel
        end
        assert.are.same({ "Hall of Thanes (local) 13-20", "Library 33-41", "Armory 36-44" }, names)
    end)

    it("knows the boss of an encounter, by name and by npcID", function()
        local addon = clientWith({ foreverloot = true }).Addon
        assert.are.same({ "Faldrim (local)", 261306 }, { addon:GetEncounterBoss(9001) })
        assert.is_nil(addon:GetEncounterBoss(1))
    end)

    it("finds the boss of a pull in another source's list, whatever it is called there", function()
        local client = clientWith({ fdj = true, foreverloot = true })
        client.instanceID = 3065
        client:fire("PLAYER_ENTERING_WORLD"):advance(1)
        client.Addon:SelectBoss(2)
        -- Not in the journal's own list of encounters.
        _G.ForeverDungeonJournal_NS.RUNLOG_ENCOUNTERS = {}
        client:fire("ENCOUNTER_START", 9001, "Faldrim (game)", 1, 5)
        assert.are.equal(1, client.Addon:GetShownRun().current)
    end)

    it("gives chances with the kills they rest on, none for what nobody saw drop", function()
        local items = clientWith({ foreverloot = true }).Addon:GetBossLoot(261306).items
        assert.are.same({ 33.3, 24, "foreverloot" }, { items[1].chance, items[1].kills, items[1].rateSource })
        assert.is_nil(items[1].drops)
        assert.is_nil(items[2].chance)
        -- That is a chance of the shared loot, on nobody knows how many kills.
        assert.is_nil(lootAddons.addon():GetBossLoot(601).items[1].chance)
    end)

    it("gives a chance only for a boss and an item it knows", function()
        clientWith({ foreverloot = true })
        local source
        for _, rate in ipairs(lootAddons.addon():GetSources("rate")) do
            if rate.key == "foreverloot" then source = rate end
        end
        assert.is_nil(source.GetChance(1, 270227))
        assert.is_nil(source.GetChance(261306, 5))
    end)

    it("is not there on Era", function()
        if not TOCS.era then return end
        for _, source in ipairs(clientWith({ foreverloot = true }, { era = true }).Addon:GetSources("loot")) do
            assert.are_not.equal("foreverloot", source.key)
        end
    end)
end)
