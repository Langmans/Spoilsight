-- The window that opens whole only for a boss with something for the player (Core\Run.lua,
-- UI\Window.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, GIRDLE = 270227, 270230

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---Whether the window shows whole, not as one line.
---@return boolean
local function isWhole()
    return window():IsShown() and window().subtitle:IsShown()
end

---@param button table
local function click(button)
    button.scripts.OnClick(button, "LeftButton")
end

---A client that enters the Hall of Thanes, with the window opening whole only for loot of the player.
---@param mine table<integer, boolean> item ID -> for the player; false: the game still loads it
---@return table client
local function inDungeon(mine)
    local client = lootAddons.clientWith({ fdj = true })
    client.Addon.db.profile.onEnter = "wanted"
    client.Addon.IsForPlayer = function(_, itemID)
        return mine[itemID] == true, mine[itemID] ~= false
    end
    return client:enter(HALL_OF_THANES)
end

---@param client table
local function killFirst(client)
    client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
end

describe("the window that opens whole only for loot of the player", function()
    after_each(lootAddons.remove)

    it("is a choice in the options", function()
        local client = lootAddons.clientWith({ fdj = true })
        local onEnter =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.onEnter
        assert.are.equal(client.Addon.L.ENTER_WANTED, onEnter.values.wanted)
        assert.are.same({ "minimized", "wanted", "open", "closed" }, onEnter.sorting)
    end)

    it("decides on entering, and again at each next boss", function()
        local client = inDungeon({ [CHOKER] = true })
        assert.is_true(isWhole())
        killFirst(client)
        assert.are.equal("Magmatus", window().title:GetText())
        assert.is_true(window():IsShown())
        assert.is_false(isWhole())
        assert.are.same({}, client.errors)
    end)

    it("opens for the next boss when that one has something", function()
        local client = inDungeon({ [GIRDLE] = true })
        assert.is_false(isWhole())
        client:fire("ENCOUNTER_START", 9003, "Magmatus", 1, 5)
        assert.is_true(isWhole())
    end)

    it("opens for an item on the wishlist, for the player or not", function()
        local client = inDungeon({})
        client.Addon.IsWanted = function(_, itemID)
            return itemID == GIRDLE
        end
        client.Addon.GetWanted = function(_, boss)
            return boss.name == "Magmatus" and { GIRDLE } or {}
        end
        killFirst(client)
        assert.is_true(isWhole())
    end)

    it("waits for the items the game still loads", function()
        local mine = { [CHOKER] = false }
        local client = inDungeon(mine)
        assert.is_false(isWhole())
        mine[CHOKER] = true
        client:fire("GET_ITEM_INFO_RECEIVED", CHOKER, true):advance(0.3)
        assert.is_true(isWhole())
    end)

    it("leaves the window as the player puts it until the next boss", function()
        local mine = { [CHOKER] = true }
        local client = inDungeon(mine)
        click(window().minimize)
        client:fire("ENCOUNTER_START", 9001, "Faldrim Anvilmar", 1, 5)
        assert.is_false(isWhole())
        client.Addon:SelectBoss(3)
        client.Addon:SelectBoss(1)
        assert.is_false(isWhole())
        -- Opened while the game still loads: what comes in does not shut it.
        mine[GIRDLE] = false
        killFirst(client)
        click(window().minimize)
        mine[GIRDLE] = nil
        client:fire("GET_ITEM_INFO_RECEIVED", GIRDLE, true):advance(0.3)
        assert.is_true(isWhole())
    end)

    it("shows any dungeon asked for by ID whole, and stays closed once closed", function()
        local client = inDungeon({ [GIRDLE] = true })
        client:slash("show " .. HALL_OF_THANES)
        assert.is_true(isWhole())
        click(window().close)
        killFirst(client)
        assert.is_false(window():IsShown())
    end)

    it("stops deciding once the options have another choice", function()
        local client = inDungeon({ [GIRDLE] = true })
        client.Addon.db.profile.onEnter = "minimized"
        killFirst(client)
        assert.is_false(isWhole())
    end)
end)
