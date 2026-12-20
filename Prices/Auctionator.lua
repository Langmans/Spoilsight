local _, ns = ...

-- Auctionator (Forever and Era), through its API for other addons, which wants to know who asks. Its
-- prices are those of the player's last scan. The disenchant value is 0 when it has no price for
-- what comes out.

---@type Addon
local Addon = ns

---@return AuctionatorAPI
local function API()
    return (Auctionator --[[@as AuctionatorAddon]]).API.v1
end

Addon:RegisterPriceSource({
    key = "auctionator",
    name = "Auctionator",
    IsUsable = function()
        return Auctionator ~= nil and Auctionator.API ~= nil and Auctionator.API.v1 ~= nil
    end,
    GetAuction = function(link)
        return API().GetAuctionPriceByItemLink(Addon.NAME, link)
    end,
    GetDisenchant = function(link)
        return API().GetDisenchantPriceByItemLink(Addon.NAME, link)
    end,
})
