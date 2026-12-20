local _, ns = ...

-- The kinds of loot the player can leave out: what more bosses of the dungeon drop, what its ordinary
-- mobs drop too, and recipes. What is on the wishlist is never left out.

---@type Addon
local Addon = ns
local L = Addon.L

local RECIPE = 9
local LAST_PROFESSION = 9 -- the recipe subclass of fishing; 0 is books

---The kinds besides one per profession, whose key is RecipeKind's.
Addon.lootKinds = { shared = "shared", trash = "trash", known = "known", unlearned = "unlearned" }
local kinds = Addon.lootKinds

---@param subclassID integer
---@return string kind
local function RecipeKind(subclassID)
    return "recipe" .. subclassID
end

---Whether the player leaves an item out of the list and the counts.
---@param item SpoilsightLootItem
---@return boolean
function Addon:IsHidden(item)
    local hidden = self.db.profile.hidden
    if next(hidden) == nil or self:IsWanted(item.itemID) then return false end
    if hidden[kinds.shared] and item.bosses or hidden[kinds.trash] and item.isTrash then return true end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(item.itemID)
    if classID ~= RECIPE then return false end
    return hidden[RecipeKind(subclassID)]
        or hidden[kinds.known] and Addon.IsLearned(item.itemID)
        or hidden[kinds.unlearned] and self:GetFit(item.itemID) == Addon.fits.no
        or false
end

---Where else in the dungeon an item comes from, for its row.
---@param item SpoilsightLootItem
---@return string label "" when it is this boss's own
function Addon.OriginLabel(item)
    local shared = item.bosses and L.SHARED:format(#item.bosses)
    local text = shared and item.isTrash and shared .. ", " .. L.TRASH or shared or item.isTrash and L.TRASH
    return text and "  |cff8fb8d8" .. text .. "|r" or ""
end

---Checkboxes for kinds of loot: checked is shown.
---@param name string
---@param desc string
---@param order integer
---@param values fun(): table<string, string>
---@return table
local function KindOption(name, desc, order, values)
    return {
        type = "multiselect",
        name = name,
        desc = desc,
        order = order,
        values = values,
        ---@param _ table AceConfig's info
        ---@param kind string
        get = function(_, kind)
            return not Addon.db.profile.hidden[kind]
        end,
        ---@param _ table AceConfig's info
        ---@param kind string
        ---@param on boolean
        set = function(_, kind, on)
            Addon.db.profile.hidden[kind] = not on or nil
            Addon:UpdateWindow()
            Addon:RecountDungeons()
        end,
    }
end

---The Loot tab of the options.
---@return table
function Addon:FilterOptions()
    return {
        type = "group",
        name = L.LOOT,
        order = 15,
        args = {
            desc = { type = "description", name = L.LOOT_DESC, order = 1 },
            origins = KindOption(L.KINDS, L.KINDS_DESC, 2, function()
                return { [kinds.shared] = L.KIND_SHARED, [kinds.trash] = L.KIND_TRASH }
            end),
            recipes = KindOption(L.RECIPES, L.RECIPES_DESC, 3, function()
                local values = { [kinds.unlearned] = L.KIND_UNLEARNED }
                if not Addon.isEra then values[kinds.known] = L.KIND_KNOWN end
                for subclassID = 0, LAST_PROFESSION do
                    values[RecipeKind(subclassID)] = C_Item.GetItemSubClassInfo(RECIPE, subclassID)
                end
                return values
            end),
        },
    }
end
