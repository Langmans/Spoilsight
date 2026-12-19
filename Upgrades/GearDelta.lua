local _, ns = ...

-- GearDelta (Forever). No API: CompareItem gives the change in percent per spec, and IconSpecResult
-- the one of the spec it shows on icons.

---@type Addon
local Addon = ns

Addon:RegisterUpgradeSource({
    key = "geardelta",
    name = "GearDelta",
    forever = true,
    IsUsable = function()
        return GearDelta ~= nil and GearDelta.Model ~= nil
    end,
    IsUpgrade = function(link)
        local addon = GearDelta --[[@as GearDeltaAddon]]
        local result = addon.Model:CompareItem(link)
        if not result then return result end
        local spec = addon:IconSpecResult(result)
        return spec ~= nil and spec.pct > 0
    end,
})
