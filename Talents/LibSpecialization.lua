local _, ns = ...

-- The specs the others' own addons say, through LibSpecialization (BigWigs and more have it): at any
-- distance and also in combat, but only of who has an addon with it. The library does all the
-- sending and asking itself. It is there on Forever only.

---@type Addon
local Addon = ns

local lib = LibStub("LibSpecialization", true) --[[@as LibSpecialization?]]

---A player's whole name, "First Last", -> what they said last.
---@type table<string, SpoilsightSpec>
local said = {}

---@param name string?
---@param surname string?
---@return string?
local function WholeName(name, surname)
    if not name or Addon.IsSecret(name) or Addon.IsSecret(surname) then return nil end
    return surname and surname ~= "" and name .. " " .. surname or name
end

---@param groupID integer the spec's group in the talent tree
---@param _role string
---@param _position string
---@param player string
local function OnSpec(groupID, _role, _position, player)
    said[player] = Addon.GetSpecByGroup(groupID)
    Addon:QueueRolls(0)
end

if lib then lib.RegisterGroup({}, OnSpec) end

Addon:RegisterTalentSource({
    key = "libspecialization",
    name = "LibSpecialization",
    forever = true,
    IsUsable = function()
        return lib ~= nil
    end,
    GetSpec = function(unit)
        local player = WholeName(UnitNameUnmodified(unit))
        return player and said[player]
    end,
})
