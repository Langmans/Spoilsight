local _, ns = ...

-- Blackthornes Equipment (Forever). Its call for other addons, Compare:IsUpgrade, knows the main spec
-- only, so this asks for the verdicts its tooltip shows: the main spec's and the off-spec's.

---@type Addon
local Addon = ns

---The verdict for the main spec or the off-spec, if it is of an upgrade the player can wear now.
---@param judge BlackthornesJudge
---@param link string
---@return BlackthornesVerdict?
local function Upgrade(judge, link)
    local verdict = judge:Judge(link)
    local compare = (BlackthornesEquipment --[[@as BlackthornesEquipmentAddon]]).Compare
    return compare.WearableUpgrade(verdict) and verdict or nil
end

Addon:RegisterUpgradeSource({
    key = "blackthornes",
    name = "Blackthornes Equipment",
    forever = true,
    IsUsable = function()
        return BlackthornesEquipment ~= nil and BlackthornesEquipment.Compare ~= nil
    end,
    IsUpgrade = function(link)
        local addon = BlackthornesEquipment --[[@as BlackthornesEquipmentAddon]]
        return (Upgrade(addon.Compare, link) or Upgrade(addon.OffSpec, link)) ~= nil
    end,
    EachSpec = function(link, Add)
        local addon = BlackthornesEquipment --[[@as BlackthornesEquipmentAddon]]
        local main, off = Upgrade(addon.Compare, link), Upgrade(addon.OffSpec, link)
        if main then Add(main.specName, main.percent) end
        if off then Add(off.specName, off.percent) end
    end,
})
