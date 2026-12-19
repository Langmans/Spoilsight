-- Items that start a quest, or that a quest in the log asks for (Core\Quests.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local BRACERS = 271096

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

    it("is marked in the window and beside a roll", function()
        local client = lootAddons.clientWith({ fdj = true })
        client.Addon.db.profile.onEnter = "open"
        client:enter(HALL_OF_THANES)
        local row
        for _, candidate in ipairs(_G[TOC_NAME .. "Window"].rows) do
            if candidate.item and candidate.item.itemID == BRACERS then row = candidate end
        end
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
