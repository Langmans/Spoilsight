-- The best-in-slot label (Core\Bis.lua) and the addons it asks (Bis\).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, BRACERS = 270227, 271096
local HOLY, RETRIBUTION = "paladin-holy", "paladin-retribution"

---The row of an item.
---@param itemID integer
---@return table
local function rowOf(itemID)
    for _, row in ipairs(_G[TOC_NAME .. "Window"].rows) do
        if row:IsShown() and row.item and row.item.itemID == itemID then return row end
    end
    error("no row for " .. itemID)
end

---What an item's row says of its place on a list.
---@param itemID integer
---@return string?
local function labelOf(itemID)
    return rowOf(itemID).detail:GetText():match("|cffffd100(.-)|r")
end

---The tooltip's lines for an item's row.
---@param itemID integer
---@return string
local function tooltipOf(itemID)
    local lines = {}
    GameTooltip.AddLine = function(_, line)
        lines[#lines + 1] = line
    end
    local row = rowOf(itemID)
    row.scripts.OnEnter(row)
    return table.concat(lines, "\n")
end

---@return table
local function option()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.fit.args.bis
end

---ForeverMyBIS with its lists: spec ID -> list ("raid" or a level) -> the neck's entry.
---@param lists table<string, table<string|integer, table>>
---@return table fmb
local function foreverMyBis(lists)
    local fmb = {
        meta = { minLevel = 10, maxLevel = 60 },
        slots = { { key = "head" }, { key = "neck" }, { key = "wrist" } },
        state = { faction = "horde", current = {} },
        loadouts = lists,
        asked = 0,
        GameId = function(id)
            return id < 0 and CHOKER or id
        end,
    }
    fmb.Loadout = function(specID, faction, level)
        assert(faction == "horde")
        fmb.asked = fmb.asked + 1
        return { neck = lists[specID][level], wrist = {} }
    end
    _G.ForeverMyBis = fmb
    return fmb
end

---BiS-Tooltip with the choker on a list for some specs.
---@param specs table<string, string> spec name -> its ranks
---@param className string?
local function bisTooltip(specs, className)
    local entries = {}
    for spec, ranks in pairs(specs) do
        entries[#entries + 1] =
            { class_name = className or "Paladin", spec_name = spec, slots = { { name = "Neck", ranks = ranks } } }
    end
    _G.Bistooltip_items = { [CHOKER] = entries }
    _G.Bistooltip_phases = { "Pre-raid", "T1" }
end

---Loon Best In Slot in German, with the choker on Retribution's list.
---@param entry table
local function loon(entry)
    _G.LBIS = {
        L = setmetatable({ Paladin = "Paladin", Retribution = "Vergeltung" }, {
            __index = function(_, key)
                return key
            end,
        }),
        ItemsByIdAndSpec = { [CHOKER] = { VergeltungPaladin = entry } },
    }
end

describe("the best-in-slot label", function()
    after_each(function()
        lootAddons.remove()
        for _, name in ipairs({ "ForeverMyBis", "Bistooltip_items", "Bistooltip_phases", "LBIS" }) do
            _G[name] = nil
        end
    end)

    ---A client in the Hall of Thanes with the window open, most talents in Retribution.
    ---@param opts table?
    ---@return table client
    local function inDungeon(opts)
        local client = lootAddons.clientWith({ fdj = true, atlasloot = opts and opts.era }, opts)
        client.Addon.db.profile.onEnter = "open"
        client.specs = { { 11486, "Holy" }, { 11559, "Retribution" } }
        client.talentTabs, client.talentPoints = { "Holy", "Retribution" }, { 5, 30 }
        client.activeSpecs = { 2, 1 }
        return client:enter(HALL_OF_THANES)
    end

    ---@param client table
    local function redraw(client)
        client.Addon:OnPlayerChanged()
        client:advance(1)
    end

    it("has the place on ForeverMyBIS's list for the player's level", function()
        foreverMyBis({
            [RETRIBUTION] = {
                [32] = { p = 1, c = { { 1, 30 }, { 2, 20 }, { CHOKER, 10 } } },
                [33] = { p = CHOKER, c = { { 1, 30 }, { CHOKER, 10 } } },
            },
            [HOLY] = { [32] = {}, [33] = {} },
        })
        local client = inDungeon({ level = 32 })
        client.level = 32
        redraw(client)
        assert.are.equal("#3 BiS Retribution", labelOf(CHOKER))
        assert.is_nil(labelOf(BRACERS))
        assert.truthy(tooltipOf(CHOKER):find("#3 BiS Retribution (level 32), says ForeverMyBIS", 1, true))
        client.level = 33
        redraw(client)
        assert.are.equal("#1 BiS Retribution", labelOf(CHOKER))
        assert.are.same({}, client.errors)
    end)

    it("looks at ForeverMyBIS's Pre-raid list at 60, then at the one for raids", function()
        local raid = { p = false, c = { { 1, 9 }, { CHOKER, 8 } } }
        local lists = { [RETRIBUTION] = { [60] = {}, raid = raid }, [HOLY] = { [60] = {}, raid = {} } }
        local fmb = foreverMyBis(lists)
        local client = inDungeon()
        assert.truthy(tooltipOf(CHOKER):find("#2 BiS Retribution (Raid)", 1, true))

        -- Read again only once ForeverMyBIS made its list anew.
        local asked = fmb.asked
        lists[RETRIBUTION][60] = { p = 1, c = { { -5, 9 } } }
        redraw(client)
        assert.are.equal(asked, fmb.asked)
        fmb.state.current = {}
        redraw(client)
        -- A rolled copy counts as its item, and Pre-raid goes before Raid.
        assert.truthy(tooltipOf(CHOKER):find("#2 BiS Retribution (Pre-raid)", 1, true))

        -- Not ready yet.
        fmb.state.current = nil
        redraw(client)
        assert.is_nil(labelOf(CHOKER))
        assert.are.same({}, client.errors)
    end)

    it("takes a druid's better place of the two feral lists", function()
        foreverMyBis({
            ["druid-feral"] = { [60] = { p = 1, c = { { CHOKER, 9 } } }, raid = {} },
            ["druid-feral-tank"] = { [60] = { p = CHOKER, c = {} }, raid = {} },
        })
        local client = inDungeon({ class = "DRUID" })
        client.specs, client.talentTabs = { { 11347, "Wildheit" } }, { "Wildheit" }
        client.talentPoints, client.activeSpecs = { 30 }, { 1 }
        local spec = { id = 103, name = "Wildheit", english = "Feral" }
        assert.are.equal("#1 BiS", (client.Addon:GetBis(CHOKER, spec)))
        _G.ForeverMyBis = nil
        bisTooltip({ ["Feral DPS"] = "4 / 2", ["Feral Tank"] = "3 / -" }, "Druid")
        assert.are.equal("#3 BiS", (client.Addon:GetBis(CHOKER, spec)))
    end)

    it("has the place BiS-Tooltip gives, before raids first", function()
        bisTooltip({ Retribution = "2 / 1", Holy = "- / 4" })
        local client = inDungeon()
        client.Addon:SetSpecOn(65, false)
        assert.are.equal("#2 BiS Retribution", labelOf(CHOKER))
        assert.truthy(tooltipOf(CHOKER):find("#2 BiS Retribution (Pre-raid), says BiS-Tooltip", 1, true))
        assert.is_nil(tooltipOf(CHOKER):find("Holy (T1)", 1, true))

        -- Only for a spec that counts, but is not the one in use.
        client.Addon:SetSpecOn(65, true)
        assert.truthy(tooltipOf(CHOKER):find("#4 BiS Holy (T1)", 1, true))
        bisTooltip({ Holy = "- / 4" })
        redraw(client)
        assert.are.equal("#4 BiS Holy", labelOf(CHOKER))

        bisTooltip({ Retribution = "1 / 1" }, "Mage")
        redraw(client)
        assert.is_nil(labelOf(CHOKER))
        assert.are.same({}, client.errors)
    end)

    it("says best or alternative for Loon, in any language", function()
        loon({ Bis = "PreRaid Alt; Raid BIS", Rank = "BIS" })
        local client = inDungeon()
        assert.are.equal("BiS Retribution", labelOf(CHOKER))
        assert.truthy(
            tooltipOf(CHOKER):find("BiS Retribution (PreRaid Alt; Raid BIS), says Loon Best In Slot", 1, true)
        )
        loon({ Bis = "PreRaid Alt" })
        redraw(client)
        assert.are.equal("BiS alt Retribution", labelOf(CHOKER))
        assert.is_nil(labelOf(BRACERS))
        assert.are.same({}, client.errors)
    end)

    it("takes the better of Loon's two feral lists", function()
        local client = inDungeon({ class = "DRUID" })
        local spec = { id = 103, name = "Wildheit", english = "Feral" }
        for _, best in ipairs({ "Cat", "Bear" }) do
            local lists = { CatDruid = { Bis = "Raid Alt" }, BearDruid = { Bis = "Raid Alt" } }
            lists[best .. "Druid"].Bis = "Raid BIS"
            loon({})
            _G.LBIS.ItemsByIdAndSpec[CHOKER] = lists
            local place, list = client.Addon:GetBis(CHOKER, spec)
            assert.are.equal("BiS", place)
            assert.are.equal("Raid BIS", list)
        end
    end)

    it("leaves lists for level 60 out while leveling", function()
        bisTooltip({ Retribution = "1 / 1" })
        local client = inDungeon()
        client.level = 54
        redraw(client)
        assert.is_nil(labelOf(CHOKER))
        client.level = 55
        redraw(client)
        assert.are.equal("#1 BiS Retribution", labelOf(CHOKER))
    end)

    it("does not name the spec again beside its gain", function()
        bisTooltip({ Retribution = "1 / 1" })
        local client = inDungeon()
        assert.are.equal("  |cffffd100#1 BiS|r", client.Addon:BisLabel(CHOKER, "  Retribution +75%"))
        assert.are.equal("  |cffffd100#1 BiS Retribution|r", client.Addon:BisLabel(CHOKER, "  Holy +8%"))
    end)

    it("has a choice in the options", function()
        bisTooltip({ Retribution = "1 / 1" })
        local client = inDungeon()
        assert.are.same({ "auto", "none", "bistooltip", "fmb", "loon" }, option().sorting())
        assert.is_false(option().hidden())
        option().set(nil, "none")
        assert.is_nil(labelOf(CHOKER))
        assert.are.equal("none", client.Addon.db.profile.bis)
    end)

    it("is not there on Era, which has no such addon", function()
        bisTooltip({ Retribution = "1 / 1" })
        local client = inDungeon({ era = true })
        assert.is_nil(labelOf(BRACERS))
        assert.is_true(option().hidden())
        assert.are.same({}, client.errors)
    end)

    it("costs only its label when the addon breaks", function()
        foreverMyBis({ [RETRIBUTION] = {}, [HOLY] = {} }).Loadout = error
        local client = inDungeon()
        assert.is_nil(labelOf(CHOKER))
        assert.are.same({}, client.errors)
    end)
end)
