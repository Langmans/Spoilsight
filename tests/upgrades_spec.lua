-- The upgrade arrow (Core\Upgrades.lua): which addon says so, and what the window does with it.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, BRACERS = 270227, 271096
local CHOKER_LINK = "[Ephemeral Choker]"

---The globals the upgrade addons have.
local GLOBALS = {
    "PawnIsReady",
    "PawnShouldItemLinkHaveUpgradeArrow",
    "PawnGetItemData",
    "PawnIsItemAnUpgrade",
    "ForeverLevelingBiS_API",
    "CheapUpgrades",
    "ForeverGearAPI",
    "BlackthornesEquipment",
    "GearMatic",
    "GearDelta",
    "ForeverMyBis",
}

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---The row of an item.
---@param itemID integer
---@return table
local function rowOf(itemID)
    for _, row in ipairs(window().rows) do
        if row:IsShown() and row.item and row.item.itemID == itemID then return row end
    end
    error("no row for " .. itemID)
end

---A client in the Hall of Thanes with the window open, after `addons` has made the globals.
---@param addons fun()?
---@param opts table? NewClient options
---@return table client
local function inDungeon(addons, opts)
    local client = lootAddons.clientWith({ fdj = true, atlasloot = opts and opts.era }, opts)
    if addons then addons() end
    client.Addon.db.profile.onEnter = "open"
    return client:enter(HALL_OF_THANES)
end

---Pawn, with the answer for an item's link.
---@param answer fun(link: string): boolean?
---@return fun()
local function pawn(answer)
    return function()
        _G.PawnIsReady = function()
            return true
        end
        _G.PawnShouldItemLinkHaveUpgradeArrow = answer
    end
end

---@param link string
---@return boolean
local function isChoker(link)
    return link == CHOKER_LINK
end

---@return table
local function option()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.fit.args.upgrades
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

describe("the upgrade arrow", function()
    after_each(function()
        lootAddons.remove()
        for _, name in ipairs(GLOBALS) do
            _G[name] = nil
        end
    end)

    for name, era in pairs(CLIENTS) do
        it("is on what Pawn calls an upgrade: " .. name, function()
            -- AtlasLoot on Era does not have the choker.
            local item = era and BRACERS or CHOKER
            local client = inDungeon(
                pawn(function(link)
                    return link == (era and "[Aetherwisp Bracers]" or CHOKER_LINK)
                end),
                { era = era, class = "MAGE" }
            )
            assert.are.equal("bags-greenarrow", rowOf(item).upgrade.atlas)
            assert.is_true(rowOf(item).upgrade:IsShown())
            assert.truthy(tooltipOf(item):find("Upgrade, says Pawn", 1, true))
            assert.are.same({}, client.errors)
        end)
    end

    it("is not on the other items, nor without such an addon", function()
        inDungeon(pawn(isChoker))
        assert.is_false(rowOf(BRACERS).upgrade:IsShown())
        assert.is_nil(tooltipOf(BRACERS):find("Upgrade", 1, true))
        _G.PawnIsReady = nil
        inDungeon()
        assert.is_false(rowOf(CHOKER).upgrade:IsShown())
    end)

    it("is not on what the player has, or cannot use", function()
        local client = inDungeon(pawn(function()
            return true
        end))
        client.items[BRACERS] = { "Wand", "Weapon", "Wands", "INVTYPE_RANGEDRIGHT", 2, 19 }
        client.owned[CHOKER] = 1
        client.Addon:ForgetFits()
        assert.is_false(rowOf(CHOKER).upgrade:IsShown())
        assert.is_false(rowOf(BRACERS).upgrade:IsShown())
    end)

    it("is not on a boss's line, nor on an item that still loads", function()
        local client = inDungeon(pawn(function()
            return true
        end))
        local row = rowOf(CHOKER)
        client.items[BRACERS] = nil
        client.Addon:ForgetFits()
        assert.is_false(rowOf(BRACERS).upgrade:IsShown())
        window().titleButton.scripts.OnClick(window().titleButton)
        assert.is_false(row.upgrade:IsShown())
    end)

    it("follows when Pawn needs a moment, and does not keep asking for ever", function()
        local answer, asked = nil, 0
        local client = inDungeon(pawn(function(link)
            if link ~= CHOKER_LINK then return false end
            asked = asked + 1
            return answer
        end))
        assert.is_false(rowOf(CHOKER).upgrade:IsShown())
        answer = true
        client:advance(0.3)
        assert.is_true(rowOf(CHOKER).upgrade:IsShown())

        answer, asked = nil, 0
        client.Addon:UpdateWindow()
        for _ = 1, 30 do
            client:advance(0.3)
        end
        assert.is_true(asked > 1)
        local before = asked
        client:advance(5)
        assert.are.equal(before, asked)
        -- Something changed: worth asking again.
        answer = true
        client:fire("BAG_UPDATE_DELAYED"):advance(0.3)
        assert.is_true(rowOf(CHOKER).upgrade:IsShown())
    end)

    it("comes from Forever Leveling BiS, by its gain or else its own arrow", function()
        local gain, loading = 2.5, nil
        inDungeon(function()
            _G.ForeverLevelingBiS_API = {
                IsUpgrade = function()
                    return false
                end,
                GetGain = function()
                    return gain, loading
                end,
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Forever Leveling BiS", 1, true))
        local Addon = lootAddons.addon()
        gain = 0
        assert.is_false(Addon:GetUpgrade(CHOKER))
        gain = nil
        assert.is_false(Addon:GetUpgrade(CHOKER))
        loading = true
        assert.is_nil(Addon:GetUpgrade(CHOKER))
        _G.ForeverLevelingBiS_API = { IsUpgrade = isChoker }
        assert.is_true(Addon:GetUpgrade(CHOKER))
        assert.is_false(Addon:GetUpgrade(BRACERS))
    end)

    it("comes from Forever Leveling BiS for each of the player's spec lines, from the gain it shows", function()
        local gains = { 0.01, 3 }
        inDungeon(function()
            _G.ForeverLevelingBiS_API = {
                UPGRADE_GAIN = 0.05,
                GetSpecLines = function()
                    return { { label = "Frost" }, { label = "Fire" } }
                end,
                GetGain = function(link, line)
                    if link ~= CHOKER_LINK then return nil end
                    return gains[line], gains[line] == nil
                end,
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Forever Leveling BiS: Fire", 1, true))
        assert.is_false(rowOf(BRACERS).upgrade:IsShown())
        local Addon = lootAddons.addon()
        gains[2] = 0.04
        assert.is_false(Addon:GetUpgrade(CHOKER))
        gains[1] = nil
        assert.is_nil(Addon:GetUpgrade(CHOKER))
        gains[2] = 3
        assert.is_true(Addon:GetUpgrade(CHOKER))
    end)

    it("comes from GearMatic", function()
        local verdict = { upgrade = true }
        inDungeon(function()
            _G.GearMatic = {
                BagOverlay = {
                    MarkerVerdict = function()
                        return verdict
                    end,
                },
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says GearMatic", 1, true))
        verdict = nil
        assert.is_false(lootAddons.addon():GetUpgrade(CHOKER))
    end)

    it("stays within what GearMatic looks at in a frame: past that it says no to everything", function()
        local client = inDungeon()
        local milliseconds, frame, spent, judged = 0, 0, 0, {}
        _G.debugprofilestop = function()
            return milliseconds
        end
        _G.GearMatic = {
            BagOverlay = {
                MarkerVerdict = function(link)
                    if frame ~= GetTime() then
                        frame, spent = GetTime(), 0
                    end
                    if not judged[link] then
                        if spent >= 10 then return { upgrade = false } end
                        spent, milliseconds, judged[link] = spent + 4, milliseconds + 4, true
                    end
                    return { upgrade = true }
                end,
            },
        }
        for itemID = 1, 20 do
            client.items[itemID] = { "Ring " .. itemID, "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0 }
        end
        local upgrades
        for _ = 1, 20 do
            client:advance(0.1)
            upgrades = 0
            for itemID = 1, 20 do
                local answer = client.Addon:GetUpgrade(itemID)
                assert.is_not_false(answer)
                upgrades = upgrades + (answer and 1 or 0)
            end
        end
        assert.are.equal(20, upgrades)
    end)

    it("keeps following an addon that answers one item at a time", function()
        local asked, answered = 0, {}
        local client = inDungeon(pawn(function(link)
            asked = asked + 1
            if answered[link] then return true end
            answered[link] = asked % 9 == 0 or nil
            return answered[link]
        end))
        for _ = 1, 60 do
            client:advance(0.3)
        end
        assert.is_true(rowOf(CHOKER).upgrade:IsShown())
        assert.is_true(rowOf(BRACERS).upgrade:IsShown())
    end)

    it("says how long to wait before asking again: each addon its own", function()
        inDungeon(pawn(isChoker))
        local Addon = lootAddons.addon()
        assert.are.equal(0.25, Addon:GetUpgradeWait())
        _G.PawnIsReady = nil
        assert.are.equal(0.3, Addon:GetUpgradeWait())
        _G.GearMatic = { BagOverlay = { MarkerVerdict = function() end } }
        assert.are.equal(0.05, Addon:GetUpgradeWait())
    end)

    it("comes from GearDelta, for any of its specs", function()
        local result = { specs = { current = { pct = 1.2 } } }
        inDungeon(function()
            _G.GearDelta = {
                Model = {
                    CompareItem = function()
                        return result
                    end,
                },
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says GearDelta", 1, true))
        local Addon = lootAddons.addon()
        result = { specs = { current = { pct = -3 } } }
        assert.is_false(Addon:GetUpgrade(CHOKER))
        result = { equipped = true }
        assert.is_false(Addon:GetUpgrade(CHOKER))
        result = false
        assert.is_false(Addon:GetUpgrade(CHOKER))
        result = nil
        assert.is_nil(Addon:GetUpgrade(CHOKER))
    end)

    it("stands in the tooltip with who else in the group the item is for", function()
        local client = inDungeon(pawn(isChoker))
        client.group = { { "MAGE" } }
        assert.truthy(tooltipOf(BRACERS):find("In your group for |A:classicon-mage:14:14|a", 1, true))
        assert.is_nil(tooltipOf(CHOKER):find("In your group", 1, true))
    end)

    it("names the specs Pawn has a better score for, without the class", function()
        local upgrades = {
            { LocalizedScaleName = "Mage: Fire", PercentUpgrade = 0.224 },
            { LocalizedScaleName = "My own", PercentUpgrade = 100 },
        }
        inDungeon(function()
            pawn(isChoker)()
            _G.PawnGetItemData = function(link)
                return { Link = link }
            end
            _G.PawnIsItemAnUpgrade = function(item)
                return item.Link == CHOKER_LINK and upgrades or nil
            end
        end, { class = "MAGE" })
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Pawn: Fire +22%, My own", 1, true))
        -- The scales of Pawn Companion, as the game names those specs.
        upgrades = {
            { LocalizedScaleName = "Fire Forever", PercentUpgrade = 0.224 },
            { LocalizedScaleName = "Resto Forever", PercentUpgrade = 0.05 },
        }
        assert.truthy(tooltipOf(CHOKER):find("says Pawn: Fire +22%, Restoration +5%", 1, true))
        -- By item level only: Pawn has no specs to name.
        upgrades = nil
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Pawn", 1, true))
        assert.is_nil(tooltipOf(CHOKER):find("says Pawn:", 1, true))
    end)

    it("names GearDelta's specs, each once", function()
        inDungeon(function()
            _G.GearDelta = {
                Model = {
                    CompareItem = function()
                        return {
                            specs = {
                                current = { pct = -2, specName = "Frost" },
                                secondary = { pct = 3.4, specName = "Fire" },
                                planned = { pct = 4, specName = "Fire" },
                            },
                        }
                    end,
                },
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says GearDelta: Fire +3%", 1, true))
        assert.is_nil(tooltipOf(CHOKER):find("+4%", 1, true))
    end)

    describe("from ForeverMyBIS", function()
        ---ForeverMyBIS with what it says of the choker per spec.
        ---@param answers table<string, table>
        ---@param specs table<string, table>?
        ---@return table fmb
        local function foreverMyBis(answers, specs)
            local fmb = {
                asked = 0,
                state = { current = {} },
                specs = specs or { ["paladin-holy"] = {}, ["paladin-retribution"] = {} },
                INVTYPE_SLOTS = { INVTYPE_NECK = { "neck" } },
                UpgradeVerdict = function(answer, red)
                    return not red and answer.delta > 0
                end,
            }
            fmb.Compare = function(link, specID)
                assert(link == CHOKER_LINK)
                fmb.asked = fmb.asked + 1
                return answers[specID]
            end
            _G.ForeverMyBis = fmb
            return fmb
        end

        ---A paladin with most talents in Retribution, both specs ticked.
        ---@param client table
        local function dualSpec(client)
            client.specs = { { 11486, "Holy" }, { 11559, "Retribution" } }
            client.talentTabs, client.talentPoints = { "Holy", "Retribution" }, { 5, 30 }
            client.activeSpecs = { 2, 1 }
            client.Addon:SetSpecOn(65, true)
            client.Addon:SetSpecOn(70, true)
        end

        it("names each ticked spec with its gain", function()
            local answers = {
                ["paladin-holy"] = { delta = 2, pct = 8 },
                ["paladin-retribution"] = { delta = 9, pct = 75 },
            }
            local fmb = foreverMyBis(answers)
            local client = inDungeon()
            dualSpec(client)
            local Addon = client.Addon
            assert.is_true(Addon:GetUpgrade(CHOKER))
            assert.are.equal("Holy +8%, Retribution +75%", Addon:GetUpgradeSpecs(CHOKER))
            assert.are.equal("Retribution +75%", Addon:GetUpgradeGain(CHOKER))

            -- Asked once for all that is drawn in one frame.
            client:advance(1)
            fmb.asked = 0
            Addon:GetUpgrade(CHOKER)
            Addon:GetUpgradeSpecs(CHOKER)
            Addon:GetUpgradeGain(CHOKER)
            assert.are.equal(2, fmb.asked)

            Addon:SetSpecOn(70, false)
            assert.are.equal("Holy +8%", Addon:GetUpgradeSpecs(CHOKER))
            assert.are.same({}, client.errors)
        end)

        it("is no upgrade when it is worse, or the player cannot wear it yet", function()
            local answers = { ["paladin-holy"] = { delta = -2, pct = -8 } }
            foreverMyBis(answers)
            local client = inDungeon()
            dualSpec(client)
            assert.is_false(client.Addon:GetUpgrade(CHOKER))
            client:advance(1)
            answers["paladin-holy"] = { delta = 2, pct = 8, red = true }
            assert.is_false(client.Addon:GetUpgrade(CHOKER))
            assert.is_nil(client.Addon:GetUpgradeSpecs(CHOKER))
        end)

        it("cannot say yet while it, or the item, still loads", function()
            local fmb = foreverMyBis({})
            local client = inDungeon()
            dualSpec(client)
            assert.is_nil(client.Addon:GetUpgrade(CHOKER))
            fmb.INVTYPE_SLOTS = {}
            assert.is_false(client.Addon:GetUpgrade(CHOKER))
            fmb.state.current = nil
            assert.is_nil(client.Addon:GetUpgrade(CHOKER))
        end)

        it("counts a feral druid's two lists as one spec", function()
            foreverMyBis(
                { ["druid-feral"] = { delta = 1, pct = 4 }, ["druid-feral-tank"] = { delta = 3, pct = 12 } },
                { ["druid-feral"] = {}, ["druid-feral-tank"] = {} }
            )
            local client = inDungeon(nil, { class = "DRUID" })
            client.Addon.GetSpecs = function()
                return { { id = 103, name = "Wildheit", english = "Feral" } }
            end
            client.Addon.IsSpecOn = function()
                return true
            end
            assert.is_true(client.Addon:GetUpgrade(CHOKER))
            assert.are.equal("Wildheit +12%", client.Addon:GetUpgradeSpecs(CHOKER))
        end)
    end)

    it("comes from Cheap Upgrades, for each spec the player follows", function()
        local watched = {
            { info = { state = "worse", specName = "Frost", pct = -4 } },
            { info = { state = "upgrade", specName = "Fire", pct = 12.3 } },
            { info = { state = "upgrade", specName = "Arcane" } },
        }
        inDungeon(function()
            _G.CheapUpgrades = {
                ctx = {},
                WatchedInfo = function(_, link)
                    return link == CHOKER_LINK and watched or {}
                end,
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Cheap Upgrades: Fire +12%, Arcane", 1, true))
        assert.is_false(rowOf(BRACERS).upgrade:IsShown())
        local Addon = lootAddons.addon()
        -- For a later level.
        watched = { { info = { state = "upgrade", specName = "Fire", reqLevel = 40 } } }
        assert.is_false(Addon:GetUpgrade(CHOKER))
        _G.CheapUpgrades.ctx = nil
        assert.is_nil(Addon:GetUpgrade(CHOKER))
    end)

    it("comes from ForeverGear, for the profile in use", function()
        local ready, profile = true, "Mage Fire"
        inDungeon(function()
            _G.ForeverGearAPI = {
                IsReady = function()
                    return ready
                end,
                IsUpgrade = function(_, link)
                    return isChoker(link)
                end,
                GetActiveProfileName = function()
                    return profile
                end,
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says ForeverGear: Mage Fire", 1, true))
        assert.is_false(rowOf(BRACERS).upgrade:IsShown())
        profile = nil
        assert.is_nil(tooltipOf(CHOKER):find("says ForeverGear:", 1, true))
        ready = false
        assert.is_false(lootAddons.addon():GetUpgrade(CHOKER))
    end)

    it("comes from Blackthornes Equipment, for the main spec or the off-spec", function()
        local main = { verdict = "downgrade", percent = -5, specName = "Frost" }
        local off = { verdict = "upgrade", percent = 8, specName = "Fire" }
        inDungeon(function()
            _G.BlackthornesEquipment = {
                Compare = {
                    Judge = function()
                        return main
                    end,
                    WearableUpgrade = function(result)
                        return type(result) == "table" and result.verdict == "upgrade" and not result.level
                    end,
                },
                OffSpec = {
                    Judge = function()
                        return off
                    end,
                },
            }
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Blackthornes Equipment: Fire +8%", 1, true))
        main, off = { verdict = "upgrade", specName = "Frost" }, nil
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Blackthornes Equipment: Frost", 1, true))
        main = nil
        assert.is_false(lootAddons.addon():GetUpgrade(CHOKER))
    end)

    ---What the second line of an item's row says of its gain.
    ---@param itemID integer
    ---@return string?
    local function gainOf(itemID)
        return rowOf(itemID).detail:GetText():match("|cff1aff1a(.-)|r")
    end

    for name, era in pairs(CLIENTS) do
        it("has the gain of the spec in use in the item's row: " .. name, function()
            local percents = { Holy = 8, Retribution = 75 }
            -- AtlasLoot on Era does not have the choker.
            local item, other = era and BRACERS or CHOKER, not era and BRACERS
            local client = inDungeon(function()
                pawn(function(link)
                    return link == (era and "[Aetherwisp Bracers]" or CHOKER_LINK)
                end)()
                _G.PawnGetItemData = function(link)
                    return link
                end
                _G.PawnIsItemAnUpgrade = function()
                    local list = {}
                    for _, spec in ipairs({ "Holy", "Retribution" }) do
                        local percent = percents[spec]
                        if percent then
                            list[#list + 1] =
                                { LocalizedScaleName = "Paladin: " .. spec, PercentUpgrade = percent / 100 }
                        end
                    end
                    return list
                end
            end, { era = era })
            local function redraw()
                client.Addon:ForgetTalents()
                client.Addon:ForgetFits()
                client:advance(1)
            end
            -- No talents yet: the first the addon names.
            assert.are.equal("Holy +8%", gainOf(item))
            if other then assert.is_nil(gainOf(other)) end

            client.specs = { { 11486, "Holy" }, { 11559, "Retribution" } }
            client.talentTabs, client.talentPoints = { "Holy", "Retribution" }, { 5, 30 }
            client.activeSpecs = { 2, 1 }
            redraw()
            assert.are.equal("Retribution +75%", gainOf(item))

            percents.Retribution = nil
            redraw()
            assert.are.equal("Holy +8%", gainOf(item))

            -- Says nothing: an empty slot, or no percentage at all.
            percents.Holy = 5000
            redraw()
            assert.is_nil(gainOf(item))
            percents.Holy = 0
            redraw()
            assert.is_nil(gainOf(item))
            assert.is_true(rowOf(item).upgrade:IsShown())
            assert.are.same({}, client.errors)
        end)
    end

    it("stays without names when the addon breaks on those", function()
        local client = inDungeon(function()
            pawn(isChoker)()
            _G.PawnGetItemData = error
        end)
        assert.truthy(tooltipOf(CHOKER):find("Upgrade, says Pawn", 1, true))
        assert.is_nil(tooltipOf(CHOKER):find("says Pawn:", 1, true))
        assert.are.same({}, client.errors)
        -- The addon went away since the arrow was drawn.
        _G.PawnIsReady = nil
        assert.is_nil(client.Addon:GetUpgradeSpecs(CHOKER))
    end)

    it("has a choice in the options, with what is not installed in grey", function()
        local client = inDungeon(pawn(isChoker))
        local all = {
            "auto",
            "none",
            "pawn", -- the one that is there
            "geardelta",
            "fmb",
            "forevergear",
            "flbis",
            "cheapupgrades",
            "blackthornes",
            "gearmatic",
        }
        assert.are.same(all, option().sorting())
        assert.are.equal("Pawn", option().values().pawn)
        assert.are.equal("|cff808080GearDelta (not installed)|r", option().values().geardelta)
        assert.are.equal("auto", option().get())
        option().set(nil, "geardelta")
        assert.are.equal("auto", client.Addon.db.profile.upgrades)
        option().set(nil, "none")
        assert.are.equal("none", option().get())
        assert.is_false(rowOf(CHOKER).upgrade:IsShown())
        option().set(nil, "pawn")
        assert.is_true(rowOf(CHOKER).upgrade:IsShown())
        -- The chosen one is gone: automatic again.
        client.Addon.db.profile.upgrades = "gearmatic"
        assert.are.equal("auto", option().get())
        assert.is_true(client.Addon:GetUpgrade(CHOKER))
    end)

    it("asks the best one for Forever when there are several", function()
        local client = inDungeon(function()
            pawn(isChoker)()
            _G.GearDelta = {
                Model = {
                    CompareItem = function()
                        return {}
                    end,
                },
            }
        end)
        -- GearDelta goes before Pawn, and sees no upgrade.
        assert.is_false(client.Addon:GetUpgrade(CHOKER))
        option().set(nil, "pawn")
        assert.is_true(client.Addon:GetUpgrade(CHOKER))
        assert.are.same({}, client.errors)
    end)

    it("leaves Forever's addons out on Era", function()
        inDungeon(nil, { era = true })
        assert.are.same({ "auto", "none", "pawn", "gearmatic" }, option().sorting())
        assert.is_nil(option().values().flbis)
    end)

    it("is left out with a line in the log when the addon breaks", function()
        local client = inDungeon(pawn(function()
            error("changed")
        end))
        assert.is_false(rowOf(CHOKER).upgrade:IsShown())
        assert.are.same({}, client.errors)
    end)
end)
