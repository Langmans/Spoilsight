local _, ns = ...

-- Whether an item is an upgrade, as another addon says it: Spoilsight does not compare gear itself.
-- One addon is asked, the player's choice or else the first one there is. Each has an adapter in
-- Upgrades\.

---@type Addon
local Addon = ns
local L = Addon.L

local sources = Addon.NewAdapters("upgrades", "upgrades", L.SOURCE_MISSING)

local DEFAULT_WAIT = 0.3

---How many seconds to keep asking for what is not known yet while nothing new comes in.
Addon.PATIENCE = 2.5

---How long to leave the addon alone before asking again for what it could not say yet.
---@return number seconds
function Addon:GetUpgradeWait()
    local source = sources:Current() --[[@as SpoilsightUpgradeSource?]]
    return source and source.wait or DEFAULT_WAIT
end

---Adds an upgrade source, after those that were there.
---@param source SpoilsightUpgradeSource
function Addon:RegisterUpgradeSource(source)
    sources:Add(source)
end

---Whether an item the player can use and does not have is an upgrade.
---@param itemID integer
---@param ownLink string? the link of one that drops, which can have stats of its own
---@return boolean? isUpgrade nil when the addon cannot say yet
---@return string? name the addon that says so
function Addon:GetUpgrade(itemID, ownLink)
    local source = sources:Current()
    local _, link = C_Item.GetItemInfo(ownLink or itemID)
    if not source or not link or Addon.HasItem(itemID, ownLink) then return false end
    if self:GetFit(itemID, ownLink) == Addon.fits.no then return false end
    local ok, isUpgrade = sources:Call(source, "IsUpgrade", link)
    if ok and isUpgrade == nil then return nil end
    return isUpgrade == true, source.name
end

---The specs AddSpec has had: their names as keys, and what to show of them in order.
---@type table<string, true>
local named = {}
---@type string[]
local shown = {}

---Adds a spec an item is an upgrade for. Without a percentage that says something, as for an empty
---slot, the name stands alone.
---@param name string?
---@param percent number?
local function AddSpec(name, percent)
    if not name or named[name] then return end
    named[name] = true
    local rounded = math.floor((percent or 0) + 0.5)
    shown[#shown + 1] = rounded > 0 and rounded < 1000 and ("%s +%d%%"):format(name, rounded) or name
end

---The specs the addon says an upgrade is for, with their gain: "Fire +12%, Frost".
---@param itemID integer
---@param ownLink string? the link of one that drops
---@return string? specs nil when it does not say
function Addon:GetUpgradeSpecs(itemID, ownLink)
    local source = sources:Current() --[[@as SpoilsightUpgradeSource?]]
    local _, link = C_Item.GetItemInfo(ownLink or itemID)
    if not source or not source.EachSpec or not link then return nil end
    wipe(named)
    wipe(shown)
    sources:Call(source, "EachSpec", link, AddSpec)
    return #shown > 0 and table.concat(shown, ", ") or nil
end

---The dropdown with the addons that can say what an upgrade is.
---@return table
function Addon:UpgradeOption()
    return sources:Dropdown({
        name = L.UPGRADES,
        desc = L.UPGRADES_DESC,
        order = 10,
        auto = L.STYLE_AUTO,
        none = L.UPGRADES_NONE,
        OnChanged = function()
            self:UpdateWindow()
            self:RecountDungeons()
        end,
    })
end
