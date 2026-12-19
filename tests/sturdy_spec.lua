-- One odd item, or another addon that breaks, costs only its own line: the rest of the window and the
-- other rolls go on.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, BRACERS, HELM = 270227, 271096, 252512

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---@param itemID integer
---@param fields string?
---@return string
local function linkOf(itemID, fields)
    return "|cff0070dd|Hitem:" .. itemID .. (fields or "::::") .. "|h[Name]|h|r"
end

---Puts an item up for a roll in one of the game's windows.
---@param client table
---@param index integer
---@param link string
---@return table frame
local function roll(client, index, link)
    local frame = _G["GroupLootFrame" .. index]
    client.rolls[index] = link
    frame.rollID = index
    frame:Show()
    client:fire("START_LOOT_ROLL", index, 60000)
    return frame
end

---@param client table
---@param frame table
---@return string?
local function textBeside(client, frame)
    for _, child in ipairs(client.frames) do
        if child.parent == frame and child.rollText then return child.rollText:GetText() end
    end
    return nil
end

describe("an item that breaks something", function()
    after_each(function()
        lootAddons.remove()
        _G.PawnIsReady, _G.PawnShouldItemLinkHaveUpgradeArrow, _G.GearMatic = nil, nil, nil
    end)

    it("leaves the other rolls their line", function()
        local client = NewClient({ class = "MAGE" }):login()
        local IsWanted = client.Addon.IsWanted
        client.Addon.IsWanted = function(self, itemID)
            if itemID == CHOKER then error("odd item") end
            return IsWanted(self, itemID)
        end
        local first, second = roll(client, 1, linkOf(CHOKER)), roll(client, 2, linkOf(BRACERS))
        client:advance(0.1)
        assert.are.equal("", textBeside(client, first))
        assert.are.equal(client.Addon.L.ROLL_MINE, textBeside(client, second))
        assert.are.same({}, client.errors)
    end)

    it("leaves the window the other items, when it cannot be judged", function()
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.db.profile.onEnter = "open"
        local IsForOthers = C_TooltipInfo.GetItemByID
        C_TooltipInfo.GetItemByID = function(itemID)
            if itemID == HELM then error("odd item") end
            return IsForOthers(itemID)
        end
        client:enter(HALL_OF_THANES)
        assert.is_true(window():IsShown())
        assert.are.equal("mine", (client.Addon:GetFit(HELM)))
        assert.are.same({}, client.errors)
    end)

    it("leaves the window the other items, when it cannot be drawn", function()
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.db.profile.onEnter = "open"
        local GetUpgrade = client.Addon.GetUpgrade
        client.Addon.GetUpgrade = function(self, itemID, link)
            if itemID == CHOKER then error("odd item") end
            return GetUpgrade(self, itemID, link)
        end
        client:enter(HALL_OF_THANES)
        assert.is_true(window():IsShown())
        assert.is_true(window().rows[2]:IsShown())
        assert.are.same({}, client.errors)
    end)

    it("asks an upgrade addon that breaks no further", function()
        local client = lootAddons.clientWith({ fdj = true })
        _G.PawnShouldItemLinkHaveUpgradeArrow = function()
            return true
        end
        _G.PawnIsReady = function()
            error("changed")
        end
        _G.GearMatic = function() end
        assert.is_false(client.Addon:GetUpgrade(CHOKER))
    end)
end)

describe("what is said of an item", function()
    after_each(function()
        lootAddons.remove()
        _G.GearMatic = nil
    end)

    it("does not take one with another suffix for the one the player has", function()
        local client = NewClient({ class = "MAGE" }):login()
        client.owned[BRACERS] = 1
        local bear = linkOf(BRACERS, "::::::1200:")
        client.links[bear] = client.items[BRACERS]
        local frame = roll(client, 1, bear)
        client:advance(0.1)
        assert.are.equal(client.Addon.L.ROLL_MINE, textBeside(client, frame))
        assert.is_true(client.Addon.HasItem(BRACERS, linkOf(BRACERS, "::::::0:")))
    end)

    it("follows a new roll at once, also while another item still loads", function()
        local client = NewClient({ class = "MAGE" }):login()
        local item = client.items[CHOKER]
        client.items[CHOKER] = nil
        roll(client, 1, linkOf(CHOKER))
        local frame = roll(client, 2, linkOf(BRACERS))
        client:advance(0.1)
        client.rolls[3], frame.rollID = linkOf(271099), 3
        client:fire("START_LOOT_ROLL", 3, 60000):advance(0.05)
        assert.are.equal(client.Addon.L.ROLL_NO, textBeside(client, frame))
        client.items[CHOKER] = item
    end)

    it("waits for GearMatic, which says no while it is still busy", function()
        local client = lootAddons.clientWith({ fdj = true })
        local verdict = { upgrade = false }
        _G.GearMatic = {
            BagOverlay = {
                MarkerVerdict = function()
                    return verdict
                end,
            },
        }
        assert.is_nil(client.Addon:GetUpgrade(CHOKER))
        assert.is_nil(client.Addon:GetUpgrade(CHOKER))
        client:advance(0.3)
        assert.is_false(client.Addon:GetUpgrade(CHOKER))
        verdict = { upgrade = true }
        assert.is_true(client.Addon:GetUpgrade(CHOKER))
    end)

    it("does not open the window whole for an item that still loads", function()
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.db.profile.onEnter = "wanted"
        client.Addon.IsForPlayer = function()
            return true, false
        end
        client:enter(HALL_OF_THANES)
        assert.is_false(window().subtitle:IsShown())
    end)
end)
