-- Getting from one window to another by clicks: the buttons of the title lines (UI\Shell.lua), what the
-- title says a click does (UI\Window.lua), and the launcher with its minimap button (UI\Launcher.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065

---A logged-in client with the Dungeon Journal, or AtlasLoot on Era; by default outside any instance.
---@param opts table? NewClient options
---@return table client
local function newClient(opts)
    return lootAddons.clientWith({ fdj = true, atlasloot = opts and opts.era }, opts)
end

---A client in the Hall of Thanes with the whole window open.
---@return table client
local function inDungeon()
    local client = newClient()
    client.Addon.db.profile.onEnter = "open"
    return client:enter(HALL_OF_THANES)
end

---Whether a window of the addon shows.
---@param name string
---@return boolean
local function isShown(name)
    local frame = _G[TOC_NAME .. name]
    return frame ~= nil and frame:IsShown()
end

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---@param button table
local function click(button)
    button.scripts.OnClick(button, "LeftButton")
end

---Whether the options show; they close a frame after the click.
---@param client table
---@return boolean
local function areOptionsOpen(client)
    client:advance(0.1)
    return LibStub("AceConfigDialog-3.0").OpenFrames[TOC_NAME] ~= nil
end

---What a tooltip gets to show, its title first.
---@param tooltip table
---@param Fill fun()
---@return string[]
local function linesOf(tooltip, Fill)
    local lines = {}
    tooltip.SetText = function(_, text)
        lines[1] = text
    end
    tooltip.AddLine = function(_, text)
        lines[#lines + 1] = text
    end
    Fill()
    return lines
end

---The hint of a button.
---@param button table
---@return string[]
local function hint(button)
    return linesOf(GameTooltip, function()
        button.scripts.OnEnter(button)
    end)
end

describe("the buttons of the title line", function()
    after_each(lootAddons.remove)

    it("open and close the list of dungeons from the loot window", function()
        local client = inDungeon()
        local button = window().dungeons
        assert.are.same({ client.Addon.L.DUNGEONS }, hint(button))
        click(button)
        assert.is_true(isShown("Dungeons"))
        assert.is_true(isShown("Window"))
        click(button)
        assert.is_false(isShown("Dungeons"))
        assert.are.same({}, client.errors)
    end)

    it("open and close the options, from both windows", function()
        local client = inDungeon()
        client:slash("dungeons")
        for _, name in ipairs({ "Window", "Dungeons" }) do
            local button = _G[TOC_NAME .. name].options
            assert.are.same({ client.Addon.L.OPTIONS }, hint(button))
            click(button)
            assert.is_true(areOptionsOpen(client))
            click(button)
            assert.is_false(areOptionsOpen(client))
        end
    end)

    it("are not on the single line, which leaves the title their room", function()
        inDungeon()
        local frame = window()
        local function besideTitle()
            for _, point in ipairs(frame.title.points) do
                if point[1] == "RIGHT" then return point[2] end
            end
        end
        assert.are.equal(frame.dungeons, besideTitle())
        click(frame.minimize)
        assert.is_false(frame.dungeons:IsShown())
        assert.is_false(frame.options:IsShown())
        assert.are.equal(frame.minimize, besideTitle())
        click(frame.minimize)
        assert.is_true(frame.dungeons:IsShown())
        assert.is_true(frame.options:IsShown())
        assert.are.equal(frame.dungeons, besideTitle())
    end)

    it("are in the list of dungeons without the one to itself", function()
        newClient():slash("dungeons")
        local frame = _G[TOC_NAME .. "Dungeons"]
        assert.is_false(frame.dungeons:IsShown())
        assert.is_true(frame.options:IsShown())
    end)
end)

describe("the title of the loot window", function()
    after_each(lootAddons.remove)

    it("says what a click on it does, as does the portrait", function()
        local client = inDungeon()
        local L = client.Addon.L
        local frame = window()
        for _, button in ipairs({ frame.titleButton, frame.portrait }) do
            assert.are.same({ "Faldrim Anvilmar", L.TITLE_BOSSES }, hint(button))
        end
        click(frame.titleButton)
        assert.is_false(GameTooltip:IsShown())
        assert.are.same({ "Hall of Thanes", L.TITLE_LOOT }, hint(frame.titleButton))
        click(frame.minimize)
        assert.are.equal(L.TITLE_OPEN, hint(frame.titleButton)[2])
    end)
end)

describe("the launcher", function()
    after_each(lootAddons.remove)

    ---@return table
    local function launcher()
        return LibStub("LibDataBroker-1.1"):GetDataObjectByName(TOC_NAME)
    end

    ---@return table
    local function minimapButton()
        return LibStub("LibDBIcon-1.0"):GetMinimapButton(TOC_NAME)
    end

    ---The Minimap button box of the options.
    ---@return table
    local function option()
        local registry = LibStub("AceConfigRegistry-3.0")
        return registry:GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.minimap
    end

    for name, era in pairs(CLIENTS) do
        it("is there for data displays and on the minimap, with the addon's icon: " .. name, function()
            local client = newClient({ era = era })
            assert.are.equal("launcher", launcher().type)
            for _, toc in pairs(TOCS) do
                -- The .toc is read with its slashes forward.
                assert.are.equal(toc.metadata.IconTexture, (launcher().icon:gsub("\\", "/")))
            end
            assert.is_true(minimapButton():IsShown())
            assert.are.same({}, client.errors)
        end)
    end

    it("shows and hides the loot window in a dungeon", function()
        local client = newClient():enter(HALL_OF_THANES)
        launcher().OnClick(nil, "LeftButton")
        assert.is_false(isShown("Window"))
        launcher().OnClick(nil, "LeftButton")
        assert.is_true(isShown("Window"))
        assert.is_false(isShown("Dungeons"))
        client:enter(nil)
        launcher().OnClick(nil, "LeftButton")
        assert.is_true(isShown("Dungeons"), "outside again")
    end)

    it("shows and closes the list of dungeons outside one", function()
        newClient()
        launcher().OnClick(nil, "LeftButton")
        assert.is_true(isShown("Dungeons"))
        launcher().OnClick(nil, "LeftButton")
        assert.is_false(isShown("Dungeons"))
    end)

    it("opens and closes the options on a right-click", function()
        local client = newClient()
        launcher().OnClick(nil, "RightButton")
        assert.is_true(areOptionsOpen(client))
        launcher().OnClick(nil, "RightButton")
        assert.is_false(areOptionsOpen(client))
        assert.is_false(isShown("Dungeons"))
    end)

    it("says in its tooltip what the clicks do", function()
        local L = newClient().Addon.L
        local tooltip = {}
        assert.are.same(
            { TOC_NAME, L.LAUNCHER_CLICK, L.LAUNCHER_RIGHT_CLICK },
            linesOf(tooltip, function()
                launcher().OnTooltipShow(tooltip)
            end)
        )
    end)

    it("leaves the minimap by the options, and goes along with another profile", function()
        local client = newClient()
        assert.is_true(option().get())
        option().set({}, false)
        assert.is_false(minimapButton():IsShown())
        assert.is_false(option().get())
        client.Addon.db:SetProfile("Other")
        assert.is_true(minimapButton():IsShown())
        client.Addon.db:SetProfile("Default")
        assert.is_false(minimapButton():IsShown())
        option().set({}, true)
        assert.is_true(minimapButton():IsShown())
    end)

    it("stays off the minimap after a reload", function()
        newClient()
        option().set({}, false)
        newClient({ saved = _G[TOC_NAME .. "DB"] })
        assert.is_false(minimapButton():IsShown())
    end)
end)
