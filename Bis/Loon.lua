local _, ns = ...

-- Loon Best In Slot (Forever), through its global. Its lists have no places, only "BIS" and "Alt",
-- or what the player wrote on a list of their own; like Loon, anything with "bis" in it is the best.
-- Its keys are the spec's name and the class's, in the client's language.

---@type Addon
local Addon = ns
local L = Addon.L

---Loon's names for a spec that it splits up.
---@type table<string, string[]>
local splitSpecs = { Feral = { "Cat", "Bear" } }

---@param loon LoonBestInSlot
---@param itemID integer
---@param spec string
---@param class string
---@return string? place
---@return string? list
local function Find(loon, itemID, spec, class)
    local entries = loon.ItemsByIdAndSpec[itemID]
    local entry = entries and entries[loon.L[spec] .. loon.L[class]]
    if not entry then return nil end
    return entry.Bis:lower():find("bis", 1, true) and L.BIS or L.BIS_ALT, entry.Bis
end

Addon:RegisterBisSource({
    key = "loon",
    name = "Loon Best In Slot",
    forever = true,
    minLevel = 55,
    IsUsable = function()
        return LBIS ~= nil and LBIS.ItemsByIdAndSpec ~= nil
    end,
    GetPlace = function(itemID, spec, class)
        local loon = LBIS --[[@as LoonBestInSlot]]
        local className = class:sub(1, 1) .. class:sub(2):lower()
        local split = splitSpecs[spec.english]
        if not split then return Find(loon, itemID, spec.english, className) end
        ---@type string?, string?
        local place, list
        for _, name in ipairs(split) do
            local found, foundList = Find(loon, itemID, name, className)
            if found and place ~= L.BIS then
                place, list = found, foundList
            end
        end
        return place, list
    end,
})
