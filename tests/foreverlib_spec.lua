-- The real LibForeverLoot-1.0, as .pkgmeta pins it (the other specs use a stand-in). A new release of
-- it only gets in when this passes (.github/workflows/library.yml): its records still have the form
-- Sources\ForeverLoot.lua reads, and every boss in them gives a page of loot.

local lootAddons = require("tests.loot_addons")

local KINDS = { boss = true, rare = true, chest = true, shared = true, trash = true }

describe("the real LibForeverLoot", function()
    local client, addon, lib

    before_each(function()
        client = lootAddons.clientWith({ foreverloot = "real" })
        addon = client.Addon
        lib = LibStub("LibForeverLoot-1.0")
    end)
    after_each(lootAddons.remove)

    ---Calls `check` with every record of every instance, and a name for in a message.
    local function forEveryRecord(check)
        for _, instance in ipairs(lib:GetInstances()) do
            for _, record in ipairs(instance.bosses) do
                check(record, instance, instance.name .. ", " .. tostring(record.name))
            end
        end
    end

    it("is the version .pkgmeta pins", function()
        local pinned = require("tests.sh").read(".pkgmeta"):match("LibForeverLoot%.git%s+tag: v(%S+)")
        assert.are.equal(pinned, lib.version)
    end)

    it("has its records in the form the source reads", function()
        local count = 0
        forEveryRecord(function(record, instance, who)
            count = count + 1
            assert.is_true(KINDS[record.kind], who .. " " .. tostring(record.kind))
            assert.are.equal("number", type(instance.map), who)
            assert.are.equal("number", type(instance.minLevel), who)
            assert.are.equal("number", type(instance.maxLevel), who)
            assert.are.equal("string", type(lib:GetBossName(record)), who)
            assert.are.equal(0, #record.loot % 2, who)
            for i = 1, #record.loot, 2 do
                local itemID, chance = record.loot[i], record.loot[i + 1]
                assert.is_true(type(itemID) == "number" and itemID > 0, who)
                assert.is_true(type(chance) == "number" and chance >= 0 and chance <= 100, who .. " " .. itemID)
                -- Without its kills a chance would count as a solid one.
                local isBoss = record.kind ~= "shared" and record.kind ~= "trash"
                assert.is_true(chance == 0 or not isBoss or type(record.seen) == "number", who .. " " .. itemID)
            end
        end)
        assert.is_true(count > 250, count .. " records")
    end)

    it("has at most one record of shared loot per instance", function()
        for _, instance in ipairs(lib:GetInstances()) do
            local shared = 0
            for _, record in ipairs(instance.bosses) do
                if record.kind == "shared" then shared = shared + 1 end
            end
            assert.is_true(shared <= 1, instance.name)
        end
    end)

    it("gives a list of dungeons whose bosses have loot, and many a chance, without another addon", function()
        local dungeons = addon:GetDungeons()
        assert.is_true(#dungeons > 30, #dungeons .. " dungeons")
        local bosses, empty, chances = 0, 0, 0
        for _, dungeon in ipairs(dungeons) do
            for _, listed in ipairs(dungeon.bosses) do
                local boss = addon:GetBossLoot(listed.key)
                bosses = bosses + 1
                if not boss or #boss.items == 0 then empty = empty + 1 end
                for _, item in ipairs(boss and boss.items or {}) do
                    if item.chance then
                        chances = chances + 1
                        assert.is_true(item.kills > 0, listed.name .. " " .. item.itemID)
                    end
                end
            end
        end
        assert.is_true(bosses > 250, bosses .. " bosses")
        assert.is_true(empty < bosses / 10, empty .. " of " .. bosses .. " bosses have no loot")
        assert.is_true(chances > 500, chances .. " chances")
        assert.are.same({}, client.errors)
    end)

    it("knows Ragefire Chasm by its instance ID and its first pull, as the game has them", function()
        local dungeon = addon:GetDungeon(389)
        assert.are.equal("Ragefire Chasm", dungeon.name)
        local name, npcID = addon:GetEncounterBoss(2732)
        assert.are.equal("Oggleflint", name)
        assert.are.equal(11517, npcID)
        assert.is_true(#addon:GetBossLoot(npcID).items > 0)
    end)

    it("is not loaded on Era", function()
        if not TOCS.era then return end
        NewClient({ era = true }):login()
        assert.is_nil(LibStub("LibForeverLoot-1.0", true))
    end)
end)
