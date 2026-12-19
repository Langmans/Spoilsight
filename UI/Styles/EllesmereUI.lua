local _, ns = ...

-- EllesmereUI's look, through its skinning API (SKINNING_API.md in its repository).

---@type Addon
local Addon = ns

---EllesmereUI's skin functions, which it hands out at login and only with its skinning on.
---@type EllesmereUISkin?
local skin

---@return EllesmereUISkin
local function Skin()
    return skin --[[@as EllesmereUISkin]]
end

Addon:RegisterStyle({
    key = "ellesmere",
    name = "EllesmereUI",
    IsUsable = function()
        return skin ~= nil
    end,
    -- It is not made for Era.
    WhyMissing = function()
        if Addon.isEra then return nil end
        return EllesmereUI and Addon.L.STYLE_OFF or Addon.L.SOURCE_MISSING
    end,
    Window = function(frame)
        local S = Skin()
        S.Shell(frame, { noTopBar = true })
        S.PageButton(frame.previous, "<")
        S.PageButton(frame.next, ">")
        S.CloseButton(frame.close)
        S.Button(frame.minimize)
        frame.minimize.glyph = frame.minimize:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        frame.minimize.glyph:SetPoint("CENTER")
        S.Font(frame.minimize.glyph)
        S.Font(frame.title)
        S.Font(frame.subtitle)
        S.Font(frame.footer)
    end,
    Row = function(row)
        local S = Skin()
        S.SquareIcon(row.icon, row.slot)
        S.SquareIcon(row.open:GetNormalTexture(), row.open)
        S.Font(row.name)
        S.Font(row.detail)
        S.Font(row.right)
    end,
    Chip = function(chip)
        Skin().SquareIcon(chip:GetNormalTexture(), chip)
    end,
    Minimize = function(button, minimized)
        button.glyph:SetText(minimized and "+" or "-")
    end,
    Portrait = function(portrait)
        -- On a frame of its own behind the face: a panel hides what else is on its frame.
        local panel = CreateFrame("Frame", nil, portrait)
        panel:SetPoint("TOPLEFT", -1, 1)
        panel:SetPoint("BOTTOMRIGHT", 1, -1)
        panel:SetFrameLevel(math.max(0, portrait:GetFrameLevel() - 1))
        Skin().Panel(panel)
        Addon.styleParts.CropToSquare(portrait.face)
    end,
    PlacePortrait = Addon.styleParts.PlaceSquare,
})

if EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin(Addon.NAME, function(S)
        skin = S
        Addon:RestyleWindow()
    end)
end
