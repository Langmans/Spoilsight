local _, ns = ...

-- Whether an item is an upgrade, as another addon says it: Spoilsight does not compare gear itself.
-- One addon is asked, the player's choice or else the first one there is. Each has an adapter in
-- Upgrades\.

---@type Addon
local Addon = ns
local L = Addon.L

local AUTO, NONE = "auto", "none"

---The sources this client can have, in the order Automatic looks for one.
---@type SpoilsightUpgradeSource[]
local sources = {}

---@return string
local function NotInstalled()
    return L.SOURCE_MISSING
end

---The same question, with no for an answer when the addon breaks on it.
---@param Ask fun(): boolean
---@return fun(): boolean
local function Guarded(Ask)
    return function()
        local ok, answer = pcall(Ask)
        return ok and answer
    end
end

---Adds an upgrade source, after those that were there.
---@param source SpoilsightUpgradeSource
function Addon:RegisterUpgradeSource(source)
    if source.forever and Addon.isEra then return end
    source.IsUsable = Guarded(source.IsUsable)
    source.WhyMissing = NotInstalled
    sources[#sources + 1] = source
end

---The choice that counts now: automatic when the chosen addon is gone.
---@return string
local function Choice()
    local chosen = Addon.db.profile.upgrades
    for _, source in ipairs(sources) do
        if source.key == chosen and source.IsUsable() then return chosen end
    end
    return chosen == NONE and NONE or AUTO
end

---The addon to ask, if any.
---@return SpoilsightUpgradeSource?
local function CurrentSource()
    local choice = Choice()
    if choice == NONE then return nil end
    for _, source in ipairs(sources) do
        if (choice == AUTO or choice == source.key) and source.IsUsable() then return source end
    end
    return nil
end

---Whether an item the player can use and does not have is an upgrade.
---@param itemID integer
---@param ownLink string? the link of one that drops, which can have stats of its own
---@return boolean? isUpgrade nil when the addon cannot say yet
---@return string? name the addon that says so
function Addon:GetUpgrade(itemID, ownLink)
    local source = CurrentSource()
    local _, link = C_Item.GetItemInfo(ownLink or itemID)
    if not source or not link or Addon.HasItem(itemID, ownLink) then return false end
    if self:GetFit(itemID, ownLink) == Addon.fits.no then return false end
    local ok, isUpgrade = pcall(source.IsUpgrade, link)
    if not ok then
        Addon.Log("upgrades", source.key, tostring(isUpgrade))
        return false
    end
    if isUpgrade == nil then return nil end
    return isUpgrade == true, source.name
end

---The dropdown with the addons that can say what an upgrade is.
---@return table
function Addon:UpgradeOption()
    return Addon.ChoiceOption({
        name = L.UPGRADES,
        desc = L.UPGRADES_DESC,
        order = 10,
        always = { { key = AUTO, name = L.STYLE_AUTO }, { key = NONE, name = L.UPGRADES_NONE } },
        choices = sources,
        get = Choice,
        set = function(key)
            local profile = self.db.profile
            profile.upgrades = key
            self:UpdateWindow()
        end,
    })
end
