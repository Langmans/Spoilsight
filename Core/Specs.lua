local _, ns = ...

-- The specs of the player's class, which of them count, and the stats each one wants. Forever lists
-- them as specs, Era as talent trees. The game says nothing about which items suit a spec, so that
-- goes by the item's stats.

---@type Addon
local Addon = ns

local UNKNOWN_ICON = 134400 -- the question mark

---The stats a kind of spec wants, as C_Item.GetItemStats names them.
---@type table<string, table<string, true>>
local wants = {
    melee = {
        ITEM_MOD_STRENGTH_SHORT = true,
        ITEM_MOD_AGILITY_SHORT = true,
        ITEM_MOD_ATTACK_POWER_SHORT = true,
    },
    agile = {
        ITEM_MOD_AGILITY_SHORT = true,
        ITEM_MOD_ATTACK_POWER_SHORT = true,
    },
    ranged = {
        ITEM_MOD_AGILITY_SHORT = true,
        ITEM_MOD_ATTACK_POWER_SHORT = true,
        ITEM_MOD_RANGED_ATTACK_POWER_SHORT = true,
    },
    tank = {
        ITEM_MOD_STRENGTH_SHORT = true,
        ITEM_MOD_AGILITY_SHORT = true,
        ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = true,
        ITEM_MOD_DODGE_RATING_SHORT = true,
        ITEM_MOD_PARRY_RATING_SHORT = true,
        ITEM_MOD_BLOCK_RATING_SHORT = true,
        ITEM_MOD_BLOCK_VALUE_SHORT = true,
    },
    caster = {
        ITEM_MOD_INTELLECT_SHORT = true,
        ITEM_MOD_SPIRIT_SHORT = true,
        ITEM_MOD_SPELL_POWER_SHORT = true,
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = true,
    },
    healer = {
        ITEM_MOD_INTELLECT_SHORT = true,
        ITEM_MOD_SPIRIT_SHORT = true,
        ITEM_MOD_SPELL_POWER_SHORT = true,
        ITEM_MOD_SPELL_HEALING_DONE_SHORT = true,
        ITEM_MOD_MANA_REGENERATION_SHORT = true,
    },
}

---Every stat that tells specs apart; others, like stamina, suit them all.
---@type table<string, true>
local telling = {}
for _, stats in pairs(wants) do
    for stat in pairs(stats) do
        telling[stat] = true
    end
end

---Per class its specs in the order of the talent trees: the game's spec ID, what it wants, and
---whether it uses a shield.
---@type table<string, SpoilsightSpecData[]>
local classSpecs = {
    WARRIOR = { { 71, "melee" }, { 72, "melee" }, { 73, "tank", true } },
    PALADIN = { { 65, "healer", true }, { 66, "tank", true }, { 70, "melee" } },
    HUNTER = { { 253, "ranged" }, { 254, "ranged" }, { 255, "ranged" } },
    ROGUE = { { 259, "agile" }, { 260, "agile" }, { 261, "agile" } },
    PRIEST = { { 256, "healer" }, { 257, "healer" }, { 258, "caster" } },
    SHAMAN = { { 262, "caster", true }, { 263, "melee" }, { 264, "healer", true } },
    MAGE = { { 62, "caster" }, { 63, "caster" }, { 64, "caster" } },
    WARLOCK = { { 265, "caster" }, { 266, "caster" }, { 267, "caster" } },
    DRUID = { { 102, "caster" }, { 103, "melee" }, { 105, "healer" }, { 104, "tank" } },
}

---The player's specs, made once the game has them.
---@type SpoilsightSpec[]
local specs = {}

---@param index integer its place in the game's list
---@param id integer
---@param name string
---@param icon number?
local function AddSpec(index, id, name, icon)
    local _, class = UnitClass("player")
    local known = classSpecs[class]
    local data = known[index]
    for _, candidate in ipairs(known) do
        if candidate[1] == id then data = candidate end
    end
    if data then
        specs[#specs + 1] = {
            id = id,
            index = index,
            name = name,
            icon = icon or UNKNOWN_ICON,
            wants = wants[data[2]],
            shield = data[3],
        }
    end
end

---The specs of the player's class; none when the game does not say.
---@return SpoilsightSpec[]
function Addon:GetSpecs()
    if #specs > 0 then return specs end
    if GetNumSpecializations then
        for index = 1, GetNumSpecializations() do
            local id, name, _, icon = C_SpecializationInfo.GetSpecializationInfo(index)
            if id and name then AddSpec(index, id, name, icon) end
        end
    elseif GetNumTalentTabs then
        local _, class = UnitClass("player")
        for index = 1, GetNumTalentTabs() do
            local _, name, _, icon = GetTalentTabInfo(index)
            if name then AddSpec(index, classSpecs[class][index][1], name, icon) end
        end
    end
    return specs
end

---Whether a spec is active in one of the player's spec groups; all are when the game does not say.
---@param spec SpoilsightSpec
---@return boolean
local function IsActive(spec)
    local any = false
    if GetNumSpecializations then
        for group = 1, GetNumSpecGroups() do
            local index = C_SpecializationInfo.GetSpecialization(false, false, group)
            if index == spec.index then return true end
            -- Past the list: no spec chosen yet.
            if index and index > 0 and index <= #specs then any = true end
        end
    end
    return not any
end

---Whether a spec counts: the player's ticks, or else the active ones.
---@param spec SpoilsightSpec
---@return boolean
function Addon:IsSpecOn(spec)
    local ticked = self.db.char.specs
    if ticked then return ticked[spec.id] == true end
    return IsActive(spec)
end

---Ticks a spec, or not. The first time, the ones that were active stay ticked with it.
---@param id integer
---@param on boolean
function Addon:SetSpecOn(id, on)
    local ticked = {}
    for _, spec in ipairs(self:GetSpecs()) do
        ticked[spec.id] = self:IsSpecOn(spec) or nil
    end
    ticked[id] = on or nil
    self.db.char.specs = ticked
    self:ForgetFits()
end

---Whether an item with these stats suits a spec; one whose stats tell nothing suits all.
---@param spec SpoilsightSpec
---@param stats table<string, number>
---@param isShield boolean
---@return boolean
local function Suits(spec, stats, isShield)
    if isShield and not spec.shield then return false end
    local neutral = true
    for stat in pairs(stats) do
        if spec.wants[stat] then return true end
        if telling[stat] then neutral = false end
    end
    return neutral
end

---Whether an item with these stats suits one of the specs that count; it does when none counts.
---@param stats table<string, number>
---@param isShield boolean
---@return boolean
function Addon:SuitsSpecs(stats, isShield)
    local any = false
    for _, spec in ipairs(self:GetSpecs()) do
        if self:IsSpecOn(spec) then
            if Suits(spec, stats, isShield) then return true end
            any = true
        end
    end
    return not any
end

---@type string[]
local names = {}

---The names of the specs that count and that an item with these stats suits.
---@param stats table<string, number>
---@param isShield boolean
---@return string? names nil when it suits all of them, or none
function Addon:NameSpecs(stats, isShield)
    wipe(names)
    local isForAll = true
    for _, spec in ipairs(self:GetSpecs()) do
        if self:IsSpecOn(spec) then
            if Suits(spec, stats, isShield) then
                names[#names + 1] = spec.name
            else
                isForAll = false
            end
        end
    end
    return not isForAll and #names > 0 and table.concat(names, ", ") or nil
end
