local _, ns = ...

-- The looks of the loot window, one per file in UI\Styles. A style dresses the parts UI\Window.lua
-- makes, once each; another style gets a new window. Here is which one counts, and what they share.

---@type Addon
local Addon = ns
local L = Addon.L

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
local styles = Addon.NewAdapters("style", "style")

---Adds a style, after those that were there.
---@param style SpoilsightStyle
function Addon:RegisterStyle(style)
    Addon.AddAdapter(styles, style)
end

---The style the window should have now: the chosen one, else the first that can be used.
---@return SpoilsightStyle
function Addon:GetStyle()
    return styles:Current() --[[@as SpoilsightStyle]]
end

---The Style dropdown.
---@return table
function Addon:StyleOption()
    return styles:Dropdown({
        name = L.STYLE,
        desc = L.STYLE_DESC,
        order = 3,
        width = 1.5,
        auto = L.STYLE_AUTO,
        onChange = function()
            self:RestyleWindow()
        end,
    })
end
