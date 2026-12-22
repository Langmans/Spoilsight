local _, ns = ...

-- ForeverMyBIS (Forever), through its global, which is no promised API. Compare weighs an item for a
-- spec: against what the player wears for the one in use, against the best they own for another.

---@type Addon
local Addon = ns

---What follows a spec's ID: a feral druid is weighed for damage and for tanking.
local SUFFIXES = { "", "-tank" }

---What Compare said in this frame, by link and spec ID: it makes tables, and a row asks for the
---arrow and for the gain.
---@type table<string, ForeverMyBisComparison|false>
local compared = {}
local comparedAt = 0

---@param fmb ForeverMyBis
---@param link string
---@param specID string
---@return ForeverMyBisComparison|false comparison false when it cannot say
local function Compare(fmb, link, specID)
    if comparedAt ~= GetTime() then
        wipe(compared)
        comparedAt = GetTime()
    end
    local key = specID .. link
    if compared[key] == nil then compared[key] = fmb.Compare(link, specID) or false end
    return compared[key]
end

---Weighs an item for every ticked spec.
---@param link string
---@param Add fun(name: string?, percent: number?)? gets each spec it is an upgrade for
---@return boolean? isUpgrade nil while ForeverMyBIS or the item still loads
local function Judge(link, Add)
    local fmb = ForeverMyBis --[[@as ForeverMyBis]]
    if not fmb.state.current then return nil end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
    if not fmb.INVTYPE_SLOTS[equipLoc] then return false end
    ---@type boolean?
    local answer
    for _, spec in ipairs(Addon:GetSpecs()) do
        ---@type ForeverMyBisComparison?
        local best
        for _, suffix in ipairs(SUFFIXES) do
            local specID = Addon.GetSpecSlug(spec) .. suffix
            local comparison = Addon:IsSpecOn(spec) and fmb.specs[specID] and Compare(fmb, link, specID)
            if comparison then
                local isUpgrade = fmb.UpgradeVerdict(comparison, comparison.red)
                answer = answer or isUpgrade
                if isUpgrade and (not best or (comparison.pct or 0) > (best.pct or 0)) then best = comparison end
            end
        end
        if best and Add then Add(spec.name, best.pct) end
    end
    return answer
end

Addon:RegisterUpgradeSource({
    key = "fmb",
    name = "ForeverMyBIS",
    forever = true,
    IsUsable = function()
        return ForeverMyBis ~= nil and ForeverMyBis.Compare ~= nil
    end,
    IsUpgrade = function(link)
        return Judge(link)
    end,
    EachSpec = function(link, Add)
        Judge(link, Add)
    end,
})
