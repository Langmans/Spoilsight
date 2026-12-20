local _, ns = ...

-- The items on the wish lists of Forever Leveling BiS (Forever), through its public API since
-- version 6: the character's own lists and the account's. On those of the account other characters
-- have items too, which are left out.

---@type Addon
local Addon = ns

---The items on the lists; nil until they are read again.
---@type table<integer, true>?
local wished
local isListening = false

local function OnChanged()
    wished = nil
    Addon:QueueWindow()
    Addon:RecountDungeons()
end

---@param api ForeverLevelingBiSAPI
---@return table<integer, true>? wished nil before it has its data
local function Read(api)
    ---@type ForeverLevelingBiSWishList[]?
    local lists = api.GetWishLists and api.GetWishLists()
    if not lists then return nil end
    if not isListening and api.OnWishListChanged then
        isListening = true
        api.OnWishListChanged(OnChanged)
    end
    local me = UnitName("player")
    ---@type table<integer, true>
    local found = {}
    for _, list in ipairs(lists) do
        for _, item in ipairs(list.items) do
            if not item.by or item.by == me then found[item.id] = true end
        end
    end
    return found
end

Addon:RegisterFavouriteSource({
    key = "flbis",
    name = "Forever Leveling BiS",
    forever = true,
    IsUsable = function()
        return ForeverLevelingBiS_API ~= nil and ForeverLevelingBiS_API.GetWishLists ~= nil
    end,
    IsFavourite = function(itemID)
        wished = wished or Read(ForeverLevelingBiS_API --[[@as ForeverLevelingBiSAPI]])
        return wished ~= nil and wished[itemID] == true
    end,
})
