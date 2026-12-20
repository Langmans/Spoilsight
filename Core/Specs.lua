local _, ns = ...

-- The specs of the player's class, which of them count, and the stats each one wants. On both clients
-- they are the talent trees: Era has three, Forever one per class with three groups in it (and a
-- single spec, which tells nothing). The game says nothing about which items suit a spec, so that goes
-- by the item's stats.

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

---Per class its specs in the order of the talent trees: the spec ID of the retail game, Forever's
---group in the talent tree, what it wants, and whether it uses a shield.
---@type table<string, SpoilsightSpecData[]>
local classSpecs = {
    WARRIOR = { { 71, 11650, "melee" }, { 72, 11657, "melee" }, { 73, 11670, "tank", true } },
    PALADIN = { { 65, 11486, "healer", true }, { 66, 11541, "tank", true }, { 70, 11559, "melee" } },
    HUNTER = { { 253, 11372, "ranged" }, { 254, 11371, "ranged" }, { 255, 11370, "ranged" } },
    ROGUE = { { 259, 11580, "agile" }, { 260, 11573, "agile" }, { 261, 11572, "agile" } },
    PRIEST = { { 256, 11608, "healer" }, { 257, 11615, "healer" }, { 258, 11622, "caster" } },
    SHAMAN = { { 262, 11326, "caster", true }, { 263, 11363, "melee" }, { 264, 11362, "healer", true } },
    MAGE = { { 62, 11582, "caster" }, { 63, 11594, "caster" }, { 64, 11601, "caster" } },
    WARLOCK = { { 265, 11629, "caster" }, { 266, 11636, "caster" }, { 267, 11637, "caster" } },
    DRUID = { { 102, 11328, "caster" }, { 103, 11347, "melee" }, { 105, 11340, "healer" } },
}

---The player's specs, made once the game has them.
---@type SpoilsightSpec[]
local specs = {}
---The groups of those specs in Forever's talent tree, and the spec ID of each.
---@type integer[], table<integer, integer>
local groupIDs, groupSpecs = {}, {}

---@param data SpoilsightSpecData
---@param name string
---@param icon number?
local function AddSpec(data, name, icon)
    specs[#specs + 1] =
        { id = data[1], name = name, icon = icon or UNKNOWN_ICON, wants = wants[data[3]], shield = data[4] }
end

---Era's talent trees.
---@param known SpoilsightSpecData[]
local function ReadTabs(known)
    ---@diagnostic disable-next-line: wrong-flavor-api
    for index = 1, GetNumTalentTabs() do
        local _, name, _, icon = GetTalentTabInfo(index)
        if name then AddSpec(known[index], name, icon) end
    end
end

---The groups of Forever's one talent tree per class; there is none before the first talents.
---@param known SpoilsightSpecData[]
local function ReadGroups(known)
    ---@diagnostic disable-next-line: wrong-flavor-api
    local configID = C_ClassTalents.GetActiveConfigID()
    local config = configID and C_Traits.GetConfigInfo(configID)
    local treeID = config and config.treeIDs[1]
    if not treeID then return end
    ---@type SpoilsightTalentGroup[]
    ---@diagnostic disable-next-line: wrong-flavor-api
    local groups = C_Traits.GetGroupDisplayInfoByTreeID(treeID)
    for _, data in ipairs(known) do
        for _, group in ipairs(groups) do
            if group.groupID == data[2] then
                AddSpec(data, group.displayName, group.icon)
                groupIDs[#groupIDs + 1], groupSpecs[data[2]] = data[2], data[1]
            end
        end
    end
end

---The specs of the player's class; none when the game does not say.
---@return SpoilsightSpec[]
function Addon:GetSpecs()
    if #specs > 0 then return specs end
    local _, class = UnitClass("player")
    local read = Addon.isEra and ReadTabs or ReadGroups
    read(classSpecs[class])
    return specs
end

---The specs the player has most talents in, by ID, one for each half of a dual spec; nil until they
---are read again.
---@type table<integer, true>?
local active

---The spec most points of a set of talents are in, the first of equals.
---@param configID integer
---@return integer? specID nil before the first point
local function TopSpec(configID)
    ---@type SpoilsightTalentPoints[]
    ---@diagnostic disable-next-line: wrong-flavor-api
    local infos = C_Traits.GetGroupCurrencyInfo(configID, groupIDs)
    ---@type integer?, integer
    local top, most = nil, 0
    for _, info in ipairs(infos) do
        local points = info.currencyInfos[1]
        if points and points.spent > most then
            top, most = groupSpecs[info.traitNodeGroupID], points.spent
        end
    end
    return top
end

---The talent tree most points are in on Era, the first of equals.
---@return integer? specID nil before the first point
local function TopTab()
    ---@type integer?, integer
    local top, most = nil, 0
    for index, spec in ipairs(Addon:GetSpecs()) do
        local _, _, _, _, points = GetTalentTabInfo(index)
        if points and points > most then
            top, most = spec.id, points
        end
    end
    return top
end

---@return table<integer, true>
local function ReadActive()
    local found = {}
    if Addon.isEra then
        local specID = TopTab()
        if specID then found[specID] = true end
        return found
    end
    for group = 1, GetNumSpecGroups() do
        ---@diagnostic disable-next-line: wrong-flavor-api
        local configID = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
        local specID = configID and TopSpec(configID)
        if specID then found[specID] = true end
    end
    return found
end

---Has the talents read again, as the player changed them.
function Addon:ForgetTalents()
    active = nil
end

---Whether a spec is one the player has talents for; all are before the first point.
---@param spec SpoilsightSpec
---@return boolean
local function IsActive(spec)
    active = active or ReadActive()
    return next(active) == nil or active[spec.id] == true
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
