local _, ns = ...

-- The favourites of other addons, which count for the wishlist (Core\Wishes.lua). All of them are
-- asked, but for those the player unticked. Each has an adapter in Wishlists\.

---@type Addon
local Addon = ns
local L = Addon.L

---@type SpoilsightFavouriteSource[]
local sources = {}

---Adds a favourite source, after those that were there.
---@param source SpoilsightFavouriteSource
function Addon:RegisterFavouriteSource(source)
    sources[#sources + 1] = source
end

---Whether the source's addon is there with favourites to read.
---@param source SpoilsightFavouriteSource
---@return boolean
local function IsUsable(source)
    local ok, answer = pcall(source.IsUsable)
    return ok and answer
end

---@param source SpoilsightFavouriteSource
---@return boolean
local function IsOn(source)
    return not Addon.db.profile.favouritesOff[source.key] and IsUsable(source)
end

---The first addon that has an item as a favourite.
---@param itemID integer
---@return string? name
function Addon:GetFavouriteSource(itemID)
    for _, source in ipairs(sources) do
        if IsOn(source) then
            local ok, answer = pcall(source.IsFavourite, itemID)
            if not ok then Addon.Log("favourites", source.key, tostring(answer)) end
            if ok and answer then return source.name end
        end
    end
    return nil
end

---Whether any addon's favourites count.
---@return boolean
function Addon:HasFavouriteSource()
    for _, source in ipairs(sources) do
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
    for i, source in ipairs(sources) do
        local isUsable = IsUsable(source)
        args[source.key] = {
            type = "toggle",
            name = isUsable and source.name or source.name .. " " .. L.SOURCE_MISSING,
            order = 1 + i,
            width = "full",
            disabled = not isUsable,
            get = function()
                return IsOn(source)
            end,
            ---@param _ table AceConfig's info
            ---@param value boolean
            set = function(_, value)
                Addon.db.profile.favouritesOff[source.key] = not value or nil
                Addon:UpdateWindow()
                Addon:RecountDungeons()
            end,
        }
    end
    return { type = "group", inline = true, name = L.FAVOURITES, order = 2, args = args }
end
