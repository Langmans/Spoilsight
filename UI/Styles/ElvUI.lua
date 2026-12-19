local _, ns = ...

-- ElvUI's look, through its Skins module, with the shadow of Eltruism or WindTools when those are on.

---@type Addon
local Addon = ns

local MINIMIZE_SIZE = 14

---ElvUI's engine; only asked for once ElvUI is there.
---@return ElvUIEngine
local function Engine()
    return (ElvUI --[[@as ElvUIEngine[] ]])[1]
end

---@return ElvUISkins
local function Skins()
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

Addon:RegisterStyle({
    key = "elvui",
    name = "ElvUI",
    IsUsable = function()
        return ElvUI ~= nil
    end,
    WhyMissing = function()
        return Addon.L.SOURCE_MISSING
    end,
    Window = function(frame)
        local elvFrame = frame --[[@as ElvUIFrame]]
        local skins = Skins()
        elvFrame:SetTemplate("Transparent")
        AddShadow(elvFrame)
        skins:HandleNextPrevButton(frame.previous, "left", nil, true)
        skins:HandleNextPrevButton(frame.next, "right", nil, true)
        skins:HandleCloseButton(frame.close)
        -- ElvUI cuts the edges off what can be clicked, for the game's larger close buttons.
        frame.close:SetHitRectInsets(0, 0, 0, 0)
        frame.minimize:SetSize(MINIMIZE_SIZE, MINIMIZE_SIZE)
    end,
    Row = function(row)
        local skins = Skins()
        skins:HandleIcon(row.icon, true)
        skins:HandleIcon(row.open:GetNormalTexture(), true)
    end,
    Chip = function(chip)
        Skins():HandleIcon(chip:GetNormalTexture(), true)
    end,
    Minimize = function(button, minimized)
        local textures = Engine().Media.Textures
        button:SetNormalTexture(minimized and textures.PlusButton or textures.MinusButton)
    end,
    Portrait = function(portrait)
        Skins():HandleIcon(portrait.face, true)
        Addon.styleParts.CropToSquare(portrait.face)
    end,
    PlacePortrait = Addon.styleParts.PlaceSquare,
})
