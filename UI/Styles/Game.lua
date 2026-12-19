local _, ns = ...

-- The game's own look: a tooltip's backdrop and the game's buttons.

---@type Addon
local Addon = ns

local BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
-- The star's points reach out of its ring: how much larger the star is than the face in it.
local STAR, STAR_SCALE = "ChallengeMode-SpikeyStar", 200 / 104
local STAR_INSET, STAR_GAP = 5, 12
local RING, RING_WIDTH = "BossBanner-PortraitBorder", 2

Addon:RegisterStyle({
    key = "game",
    name = Addon.L.STYLE_GAME,
    IsUsable = function()
        return true
    end,
    Window = function(frame)
        frame:SetBackdrop(BACKDROP)
        frame:SetBackdropColor(0, 0, 0, 0.85)
        frame:SetBackdropBorderColor(0.6, 0.6, 0.6)
    end,
    Row = Addon.styleParts.Nothing,
    Chip = Addon.styleParts.Nothing,
    Minimize = function(button, minimized)
        button:SetNormalTexture("Interface\\Buttons\\" .. (minimized and "UI-PlusButton-Up" or "UI-MinusButton-Up"))
    end,
    -- The one by the window in a golden star, a small one in a thin ring.
    Portrait = function(portrait, isLarge)
        local frame = portrait:CreateTexture(nil, isLarge and "BACKGROUND" or "OVERLAY")
        frame:SetAtlas(isLarge and STAR or RING)
        if isLarge then
            frame:SetPoint("CENTER")
            portrait.border = frame
        else
            frame:SetPoint("TOPLEFT", -RING_WIDTH, RING_WIDTH)
            frame:SetPoint("BOTTOMRIGHT", RING_WIDTH, -RING_WIDTH)
        end
    end,
    PlacePortrait = function(portrait, height)
        local size = Addon.styleParts.PlaceLeft(portrait, height, STAR_INSET, STAR_GAP) * STAR_SCALE
        portrait.border:SetSize(size, size)
        return height
    end,
})
