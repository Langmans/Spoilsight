local _, ns = ...

-- ForeverMyBIS (Forever), through its global, which is its own table and no promised API. It has a
-- list for every level from 10, and at 60 one before raids and one with them. A list is a table of
-- slots, made anew for each question, so its places are kept here by item.

---@type Addon
local Addon = ns
local L = Addon.L

local RAID = "raid"

---Spec ID -> the places on its lists.
---@type table<integer, SpoilsightBisPlaces>
local kept = {}

---Keeps an item's best place on the first list it is on.
---@param places SpoilsightBisPlaces
---@param itemID integer
---@param rank integer
---@param list string
local function Keep(places, itemID, rank, list)
    local known = places.ranks[itemID]
    if known and (places.lists[itemID] ~= list or known <= rank) then return end
    places.ranks[itemID], places.lists[itemID] = rank, list
end

---Reads one of a spec's lists. The pick of a slot is the first, wherever its score puts it.
---@param fmb ForeverMyBis
---@param places SpoilsightBisPlaces
---@param specID string
---@param level integer|string
---@param list string
local function ReadList(fmb, places, specID, level, list)
    if not fmb.loadouts[specID] then return end
    local loadout = fmb.Loadout(specID, fmb.state.faction, level)
    for _, slot in ipairs(fmb.slots) do
        local entry = loadout[slot.key]
        local pick, rank = entry and entry.p, 0
        if pick then
            rank = 1
            Keep(places, fmb.GameId(pick), rank, list)
        end
        for _, choice in ipairs(entry and entry.c or {}) do
            if choice[1] ~= pick then
                rank = rank + 1
                Keep(places, fmb.GameId(choice[1]), rank, list)
            end
        end
    end
end

---The places for a spec, read again when the player's level or the addon's own list is another one.
---@param fmb ForeverMyBis
---@param spec SpoilsightSpec
---@param class string
---@return SpoilsightBisPlaces
local function GetPlaces(fmb, spec, class)
    local meta = fmb.meta
    local level = math.max(meta.minLevel, math.min(meta.maxLevel, UnitLevel("player")))
    local places = kept[spec.id]
    if places and places.made == fmb.state.current and places.level == level then return places end
    places = { made = fmb.state.current, level = level, ranks = {}, lists = {} }
    local specID = (class .. "-" .. spec.english:gsub(" ", "-")):lower()
    -- A feral druid has a second list, for tanks.
    local tankID, isMax = specID .. "-tank", level == meta.maxLevel
    local list = isMax and L.BIS_PRERAID or L.BIS_LEVEL:format(level)
    ReadList(fmb, places, specID, level, list)
    ReadList(fmb, places, tankID, level, list)
    if isMax then
        ReadList(fmb, places, specID, RAID, L.BIS_RAID)
        ReadList(fmb, places, tankID, RAID, L.BIS_RAID)
    end
    kept[spec.id] = places
    return places
end

Addon:RegisterBisSource({
    key = "fmb",
    name = "ForeverMyBIS",
    forever = true,
    IsUsable = function()
        return ForeverMyBis ~= nil and ForeverMyBis.Loadout ~= nil
    end,
    GetPlace = function(itemID, spec, class)
        local fmb = ForeverMyBis --[[@as ForeverMyBis]]
        if not fmb.state.current then return nil end
        local places = GetPlaces(fmb, spec, class)
        return places.ranks[itemID], places.lists[itemID]
    end,
})
