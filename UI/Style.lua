local _, ns = ...

-- The looks of the loot window: the game's own, Forever's, ElvUI's and EllesmereUI's. A style
-- dresses the parts UI\Window.lua makes, once each; another style gets a new window.

---@type Addon
local Addon = ns
local L = Addon.L

local AUTO = "auto"
local BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local ELVUI_MINIMIZE_SIZE = 14
-- The star's points reach out of its ring: how much larger the star is than the face in it.
local STAR, STAR_SCALE = "ChallengeMode-SpikeyStar", 200 / 104
local STAR_INSET, STAR_GAP = 5, 12
local RING, RING_WIDTH = "BossBanner-PortraitBorder", 2
local SQUARE_GAP = 4
local SMALL_PORTRAIT = 26 -- in the list of bosses

local function Nothing() end

---Hangs the portrait left of the title line, within a margin of its height.
---@param portrait SpoilsightPortrait
---@param height number the title line's
---@param inset number
---@param gap number between the portrait and the window
---@return number size
local function Place(portrait, height, inset, gap)
    local size = height - 2 * inset
    portrait:SetSize(size, size)
    portrait:SetPoint("TOPRIGHT", portrait:GetParent(), "TOPLEFT", -gap, -inset)
    return size
end

---@param portrait SpoilsightPortrait
---@param height number
---@return number
local function PlaceSquare(portrait, height)
    Place(portrait, height, 0, SQUARE_GAP)
    return height
end

---The square that fits in the round face.
---@param face Texture
local function CropToSquare(face)
    face:SetTexCoord(0.15, 0.85, 0.15, 0.85)
end

---@type SpoilsightStyle
local game = {
    key = "game",
    name = L.STYLE_GAME,
    IsUsable = function()
        return true
    end,
    Window = function(frame)
        frame:SetBackdrop(BACKDROP)
        frame:SetBackdropColor(0, 0, 0, 0.85)
        frame:SetBackdropBorderColor(0.6, 0.6, 0.6)
    end,
    Row = Nothing,
    Chip = Nothing,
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
        local size = Place(portrait, height, STAR_INSET, STAR_GAP) * STAR_SCALE
        portrait.border:SetSize(size, size)
        return height
    end,
}

-- Forever's own window frame. Its corners are made for larger windows, so only the strip with the
-- title bar and the one with the bottom line are cut out of them. In the window's units:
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

---@type SpoilsightStyle
local forever = {
    key = "forever",
    name = L.STYLE_FOREVER,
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
    Chip = Nothing,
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
}

---ElvUI's engine; only asked for once ElvUI is there.
---@return ElvUIEngine
local function Engine()
    return (ElvUI --[[@as ElvUIEngine[] ]])[1]
end

---@return ElvUISkins
local function ElvUISkin()
    return Engine():GetModule("Skins")
end

---The shadow Eltruism or WindTools puts round ElvUI's windows, while its own option for it is on.
---@param frame ElvUIFrame
local function AddShadow(frame)
    local db, private = Engine().db, Engine().private
    if ElvUI_EltreumUI then
        local shadow = db.ElvUI_EltreumUI.skins.shadow
        if shadow.enable then
            frame:CreateShadow(shadow.length)
            ElvUI_EltreumUI:ShadowColor(frame.shadow)
            return
        end
    end
    if WindTools then
        local skins = private.WT.skins
        if skins.enable and skins.shadow then WindTools[1].Modules.Skins:CreateShadow(frame) end
    end
end

---@type SpoilsightStyle
local elvui = {
    key = "elvui",
    name = "ElvUI",
    IsUsable = function()
        return ElvUI ~= nil
    end,
    WhyMissing = function()
        return L.SOURCE_MISSING
    end,
    Window = function(frame)
        local elvFrame = frame --[[@as ElvUIFrame]]
        local skin = ElvUISkin()
        elvFrame:SetTemplate("Transparent")
        AddShadow(elvFrame)
        skin:HandleNextPrevButton(frame.previous, "left", nil, true)
        skin:HandleNextPrevButton(frame.next, "right", nil, true)
        skin:HandleCloseButton(frame.close)
        -- ElvUI cuts the edges off what can be clicked, for the game's larger close buttons.
        frame.close:SetHitRectInsets(0, 0, 0, 0)
        frame.minimize:SetSize(ELVUI_MINIMIZE_SIZE, ELVUI_MINIMIZE_SIZE)
    end,
    Row = function(row)
        local skin = ElvUISkin()
        skin:HandleIcon(row.icon, true)
        skin:HandleIcon(row.open:GetNormalTexture(), true)
    end,
    Chip = function(chip)
        ElvUISkin():HandleIcon(chip:GetNormalTexture(), true)
    end,
    Minimize = function(button, minimized)
        local textures = Engine().Media.Textures
        button:SetNormalTexture(minimized and textures.PlusButton or textures.MinusButton)
    end,
    Portrait = function(portrait)
        ElvUISkin():HandleIcon(portrait.face, true)
        CropToSquare(portrait.face)
    end,
    PlacePortrait = PlaceSquare,
}

---EllesmereUI's skin functions, which it hands out at login and only with its skinning on.
---@type EllesmereUISkin?
local skin

---@return EllesmereUISkin
local function EllesmereSkin()
    return skin --[[@as EllesmereUISkin]]
end

---@type SpoilsightStyle
local ellesmere = {
    key = "ellesmere",
    name = "EllesmereUI",
    IsUsable = function()
        return skin ~= nil
    end,
    -- It is not made for Era.
    WhyMissing = function()
        if Addon.isEra then return nil end
        return EllesmereUI and L.STYLE_OFF or L.SOURCE_MISSING
    end,
    Window = function(frame)
        local S = EllesmereSkin()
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
        local S = EllesmereSkin()
        S.SquareIcon(row.icon, row.slot)
        S.SquareIcon(row.open:GetNormalTexture(), row.open)
        S.Font(row.name)
        S.Font(row.detail)
        S.Font(row.right)
    end,
    Chip = function(chip)
        EllesmereSkin().SquareIcon(chip:GetNormalTexture(), chip)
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
        EllesmereSkin().Panel(panel)
        CropToSquare(portrait.face)
    end,
    PlacePortrait = PlaceSquare,
}

if EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin(Addon.NAME, function(S)
        skin = S
        Addon:RestyleWindow()
    end)
end

---In the order Automatic looks for one that can be used; the last always can.
local styles = { ellesmere, elvui, forever, game }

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

---Why a style cannot be used now; nil for one that can, and for one this client never has.
---@param style SpoilsightStyle
---@return string?
local function MissingReason(style)
    if style.IsUsable() or not style.WhyMissing then return nil end
    return style.WhyMissing()
end

---The Style dropdown: the styles that can be used now, and in grey those the player could get. A
---dropdown cannot disable one entry, so a click on a grey one is ignored.
---@return table
function Addon:StyleOption()
    return {
        type = "select",
        name = L.STYLE,
        desc = L.STYLE_DESC,
        order = 3,
        width = 1.5,
        values = function()
            local values = { [AUTO] = L.STYLE_AUTO }
            for _, style in ipairs(styles) do
                local reason = MissingReason(style)
                if reason then
                    values[style.key] = "|cff808080" .. style.name .. " " .. reason .. "|r"
                elseif style.IsUsable() then
                    values[style.key] = style.name
                end
            end
            return values
        end,
        sorting = function()
            local keys = { AUTO }
            for _, style in ipairs(styles) do
                if style.IsUsable() then keys[#keys + 1] = style.key end
            end
            for _, style in ipairs(styles) do
                if MissingReason(style) then keys[#keys + 1] = style.key end
            end
            return keys
        end,
        get = function()
            local chosen = ChosenStyle()
            return chosen and chosen.key or AUTO
        end,
        ---@param _ table AceConfig's info
        ---@param value string
        set = function(_, value)
            for _, style in ipairs(styles) do
                if style.key == value and not style.IsUsable() then return end
            end
            local profile = self.db.profile
            profile.style = value
            self:RestyleWindow()
        end,
    }
end
