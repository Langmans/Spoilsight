local _, ns = ...

-- What the bosses of this run dropped: seen in the player's own loot window, when an item is rolled
-- for, and in the chat when somebody gets it. None of those says which boss it is from, so an item
-- goes to the last killed boss that has it on its loot table, and anything else is not a drop.

---@type Addon
local Addon = ns

---The last killed boss of the run that has an item on its loot table.
---@param run SpoilsightRun
---@param itemID integer
---@return integer? index its place in the list
local function BossWith(run, itemID)
    for i = #run.kills, 1, -1 do
        local index = run.kills[i]
        local loot = Addon:GetBossLoot(run.dungeon.bosses[index].key)
        for _, item in ipairs(loot and loot.items or {}) do
            if item.itemID == itemID then return index end
        end
    end
    return nil
end

---@param run SpoilsightRun
---@param itemID integer
---@return boolean
local function IsNoted(run, itemID)
    for _, drops in pairs(run.drops) do
        if tContains(drops, itemID) then return true end
    end
    return false
end

---The item ID in a link or a text with one; nil also when the game hides it.
---@param link string?
---@return integer?
function Addon.LinkItem(link)
    if not link or Addon.IsSecret(link) then return nil end
    return tonumber(link:match("|Hitem:(%d+)")) --[[@as integer?]]
end

---Notes the item of a link as a drop.
---@param link string? the link, or a text with one
---@param isNew boolean? a drop of its own, also when a boss before dropped the same item
local function NoteDrop(link, isNew)
    local run, itemID = Addon:GetRun(), Addon.LinkItem(link)
    if not run or run.away or not itemID or not isNew and IsNoted(run, itemID) then return end
    local index = BossWith(run, itemID)
    if not index then return end
    run.drops[index] = run.drops[index] or {}
    if tContains(run.drops[index], itemID) then return end
    table.insert(run.drops[index], itemID)
    Addon:AnnounceDrop(itemID)
    Addon:QueueWindow()
end

local function OnLootOpened()
    for slot = 1, GetNumLootItems() do
        NoteDrop(GetLootSlotLink(slot))
    end
end

---@param _ string the event
---@param rollID integer
local function OnLootRoll(_, rollID)
    NoteDrop(GetLootRollItemLink(rollID), true)
end

---Somebody in the group got an item. For one that was rolled for this can be a boss later.
---@param _ string the event
---@param text string
local function OnLootMessage(_, text)
    NoteDrop(text)
end

function Addon:SetupDrops()
    self:RegisterEvent("LOOT_OPENED", OnLootOpened)
    self:RegisterEvent("START_LOOT_ROLL", OnLootRoll)
    self:RegisterEvent("CHAT_MSG_LOOT", OnLootMessage)
    -- Somebody rolled or won (Core\Rolls.lua).
    local rollEvent = "LOOT_HISTORY_UPDATE_DROP"
    if C_EventUtils.IsEventValid(rollEvent) then self:RegisterEvent(rollEvent, "QueueWindow") end
end
