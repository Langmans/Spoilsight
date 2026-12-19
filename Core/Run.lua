local _, ns = ...

-- The dungeon the player is in: its bosses, which are dead, and the one the window (UI\Window.lua)
-- shows. Entering a dungeon starts a run, a pull moves to that boss, a kill ticks it off and moves
-- on. The game hides names, GUIDs and positions inside dungeons, but not the encounter events.

---@type Addon
local Addon = ns
local L = Addon.L

---What the window does on entering a dungeon. Wanted: at each next boss it opens whole when that one
---has something for the player, else it is one line.
Addon.enterModes = { minimized = "minimized", wanted = "wanted", open = "open", closed = "closed" }
local enterModes = Addon.enterModes

-- Nothing an addon can read tells two runs of a dungeon apart: the instance ID is the dungeon's. So
-- a saved run counts for this long, and until a reset or the pull of a boss that was dead.
local KEEP_SECONDS = 3600

---@type SpoilsightRun?
local run
---A dungeon of the list (UI\Dungeons.lua) the player looks into, in front of the run and apart from it.
---@type SpoilsightRun?
local viewed

---Whether the game hides a value from addons; Era hides none.
---@param value string|number|boolean|nil
---@return boolean
function Addon.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

---The run of the dungeon the player is in, or was in last.
---@return SpoilsightRun?
function Addon:GetRun()
    return run
end

---What the window shows: the dungeon the player looks into, else the run.
---@return SpoilsightRun?
function Addon:GetShownRun()
    return viewed or run
end

---The next boss after `from`, round the end, that is not dead; not a rare one, which may not be
---there. nil when there is none.
---@param dungeon SpoilsightDungeon
---@param killed table<integer, true>
---@param from integer
---@return integer?
local function NextBoss(dungeon, killed, from)
    local count = #dungeon.bosses
    for step = 1, count do
        local index = (from + step - 1) % count + 1
        if not killed[index] and not dungeon.bosses[index].rare then return index end
    end
    return nil
end

---Takes the run of a dungeon out of the saved data, when it is recent.
---@param instanceID integer
---@param dungeon SpoilsightDungeon
---@return SpoilsightRun?
local function TakeSavedRun(instanceID, dungeon)
    local char = Addon.db.char
    local saved = char.run
    if not saved or saved.instanceID ~= instanceID or saved.dungeon.name ~= dungeon.name then return nil end
    char.run = nil
    return GetServerTime() - saved.savedAt <= KEEP_SECONDS and saved or nil
end

---The dungeon or raid the player is in.
---@return integer? instanceID
local function CurrentInstance()
    local _, kind, _, _, _, _, _, instanceID = GetInstanceInfo()
    return (kind == "party" or kind == "raid") and instanceID or nil
end

---A run from its start, with the window whole.
---@param instanceID integer
---@param dungeon SpoilsightDungeon
---@return SpoilsightRun
local function NewRun(instanceID, dungeon)
    return {
        instanceID = instanceID,
        dungeon = dungeon,
        killed = {},
        kills = {},
        drops = {},
        encounters = {},
        current = NextBoss(dungeon, {}, 0) or 1,
        open = true,
        minimized = false,
        deciding = false,
        listing = false,
        away = false,
    }
end

---Makes an instance the current run and shows it. The same dungeon goes on as it was, also after a
---reload; another wing of the same instance starts over, with the window left as the player had it.
---A new run of the dungeon the player is in says what it has from the wishlist.
---@param instanceID integer
---@param mode string a value of Addon.enterModes
local function StartRun(instanceID, mode)
    viewed = nil
    local dungeon = Addon:GetDungeon(instanceID)
    local before = run and run.instanceID == instanceID and run or nil
    if not dungeon then
        run = before
    elseif not before or before.dungeon.name ~= dungeon.name then
        local open, minimized = mode ~= enterModes.closed, mode == enterModes.minimized
        if before then
            open, minimized = before.open, before.minimized
        end
        local saved = TakeSavedRun(instanceID, dungeon)
        run = saved
        if not run then
            run = NewRun(instanceID, dungeon)
            run.open, run.minimized, run.deciding = open, minimized, mode == enterModes.wanted
        end
        if not saved and instanceID == CurrentInstance() then Addon:AnnounceWishes(dungeon) end
    end
    if run then run.away = false end
    Addon:UpdateWindow()
    Addon:FollowInSources()
end

---Shows a boss of the dungeon in the window, by its place in the list; past an end it comes in at the
---other.
---@param index integer
function Addon:SelectBoss(index)
    local shown = self:GetShownRun()
    if not shown then return end
    shown.current = (index - 1) % #shown.dungeon.bosses + 1
    shown.listing, shown.deciding = false, false
    self:UpdateWindow()
    self:FollowInSources()
end

---Shows the bosses of a dungeon of the list, until the window closes or a fight starts.
---@param dungeon SpoilsightListedDungeon
function Addon:ViewDungeon(dungeon)
    viewed = NewRun(0, dungeon)
    viewed.listing, viewed.levels = true, self.LevelText(dungeon)
    self:UpdateWindow()
end

---Closes the window, or goes from the dungeon the player looks into back to the run.
function Addon:CloseRun()
    if viewed then
        viewed = nil
    elseif run then
        run.open = false
    end
    self:UpdateWindow()
end

---Goes to the boss the fight is at. For another one than shows, the window may open or shut.
---@param index integer
local function FollowTo(index)
    if not run then return end
    viewed = nil
    run.deciding = Addon.db.profile.onEnter == enterModes.wanted and (run.deciding or index ~= run.current)
    run.current, run.listing = index, false
    Addon:UpdateWindow()
    Addon:FollowInSources()
end

---Shows or hides the window; without an instance ID the current run's, else that dungeon's.
---@param instanceID integer?
function Addon:ToggleWindow(instanceID)
    if instanceID then
        if not self:GetDungeon(instanceID) then
            self:Print(L.UNKNOWN_DUNGEON:format(instanceID))
            return
        end
        StartRun(instanceID, enterModes.open)
    end
    if viewed then
        self:CloseRun()
        return
    end
    if not run then
        self:Print(L.NO_DUNGEON)
        return
    end
    run.open = instanceID ~= nil or run.away or not run.open
    if instanceID then
        run.minimized, run.deciding = false, false
    end
    run.away = false
    self:UpdateWindow()
end

local function OnEnteringWorld()
    local instanceID = CurrentInstance()
    if instanceID then
        StartRun(instanceID, Addon.db.profile.onEnter)
    elseif run then
        run.away = true
        Addon:UpdateWindow()
    end
end

---The place in the run's list of the boss of an encounter, by the name a source has for it or
---else the game's own. Either value may be hidden by the game.
---@param encounterID integer
---@param name string
---@return integer?
local function EncounterBoss(encounterID, name)
    if not run or run.away then return nil end
    if Addon.IsSecret(encounterID) or Addon.IsSecret(name) then return nil end
    local known = Addon:GetEncounterBoss(encounterID)
    for index, boss in ipairs(run.dungeon.bosses) do
        if boss.name == known or boss.name == name then return index end
    end
    return nil
end

---A pull: by now the game knows which wing this is. A boss that was dead already means a new run.
---@param _ string the event
---@param encounterID integer
---@param name string
local function OnEncounterStart(_, encounterID, name)
    local instanceID = CurrentInstance()
    if instanceID then StartRun(instanceID, Addon.db.profile.onEnter) end
    local index = EncounterBoss(encounterID, name)
    if not run or not index then return end
    if run.killed[index] then
        wipe(run.killed)
        wipe(run.kills)
        wipe(run.drops)
        wipe(run.encounters)
    end
    FollowTo(index)
end

---@param _ string the event
---@param encounterID integer
---@param name string
---@param _difficulty integer
---@param _size integer
---@param success integer 1 for a kill
local function OnEncounterEnd(_, encounterID, name, _difficulty, _size, success)
    local index = EncounterBoss(encounterID, name)
    if not run or not index or success ~= 1 then return end
    run.killed[index], run.encounters[index] = true, encounterID
    table.insert(run.kills, index)
    FollowTo(NextBoss(run.dungeon, run.killed, index) or index)
end

---The game says in chat that the player's dungeon was reset: the next time in is a new run.
---@param _ string the event
---@param text string
local function OnSystemMessage(_, text)
    local char = Addon.db.char
    local old = run or char.run
    if not old or Addon.IsSecret(text) then return end
    if text ~= INSTANCE_RESET_SUCCESS:format(GetRealZoneText(old.instanceID)) then return end
    run, char.run = nil, nil
    Addon:UpdateWindow()
end

---The player logs out or reloads.
local function SaveRun()
    if not run then return end
    run.savedAt = GetServerTime()
    local char = Addon.db.char
    char.run = run
end

function Addon:SetupRun()
    self.db.RegisterCallback(self, "OnDatabaseShutdown", SaveRun)
    self:RegisterEvent("CHAT_MSG_SYSTEM", OnSystemMessage)
    self:RegisterEvent("PLAYER_ENTERING_WORLD", OnEnteringWorld)
    self:RegisterEvent("ENCOUNTER_START", OnEncounterStart)
    self:RegisterEvent("ENCOUNTER_END", OnEncounterEnd)
end
