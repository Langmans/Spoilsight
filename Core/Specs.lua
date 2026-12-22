local _, ns = ...

-- The specs of the player's class, which of them count, and the stats each one wants. On both clients
-- they are the talent trees: Era has three, Forever one per class with three groups in it (and a
-- single spec, which tells nothing). The game says nothing about which items suit a spec, so that goes
-- by the item's stats.

---@type Addon
local Addon = ns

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
---group in the talent tree, what it wants, whether it uses a shield, its English name, and its icon
---in the game's TalentTab data.
---@type table<string, SpoilsightSpecData[]>
local classSpecs = {
    WARRIOR = {
        { 71, 11650, "melee", false, "Arms", 132292 },
        { 72, 11657, "melee", false, "Fury", 132347 },
        { 73, 11670, "tank", true, "Protection", 134952 },
    },
    PALADIN = {
        { 65, 11486, "healer", true, "Holy", 135920 },
        { 66, 11541, "tank", true, "Protection", 135893 },
        { 70, 11559, "melee", false, "Retribution", 135873 },
    },
    HUNTER = {
        { 253, 11372, "ranged", false, "Beast Mastery", 132164 },
        { 254, 11371, "ranged", false, "Marksmanship", 132222 },
        { 255, 11370, "ranged", false, "Survival", 132215 },
    },
    ROGUE = {
        { 259, 11580, "agile", false, "Assassination", 132292 },
        { 260, 11573, "agile", false, "Combat", 132090 },
        { 261, 11572, "agile", false, "Subtlety", 132320 },
    },
    PRIEST = {
        { 256, 11608, "healer", false, "Discipline", 135987 },
        { 257, 11615, "healer", false, "Holy", 237542 },
        { 258, 11622, "caster", false, "Shadow", 136207 },
    },
    SHAMAN = {
        { 262, 11326, "caster", true, "Elemental", 136048 },
        { 263, 11363, "melee", false, "Enhancement", 136051 },
        { 264, 11362, "healer", true, "Restoration", 136052 },
    },
    MAGE = {
        { 62, 11582, "caster", false, "Arcane", 135932 },
        { 63, 11594, "caster", false, "Fire", 135810 },
        { 64, 11601, "caster", false, "Frost", 135846 },
    },
    WARLOCK = {
        { 265, 11629, "caster", false, "Affliction", 136145 },
        { 266, 11636, "caster", false, "Demonology", 136172 },
        { 267, 11637, "caster", false, "Destruction", 136186 },
    },
    DRUID = {
        { 102, 11328, "caster", false, "Balance", 136096 },
        { 103, 11347, "melee", false, "Feral", 132276 },
        { 105, 11340, "healer", false, "Restoration", 136041 },
    },
}

---The player's specs, made once the game has them.
---@type SpoilsightSpec[]
local specs = {}

---@param data SpoilsightSpecData
---@param name string
---@param icon number?
---@return SpoilsightSpec
local function MakeSpec(data, name, icon)
    return {
        id = data[1],
        group = data[2],
        name = name,
        english = data[5],
        icon = icon or data[6],
        wants = wants[data[3]],
        shield = data[4],
    }
end

---Era's talent trees.
---@param classData SpoilsightSpecData[]
---@param isInspect boolean of who was inspected last
---@return SpoilsightSpec[]
local function ReadTabs(classData, isInspect)
    ---@type SpoilsightSpec[]
    local list = {}
    for index, data in ipairs(classData) do
        local _, name, _, icon = GetTalentTabInfo(index, isInspect)
        if name then list[#list + 1] = MakeSpec(data, name, icon) end
    end
    return list
end

---The groups of Forever's one talent tree per class; there is none before the first talents.
---@param classData SpoilsightSpecData[]
---@param configID integer?
---@return SpoilsightSpec[]
local function ReadGroups(classData, configID)
    ---@type SpoilsightSpec[]
    local list = {}
    ---@diagnostic disable-next-line: wrong-flavor-api
    local config = configID and C_Traits.GetConfigInfo(configID)
    local treeID = config and config.treeIDs[1]
    if not treeID then return list end
    ---@type SpoilsightTalentGroup[]
    ---@diagnostic disable-next-line: wrong-flavor-api
    local groups = C_Traits.GetGroupDisplayInfoByTreeID(treeID)
    for _, data in ipairs(classData) do
        for _, group in ipairs(groups) do
            if group.groupID == data[2] then list[#list + 1] = MakeSpec(data, group.displayName, group.icon) end
        end
    end
    return list
end

---The specs of the player's class; none when the game does not say.
---@return SpoilsightSpec[]
function Addon:GetSpecs()
    if #specs > 0 then return specs end
    local _, class = UnitClass("player")
    if Addon.isEra then
        specs = ReadTabs(classSpecs[class], false)
    else
        ---@diagnostic disable-next-line: wrong-flavor-api
        specs = ReadGroups(classSpecs[class], C_ClassTalents.GetActiveConfigID())
    end
    return specs
end

---A spec of the player's class with the class, as ForeverMyBIS names it: "hunter-beast-mastery".
---@param spec SpoilsightSpec
---@return string
function Addon.GetSpecSlug(spec)
    local _, class = UnitClass("player")
    return ((class .. "-" .. spec.english):gsub(" ", "-"):lower())
end

---The specs the player has most talents in, by ID, one for each half of a dual spec; nil until they
---are read again.
---@type table<integer, true>?
local active

---The talent tree most points are in on Era, the first of equals.
---@param list SpoilsightSpec[]
---@param isInspect boolean of who was inspected last
---@return SpoilsightSpec? spec nil before the first point
local function TopTab(list, isInspect)
    ---@type SpoilsightSpec?, integer
    local top, most = nil, 0
    for index, spec in ipairs(list) do
        local _, _, _, _, points = GetTalentTabInfo(index, isInspect)
        if points and points > most then
            top, most = spec, points
        end
    end
    return top
end

---The spec most points of a set of talents are in on Forever, the first of equals.
---@param list SpoilsightSpec[]
---@param configID integer
---@return SpoilsightSpec? spec nil before the first point
local function TopGroup(list, configID)
    ---@type integer[], table<integer, SpoilsightSpec>
    local groupIDs, byGroup = {}, {}
    for i, spec in ipairs(list) do
        groupIDs[i], byGroup[spec.group] = spec.group, spec
    end
    ---@type SpoilsightTalentPoints[]
    ---@diagnostic disable-next-line: wrong-flavor-api
    local infos = C_Traits.GetGroupCurrencyInfo(configID, groupIDs)
    ---@type SpoilsightSpec?, integer
    local top, most = nil, 0
    for _, info in ipairs(infos) do
        local points = info.currencyInfos[1]
        if points and points.spent > most then
            top, most = byGroup[info.traitNodeGroupID], points.spent
        end
    end
    return top
end

---@return table<integer, true>
local function ReadActive()
    local found, list = {}, Addon:GetSpecs()
    if Addon.isEra then
        local spec = TopTab(list, false)
        if spec then found[spec.id] = true end
        return found
    end
    for group = 1, GetNumSpecGroups() do
        ---@diagnostic disable-next-line: wrong-flavor-api
        local configID = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
        local spec = configID and TopGroup(list, configID)
        if spec then found[spec.id] = true end
    end
    return found
end

---The spec most points of the talents in use are in.
---@return SpoilsightSpec? spec nil before the first point
function Addon:GetMainSpec()
    local list = self:GetSpecs()
    if Addon.isEra then return TopTab(list, false) end
    ---@diagnostic disable-next-line: wrong-flavor-api
    local configID = C_ClassTalents.GetActiveConfigID()
    return configID and TopGroup(list, configID) or nil
end

---A spec of any class by its group in Forever's talent tree, with its English name: the game only
---names those of the player and of who was inspected.
---@param groupID integer
---@return SpoilsightSpec?
function Addon.GetSpecByGroup(groupID)
    for _, classData in pairs(classSpecs) do
        for _, data in ipairs(classData) do
            if data[2] == groupID then return MakeSpec(data, data[5]) end
        end
    end
    return nil
end

---The specs of each class with their English names, made when first asked for.
---@type table<string, SpoilsightSpec[]>
local ofClass = {}

---@param class string
---@return SpoilsightSpec[] specs none for a class that is not known
function Addon.GetClassSpecs(class)
    if not ofClass[class] then
        ofClass[class] = {}
        for index, data in ipairs(classSpecs[class] or {}) do
            ofClass[class][index] = MakeSpec(data, data[5])
        end
    end
    return ofClass[class]
end

---The spec of the player who was inspected last.
---@param class string
---@return SpoilsightSpec? spec nil for one without talents
---@return boolean isRead false when the game does not have their talents
function Addon.ReadInspectedSpec(class)
    if Addon.isEra then
        local list = ReadTabs(classSpecs[class], true)
        return TopTab(list, true), #list > 0
    end
    ---@diagnostic disable-next-line: wrong-flavor-api
    if not C_Traits.HasValidInspectData() then return nil, false end
    ---@diagnostic disable-next-line: wrong-flavor-api
    local configID = Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID
    local list = ReadGroups(classSpecs[class], configID)
    return TopGroup(list, configID), #list > 0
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
Addon.Suits = Suits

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
