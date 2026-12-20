-- Items that start a quest, or that a quest in the log asks for (Core\Quests.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local BRACERS = 271096
local LETTER, LETTER_QUEST = 2874, 373 -- An Unsent Letter, from Edwin VanCleef

---The window's row of an item, and its place in the list.
---@param itemID integer
---@return table row
---@return integer place
local function rowOf(itemID)
    for i, row in ipairs(_G[TOC_NAME .. "Window"].rows) do
        if row:IsShown() and row.item and row.item.itemID == itemID then return row, i end
    end
    error("no row for item " .. itemID)
end

---A client whose quest log has these objectives, all in one quest below a header.
---@param objectives table[]
---@param opts table?
---@return table client
local function clientWith(objectives, opts)
    local client = NewClient(opts):login()
    client.quests = { [77] = objectives }
    client:fire("QUEST_LOG_UPDATE")
    return client
end

---@param text string
---@param finished boolean?
---@return table
local function item(text, finished)
    return { type = "item", text = text, finished = finished or false }
end

describe("a quest", function()
    after_each(lootAddons.remove)

    for name, era in pairs(CLIENTS) do
        it("needs what it asks for until it has enough: " .. name, function()
            local client = clientWith({ item("Aetherwisp Bracers: 0/5") }, { era = era })
            assert.are.equal("needs", client.Addon:GetQuestUse(BRACERS))
            client.quests[77] = { item("2/5 Aetherwisp Bracers") }
            client:fire("QUEST_LOG_UPDATE")
            assert.are.equal("needs", client.Addon:GetQuestUse(BRACERS))
            client.quests[77] = { item("Aetherwisp Bracers: 5/5", true) }
            client:fire("QUEST_LOG_UPDATE")
            assert.is_nil(client.Addon:GetQuestUse(BRACERS))
            assert.are.same({}, client.errors)
        end)
    end

    it("does not need what only has a part of the name, nor monsters or hidden text", function()
        local client = clientWith({
            item("Aetherwisp: 0/5"),
            item("Aetherwisp Bracers of Old: 0/1"),
            item(SECRET),
            { type = "item", finished = false },
            { type = "monster", text = "Aetherwisp Bracers: 0/5", finished = false },
        })
        assert.is_nil(client.Addon:GetQuestUse(BRACERS))
        assert.is_nil(client.Addon:GetQuestUse(9999))
    end)

    it("starts from an item that says so", function()
        local client = clientWith({})
        client.tooltipLines = { "Bracers", SECRET, "This Item Begins a Quest" }
        assert.are.equal("starts", client.Addon:GetQuestUse(BRACERS))
    end)

    for name, era in pairs(CLIENTS) do
        it("starts from an item the game's data has one for, until it is done: " .. name, function()
            local client = clientWith({}, { era = era })
            client.items[LETTER] = { "An Unsent Letter", "Quest", "Quest", "", 12, 0 }
            assert.are.equal("starts", client.Addon:GetQuestUse(LETTER))
            assert.are.equal("mine", (client.Addon:GetFit(LETTER)))
            client.questsDone[LETTER_QUEST] = true
            client:fire("QUEST_TURNED_IN", LETTER_QUEST)
            assert.are.equal("done", client.Addon:GetQuestUse(LETTER))
            -- Nothing for the player any more.
            assert.are.equal("no", (client.Addon:GetFit(LETTER)))
        end)
    end

    it("that is done is grey in the window, at the end of the list", function()
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.startQuests[BRACERS] = LETTER_QUEST
        client.Addon.db.profile.onEnter = "open"
        client:enter(HALL_OF_THANES)
        local row, before = rowOf(BRACERS)
        assert.are.equal(client.Addon.L.QUEST_STARTS, row.detail:GetText())
        assert.is_false(row.quest.desaturated)
        client.questsDone[LETTER_QUEST] = true
        client:fire("QUEST_TURNED_IN", LETTER_QUEST):advance(1)
        local after
        row, after = rowOf(BRACERS)
        assert.are.equal(client.Addon.L.QUEST_DONE, row.detail:GetText())
        assert.is_true(row.quest.desaturated)
        assert.is_true(row.alpha < 0.5)
        assert.is_true(after > before)
        local lines = {}
        GameTooltip.AddLine = function(_, line)
            lines[line] = true
        end
        row.scripts.OnEnter(row)
        assert.is_true(lines[client.Addon.L.QUEST_DONE])
        assert.is_nil(lines[client.Addon.L.FIT_NO])
    end)

    it("is marked in the window and beside a roll", function()
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.db.profile.onEnter = "open"
        client:enter(HALL_OF_THANES)
        local row = rowOf(BRACERS)
        assert.is_false(row.quest:IsShown())
        client.quests = { [77] = { item("Aetherwisp Bracers: 0/5") } }
        client:fire("QUEST_LOG_UPDATE"):advance(1)
        assert.is_true(row.quest:IsShown())
        assert.are.equal(client.Addon.L.QUEST_NEEDS, row.detail:GetText())
        client.tooltipLines = { "This Item Begins a Quest" }
        client.Addon:UpdateWindow()
        assert.are.equal(client.Addon.L.QUEST_NEEDS, row.detail:GetText())
        client.quests = {}
        client:fire("QUEST_LOG_UPDATE"):advance(1)
        assert.are.equal(client.Addon.L.QUEST_STARTS, row.detail:GetText())
    end)
end)
