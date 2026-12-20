-- The dungeon the player is in (Core\Run.lua) and the loot window (UI\Window.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065

---A logged-in client with the loot addons, outside any instance.
---@param opts table? NewClient options
---@return table client
local function newClient(opts)
    return lootAddons.clientWith({ fdj = true, atlasloot = true, lootdb = true }, opts)
end

---A client that has just entered the Hall of Thanes.
---@param mode string? what the window does on entering, a value of Addon.enterModes
---@return table client
local function inDungeon(mode)
    local client = newClient()
    client.Addon.db.profile.onEnter = mode or "open"
    return client:enter(HALL_OF_THANES)
end

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---The names on the rows that show.
---@return string[]
local function names()
    local list = {}
    for _, row in ipairs(window().rows) do
        if row:IsShown() then list[#list + 1] = row.name:GetText() end
    end
    return list
end

---Clicks a button or a row.
---@param button table
local function click(button)
    button.scripts.OnClick(button, "LeftButton")
end

describe("the loot window", function()
    after_each(lootAddons.remove)

    it("is not there outside a dungeon", function()
        local client = newClient()
        client:enter(nil)
        assert.is_nil(window())
        client:slash("show")
        assert.is_true(client:printedContains(client.Addon.L.NO_DUNGEON))
    end)

    for name, era in pairs(CLIENTS) do
        it("shows one line with the first boss on entering a dungeon: " .. name, function()
            local client = newClient({ era = era }):enter(HALL_OF_THANES)
            assert.are.same({}, client.errors)
            assert.is_true(window():IsShown())
            -- Era has no Dungeon Journal: AtlasLoot's name for it.
            assert.truthy(window().title:GetText():find(era and "^Faldrim %(AtlasLoot%)" or "^Faldrim Anvilmar"))
            assert.are.same({}, names())
            assert.is_false(window().subtitle:IsShown())
        end)
    end

    it("opens whole or stays away on entering, as the options say", function()
        inDungeon("open")
        assert.are.equal(4, #names())
        local client = inDungeon("closed")
        assert.is_nil(window())
        client:slash("show")
        assert.is_true(window():IsShown())
        assert.are.equal(4, #names())
        client:slash("show")
        assert.is_false(window():IsShown())
    end)

    it("has the choice in the options", function()
        local client = newClient()
        local onEnter =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.onEnter
        assert.are.equal("minimized", onEnter.get())
        onEnter.set({}, "closed")
        assert.are.equal("closed", client.Addon.db.profile.onEnter)
    end)

    it("stays away from a dungeon no source knows", function()
        local client = newClient():enter(1)
        assert.is_nil(window())
        assert.are.same({}, client.errors)
    end)

    it("shows any dungeon by its instance ID", function()
        local client = newClient()
        client:slash("show " .. HALL_OF_THANES)
        assert.are.equal("Faldrim Anvilmar", window().title:GetText())
        -- Asked for by ID it shows whole, also when it was minimized or closed.
        click(window().minimize)
        click(window().close)
        client:slash("show " .. HALL_OF_THANES)
        assert.are.equal(4, #names())
        client:slash("show 1")
        assert.is_true(client:printedContains(client.Addon.L.UNKNOWN_DUNGEON:format(1)))
    end)

    it("lists each item with its slot and type, and the chance", function()
        inDungeon()
        local rows = window().rows
        assert.are.equal("Hall of Thanes, 1 of 3", window().subtitle:GetText())
        assert.are.equal("Ephemeral Choker", rows[1].name:GetText())
        assert.are.equal("Neck", rows[1].detail:GetText())
        assert.are.equal("8.4%", rows[1].right:GetText())
        assert.are.equal("Wrist, Cloth", rows[2].detail:GetText())
        assert.are.equal("", rows[3].right:GetText())
    end)

    it("greys a chance that rests on a few kills", function()
        local client = newClient()
        _G.LootDBLua.GetMobDrops = function()
            return {
                { itemID = 270227, chancePercent = 100, drops = 1, trials = 1 },
                { itemID = 252512, chancePercent = 0.04, drops = 2, trials = 5000 },
            }
        end
        client:slash("show " .. HALL_OF_THANES)
        assert.are.equal("|cff808080100%|r", window().rows[1].right:GetText())
        assert.are.equal("<0.1%", window().rows[3].right:GetText())
    end)

    it("fills in an item's name when the game has loaded it", function()
        local client = newClient()
        client.items[271099] = nil
        client:slash("show " .. HALL_OF_THANES)
        local row = window().rows[4]
        assert.are.equal(client.Addon.L.LOADING, row.name:GetText())
        client.items[271099] = { "Golemguard Chest", "Armor", "Mail", "INVTYPE_CHEST", 4, 3 }
        client:fire("GET_ITEM_INFO_RECEIVED", 271099, true):fire("GET_ITEM_INFO_RECEIVED", 271096, true):advance(0.3)
        assert.are.equal("Golemguard Chest", row.name:GetText())
    end)

    it("moves to the boss that is pulled, and to the next one when it dies", function()
        local client = inDungeon()
        client:fire("ENCOUNTER_START", 9003, "Magmatus", 1, 5)
        assert.are.equal("Magmatus", window().title:GetText())
        client:fire("ENCOUNTER_END", 9003, "Magmatus", 1, 5, 0)
        assert.are.equal("Magmatus", window().title:GetText())
        client:fire("ENCOUNTER_END", 9003, "Magmatus", 1, 5, 1)
        assert.are.equal("Faldrim Anvilmar", window().title:GetText())
        -- A rare boss may not be there: it is never the next one by itself.
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        assert.are.equal("Faldrim Anvilmar", window().title:GetText())
        assert.is_true(client.Addon:GetRun().killed[1])
    end)

    it("knows a boss by name when no source has its encounter", function()
        local client = inDungeon()
        client:fire("ENCOUNTER_START", 77, "Plunder", 1, 5)
        assert.are.equal("Plunder", window().title:GetText())
        client:fire("ENCOUNTER_START", 78, "Somebody Else", 1, 5)
        assert.are.equal("Plunder", window().title:GetText())
        client:fire("ENCOUNTER_START", SECRET, SECRET, 1, 5)
        client:fire("ENCOUNTER_END", SECRET, SECRET, 1, 5, SECRET)
        assert.are.equal("Plunder", window().title:GetText())
    end)

    it("ignores encounters before any dungeon", function()
        local client = newClient()
        client:fire("ENCOUNTER_START", 9001, "Faldrim Anvilmar", 1, 5)
        assert.is_nil(window())
        assert.are.same({}, client.errors)
    end)

    it("moves to the right wing when the pull shows which one it is", function()
        local client = newClient()
        client.Addon.db.profile.onEnter = "open"
        client.Addon:SetSourceOn("loot", "atlasloot", false)
        local fdj = _G.ForeverDungeonJournal_NS
        fdj.wing = nil
        client:enter(189)
        assert.is_nil(window())
        fdj.wing = "Monastery: Library"
        client:fire("ENCOUNTER_START", 1, "Houndmaster", 1, 5)
        assert.are.equal("Houndmaster", window().title:GetText())
        click(window().minimize)
        fdj.wing = "Monastery: Armory"
        client:fire("ENCOUNTER_START", 2, "Herod", 1, 5)
        assert.are.equal("Herod", window().title:GetText())
        assert.are.same({}, names())
        click(window().close)
        fdj.wing = "Monastery: Library"
        client:fire("ENCOUNTER_START", 1, "Houndmaster", 1, 5)
        assert.is_false(window():IsShown())
    end)

    it("starts over when a boss that was killed is pulled again: a new run", function()
        local client = inDungeon()
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        client:fire("ENCOUNTER_END", 9003, "Magmatus", 1, 5, 1)
        client:fire("ENCOUNTER_START", 9001, "Faldrim Anvilmar", 1, 5)
        assert.are.same({}, client.Addon:GetRun().killed)
    end)

    it("goes away on leaving, and comes back as it was with the kills", function()
        local client = inDungeon()
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        client:enter(nil)
        assert.is_false(window():IsShown())
        client:enter(HALL_OF_THANES)
        assert.is_true(window():IsShown())
        assert.are.equal("Magmatus", window().title:GetText())
        click(window().close)
        client:enter(nil):enter(HALL_OF_THANES)
        assert.is_false(window():IsShown())
    end)

    it("lists the bosses on a click on the title, ticked when killed; a click picks one", function()
        local client = inDungeon()
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        click(window().titleButton)
        assert.are.equal("Hall of Thanes", window().title:GetText())
        assert.are.equal("1 of 3 killed", window().subtitle:GetText())
        assert.are.same({ "Faldrim Anvilmar", "Plunder", "Magmatus" }, names())
        local rows = window().rows
        assert.is_true(rows[1].killed:IsShown())
        assert.is_false(rows[2].killed:IsShown())
        assert.are.equal(client.Addon.L.RARE, rows[2].detail:GetText())
        click(rows[2])
        assert.are.equal("Plunder", window().title:GetText())
        assert.are.equal(1, #names())
        click(window().titleButton)
        click(window().titleButton)
        assert.are.equal("Plunder", window().title:GetText())
    end)

    it("steps through the bosses with its arrows, round the ends", function()
        inDungeon()
        click(window().previous)
        assert.are.equal("Magmatus", window().title:GetText())
        click(window().next)
        click(window().next)
        assert.are.equal("Plunder", window().title:GetText())
    end)

    it("minimizes to one line and back, also by a click on that line", function()
        inDungeon()
        click(window().minimize)
        assert.are.same({}, names())
        click(window().minimize)
        assert.are.equal(4, #names())
        click(window().minimize)
        click(window().titleButton)
        assert.are.equal(4, #names())
    end)

    it("scrolls a long list with the mouse wheel, and says where it is", function()
        local client = newClient()
        local rows = {}
        for i = 1, 13 do
            rows[i] = { 1000 + i, "Item" }
            client.items[1000 + i] = { "Item " .. i, "Armor", "Cloth", "INVTYPE_HEAD", 4, 1 }
        end
        _G.ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses[2].loot = rows
        client:slash("show " .. HALL_OF_THANES)
        click(window().next)
        assert.are.equal(10, #names())
        assert.are.equal("1-10 of 13", window().footer:GetText())
        window().scripts.OnMouseWheel(window(), -1)
        assert.are.equal("Item 4", names()[1])
        assert.are.equal("4-13 of 13", window().footer:GetText())
        window().scripts.OnMouseWheel(window(), -1)
        assert.are.equal("Item 4", names()[1])
        window().scripts.OnMouseWheel(window(), 1)
        assert.are.equal("Item 1", names()[1])
        click(window().previous)
        assert.is_false(window().footer:IsShown())
    end)

    it("says so when a boss has no known loot", function()
        local client = newClient()
        _G.ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses[2].loot = {}
        client:slash("show " .. HALL_OF_THANES)
        click(window().next)
        assert.are.equal(client.Addon.L.NO_LOOT, window().footer:GetText())
        assert.is_true(window().footer:IsShown())
    end)

    it("follows the sources when they change", function()
        local client = inDungeon()
        client.Addon:SetSourceOn("loot", "atlasloot", false)
        assert.are.equal(3, #names())
    end)

    it("shows the item's tooltip with where the chance comes from", function()
        inDungeon()
        local lines = {}
        GameTooltip.SetHyperlink = function(_, link)
            lines[#lines + 1] = link
        end
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        local rows = window().rows
        rows[1].scripts.OnEnter(rows[1])
        assert.are.same({ "item:270227", "LootDBLua: 8.4% (21 of 250 kills)" }, lines)
        rows[1].scripts.OnLeave(rows[1])
        assert.is_false(GameTooltip:IsShown())
    end)

    it("says how many kills a chance is from when the source does not count the drops", function()
        local client = inDungeon()
        _G.DropTablesData = {
            GetChance = function()
                return 30.5, 59
            end,
        }
        client.Addon:ForgetLoot()
        local lines = {}
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        local rows = window().rows
        rows[1].scripts.OnEnter(rows[1])
        assert.are.equal("Forever Drop Tables: 30.5% (in 59 kills)", lines[1])
    end)

    it("names a rate source without kills plainly, and has no tooltip for a boss", function()
        local client = inDungeon()
        client.Addon:SetSourceOn("rate", "lootdb", false)
        local lines = {}
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        local rows = window().rows
        rows[2].scripts.OnEnter(rows[2])
        assert.are.same({ "AtlasLoot (Classic): 12.5%", client.Addon.L.FIT_OTHER }, lines)
        click(window().titleButton)
        rows[2].scripts.OnEnter(rows[2])
        assert.are.equal(2, #lines)
    end)

    it("links an item on a modified click, and only then", function()
        local client = inDungeon()
        local row = window().rows[1]
        click(row)
        assert.are.same({}, client.linked)
        client.modified = true
        click(row)
        assert.are.same({ "[Ephemeral Choker]" }, client.linked)
        client.items[270227] = nil
        click(row)
        assert.are.equal(1, #client.linked)
    end)

    -- For a Paladin of 60 the choker is for them; the cloth, leather and mail can be worn too.
    it("has what is for the player on top, and dims the rest", function()
        local client = newClient()
        client.items[271099] = { "Golemguard Plate", "Armor", "Plate", "INVTYPE_CHEST", 4, 4 }
        client.items[252512] = { "Wand", "Weapon", "Wands", "INVTYPE_RANGEDRIGHT", 2, 19 }
        client:slash("show " .. HALL_OF_THANES)
        assert.are.same({ "Ephemeral Choker", "Golemguard Plate", "Aetherwisp Bracers", "Wand" }, names())
        local rows = window().rows
        assert.are.equal(1, rows[2].alpha)
        assert.is_true(rows[3].alpha < 1 and rows[4].alpha < rows[3].alpha)
        click(window().titleButton)
        assert.are.equal(1, rows[3].alpha)
    end)

    it("leaves out the rest with the filter on For me", function()
        local client = inDungeon()
        local L = client.Addon.L
        local filter = window().filter
        assert.are.equal(L.ALL, filter:GetText())
        click(filter)
        assert.are.equal(L.FOR_ME, filter:GetText())
        assert.are.same({ "Ephemeral Choker" }, names())
        assert.is_true(client.Addon.db.profile.onlyMine)
        client.items[270227] = { "Robe", "Armor", "Cloth", "INVTYPE_CHEST", 4, 1 }
        client.Addon:ForgetFits()
        assert.are.same({}, names())
        assert.are.equal(L.NOTHING_FOR_YOU:format(4), window().footer:GetText())
        -- The list of bosses and the single line have nothing to filter.
        click(window().titleButton)
        assert.is_false(filter:IsShown())
        click(window().minimize)
        assert.is_false(filter:IsShown())
        filter.scripts.OnEnter(filter)
        assert.are.equal(L.FILTER_DESC, GameTooltip:GetText())
    end)

    it("says on its single line how much there is for the player", function()
        local client = inDungeon("minimized")
        assert.are.equal("Faldrim Anvilmar: 1 for you", window().title:GetText())
        client.items[271096] = { "Plate", "Armor", "Plate", "INVTYPE_CHEST", 4, 4 }
        client:fire("SKILL_LINES_CHANGED"):advance(0.3)
        assert.are.equal("Faldrim Anvilmar: 2 for you", window().title:GetText())
    end)

    it("dims what the player has, says so, and no longer counts it", function()
        local client = inDungeon()
        client.items[271096] = { "Plate", "Armor", "Plate", "INVTYPE_CHEST", 4, 4 }
        client.Addon:ForgetFits()
        assert.are.equal("Ephemeral Choker", names()[1])
        client.owned[270227] = 1
        client:fire("BAG_UPDATE_DELAYED"):advance(0.3)
        assert.are.same({ "Plate", "Ephemeral Choker" }, { names()[1], names()[2] })
        local row = window().rows[2]
        assert.is_true(row.alpha < 1)
        assert.are.equal("You have this", row.detail:GetText())
        click(window().filter)
        assert.are.same({ "Plate", "Ephemeral Choker" }, names())
        click(window().minimize)
        assert.are.equal("Faldrim Anvilmar: 1 for you", window().title:GetText())
        assert.are.same({}, client.errors)
    end)

    it("says under the bosses what is still to come for the player", function()
        local client = newClient()
        -- The same item twice is one item, from two bosses.
        _G.ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses[2].loot = { { 270227, "Neck" }, { 271096, "Chest" } }
        client.items[271096] = { "Plate", "Armor", "Plate", "INVTYPE_CHEST", 4, 4 }
        client:slash("show " .. HALL_OF_THANES)
        local footer, TO_COME = window().footer, client.Addon.L.TO_COME
        click(window().titleButton)
        assert.are.equal(TO_COME:format(2, 2), footer:GetText())
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        click(window().titleButton)
        assert.are.equal(TO_COME:format(2, 1), footer:GetText())
        client.owned[270227], client.owned[271096] = 1, 1
        client.Addon:UpdateWindow()
        assert.are.equal("Nothing for you is still to come.", footer:GetText())
        click(window().minimize)
        assert.is_false(footer:IsShown())
        assert.are.same({}, client.errors)
    end)

    it("says both where a long list of bosses is and what is to come", function()
        local client = newClient()
        local bosses = _G.ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses
        for i = 4, 12 do
            bosses[i] = { name = "Boss " .. i, npcID = 9000 + i, loot = {} }
        end
        client:slash("show " .. HALL_OF_THANES)
        click(window().titleButton)
        assert.are.equal("1-10 of 12\n" .. client.Addon.L.TO_COME:format(1, 1), window().footer:GetText())
        local height = window():GetHeight()
        -- One line less when no loot is known.
        client.Addon.CountToCome = function()
            return nil, 0, true
        end
        client.Addon:UpdateWindow()
        assert.are.equal("1-10 of 12", window().footer:GetText())
        assert.is_true(window():GetHeight() < height)
    end)

    it("says nothing of what is to come when no source has loot", function()
        local client = newClient()
        client.Addon:SetSourceOn("loot", "atlasloot", false)
        for _, boss in ipairs(_G.ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses) do
            boss.loot = {}
        end
        _G.ForeverDungeonJournal_NS.GetBossSharedLoot = function() end
        client:slash("show " .. HALL_OF_THANES)
        click(window().titleButton)
        assert.is_false(window().footer:IsShown())
    end)

    it("has a button per spec, to count it or not", function()
        local client = newClient()
        client.specs = { { 11486, "Holy" }, { 11541, "Protection" }, { 11559, "Retribution" } }
        client.activeSpecs = { 3 }
        client.items[270227][7] = { ITEM_MOD_INTELLECT_SHORT = 5 }
        client:slash("show " .. HALL_OF_THANES)
        local chips = window().chips
        assert.are.equal(3, #chips)
        assert.are.same({ 0.3, 1 }, { chips[1].alpha, chips[3].alpha })
        assert.is_true(window().rows[1].alpha < 1)
        chips[1].scripts.OnEnter(chips[1])
        assert.are.equal("Holy", GameTooltip:GetText())
        click(chips[1])
        assert.are.equal(1, chips[1].alpha)
        assert.are.equal(1, window().rows[1].alpha)
        click(window().titleButton)
        assert.is_false(chips[1]:IsShown())
    end)

    it("says in the tooltip why an item is not for the player", function()
        local client = newClient()
        client.items[252512] = { "Wand", "Weapon", "Wands", "INVTYPE_RANGEDRIGHT", 2, 19 }
        client:slash("show " .. HALL_OF_THANES)
        local L, lines = client.Addon.L, {}
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        local rows = window().rows
        rows[3].scripts.OnEnter(rows[3])
        rows[4].scripts.OnEnter(rows[4])
        assert.are.same({ L.FIT_OTHER, L.FIT_NO }, lines)
    end)

    it("names only the type of a two-hander", function()
        inDungeon()
        click(window().next)
        assert.are.equal("Staves", window().rows[1].detail:GetText())
    end)

    it("has a button to the journal on the items it knows", function()
        inDungeon()
        local rows = window().rows
        assert.is_true(rows[1].open:IsShown())
        assert.is_false(rows[4].open:IsShown())
        rows[1].open.scripts.OnEnter(rows[1].open)
        assert.are.equal(LibStub("AceLocale-3.0"):GetLocale(TOC_NAME).OPEN_ITEM, GameTooltip:GetText())
        click(rows[1].open)
        assert.are.same({ 270227 }, _G.ForeverDungeonJournal_NS.opened)
        click(window().titleButton)
        assert.is_false(rows[1].open:IsShown())
    end)

    it("stays where it is dragged, also after a reload", function()
        local client = inDungeon()
        local frame = window()
        frame.GetLeft = function()
            return 300
        end
        frame.GetTop = function()
            return 700
        end
        frame.GetBottom = function()
            return 600
        end
        frame.scripts.OnDragStart(frame)
        frame.scripts.OnDragStop(frame)
        assert.are.same({ left = 300, top = 700, grow = "auto" }, client.Addon.db.profile.position)
        -- Another profile has its own place.
        client.Addon.db:SetProfile("other")
        assert.are.equal(320, select(4, frame:GetPoint()))
        client.Addon.db:SetProfile("Default")
        assert.are.equal(300, select(4, frame:GetPoint()))
        frame.titleButton.scripts.OnDragStart(frame.titleButton)
        frame.titleButton.scripts.OnDragStop(frame.titleButton)
        local saved = CopyTable(Saved())
        newClient({ saved = saved }):enter(HALL_OF_THANES)
        local point, _, relative, x, y = window():GetPoint()
        assert.are.same({ "TOPLEFT", "BOTTOMLEFT", 300, 700 }, { point, relative, x, y })
    end)

    describe("grows", function()
        ---The window at a place on the screen, which is 1080 high.
        ---@param top number
        ---@param bottom number
        local function at(top, bottom)
            local frame = window()
            frame.GetLeft = function()
                return 300
            end
            frame.GetTop = function()
                return top
            end
            frame.GetBottom = function()
                return bottom
            end
            return frame
        end

        ---Drags it there.
        local function dragTo(top, bottom)
            local frame = at(top, bottom)
            frame.scripts.OnDragStart(frame)
            frame.scripts.OnDragStop(frame)
        end

        ---The corner that stays put, and where.
        local function anchor()
            local point, _, relative, x, y = window():GetPoint()
            return { point, relative, x, y }
        end

        local function option()
            local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1")
            return options.args.general.args.grow
        end

        it("down in the upper half of the screen and up in the lower", function()
            inDungeon()
            dragTo(700, 600)
            assert.are.same({ "TOPLEFT", "BOTTOMLEFT", 300, 700 }, anchor())
            dragTo(400, 200)
            assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 300, 200 }, anchor())
            dragTo(900, 800)
            assert.are.same({ "TOPLEFT", "BOTTOMLEFT", 300, 900 }, anchor())
        end)

        it("the way that is set, from where the window is", function()
            inDungeon()
            assert.are.equal("auto", option().get())
            dragTo(700, 600)
            option().set(nil, "up")
            assert.are.equal("up", option().get())
            assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 300, 600 }, anchor())
            dragTo(400, 200)
            option().set(nil, "down")
            assert.are.same({ "TOPLEFT", "BOTTOMLEFT", 300, 400 }, anchor())
        end)

        it("that way without having been dragged, and stays at its own place by Automatic", function()
            local client = inDungeon()
            at(900, 800)
            client.Addon:UpdateWindow()
            assert.are.same({}, client.Addon.db.profile.position)
            option().set(nil, "up")
            assert.are.same({ "BOTTOMLEFT", "BOTTOMLEFT", 300, 800 }, anchor())
        end)

        it("can be set without a window", function()
            local client = newClient()
            option().set(nil, "up")
            assert.are.equal("up", client.Addon.db.profile.grow)
            assert.are.same({}, client.errors)
        end)
    end)
end)
