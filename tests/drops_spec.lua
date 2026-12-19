-- What the bosses of this run dropped (Core\Drops.lua), and how the window shows it.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
-- Faldrim drops the first three; the girdle is Magmatus's.
local CHOKER, BRACERS, HELM, GIRDLE = 270227, 271096, 252512, 270230

---@param itemID integer
---@return string
local function link(itemID)
    return "|cff0070dd|Hitem:" .. itemID .. "::::::::31:::::|h[Item]|h|r"
end

---A client in the Hall of Thanes with the window open.
---@param opts table? NewClient options
---@return table client
local function inDungeon(opts)
    local client = lootAddons.clientWith({ fdj = true, atlasloot = true }, opts)
    client.Addon.db.profile.onEnter = "open"
    return client:enter(HALL_OF_THANES)
end

---@param client table
---@param encounterID integer
---@param name string
local function kill(client, encounterID, name)
    client:fire("ENCOUNTER_END", encounterID, name, 1, 5, 1)
end

---@param client table
---@param boss integer
---@return integer[]
local function drops(client, boss)
    return client.Addon:GetRun().drops[boss] or {}
end

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---@param button table
local function click(button)
    button.scripts.OnClick(button, "LeftButton")
end

describe("the drops of this run", function()
    after_each(lootAddons.remove)

    for name, era in pairs(CLIENTS) do
        it("come from the loot window, the rolls and the chat: " .. name, function()
            local client = inDungeon({ era = era })
            kill(client, 9001, "Faldrim Anvilmar")
            -- A slot with money has no link.
            client.lootSlots = { false, link(CHOKER) }
            client:fire("LOOT_OPENED", false)
            client.rolls[7] = link(BRACERS)
            client:fire("START_LOOT_ROLL", 7, 60000)
            client:fire("CHAT_MSG_LOOT", "Bea receives loot: " .. link(HELM) .. ".")
            assert.are.same({}, client.errors)
            if not era then assert.are.same({ CHOKER, BRACERS, HELM }, drops(client, 1)) end
        end)
    end

    it("are only what a killed boss has on its loot table, each once", function()
        local client = inDungeon()
        client:fire("CHAT_MSG_LOOT", "You receive loot: " .. link(CHOKER) .. ".")
        assert.are.same({}, drops(client, 1))
        kill(client, 9001, "Faldrim Anvilmar")
        client:fire("CHAT_MSG_LOOT", "You receive loot: " .. link(GIRDLE) .. ".")
        client:fire("CHAT_MSG_LOOT", "You receive loot: " .. link(1) .. ".")
        client:fire("CHAT_MSG_LOOT", "You loot 12 Copper")
        client:fire("CHAT_MSG_LOOT", SECRET)
        client:fire("START_LOOT_ROLL", 99, 60000)
        assert.are.same({}, drops(client, 1))
        client:fire("CHAT_MSG_LOOT", "You receive loot: " .. link(CHOKER) .. ".")
        client:fire("CHAT_MSG_LOOT", "You receive loot: " .. link(CHOKER) .. ".")
        assert.are.same({ CHOKER }, drops(client, 1))
        assert.are.same({}, client.errors)
    end)

    it("go to the last boss killed when more have the item, but a late message to the one that had it", function()
        local client = lootAddons.clientWith({ fdj = true })
        local bosses = ForeverDungeonJournal_NS.DB["Hall of Thanes"].bosses
        bosses[3].loot[2] = { CHOKER, "Ephemeral Choker", "Neck", 3 }
        client:enter(HALL_OF_THANES)
        kill(client, 9001, "Faldrim Anvilmar")
        client.rolls[7] = link(CHOKER)
        client:fire("START_LOOT_ROLL", 7, 60000)
        kill(client, 9003, "Magmatus")
        -- Who won the roll for Faldrim's is only told now.
        client:fire("CHAT_MSG_LOOT", "Bea receives loot: " .. link(CHOKER) .. ".")
        assert.are.same({ CHOKER }, drops(client, 1))
        assert.are.same({}, drops(client, 3))
        -- A roll is always a new drop.
        client:fire("START_LOOT_ROLL", 7, 60000)
        assert.are.same({ CHOKER }, drops(client, 3))
    end)

    it("are gone with a new run, and not added to outside the dungeon", function()
        local client = inDungeon()
        client:fire("CHAT_MSG_LOOT", link(CHOKER))
        kill(client, 9001, "Faldrim Anvilmar")
        client:enter(nil):fire("CHAT_MSG_LOOT", link(CHOKER))
        assert.are.same({}, drops(client, 1))
        client:enter(HALL_OF_THANES):fire("CHAT_MSG_LOOT", link(CHOKER))
        assert.are.same({ CHOKER }, drops(client, 1))
        client:fire("ENCOUNTER_START", 9001, "Faldrim Anvilmar", 1, 5)
        assert.are.same({}, drops(client, 1))
        client:fire("CHAT_MSG_LOOT", link(CHOKER))
        assert.are.same({}, drops(client, 1))
    end)

    it("are ignored before any dungeon", function()
        local client = lootAddons.clientWith({ fdj = true })
        client:fire("CHAT_MSG_LOOT", link(CHOKER))
        assert.are.same({}, client.errors)
    end)

    it("are on top of the boss's loot with a check, and the rest fades", function()
        local client = inDungeon()
        kill(client, 9001, "Faldrim Anvilmar")
        click(window().previous)
        local rows = window().rows
        local before = rows[1].alpha
        assert.is_false(rows[1].tick:IsShown())
        -- Leather, so without a drop it is below what is for the player.
        client:fire("CHAT_MSG_LOOT", link(HELM)):advance(0.3)
        -- Magmatus shows after the kill; back to Faldrim.
        client.Addon:SelectBoss(1)
        assert.are.equal(HELM, rows[1].item.itemID)
        assert.are.equal(1, rows[1].alpha)
        assert.is_true(rows[1].tick:IsShown())
        assert.are.equal(CHOKER, rows[2].item.itemID)
        assert.is_true(rows[2].alpha < before)
        assert.is_false(rows[2].tick:IsShown())
        -- Another boss is as it was: dimmed by how its recipe fits, not faded.
        client.Addon:SelectBoss(3)
        assert.is_false(rows[1].tick:IsShown())
        assert.are.equal(0.35, rows[1].alpha)
    end)

    it("show with the filter on For me too, when they are not for the player", function()
        local client = inDungeon()
        kill(client, 9001, "Faldrim Anvilmar")
        client:fire("CHAT_MSG_LOOT", link(HELM))
        client.Addon.db.profile.onlyMine = true
        client.Addon:SelectBoss(1)
        local rows = window().rows
        assert.are.equal(HELM, rows[1].item.itemID)
        assert.are.equal(CHOKER, rows[2].item.itemID)
        -- The line counts what is for the player, not what dropped.
        click(window().minimize)
        assert.are.equal("Faldrim Anvilmar: 1 for you", window().title:GetText())
    end)

    it("stand by name under each boss in the list, all of them in the tooltip", function()
        local client = inDungeon()
        kill(client, 9001, "Faldrim Anvilmar")
        client:fire("CHAT_MSG_LOOT", link(CHOKER))
        client:fire("CHAT_MSG_LOOT", link(HELM))
        click(window().titleButton)
        local rows = window().rows
        local text = rows[1].detail:GetText()
        assert.truthy(text:find("Ephemeral Choker", 1, true))
        assert.truthy(text:find("Brawler's Leather Helm", 1, true))
        assert.are.equal("", rows[3].detail:GetText())
        assert.is_false(rows[1].tick:IsShown())
        local lines = {}
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        rows[1].scripts.OnEnter(rows[1])
        assert.are.equal("Faldrim Anvilmar", GameTooltip:GetText())
        assert.are.equal(2, #lines)
        GameTooltip:Hide()
        rows[3].scripts.OnEnter(rows[3])
        assert.is_false(GameTooltip:IsShown())
    end)

    it("say who won in the row, and every roll in the tooltip", function()
        local client = inDungeon()
        kill(client, 9001, "Faldrim Anvilmar")
        local state = { need = 0, greed = 3, none = 4, pass = 5 }
        local cas = { playerName = "Cas", playerClass = "MAGE", state = state.none }
        local bea = { playerName = "Bea", playerClass = "PALADIN", state = state.need, roll = 87 }
        local drop = {
            itemHyperlink = link(CHOKER),
            rollInfos = {
                bea,
                { playerName = "Dirk", playerClass = "ROGUE", state = state.greed, roll = 12 },
                { playerName = "Eva", playerClass = "PRIEST", state = state.pass },
                cas,
                { playerName = SECRET, playerClass = "PRIEST", state = state.pass },
            },
        }
        client.lootHistory[9001] = { { itemHyperlink = SECRET, rollInfos = {} }, drop }
        client:fire("CHAT_MSG_LOOT", link(CHOKER))
        client.Addon:SelectBoss(1)
        local row = window().rows[1]
        assert.are.equal("Neck", row.detail:GetText())
        local lines = {}
        GameTooltip.AddDoubleLine = function(_, left, right)
            local icon = right:match("ReadyCheck%-(%a+)") or right:match("lootroll%-icon%-(%a+)")
            lines[#lines + 1] = left:match("|c%x%x%x%x%x%x%x%x(%a+)|r$") .. "=" .. icon .. right:match("|[ta]([^|]*)$")
        end
        row.scripts.OnEnter(row)
        assert.are.same({ "Bea=need 87", "Dirk=greed 12", "Eva=pass", "Cas=Waiting" }, lines)
        -- Cas never chose; the window follows the news by itself.
        drop.winner, bea.isWinner = bea, true
        client:fire("LOOT_HISTORY_UPDATE_DROP", 9001, 1):advance(0.3)
        assert.truthy(row.detail:GetText():find("Bea|r |A:lootroll-icon-need:14:14|a 87", 1, true))
        wipe(lines)
        row.scripts.OnEnter(row)
        assert.are.equal(3, #lines)
        assert.are.same({}, client.errors)
    end)

    it("have no rolls where the game does not keep them", function()
        local client = inDungeon()
        C_LootHistory.GetSortedDropsForEncounter = nil
        kill(client, 9001, "Faldrim Anvilmar")
        client:fire("CHAT_MSG_LOOT", link(CHOKER))
        client.Addon:SelectBoss(1)
        assert.are.equal("Neck", window().rows[1].detail:GetText())
        assert.are.same({}, client.errors)
    end)

    it("fill in a name the game still loads", function()
        local client = inDungeon()
        kill(client, 9001, "Faldrim Anvilmar")
        local helm = client.items[HELM]
        client.items[HELM] = nil
        client:fire("CHAT_MSG_LOOT", link(HELM))
        click(window().titleButton)
        local detail = window().rows[1].detail
        assert.are.equal(client.Addon.L.LOADING, detail:GetText())
        client.items[HELM] = helm or { "Brawler's Leather Helm", "Armor", "Leather", "INVTYPE_HEAD", 4, 2 }
        client:fire("GET_ITEM_INFO_RECEIVED", HELM, true):advance(0.3)
        assert.truthy(detail:GetText():find("Brawler's Leather Helm", 1, true))
    end)
end)
