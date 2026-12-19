local _, ns = ...

-- What the addon's windows have in common: the title line with its buttons and texts, being dragged,
-- and the hints. A style (UI\Styles) dresses these parts; what a window does not use, it hides.

---@type Addon
local Addon = ns

local BUTTONS = "Interface\\Buttons\\"

---Between a window's edge and what is in it.
Addon.PADDING = 6
local PADDING = Addon.PADDING

---A small button of the title line.
---@param frame SpoilsightShell
---@param texture string
---@return Button
local function TitleButton(frame, texture)
    local button = CreateFrame("Button", nil, frame) --[[@as Button]]
    button:SetSize(20, 20)
    button:SetNormalTexture(BUTTONS .. texture)
    button:SetHighlightTexture(BUTTONS .. "UI-Common-MouseHilight", "ADD")
    return button
end

---Makes a frame drag its window.
---@param frame SpoilsightShell
---@param handle Frame the window itself, or a part that takes the mouse
---@param OnMoved fun(frame: SpoilsightShell) saves where the window ends up
function Addon.Draggable(frame, handle, OnMoved)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        OnMoved(frame)
    end)
end

---A window with a title line, not dressed yet.
---@param name string
---@param width number
---@param OnMoved fun(frame: SpoilsightShell)
---@return SpoilsightShell
function Addon.CreateShell(name, width, OnMoved)
    local frame = CreateFrame("Frame", Addon.Global(name), UIParent, "BackdropTemplate") --[[@as SpoilsightShell]]
    frame.style = Addon:GetStyle()
    frame:SetWidth(width)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetDontSavePosition(true)
    frame:EnableMouse(true)
    Addon.Draggable(frame, frame, OnMoved)

    frame.previous = TitleButton(frame, "UI-SpellbookIcon-PrevPage-Up")
    frame.previous:SetPoint("TOPLEFT", PADDING, -PADDING)
    frame.next = TitleButton(frame, "UI-SpellbookIcon-NextPage-Up")
    frame.next:SetPoint("LEFT", frame.previous, "RIGHT")
    frame.close = TitleButton(frame, "UI-Panel-MinimizeButton-Up")
    frame.close:SetPoint("TOPRIGHT", -PADDING, -PADDING)
    frame.minimize = TitleButton(frame, "UI-MinusButton-Up") --[[@as SpoilsightMinimizeButton]]
    frame.minimize:SetPoint("RIGHT", frame.close, "LEFT")

    frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.title:SetPoint("LEFT", frame.next, "RIGHT", 4, 0)
    frame.title:SetPoint("RIGHT", frame.minimize, "LEFT", -4, 0)
    frame.title:SetJustifyH("LEFT")
    frame.title:SetWordWrap(false)
    frame.subtitle = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.subtitle:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -3)
    frame.subtitle:SetJustifyH("LEFT")
    frame.subtitle:SetWordWrap(false)
    frame.footer = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.footer:SetPoint("BOTTOM", 0, PADDING)
    return frame
end

---A small text button, right on the line below the title.
---@param frame SpoilsightShell
---@param hint string
---@param OnClick fun()
---@return Button
function Addon.CreateFilter(frame, hint, OnClick)
    local filter = CreateFrame("Button", nil, frame) --[[@as Button]]
    filter:SetSize(46, 16)
    filter:SetPoint("TOPRIGHT", -PADDING - 4, -PADDING - 21)
    filter:SetNormalFontObject("GameFontHighlightSmall")
    filter:SetHighlightFontObject("GameFontNormalSmall")
    filter:SetScript("OnClick", OnClick)
    filter:SetScript("OnEnter", function()
        Addon.ShowHint(filter, hint)
    end)
    filter:SetScript("OnLeave", Addon.HideTooltip)
    return filter
end

---A one-line tooltip on a button, with what it does below.
---@param button Frame
---@param title string
---@param line string?
function Addon.ShowHint(button, title, line)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    if line then GameTooltip:AddLine(line, 1, 1, 1) end
    GameTooltip:Show()
end

function Addon.HideTooltip()
    GameTooltip:Hide()
end
