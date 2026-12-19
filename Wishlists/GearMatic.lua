local _, ns = ...

-- The items starred on GearMatic's drop map (Forever and Era). It makes the table at the first star.

---@type Addon
local Addon = ns

Addon:RegisterFavouriteSource({
    key = "gearmatic",
    name = "GearMatic",
    IsUsable = function()
        return GearMatic ~= nil and GearMatic.db ~= nil and GearMatic.db.global ~= nil
    end,
    IsFavourite = function(itemID)
        local starred = (GearMatic --[[@as GearMaticAddon]]).db.global.dropMapFavorites
        return starred ~= nil and starred[itemID] == true
    end,
})
