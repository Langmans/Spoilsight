local _, ns = ...

-- GearMatic (Forever and Era). No API: MarkerVerdict is what it marks the items in the bags with.

---@type Addon
local Addon = ns

---Link -> when it first said no to it.
---@type table<string, number>
local firstNo = {}

Addon:RegisterUpgradeSource({
    key = "gearmatic",
    name = "GearMatic",
    IsUsable = function()
        return GearMatic ~= nil and GearMatic.BagOverlay ~= nil
    end,
    IsUpgrade = function(link)
        local verdict = (GearMatic --[[@as GearMaticAddon]]).BagOverlay.MarkerVerdict(link)
        if not verdict or verdict.upgrade then return verdict ~= nil end
        -- It also says no to what it has not looked at yet, so only a no of a later moment counts.
        firstNo[link] = firstNo[link] or GetTime()
        if firstNo[link] == GetTime() then return nil end
        return false
    end,
})
