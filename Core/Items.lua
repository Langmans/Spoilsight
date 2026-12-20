local _, ns = ...

-- What the rest asks about a single item: its name, its link, its tooltip, and whether the player has
-- it.

---@type Addon
local Addon = ns
local L = Addon.L

-- Marks for in a text.
Addon.WISH_ICON = "|A:auctionhouse-icon-favorite:12:12|a"
Addon.UPGRADE_ICON = "|A:bags-greenarrow:14:12|a"

local WEAPON, ARMOR, RECIPE = 2, 4, 9 -- item class IDs

---The suffix ID in a link, as of one "of the Bear"; 0 or nothing for an item without.
local SUFFIX = "|Hitem:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)"

---An item's name in its quality's colour, or that the game still loads it.
---@param itemID integer
---@return string
function Addon.ItemName(itemID)
    local name, _, quality = C_Item.GetItemInfo(itemID)
    if not name then return L.LOADING end
    return "|c" .. select(4, C_Item.GetItemQualityColor(quality)) .. name .. "|r"
end

---The item ID in a link or a text with one; nil also when the game hides it.
---@param link string?
---@return integer?
function Addon.LinkItem(link)
    if not link or Addon.IsSecret(link) then return nil end
    return tonumber(link:match("|Hitem:(%d+)")) --[[@as integer?]]
end

---Recipe -> whether the player knows it, until they learn one.
---@type table<integer, boolean>
local learned = {}

function Addon.ForgetLearned()
    wipe(learned)
end

---Whether an item is a recipe the player already knows, as its tooltip says; only on Forever.
---@param itemID integer
---@return boolean
function Addon.IsLearned(itemID)
    if learned[itemID] ~= nil then return learned[itemID] end
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    if classID ~= RECIPE then return false end
    local isLearned = Addon.FindTooltipLine(itemID, ITEM_SPELL_KNOWN) ~= nil
    -- The tooltip is not complete while the game loads the item.
    if C_Item.GetItemInfo(itemID) then learned[itemID] = isLearned end
    return isLearned
end

---Whether the player has an item, worn, in the bags or in the bank, or knows the recipe. The game
---counts by item ID, so for one with a suffix it cannot say: the player's may have other stats.
---@param itemID integer
---@param ownLink string? the link of one that drops
---@return boolean
function Addon.HasItem(itemID, ownLink)
    local suffix = ownLink and ownLink:match(SUFFIX)
    if suffix and suffix ~= "0" then return false end
    return C_Item.GetItemCount(itemID, true) > 0 or Addon.IsLearned(itemID)
end

---Whether it matters to whom an item goes: gear and recipes, not cloth or potions.
---@param itemID integer
---@return boolean
function Addon.IsPersonal(itemID)
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    return classID == WEAPON or classID == ARMOR or classID == RECIPE
end

---The line of an item's tooltip that begins with a text. Only Forever gives a tooltip as data.
---@param itemID integer
---@param start string
---@return string?
function Addon.FindTooltipLine(itemID, start)
    ---@diagnostic disable-next-line: wrong-flavor-api
    local data = C_TooltipInfo and C_TooltipInfo.GetItemByID(itemID)
    for _, line in ipairs(data and data.lines or {}) do
        local text = line.leftText
        if text and not Addon.IsSecret(text) and text:find(start, 1, true) == 1 then return text end
    end
    return nil
end
