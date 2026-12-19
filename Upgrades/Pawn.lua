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
})
