local _, ns = ...

-- GearMatic (Forever and Era). No API: MarkerVerdict is what it marks the items in the bags with. It
-- looks at 60 items or 10 ms of work in a frame, and says no to everything after that. So this stays
-- below both, and only believes a no of a later moment: its own bags may have used up the frame.

---@type Addon
local Addon = ns

local MAX_ASKS, BUDGET = 50, 4 -- in a frame; the latter in milliseconds

---Link -> when it first said no to it.
---@type table<string, number>
local firstNo = {}

---What this frame had of it.
local frame, asks, spent = 0, 0, 0

---Whether there is room for another item in this frame.
---@return boolean
local function HasRoom()
    if frame ~= GetTime() then
        frame, asks, spent = GetTime(), 0, 0
    end
    return asks < MAX_ASKS and spent < BUDGET
end

Addon:RegisterUpgradeSource({
    key = "gearmatic",
    name = "GearMatic",
    wait = 0.05,
    IsUsable = function()
        return GearMatic ~= nil and GearMatic.BagOverlay ~= nil
    end,
    IsUpgrade = function(link)
        if not HasRoom() then return nil end
        local start = debugprofilestop()
        local verdict = (GearMatic --[[@as GearMaticAddon]]).BagOverlay.MarkerVerdict(link)
        asks, spent = asks + 1, spent + debugprofilestop() - start
        if not verdict or verdict.upgrade then return verdict ~= nil end
        firstNo[link] = firstNo[link] or GetTime()
        if firstNo[link] == GetTime() then return nil end
        return false
    end,
})
