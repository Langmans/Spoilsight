local _, ns = ...

-- The loot window: the current boss's items, or the dungeon's bosses, or only its title line. It
-- draws the run (Core\Run.lua) and keeps nothing itself but how far the list is scrolled.

---@type Addon
local Addon = ns
local L = Addon.L

local WIDTH, PADDING = 300, 6
local TITLE_HEIGHT, HEADER_HEIGHT, ROW_HEIGHT, FOOTER_HEIGHT = 22, 38, 30, 18
local FOOTER_LINE = 12 -- what a second line adds
local CHIP_SIZE = 14
local MAX_ROWS, SCROLL_STEP = 10, 3
local REDRAW_DELAY = 0.2 -- seconds to gather the item names that come in together
local MAX_ASKED = 5 -- redraws in a row for an upgrade that is not known yet
local ARMOR, MISCELLANEOUS = 4, 0 -- item class and subclass IDs
local KILLED_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local WINNER_ICON = "|T" .. KILLED_ICON .. ":14|t "
local BUTTONS = "Interface\\Buttons\\"

---How bright a row is, by how its item fits.
---@type table<string, number>
local fitAlpha = { mine = 1, owned = 0.6, other = 0.6, no = 0.35 }
local FADED = 0.3 -- what the boss did not drop, once it is known what it did
local STAR, NO_STAR = "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off"
local DROPPED, WANTED, OWNED = "dropped", "wanted", "owned"
---The order of the list: what dropped this run, what is wanted from the wishlist, then by how it fits,
---with what would be for the player but is already there after what is.
local groups = { DROPPED, WANTED, Addon.fits.mine, OWNED, Addon.fits.other, Addon.fits.no }
local FOR_PLAYER = 4 -- the groups past this one are not for the player

---Where the window grows as its list gets longer; auto is up in the lower half of the screen.
Addon.growModes = { auto = "auto", down = "down", up = "up" }
local growModes = Addon.growModes

local NO_ITEMS = {}

---@type SpoilsightWindow?
local window
local offset = 0 -- the rows scrolled past
local redrawing = false
local askAgain, timesAsked = false, 0 -- an addon does not know yet whether an item is an upgrade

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
    -- A two-hander's type says so itself: "Two-Handed Axes", "Staves".
    if not slot or slot == "" or equipLoc == "INVTYPE_2HWEAPON" then return subtype, icon end
    if classID == ARMOR and subclassID == MISCELLANEOUS then return slot, icon end
    return slot .. ", " .. subtype, icon
end

---The items that last had the arrow, so it stays while the addon thinks again.
---@type table<integer, boolean>
local hadArrow = {}

---Shows the arrow of an upgrade, or has the window ask again when that is not known yet.
---@param arrow Texture
---@param itemID integer
local function DrawArrow(arrow, itemID)
    local isUpgrade = Addon:GetUpgrade(itemID)
    if isUpgrade == nil then
        askAgain = true
    else
        hadArrow[itemID] = isUpgrade
    end
    arrow:SetShown(hadArrow[itemID] == true)
end

---The group of the list an item is in.
---@param itemID integer
---@param drops integer[]? what the boss dropped this run
---@return string
local function GroupOf(itemID, drops)
    if drops and tContains(drops, itemID) then return DROPPED end
    if Addon:IsWanted(itemID) then return WANTED end
    local fit = Addon:GetFit(itemID)
    return fit == Addon.fits.mine and Addon.HasItem(itemID) and OWNED or fit
end

---One of the current boss's items. A drop says who won it, once that is known.
---@param row SpoilsightRow
---@param item SpoilsightLootItem
---@param run SpoilsightRun
local function DrawItem(row, item, run)
    local current = run.current
    local drops = run.drops[current]
    row.item, row.boss = item, nil
    local detail, icon = Describe(item.itemID)
    local name, _, quality = C_Item.GetItemInfo(item.itemID)
    if name then
        row.name:SetText(name)
        local r, g, b = C_Item.GetItemQualityColor(quality)
        row.name:SetTextColor(r, g, b)
    else
        row.name:SetText(L.LOADING)
        row.name:SetTextColor(0.5, 0.5, 0.5)
    end
    row.icon:SetTexture(icon)
    row.slot:Show()
    row.portrait:Hide()
    row.killed:Hide()
    local chance = item.chance and Percent(item.chance) or ""
    row.right:SetText(Addon.IsThin(item.kills) and "|cff808080" .. chance .. "|r" or chance)
    row.open:SetShown(item.opener ~= nil)
    local isWish = Addon:IsWish(item.itemID)
    local isFavourite = not isWish and Addon:GetFavouriteSource(item.itemID) ~= nil
    row.star.icon:SetAtlas((isWish or isFavourite) and STAR or NO_STAR)
    row.star.icon:SetAlpha(isFavourite and 0.5 or 1)
    row.star:Show()
    local group = GroupOf(item.itemID, drops)
    local hasDropped = group == DROPPED
    local quest = Addon:GetQuestUse(item.itemID)
    if quest then
        detail = quest == Addon.questUses.needs and L.QUEST_NEEDS or L.QUEST_STARTS
        row.quest:SetTexture(Addon.questIcons[quest])
    end
    row.quest:SetShown(quest ~= nil)
    row.detail:SetText(hasDropped and Addon:GetWinner(current, item.itemID) or group == OWNED and L.OWNED or detail)
    row.tick:SetShown(hasDropped)
    DrawArrow(row.upgrade, item.itemID)
    row:SetAlpha(hasDropped and 1 or drops and FADED or fitAlpha[group] or 1)
end

---The names of a boss's drops on one line; the window draws again for those still loading.
---@param drops integer[]
---@return string
local function DropNames(drops)
    local names = {}
    for i, itemID in ipairs(drops) do
        names[i] = Addon.ItemName(itemID)
        if names[i] == L.LOADING and window then window.waiting = true end
    end
    return table.concat(names, ", ")
end

---@param row SpoilsightRow
---@param index integer
---@param run SpoilsightRun
local function DrawBoss(row, index, run)
    local boss, drops = run.dungeon.bosses[index], run.drops[index]
    row.item, row.boss = nil, index
    row.name:SetText(boss.name)
    row.name:SetTextColor(1, 0.82, 0)
    row.detail:SetText(drops and DropNames(drops) or boss.rare and L.RARE or "")
    row.slot:Hide()
    row.upgrade:Hide()
    local killed = run.killed[index] == true
    local hasPortrait = Addon.DrawPortrait(row.portrait, boss, killed)
    row.killed:SetShown(killed and not hasPortrait)
    local wanted = #Addon:GetWanted(boss)
    row.right:SetText(wanted > 0 and Addon.WISH_ICON .. " " .. wanted or "")
    row.open:Hide()
    row.star:Hide()
    row:SetAlpha(1)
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

---A boss's drops in full, as its line in the list may cut them off, and what is wanted from it.
---@param row SpoilsightRow
---@param run SpoilsightRun
local function ShowBoss(row, run)
    local index = row.boss
    if not index then return end
    local boss, drops = run.dungeon.bosses[index], run.drops[index] or NO_ITEMS
    local wanted = Addon:GetWanted(boss)
    if #drops == 0 and #wanted == 0 then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(boss.name)
    for _, itemID in ipairs(drops) do
        local winner = Addon:GetWinner(index, itemID)
        GameTooltip:AddLine(Addon.ItemName(itemID) .. (winner and "  " .. winner or ""), 1, 1, 1)
    end
    for _, itemID in ipairs(wanted) do
        GameTooltip:AddLine(Addon.WISH_ICON .. " " .. Addon.ItemName(itemID), 1, 1, 1)
    end
    GameTooltip:Show()
end

---The item's own tooltip, with where its chance comes from and the rolls; or what a boss has.
---@param row SpoilsightRow
local function OnRowEnter(row)
    local item, run = row.item, Addon:GetRun()
    if not run then return end
    if not item then
        ShowBoss(row, run)
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. item.itemID)
    if item.chance then
        local line = Addon:GetSourceName(Addon.sourceKinds.rate, item.rateSource) .. ": " .. Percent(item.chance)
        if item.drops and item.kills then line = line .. " " .. L.OF_KILLS:format(item.drops, item.kills) end
        GameTooltip:AddLine(line, 0.6, 0.8, 1)
    end
    local fit = Addon:GetFit(item.itemID)
    if fit ~= Addon.fits.mine then
        GameTooltip:AddLine(fit == Addon.fits.no and L.FIT_NO or L.FIT_OTHER, 1, 0.5, 0.25, true)
    else
        local specs = Addon:GetSpecNames(item.itemID)
        if specs then GameTooltip:AddLine(L.FOR_SPECS:format(specs), 0.4, 0.9, 0.4) end
    end
    local isUpgrade, says = Addon:GetUpgrade(item.itemID)
    if isUpgrade then
        local specs = Addon:GetUpgradeSpecs(item.itemID)
        GameTooltip:AddLine(specs and L.UPGRADE_FOR:format(says, specs) or L.UPGRADE:format(says), 0.1, 1, 0.1)
    end
    local others = Addon:GetGroupIcons(item.itemID)
    if others then GameTooltip:AddLine(L.FOR_GROUP:format(others), 1, 1, 1) end
    for _, roll in ipairs(Addon:GetRolls(run.current, item.itemID)) do
        local name, what = Addon.DescribeRoll(roll)
        GameTooltip:AddDoubleLine(roll.isWinner and WINNER_ICON .. name or name, what, 1, 1, 1, 1, 1, 1)
    end
    GameTooltip:Show()
end

---A one-line tooltip on a button, with what it does below.
---@param button Frame
---@param title string
---@param line string?
local function ShowHint(button, title, line)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    if line then GameTooltip:AddLine(line, 1, 1, 1) end
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end

---@param button SpoilsightOpenButton
local function OnOpenEnter(button)
    ShowHint(button, L.OPEN_ITEM)
end

---@param button SpoilsightOpenButton
local function OnOpenClick(button)
    local item = button.row.item
    if item then Addon:OpenItem(item) end
end

---@param button SpoilsightStarButton
local function OnStarEnter(button)
    local item = button.row.item
    local source = item and Addon:GetFavouriteSource(item.itemID)
    ShowHint(button, L.WISHLIST, (source and L.FAVOURITE_IN:format(source) .. "\n" or "") .. L.WISH_DESC)
end

---@param button SpoilsightStarButton
local function OnStarClick(button)
    local item, run = button.row.item, Addon:GetRun()
    if not item or not run then return end
    local boss = run.dungeon.bosses[run.current]
    local loot = Addon:GetBossLoot(boss.key)
    Addon:ToggleWish(item.itemID, boss.name, loot and loot.dungeon or run.dungeon.name)
end

---@param frame SpoilsightWindow
---@param index integer
---@return SpoilsightRow
local function CreateRow(frame, index)
    local row = CreateFrame("Button", nil, frame) --[[@as SpoilsightRow]]
    row:SetHeight(ROW_HEIGHT)
    local top = -(PADDING + HEADER_HEIGHT + (index - 1) * ROW_HEIGHT)
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, top)
    row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PADDING, top)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row.slot = CreateFrame("Frame", nil, row)
    row.slot:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
    row.slot:SetPoint("LEFT", 2, 0)
    row.icon = row.slot:CreateTexture(nil, "ARTWORK")
    row.icon:SetAllPoints()
    row.tick = row.slot:CreateTexture(nil, "OVERLAY", nil, 7)
    row.tick:SetSize(16, 16)
    row.tick:SetPoint("BOTTOMRIGHT", 4, -3)
    row.tick:SetTexture(KILLED_ICON)
    row.upgrade = row.slot:CreateTexture(nil, "OVERLAY", nil, 7)
    row.upgrade:SetSize(12, 14)
    row.upgrade:SetPoint("TOPLEFT", -3, 3)
    row.upgrade:SetAtlas("bags-greenarrow")
    row.quest = row.slot:CreateTexture(nil, "OVERLAY", nil, 7)
    row.quest:SetSize(14, 14)
    row.quest:SetPoint("BOTTOMLEFT", -4, -2)
    row.killed = row:CreateTexture(nil, "ARTWORK")
    row.killed:SetAllPoints(row.slot)
    row.killed:SetTexture(KILLED_ICON)
    row.portrait = Addon.CreatePortrait("Frame", row)
    row.portrait:SetAllPoints(row.slot)

    row.open = CreateFrame("Button", nil, row) --[[@as SpoilsightOpenButton]]
    row.open.row = row
    row.open:SetSize(16, 16)
    row.open:SetPoint("RIGHT", -2, 0)
    row.open:SetNormalTexture("Interface\\Icons\\INV_Misc_Book_09")
    row.open:SetScript("OnClick", OnOpenClick)
    row.open:SetScript("OnEnter", OnOpenEnter)
    row.open:SetScript("OnLeave", HideTooltip)

    row.star = CreateFrame("Button", nil, row) --[[@as SpoilsightStarButton]]
    row.star.row = row
    row.star:SetSize(16, 16)
    row.star:SetPoint("RIGHT", row.open, "LEFT", -3, 0)
    row.star.icon = row.star:CreateTexture(nil, "ARTWORK")
    row.star.icon:SetAllPoints()
    row.star:SetScript("OnClick", OnStarClick)
    row.star:SetScript("OnEnter", OnStarEnter)
    row.star:SetScript("OnLeave", HideTooltip)

    row.right = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", row.star, "LEFT", -4, 0)
    row.right:SetJustifyH("RIGHT")

    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("TOPLEFT", row.slot, "TOPRIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.right, "LEFT", -4, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.detail = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.detail:SetPoint("BOTTOMLEFT", row.slot, "BOTTOMRIGHT", 6, 0)
    row.detail:SetPoint("RIGHT", row.right, "LEFT", -4, 0)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)

    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", HideTooltip)
    frame.style.Row(row)
    frame.style.Portrait(row.portrait, false)
    return row
end

---Puts the window where the player left it, at first on the left of the screen.
function Addon:PlaceWindow()
    if not window then return end
    local position = self.db.profile.position
    window:ClearAllPoints()
    if position.left and position.bottom then
        window:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", position.left, position.bottom)
    elseif position.left and position.top then
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", position.left, position.top)
    else
        window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 320, -160)
    end
end

---Saves where the window is now, by the edge that stays put: the bottom one when it grows up.
---@param frame SpoilsightWindow
local function SavePlace(frame)
    local position, mode = Addon.db.profile.position, Addon.db.profile.grow
    local top, bottom = frame:GetTop(), frame:GetBottom()
    local up = mode == growModes.up or mode == growModes.auto and top + bottom < UIParent:GetHeight()
    position.left, position.grow = frame:GetLeft(), mode
    position.top, position.bottom = not up and top or nil, up and bottom or nil
    Addon:PlaceWindow()
end

---@return table
function Addon:GrowOption()
    return {
        type = "select",
        name = L.GROW,
        desc = L.GROW_DESC,
        order = 5,
        width = 1.5,
        values = {
            [growModes.auto] = L.GROW_AUTO,
            [growModes.down] = L.GROW_DOWN,
            [growModes.up] = L.GROW_UP,
        },
        sorting = { growModes.auto, growModes.down, growModes.up },
        get = function()
            return self.db.profile.grow
        end,
        ---@param _ table AceConfig's info
        ---@param value string
        set = function(_, value)
            local profile = self.db.profile
            profile.grow = value
            self:UpdateWindow()
        end,
    }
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
        run.minimized, run.deciding = false, false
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
        SavePlace(frame)
    end)
end

---The button that switches between everything and what is for the player.
---@param frame SpoilsightWindow
---@return SpoilsightFilterButton
local function CreateFilter(frame)
    local filter = CreateFrame("Button", nil, frame) --[[@as SpoilsightFilterButton]]
    filter:SetSize(46, 16)
    filter:SetPoint("TOPRIGHT", -PADDING - 4, -PADDING - TITLE_HEIGHT + 1)
    filter:SetNormalFontObject("GameFontHighlightSmall")
    filter:SetHighlightFontObject("GameFontNormalSmall")
    filter:SetScript("OnClick", function()
        local profile = Addon.db.profile
        profile.onlyMine = not profile.onlyMine
        offset = 0
        Addon:UpdateWindow()
    end)
    filter:SetScript("OnEnter", function()
        ShowHint(filter, L.FILTER_DESC)
    end)
    filter:SetScript("OnLeave", HideTooltip)
    return filter
end

---A spec's button, left of the filter; the first spec ends up leftmost.
---@param frame SpoilsightWindow
---@param place integer counted from the filter
---@param spec SpoilsightSpec
---@return SpoilsightSpecButton
local function CreateChip(frame, place, spec)
    local chip = CreateFrame("Button", nil, frame) --[[@as SpoilsightSpecButton]]
    chip.spec = spec
    chip:SetSize(CHIP_SIZE, CHIP_SIZE)
    chip:SetPoint("RIGHT", frame.filter, "LEFT", -4 - (place - 1) * (CHIP_SIZE + 3), 0)
    chip:SetNormalTexture(spec.icon)
    chip:SetScript("OnClick", function()
        Addon:SetSpecOn(spec.id, not Addon:IsSpecOn(spec))
    end)
    chip:SetScript("OnEnter", function()
        ShowHint(chip, spec.name, L.SPEC_DESC)
    end)
    chip:SetScript("OnLeave", HideTooltip)
    frame.style.Chip(chip)
    return chip
end

---Draws the filter and the spec buttons, which only go with a list of loot.
---@param frame SpoilsightWindow
---@param shown boolean
local function DrawFilter(frame, shown)
    frame.filter:SetShown(shown)
    frame.filter:SetText(Addon.db.profile.onlyMine and L.FOR_ME or L.ALL)
    local specs = Addon:GetSpecs()
    -- A long dungeon name ends before the first spec.
    frame.subtitle:SetPoint("RIGHT", frame.filter, "LEFT", -4 - #specs * (CHIP_SIZE + 3), 0)
    for i, spec in ipairs(specs) do
        local chip = frame.chips[i] or CreateChip(frame, #specs - i + 1, spec)
        frame.chips[i] = chip
        chip:SetAlpha(Addon:IsSpecOn(spec) and 1 or 0.3)
        chip:SetShown(shown)
    end
end

---@return SpoilsightWindow
local function CreateWindow()
    local frame = CreateFrame("Frame", Addon.Global("Window"), UIParent, "BackdropTemplate") --[[@as SpoilsightWindow]]
    frame.style = Addon:GetStyle()
    frame:SetWidth(WIDTH)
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
        run.minimized, run.listing, run.deciding = not run.minimized, false, false
        Addon:UpdateWindow()
    end) --[[@as SpoilsightMinimizeButton]]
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
    frame.titleButton = CreateFrame("Button", nil, frame) --[[@as Button]]
    frame.titleButton:SetAllPoints(frame.title)
    frame.portrait = Addon.CreatePortrait("Button", frame)
    for _, button in ipairs({ frame.titleButton, frame.portrait }) do
        button:SetScript("OnClick", function()
            local run = Addon:GetRun()
            if run then OnTitleClick(run) end
        end)
        Draggable(frame, button)
    end

    frame.footer = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.footer:SetPoint("BOTTOM", 0, PADDING)
    frame.rows = {}
    frame.chips = {}
    frame.filter = CreateFilter(frame)
    frame.style.Window(frame)
    frame.style.Portrait(frame.portrait, true)
    return frame
end

---The items the list shows, in the order of `groups`; what is not for the player may be left out.
---@type SpoilsightLootItem[]
local listed = {}

---Fills `listed` from a boss's items, and notes whether the game still loads one.
---@param frame SpoilsightWindow
---@param items SpoilsightLootItem[]
---@param drops integer[]? what the boss dropped this run
---@return integer mine how many are for the player, of those the game has loaded
local function ListItems(frame, items, drops)
    wipe(listed)
    local mine = 0
    for _, item in ipairs(items) do
        local isForPlayer, isKnown = Addon:IsForPlayer(item.itemID)
        if not isKnown then frame.waiting = true end
        if isForPlayer and isKnown then mine = mine + 1 end
    end
    for i, group in ipairs(groups) do
        if i <= FOR_PLAYER or not Addon.db.profile.onlyMine then
            for _, item in ipairs(items) do
                if group == GroupOf(item.itemID, drops) then listed[#listed + 1] = item end
            end
        end
    end
    return mine
end

---What the bosses still alive have for the player; nil when no loot is known at all.
---@param frame SpoilsightWindow
---@param run SpoilsightRun
---@return string?
local function ToComeText(frame, run)
    local items, bosses, isKnown = Addon:CountToCome(run)
    if not isKnown then frame.waiting = true end
    if not items then return nil end
    return items > 0 and L.TO_COME:format(items, bosses) or L.NONE_TO_COME
end

---What the footer says: where a long list is, what is still to come, or why the list is empty.
---@param frame SpoilsightWindow
---@param run SpoilsightRun
---@param total integer the boss's items, for the player or not
---@param count integer
---@param shown integer
---@return string?
local function FooterText(frame, run, total, count, shown)
    if run.minimized then return nil end
    local scrolled = count > shown and L.SCROLLED:format(offset + 1, offset + shown, count) or nil
    if run.listing then
        local toCome = ToComeText(frame, run)
        return scrolled and toCome and scrolled .. "\n" .. toCome or scrolled or toCome
    end
    if scrolled then return scrolled end
    if count > 0 then return nil end
    return total > 0 and L.NOTHING_FOR_YOU:format(total) or L.NO_LOOT
end

---Draws the rows the list is scrolled to, and the footer with where that is.
---@param frame SpoilsightWindow
---@param run SpoilsightRun
---@param total integer the boss's items, for the player or not
---@return integer height of the rows and the footer
local function DrawRows(frame, run, total)
    local count = run.minimized and 0 or run.listing and #run.dungeon.bosses or #listed
    offset = math.max(0, math.min(offset, count - MAX_ROWS))
    local shown = math.min(count, MAX_ROWS)
    for i = 1, shown do
        local row = frame.rows[i] or CreateRow(frame, i)
        frame.rows[i] = row
        local index = i + offset
        if run.listing then
            DrawBoss(row, index, run)
        else
            -- An item that breaks something costs its own row only.
            local ok, problem = pcall(DrawItem, row, listed[index], run)
            if not ok then Addon.Log("window", "item " .. listed[index].itemID, tostring(problem)) end
        end
        row:Show()
    end
    for i = shown + 1, #frame.rows do
        frame.rows[i]:Hide()
    end
    local footer = FooterText(frame, run, total, count, shown)
    frame.footer:SetText(footer or "")
    frame.footer:SetShown(footer ~= nil)
    local footerHeight = footer and FOOTER_HEIGHT + (footer:find("\n") and FOOTER_LINE or 0) or 0
    return shown * ROW_HEIGHT + footerHeight
end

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
        self:RegisterEvent("BAG_UPDATE_DELAYED", "QueueWindow")
    end
    local frame = window --[[@as SpoilsightWindow]]
    local dungeon, boss = run.dungeon, run.dungeon.bosses[run.current]
    local list = run.listing and dungeon.name or boss.name
    if list ~= drawn then
        drawn, offset, timesAsked = list, 0, 0
    end
    askAgain = false
    local loot = not run.listing and self:GetBossLoot(boss.key) or nil
    local items = loot and loot.items or NO_ITEMS
    frame.waiting = false
    local mine = ListItems(frame, items, run.drops[run.current])
    local isWanted = #self:GetWanted(boss) > 0
    if run.deciding then
        run.minimized = mine == 0 and not isWanted
        -- One line while the game still loads an item, which may be for the player.
        run.deciding = run.minimized and frame.waiting
    end
    local title = run.minimized and mine > 0 and L.FOR_YOU:format(list, mine) or list
    if run.minimized and isWanted then title = Addon.WISH_ICON .. " " .. title end
    frame.title:SetText(title)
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
    frame.style.Minimize(frame.minimize, run.minimized)
    DrawFilter(frame, loot ~= nil and not run.minimized)
    local rowsHeight = DrawRows(frame, run, #items)
    local header = 2 * PADDING + (run.minimized and TITLE_HEIGHT or HEADER_HEIGHT)
    frame:SetHeight(header + rowsHeight)
    if run.listing then
        frame.portrait:Hide()
    else
        Addon.DrawPortrait(frame.portrait, boss, run.killed[run.current] == true)
    end
    local outside = frame.style.PlacePortrait(frame.portrait, header, run.minimized)
    -- The portrait stays on the screen too.
    frame:SetClampRectInsets(frame.portrait:IsShown() and -outside or 0, 0, 0, 0)
    frame:Show()
    -- A place saved for another way to grow; the first place, never dragged, is for Automatic.
    local position, mode = self.db.profile.position, self.db.profile.grow
    if position.grow ~= mode and (position.left or mode ~= growModes.auto) then SavePlace(frame) end
    timesAsked = askAgain and timesAsked + 1 or 0
    if askAgain and timesAsked <= MAX_ASKED then self:QueueWindow() end
end

---Makes the window anew when it should have another style.
function Addon:RestyleWindow()
    if not window or window.style == self:GetStyle() then return end
    window:Hide()
    window = nil
    self:UpdateWindow()
end

---Draws the window again soon, once for all that changes together.
function Addon:QueueWindow()
    if redrawing or not window then return end
    redrawing = true
    C_Timer.After(REDRAW_DELAY, function()
        redrawing = false
        self:UpdateWindow()
    end)
end

---The game has an item's data now.
---@param _ string the event
---@param _itemID number
---@param success boolean?
function Addon:OnItemInfo(_, _itemID, success)
    if success and window and window.waiting then self:QueueWindow() end
end
