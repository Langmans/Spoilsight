local _, ns = ...

-- BiS-Tooltip (Forever), through the globals its tooltip reads: per item the specs that want it, with
-- a place per list, "2 / 1" or "- / 4", in the order of Bistooltip_phases. The names are English in
-- every client.

---@type Addon
local Addon = ns

---@type BistooltipEntry[]
local NO_ENTRIES = {}

---The first list an item is on in a slot, and its place there.
---@param ranks string
---@return integer? index of the list
---@return integer? rank
local function FirstList(ranks)
    local index = 0
    for text in ranks:gmatch("[^/]+") do
        index = index + 1
        local rank = tonumber(text)
        if rank then return index, rank end
    end
    return nil
end

Addon:RegisterBisSource({
    key = "bistooltip",
    name = "BiS-Tooltip",
    forever = true,
    minLevel = 55,
    IsUsable = function()
        return Bistooltip_items ~= nil and Bistooltip_phases ~= nil
    end,
    GetPlace = function(itemID, spec, class)
        ---@type integer?, integer?
        local bestIndex, bestRank
        local wanted = spec.english:lower()
        local items = Bistooltip_items --[[@as table<integer, BistooltipEntry[]>]]
        for _, entry in ipairs(items[itemID] or NO_ENTRIES) do
            -- A druid has "Feral DPS" and "Feral Tank".
            if entry.class_name:upper() == class and entry.spec_name:lower():find(wanted, 1, true) == 1 then
                for _, slot in ipairs(entry.slots) do
                    local index, rank = FirstList(slot.ranks)
                    if index and (not bestIndex or index < bestIndex or index == bestIndex and rank < bestRank) then
                        bestIndex, bestRank = index, rank
                    end
                end
            end
        end
        return bestRank, bestIndex and (Bistooltip_phases --[[@as string[] ]])[bestIndex]
    end,
})
