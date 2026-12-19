local _, ns = ...

-- Whether an item is an upgrade, as another addon says it: Spoilsight does not compare gear itself.
-- One addon is asked, the player's choice or else the first one there is.

---@type Addon
local Addon = ns
local L = Addon.L

local AUTO, NONE = "auto", "none"

---@return string
local function NotInstalled()
    return L.SOURCE_MISSING
end

---Link -> when GearMatic first said no to it.
---@type table<string, number>
local firstNo = {}

---In the order Automatic looks for one, the most used on CurseForge first.
---@type SpoilsightUpgradeSource[]
local sources = {
    {
        key = "pawn",
        name = "Pawn",
        WhyMissing = NotInstalled,
        IsUsable = function()
            return PawnShouldItemLinkHaveUpgradeArrow ~= nil and PawnIsReady ~= nil and PawnIsReady() == true
        end,
        -- It spreads its work: nil when it has had its share of this moment.
        IsUpgrade = function(link)
            return (PawnShouldItemLinkHaveUpgradeArrow --[[@as fun(link: string): boolean?]])(link)
        end,
    },
    {
        key = "flbis",
        name = "Forever Leveling BiS",
        forever = true,
        WhyMissing = NotInstalled,
        IsUsable = function()
            return ForeverLevelingBiS_API ~= nil
        end,
        IsUpgrade = function(link)
            local api = ForeverLevelingBiS_API --[[@as ForeverLevelingBiSAPI]]
            -- IsUpgrade is its bag arrow, and says no when the player has those off.
            if not api.GetGain then return api.IsUpgrade(link) end
            local gain, isLoading = api.GetGain(link)
            if not gain and isLoading then return nil end
            return gain ~= nil and gain > 0
        end,
    },
    {
        key = "gearmatic",
        name = "GearMatic",
        WhyMissing = NotInstalled,
        IsUsable = function()
            return GearMatic ~= nil and GearMatic.BagOverlay ~= nil
        end,
        IsUpgrade = function(link)
            local verdict = (GearMatic --[[@as GearMaticAddon]]).BagOverlay.MarkerVerdict(link)
            if not verdict or verdict.upgrade then return verdict ~= nil end
            -- It also says no to what it has not looked at yet, so only a no of a later moment counts.
            firstNo[link] = firstNo[link] or GetTime()
            if firstNo[link] == GetTime() then return nil end
            return false
        end,
    },
    {
        key = "geardelta",
        name = "GearDelta",
        forever = true,
        WhyMissing = NotInstalled,
        IsUsable = function()
            return GearDelta ~= nil and GearDelta.Model ~= nil
        end,
        IsUpgrade = function(link)
            local addon = GearDelta --[[@as GearDeltaAddon]]
            local result = addon.Model:CompareItem(link)
            if not result then return result end
            local spec = addon:IconSpecResult(result)
            return spec ~= nil and spec.pct > 0
        end,
    },
}

---The sources this client can have. One whose addon breaks on the question counts as not usable.
---@type SpoilsightUpgradeSource[]
local known = {}
for _, source in ipairs(sources) do
    if not (source.forever and Addon.isEra) then known[#known + 1] = source end
    local Ask = source.IsUsable
    source.IsUsable = function()
        local ok, isUsable = pcall(Ask)
        return ok and isUsable
    end
end

---The choice that counts now: automatic when the chosen addon is gone.
---@return string
local function Choice()
    local chosen = Addon.db.profile.upgrades
    for _, source in ipairs(known) do
        if source.key == chosen and source.IsUsable() then return chosen end
    end
    return chosen == NONE and NONE or AUTO
end

---The addon to ask, if any.
---@return SpoilsightUpgradeSource?
local function CurrentSource()
    local choice = Choice()
    if choice == NONE then return nil end
    for _, source in ipairs(known) do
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
        choices = known,
        get = Choice,
        set = function(key)
            local profile = self.db.profile
            profile.upgrades = key
            self:UpdateWindow()
        end,
    })
end
