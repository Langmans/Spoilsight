-- Whether an item is for the player (Core\Fit.lua): the class's armour and weapons, its specs, and the
-- class checks of other libraries.

-- Item classes and subclasses, and the equip locations that go with them.
local ARMOR, WEAPON, RECIPE, QUEST = 4, 2, 9, 12
local CLOTH, LEATHER, MAIL, PLATE, SHIELD, LIBRAM = 1, 2, 3, 4, 6, 7

---A logged-in client of a class, as high as `level`.
---@param class string
---@param opts table? NewClient options; level, specs (the game's list of them), active (per group)
---@return table client
local function clientOf(class, opts)
    opts = opts or {}
    opts.class = class
    local client = NewClient(opts)
    client.level = opts.level or 60
    client.specs, client.activeSpecs = opts.specs or {}, opts.active or {}
    return client:login()
end

local nextID = 5000
---The fit of a new item of a kind.
---@param client table
---@param classID number
---@param subclassID number
---@param equipLoc string
---@param stats table<string, number>?
---@param subtype string?
---@return string fit
local function fit(client, classID, subclassID, equipLoc, stats, subtype)
    nextID = nextID + 1
    client.items[nextID] = { "Item " .. nextID, "Type", subtype or "Subtype", equipLoc, classID, subclassID, stats }
    return (client.Addon:GetFit(nextID))
end

-- The groups of the paladin's talent tree, which are its specs 65, 66 and 70.
local PALADIN = { { 11486, "Holy" }, { 11541, "Protection" }, { 11559, "Retribution" } }

describe("the class check", function()
    it("knows the armour a class wears, and which is its own", function()
        local paladin = clientOf("PALADIN")
        assert.are.equal("mine", fit(paladin, ARMOR, PLATE, "INVTYPE_CHEST"))
        assert.are.equal("other", fit(paladin, ARMOR, MAIL, "INVTYPE_CHEST"))
        assert.are.equal("mine", fit(paladin, ARMOR, SHIELD, "INVTYPE_SHIELD"))
        assert.are.equal("mine", fit(paladin, ARMOR, LIBRAM, "INVTYPE_RELIC"))
        -- Every class wears a cloth cloak, and jewellery.
        assert.are.equal("mine", fit(paladin, ARMOR, CLOTH, "INVTYPE_CLOAK"))
        assert.are.equal("mine", fit(paladin, ARMOR, 0, "INVTYPE_FINGER"))
        local rogue = clientOf("ROGUE")
        assert.are.equal("mine", fit(rogue, ARMOR, LEATHER, "INVTYPE_CHEST"))
        assert.are.equal("other", fit(rogue, ARMOR, CLOTH, "INVTYPE_CHEST"))
        assert.are.equal("no", fit(rogue, ARMOR, MAIL, "INVTYPE_CHEST"))
        assert.are.equal("no", fit(rogue, ARMOR, SHIELD, "INVTYPE_SHIELD"))
    end)

    it("counts the armour of before level 40 as the class's own until then", function()
        local hunter = clientOf("HUNTER", { level = 20 })
        assert.are.equal("mine", fit(hunter, ARMOR, LEATHER, "INVTYPE_CHEST"))
        assert.are.equal("mine", fit(hunter, ARMOR, MAIL, "INVTYPE_CHEST"))
        hunter.level = 40
        hunter:fire("PLAYER_LEVEL_UP", 40)
        assert.are.equal("other", fit(hunter, ARMOR, LEATHER, "INVTYPE_CHEST"))
    end)

    it("knows the weapons a class can learn; a rogue's axes only on Forever", function()
        local AXE, WAND, THROWN = 0, 19, 16
        for _, era in pairs(CLIENTS) do
            local rogue = clientOf("ROGUE", { era = era })
            assert.are.equal(era and "no" or "mine", fit(rogue, WEAPON, AXE, "INVTYPE_WEAPON"))
            assert.are.equal("mine", fit(rogue, WEAPON, THROWN, "INVTYPE_THROWN"))
            assert.are.equal("no", fit(rogue, WEAPON, WAND, "INVTYPE_RANGEDRIGHT"))
        end
    end)

    it("leaves out an item for other classes, by its tooltip", function()
        local paladin = clientOf("PALADIN")
        paladin.tooltipLines = { "Judgement", "Classes: Mage, Warlock" }
        assert.are.equal("no", fit(paladin, QUEST, 0, ""))
        paladin.tooltipLines = { "Judgement", "Classes: Paladin, Warrior" }
        assert.are.equal("mine", fit(paladin, QUEST, 0, ""))
        -- An item without data yet, or a hidden line.
        paladin.tooltipLines = { SECRET }
        assert.are.equal("mine", fit(paladin, QUEST, 0, ""))
        paladin.tooltipLines = nil
        assert.are.equal("mine", fit(paladin, QUEST, 0, ""))
    end)

    it("counts a recipe only for who has the profession", function()
        for _, era in pairs(CLIENTS) do
            local client = clientOf("PALADIN", { era = era })
            client.professions = { "Blacksmithing" }
            client:fire("SKILL_LINES_CHANGED")
            assert.are.equal("mine", fit(client, RECIPE, 4, "INVTYPE_NON_EQUIP_IGNORE", nil, "Blacksmithing"))
            assert.are.equal("no", fit(client, RECIPE, 1, "INVTYPE_NON_EQUIP_IGNORE", nil, "Leatherworking"))
            -- A class book is a recipe of no profession.
            assert.are.equal("mine", fit(client, RECIPE, 0, "INVTYPE_NON_EQUIP_IGNORE", nil, "Book"))
        end
    end)

    it("does not decide for good before the game has the item", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3 } })
        client.items[9999] = nil
        local first, known = client.Addon:GetFit(9999)
        assert.are.same({ "other", false }, { first, known })
        client.items[9999] = { "Plate", "Armor", "Plate", "INVTYPE_CHEST", ARMOR, PLATE }
        local second, knownNow = client.Addon:GetFit(9999)
        assert.are.same({ "mine", true }, { second, knownNow })
        client.items[9999] = nil
        assert.are.equal("mine", (client.Addon:GetFit(9999)))
    end)
end)

describe("the specs", function()
    local STRENGTH = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 5 }
    local INTELLECT = { ITEM_MOD_INTELLECT_SHORT = 10 }

    ---@param client table
    ---@param stats table
    local function chest(client, stats)
        return fit(client, ARMOR, PLATE, "INVTYPE_CHEST", stats)
    end

    it("want their own stats; the player's active ones count at first", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3 } })
        assert.are.equal("mine", chest(client, STRENGTH))
        assert.are.equal("other", chest(client, INTELLECT))
        -- Nothing but stamina says nothing about a spec.
        assert.are.equal("mine", chest(client, { ITEM_MOD_STAMINA_SHORT = 5 }))
        -- Retribution has no use for a shield.
        assert.are.equal("other", fit(client, ARMOR, SHIELD, "INVTYPE_SHIELD", STRENGTH))
    end)

    it("count both of a dual spec", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3, 1 } })
        assert.are.equal("mine", chest(client, STRENGTH))
        assert.are.equal("mine", chest(client, INTELLECT))
        assert.are.equal("mine", fit(client, ARMOR, SHIELD, "INVTYPE_SHIELD", INTELLECT))
    end)

    it("are named when an item suits only some of those that count", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3, 1 } })
        chest(client, STRENGTH)
        assert.are.equal("Retribution", client.Addon:GetSpecNames(nextID))
        chest(client, INTELLECT)
        assert.are.equal("Holy", client.Addon:GetSpecNames(nextID))
        -- Both, so there is nothing to tell apart.
        chest(client, { ITEM_MOD_STAMINA_SHORT = 5 })
        assert.is_nil(client.Addon:GetSpecNames(nextID))
        -- No spec is told apart by a recipe, nor by an item that still loads.
        fit(client, RECIPE, 0, "INVTYPE_NON_EQUIP_IGNORE", nil, "Book")
        assert.is_nil(client.Addon:GetSpecNames(nextID))
        assert.is_nil(client.Addon:GetSpecNames(9999))
        client.Addon:SetSpecOn(66, true)
        chest(client, STRENGTH)
        assert.are.equal("Protection, Retribution", client.Addon:GetSpecNames(nextID))
    end)

    it("follow the player's ticks, per character", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3 } })
        local addon = client.Addon
        addon:SetSpecOn(65, true)
        assert.are.equal("mine", chest(client, STRENGTH))
        assert.are.equal("mine", chest(client, INTELLECT))
        addon:SetSpecOn(70, false)
        assert.are.equal("other", chest(client, STRENGTH))
        assert.are.same({ [65] = true }, addon.db.char.specs)
        -- None at all: the specs are left out of it.
        addon:SetSpecOn(65, false)
        assert.are.equal("mine", chest(client, STRENGTH))
    end)

    it("follow a change of spec while nothing is ticked by hand", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3 } })
        assert.are.equal("other", chest(client, INTELLECT))
        client.activeSpecs = { 1 }
        for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "ACTIVE_COMBAT_CONFIG_CHANGED" }) do
            client:fire(event, 1)
            assert.are.equal(event == "TRAIT_CONFIG_UPDATED" and "mine" or "other", chest(client, INTELLECT))
            client.activeSpecs = { 3 }
        end
    end)

    it("are the groups of the one talent tree a class has on Forever, in their own order", function()
        local client = clientOf("DRUID", {
            specs = { { 11328, "Balance" }, { 11347, "Feral Combat" }, { 11340, "Restoration" } },
            active = { 2 },
        })
        local ids, names = {}, {}
        for i, spec in ipairs(client.Addon:GetSpecs()) do
            ids[i], names[i] = spec.id, spec.name
        end
        assert.are.same({ 102, 103, 105 }, ids)
        assert.are.same({ "Balance", "Feral Combat", "Restoration" }, names)
        local agility = { ITEM_MOD_AGILITY_SHORT = 5 }
        assert.are.equal("mine", fit(client, ARMOR, LEATHER, "INVTYPE_CHEST", agility))
        assert.are.equal("other", fit(client, ARMOR, LEATHER, "INVTYPE_CHEST", INTELLECT))
    end)

    it("all count while no point is spent, and a second group without points adds none", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { false } })
        assert.are.equal("mine", chest(client, STRENGTH))
        assert.are.equal("mine", chest(client, INTELLECT))
        client = clientOf("PALADIN", { specs = PALADIN, active = { 3, false } })
        assert.are.equal("other", chest(client, INTELLECT))
    end)

    it("leave out a group of the tree that is not known", function()
        local client = clientOf("PALADIN", { specs = { PALADIN[1], { 999, "New" } }, active = { 1 } })
        assert.are.equal(1, #client.Addon:GetSpecs())
        assert.are.equal("other", chest(client, STRENGTH))
    end)

    it("count the talent tree with the most points on Era, also after other talents", function()
        local client = clientOf("PALADIN", { era = true })
        client.talentTabs, client.talentPoints = { "Holy", "Protection", "Retribution" }, { 5, 11, 35 }
        assert.are.equal("mine", chest(client, STRENGTH))
        assert.are.equal("other", chest(client, INTELLECT))
        client.talentPoints = { 31, 20, 0 }
        client:fire("CHARACTER_POINTS_CHANGED", 51)
        assert.are.equal("mine", chest(client, INTELLECT))
        assert.are.equal("other", chest(client, STRENGTH))
    end)

    it("are the talent trees on Era, all counting before the first point", function()
        local client = clientOf("PALADIN", { era = true })
        client.talentTabs = { "Holy", "Protection", "Retribution" }
        local names = {}
        for i, spec in ipairs(client.Addon:GetSpecs()) do
            names[i] = spec.name
        end
        assert.are.same({ "Holy", "Protection", "Retribution" }, names)
        assert.are.equal("mine", chest(client, STRENGTH))
        assert.are.equal("mine", chest(client, INTELLECT))
        assert.are.equal("other", chest(client, { ITEM_MOD_RANGED_ATTACK_POWER_SHORT = 20 }))
    end)

    it("are left out when the game says nothing about them", function()
        local client = clientOf("PALADIN")
        assert.are.same({}, client.Addon:GetSpecs())
        assert.are.equal("mine", chest(client, INTELLECT))
    end)
end)

describe("another library's class check", function()
    ---The class page of the options, as AceConfig gets it.
    ---@return table
    local function page()
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.fit.args
    end

    it("is only offered when an addon brings it", function()
        local client = clientOf("PALADIN")
        assert.are.same({ builtin = client.Addon.L.CHECK_BUILTIN }, page().check.values())
        LibStub:NewLibrary("Unfit-1.0", 14)
        LibStub:NewLibrary("LibAppropriateItems-1.0", 3)
        assert.are.equal("Unfit", page().check.values().unfit)
        assert.are.equal("LibAppropriateItems", page().check.values().appropriate)
        assert.are.equal("builtin", page().check.get())
    end)

    it("decides what can be worn: Unfit", function()
        local client = clientOf("PALADIN")
        local unfit = LibStub:NewLibrary("Unfit-1.0", 14)
        local unusable = true
        function unfit:IsItemUnusable()
            return unusable
        end
        page().check.set({}, "unfit")
        assert.are.equal("no", fit(client, ARMOR, PLATE, "INVTYPE_CHEST"))
        unusable = false
        assert.are.equal("mine", fit(client, ARMOR, PLATE, "INVTYPE_CHEST"))
        -- It has no word on which armour is the class's own: the built-in check does.
        assert.are.equal("other", fit(client, ARMOR, CLOTH, "INVTYPE_CHEST"))
        -- Something it can use that the built-in check does not know.
        assert.are.equal("mine", fit(client, WEAPON, 19, "INVTYPE_RANGEDRIGHT"))
    end)

    it("decides what can be worn: LibAppropriateItems, but not about relics and thrown", function()
        local client = clientOf("PALADIN")
        local lib = LibStub:NewLibrary("LibAppropriateItems-1.0", 3)
        local answer = false
        function lib:IsAppropriate()
            return answer
        end
        page().check.set({}, "appropriate")
        assert.are.equal("other", fit(client, ARMOR, PLATE, "INVTYPE_CHEST"))
        answer = true
        assert.are.equal("mine", fit(client, ARMOR, CLOTH, "INVTYPE_CHEST"))
        answer = nil
        assert.are.equal("no", fit(client, ARMOR, PLATE, "INVTYPE_CHEST"))
        assert.are.equal("mine", fit(client, ARMOR, LIBRAM, "INVTYPE_RELIC"))
    end)

    it("gives way to the built-in check when it is gone or fails", function()
        local client = clientOf("PALADIN")
        client.Addon.db.profile.classCheck = "unfit"
        assert.are.equal("mine", fit(client, ARMOR, PLATE, "INVTYPE_CHEST"))
        assert.are.equal("builtin", page().check.get())
        local unfit = LibStub:NewLibrary("Unfit-1.0", 14)
        assert.are.equal("unfit", page().check.get())
        unfit.IsItemUnusable = error
        assert.are.equal("mine", fit(client, ARMOR, PLATE, "INVTYPE_CHEST"))
        assert.are.same({}, client.errors)
    end)

    it("is on a page with the specs to tick", function()
        local client = clientOf("PALADIN", { specs = PALADIN, active = { 3 } })
        local specs = page().specs
        assert.are.same({ [65] = "Holy", [66] = "Protection", [70] = "Retribution" }, specs.values())
        assert.is_true(specs.get({}, 70))
        assert.is_false(specs.get({}, 65))
        specs.set({}, 65, true)
        assert.is_true(specs.get({}, 65))
        assert.is_false(specs.hidden())
        clientOf("PALADIN")
        assert.is_true(page().specs.hidden())
        assert.are.same({}, client.errors)
    end)
end)
