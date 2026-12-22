local _, ns = ...

-- Who rolled what for a drop of this run, from the loot history the game keeps per encounter. Only
-- Forever has it in this form; without it there are simply no rolls.

---@type Addon
local Addon = ns

---Enum.EncounterLootDropRollState, with the icon each has in the game's own loot history.
local NEED, NEED_OFFSPEC, TRANSMOG, GREED, NO_ROLL, PASS = 0, 1, 2, 3, 4, 5
---@type table<integer, string>
local icons = {
    [NEED] = "|A:lootroll-icon-need:14:14|a",
    [NEED_OFFSPEC] = "|A:lootroll-icon-need:14:14|a",
    [TRANSMOG] = "|A:lootroll-icon-transmog:14:14|a",
    [GREED] = "|A:lootroll-icon-greed:14:14|a",
    [NO_ROLL] = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t",
    [PASS] = "|A:lootroll-icon-pass:14:14|a",
}

---Whether the game hides a part of a roll.
---@param roll EncounterLootDropRollInfo
---@return boolean
local function IsHidden(roll)
    local IsSecret = Addon.IsSecret
    return IsSecret(roll.playerName) or IsSecret(roll.playerClass) or IsSecret(roll.state) or IsSecret(roll.roll)
end
Addon.IsRollHidden = IsHidden

---The rolls for a drop, best first; of both when a boss dropped the item twice. Who has not chosen
---is only in it until the item has gone to somebody.
---@param run SpoilsightRun
---@param index integer the boss's place in the run's list
---@param itemID integer
---@return EncounterLootDropRollInfo[]
function Addon.GetRolls(run, index, itemID)
    local rolls = {}
    local encounterID = run.encounters[index]
    ---@type (fun(encounterID: integer): EncounterLootDropInfo[]?)?
    ---@diagnostic disable-next-line: wrong-flavor-api
    local GetDrops = C_LootHistory and C_LootHistory.GetSortedDropsForEncounter
    if not encounterID or not GetDrops then return rolls end
    for _, drop in ipairs(GetDrops(encounterID) or {}) do
        if Addon.LinkItem(drop.itemHyperlink) == itemID then
            local isDecided = drop.winner ~= nil or drop.allPassed == true
            for _, roll in ipairs(drop.rollInfos) do
                if not IsHidden(roll) and not (isDecided and roll.state == NO_ROLL) then rolls[#rolls + 1] = roll end
            end
        end
    end
    return rolls
end

---@param roll EncounterLootDropRollInfo
---@return string name in the class's colour
---@return string what the icon of the choice, with the number rolled
function Addon.DescribeRoll(roll)
    ---@type { colorStr: string }?
    local color = RAID_CLASS_COLORS[roll.playerClass]
    local name = color and "|c" .. color.colorStr .. roll.playerName .. "|r" or roll.playerName
    local icon = icons[roll.state] or ""
    return name, roll.roll and icon .. " " .. roll.roll or icon
end

---Who won a drop, with the icon and the number; nil while that is not known.
---@param run SpoilsightRun
---@param index integer the boss's place in the run's list
---@param itemID integer
---@return string?
function Addon.GetWinner(run, index, itemID)
    for _, roll in ipairs(Addon.GetRolls(run, index, itemID)) do
        if roll.isWinner then return ("%s %s"):format(Addon.DescribeRoll(roll)) end
    end
    return nil
end
