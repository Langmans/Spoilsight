local _, ns = ...

-- Where an item is on a best-in-slot list for the player's specs, as another addon has it. One addon
-- is asked, the player's choice or else the first one there is. Each has an adapter in Bis\.

---@type Addon
local Addon = ns
local L = Addon.L

local sources = Addon.NewAdapters("bis", "bis")

---Adds a source of best-in-slot lists, after those that were there.
---@param source SpoilsightBisSource
function Addon:RegisterBisSource(source)
    Addon.AddAdapter(sources, source)
end

---An item's place on the list for a spec.
---@param itemID integer
---@param spec SpoilsightSpec
---@return string? place like "#2 BiS"; nil when it is not on it
---@return string? list which list that is
---@return string? name the addon that says so
function Addon:GetBis(itemID, spec)
    local source = sources:Current() --[[@as SpoilsightBisSource?]]
    if not source or UnitLevel("player") < (source.minLevel or 0) then return nil end
    local _, class = UnitClass("player")
    ---@diagnostic disable-next-line: unbalanced-assignments
    local _, place, listAnswer = sources:Call(source, "GetPlace", itemID, spec, class)
    if not place then return nil end
    local list = listAnswer --[[@as string?]]
    return type(place) == "number" and L.BIS_RANK:format(place) or tostring(place), list, source.name
end

---What to add to an item's second line: its place for the spec in use, or else for the first that
---counts and has one.
---@param itemID integer
---@param gain string what the line says of its gain, which can name the spec already
---@return string
function Addon:BisLabel(itemID, gain)
    local spec = self:GetMainSpec()
    local place = spec and self:GetBis(itemID, spec)
    if not place then
        for _, other in ipairs(self:GetSpecs()) do
            place = self:IsSpecOn(other) and self:GetBis(itemID, other) or nil
            spec = other
            if place then break end
        end
    end
    if not place or not spec then return "" end
    if not gain:find(spec.name, 1, true) then place = place .. " " .. spec.name end
    return "  |cffffd100" .. place .. "|r"
end

---Adds a line to the tooltip for each spec that counts and has the item on its list.
---@param itemID integer
function Addon:AddBisLines(itemID)
    for _, spec in ipairs(self:GetSpecs()) do
        if self:IsSpecOn(spec) then
            local place, list, name = self:GetBis(itemID, spec)
            if place then GameTooltip:AddLine(L.BIS_SAYS:format(place, spec.name, list, name), 1, 0.82, 0, true) end
        end
    end
end

---The dropdown with the addons that have such lists; none is there for Era.
---@return table
function Addon:BisOption()
    local option = sources:Dropdown({
        name = L.BIS_LISTS,
        desc = L.BIS_LISTS_DESC,
        order = 11,
        width = 1.5,
        auto = L.STYLE_AUTO,
        none = L.UPGRADES_NONE,
        missing = L.SOURCE_MISSING,
        onChange = function()
            self:UpdateWindow()
        end,
    })
    option.hidden = function()
        return #sources.list == 0
    end
    return option
end
