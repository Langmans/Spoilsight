local addonName, ns = ...

-- The addon object and its saved data. The addon object is the namespace the client hands every
-- file (`Addon`), and other addons reach it through AceAddon. Every name the game and other addons
-- see is made from the folder's name, NAME (docs\01-layout.md).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceConsole-3.0", "AceEvent-3.0")
Addon.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "spoil"

-- Classic Era; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

---Whether the game hides a value from addons; Era hides none.
---@param value string|number|boolean|table|nil
---@return boolean
function Addon.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

---A function that runs another a moment later: once, however often it is called until then.
---@param delay number in seconds
---@param Run fun()
---@return fun()
function Addon.Gathered(delay, Run)
    local isQueued = false
    return function()
        if isQueued then return end
        isQueued = true
        C_Timer.After(delay, function()
            isQueued = false
            Run()
        end)
    end
end

-- The saved data: the settings per profile, what is the same for every character in global.
local DEFAULTS = {
    profile = {
        -- Per kind of source (Core\Sources.lua): the player's order, and the sources switched off.
        sources = {
            loot = { order = {}, off = {} },
            rate = { order = {}, off = {} },
        },
        followSources = false, -- the loot sources' own windows go to the run's boss
        onEnter = "minimized", -- a value of Addon.enterModes (Core\Run.lua)
        style = "auto", -- or the key of a style in UI\Styles
        portraits = true,
        grow = "auto", -- a value of Addon.growModes (UI\Window.lua)
        position = {},
        minimap = { hide = false }, -- LibDBIcon's own table: also the button's place (UI\Launcher.lua)
        dungeons = { all = false, sort = "upgrades" }, -- the list of dungeons (UI\Dungeons.lua)
        classCheck = "builtin", -- a key of the checks in Core\Fit.lua
        upgrades = "auto", -- or "none", or the key of a source in Upgrades\
        bis = "auto", -- or "none", or the key of a source in Bis\
        favouritesOff = {}, -- the addons in Wishlists\ that do not count, by key
        rollHelp = true, -- a line beside the roll window (UI\RollHelp.lua)
        rollValue = true, -- with what the item sells for below it
        rollDisenchant = false, -- and what disenchanting it gives
        prices = "auto", -- or "none", or the key of a source in Prices\
        groupRolls = true, -- what the others roll, beside the group frames (UI\GroupRolls.lua)
        groupRollSide = "auto", -- or "LEFT" or "RIGHT"
        rollFaces = "auto", -- the others beside the roll window: or "odd", "all", "none" (UI\RollFaces.lua)
        ninjaSound = "That would be stealing! (female human)", -- a sound of LibSharedMedia (Core\Needs.lua)
        onlyMine = false, -- the window leaves out what is not for the player
        hidden = {}, -- the kinds of loot left out (Core\Filter.lua)
    },
    -- specs: the ticked ones, spec ID -> true; nil until the player ticks one (Core\Specs.lua).
    -- run: the run to go on with after a reload (Core\Run.lua).
    -- wishes: the starred items, item ID -> where it drops (Core\Wishes.lua).
    char = { wishes = {} },
    global = { displays = {} }, -- npc ID -> display ID, as the game said (UI\Portrait.lua)
}

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), DEFAULTS, true) --[[@as AddonDB]]
    for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self, event, "OnProfile")
    end
    self:SetupCommands()
    self:SetupOptions()
end

function Addon:OnEnable()
    self:SetupFit()
    self:SetupInspect()
    self:SetupRun()
    self:SetupDrops()
    self:SetupWishes()
    self:SetupQuests()
    self:SetupRollHelp()
    self:SetupGroupRolls()
    self:SetupLauncher()
end

---Another profile's settings count from now on.
function Addon:OnProfile()
    self:ForgetLoot()
    self:ForgetFits()
    self:PlaceWindow()
    self:RestyleWindow()
    self:UpdateMinimapButton()
end
