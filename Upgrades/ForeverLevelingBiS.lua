local _, ns = ...

-- Forever Leveling BiS (Forever), through its public API. IsUpgrade is its bag arrow, and says no
-- when the player has those off; GetGain, since version 2 of the API, does not.

---@type Addon
local Addon = ns

Addon:RegisterUpgradeSource({
    key = "flbis",
    name = "Forever Leveling BiS",
    forever = true,
    IsUsable = function()
        return ForeverLevelingBiS_API ~= nil
    end,
    IsUpgrade = function(link)
        local api = ForeverLevelingBiS_API --[[@as ForeverLevelingBiSAPI]]
        if not api.GetGain then return api.IsUpgrade(link) end
        local gain, isLoading = api.GetGain(link)
        if not gain and isLoading then return nil end
        return gain ~= nil and gain > 0
    end,
})
