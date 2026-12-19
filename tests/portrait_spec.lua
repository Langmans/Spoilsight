-- The portraits of the bosses (UI\Portrait.lua): beside the window and in the list of bosses.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local FALDRIM, PLUNDER = 261306, 261311

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---A client in the Hall of Thanes with the whole window open.
---@param displays table<integer, integer>? the display IDs the game knows, by npc ID
---@param opts table? NewClient options
---@return table client
local function inDungeon(displays, opts)
    local client = lootAddons.clientWith({ fdj = true, atlasloot = true }, opts)
    client.displays = displays or { [FALDRIM] = 101, [PLUNDER] = 102 }
    client.Addon.db.profile.onEnter = "open"
    client:enter(HALL_OF_THANES)
    return client:advance(0.3)
end

---@param button table
local function click(button)
    button.scripts.OnClick(button, "LeftButton")
end

describe("the boss's portrait", function()
    after_each(function()
        lootAddons.remove()
        _G.ElvUI, _G.EllesmereUI = nil, nil
    end)

    for name, era in pairs(CLIENTS) do
        it("hangs beside the window, smaller by a single line: " .. name, function()
            local client = inDungeon(nil, { era = era })
            local portrait = window().portrait
            assert.is_true(portrait:IsShown())
            assert.are.equal(101, portrait.face.portrait)
            assert.is_false(portrait.killed:IsShown())
            local size = portrait:GetHeight()
            click(window().minimize)
            assert.is_true(portrait:IsShown())
            assert.is_true(portrait:GetHeight() < size)
            assert.are.same({}, client.errors)
        end)
    end

    it("goes along with the boss, and is grey with a check when that is dead", function()
        local client = inDungeon()
        local portrait = window().portrait
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        client.Addon:SelectBoss(1)
        assert.are.equal(101, portrait.face.portrait)
        assert.is_true(portrait.face.desaturated)
        assert.is_true(portrait.killed:IsShown())
        client.Addon:SelectBoss(2)
        client:advance(0.3)
        assert.are.equal(102, portrait.face.portrait)
        assert.is_false(portrait.face.desaturated)
        -- The journal knows no npc ID for this one.
        client.Addon:SelectBoss(3)
        assert.is_false(portrait:IsShown())
    end)

    it("is small by every boss in the list, where the one beside the window makes way", function()
        local client = inDungeon()
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        click(window().portrait)
        client:advance(0.3)
        assert.is_false(window().portrait:IsShown())
        local rows = window().rows
        assert.are.equal(101, rows[1].portrait.face.portrait)
        assert.is_true(rows[1].portrait.killed:IsShown())
        assert.is_false(rows[1].killed:IsShown())
        assert.are.equal(102, rows[2].portrait.face.portrait)
        assert.is_false(rows[3].portrait:IsShown())
        click(window().titleButton)
        assert.is_false(rows[1].portrait:IsShown())
    end)

    it("is looked up once and kept", function()
        local client = inDungeon()
        assert.are.equal(101, client.Addon.db.global.displays[FALDRIM])
        local asked = #client.creatures
        client.Addon:UpdateWindow()
        client:advance(5)
        assert.are.equal(asked, #client.creatures)
    end)

    it("is asked for again a few times when the game does not answer", function()
        local client = inDungeon({})
        assert.is_false(window().portrait:IsShown())
        for _ = 1, 6 do
            client:advance(4)
            client.Addon:UpdateWindow()
        end
        assert.are.same({ FALDRIM, FALDRIM, FALDRIM }, client.creatures)
        assert.are.same({}, client.Addon.db.global.displays)
    end)

    it("is not taken from a hidden or empty answer", function()
        for _, answer in ipairs({ SECRET, 0 }) do
            local client = inDungeon({ [FALDRIM] = answer })
            assert.is_false(window().portrait:IsShown())
            assert.are.same({}, client.Addon.db.global.displays)
            assert.are.same({}, client.errors)
        end
    end)

    it("can be switched off", function()
        local client = inDungeon()
        local option =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.portraits
        assert.is_true(option.get())
        option.set(nil, false)
        assert.is_false(option.get())
        assert.is_false(window().portrait:IsShown())
        click(window().titleButton)
        assert.is_false(window().rows[1].portrait:IsShown())
        assert.are.same({}, client.errors)
    end)

    it("is a square in ElvUI's and EllesmereUI's look", function()
        local skinned = {}
        local function note(_, icon)
            skinned[icon] = true
        end
        _G.ElvUI = {
            {
                db = {},
                private = {},
                Media = { Textures = {} },
                GetModule = function()
                    return { HandleNextPrevButton = note, HandleCloseButton = note, HandleIcon = note }
                end,
            },
        }
        local apply
        _G.EllesmereUI = {
            RegisterSkin = function(_, callback)
                apply = callback
            end,
        }
        local client = inDungeon()
        local face = window().portrait.face
        assert.is_true(skinned[face])
        assert.are.same({ 0.15, 0.85, 0.15, 0.85 }, face.texCoord)

        local panels = {}
        local S = setmetatable({
            Panel = function(panel)
                panels[#panels + 1] = panel
            end,
        }, {
            __index = function()
                return function() end
            end,
        })
        apply(S)
        assert.are.same({ 0.15, 0.85, 0.15, 0.85 }, window().portrait.face.texCoord)
        assert.are.equal(window().portrait, panels[1].parent)
        assert.are.same({}, client.errors)
    end)
end)
