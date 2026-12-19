local _, ns = ...

-- The items in AtlasLoot's favourite lists that are active for the character (Forever and Era).

---@type Addon
local Addon = ns

---AtlasLoot's own addon for favourites; nil while the player has it switched off.
---@return AtlasLootFavourites?
local function Favourites()
    local addons = AtlasLoot and AtlasLoot.Addons
    local favourites = addons and addons:GetAddon("Favourites")
    return favourites and favourites:IsEnabled() and favourites or nil
end

Addon:RegisterFavouriteSource({
    key = "atlasloot",
    name = "AtlasLoot",
    IsUsable = function()
        return Favourites() ~= nil
    end,
    IsFavourite = function(itemID)
        local favourites = Favourites() --[[@as AtlasLootFavourites]]
        return favourites:IsFavouriteItemID(itemID) and true or false
    end,
})
