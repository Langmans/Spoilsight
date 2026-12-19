local _, ns = ...

-- Pawn (Forever and Era). PawnShouldItemLinkHaveUpgradeArrow(link) is made for other addons. It
-- spreads its work: nil when it has had its share of this moment.

---@type Addon
local Addon = ns

Addon:RegisterUpgradeSource({
    key = "pawn",
    name = "Pawn",
    IsUsable = function()
        return PawnShouldItemLinkHaveUpgradeArrow ~= nil and PawnIsReady ~= nil and PawnIsReady() == true
    end,
    IsUpgrade = function(link)
        return (PawnShouldItemLinkHaveUpgradeArrow --[[@as fun(link: string): boolean?]])(link)
    end,
    EachSpec = function(link, Add)
        if not PawnIsItemAnUpgrade or not PawnGetItemData then return end
        local class = UnitClass("player") .. ": "
        ---@type PawnUpgrade[]
        local upgrades = PawnIsItemAnUpgrade(PawnGetItemData(link)) or {} -- nil when only the item level is higher
        for _, upgrade in ipairs(upgrades) do
            local name = upgrade.LocalizedScaleName
            if name:find(class, 1, true) == 1 then name = name:sub(#class + 1) end
            Add(name, upgrade.PercentUpgrade * 100)
        end
    end,
})
