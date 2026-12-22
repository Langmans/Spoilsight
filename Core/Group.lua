local _, ns = ...

-- Who else in the group an item is for, as class icons with the spec where it is known: of use when
-- deciding on need or greed. No names, as the game can hide those in a dungeon.

---@type Addon
local Addon = ns

local ICON = "|A:classicon-%s:14:14|a"

---@type string[]
local units = {}

---The others in the group. The list is the same one each time.
---@return string[]
function Addon.GetGroupUnits()
    wipe(units)
    local own = UnitInRaid("player")
    for index = 1, GetNumGroupMembers() - (own and 0 or 1) do
        if index ~= own then units[#units + 1] = (own and "raid" or "party") .. index end
    end
    return units
end

---The ways to learn a member's spec (Talents\).
local talents = Addon.NewAdapters("talents")

---@param source SpoilsightTalentSource
function Addon:RegisterTalentSource(source)
    talents:Add(source)
end

---@param unit string
---@return SpoilsightSpec? spec nil when no source knows it
function Addon.GetMemberSpec(unit)
    for _, source in ipairs(talents.list) do
        local _, spec = talents:Call(source, "GetSpec", unit)
        if spec then
            return spec --[[@as SpoilsightSpec]]
        end
    end
    return nil
end

---@param unit string?
---@return integer level the player's own when the game does not say
function Addon.GetMemberLevel(unit)
    local level = unit and UnitLevel(unit)
    if not level or Addon.IsSecret(level) or level <= 0 then return UnitLevel("player") end
    return level
end

---Who an item is for, in the order of the group, and how many there are of each.
---@type string[]
local kinds = {}
---@type table<string, integer>
local counts = {}

---@param class string
---@param spec SpoilsightSpec?
local function Count(class, spec)
    local kind = ICON:format(class:lower()) .. (spec and " " .. spec.name or "")
    if not counts[kind] then kinds[#kinds + 1] = kind end
    counts[kind] = (counts[kind] or 0) + 1
end

---Counts a member when the item is for their class, and for their spec when that is known.
---@param unit string
---@param itemID integer
---@param link string?
---@return boolean hasSpec whether a spec is named
local function AddMember(unit, itemID, link)
    local _, class = UnitClass(unit)
    -- Nothing while the game still loads them.
    if not class or Addon.IsSecret(class) then return false end
    if not Addon.IsForClass(itemID, class, Addon.GetMemberLevel(unit)) then return false end
    local spec = Addon.GetMemberSpec(unit)
    if spec and not Addon.IsForSpec(itemID, link, spec) then return false end
    Count(class, spec)
    return spec ~= nil
end

---The others in the group an item is for, with a number when there are more of one.
---@param itemID integer
---@param link string? the link of one that drops
---@return string? icons nil when it is for none of them, or for everyone
function Addon:GetGroupIcons(itemID, link)
    wipe(kinds)
    wipe(counts)
    local hasSpecs = false
    for _, unit in ipairs(self.GetGroupUnits()) do
        hasSpecs = AddMember(unit, itemID, link) or hasSpecs
    end
    if #kinds == 0 then return nil end
    for i, kind in ipairs(kinds) do
        if counts[kind] > 1 then kinds[i] = kind .. (hasSpecs and " x" or "") .. counts[kind] end
    end
    return table.concat(kinds, hasSpecs and "  " or "")
end
