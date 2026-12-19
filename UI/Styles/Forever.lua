local _, ns = ...

-- Forever's own window frame. Its corners are made for larger windows, so only the strip with the
-- title bar and the one with the bottom line are cut out of them.

---@type Addon
local Addon = ns

-- In the window's units:
local CORNER_WIDTH = 95
local BAR_TOP, BAR_HEIGHT = 12, 40.5 -- the strip's top above the window, and how much of it is art
local BAR_BOTTOM = BAR_TOP - BAR_HEIGHT
local BOTTOM_CUT, BOTTOM_HEIGHT = 80, 20 -- what is cut off above the bottom line, and what is left
local OUT_LEFT, OUT_RIGHT, OUT_BOTTOM = 15, 5, 10 -- the art's clear edge, outside the window
local BRONZE = { r = 0.48, g = 0.35, b = 0.17 }
local BRONZE_RING = "Talents-Main-Ring-c60"
local BRONZE_RING_SCALE = 110 / 68 -- how much larger the ring's picture is than the face in it
local RED_BUTTON_SIZE = 22
local TITLE_PADDING = 6 -- the window's own, without a portrait in the corner
local SMALL_PORTRAIT = 26 -- in the list of bosses

---@type SpoilsightCorner
local largeCorner = { size = 40, x = 21, y = -18, titleLeft = 49 }
---@type SpoilsightCorner
local smallCorner = { size = 24, x = 12, y = -15, titleLeft = 30 }

---A strip of one of the frame's pictures, as high as asked.
---@param parent Frame
---@param atlas string
---@param cut number what to leave out at the top
---@param height number
---@return Texture
local function Strip(parent, atlas, cut, height)
    local info = C_Texture.GetAtlasInfo(atlas) --[[@as AtlasInfo]]
    local strip = parent:CreateTexture(nil, "BORDER")
    strip:SetTexture(info.file or info.filename)
    local unit = (info.bottomTexCoord - info.topTexCoord) / info.height
    local top = info.topTexCoord + cut * unit
    strip:SetTexCoord(info.leftTexCoord, info.rightTexCoord, top, top + height * unit)
    strip:SetSize(CORNER_WIDTH, height)
    return strip
end

---A left corner, a right corner and the edge between them.
---@param parent Frame
---@param name string the atlas names' end: "Top" or "Bottom"
---@param side "TOP"|"BOTTOM"
---@param y number
---@param cut number
---@param height number
local function Bar(parent, name, side, y, cut, height)
    local left = Strip(parent, "UI-Frame-Metal-Corner" .. name .. "Left", cut, height)
    left:SetPoint(side .. "LEFT", -OUT_LEFT, y)
    local right = Strip(parent, "UI-Frame-Metal-Corner" .. name .. "Right", cut, height)
    right:SetPoint(side .. "RIGHT", OUT_RIGHT, y)
    local edge = Strip(parent, "_UI-Frame-Metal-Edge" .. name, cut, height)
    edge:SetPoint("TOPLEFT", left, "TOPRIGHT")
    edge:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
end

---The line down a side, between the title bar and the bottom corner.
---@param parent Frame
---@param side "Left"|"Right"
---@param x number
local function SideLine(parent, side, x)
    local line = parent:CreateTexture(nil, "BORDER")
    line:SetVertTile(true)
    line:SetAtlas("!UI-Frame-Metal-Edge" .. side)
    line:SetWidth(CORNER_WIDTH)
    line:SetPoint("TOP" .. side:upper(), x, BAR_BOTTOM)
    line:SetPoint("BOTTOM" .. side:upper(), x, BOTTOM_HEIGHT - OUT_BOTTOM)
end

---Gives a button one of the game's red pictures.
---@param button Button
---@param atlas string
local function SetRedButton(button, atlas)
    button:SetNormalAtlas(atlas)
    button:SetPushedAtlas(atlas .. "-Pressed")
end

Addon:RegisterStyle({
    key = "forever",
    name = Addon.L.STYLE_FOREVER,
    IsUsable = function()
        return C_Texture.GetAtlasInfo(BRONZE_RING) ~= nil
    end,
    Window = function(frame)
        Bar(frame, "Top", "TOP", BAR_TOP, 0, BAR_HEIGHT)
        -- Behind the window's own texts.
        local body = CreateFrame("Frame", nil, frame)
        body:SetAllPoints()
        body:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
        frame.minimize.body = body
        local background = body:CreateTexture(nil, "BACKGROUND")
        background:SetColorTexture(0.04, 0.03, 0.03, 0.93)
        background:SetPoint("TOPLEFT", 0, BAR_BOTTOM)
        background:SetPoint("BOTTOMRIGHT")
        Bar(body, "Bottom", "BOTTOM", -OUT_BOTTOM, BOTTOM_CUT, BOTTOM_HEIGHT)
        SideLine(body, "Left", -OUT_LEFT)
        SideLine(body, "Right", OUT_RIGHT)

        for _, button in ipairs({ frame.close, frame.minimize }) do
            button:SetSize(RED_BUTTON_SIZE, RED_BUTTON_SIZE)
            button:SetHighlightAtlas("RedButton-Highlight", "ADD")
        end
        SetRedButton(frame.close, "RedButton-Exit")
        frame.close:SetPoint("TOPRIGHT", -4, -4)
        -- Clear of the title bar's lower line.
        frame.subtitle:SetPoint("TOPLEFT", frame.previous, "BOTTOMLEFT", 2, -4)
    end,
    Row = function(row)
        local edge = row.slot:CreateTexture(nil, "BACKGROUND")
        edge:SetColorTexture(BRONZE.r, BRONZE.g, BRONZE.b)
        edge:SetPoint("TOPLEFT", -1, 1)
        edge:SetPoint("BOTTOMRIGHT", 1, -1)
    end,
    Chip = Addon.styleParts.Nothing,
    Minimize = function(button, minimized)
        SetRedButton(button, minimized and "RedButton-Expand" or "RedButton-MiniCondense")
        button.body:SetShown(not minimized)
    end,
    Portrait = function(portrait, isLarge)
        local ring = portrait:CreateTexture(nil, "OVERLAY")
        ring:SetAtlas(BRONZE_RING)
        ring:SetPoint("CENTER")
        portrait.border = ring
        if not isLarge then
            local size = SMALL_PORTRAIT * BRONZE_RING_SCALE
            ring:SetSize(size, size)
        end
    end,
    -- In the window's corner, where the title line makes room for it.
    PlacePortrait = function(portrait, _, minimized)
        local frame = portrait:GetParent() --[[@as SpoilsightWindow]]
        local corner = minimized and smallCorner or largeCorner
        local left = portrait:IsShown() and corner.titleLeft or TITLE_PADDING
        frame.previous:SetPoint("TOPLEFT", frame, "TOPLEFT", left, -TITLE_PADDING)
        portrait:SetSize(corner.size, corner.size)
        portrait:SetPoint("CENTER", frame, "TOPLEFT", corner.x, corner.y)
        local size = corner.size * BRONZE_RING_SCALE
        portrait.border:SetSize(size, size)
        return 0
    end,
})
