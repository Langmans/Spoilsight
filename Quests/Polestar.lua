local _, ns = ...

-- Polestar (Forever), through its API for other addons: whether a quest in the log, or one further
-- on in the guide the player follows, still asks for an item. Which quest an item starts is not in it.

---@type Addon
local Addon = ns

Addon:RegisterQuestSource({
    key = "polestar",
    name = "Polestar",
    forever = true,
    IsUsable = function()
        return Polestar ~= nil and Polestar.API ~= nil and Polestar.API.IsItemNeeded ~= nil
    end,
    IsNeeded = function(itemID)
        return (Polestar --[[@as PolestarAddon]]).API.IsItemNeeded(itemID)
    end,
})
