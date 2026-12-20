local _, ns = ...

-- The wishlist: the items the player starred in the window, per character. Each keeps the boss and
-- the dungeon it was starred at, so a tooltip needs no loot source. An item the player has got
-- stays on the list, but is no longer wanted: nothing points it out.

---@type Addon
local Addon = ns
local L = Addon.L

---The items whose name the options wait for, so each is asked for once.
---@type table<integer, true>
local asked = {}

---@return table<integer, SpoilsightWish>
local function Wishes()
    return Addon.db.char.wishes
end

local function RefreshOptions()
    LibStub("AceConfigRegistry-3.0"):NotifyChange(Addon.NAME)
end

---Puts an item on the wishlist, or takes it off.
---@param itemID integer
---@param boss string
---@param dungeon string
function Addon:ToggleWish(itemID, boss, dungeon)
    local wishes = Wishes()
    wishes[itemID] = not wishes[itemID] and { boss = boss, dungeon = dungeon } or nil
    RefreshOptions()
    self:UpdateWindow()
    self:RecountDungeons()
end

---@param itemID integer
---@return boolean
function Addon:IsWish(itemID)
    return Wishes()[itemID] ~= nil
end

---Whether an item is on the wishlist, or another addon's favourite, and the player has none.
---@param itemID integer
---@return boolean
function Addon:IsWanted(itemID)
    local isWish = self:IsWish(itemID) or self:GetFavouriteSource(itemID) ~= nil
    return isWish and not Addon.HasItem(itemID)
end

---Whether there can be a wanted item at all.
---@return boolean
local function HasWishes()
    return next(Wishes()) ~= nil or Addon:HasFavouriteSource()
end

---How likely it is that the bosses still alive drop a wanted item, one or more.
---@param run SpoilsightRun
---@return number? chance in percent; nil when none is wanted, or no chance is known
---@return boolean isComplete false when the chance of some is not known, so it is at least this
function Addon:GetWishChance(run)
    local missing, isComplete = 1, true
    if not HasWishes() then return nil, isComplete end
    for index, boss in ipairs(run.dungeon.bosses) do
        for _, item in ipairs(not run.killed[index] and self:GetBossItems(boss) or {}) do
            if self:IsWanted(item.itemID) then
                isComplete = isComplete and item.chance ~= nil
                missing = missing * (1 - (item.chance or 0) / 100)
            end
        end
    end
    return missing < 1 and (1 - missing) * 100 or nil, isComplete
end

---The wanted items of a boss.
---@param boss SpoilsightDungeonBoss
---@return integer[]
function Addon:GetWanted(boss)
    local wanted = {}
    if not HasWishes() then return wanted end
    for _, item in ipairs(self:GetBossItems(boss)) do
        if self:IsWanted(item.itemID) then wanted[#wanted + 1] = item.itemID end
    end
    return wanted
end

---Prints a line with an item's link in it, once the game has the item.
---@param itemID integer
---@param text string with a %s for the link
local function PrintItem(itemID, text)
    Item:CreateFromItemID(itemID):ContinueOnItemLoad(function()
        local _, link = C_Item.GetItemInfo(itemID)
        Addon:Print(Addon.WISH_ICON .. " " .. text:format(link))
    end)
end

---Says in chat which bosses of a dungeon have a wanted item.
---@param dungeon SpoilsightDungeon
function Addon:AnnounceWishes(dungeon)
    for _, boss in ipairs(dungeon.bosses) do
        for _, itemID in ipairs(self:GetWanted(boss)) do
            PrintItem(itemID, L.WISH_HERE .. " " .. boss.name:gsub("%%", "%%%%"))
        end
    end
end

---Says in chat that an item dropped, when it is wanted.
---@param itemID integer
function Addon:AnnounceDrop(itemID)
    if self:IsWanted(itemID) then PrintItem(itemID, L.WISH_DROPPED) end
end

---Adds where an item on the wishlist drops to its tooltip.
---@param tooltip GameTooltip
---@param itemID integer?
local function AddWish(tooltip, itemID)
    if not itemID or Addon.IsSecret(itemID) then return end
    local wish = Wishes()[itemID]
    if not wish then return end
    tooltip:AddLine(Addon.WISH_ICON .. " " .. L.WISH_FROM:format(wish.boss, wish.dungeon), 1, 0.82, 0)
end

---Era runs the script twice for a recipe, so a tooltip gets its line once until it is cleared.
---@param tooltip GameTooltip
local function HookTooltip(tooltip)
    local isDone = false
    tooltip:HookScript("OnTooltipCleared", function()
        isDone = false
    end)
    tooltip:HookScript("OnTooltipSetItem", function()
        local _, link = tooltip:GetItem()
        local itemID = Addon.LinkItem(link)
        if isDone or not itemID then return end
        isDone = true
        AddWish(tooltip, itemID)
    end)
end

function Addon:SetupWishes()
    if GameTooltip:HasScript("OnTooltipSetItem") then
        HookTooltip(GameTooltip)
        HookTooltip(ItemRefTooltip)
        return
    end
    ---@param tooltip GameTooltip
    ---@param data { id: integer? }
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        AddWish(tooltip, data.id)
    end)
end

---The items on the wishlist by dungeon, then boss.
---@return integer[]
local function SortedWishes()
    local wishes = Wishes()
    ---@type integer[]
    local list = {}
    for itemID in pairs(wishes) do
        list[#list + 1] = itemID
    end
    ---@param a integer
    ---@param b integer
    table.sort(list, function(a, b)
        local wa, wb = wishes[a], wishes[b]
        if wa.dungeon ~= wb.dungeon then return wa.dungeon < wb.dungeon end
        if wa.boss ~= wb.boss then return wa.boss < wb.boss end
        return a < b
    end)
    return list
end

---The page with the starred items; unticking one takes it off.
---@return table
function Addon:WishOptions()
    local wishes = Wishes()
    ---@type table<string, table>
    local args = {
        desc = { type = "description", name = L.WISHLIST_DESC, order = 1 },
        others = self:FavouriteOptions(),
        empty = { type = "description", name = L.WISHLIST_EMPTY, order = 3, hidden = next(wishes) ~= nil },
    }
    for i, itemID in ipairs(SortedWishes()) do
        local wish = wishes[itemID]
        local name = self.ItemName(itemID)
        if name == L.LOADING and not asked[itemID] then
            asked[itemID] = true
            Item:CreateFromItemID(itemID):ContinueOnItemLoad(RefreshOptions)
        end
        args["item" .. itemID] = {
            type = "toggle",
            name = name .. "  |cff808080" .. L.WISH_PLACE:format(wish.boss, wish.dungeon) .. "|r",
            order = 3 + i,
            width = "full",
            get = function()
                return Addon:IsWish(itemID)
            end,
            set = function()
                Addon:ToggleWish(itemID, wish.boss, wish.dungeon)
            end,
        }
    end
    return { type = "group", name = L.WISHLIST, order = 30, args = args }
end
