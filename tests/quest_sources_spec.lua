-- The addons that know about quests (Quests\): which quest an item starts, whether the player can
-- take it, and whether a quest needs an item. The player is a level 60 human paladin.

local ITEM, QUEST, FIRST, SECOND = 2874, 900, 901, 902 -- 2874 starts quest 373 in the own data
local HUMAN, ORC, NIGHT_ELF = 1, 2, 8
-- Forever's masks for a whole faction, with the Skyborne.
local ALLIANCE, HORDE = 4294967373, 8589934770
local WARRIOR, PALADIN = 1, 2

---@param id integer
---@return string?
local function nameOf(id)
    return id == FIRST and "The First" or nil
end

---QuestieDB with one quest, started by ITEM; fields are those of its quest.
---@param fields table<string, any>
---@return table lib
local function FakeQuestieDB(fields)
    local quests = {
        name = nameOf,
        Exists = function(id)
            return id == QUEST
        end,
    }
    for _, name in ipairs({ "requiredLevel", "requiredRaces", "requiredClasses", "preQuestGroup", "preQuestSingle" }) do
        quests[name] = function()
            return fields[name]
        end
    end
    return {
        Item = {
            startQuest = function(id)
                return id == ITEM and QUEST or 0
            end,
        },
        Quest = quests,
    }
end

describe("the quest sources", function()
    local function removeAddons()
        _G.GetLibQuestieDB, _G.LibQuestieDB, _G.LibForeverData, _G.Polestar = nil, nil, nil, nil
    end
    after_each(removeAddons)

    ---@param fields table<string, any>
    ---@return table client
    local function withQuestie(fields)
        local client = NewClient():login()
        client.asked = {}
        _G.GetLibQuestieDB = function(contract, name)
            client.asked[#client.asked + 1] = { contract, name }
            return FakeQuestieDB(fields)
        end
        return client
    end

    ---What is said of ITEM, and whether it can still be for the player.
    ---@param fields table<string, any>
    ---@param race integer?
    ---@param faction string?
    ---@return string text
    ---@return boolean isOpen
    local function said(fields, race, faction)
        local client = withQuestie(fields)
        client.race, client.faction = race or client.race, faction or client.faction
        local _, text = client.Addon:GetQuestUse(ITEM)
        assert.are.same({}, client.errors)
        return text, not client.Addon.IsQuestClosed(ITEM)
    end

    it("are Questie, then the own data, for the quest an item starts", function()
        local client = withQuestie({})
        client.questsDone[373] = true
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
        client.questsDone[QUEST] = true
        assert.are.equal("done", (client.Addon:GetQuestUse(ITEM)))
        assert.are.same({ { 5, TOC_NAME } }, client.asked)

        removeAddons()
        client = NewClient():login()
        client.questsDone[373] = true
        assert.are.equal("done", (client.Addon:GetQuestUse(ITEM)))
    end)

    it("ask an older QuestieDB through its global, and one that refuses only once", function()
        local client = NewClient({ era = true }):login()
        _G.LibQuestieDB = FakeQuestieDB({ requiredLevel = 61 })
        assert.are.equal("blocked", (client.Addon:GetQuestUse(ITEM)))

        client = NewClient():login()
        local asked = 0
        _G.GetLibQuestieDB = function()
            asked = asked + 1
        end
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
        client.Addon:GetQuestUse(1)
        assert.are.equal(1, asked)
    end)

    it("say why the player can never take a quest, and then the item is not for them", function()
        assert.are.same({ "Its quest is for the other faction", false }, { said({ requiredRaces = HORDE }) })
        assert.are.same({ "Its quest is for the other faction", false }, { said({ requiredRaces = ORC }) })
        assert.are.same({ "Its quest is for another race", false }, { said({ requiredRaces = NIGHT_ELF }) })
        assert.are.same({ "Its quest is for another class", false }, { said({ requiredClasses = WARRIOR }) })
        local text, isOpen = said({ requiredRaces = HUMAN, requiredClasses = PALADIN, requiredLevel = 60 })
        assert.are.same({ "Starts a quest", true }, { text, isOpen })
        assert.are.equal("Starts a quest", (said({ requiredRaces = 0, requiredClasses = 0 })))
    end)

    it("know the Skyborne of both factions, whose place in the mask is past 32 bits", function()
        assert.are.equal("Starts a quest", (said({ requiredRaces = ALLIANCE }, 95)))
        assert.are.equal("Its quest is for the other faction", (said({ requiredRaces = HORDE }, 95)))
        assert.are.equal("Starts a quest", (said({ requiredRaces = HORDE }, 96, "Horde")))
        assert.are.equal("Its quest is for another race", (said({ requiredRaces = ORC }, 96, "Horde")))
    end)

    it("have LibForeverData say what the quest of the own data asks, once", function()
        local client = NewClient():login()
        local asked = 0
        _G.LibForeverData = {
            Quest = function(id)
                asked = asked + 1
                return id == 373 and { requiredRaces = ALLIANCE, preQuestSingle = { FIRST } } or nil
            end,
            Name = function(kind, id)
                return kind == "quest" and nameOf(id) or nil
            end,
        }
        local _, text = client.Addon:GetQuestUse(ITEM)
        assert.are.equal("Its quest comes after The First", text)
        client.questsDone[FIRST] = true
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
        assert.are.equal(1, asked)
    end)

    it("say what is still needed for a quest, and then the item stays for them", function()
        assert.are.same({ "Its quest needs level 61", true }, { said({ requiredLevel = 61 }) })
        assert.are.same({ "Its quest comes after The First", true }, { said({ preQuestSingle = { FIRST, SECOND } }) })
        assert.are.equal("Its quest comes after The First", (said({ preQuestGroup = { -SECOND, FIRST } })))
        assert.are.equal("Its quest comes after another quest", (said({ preQuestSingle = { SECOND } })))
    end)

    it("are content with one of some quests, and want all of others", function()
        local client = withQuestie({ preQuestSingle = { FIRST, SECOND } })
        client.questsDone[SECOND] = true
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
        client = withQuestie({ preQuestGroup = { FIRST, SECOND } })
        client.questsDone[FIRST] = true
        assert.are.equal("blocked", (client.Addon:GetQuestUse(ITEM)))
        client.questsDone[SECOND] = true
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
    end)

    it("have Polestar say what its guide still needs", function()
        local client = NewClient():login()
        _G.Polestar = {
            API = {
                IsItemNeeded = function(itemID)
                    return itemID == 1
                end,
            },
        }
        local use, text = client.Addon:GetQuestUse(1)
        assert.are.same({ "needs", "For a quest, says Polestar" }, { use, text })
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
    end)

    it("dim an item in the list only when its quest can never be taken", function()
        for fit, fields in pairs({ mine = { requiredLevel = 61 }, no = { requiredRaces = HORDE } }) do
            local client = withQuestie(fields)
            client.items[ITEM] = { "An Unsent Letter", "Quest", "Quest", "", 12, 0 }
            assert.are.equal(fit, (client.Addon:GetFit(ITEM)))
        end
    end)

    it("that break leave the answer to the next", function()
        local client = NewClient():login()
        _G.GetLibQuestieDB = function()
            return {
                Item = {
                    startQuest = function()
                        error("changed")
                    end,
                },
            }
        end
        assert.are.equal("starts", (client.Addon:GetQuestUse(ITEM)))
        assert.are.same({}, client.errors)
    end)
end)
