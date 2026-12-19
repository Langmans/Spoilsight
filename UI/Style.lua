local _, ns = ...

-- The looks of the loot window: the game's own, ElvUI's and EllesmereUI's. A style dresses the parts
-- UI\Window.lua makes, once each; another style gets a new window.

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

local function Nothing() end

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
}

if EllesmereUI and EllesmereUI.RegisterSkin then
    EllesmereUI.RegisterSkin(Addon.NAME, function(S)
        skin = S
        Addon:RestyleWindow()
    end)
end

local styles = { ellesmere, elvui, game }

---The style the player chose; nil for the automatic choice, also when the chosen one is gone.
---@return SpoilsightStyle?
local function ChosenStyle()
    for _, style in ipairs(styles) do
        if style.key == Addon.db.profile.style and style.IsUsable() then return style end
    end
    return nil
end

---The style the window should have now: the chosen one, else EllesmereUI's or ElvUI's when it is there.
---@return SpoilsightStyle
function Addon:GetStyle()
    return ChosenStyle() or ellesmere.IsUsable() and ellesmere or elvui.IsUsable() and elvui or game
end

---The Style dropdown, with the styles that can be used now.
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
                if style.IsUsable() then values[style.key] = style.name end
            end
            return values
        end,
        get = function()
            local chosen = ChosenStyle()
            return chosen and chosen.key or AUTO
        end,
        ---@param _ table AceConfig's info
        ---@param value string
        set = function(_, value)
            local profile = self.db.profile
            profile.style = value
            self:RestyleWindow()
        end,
    }
end
