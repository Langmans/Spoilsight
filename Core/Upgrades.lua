local _, ns = ...

-- Whether an item is an upgrade, as another addon says it: Spoilsight does not compare gear itself.
-- One addon is asked, the player's choice or else the first one there is. Each has an adapter in
-- Upgrades\.

---@type Addon
local Addon = ns
local L = Addon.L

local sources = Addon.NewAdapters("upgrades", "upgrades")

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
    Addon.AddAdapter(sources, source)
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

---A spec with its gain, like "Fury +12%".
---@param name string
---@param percent number?
---@return string? text nil without a percentage that says something, as for an empty slot
local function GainText(name, percent)
    local rounded = math.floor((percent or 0) + 0.5)
    return rounded > 0 and rounded < 1000 and ("%s +%d%%"):format(name, rounded) or nil
end

---Adds a spec an item is an upgrade for; without a percentage the name stands alone.
---@param name string?
---@param percent number?
local function AddSpec(name, percent)
    if not name or named[name] then return end
    named[name] = true
    shown[#shown + 1] = GainText(name, percent) or name
end

---Hands every spec the addon says an upgrade is for to `Add`.
---@param item string|integer
---@param Add fun(name: string?, percent: number?)
local function EachSpec(item, Add)
    local source = sources:Current() --[[@as SpoilsightUpgradeSource?]]
    local _, link = C_Item.GetItemInfo(item)
    if source and source.EachSpec and link then sources:Call(source, "EachSpec", link, Add) end
end

---The specs the addon says an upgrade is for, with their gain: "Fire +12%, Frost".
---@param itemID integer
---@param ownLink string? the link of one that drops
---@return string? specs nil when it does not say
function Addon:GetUpgradeSpecs(itemID, ownLink)
    wipe(named)
    wipe(shown)
    EachSpec(ownLink or itemID, AddSpec)
    return #shown > 0 and table.concat(shown, ", ") or nil
end

---What PickGain chose, and the name of the spec it looks for.
---@type string?, string?
local gain, mainSpec

---Keeps the gain of the main spec, or else the first there is. An addon can say more than the name
---of the spec, like "Paladin Retribution".
---@param name string?
---@param percent number?
local function PickGain(name, percent)
    local text = name and GainText(name, percent)
    if text and (not gain or mainSpec and text:find(mainSpec, 1, true)) then gain = text end
end

---How much of an upgrade an item is for the spec in use: "Fire +12%". For an item that only gains
---for another spec, that one.
---@param itemID integer
---@return string? gain nil when the addon gives no percentage
function Addon:GetUpgradeGain(itemID)
    local spec = self:GetMainSpec()
    gain, mainSpec = nil, spec and spec.name
    EachSpec(itemID, PickGain)
    return gain
end

---The dropdown with the addons that can say what an upgrade is.
---@return table
function Addon:UpgradeOption()
    return sources:Dropdown({
        name = L.UPGRADES,
        desc = L.UPGRADES_DESC,
        order = 10,
        width = 1.5,
        auto = L.STYLE_AUTO,
        none = L.UPGRADES_NONE,
        missing = L.SOURCE_MISSING,
        onChange = function()
            self:UpdateWindow()
            self:RecountDungeons()
        end,
    })
end
