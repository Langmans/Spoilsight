local _, ns = ...

-- A small square with somebody's choice for an item: what UI\GroupRolls.lua and UI\RollFaces.lua are
-- made of. Those say what the picture is and what the text says.

---@type Addon
local Addon = ns
local choices, needs = Addon.choices, Addon.needs

---The art of the game's own roll buttons.
---@type table<string, string>
local icons = {
    [choices.need] = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
    [choices.greed] = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
    [choices.pass] = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
    [choices.disenchant] = "Interface\\Buttons\\UI-GroupLoot-DE-Up",
    [choices.transmog] = "Interface\\Minimap\\Tracking\\Transmogrifier",
}
local WAITING = "Interface\\RaidFrame\\ReadyCheck-Waiting"
local EDGE, MARK = 1, 3 -- how far the border and the mark stick out
local TEXT_SIZE = 9

---@param badge SpoilsightRollBadge
---@param layer integer
---@param width number how far it sticks out
---@return Texture
local function CreateBorder(badge, layer, width)
    local border = badge:CreateTexture(nil, "BACKGROUND", nil, layer)
    border:SetPoint("TOPLEFT", -width, width)
    border:SetPoint("BOTTOMRIGHT", width, -width)
    return border
end

---@param parent Frame
---@param size number
---@return SpoilsightRollBadge
function Addon.CreateRollBadge(parent, size)
    local badge = CreateFrame("Frame", nil, parent) --[[@as SpoilsightRollBadge]]
    badge:SetSize(size, size)
    badge.mark = CreateBorder(badge, 0, MARK)
    badge.border = CreateBorder(badge, 1, EDGE)
    badge.icon = badge:CreateTexture(nil, "ARTWORK")
    badge.icon:SetAllPoints()
    badge.choice = badge:CreateTexture(nil, "OVERLAY")
    badge.choice:SetSize(size * 0.65, size * 0.65)
    badge.choice:SetPoint("CENTER", badge, "TOPRIGHT", -2, -2)
    badge.text = badge:CreateFontString(nil, "OVERLAY")
    badge.text:SetFont(STANDARD_TEXT_FONT, TEXT_SIZE, "OUTLINE")
    badge.text:SetPoint("TOP", badge, "BOTTOM", 0, -EDGE)
    badge:Hide()
    return badge
end

---Shows a choice on a badge: its icon, and a mark for the winner or an odd need.
---@param badge SpoilsightRollBadge
---@param choice SpoilsightRollChoice
---@param text string|integer
function Addon.DrawRollBadge(badge, choice, text)
    badge.choice:SetTexture(icons[choice.kind] or WAITING)
    badge.text:SetText(tostring(text))
    if choice.odd == needs.ninja then
        badge.mark:SetColorTexture(1, 0.1, 0.1)
    elseif choice.odd then
        badge.mark:SetColorTexture(1, 0.55, 0.1)
    elseif choice.isWinner then
        badge.mark:SetColorTexture(1, 0.82, 0)
    end
    badge.mark:SetShown(choice.odd ~= nil or choice.isWinner == true)
    badge:Show()
end
