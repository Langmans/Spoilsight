local _, ns = ...

-- Cheap Upgrades (Forever). No API: WatchedInfo is what its tooltip shows, a verdict for each spec
-- the player follows.

---@type Addon
local Addon = ns

---Whether a verdict is of an upgrade the player can wear now.
---@param info CheapUpgradesInfo
---@return boolean
local function IsNow(info)
    return info.state == "upgrade" and not info.reqLevel
end

Addon:RegisterUpgradeSource({
    key = "cheapupgrades",
    name = "Cheap Upgrades",
    forever = true,
    IsUsable = function()
        return CheapUpgrades ~= nil and CheapUpgrades.WatchedInfo ~= nil
    end,
    IsUpgrade = function(link)
        local addon = CheapUpgrades --[[@as CheapUpgradesAddon]]
        -- It has yet to look at the player's gear.
        if not addon.ctx then return nil end
        for _, entry in ipairs(addon:WatchedInfo(link)) do
            if IsNow(entry.info) then return true end
        end
        return false
    end,
    EachSpec = function(link, Add)
        for _, entry in
            ipairs((CheapUpgrades --[[@as CheapUpgradesAddon]]):WatchedInfo(link))
        do
            if IsNow(entry.info) then Add(entry.info.specName, entry.info.pct) end
        end
    end,
})
