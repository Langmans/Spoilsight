local _, ns = ...

-- The loot window: the current boss's items, or the dungeon's bosses, or only its title line. It
-- draws the run (Core\Run.lua) and keeps nothing itself but how far the list is scrolled.

---@type Addon
local Addon = ns
local L = Addon.L

local WIDTH, PADDING = 300, 6
local TITLE_HEIGHT, HEADER_HEIGHT, ROW_HEIGHT, FOOTER_HEIGHT = 22, 38, 30, 18
local MAX_ROWS, SCROLL_STEP = 10, 3
local REDRAW_DELAY = 0.2 -- seconds to gather the item names that come in together
local ARMOR, MISCELLANEOUS = 4, 0 -- item class and subclass IDs
local KILLED_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local BUTTONS = "Interface\\Buttons\\"
local BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

---@type SpoilsightWindow?
local window
local offset = 0 -- the rows scrolled past
local redrawing = false

---A chance in percent, without a needless ".0".
---@param chance number
---@return string
local function Percent(chance)
    if chance < 0.1 then return "<0.1%" end
    return (("%.1f"):format(chance):gsub("%.0$", "")) .. "%"
end

---An item's slot and type, like "Wrist, Cloth"; only one of them when the other says nothing.
---@param itemID number
---@return string detail
---@return number icon
local function Describe(itemID)
    local _, _, subtype, equipLoc, icon, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    ---@type string?
    local slot = _G[equipLoc]
    if not slot or slot == "" then return subtype, icon end
    if classID == ARMOR and subclassID == MISCELLANEOUS then return slot, icon end
    return slot .. ", " .. subtype, icon
end

---@param row SpoilsightRow
---@param item SpoilsightLootItem
local function DrawItem(row, item)
    row.item, row.boss = item, nil
    local name, _, quality = C_Item.GetItemInfo(item.itemID)
    local detail, icon = Describe(item.itemID)
    if name then
        row.name:SetText(name)
        local r, g, b = C_Item.GetItemQualityColor(quality)
        row.name:SetTextColor(r, g, b)
    else
        row.name:SetText(L.LOADING)
        row.name:SetTextColor(0.5, 0.5, 0.5)
        row.window.waiting = true
    end
    row.detail:SetText(detail)
    row.icon:SetTexture(icon)
    row.icon:Show()
    local chance = item.chance and Percent(item.chance) or ""
    row.right:SetText(Addon.IsThin(item.kills) and "|cff808080" .. chance .. "|r" or chance)
    row.open:SetShown(item.opener ~= nil)
end

---@param row SpoilsightRow
---@param index integer
---@param boss SpoilsightDungeonBoss
---@param killed boolean
local function DrawBoss(row, index, boss, killed)
    row.item, row.boss = nil, index
    row.name:SetText(boss.name)
    row.name:SetTextColor(1, 0.82, 0)
    row.detail:SetText(boss.rare and L.RARE or "")
    row.icon:SetTexture(KILLED_ICON)
    row.icon:SetShown(killed)
    row.right:SetText("")
    row.open:Hide()
end

---@param row SpoilsightRow
local function OnRowClick(row)
    if row.boss then
        Addon:SelectBoss(row.boss)
    elseif row.item and IsModifiedClick() then
        local _, link = C_Item.GetItemInfo(row.item.itemID)
        if link then HandleModifiedItemClick(link) end
    end
end

---The item's own tooltip, with where its chance comes from.
---@param row SpoilsightRow
local function OnRowEnter(row)
    local item = row.item
    if not item then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. item.itemID)
    if item.chance then
        local line = Addon:GetSourceName(Addon.sourceKinds.rate, item.rateSource) .. ": " .. Percent(item.chance)
        if item.drops and item.kills then line = line .. " " .. L.OF_KILLS:format(item.drops, item.kills) end
        GameTooltip:AddLine(line, 0.6, 0.8, 1)
    end
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end

---@param button SpoilsightOpenButton
local function OnOpenEnter(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.OPEN_ITEM)
    GameTooltip:Show()
end

---@param button SpoilsightOpenButton
local function OnOpenClick(button)
    local item = button.row.item
    if item then Addon:OpenItem(item) end
end

---@param frame SpoilsightWindow
---@param index integer
---@return SpoilsightRow
local function CreateRow(frame, index)
    local row = CreateFrame("Button", nil, frame) --[[@as SpoilsightRow]]
    row.window = frame
    row:SetHeight(ROW_HEIGHT)
    local top = -(PADDING + HEADER_HEIGHT + (index - 1) * ROW_HEIGHT)
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, top)
    row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PADDING, top)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
    row.icon:SetPoint("LEFT", 2, 0)

    row.open = CreateFrame("Button", nil, row) --[[@as SpoilsightOpenButton]]
    row.open.row = row
    row.open:SetSize(16, 16)
    row.open:SetPoint("RIGHT", -2, 0)
    row.open:SetNormalTexture("Interface\\Icons\\INV_Misc_Book_09")
    row.open:SetScript("OnClick", OnOpenClick)
    row.open:SetScript("OnEnter", OnOpenEnter)
    row.open:SetScript("OnLeave", HideTooltip)

    row.right = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", row.open, "LEFT", -4, 0)
    row.right:SetJustifyH("RIGHT")

    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.right, "LEFT", -4, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.detail = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.detail:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 0)

    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", HideTooltip)
    return row
end

---Puts the window where the player left it, at first on the left of the screen.
function Addon:PlaceWindow()
    if not window then return end
    local position = self.db.profile.position
    window:ClearAllPoints()
    if position.left and position.top then
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", position.left, position.top)
    else
        window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 320, -160)
    end
end

---A small button of the title line.
---@param frame SpoilsightWindow
---@param texture string
---@param onClick fun(run: SpoilsightRun)
---@return Button
local function TitleButton(frame, texture, onClick)
    local button = CreateFrame("Button", nil, frame) --[[@as Button]]
    button:SetSize(20, 20)
    button:SetNormalTexture(BUTTONS .. texture)
    button:SetHighlightTexture(BUTTONS .. "UI-Common-MouseHilight", "ADD")
    button:SetScript("OnClick", function()
        local run = Addon:GetRun()
        if run then onClick(run) end
    end)
    return button
end

---Opens a minimized window, else goes to the list of bosses or back.
---@param run SpoilsightRun
local function OnTitleClick(run)
    if run.minimized then
        run.minimized = false
    else
        run.listing = not run.listing
    end
    Addon:UpdateWindow()
end

---Makes a frame drag the window, and saves where it ends up.
---@param frame SpoilsightWindow
---@param handle Frame
local function Draggable(frame, handle)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local position = Addon.db.profile.position
        position.left, position.top = frame:GetLeft(), frame:GetTop()
        -- By its top left corner again, so it grows downwards.
        Addon:PlaceWindow()
    end)
end

---@return SpoilsightWindow
local function CreateWindow()
    local frame = CreateFrame("Frame", Addon.Global("Window"), UIParent, "BackdropTemplate") --[[@as SpoilsightWindow]]
    frame:SetWidth(WIDTH)
    frame:SetBackdrop(BACKDROP)
    frame:SetBackdropColor(0, 0, 0, 0.85)
    frame:SetBackdropBorderColor(0.6, 0.6, 0.6)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetDontSavePosition(true)
    frame:EnableMouse(true)
    ---@param _ Frame
    ---@param delta number 1 up, -1 down
    frame:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * SCROLL_STEP
        Addon:UpdateWindow()
    end)
    Draggable(frame, frame)

    frame.previous = TitleButton(frame, "UI-SpellbookIcon-PrevPage-Up", function(run)
        Addon:SelectBoss(run.current - 1)
    end)
    frame.previous:SetPoint("TOPLEFT", PADDING, -PADDING)
    frame.next = TitleButton(frame, "UI-SpellbookIcon-NextPage-Up", function(run)
        Addon:SelectBoss(run.current + 1)
    end)
    frame.next:SetPoint("LEFT", frame.previous, "RIGHT")
    frame.close = TitleButton(frame, "UI-Panel-MinimizeButton-Up", function(run)
        run.open = false
        Addon:UpdateWindow()
    end)
    frame.close:SetPoint("TOPRIGHT", -PADDING, -PADDING)
    frame.minimize = TitleButton(frame, "UI-MinusButton-Up", function(run)
        run.minimized, run.listing = not run.minimized, false
        Addon:UpdateWindow()
    end)
    frame.minimize:SetPoint("RIGHT", frame.close, "LEFT")

    frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.title:SetPoint("LEFT", frame.next, "RIGHT", 4, 0)
    frame.title:SetPoint("RIGHT", frame.minimize, "LEFT", -4, 0)
    frame.title:SetJustifyH("LEFT")
    frame.title:SetWordWrap(false)
    frame.subtitle = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.subtitle:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -3)
    frame.titleButton = CreateFrame("Button", nil, frame) --[[@as Button]]
    frame.titleButton:SetAllPoints(frame.title)
    frame.titleButton:SetScript("OnClick", function()
        local run = Addon:GetRun()
        if run then OnTitleClick(run) end
    end)
    Draggable(frame, frame.titleButton)

    frame.footer = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.footer:SetPoint("BOTTOM", 0, PADDING)
    frame.rows = {}
    return frame
end

---Draws the rows the list is scrolled to, and the footer with where that is.
---@param frame SpoilsightWindow
---@param run SpoilsightRun
---@param items SpoilsightLootItem[]
---@return integer height of the rows and the footer
local function DrawRows(frame, run, items)
    local count = run.minimized and 0 or run.listing and #run.dungeon.bosses or #items
    offset = math.max(0, math.min(offset, count - MAX_ROWS))
    local shown = math.min(count, MAX_ROWS)
    for i = 1, shown do
        local row = frame.rows[i] or CreateRow(frame, i)
        frame.rows[i] = row
        local index = i + offset
        if run.listing then
            DrawBoss(row, index, run.dungeon.bosses[index], run.killed[index] == true)
        else
            DrawItem(row, items[index])
        end
        row:Show()
    end
    for i = shown + 1, #frame.rows do
        frame.rows[i]:Hide()
    end
    local footer = not run.minimized
        and (count == 0 and L.NO_LOOT or count > shown and L.SCROLLED:format(offset + 1, offset + shown, count))
    frame.footer:SetText(footer or "")
    frame.footer:SetShown(footer and true or false)
    return shown * ROW_HEIGHT + (footer and FOOTER_HEIGHT or 0)
end

local NO_ITEMS = {}
---What the list shows, so a new boss or the other list starts at its top.
---@type string?
local drawn

---Draws the run, or hides the window when there is nothing to show.
function Addon:UpdateWindow()
    local run = self:GetRun()
    if not run or run.away or not run.open then
        if window then window:Hide() end
        return
    end
    if not window then
        window = CreateWindow()
        self:PlaceWindow()
        self:RegisterEvent("GET_ITEM_INFO_RECEIVED", "OnItemInfo")
    end
    local frame = window --[[@as SpoilsightWindow]]
    local dungeon, boss = run.dungeon, run.dungeon.bosses[run.current]
    local list = run.listing and dungeon.name or boss.name
    if list ~= drawn then
        drawn, offset = list, 0
    end
    -- The loot is only asked for when it shows: the first time may load a whole addon.
    local loot = not run.minimized and not run.listing and self:GetBossLoot(boss.key) or nil
    frame.title:SetText(list)
    if run.listing then
        local killed = 0
        for _ in pairs(run.killed) do
            killed = killed + 1
        end
        frame.subtitle:SetText(L.KILLED:format(killed, #dungeon.bosses))
    else
        local place = loot and loot.dungeon or dungeon.name
        frame.subtitle:SetText(L.BOSS_OF:format(place, run.current, #dungeon.bosses))
    end
    frame.subtitle:SetShown(not run.minimized)
    frame.minimize:SetNormalTexture(BUTTONS .. (run.minimized and "UI-PlusButton-Up" or "UI-MinusButton-Up"))
    frame.waiting = false
    local rowsHeight = DrawRows(frame, run, loot and loot.items or NO_ITEMS)
    frame:SetHeight(2 * PADDING + (run.minimized and TITLE_HEIGHT or HEADER_HEIGHT) + rowsHeight)
    frame:Show()
end

---The game has an item's name now: draws again soon, once for all that come in together.
---@param _ string the event
---@param _itemID number
---@param success boolean?
function Addon:OnItemInfo(_, _itemID, success)
    if not success or redrawing or not window or not window.waiting then return end
    redrawing = true
    C_Timer.After(REDRAW_DELAY, function()
        redrawing = false
        self:UpdateWindow()
    end)
end
