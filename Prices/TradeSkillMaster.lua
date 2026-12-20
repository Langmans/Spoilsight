local _, ns = ...

-- TradeSkillMaster, through its API for other addons: the market value, and what destroying gives,
-- which is disenchanting for gear.

---@type Addon
local Addon = ns

---@param source string one of its price sources
---@param link string
---@return number?
local function GetPrice(source, link)
    local api = TSM_API --[[@as TradeSkillMasterAPI]]
    local item = api.ToItemString(link)
    return item and api.GetCustomPriceValue(source, item)
end

Addon:RegisterPriceSource({
    key = "tsm",
    name = "TradeSkillMaster",
    IsUsable = function()
        return TSM_API ~= nil
    end,
    GetAuction = function(link)
        return GetPrice("DBMarket", link)
    end,
    GetDisenchant = function(link)
        return GetPrice("Destroy", link)
    end,
})
