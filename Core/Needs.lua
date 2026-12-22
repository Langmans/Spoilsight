local _, ns = ...

-- Whether somebody's need is odd: on what their class cannot use, or what does not suit their spec.
-- It is only a mark on the screen and a sound; nothing goes to the chat.

---@type Addon
local Addon = ns
local L = Addon.L
local media = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]

---How odd a need is: a ninja's, or one there can be a good reason for.
Addon.needs = { ninja = "ninja", doubtful = "doubtful" }
local needs = Addon.needs

local WEAPON, ARMOR = 2, 4 -- item classes
local SOUND, SILENT, DEFAULT = "sound", "None", "That would be stealing! (human female)"

---What a character says at loot that is not theirs: the files <Race><Gender>_err_lootdidntkill06.
---@type table<string, integer>
local stealing = {
    ["dwarf female"] = 539860,
    ["dwarf male"] = 539932,
    ["gnome female"] = 540292,
    ["gnome male"] = 540349,
    ["human female"] = 540560,
    ["human male"] = 540788,
    ["night elf female"] = 540931,
    ["night elf male"] = 540972,
    ["orc female"] = 541199,
    ["orc male"] = 541278,
    ["tauren female"] = 542878,
    ["tauren male"] = 542942,
    ["troll female"] = 543133,
    ["troll male"] = 543201,
    ["undead female"] = 542530,
    ["undead male"] = 542640,
}
for who, file in pairs(stealing) do
    media:Register(SOUND, ("That would be stealing! (%s)"):format(who), file)
end
media:Register(SOUND, "Kobold", 553311) -- mKoboldAggroA
media:Register(SOUND, "Murloc", 556000) -- mMurlocAggroOld
if not Addon.isEra then
    media:Register(SOUND, "Such strength (Salramm)", 559539) -- CS_Salramm_StealFlesh02
    media:Register(SOUND, "I want a sample (Salramm)", 559555) -- CS_Salramm_StealFlesh01
end

---@param itemID integer
---@param link string
---@param choice SpoilsightRollChoice a need of somebody
---@return string? odd a value of Addon.needs; nil when there is nothing odd about it
---@return string? reason
function Addon.JudgeNeed(itemID, link, choice)
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    if choice.isSelf or classID ~= WEAPON and classID ~= ARMOR then return nil end
    local unit = choice.unit
    local kind = Addon.GetKind(itemID, choice.class, Addon.GetMemberLevel(unit))
    if kind == nil then return needs.ninja, L.NEED_CANNOT end
    local spec = unit and Addon.GetMemberSpec(unit)
    if spec and not Addon.IsForSpec(itemID, link, spec) then
        if kind == false then return needs.ninja, L.NEED_ARMOR end
        return needs.doubtful, L.NEED_SPEC:format(spec.name)
    end
    -- Somebody who heals in plate can have good use for cloth.
    if kind == false and not spec then return needs.doubtful, L.NEED_ARMOR end
    if choice.isOffSpec then return needs.doubtful, L.NEED_OFFSPEC end
    return nil
end

---The name of the chosen sound; the default for one whose addon is gone.
---@return string
local function GetSound()
    local name = Addon.db.profile.ninjaSound
    return media:IsValid(SOUND, name) and name or DEFAULT
end

---@param name string
---@return boolean? willPlay
local function Play(name)
    return (
        PlaySoundFile(media:Fetch(SOUND, name) --[[@as string]], "Master")
    )
end

---Plays the chosen sound, or the default when this client does not have its file.
function Addon.PlayNinjaSound()
    local name = GetSound()
    if name == SILENT then return end
    if not Play(name) and name ~= DEFAULT then Play(DEFAULT) end
end

---A dropdown of every sound that addons share; choosing one plays it.
---@param order integer
---@return table
function Addon.NinjaSoundOption(order)
    local option = { type = "select", name = L.NINJA_SOUND, desc = L.NINJA_SOUND_DESC, order = order, width = 1.5 }
    option.values = function()
        local values = {}
        for name in pairs(media:HashTable(SOUND)) do
            values[name] = name
        end
        return values
    end
    Addon.SettingOption("ninjaSound", option, Addon.PlayNinjaSound)
    option.get = GetSound
    return option
end
