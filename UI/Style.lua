local _, ns = ...

-- The looks of the loot window, one per file in UI\Styles. A style dresses the parts UI\Window.lua
-- makes, once each; another style gets a new window. Here is which one counts, and what they share.

---@type Addon
local Addon = ns
local L = Addon.L

local AUTO = "auto"
local SQUARE_GAP = 4

---Hangs the portrait left of the title line, within a margin of its height.
---@param portrait SpoilsightPortrait
---@param height number the title line's
---@param inset number
---@param gap number between the portrait and the window
---@return number size
local function PlaceLeft(portrait, height, inset, gap)
    local size = height - 2 * inset
    portrait:SetSize(size, size)
    portrait:SetPoint("TOPRIGHT", portrait:GetParent(), "TOPLEFT", -gap, -inset)
    return size
end

---What more than one style uses.
Addon.styleParts = {
    ---For a part a style leaves as it is.
    Nothing = function() end,
    PlaceLeft = PlaceLeft,
    ---A portrait without a ring, as high as the title line.
    ---@param portrait SpoilsightPortrait
    ---@param height number
    ---@return number
    PlaceSquare = function(portrait, height)
        PlaceLeft(portrait, height, 0, SQUARE_GAP)
        return height
    end,
    ---The square that fits in the round face.
    ---@param face Texture
    CropToSquare = function(face)
        face:SetTexCoord(0.15, 0.85, 0.15, 0.85)
    end,
}

---In the order Automatic looks for one that can be used; the last always can.
---@type SpoilsightStyle[]
local styles = {}

---Adds a style, after those that were there.
---@param style SpoilsightStyle
function Addon:RegisterStyle(style)
    styles[#styles + 1] = style
end

---The style the player chose; nil for the automatic choice, also when the chosen one is gone.
---@return SpoilsightStyle?
local function ChosenStyle()
    for _, style in ipairs(styles) do
        if style.key == Addon.db.profile.style and style.IsUsable() then return style end
    end
    return nil
end

---The style the window should have now: the chosen one, else the first that can be used.
---@return SpoilsightStyle
function Addon:GetStyle()
    local chosen = ChosenStyle()
    if chosen then return chosen end
    local i = 1
    while not styles[i].IsUsable() do
        i = i + 1
    end
    return styles[i]
end

---The Style dropdown.
---@return table
function Addon:StyleOption()
    return Addon.ChoiceOption({
        name = L.STYLE,
        desc = L.STYLE_DESC,
        order = 3,
        always = { { key = AUTO, name = L.STYLE_AUTO } },
        choices = styles,
        get = function()
            local chosen = ChosenStyle()
            return chosen and chosen.key or AUTO
        end,
        set = function(key)
            local profile = self.db.profile
            profile.style = key
            self:RestyleWindow()
        end,
    })
end
