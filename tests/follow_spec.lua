-- The loot sources' own windows, kept at the boss the run is at (Core\Sources.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local MODULE = "AtlasLootClassic_DungeonsAndRaids"

---The pages the journal was opened at, as "dungeon boss".
---@type string[]
local pages

---A client with a journal window, in the Hall of Thanes.
---@param isOn boolean the option
---@return table client
---@return table journal its window
local function withJournal(isOn)
    local client = lootAddons.clientWith({ fdj = true })
    pages = {}
    local journal = CreateFrame("Frame", "ForeverDungeonJournalFrame")
    journal:Hide()
    ForeverDungeonJournal_NS.OpenBossPage = function(dungeon, index)
        pages[#pages + 1] = dungeon .. " " .. index
    end
    client.Addon.db.profile.followSources = isOn
    client:enter(HALL_OF_THANES)
    return client, journal
end

---AtlasLoot's window with its three selectors, which set db.GUI.selected as the real ones do.
---@param atlas table
---@param known string the dungeon its list has
---@return table frame
local function addAtlasWindow(atlas, known)
    local selected = { "AtlasLootClassic_PvP", "Some set", 1 }
    local frame = CreateFrame("Frame", "AtlasLootFrame")
    local function selector(place)
        return {
            SetSelected = function(_, id)
                if place ~= 2 or id == known then selected[place] = id end
            end,
        }
    end
    frame.moduleSelect, frame.subCatSelect, frame.boss = selector(1), selector(2), selector(3)
    atlas.db = { GUI = { selected = selected } }
    atlas.GUI = { frame = frame }
    return frame
end

describe("a source's window", function()
    after_each(function()
        lootAddons.remove()
        _G.ForeverDungeonJournalFrame = nil
    end)

    it("stays as it is unless the player wants it to follow", function()
        local client, journal = withJournal(false)
        journal:Show()
        client.Addon:SelectBoss(2)
        assert.are.same({}, pages)
    end)

    it("is never opened, but is at the boss each time the player opens it", function()
        local client, journal = withJournal(true)
        assert.are.same({}, pages)
        assert.is_false(journal:IsShown())
        journal:Show()
        assert.are.same({ "Hall of Thanes 1" }, pages)
        journal:Hide()
        journal:Show()
        assert.are.equal(2, #pages)
        assert.are.same({}, client.errors)
    end)

    it("goes along while it is open, once per boss", function()
        local client, journal = withJournal(true)
        journal:Show()
        wipe(pages)
        client:fire("ENCOUNTER_START", 9003, "Magmatus", 1, 5)
        assert.are.same({ "Hall of Thanes 3" }, pages)
        client.Addon:SelectBoss(3)
        assert.are.equal(1, #pages)
        client.Addon:SelectBoss(2)
        assert.are.same({ "Hall of Thanes 3", "Hall of Thanes 2" }, pages)
    end)

    it("is left alone outside the dungeon, and when the source is off", function()
        local client, journal = withJournal(true)
        client:enter(nil)
        journal:Show()
        assert.are.same({}, pages)
        journal:Hide()
        client:enter(HALL_OF_THANES)
        client.Addon:SetSourceOn("loot", "fdj", false)
        journal:Show()
        assert.are.same({}, pages)
    end)

    it("follows from the moment the option is ticked", function()
        local _, journal = withJournal(false)
        journal:Show()
        local option =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.sources.args.follow
        assert.is_false(option.get())
        option.set(nil, true)
        assert.is_true(option.get())
        assert.are.same({ "Hall of Thanes 1" }, pages)
    end)

    it("that breaks costs nothing else", function()
        local client, journal = withJournal(true)
        ForeverDungeonJournal_NS.OpenBossPage = function()
            error("boom")
        end
        journal:Show()
        client.Addon:SelectBoss(2)
        assert.are.same({}, client.errors)
    end)

    for name, era in pairs(CLIENTS) do
        it("of AtlasLoot goes to the module, the dungeon and the boss: " .. name, function()
            local client = lootAddons.clientWith({ atlasloot = true }, { era = era })
            client.Addon.db.profile.followSources = true
            local frame = addAtlasWindow(AtlasLoot, "HallOfThanes")
            client:enter(HALL_OF_THANES)
            local selected = AtlasLoot.db.GUI.selected
            assert.are.same({ MODULE, "HallOfThanes", 1 }, selected)
            client.Addon:SelectBoss(2)
            assert.are.same({ MODULE, "HallOfThanes", 2 }, selected)
            assert.is_true(frame:IsShown())
            assert.are.same({}, client.errors)
        end)
    end

    it("of AtlasLoot keeps its boss when its list does not have the dungeon", function()
        local client = lootAddons.clientWith({ atlasloot = true })
        client.Addon.db.profile.followSources = true
        addAtlasWindow(AtlasLoot, "another")
        client:enter(HALL_OF_THANES)
        client.Addon:SelectBoss(2)
        assert.are.same({ MODULE, "Some set", 1 }, AtlasLoot.db.GUI.selected)
    end)

    it("that does not know the boss stays where it is", function()
        local client, journal = withJournal(true)
        client.Addon:GetRun().dungeon.bosses[1].key = 999
        journal:Show()
        assert.are.same({}, pages)
        assert.are.same({}, client.errors)
    end)
end)
