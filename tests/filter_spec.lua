-- The kinds of loot the player can leave out, and the labels of where else it comes from
-- (Core\Filter.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, BRACERS, HELM, ATLAS_ITEM = 270227, 271096, 252512, 271099

describe("a boss's loot", function()
    after_each(lootAddons.remove)

    ---A client in the Hall of Thanes. Magmatus drops the bracers too, and ordinary mobs the choker
    ---and the bracers.
    ---@param with table<string, boolean>?
    ---@return table client
    local function inDungeon(with)
        local client = lootAddons.clientWith(with or { fdj = true, atlasloot = true })
        local bosses = _G.ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses
        bosses[3].loot[2] = { BRACERS, "Aetherwisp Bracers" }
        bosses[1].loot[3] = { CHOKER, "Ephemeral Choker, again" }
        bosses[4].loot = { { CHOKER, "Ephemeral Choker" }, { BRACERS, "Aetherwisp Bracers" } }
        client.Addon.db.profile.onEnter = "open"
        return client:enter(HALL_OF_THANES)
    end

    ---The second line of each row that shows, by item.
    ---@return table<integer, string>
    local function shown()
        local found = {}
        for _, row in ipairs(_G[TOC_NAME .. "Window"].rows) do
            if row:IsShown() and row.item then found[row.item.itemID] = row.detail:GetText() end
        end
        return found
    end

    ---@return table args of the Loot page
    local function options()
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.loot.args
    end

    it("says which of it other bosses or ordinary mobs of the dungeon drop too", function()
        inDungeon()
        local details = shown()
        assert.truthy(details[BRACERS]:find("2 bosses, trash", 1, true))
        assert.truthy(details[CHOKER]:find("|cff8fb8d8trash|r", 1, true))
        assert.is_nil(details[HELM]:find("|c", 1, true))
        local lines = {}
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        for _, row in ipairs(_G[TOC_NAME .. "Window"].rows) do
            if row.item and row.item.itemID == BRACERS then row.scripts.OnEnter(row) end
        end
        assert.truthy(tContains(lines, "Drops from: Faldrim Anvilmar, Magmatus"))
        assert.truthy(tContains(lines, "Ordinary mobs in this dungeon drop it too"))
    end)

    it("is marked by AtlasLoot's pages as well", function()
        local addon = lootAddons.clientWith({ atlasloot = true }).Addon
        assert.is_true(addon:GetBossLoot(500).items[1].isTrash)
        assert.is_nil(addon:GetBossLoot(261306).items[1].isTrash)
    end)

    it("leaves out the kinds that are unchecked, but not what is wanted or dropped", function()
        local client = inDungeon()
        local addon, origins = client.Addon, options().origins
        assert.are.same({ shared = true, trash = true }, {
            shared = origins.values().shared ~= nil,
            trash = origins.values().trash ~= nil,
        })
        assert.is_true(origins.get(nil, "shared"))
        origins.set(nil, "shared", false)
        assert.is_false(origins.get(nil, "shared"))
        assert.is_nil(shown()[BRACERS])
        assert.truthy(shown()[CHOKER])
        origins.set(nil, "trash", false)
        assert.is_nil(shown()[CHOKER])
        assert.truthy(shown()[HELM])
        addon:ToggleWish(CHOKER, "Boss", "Dungeon")
        assert.truthy(shown()[CHOKER])
        local run = addon:GetRun()
        run.drops[run.current] = { BRACERS }
        addon:UpdateWindow()
        assert.truthy(shown()[BRACERS])
        origins.set(nil, "shared", true)
        origins.set(nil, "trash", true)
        assert.are.same({}, addon.db.profile.hidden)
    end)

    it("counts without them, in the window and in the list of dungeons", function()
        local client = inDungeon()
        local addon = client.Addon
        for _, itemID in ipairs({ CHOKER, BRACERS, HELM, ATLAS_ITEM }) do
            client.items[itemID] = { "Item " .. itemID, "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0 }
        end
        addon:ForgetFits()
        local all = addon:CountToCome(addon:GetRun())
        options().origins.set(nil, "shared", false)
        assert.are.equal(all - 1, (addon:CountToCome(addon:GetRun())))
        addon.db.profile.dungeons.all = true
        client:slash("dungeons")
        client:advance(1)
        local mine = addon:GetTally("Hall of Thanes").mine
        options().origins.set(nil, "shared", true)
        client:advance(1)
        assert.are.equal(mine + 1, addon:GetTally("Hall of Thanes").mine)
    end)

    describe("of recipes", function()
        local client

        before_each(function()
            client = inDungeon()
            client.items[BRACERS] = { "Pattern: Robe", "Recipe", "Tailoring", "", 9, 2 }
            client.items[HELM] = { "Recipe: Stew", "Recipe", "Cooking", "", 9, 5 }
            client.professions = { "Cooking" }
            client:fire("SKILL_LINES_CHANGED"):advance(0.3)
        end)

        it("leaves out those of a profession, or of every one the player does not have", function()
            local recipes = options().recipes
            assert.are.equal("Tailoring", recipes.values().recipe2)
            assert.truthy(shown()[BRACERS])
            recipes.set(nil, "unlearned", false)
            assert.is_nil(shown()[BRACERS])
            assert.truthy(shown()[HELM])
            recipes.set(nil, "recipe5", false)
            assert.is_nil(shown()[HELM])
            assert.truthy(shown()[CHOKER])
        end)

        it("says which the player knows, and can leave those out", function()
            assert.is_true((client.Addon:IsForPlayer(HELM)))
            client.tooltipLines = { "Recipe: Stew", "Already known" }
            client:fire("NEW_RECIPE_LEARNED"):advance(0.3)
            assert.is_false((client.Addon:IsForPlayer(HELM)))
            assert.are.equal("Already known", shown()[HELM])
            options().recipes.set(nil, "known", false)
            assert.is_nil(shown()[HELM])
        end)

        it("does not trust the tooltip of one the game still loads", function()
            local GetItemInfo = C_Item.GetItemInfo
            C_Item.GetItemInfo = function() end
            client:fire("NEW_RECIPE_LEARNED"):advance(0.3)
            assert.is_false(client.Addon.IsLearned(HELM))
            C_Item.GetItemInfo = GetItemInfo
            client.tooltipLines = { "Already known" }
            assert.is_true(client.Addon.IsLearned(HELM))
        end)
    end)

    it("has no checkbox for known recipes on Era, which does not say", function()
        lootAddons.clientWith({ atlasloot = true }, { era = true })
        assert.is_nil(options().recipes.values().known)
    end)
end)
