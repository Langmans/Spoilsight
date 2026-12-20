local _, ns = ...

-- Drop chances from Forever Drop Tables Data (Forever): counts that players send in, rebuilt daily.
-- Its public DropTablesData.GetChance(npcID, itemID) gives the chance in percent and the looted
-- corpses it rests on, also for an item that none of them had.

---@type Addon
local Addon = ns

Addon:RegisterSource(Addon.sourceKinds.rate, {
    key = "droptables",
    name = "Forever Drop Tables",
    addon = "DropTables_Data",
    forever = true,
    priority = 2,
    IsUsable = function()
        return type(DropTablesData) == "table" and type(DropTablesData.GetChance) == "function"
    end,
    GetChance = function(npcID, itemID)
        local chance, corpses = (DropTablesData --[[@as DropTablesLib]]).GetChance(npcID, itemID)
        if not chance or chance == 0 then return nil end
        return chance, nil, corpses
    end,
})
