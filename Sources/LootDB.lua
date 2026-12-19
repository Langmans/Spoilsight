local _, ns = ...

-- Drop chances from LootDBLua (Forever), measured on Forever by several community projects and the
-- player's own loot windows. Its public LootDBLua.GetMobDrops(npcID) gives the mob's drops, best
-- first, each with the chance in percent, the drops seen and the kills they rest on.

---@type Addon
local Addon = ns

Addon:RegisterSource(Addon.sourceKinds.rate, {
    key = "lootdb",
    name = "LootDBLua",
    addon = "LootDBLua",
    forever = true,
    priority = 2, -- its chances for bosses rest on fewer than 20 kills
    IsAvailable = function()
        return type(LootDBLua) == "table" and type(LootDBLua.GetMobDrops) == "function"
    end,
    GetChance = function(npcID, itemID)
        ---@type LootDBLuaDrop[]
        local drops = (LootDBLua --[[@as LootDBLuaLib]]).GetMobDrops(npcID) or {}
        for _, row in ipairs(drops) do
            if row.itemID == itemID then return row.chancePercent, row.drops, row.trials end
        end
        return nil
    end,
})
