local _, ns = ...

-- ForeverGear (Forever), through its public API. That knows the profile in use only; what it makes
-- of an off-spec is not in there.

---@type Addon
local Addon = ns

Addon:RegisterUpgradeSource({
    key = "forevergear",
    name = "ForeverGear",
    forever = true,
    IsUsable = function()
        return ForeverGearAPI ~= nil and ForeverGearAPI:IsReady()
    end,
    IsUpgrade = function(link)
        return (ForeverGearAPI --[[@as ForeverGearPublicAPI]]):IsUpgrade(link)
    end,
    EachSpec = function(_, Add)
        Add((ForeverGearAPI --[[@as ForeverGearPublicAPI]]):GetActiveProfileName())
    end,
})
