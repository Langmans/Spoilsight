local _, ns = ...

-- The favourites of other addons, which count for the wishlist (Core\Wishes.lua). All of them are
-- asked, but for those the player unticked. Each has an adapter in Wishlists\.

---@type Addon
local Addon = ns
local L = Addon.L

local sources = Addon.NewAdapters("favourites")

---Adds a favourite source, after those that were there.
---@param source SpoilsightFavouriteSource
function Addon:RegisterFavouriteSource(source)
    Addon.AddAdapter(sources, source)
end

---Whether the source's addon is there with favourites to read, and the player has it ticked.
---@param source LibAskAroundAdapter
---@return boolean
local function IsOn(source)
    return not Addon.db.profile.favouritesOff[source.key] and sources:IsUsable(source)
end

---The first addon that has an item as a favourite.
---@param itemID integer
---@return string? name
function Addon:GetFavouriteSource(itemID)
    for _, source in ipairs(sources.list) do
        if IsOn(source) then
            local _, isFavourite = sources:Call(source, "IsFavourite", itemID)
            if isFavourite then return source.name end
        end
    end
    return nil
end

---Whether any addon's favourites count.
---@return boolean
function Addon:HasFavouriteSource()
    for _, source in ipairs(sources.list) do
        if IsOn(source) then return true end
    end
    return false
end

---A checkbox per addon, grey for one that is not there.
---@return table
function Addon:FavouriteOptions()
    ---@type table<string, table>
    local args = {
        desc = { type = "description", name = L.FAVOURITES_DESC, order = 1 },
    }
    for i, source in ipairs(sources.list) do
        args[source.key] = Addon.AdapterToggle(sources, source --[[@as SpoilsightAdapter]], {
            order = 1 + i,
            width = "full",
            isOn = function()
                return IsOn(source)
            end,
            setOn = function(on)
                Addon.db.profile.favouritesOff[source.key] = not on or nil
                Addon:UpdateWindow()
                Addon:RecountDungeons()
            end,
        })
    end
    return { type = "group", inline = true, name = L.FAVOURITES, order = 2, args = args }
end
