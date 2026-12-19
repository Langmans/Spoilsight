local _, ns = ...

-- Who else in the group an item is for, as class icons: of use when deciding on need or greed. Only
-- classes, as the game can hide names in a dungeon.

---@type Addon
local Addon = ns

local ICON = "|A:classicon-%s:14:14|a"

---The classes an item is for, in the order of the group, and how many there are of each.
---@type string[]
local classes = {}
---@type table<string, integer>
local counts = {}

---@param class string
local function Count(class)
    if not counts[class] then classes[#classes + 1] = class end
    counts[class] = (counts[class] or 0) + 1
end

---Counts a member when the item is for their class.
---@param unit string
---@param itemID integer
local function AddMember(unit, itemID)
    local _, class = UnitClass(unit)
    -- Nothing while the game still loads them.
    if not class or Addon.IsSecret(class) then return end
    local level = UnitLevel(unit)
    if Addon.IsSecret(level) or level <= 0 then level = UnitLevel("player") end
    if Addon.IsForClass(itemID, class, level) then Count(class) end
end

---The class icons of the others in the group an item is for, with a number when there are more of one.
---@param itemID integer
---@return string? icons nil when it is for none of them, or for everyone
function Addon:GetGroupIcons(itemID)
    wipe(classes)
    wipe(counts)
    local own = UnitInRaid("player")
    for index = 1, GetNumGroupMembers() - (own and 0 or 1) do
        if index ~= own then AddMember((own and "raid" or "party") .. index, itemID) end
    end
    if #classes == 0 then return nil end
    for i, class in ipairs(classes) do
        classes[i] = ICON:format(class:lower()) .. (counts[class] > 1 and counts[class] or "")
    end
    return table.concat(classes)
end
