local _, ns = ...

-- Drop chances from SourceSeekDB (Forever): Wowhead's numbers for Forever, through its public
-- SourceSeekDB:GetDropChance(itemID, "npc", npcID), with the drops seen and the kills behind them.

---@type Addon
local Addon = ns

Addon:RegisterSource(Addon.sourceKinds.rate, {
    key = "sourceseek",
    name = "SourceSeekDB",
    addon = "SourceSeekDB",
    forever = true,
    priority = 1,
    IsAvailable = function()
        return type(SourceSeekDB) == "table" and type(SourceSeekDB.GetDropChance) == "function"
    end,
    GetChance = function(npcID, itemID)
        return (SourceSeekDB --[[@as SourceSeekLib]]):GetDropChance(itemID, "npc", npcID)
    end,
})
