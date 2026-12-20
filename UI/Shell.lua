local _, ns = ...

-- What the addon's windows have in common: the title line with its buttons and texts, the list that
-- scrolls, the footer, being dragged, and the hints. A style (UI\Styles) dresses these parts; what a
-- window does not use, it hides.

---@type Addon
local Addon = ns
local L = Addon.L

local BUTTONS = "Interface\\Buttons\\"
local SCROLL_STEP = 3
local FOOTER_HEIGHT, FOOTER_LINE = 18, 12 -- the latter is what each next line adds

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

---A smaller one that opens or closes another window, and says which.
---@param frame SpoilsightShell
---@param texture string
---@param name string
---@param Toggle fun()
---@return Button
local function LinkButton(frame, texture, name, Toggle)
    local button = TitleButton(frame, texture)
    button:SetSize(16, 16)
    button:SetScript("OnClick", Toggle)
    button:SetScript("OnEnter", function()
        Addon.ShowHint(button, name)
    end)
    button:SetScript("OnLeave", Addon.HideTooltip)
    return button
end

---A text of one line from the left, cut off where it does not fit.
---@param parent Frame
---@param font string
---@return FontString
function Addon.CreateText(parent, font)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return text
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
    frame.options = LinkButton(frame, "UI-OptionsButton", L.OPTIONS, function()
        Addon:OpenOptions()
    end)
    frame.options:SetPoint("RIGHT", frame.minimize, "LEFT", -2, 0)
    frame.dungeons = LinkButton(frame, "UI-GuildButton-PublicNote-Up", L.DUNGEONS, function()
        Addon:ToggleDungeons()
    end)
    frame.dungeons:SetPoint("RIGHT", frame.options, "LEFT", -2, 0)

    frame.title = Addon.CreateText(frame, "GameFontNormal")
    frame.title:SetPoint("LEFT", frame.next, "RIGHT", 4, 0)
    frame.title:SetPoint("RIGHT", frame.dungeons, "LEFT", -4, 0)
    frame.subtitle = Addon.CreateText(frame, "GameFontDisableSmall")
    frame.subtitle:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -3)
    frame.footer = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.footer:SetPoint("BOTTOM", 0, PADDING)
    return frame
end

---Gives a window a list that scrolls with the mouse wheel.
---@param frame SpoilsightShell
---@param list SpoilsightList
function Addon.CreateList(frame, list)
    frame.list, frame.rows, frame.offset = list, {}, 0
    ---@param _ Frame
    ---@param delta number 1 up, -1 down
    frame:SetScript("OnMouseWheel", function(_, delta)
        frame.offset = frame.offset - delta * SCROLL_STEP
        list.Update()
    end)
end

---@param frame SpoilsightShell
---@param place integer
---@return Button
local function CreateRow(frame, place)
    local list = frame.list
    local row = CreateFrame("Button", nil, frame) --[[@as Button]]
    row:SetHeight(list.rowHeight)
    local top = -(PADDING + list.top + (place - 1) * list.rowHeight)
    row:SetPoint("TOPLEFT", PADDING, top)
    row:SetPoint("TOPRIGHT", -PADDING, top)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:SetScript("OnLeave", Addon.HideTooltip)
    list.FillRow(row)
    return row
end

---Draws the rows a window's list is scrolled to.
---@param frame SpoilsightShell
---@param count integer how long the list is
---@param Draw fun(row: Button, index: integer)
---@return integer height of the rows
---@return string? scrolled where that is, of a list that does not fit
function Addon.DrawList(frame, count, Draw)
    local list, rows = frame.list, frame.rows
    local offset = math.max(0, math.min(frame.offset, count - list.maxRows))
    frame.offset = offset
    local shown = math.min(count, list.maxRows)
    for i = 1, shown do
        rows[i] = rows[i] or CreateRow(frame, i)
        Draw(rows[i], i + offset)
        rows[i]:Show()
    end
    for i = shown + 1, #rows do
        rows[i]:Hide()
    end
    local scrolled = count > shown and L.SCROLLED:format(offset + 1, offset + shown, count) or nil
    return shown * list.rowHeight, scrolled
end

---Shows a text at the bottom of a window, or nothing.
---@param frame SpoilsightShell
---@param text string? of one or more lines
---@return integer height
function Addon.DrawFooter(frame, text)
    frame.footer:SetText(text or "")
    frame.footer:SetShown(text ~= nil)
    if not text then return 0 end
    local _, breaks = text:gsub("\n", "")
    return FOOTER_HEIGHT + breaks * FOOTER_LINE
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
