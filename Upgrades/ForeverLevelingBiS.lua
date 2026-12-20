local _, ns = ...

-- Forever Leveling BiS (Forever), through its public API. IsUpgrade is its bag arrow, and says no
-- when the player has those off; GetGain, since version 2 of the API, does not. Since version 4 the
-- player's specs each have a line: the main one first, then the off specs.

---@type Addon
local Addon = ns

---What an older version has: the main spec only, without a name.
---@type ForeverLevelingBiSLine[]
local MAIN_ONLY = { {} }

---The spec lines, asked once for all items of a moment.
---@type ForeverLevelingBiSLine[]
local lines = MAIN_ONLY
local askedAt = -1

---@param api ForeverLevelingBiSAPI
---@return ForeverLevelingBiSLine[]
local function GetLines(api)
    if askedAt ~= GetTime() then
        askedAt = GetTime()
        lines = api.GetSpecLines and api.GetSpecLines() or MAIN_ONLY
    end
    return lines
end

---Whether a gain is one the addon shows as an upgrade.
---@param api ForeverLevelingBiSAPI
---@param gain number?
---@return boolean
local function IsGain(api, gain)
    if not gain then return false end
    return gain > 0 and gain >= (api.UPGRADE_GAIN or 0)
end

Addon:RegisterUpgradeSource({
    key = "flbis",
    name = "Forever Leveling BiS",
    forever = true,
    IsUsable = function()
        return ForeverLevelingBiS_API ~= nil
    end,
    IsUpgrade = function(link)
        local api = ForeverLevelingBiS_API --[[@as ForeverLevelingBiSAPI]]
        if not api.GetGain then return api.IsUpgrade(link) end
        local isWaiting = false
        for line in ipairs(GetLines(api)) do
            local gain, isLoading = api.GetGain(link, line)
            if IsGain(api, gain) then return true end
            isWaiting = isWaiting or not gain and isLoading == true
        end
        if isWaiting then return nil end
        return false
    end,
    EachSpec = function(link, Add)
        local api = ForeverLevelingBiS_API --[[@as ForeverLevelingBiSAPI]]
        if not api.GetSpecLines or not api.GetGain then return end
        for line, spec in ipairs(GetLines(api)) do
            if IsGain(api, (api.GetGain(link, line))) then Add(spec.label) end
        end
    end,
})
