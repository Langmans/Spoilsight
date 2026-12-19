local _, ns = ...

-- The items starred in Exehn's Dungeon Journal (Forever).

---@type Addon
local Addon = ns

Addon:RegisterFavouriteSource({
    key = "journal",
    name = "Dungeon Journal",
    IsUsable = function()
        return ForeverDungeonJournal_NS ~= nil and ForeverDungeonJournal_NS.IsFavouriteItem ~= nil
    end,
    IsFavourite = function(itemID)
        return (ForeverDungeonJournal_NS --[[@as ForeverDungeonJournalNS]]).IsFavouriteItem(itemID)
    end,
})
