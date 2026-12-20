local _, ns = ...

-- The specs of the others in the group. In a dungeon each of them is inspected for their talents,
-- which needs no addon on their side: one at a time, out of combat and in range. What another addon
-- inspects counts too. docs\05-what-is-for-you.md has the rest.

---@type Addon
local Addon = ns

local events = LibStub("AceEvent-3.0"):Embed({}) --[[@as AceEvent-3.0]]

local INTERVAL = 2 -- seconds between two members
local INSPECT_RANGE = 1 -- CheckInteractDistance's number for it
local MAX_TRIES = 5

---GUID -> the spec most talents are in, false for one without talents; nil when not known.
---@type table<string, SpoilsightSpec|false>
local known = {}
---GUID -> how often a member was asked.
---@type table<string, integer>
local tries = {}
local isRunning = false

---@param unit string
---@return string? guid nil when the game hides it
local function ReadGUID(unit)
    local guid = UnitGUID(unit)
    if Addon.IsSecret(guid) then return nil end
    return guid
end

Addon:RegisterTalentSource({
    key = "inspect",
    name = "Inspect",
    IsUsable = function()
        return true
    end,
    GetSpec = function(unit)
        local guid = ReadGUID(unit)
        return guid and known[guid] or nil
    end,
})

---Whether the player can be inspecting now: not in combat, nor while they look at someone themself.
---@return boolean
local function CanAsk()
    return not InCombatLockdown() and not (InspectFrame and InspectFrame:IsShown())
end

---Asks the member that was asked least, if one can be asked now.
---@return boolean isLeft whether there are members to ask, now or later
local function AskNext()
    local canAsk, isLeft = CanAsk(), false
    ---@type string?, string?, integer
    local found, foundGUID, least = nil, nil, MAX_TRIES
    for _, unit in ipairs(Addon.GetGroupUnits()) do
        local guid = ReadGUID(unit)
        local asked = guid and tries[guid] or 0
        if guid and known[guid] == nil and asked < MAX_TRIES and not Addon.GetMemberSpec(unit) then
            isLeft = true
            if canAsk and asked < least and CanInspect(unit) and CheckInteractDistance(unit, INSPECT_RANGE) then
                found, foundGUID, least = unit, guid, asked
            end
        end
    end
    if found and foundGUID then
        tries[foundGUID] = least + 1
        NotifyInspect(found)
    end
    return isLeft
end

---Asks one member, and goes on as long as there are more to ask.
local function Step()
    isRunning = IsInInstance() and AskNext()
    if isRunning then C_Timer.After(INTERVAL, Step) end
end

local function Start()
    if isRunning then return end
    isRunning = true
    C_Timer.After(INTERVAL, Step)
end

---Talents can be other ones by the next dungeon.
local function StartAnew()
    wipe(known)
    wipe(tries)
    Start()
end

---The game has the talents of someone who was inspected.
---@param _ string
---@param inspected string
local function OnInspectReady(_, inspected)
    if Addon.IsSecret(inspected) then return end
    for _, unit in ipairs(Addon.GetGroupUnits()) do
        if ReadGUID(unit) == inspected then
            local _, class = UnitClass(unit)
            if not class or Addon.IsSecret(class) then return end
            local spec, isRead = Addon.ReadInspectedSpec(class)
            if isRead then known[inspected] = spec or false end
            if spec then Addon:QueueRolls(0) end
            return
        end
    end
end

function Addon:SetupInspect()
    events:RegisterEvent("PLAYER_ENTERING_WORLD", StartAnew)
    events:RegisterEvent("GROUP_ROSTER_UPDATE", Start)
    events:RegisterEvent("INSPECT_READY", OnInspectReady)
end
