local _, ns = ...

-- Loot from Exehn's Dungeon Journal (ForeverDungeonJournal, Forever only). It has no API: its
-- namespace ForeverDungeonJournal_NS holds DB[dungeon].bosses = { name, npcID, loot = { {itemID,
-- name, type, quality} } }, plus loot several bosses share through GetBossSharedLoot. Indexed by
-- npcID once; a boss without an npcID cannot be matched and is left out.

---@type Addon
local Addon = ns

---@type table<number, SpoilsightFoundBoss>?
local byNPC

---The journal's namespace, when it is loaded and has its data.
---@return ForeverDungeonJournalNS?
local function Journal()
    local fdj = ForeverDungeonJournal_NS
    return type(fdj) == "table" and type(fdj.DB) == "table" and fdj or nil
end

---The item IDs of a list of loot rows, added to items.
---@param items number[]
---@param rows ForeverDungeonJournalRow[]?
local function AddRows(items, rows)
    if type(rows) ~= "table" then return end
    for _, row in ipairs(rows) do
        ---@type number|string|nil
        local itemID = type(row) == "table" and row[1] or nil
        if type(itemID) == "number" then items[#items + 1] = itemID end
    end
end

---npcID -> boss, built from the whole journal.
---@param fdj ForeverDungeonJournalNS
---@return table<number, SpoilsightFoundBoss>
local function Index(fdj)
    local index = {}
    for dungeonName, dungeon in pairs(fdj.DB) do
        local bosses = type(dungeon) == "table" and dungeon.bosses
        for _, boss in ipairs(type(bosses) == "table" and bosses or {}) do
            if type(boss) == "table" and type(boss.npcID) == "number" then
                local items = {}
                AddRows(items, boss.loot)
                if fdj.GetBossSharedLoot then AddRows(items, fdj.GetBossSharedLoot(dungeonName, boss)) end
                index[boss.npcID] = { name = boss.name, dungeon = dungeonName, items = items }
            end
        end
    end
    return index
end

Addon:RegisterSource(Addon.sourceKinds.loot, {
    key = "fdj",
    name = "Dungeon Journal",
    priority = 1,
    IsAvailable = function()
        return Journal() ~= nil
    end,
    GetBoss = function(npcID)
        byNPC = byNPC or Index(Journal() --[[@as ForeverDungeonJournalNS]])
        return byNPC[npcID]
    end,
})
