local _, ns = ...

-- GearDelta (Forever). No API: CompareItem gives the change in percent for each spec it knows of the
-- player: the current one, the second one and the planned one.

---@type Addon
local Addon = ns

local KEYS = { "current", "secondary", "planned" }

Addon:RegisterUpgradeSource({
    key = "geardelta",
    name = "GearDelta",
    forever = true,
    IsUsable = function()
        return GearDelta ~= nil and GearDelta.Model ~= nil
    end,
    IsUpgrade = function(link)
        local result = (GearDelta --[[@as GearDeltaAddon]]).Model:CompareItem(link)
        if not result then return result end
        -- No specs for an item that is worn.
        for _, spec in pairs(result.specs or {}) do
            if spec.pct > 0 then return true end
        end
        return false
    end,
    EachSpec = function(link, Add)
        local result = (GearDelta --[[@as GearDeltaAddon]]).Model:CompareItem(link)
        for _, key in ipairs(KEYS) do
            local spec = result and result.specs and result.specs[key]
            if spec and spec.pct > 0 then Add(spec.specName, spec.pct) end
        end
    end,
})
