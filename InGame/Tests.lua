--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist and what they return. tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, Exists = Unit.AreEqual, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

function Tests:CallsExist()
    Exists(C_Timer.After)
    Exists(C_AddOns.GetAddOnMetadata)
    Exists(Settings.RegisterAddOnCategory)
    Exists(Screenshot)
    Exists(GetInstanceInfo)
    Exists(GetRealZoneText)
    Exists(C_Item.GetItemInfo)
    Exists(C_Item.GetItemInfoInstant)
    Exists(C_Item.GetItemQualityColor)
    Exists(IsModifiedClick)
    Exists(HandleModifiedItemClick)
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(C_Item.GetItemStats or GetItemStats)
    Exists(C_EventUtils.IsEventValid)
    Exists(GetNumLootItems)
    Exists(GetLootSlotLink)
    Exists(GetLootRollItemLink)
    Exists(tContains)
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(Addon.isEra or C_LootHistory.GetSortedDropsForEncounter)
    Exists(ITEM_CLASSES_ALLOWED)
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(GetNumSpecializations or GetNumTalentTabs)
end

-- The fourth value is the hex code, not an alpha to pass on to SetTextColor.
function Tests:QualityColorEndsInHex()
    AreEqual("string", type((select(4, C_Item.GetItemQualityColor(3)))))
end

function Tests:SpecsAreKnown()
    Exists(Addon:GetSpecs()[1])
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end
--@end-debug@
