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
local ON_EQUIP = 2 -- how it binds
local RARE = 3 -- quality
local SOUND, SILENT, DEFAULT = "sound", "None", "That would be stealing! (female human)"

---What a character says at loot that is not theirs: the files <Race><Gender>_err_lootdidntkill06.
---@type table<string, integer>
local stealing = {
    ["female dwarf"] = 539860,
    ["female gnome"] = 540292,
    ["female human"] = 540560,
    ["female night elf"] = 540931,
    ["female orc"] = 541199,
    ["female tauren"] = 542878,
    ["female troll"] = 543133,
    ["female undead"] = 542530,
    ["male dwarf"] = 539932,
    ["male gnome"] = 540349,
    ["male human"] = 540788,
    ["male night elf"] = 540972,
    ["male orc"] = 541278,
    ["male tauren"] = 542942,
    ["male troll"] = 543201,
    ["male undead"] = 542640,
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

---Whether an item has stats for one of a class's specs. No rogue looks for strength, but it is attack
---power to them too.
---@param itemID integer
---@param link string
---@param class string
---@return boolean
local function HasUse(itemID, link, class)
    if Addon.IsForAnySpec(itemID, link, class) then return true end
    return class == "ROGUE" and Addon.IsForAnySpec(itemID, link, "WARRIOR")
end

---Whether an item is worth selling to others: rare or better, and it binds when equipped.
---@param link string
---@return boolean
local function IsForSale(link)
    local _, _, quality, _, _, _, _, _, _, _, _, _, _, bindType = C_Item.GetItemInfo(link)
    return bindType == ON_EQUIP and quality >= RARE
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
    if not HasUse(itemID, link, choice.class) then
        if IsForSale(link) then return needs.ninja, L.NEED_SALE end
        if kind == false then return needs.ninja, L.NEED_ARMOR end
        return needs.doubtful, L.NEED_NO_SPEC
    end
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
    option.dialogControl = "TakeYourPick-Sound"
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
