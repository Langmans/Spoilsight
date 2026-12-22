local _, ns = ...

-- A line beside the roll window that says what the item is to the player, and one below it with what
-- it sells for. It only reads: rolling stays up to the player. docs\06-windows-and-styles.md says where
-- the lines go and why.

---@type Addon
local Addon = ns
local L = Addon.L

-- Events of its own: the addon object's handler for a roll is in Core\Drops.lua.
local events = LibStub("AceEvent-3.0"):Embed({}) --[[@as AceEvent-3.0]]

local GAP = 8 -- between the line and the window
local UPGRADE_ICON = Addon.UPGRADE_ICON

---The roll windows there can be, and the side that is free: on the game's own Pawn has a panel on the
---right, the bars of ElvUI and EllesmereUI have their icon on the left.
---@type SpoilsightRollWindow[]
local windows = {
    { name = "GroupLootFrame", side = "LEFT", pawn = "PawnUI_LootUpgradeAdvisor", hasCounts = false },
    { name = "ElvUI_LootRollFrame", side = "RIGHT", hasCounts = true },
    { name = "EllesmereUILootRolls", side = "RIGHT", hasCounts = true, isList = true },
}

---@type table<Frame, SpoilsightRollLabel>
local labels = {}
---When the last roll started or ended.
local changedAt = 0
---Whether the line of a window could not be made yet: the game still loads the item, or an addon thinks.
local isWaiting = false

---What to say of a roll, the most important thing first, with its colour.
---@param link string
---@param itemID integer
---@param hasPanel boolean Pawn says on this window that it is an upgrade
---@return string text
---@return number r
---@return number g
---@return number b
local function Describe(link, itemID, hasPanel)
    local isPersonal, isUpgrade = Addon.IsPersonal(itemID), false
    if isPersonal then
        local answer = Addon:GetUpgrade(itemID, link)
        if answer == nil then isWaiting = true end
        isUpgrade = answer == true and not hasPanel
    end
    if Addon:IsWanted(itemID) then
        return Addon.WISH_ICON .. " " .. (isUpgrade and UPGRADE_ICON .. " " or "") .. L.ROLL_WISH, 1, 0.82, 0
    end
    local quest, questText = Addon:GetQuestUse(itemID)
    if Addon.IsIdleUse(quest) then return questText or "", 0.6, 0.6, 0.6 end
    if quest then return ("|T%s:14|t %s"):format(Addon.questIcons[quest], questText or ""), 1, 0.82, 0 end
    if not isPersonal then return "", 1, 1, 1 end
    local fit, isKnown = Addon:GetFit(itemID, link)
    if not isKnown then
        isWaiting = true
        return "", 1, 1, 1
    end
    if isUpgrade then
        local specs = Addon:GetUpgradeSpecs(itemID, link) or Addon:GetSpecNames(itemID, link)
        return UPGRADE_ICON .. " " .. (specs and L.ROLL_UPGRADE_FOR:format(specs) or L.ROLL_UPGRADE), 0.1, 1, 0.1
    end
    if fit == Addon.fits.no then return L.ROLL_NO, 1, 0.3, 0.3 end
    if Addon.HasItem(itemID, link) then return L.OWNED, 0.6, 0.6, 0.6 end
    if fit == Addon.fits.other then return L.ROLL_OTHER, 1, 0.5, 0.25 end
    local specs = Addon:GetSpecNames(itemID, link)
    return specs and L.FOR_SPECS:format(specs) or L.ROLL_MINE, 0.4, 0.9, 0.4
end

---Looks at the windows again, for a new roll.
local function Restart()
    changedAt = GetTime()
    Addon:QueueRolls(0)
end

---@param frame SpoilsightRollFrame
---@param side "LEFT"|"RIGHT"
---@return SpoilsightRollLabel
local function CreateLabel(frame, side)
    local label = CreateFrame("Frame", nil, frame) --[[@as SpoilsightRollLabel]]
    label:SetSize(1, 1)
    local inner = side == "LEFT" and "RIGHT" or "LEFT"
    label.rollText = label:CreateFontString(nil, "OVERLAY", "GameFontNormalOutline")
    label.rollText:SetPoint(inner)
    label.valueText = label:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label.valueText:SetPoint("TOP" .. inner, label, inner, 0, -GAP)
    label.valueText:SetTextColor(0.75, 0.75, 0.75)
    -- It shows with the window, also for a roll that had to wait for a free one.
    label:SetScript("OnShow", Restart)
    return label
end

---Empties the lines of a window; nothing for one that has none yet.
---@param frame Frame
local function Clear(frame)
    local label = labels[frame]
    if not label then return end
    label.rollText:SetText("")
    label.valueText:SetText("")
end

---What the item of a roll sells for, all of the stack.
---@param rollID integer
---@param link string
---@return string
local function ValueText(rollID, link)
    if not Addon.db.profile.rollValue then return "" end
    local _, _, count = GetLootRollItemInfo(rollID)
    if not count or Addon.IsSecret(count) then count = 1 end
    local text, isKnown = Addon:GetValueText(link, count)
    if not isKnown then isWaiting = true end
    return text or ""
end

---Draws the lines of a window with a roll.
---@param frame SpoilsightRollFrame
---@param rollID integer
---@param link string?
---@param side "LEFT"|"RIGHT"
---@param offset number the room the portraits take
---@param hasPanel boolean
function Addon:DrawRoll(frame, rollID, link, side, offset, hasPanel)
    local label = labels[frame] or CreateLabel(frame, side)
    labels[frame] = label
    local x = GAP + offset
    label:SetPoint(side == "LEFT" and "RIGHT" or "LEFT", frame, side, side == "LEFT" and -x or x, 0)
    local itemID = Addon.LinkItem(link)
    if not link or not itemID then
        isWaiting = true
        Clear(frame)
        return
    end
    local text, r, g, b = Describe(link, itemID, hasPanel)
    if text ~= "" then
        local bis, others = Addon:BisLabel(itemID, text), Addon:GetGroupIcons(itemID, link)
        text = (others and ("%s (%s)"):format(text, others) or text) .. bis
    end
    label.rollText:SetText(text)
    label.rollText:SetTextColor(r, g, b)
    label.valueText:SetText(ValueText(rollID, link))
end

---One of the windows of a kind: by its number, or for EllesmereUI's list the row at that place.
---@param window SpoilsightRollWindow
---@param index integer
---@return SpoilsightRollFrame?
local function GetWindow(window, index)
    if not window.isList then
        return _G[window.name .. index] --[[@as SpoilsightRollFrame?]]
    end
    local list = _G[window.name] --[[@as Frame?]]
    if not list then return nil end
    local row = select(index, list:GetChildren()) --[[@as SpoilsightRollFrame?]]
    return row
end

---The roll in a window. A row of EllesmereUI's stays once the player has chosen: then there is only
---the link, for the portraits.
---@param frame SpoilsightRollFrame
---@return integer? rollID
---@return string? link
local function RollIn(frame)
    if not frame:IsShown() then return nil end
    local data = frame.data
    if data then return not data.closed and data.rollID or nil, data.link end
    local rollID = frame.rollID
    return rollID, rollID and GetLootRollItemLink(rollID)
end

---Draws what stands beside one window: the portraits, and the lines beyond them. What breaks in one
---of the two is logged and leaves that one out.
---@param window SpoilsightRollWindow
---@param index integer
---@param frame SpoilsightRollFrame
local function DrawWindow(window, index, frame)
    local rollID, link = RollIn(frame)
    local side, name = window.side, window.name .. index
    local roll = link and Addon.FindGroupRoll(rollID, link)
    local ok, result = pcall(Addon.DrawRollFaces, frame, side, window.hasCounts, roll)
    if not ok then
        Addon.Log("rolls", name, tostring(result))
        Addon.HideRollFaces(frame)
    end
    if not rollID or not Addon.db.profile.rollHelp then
        Clear(frame)
        return
    end
    local offset = ok and result --[[@as number]] or 0
    local panel = window.pawn and _G[window.pawn .. index] --[[@as Frame?]]
    local hasPanel = panel ~= nil and panel:IsShown()
    local isDrawn, problem = pcall(Addon.DrawRoll, Addon, frame, rollID, link, side, offset, hasPanel)
    if not isDrawn then
        Addon.Log("rolls", name, tostring(problem))
        Clear(frame)
    end
end

---Draws what stands beside every roll window, and again soon when a line could not be made yet.
function Addon:DrawRolls()
    isWaiting = false
    for _, window in ipairs(windows) do
        local index = 1
        local frame = GetWindow(window, index)
        while frame do
            DrawWindow(window, index, frame)
            index = index + 1
            frame = GetWindow(window, index)
        end
    end
    if isWaiting and GetTime() - changedAt < Addon.PATIENCE then self:QueueRolls(self:GetUpgradeWait()) end
end

---The number of the last draw that was queued: only that one is done, so a new roll need not wait.
local lastQueued = 0

---Draws the lines after a delay; with 0 once the windows themselves are filled.
---@param delay number in seconds
function Addon:QueueRolls(delay)
    lastQueued = lastQueued + 1
    local number = lastQueued
    C_Timer.After(delay, function()
        if number == lastQueued then self:DrawRolls() end
    end)
end

function Addon:SetupRollHelp()
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD",
        "START_LOOT_ROLL",
        "CANCEL_LOOT_ROLL",
        "CANCEL_ALL_LOOT_ROLLS",
    }) do
        if C_EventUtils.IsEventValid(event) then events:RegisterEvent(event, Restart) end
    end
end

local function Redraw()
    Addon:DrawRolls()
end

---@return table
function Addon:RollHelpOption()
    local option = { type = "toggle", name = L.ROLL_HELP, desc = L.ROLL_HELP_DESC, order = 6 }
    return Addon.SettingOption("rollHelp", option, Redraw)
end

---@return boolean
local function HasNoValue()
    return not Addon.db.profile.rollHelp or not Addon.db.profile.rollValue
end

---@return table
function Addon:RollValueOption()
    local option = { type = "toggle", name = L.ROLL_VALUE, desc = L.ROLL_VALUE_DESC, order = 7 }
    option.disabled = function()
        return not Addon.db.profile.rollHelp
    end
    return Addon.SettingOption("rollValue", option, Redraw)
end

---@return table
function Addon:RollDisenchantOption()
    local option = { type = "toggle", name = L.ROLL_DISENCHANT, desc = L.ROLL_DISENCHANT_DESC, order = 8 }
    option.disabled = HasNoValue
    return Addon.SettingOption("rollDisenchant", option, Redraw)
end

---@return table
function Addon:RollPricesOption()
    local option = self:PriceOption(9, Redraw)
    option.disabled = HasNoValue
    return option
end
