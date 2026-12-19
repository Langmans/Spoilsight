local _, ns = ...

-- The list of every dungeon the loot sources know, with its levels and what it has for the player
-- (Core\Dungeons.lua). A click on one shows its bosses in the loot window.

---@type Addon
local Addon = ns
local L = Addon.L

local WIDTH, PADDING = 360, Addon.PADDING
local HEADER_HEIGHT, HEADS_HEIGHT, ROW_HEIGHT, FOOTER_HEIGHT = 38, 18, 18, 18
local MAX_ROWS, SCROLL_STEP = 16, 3
local RECOUNT_DELAY = 0.5 -- seconds to gather the changes that come together
local MAX_FINDS = 12 -- lines in a tooltip
local UPGRADE_ICON = "|A:bags-greenarrow:14:12|a"

---The columns right of the name, the last one at the window's edge.
---@type SpoilsightColumn[]
local columns = {
    { key = "level", width = 52, label = L.LEVEL, hint = L.LEVEL_HINT },
    { key = "wanted", width = 36, label = Addon.WISH_ICON, hint = L.WISHLIST },
    { key = "upgrades", width = 36, label = UPGRADE_ICON, hint = L.UPGRADE_HINT },
    { key = "mine", width = 46, label = L.FOR_ME, hint = L.FOR_ME_HINT },
}

---What the columns with a count are sorted by after the chosen one, the most telling first.
local countKeys = { "upgrades", "wanted", "mine" }

---@type SpoilsightDungeonWindow?
local window
local offset = 0
local isQueued = false
---The dungeons in the list, in order.
---@type SpoilsightListedDungeon[]
local listed = {}

---@return AddonDungeonSettings
local function Settings()
    return Addon.db.profile.dungeons
end

---@param a SpoilsightListedDungeon
---@param b SpoilsightListedDungeon
---@return boolean
local function ByLevel(a, b)
    if a.minLevel ~= b.minLevel then return a.minLevel < b.minLevel end
    if a.maxLevel ~= b.maxLevel then return a.maxLevel < b.maxLevel end
    return a.name < b.name
end

---@param a SpoilsightListedDungeon
---@param b SpoilsightListedDungeon
---@param key string a column with a count
---@return number difference above 0 when a has more
local function Compare(a, b, key)
    local ta, tb = Addon:GetTally(a.name), Addon:GetTally(b.name)
    return (ta and ta[key] or 0) - (tb and tb[key] or 0)
end

---@param a SpoilsightListedDungeon
---@param b SpoilsightListedDungeon
---@return boolean
local function InOrder(a, b)
    local sort = Settings().sort
    if sort == "name" then return a.name < b.name end
    if sort ~= "level" then
        local difference = Compare(a, b, sort)
        for _, key in ipairs(countKeys) do
            if difference == 0 then difference = Compare(a, b, key) end
        end
        if difference ~= 0 then return difference > 0 end
    end
    return ByLevel(a, b)
end

---Fills `listed` with the dungeons for the player's level, or all of them.
local function ListDungeons()
    wipe(listed)
    local level = UnitLevel("player")
    for _, dungeon in ipairs(Addon:GetDungeons()) do
        if Settings().all or dungeon.minLevel <= level and level <= dungeon.maxLevel then
            listed[#listed + 1] = dungeon
        end
    end
    table.sort(listed, InOrder)
end

---Red for a dungeon the player is too low for, grey for one the player is past.
---@param dungeon SpoilsightListedDungeon
---@return number r
---@return number g
---@return number b
local function LevelColor(dungeon)
    local level = UnitLevel("player")
    if level < dungeon.minLevel then return 1, 0.3, 0.3 end
    if level > dungeon.maxLevel then return 0.5, 0.5, 0.5 end
    return 1, 1, 1
end

---@param row SpoilsightDungeonRow
local function OnRowEnter(row)
    local dungeon = row.dungeon
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(dungeon.name)
    GameTooltip:AddLine(L.LEVELS:format(Addon.LevelText(dungeon)), 1, 1, 1)
    local tally = Addon:GetTally(dungeon.name)
    local finds = tally and tally.finds or {}
    for i = 1, math.min(#finds, MAX_FINDS) do
        local find = finds[i]
        local icons = (find.isWanted and Addon.WISH_ICON or "") .. (find.isUpgrade and UPGRADE_ICON or "")
        local from = find.chance and find.boss .. ", " .. Addon.Percent(find.chance) or find.boss
        GameTooltip:AddDoubleLine(icons .. " " .. Addon.ItemName(find.itemID), from, 1, 1, 1, 0.7, 0.7, 0.7)
    end
    if #finds > MAX_FINDS then GameTooltip:AddLine(L.AND_MORE:format(#finds - MAX_FINDS), 0.7, 0.7, 0.7) end
    GameTooltip:Show()
end

---A cell per column, from the right edge to the left.
---@param Create fun(column: SpoilsightColumn): Region
---@param parent Frame
---@return table<string, Region>
local function CreateCells(Create, parent)
    local cells, right = {}, 0
    for i = #columns, 1, -1 do
        local column = columns[i]
        local cell = Create(column)
        cell:SetWidth(column.width)
        cell:SetPoint("RIGHT", parent, "RIGHT", -right, 0)
        right = right + column.width
        cells[column.key] = cell
    end
    return cells
end

---@param frame SpoilsightDungeonWindow
---@param index integer
---@return SpoilsightDungeonRow
local function CreateRow(frame, index)
    local row = CreateFrame("Button", nil, frame) --[[@as SpoilsightDungeonRow]]
    row:SetHeight(ROW_HEIGHT)
    local top = -(PADDING + HEADER_HEIGHT + HEADS_HEIGHT + (index - 1) * ROW_HEIGHT)
    row:SetPoint("TOPLEFT", PADDING, top)
    row:SetPoint("TOPRIGHT", -PADDING, top)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.cells = CreateCells(function()
        return row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    end, row) --[[@as table<string, FontString>]]
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("LEFT", 4, 0)
    row.name:SetPoint("RIGHT", row.cells.level, "LEFT", -2, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnClick", function()
        Addon:ViewDungeon(row.dungeon)
    end)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", Addon.HideTooltip)
    return row
end

---The head of a column: a click sorts by it.
---@param parent Frame
---@param column SpoilsightColumn
---@return Button
local function CreateHead(parent, column)
    local head = CreateFrame("Button", nil, parent) --[[@as Button]]
    head:SetHeight(HEADS_HEIGHT)
    head:SetNormalFontObject("GameFontDisableSmall")
    head:SetHighlightFontObject("GameFontHighlightSmall")
    head:SetText(column.label)
    head:SetScript("OnClick", function()
        Settings().sort = column.key
        offset = 0
        Addon:UpdateDungeons()
    end)
    head:SetScript("OnEnter", function()
        Addon.ShowHint(head, column.hint, L.SORT_HINT)
    end)
    head:SetScript("OnLeave", Addon.HideTooltip)
    return head
end

---@param frame SpoilsightDungeonWindow
local function CreateHeads(frame)
    local line = CreateFrame("Frame", nil, frame)
    line:SetHeight(HEADS_HEIGHT)
    line:SetPoint("TOPLEFT", PADDING, -PADDING - HEADER_HEIGHT)
    line:SetPoint("TOPRIGHT", -PADDING, -PADDING - HEADER_HEIGHT)
    ---@param column SpoilsightColumn
    ---@return Button
    local function Create(column)
        return CreateHead(line, column)
    end
    frame.heads = CreateCells(Create, line) --[[@as table<string, Button>]]
    local name = CreateHead(line, { key = "name", width = 0, label = L.DUNGEON, hint = L.DUNGEON })
    name:SetPoint("LEFT", 4, 0)
    name:SetWidth(name:GetTextWidth())
    frame.heads.name = name
end

---Puts the window where the player left it, at first in the middle of the screen.
---@param frame SpoilsightShell
local function Place(frame)
    local settings = Settings()
    frame:ClearAllPoints()
    if settings.left then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", settings.left, settings.top)
    else
        frame:SetPoint("TOP", UIParent, "TOP", 0, -160)
    end
end

---@param frame SpoilsightShell
local function SavePlace(frame)
    local settings = Settings()
    settings.left, settings.top = frame:GetLeft(), frame:GetTop()
    Place(frame)
end

---@return SpoilsightDungeonWindow
local function CreateWindow()
    local frame = Addon.CreateShell("Dungeons", WIDTH, SavePlace) --[[@as SpoilsightDungeonWindow]]
    ---@param _ Frame
    ---@param delta number 1 up, -1 down
    frame:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * SCROLL_STEP
        Addon:UpdateDungeons()
    end)
    frame:SetScript("OnHide", function()
        Addon:StopCounting()
    end)
    -- Escape closes it.
    local name = Addon.Global("Dungeons")
    if not tContains(UISpecialFrames, name) then table.insert(UISpecialFrames, name) end
    frame.close:SetScript("OnClick", function()
        Addon:ToggleDungeons()
    end)
    frame.filter = Addon.CreateFilter(frame, L.DUNGEONS_FILTER_DESC, function()
        local settings = Settings()
        settings.all = not settings.all
        offset = 0
        Addon:ShowDungeons()
    end)
    frame.filter:SetWidth(90)
    frame.rows = {}
    CreateHeads(frame)
    frame.style.Window(frame)
    frame.previous:Hide()
    frame.next:Hide()
    frame.minimize:Hide()
    frame.title:SetPoint("LEFT", frame.previous, "LEFT", 4, 0)
    frame.title:SetText(L.DUNGEONS)
    Place(frame)
    return frame
end

---@param count integer|nil
---@return string
local function CountText(count)
    return count and count > 0 and tostring(count) or ""
end

---@param row SpoilsightDungeonRow
---@param dungeon SpoilsightListedDungeon
local function DrawRow(row, dungeon)
    local tally = Addon:GetTally(dungeon.name)
    row.dungeon = dungeon
    row.name:SetText(dungeon.name)
    row.cells.level:SetText(Addon.LevelText(dungeon))
    row.cells.level:SetTextColor(LevelColor(dungeon))
    for _, key in ipairs(countKeys) do
        row.cells[key]:SetText(CountText(tally and tally[key]))
    end
    row:Show()
end

---@param shown integer
---@return string?
local function FooterText(shown)
    if Addon:IsCounting() then return L.COUNTING end
    if #listed == 0 then return L.NO_DUNGEONS_LEVEL end
    return #listed > shown and L.SCROLLED:format(offset + 1, offset + shown, #listed) or nil
end

---Draws the list. Its order stays until everything is counted, so it does not jump about.
function Addon:UpdateDungeons()
    if not window or not window:IsShown() then return end
    if not self:IsCounting() then table.sort(listed, InOrder) end
    offset = math.max(0, math.min(offset, #listed - MAX_ROWS))
    local shown = math.min(#listed, MAX_ROWS)
    for i = 1, shown do
        window.rows[i] = window.rows[i] or CreateRow(window, i)
        DrawRow(window.rows[i], listed[i + offset])
    end
    for i = shown + 1, #window.rows do
        window.rows[i]:Hide()
    end
    window.subtitle:SetText(L.YOUR_LEVEL:format(UnitLevel("player")))
    window.filter:SetText(Settings().all and L.ALL or L.MY_LEVEL)
    for key, head in pairs(window.heads) do
        head:SetAlpha(key == Settings().sort and 1 or 0.6)
    end
    local footer = FooterText(shown)
    window.footer:SetText(footer or "")
    window.footer:SetShown(footer ~= nil)
    window:SetHeight(2 * PADDING + HEADER_HEIGHT + HEADS_HEIGHT + shown * ROW_HEIGHT + (footer and FOOTER_HEIGHT or 0))
end

---Shows the list and counts what is in it.
function Addon:ShowDungeons()
    if not window then
        if #self:GetDungeons() == 0 then
            self:Print(L.NO_DUNGEONS)
            return
        end
        window = CreateWindow()
        self:RegisterEvent("BAG_UPDATE_DELAYED", "OnBagUpdate")
    end
    window:Show()
    ListDungeons()
    self:CountDungeons(listed)
    self:UpdateDungeons()
end

---Shows the list, or closes it.
function Addon:ToggleDungeons()
    if window and window:IsShown() then
        window:Hide()
    else
        self:ShowDungeons()
    end
end

---Counts anew soon, once for all that changes together; nothing while the list is closed.
function Addon:RecountDungeons()
    if isQueued or not window or not window:IsShown() then return end
    isQueued = true
    C_Timer.After(RECOUNT_DELAY, function()
        isQueued = false
        if window and window:IsShown() then self:ShowDungeons() end
    end)
end

---Makes the window anew when it should have another style.
function Addon:RestyleDungeons()
    if not window or window.style == self:GetStyle() then return end
    local isShown = window:IsShown()
    window:Hide()
    window = nil
    if isShown then self:ShowDungeons() end
end

---The button in the options.
---@return table
function Addon:DungeonsOption()
    return {
        type = "execute",
        name = L.DUNGEONS,
        desc = L.HELP_DUNGEONS,
        order = 7,
        func = function()
            self:ShowDungeons()
        end,
    }
end
