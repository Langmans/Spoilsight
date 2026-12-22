local _, ns = ...

-- The portraits of the others beside a roll window, with what they chose: of everybody at the game's
-- own window, and only the odd needs where the window has the numbers itself.
-- UI\RollHelp.lua finds the windows and draws its line beyond them.

---@type Addon
local Addon = ns
local L = Addon.L
local look = LibStub("LibElvLook-1.0") --[[@as LibElvLook]]

local SIZE, GAP, MARGIN = 20, 10, 8
local SPEC_SIZE = 12
local SPEC_CROP = 0.08 -- the border of an icon
local MOST = 10 -- portraits at a window
local UP = 5 -- they are above the middle, so the name fits below
local CROP = 0.15 -- of the round portrait, for a square one

---Whose portraits show, a value of the option.
local modes = { auto = "auto", all = "all", odd = "odd", none = "none" }

---What UnitGroupRolesAssigned says -> the game's icon, for who has no ElvUI; none for no role.
---@type table<string, string>
local roles = {
    TANK = "ui-lfg-roleicon-tank-micro",
    HEALER = "ui-lfg-roleicon-healer-micro",
    DAMAGER = "ui-lfg-roleicon-dps-micro",
}

---@type table<Frame, SpoilsightFaceRow>
local rows = {}

-- One letter, however many bytes it takes.
local LETTER = "[%z\1-\127\194-\244][\128-\191]*"

---The initials of a name with a surname, as on Forever; else the first three letters.
---@param name string
---@return string
local function ShortName(name)
    name = name:match("^[^-]+") or name
    local first, last = name:match("^(" .. LETTER .. ").* (" .. LETTER .. ")")
    if first then return first .. last end
    return name:match("^" .. LETTER:rep(3)) or name
end

---@param class string
---@return number r
---@return number g
---@return number b
local function ClassColor(class)
    local color = RAID_CLASS_COLORS[class] --[[@as SpoilsightColor?]]
    if not color then return 1, 1, 1 end
    return color.r, color.g, color.b
end

---@param choice SpoilsightRollChoice
---@return SpoilsightSpec?
local function SpecOf(choice)
    if choice.isSelf then return Addon:GetMainSpec() end
    return choice.unit and Addon.GetMemberSpec(choice.unit)
end

---@param badge SpoilsightRollBadge
local function ShowTooltip(badge)
    local choice = badge.shown --[[@as SpoilsightRollChoice]]
    GameTooltip:SetOwner(badge, "ANCHOR_RIGHT")
    GameTooltip:AddLine(choice.name, ClassColor(choice.class))
    local spec = SpecOf(choice)
    if spec then GameTooltip:AddLine(spec.name, 1, 1, 1) end
    if choice.reason then GameTooltip:AddLine(choice.reason, 1, 0.5, 0.25, true) end
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end

---@param frame Frame
---@param side "LEFT"|"RIGHT"
---@return SpoilsightFaceRow
local function CreateRow(frame, side)
    local row = CreateFrame("Frame", nil, frame) --[[@as SpoilsightFaceRow]]
    row:SetSize(1, 1)
    row:SetPoint(side == "LEFT" and "RIGHT" or "LEFT", frame, side)
    row.faces = {}
    return row
end

---@param row SpoilsightFaceRow
---@param index integer
---@param side "LEFT"|"RIGHT"
---@return SpoilsightRollBadge
local function FaceAt(row, index, side)
    local face = row.faces[index]
    if not face then
        face = Addon.CreateRollBadge(row, SIZE)
        face.spec = face:CreateTexture(nil, "OVERLAY")
        face.spec:SetSize(SPEC_SIZE, SPEC_SIZE)
        face.spec:SetPoint("CENTER", face, "TOPLEFT", 2, -2)
        local x = MARGIN + (index - 1) * (SIZE + GAP)
        face:SetPoint(side == "LEFT" and "RIGHT" or "LEFT", row, "CENTER", side == "LEFT" and -x or x, UP)
        face:EnableMouse(true)
        face:SetScript("OnEnter", ShowTooltip)
        face:SetScript("OnLeave", HideTooltip)
        row.faces[index] = face
    end
    return face
end

---@param texture Texture
---@param role string
---@return boolean done false for no role, or one the game hides
local function DrawRole(texture, role)
    if Addon.IsSecret(role) or not roles[role] then return false end
    if not look:SetRoleIcon(texture, role) then texture:SetAtlas(roles[role]) end
    return true
end

---Shows the icon of somebody's spec, or that of their role while the spec is not known.
---@param texture Texture
---@param choice SpoilsightRollChoice
local function DrawSpec(texture, choice)
    local spec = SpecOf(choice)
    if spec then
        if not look:SetSpecIcon(texture, spec.id) then
            texture:SetTexture(spec.icon)
            texture:SetTexCoord(SPEC_CROP, 1 - SPEC_CROP, SPEC_CROP, 1 - SPEC_CROP)
        end
        texture:Show()
    else
        texture:SetShown(choice.unit ~= nil and DrawRole(texture, UnitGroupRolesAssigned(choice.unit)))
    end
end

---@param face SpoilsightRollBadge
---@param choice SpoilsightRollChoice
local function DrawFace(face, choice)
    face.shown = choice
    if choice.unit then
        SetPortraitTexture(face.icon, choice.unit)
        face.icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
    else
        face.icon:SetAtlas("classicon-" .. choice.class:lower())
    end
    face.border:SetColorTexture(ClassColor(choice.class))
    DrawSpec(face.spec, choice)
    Addon.DrawRollBadge(face, choice, ShortName(choice.name))
end

---@param frame Frame
function Addon.HideRollFaces(frame)
    local row = rows[frame]
    if not row then return end
    for _, face in ipairs(row.faces) do
        face:Hide()
    end
end

---Draws the portraits beside a roll window.
---@param frame Frame
---@param side "LEFT"|"RIGHT"
---@param hasCounts boolean the window has the numbers itself
---@param roll SpoilsightGroupRoll? none: no portraits
---@return number width the room they take
function Addon.DrawRollFaces(frame, side, hasCounts, roll)
    Addon.HideRollFaces(frame)
    local mode = Addon.db.profile.rollFaces
    if mode == modes.auto then mode = hasCounts and modes.odd or modes.all end
    if not roll or mode == modes.none then return 0 end
    local count = 0
    for _, choice in ipairs(roll.choices) do
        if choice.kind and count < MOST and (choice.odd or mode == modes.all) then
            count = count + 1
            rows[frame] = rows[frame] or CreateRow(frame, side)
            DrawFace(FaceAt(rows[frame], count, side), choice)
        end
    end
    return count * (SIZE + GAP)
end

---@param order integer
---@return table
function Addon:RollFacesOption(order)
    return Addon.SettingOption("rollFaces", {
        type = "select",
        name = L.ROLL_FACES,
        desc = L.ROLL_FACES_DESC,
        order = order,
        width = 1.5,
        values = {
            [modes.auto] = L.ROLL_FACES_AUTO,
            [modes.odd] = L.ROLL_FACES_ODD,
            [modes.all] = L.ROLL_FACES_ALL,
            [modes.none] = L.ROLL_FACES_NONE,
        },
        sorting = { modes.auto, modes.odd, modes.all, modes.none },
    }, function()
        Addon:DrawRolls()
    end)
end
