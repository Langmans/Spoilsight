local _, ns = ...

-- The faces of the bosses. The game draws a portrait from a display ID, and only a model it has
-- loaded tells which one a boss has. So each boss is loaded once in a model nobody sees, one at a
-- time, and its display ID kept in the saved data.

---@type Addon
local Addon = ns
local L = Addon.L

local KILLED_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local LOAD_TIMEOUT = 3 -- seconds for the game to load a model
local MAX_TRIES = 3

---The npc IDs still to load, after the one being loaded.
---@type integer[]
local queue = {}
---@type integer?
local loading
---@type PlayerModel?
local model
---How often each npc ID was asked for this session.
---@type table<integer, integer>
local tries = {}

---The model the bosses are loaded in: shown, or the game loads nothing, but not to be seen.
---@return PlayerModel
local function CreateModel()
    local frame = CreateFrame("PlayerModel", nil, UIParent)
    frame:SetSize(1, 1)
    frame:SetPoint("CENTER")
    frame:SetAlpha(0)
    return frame
end

local function LoadNext()
    if loading or #queue == 0 then return end
    local npcID = table.remove(queue, 1) --[[@as integer]]
    local frame = model or CreateModel()
    loading, model = npcID, frame
    frame:SetScript("OnModelLoaded", function()
        local displayID = frame:GetDisplayInfo()
        if loading ~= npcID or Addon.IsSecret(displayID) or not displayID or displayID == 0 then return end
        Addon.db.global.displays[npcID] = displayID
        loading = nil
        Addon:QueueWindow()
        C_Timer.After(0, LoadNext)
    end)
    frame:SetCreature(npcID)
    C_Timer.After(LOAD_TIMEOUT, function()
        if loading ~= npcID then return end
        -- A new model for the next one: this one may still load, and would give its ID to another.
        frame:SetScript("OnModelLoaded", nil)
        frame:Hide()
        loading, model = nil, nil
        LoadNext()
    end)
end

---Puts a boss's face on a texture.
---@param texture Texture
---@param key number|string the boss's npc ID, or its name when the source has no ID
---@return boolean done false while the face is not known
local function SetFace(texture, key)
    if not Addon.db.profile.portraits or type(key) ~= "number" then return false end
    local npcID = key --[[@as integer]]
    local displayID = Addon.db.global.displays[npcID]
    if displayID then
        SetPortraitTextureFromCreatureDisplayID(texture, displayID)
        return true
    end
    local count = tries[npcID] or 0
    if loading ~= npcID and not tContains(queue, npcID) and count < MAX_TRIES then
        tries[npcID] = count + 1
        queue[#queue + 1] = npcID
        LoadNext()
    end
    return false
end

---A portrait without a face yet; the style and the place are the caller's.
---@param kind "Button"|"Frame"
---@param parent Frame
---@return SpoilsightPortrait
function Addon.CreatePortrait(kind, parent)
    local portrait = CreateFrame(kind, nil, parent) --[[@as SpoilsightPortrait]]
    portrait.face = portrait:CreateTexture(nil, "ARTWORK")
    portrait.face:SetAllPoints()
    portrait.killed = portrait:CreateTexture(nil, "OVERLAY", nil, 7)
    portrait.killed:SetSize(16, 16)
    portrait.killed:SetPoint("BOTTOMRIGHT", 4, -3)
    portrait.killed:SetTexture(KILLED_ICON)
    return portrait
end

---Shows a boss's portrait, grey with a check when the boss is dead; hides it without a face.
---@param portrait SpoilsightPortrait
---@param boss SpoilsightDungeonBoss
---@param killed boolean
---@return boolean shown
function Addon.DrawPortrait(portrait, boss, killed)
    local hasFace = SetFace(portrait.face, boss.key)
    portrait:SetShown(hasFace)
    portrait.face:SetDesaturated(killed)
    portrait.killed:SetShown(killed)
    return hasFace
end

---@return table
function Addon:PortraitOption()
    return {
        type = "toggle",
        name = L.PORTRAITS,
        desc = L.PORTRAITS_DESC,
        order = 4,
        get = function()
            return self.db.profile.portraits
        end,
        ---@param _ table AceConfig's info
        ---@param value boolean
        set = function(_, value)
            local profile = self.db.profile
            profile.portraits = value
            self:UpdateWindow()
        end,
    }
end
