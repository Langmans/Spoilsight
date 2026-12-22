local _, ns = ...

-- The items that are rolled for beside the frames of the group, each with what that member chose. The
-- badges are frames of their own next to the group frames, which are never touched.
-- docs\06-windows-and-styles.md says which group frames are found and how.

---@type Addon
local Addon = ns
local L = Addon.L

local SIZE, GAP, MARGIN = 26, 9, 8
local FADE = 1 -- in seconds
local AUTO, LEFT, RIGHT = "auto", "LEFT", "RIGHT"
local OTHER = "NeedOrGreed" -- an addon that shows the same at the same place

---The names of the group frames there can be; the first one with a member that shows counts.
---@type string[]
local names = { "ERFPartySelfButton" }
for index = 1, 5 do
    for _, prefix in ipairs({
        "ElvUF_PartyGroup1UnitButton",
        "ERFPartyHeaderUnitButton",
        "CompactPartyFrameMember",
        "CompactRaidFrame",
        "PartyMemberFrame",
    }) do
        names[#names + 1] = prefix .. index
    end
end

---The frame of each member, by unit, as found for this draw.
---@type table<string, Frame>
local frames = {}
---Per unit the badges, by the place of the item.
---@type table<string, table<integer, SpoilsightRollBadge>>
local badges = {}

---@param frame SpoilsightUnitFrame?
local function NoteFrame(frame)
    if not frame or not frame:IsVisible() then return end
    local unit = frame.unit or frame:GetAttribute("unit") --[[@as string?]]
    if unit and not frames[unit] then frames[unit] = frame end
end

local function FindFrames()
    wipe(frames)
    for _, name in ipairs(names) do
        NoteFrame(_G[name] --[[@as SpoilsightUnitFrame?]])
    end
    -- The game's own have no name on Forever.
    local party = PartyFrame --[[@as table<string, SpoilsightUnitFrame>?]]
    for index = 1, party and 4 or 0 do
        ---@cast party table<string, SpoilsightUnitFrame>
        NoteFrame(party["MemberFrame" .. index])
    end
end

---The side of a frame for the badges: the player's choice, or the one with most room.
---@param frame Frame
---@return "LEFT"|"RIGHT"
local function SideOf(frame)
    local side = Addon.db.profile.groupRollSide
    if side ~= AUTO then return side end
    local x = frame:GetCenter()
    if not x or Addon.IsSecret(x) then return RIGHT end
    local middle = UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2
    return x * frame:GetEffectiveScale() > middle and LEFT or RIGHT
end

---@param unit string
---@param place integer
---@return SpoilsightRollBadge
local function BadgeOf(unit, place)
    badges[unit] = badges[unit] or {}
    local badge = badges[unit][place]
    if not badge then
        badge = Addon.CreateRollBadge(UIParent, SIZE)
        badge:SetFrameStrata("HIGH")
        badge.fade = badge:CreateAnimationGroup()
        local alpha = badge.fade:CreateAnimation("Alpha") --[[@as Alpha]]
        alpha:SetFromAlpha(1)
        alpha:SetToAlpha(0)
        alpha:SetDuration(FADE)
        badge.fade:SetToFinalAlpha(true)
        badges[unit][place] = badge
    end
    return badge
end

---@param roll SpoilsightGroupRoll
---@param choice SpoilsightRollChoice
---@param frame Frame
---@param unit string
---@param place integer
local function DrawBadge(roll, choice, frame, unit, place)
    local badge = BadgeOf(unit, place)
    local side = SideOf(frame)
    local x = MARGIN + (place - 1) * (SIZE + GAP)
    badge:ClearAllPoints()
    badge:SetPoint(side == RIGHT and LEFT or RIGHT, frame, side, side == RIGHT and x or -x, 0)
    local _, _, quality = C_Item.GetItemInfo(roll.link)
    local r, g, b = C_Item.GetItemQualityColor(quality or 1)
    badge.border:SetColorTexture(r, g, b)
    local _, _, _, _, icon = C_Item.GetItemInfoInstant(roll.itemID)
    badge.icon:SetTexture(icon)
    if Addon.IsLeaving(roll) then
        badge.fade:Play()
    else
        badge.fade:Stop()
        badge:SetAlpha(1)
    end
    Addon.DrawRollBadge(badge, choice, choice.roll or "")
end

---@return boolean
local function HasOther()
    return (C_AddOns.IsAddOnLoaded(OTHER))
end

local function Draw()
    if not Addon.db.profile.groupRolls or HasOther() or UnitInRaid("player") then return end
    local rolls = Addon.GetGroupRolls()
    if #rolls == 0 then return end
    FindFrames()
    for _, roll in ipairs(rolls) do
        local place = roll.place
        for _, choice in ipairs(place and roll.choices or {}) do
            local unit = choice.unit
            local frame = unit and frames[unit]
            -- Who has not chosen is only there until the item has gone to somebody.
            if unit and place and frame and (choice.kind or not roll.decidedAt) then
                DrawBadge(roll, choice, frame, unit, place)
            end
        end
    end
end

---Draws the badges of all rolls; what breaks is logged and leaves the rest of the addon alone.
function Addon:DrawGroupRolls()
    for _, places in pairs(badges) do
        for _, badge in pairs(places) do
            badge:Hide()
        end
    end
    local ok, problem = pcall(Draw)
    if not ok then Addon.Log("rolls", "group", tostring(problem)) end
end

local function Redraw()
    Addon:DrawGroupRolls()
end

---The page with everything about the rolls of the others.
---@return table
function Addon:GroupRollOptions()
    local side = {
        type = "select",
        name = L.GROUP_SIDE,
        desc = L.GROUP_SIDE_DESC,
        order = 3,
        values = { [AUTO] = L.GROUP_SIDE_AUTO, [LEFT] = L.GROUP_SIDE_LEFT, [RIGHT] = L.GROUP_SIDE_RIGHT },
        sorting = { AUTO, LEFT, RIGHT },
        disabled = function()
            return not Addon.db.profile.groupRolls or HasOther()
        end,
    }
    local toggle = {
        type = "toggle",
        name = L.GROUP_FRAMES,
        desc = L.GROUP_FRAMES_DESC,
        order = 2,
        disabled = HasOther,
    }
    return {
        type = "group",
        name = L.GROUP_ROLLS,
        order = 25,
        args = {
            desc = { type = "description", name = L.GROUP_ROLLS_DESC, order = 1 },
            frames = Addon.SettingOption("groupRolls", toggle, Redraw),
            side = Addon.SettingOption("groupRollSide", side, Redraw),
            faces = self:RollFacesOption(4),
            sound = self.NinjaSoundOption(5),
        },
    }
end
