-- The list of every dungeon (Core\Dungeons.lua, UI\Dungeons.lua), and looking into one of them.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, BRACERS, HELM = 270227, 271096, 252512

---@return table
local function window()
    return _G[TOC_NAME .. "Dungeons"]
end

---@return table
local function lootWindow()
    return _G[TOC_NAME .. "Window"]
end

---The rows that show: name, level, wishes, upgrades, for you.
---@return string[][]
local function rows()
    local list = {}
    for _, row in ipairs(window().rows) do
        if row:IsShown() then
            local line = { row.name:GetText() }
            for _, key in ipairs({ "level", "wanted", "upgrades", "mine" }) do
                line[#line + 1] = row.cells[key]:GetText()
            end
            list[#list + 1] = line
        end
    end
    return list
end

---@return string[]
local function names()
    local list = {}
    for i, row in ipairs(rows()) do
        list[i] = row[1]
    end
    return list
end

---@param button table
---@param ... any
local function click(button, ...)
    button.scripts.OnClick(button, ...)
end

---An upgrade addon with the answer per link.
---@param answer fun(link: string): boolean?
local function upgradesFrom(answer)
    return function()
        _G.PawnIsReady = function()
            return true
        end
        _G.PawnShouldItemLinkHaveUpgradeArrow = answer
    end
end

---A client with the list open, for a character of a level.
---@param level integer
---@param opts { with: table?, addons: fun()?, client: table?, all: boolean? }?
---@return table client
local function listAt(level, opts)
    opts = opts or {}
    local client = lootAddons.clientWith(opts.with or { fdj = true }, opts.client)
    if opts.addons then opts.addons() end
    client.level = level
    client.Addon.db.profile.dungeons.all = opts.all == true
    client:slash("dungeons")
    return client:advance(1)
end

describe("the list of dungeons", function()
    after_each(function()
        lootAddons.remove()
        _G.PawnIsReady, _G.PawnShouldItemLinkHaveUpgradeArrow = nil, nil
    end)

    it("has the dungeons for the player's level", function()
        local client = listAt(15)
        assert.are.same({}, client.errors)
        assert.is_true(window():IsShown())
        assert.are.same({ "Hall of Thanes" }, names())
        assert.are.equal("13-20", rows()[1][2])
    end)

    it("has both ends of a dungeon's levels", function()
        assert.are.same({ "Monastery: Library", "Monastery: Armory" }, names(listAt(36)))
        assert.are.same({ "Monastery: Library", "Monastery: Armory" }, names(listAt(41)))
        assert.are.same({ "Monastery: Armory" }, names(listAt(42)))
    end)

    it("says so when none is for this level, and has all of them after a click", function()
        local client = listAt(50)
        assert.are.same({}, names())
        assert.are.equal(client.Addon.L.NO_DUNGEONS_LEVEL, window().footer:GetText())
        click(window().filter)
        client:advance(1)
        assert.are.equal(3, #names())
        assert.is_true(client.Addon.db.profile.dungeons.all)
    end)

    it("shows in colour whether a dungeon is too high or too low", function()
        listAt(38, { all = true })
        local colors = {}
        for _, row in ipairs(window().rows) do
            colors[row.name:GetText()] = row.cells.level.textColor
        end
        assert.are.same(colors["Monastery: Library"], colors["Monastery: Armory"])
        assert.are_not.same(colors["Monastery: Library"], colors["Hall of Thanes"])
        local low = colors["Hall of Thanes"]
        listAt(15, { all = true })
        for _, row in ipairs(window().rows) do
            if row.name:GetText() == "Monastery: Armory" then assert.are_not.same(low, row.cells.level.textColor) end
        end
    end)

    it("adds from a next source only the dungeons the first one lacks", function()
        listAt(60, { with = { fdj = true, atlasloot = true }, all = true })
        local list = names()
        table.sort(list)
        assert.are.same({ "Area 2717", "Hall of Thanes", "Monastery: Armory", "Monastery: Library" }, list)
    end)

    it("works with AtlasLoot alone, on Era too", function()
        local client = listAt(60, { with = { atlasloot = true }, client = { era = CLIENTS.Era } })
        assert.are.same({}, client.errors)
        -- A raid without levels of its own is for level 60.
        assert.are.same({ "Area 2717" }, names())
        assert.are.equal("60", rows()[1][2])
    end)

    it("says so when no source knows any dungeon", function()
        local client = lootAddons.clientWith({})
        client:slash("dungeons")
        assert.is_nil(window())
        assert.is_true(client:printedContains(client.Addon.L.NO_DUNGEONS))
    end)

    it("leaves out a source that breaks on it", function()
        local client = lootAddons.clientWith({ fdj = true, atlasloot = true })
        ForeverDungeonJournal_NS.DB = setmetatable({}, {
            __index = function()
                error("changed")
            end,
        })
        ForeverDungeonJournal_NS.DB.Odd = { level = "1-2", bosses = { 5 } }
        client.level = 15
        client:slash("dungeons")
        assert.are.same({}, client.errors)
        assert.are.same({ "Hall of Thanes" }, names())
    end)

    it("counts the wishes, the upgrades and what is for the player", function()
        local client = listAt(15, {
            client = { class = "MAGE" },
            addons = upgradesFrom(function(link)
                return link == "[Aetherwisp Bracers]"
            end),
        })
        client.Addon:ToggleWish(CHOKER, "Faldrim Anvilmar", "Hall of Thanes")
        client:advance(1)
        -- The choker, the bracers and the stave; the helm is leather and the pattern not of a profession.
        assert.are.same({ { "Hall of Thanes", "13-20", "1", "1", "3" } }, rows())
        client.owned[CHOKER] = 1
        client:fire("BAG_UPDATE_DELAYED"):advance(1)
        assert.are.same({ { "Hall of Thanes", "13-20", "", "1", "2" } }, rows())
    end)

    it("counts an item of several bosses once", function()
        local client = lootAddons.clientWith({ fdj = true }, { class = "MAGE" })
        client.level = 15
        ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses[2].loot = { { CHOKER }, { BRACERS } }
        client:slash("dungeons")
        client:advance(1)
        assert.are.equal("2", rows()[1][5])
    end)

    it("has the dungeon with the most upgrades on top, or sorts by another column", function()
        local client = lootAddons.clientWith({ fdj = true, atlasloot = true })
        upgradesFrom(function(link)
            return link == "[Ravager]"
        end)()
        ForeverDungeonJournal_NS.DB["Monastery: Library"].bosses[1].loot = { { 7710 }, { 7711 } }
        client.items[7710] = { "Ring", "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0 }
        client.items[7711] = { "Other Ring", "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0 }
        client.items[7717] = { "Ravager", "Weapon", "Axes", "INVTYPE_2HWEAPON", 2, 1 }
        client.level = 38
        client:slash("dungeons")
        client:advance(1)
        assert.are.same({ "Monastery: Armory", "Monastery: Library" }, names())
        click(window().heads.level)
        assert.are.same({ "Monastery: Library", "Monastery: Armory" }, names())
        click(window().heads.name)
        assert.are.same({ "Monastery: Armory", "Monastery: Library" }, names())
        click(window().heads.mine)
        assert.are.same({ "Monastery: Library", "Monastery: Armory" }, names())
        assert.are.equal("mine", client.Addon.db.profile.dungeons.sort)
    end)

    it("counts again when the game has loaded an item, or an addon has thought", function()
        local answer
        local client = lootAddons.clientWith({ fdj = true }, { class = "MAGE" })
        upgradesFrom(function(link)
            if link == "[Aetherwisp Bracers]" then return answer end
            return false
        end)()
        local choker = client.items[CHOKER]
        client.items[CHOKER] = nil
        client.level = 15
        client:slash("dungeons")
        assert.are.equal("2", rows()[1][5])
        assert.are.equal("", rows()[1][4])
        client.items[CHOKER], answer = choker, true
        client:advance(2)
        assert.are.equal("3", rows()[1][5])
        assert.are.equal("1", rows()[1][4])
    end)

    it("gets every answer from an addon that gives a few at a time", function()
        local client = lootAddons.clientWith({ fdj = true }, { class = "MAGE" })
        local loot, answers = {}, 0
        for itemID = 1, 30 do
            loot[itemID] = { itemID }
            client.items[itemID] = { "Ring " .. itemID, "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0 }
        end
        ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses[1].loot = loot
        local last, left = 0, 0
        upgradesFrom(function()
            if GetTime() - last >= 0.25 then
                last, left = GetTime(), 2
            end
            if left == 0 then return nil end
            left, answers = left - 1, answers + 1
            return true
        end)()
        client.level = 15
        client:slash("dungeons")
        client:advance(20)
        -- The other boss's stave too.
        assert.are.equal("31", rows()[1][4])
        assert.are.equal(31, answers)
    end)

    it("shows fewer rows again for one level", function()
        listAt(15, { all = true })
        assert.are.equal(3, #names())
        click(window().filter)
        assert.are.same({ "Hall of Thanes" }, names())
    end)

    it("gives up on an answer that never comes", function()
        local asked = 0
        local client = listAt(15, {
            addons = upgradesFrom(function()
                asked = asked + 1
            end),
        })
        client:advance(30)
        local before = asked
        client:advance(30)
        assert.are.equal(before, asked)
    end)

    it("spreads the counting over the frames", function()
        local client = lootAddons.clientWith({ fdj = true, atlasloot = true })
        client.Addon.db.profile.dungeons.all = true
        local clock = 0
        _G.debugprofilestop = function()
            clock = clock + 100
            return clock
        end
        SlashCmdList["ACECONSOLE_" .. TOC_NAME:upper()]("dungeons")
        client:advance(0.1)
        assert.are.equal(client.Addon.L.COUNTING, window().footer:GetText())
        client:advance(3)
        assert.is_false(window().footer:IsShown())
    end)

    it("stops counting when it closes", function()
        local client = listAt(15)
        click(window().close)
        assert.is_false(window():IsShown())
        local asked = 0
        client.Addon.GetFit = function()
            asked = asked + 1
            return "mine", true
        end
        client.Addon:ToggleWish(CHOKER, "Faldrim Anvilmar", "Hall of Thanes")
        client:fire("BAG_UPDATE_DELAYED"):advance(2)
        assert.are.equal(0, asked)
    end)

    it("closes with the same command, and opens again", function()
        local client = listAt(15)
        client:slash("dungeons")
        assert.is_false(window():IsShown())
        client:slash("dungeons")
        assert.is_true(window():IsShown())
    end)

    it("says in the tooltip which items they are, and where", function()
        local client = listAt(15, {
            client = { class = "MAGE" },
            with = { fdj = true, lootdb = true },
            addons = upgradesFrom(function(link)
                return link == "[Aetherwisp Bracers]"
            end),
        })
        client.Addon:ToggleWish(CHOKER, "Faldrim Anvilmar", "Hall of Thanes")
        client:advance(1)
        local lines = {}
        GameTooltip.AddDoubleLine = function(_, left, right)
            lines[#lines + 1] = left .. " = " .. right
        end
        local row = window().rows[1]
        row.scripts.OnEnter(row)
        local text = table.concat(lines, "\n")
        assert.truthy(text:find("Ephemeral Choker", 1, true))
        assert.truthy(text:find("Faldrim Anvilmar, 8.4%", 1, true))
        assert.truthy(text:find("Aetherwisp Bracers", 1, true))
        assert.is_nil(text:find("Golemheart Stave", 1, true))
    end)

    it("says what each column is", function()
        local client = listAt(15)
        local title
        GameTooltip.SetText = function(_, text)
            title = text
        end
        for key, text in pairs({ name = "DUNGEON", level = "LEVEL_HINT", wanted = "WISHLIST", mine = "FOR_ME_HINT" }) do
            local head = window().heads[key]
            head.scripts.OnEnter(head)
            assert.are.equal(client.Addon.L[text], title)
        end
    end)

    it("keeps a long list of finds short", function()
        local client = lootAddons.clientWith({ fdj = true })
        local loot = {}
        for itemID = 1, 20 do
            loot[itemID] = { itemID }
            client.Addon:ToggleWish(itemID, "Faldrim Anvilmar", "Hall of Thanes")
        end
        ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses[1].loot = loot
        client.level = 15
        client:slash("dungeons")
        client:advance(1)
        local double, last = 0, nil
        GameTooltip.AddDoubleLine = function()
            double = double + 1
        end
        GameTooltip.AddLine = function(_, line)
            last = line
        end
        local row = window().rows[1]
        row.scripts.OnEnter(row)
        assert.are.equal(12, double)
        assert.are.equal(client.Addon.L.AND_MORE:format(8), last)
    end)

    it("scrolls through a long list", function()
        local client = lootAddons.clientWith({ fdj = true })
        ForeverDungeonJournal_NS.DB["Dungeon 00"] = { level = "40", bosses = {} }
        for i = 1, 30 do
            ForeverDungeonJournal_NS.DB[("Dungeon %02d"):format(i)] = {
                level = "10-60",
                bosses = { { name = "Boss " .. i, npcID = i, loot = { { HELM } } } },
            }
        end
        client.level = 60
        client:slash("dungeons")
        client:advance(1)
        assert.are.equal("Dungeon 01", names()[1])
        window().scripts.OnMouseWheel(window(), -1)
        assert.are.equal("Dungeon 04", names()[1])
        for _ = 1, 20 do
            window().scripts.OnMouseWheel(window(), -1)
        end
        assert.are.equal("Dungeon 30", names()[#names()])
        window().scripts.OnMouseWheel(window(), 100)
        assert.are.equal("Dungeon 01", names()[1])
    end)

    it("stays where the player drags it", function()
        local client = listAt(15)
        local frame = window()
        function frame.GetLeft()
            return 300
        end
        function frame.GetTop()
            return 700
        end
        frame.scripts.OnDragStart(frame)
        frame.scripts.OnDragStop(frame)
        local settings = client.Addon.db.profile.dungeons
        assert.are.same({ 300, 700 }, { settings.left, settings.top })
        assert.are.same({ "TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700 }, { frame:GetPoint() })
    end)

    it("takes on another style", function()
        local client = listAt(15)
        local before = window()
        client.Addon.db.profile.style = "game"
        client.Addon:RestyleWindow()
        client:advance(1)
        assert.are_not.equal(before, window())
        assert.is_false(before:IsShown())
        assert.are.same({ "Hall of Thanes" }, names())
    end)

    it("opens from the options", function()
        local client = lootAddons.clientWith({ fdj = true })
        local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1")
        options.args.general.args.dungeons.func()
        assert.is_true(window():IsShown())
        assert.are.same({}, client.errors)
    end)
end)

describe("looking into a dungeon of the list", function()
    after_each(lootAddons.remove)

    ---A client with the list open and its first row clicked.
    ---@param instanceID integer?
    ---@return table client
    local function looking(instanceID)
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.db.profile.onEnter = "open"
        if instanceID then client:enter(instanceID) end
        client.level = 38
        client:slash("dungeons")
        click(window().heads.name)
        click(window().rows[2])
        return client
    end

    it("shows its bosses, and a boss's loot", function()
        local client = looking()
        assert.is_true(lootWindow():IsShown())
        assert.are.equal("Monastery: Library", lootWindow().title:GetText())
        assert.are.equal(client.Addon.L.LEVELS:format("33-41"), lootWindow().subtitle:GetText())
        click(lootWindow().rows[1])
        assert.are.equal("Houndmaster", lootWindow().title:GetText())
        assert.are.same({}, client.errors)
    end)

    it("leaves the run the player is in alone", function()
        local client = looking(HALL_OF_THANES)
        local run = client.Addon:GetRun()
        assert.are.equal("Hall of Thanes", run.dungeon.name)
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        assert.is_true(run.killed[1])
        -- The fight brings the window back to it.
        assert.are.equal("Magmatus", lootWindow().title:GetText())
    end)

    it("goes back to the run when it closes", function()
        looking(HALL_OF_THANES)
        click(lootWindow().close)
        assert.is_true(lootWindow():IsShown())
        assert.are.equal("Faldrim Anvilmar", lootWindow().title:GetText())
        click(lootWindow().close)
        assert.is_false(lootWindow():IsShown())
    end)

    it("closes with the show command too, and on entering a dungeon", function()
        local client = looking()
        client:slash("show")
        assert.is_false(lootWindow():IsShown())
        click(window().rows[2])
        assert.is_true(lootWindow():IsShown())
        client:enter(HALL_OF_THANES)
        assert.are.equal("Faldrim Anvilmar", lootWindow().title:GetText())
    end)

    it("has no rolls from the run at the same place", function()
        local client = looking(HALL_OF_THANES)
        client.Addon:GetRun().encounters[1] = 9001
        client.lootHistory[9001] = {
            {
                itemHyperlink = "|Hitem:7710::|h[x]|h",
                rollInfos = { { playerName = "Bea", playerClass = "MAGE", state = 0, roll = 9, isWinner = true } },
            },
        }
        click(lootWindow().rows[1])
        local double = 0
        GameTooltip.AddDoubleLine = function()
            double = double + 1
        end
        local row = lootWindow().rows[1]
        row.scripts.OnEnter(row)
        assert.are.equal(0, double)
    end)
end)
