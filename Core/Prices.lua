local _, ns = ...

-- What an item is worth, for the line beside a roll (UI\RollHelp.lua). The game knows the vendor's
-- price, another addon the rest. One of them is asked: the player's choice, or the first that is
-- there. Each has an adapter in Prices\.

---@type Addon
local Addon = ns
local L = Addon.L

local sources = Addon.NewAdapters("prices", "prices")

local SILVER, GOLD = 100, 10000
local WEAPON, ARMOR = 2, 4 -- item class IDs

---The ways to bind of what never gets to the auction house: on pickup, and for a quest.
---@type table<integer, true>
local bound = { [1] = true, [4] = true }

---@type string[]
local parts = {}

---Adds a price source, after those that were there.
---@param source SpoilsightPriceSource
function Addon:RegisterPriceSource(source)
    Addon.AddAdapter(sources, source)
end

---Adds an amount to `parts`, unless it is not known. Coins too small to matter are left out.
---@param text string with a %s for the amount
---@param amount LibAskAroundValue in copper, of one item
---@param count integer
local function AddAmount(text, amount, count)
    local copper = (tonumber(amount) or 0) * count
    if copper <= 0 then return end
    local unit = copper >= 100 * GOLD and GOLD or copper >= GOLD and SILVER or 1
    parts[#parts + 1] = text:format(C_CurrencyInfo.GetCoinTextureString(math.floor(copper / unit) * unit))
end

---What a stack of an item brings in: at the vendor, in the auction house and, for who wants to
---know, disenchanted.
---@param link string
---@param count integer
---@return string? text nil when nothing is known
---@return boolean isKnown false while the game still loads the item
function Addon:GetValueText(link, count)
    local name, _, _, _, _, _, _, _, _, _, vendor, classID, _, bindType = C_Item.GetItemInfo(link)
    if not name then return nil, false end
    wipe(parts)
    AddAmount(L.VALUE_VENDOR, vendor, count)
    local source = sources:Current() --[[@as SpoilsightPriceSource?]]
    if source and not bound[bindType] then
        local _, price = sources:Call(source, "GetAuction", link)
        AddAmount(L.VALUE_AUCTION, price, count)
    end
    if source and self.db.profile.rollDisenchant and (classID == WEAPON or classID == ARMOR) then
        local _, price = sources:Call(source, "GetDisenchant", link)
        AddAmount(L.VALUE_DISENCHANT, price, count)
    end
    return parts[1] and table.concat(parts, ", ") or nil, true
end

---The dropdown with the addons that know prices.
---@param order integer
---@param OnChanged fun()
---@return table
function Addon:PriceOption(order, OnChanged)
    return sources:Dropdown({
        name = L.PRICES,
        desc = L.PRICES_DESC,
        order = order,
        width = 1.5,
        auto = L.STYLE_AUTO,
        none = L.UPGRADES_NONE,
        missing = L.SOURCE_MISSING,
        onChange = OnChanged,
    })
end
