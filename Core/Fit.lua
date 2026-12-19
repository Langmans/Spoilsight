local _, ns = ...

-- Whether an item is for the player: can the class wear it, is it the class's own kind of armour,
-- does it suit the specs (Core\Specs.lua). The class part can come from another library, behind an
-- option; the built-in check fills in what that one does not know.

---@type Addon
local Addon = ns
local L = Addon.L

---How well an item fits the player.
Addon.fits = { mine = "mine", other = "other", no = "no" }
local fits = Addon.fits

-- Item classes, and the subclasses of armour.
local WEAPON, ARMOR, RECIPE = 2, 4, 9
local CLOTH, LEATHER, MAIL, PLATE, SHIELD, LIBRAM, IDOL, TOTEM = 1, 2, 3, 4, 6, 7, 8, 9
local BOOK = 0 -- the recipe subclass of class books
local THROWN = 16
local HEAVY_LEVEL = 40 -- from here hunters and shamans wear mail, warriors and paladins plate

---@diagnostic disable-next-line: wrong-flavor-api
local GetStats = C_Item.GetItemStats or GetItemStats

---What each class can wear beside cloth, its own kind last.
---@type table<string, integer[]>
local classArmor = {
    WARRIOR = { LEATHER, MAIL, PLATE },
    PALADIN = { LEATHER, MAIL, PLATE },
    HUNTER = { LEATHER, MAIL },
    SHAMAN = { LEATHER, MAIL },
    ROGUE = { LEATHER },
    DRUID = { LEATHER },
    PRIEST = { CLOTH },
    MAGE = { CLOTH },
    WARLOCK = { CLOTH },
}

---Shields and relics -> the classes that use them.
---@type table<integer, string>
local specialArmor = {
    [SHIELD] = "WARRIOR PALADIN SHAMAN",
    [LIBRAM] = "PALADIN",
    [IDOL] = "DRUID",
    [TOTEM] = "SHAMAN",
}

---Weapon subclass -> the classes that can learn it, from the game's own skill data.
---@type table<integer, string>
local weapons = {
    [0] = "WARRIOR PALADIN HUNTER SHAMAN" .. (Addon.isEra and "" or " ROGUE"), -- one-handed axes
    [1] = "WARRIOR PALADIN HUNTER SHAMAN", -- two-handed axes
    [2] = "WARRIOR HUNTER ROGUE", -- bows
    [3] = "WARRIOR HUNTER ROGUE", -- guns
    [4] = "WARRIOR PALADIN ROGUE PRIEST SHAMAN DRUID", -- one-handed maces
    [5] = "WARRIOR PALADIN SHAMAN DRUID", -- two-handed maces
    [6] = "WARRIOR PALADIN HUNTER DRUID", -- polearms
    [7] = "WARRIOR PALADIN HUNTER ROGUE MAGE WARLOCK", -- one-handed swords
    [8] = "WARRIOR PALADIN HUNTER", -- two-handed swords
    [10] = "WARRIOR HUNTER PRIEST SHAMAN MAGE WARLOCK DRUID", -- staves
    [13] = "WARRIOR HUNTER ROGUE SHAMAN DRUID", -- fist weapons
    [15] = "WARRIOR HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID", -- daggers
    [THROWN] = "WARRIOR HUNTER ROGUE",
    [18] = "WARRIOR HUNTER ROGUE", -- crossbows
    [19] = "PRIEST MAGE WARLOCK", -- wands
}

---Whether a class is in one of the lists above; a type without a list is for everyone.
---@param list string?
---@param class string
---@return boolean
local function HasClass(list, class)
    return list == nil or list:find(class, 1, true) ~= nil
end

---The built-in class check: true for the class's own kind, false for what it can wear too, nil for
---what it cannot.
---@param classID integer
---@param subclassID integer
---@param equipLoc string
---@param class string
---@param level integer
---@return boolean?
local function BuiltIn(classID, subclassID, equipLoc, class, level)
    if classID == WEAPON then return HasClass(weapons[subclassID], class) or nil end
    if classID ~= ARMOR or equipLoc == "INVTYPE_CLOAK" then return true end
    if subclassID < CLOTH or subclassID > PLATE then return HasClass(specialArmor[subclassID], class) or nil end
    local worn = classArmor[class]
    local own = worn[#worn]
    if subclassID == own then return true end
    if subclassID > own then return nil end
    return own >= MAIL and subclassID == own - 1 and level < HEAVY_LEVEL
end

---Whether an item is for a class in particular: its own kind of armour, or a weapon, shield or relic
---it uses. Not for what every class can use.
---@param itemID integer
---@param class string
---@param level integer
---@return boolean
function Addon.IsForClass(itemID, class, level)
    local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    local isKind = classID == WEAPON and weapons[subclassID] ~= nil
        or classID == ARMOR
            and equipLoc ~= "INVTYPE_CLOAK"
            and (specialArmor[subclassID] ~= nil or subclassID >= CLOTH and subclassID <= PLATE)
    return isKind and BuiltIn(classID, subclassID, equipLoc, class, level) == true
end

---The class checks to choose from, the built-in one first.
---@type SpoilsightClassCheck[]
local checks = {
    {
        key = "builtin",
        name = L.CHECK_BUILTIN,
        ---@param _ number
        ---@param builtIn boolean?
        ---@return boolean?
        Check = function(_, builtIn)
            return builtIn
        end,
    },
    {
        key = "unfit",
        name = "Unfit",
        library = "Unfit-1.0",
        -- Only says what cannot be used; which armour is the class's own comes from the built-in check.
        ---@param itemID number
        ---@param builtIn boolean?
        ---@return boolean?
        Check = function(itemID, builtIn)
            local unfit = LibStub("Unfit-1.0") --[[@as UnfitLib]]
            if unfit:IsItemUnusable(itemID) then return nil end
            return builtIn ~= false
        end,
    },
    {
        key = "appropriate",
        name = "LibAppropriateItems",
        library = "LibAppropriateItems-1.0",
        Check = function(itemID)
            return (LibStub("LibAppropriateItems-1.0") --[[@as LibAppropriateItems]]):IsAppropriate(itemID)
        end,
    },
}

---@param check SpoilsightClassCheck
---@return boolean
local function IsLoaded(check)
    return check.library == nil or LibStub(check.library, true) ~= nil
end

---The chosen class check, or the built-in one when its library is gone.
---@return SpoilsightClassCheck
local function CurrentCheck()
    for _, check in ipairs(checks) do
        if check.key == Addon.db.profile.classCheck and IsLoaded(check) then return check end
    end
    return checks[1]
end

---The current class check on an item; the built-in one when that fails, and for what the libraries
---have no entry for: relics and thrown weapons.
---@param itemID number
---@param classID integer
---@param subclassID integer
---@param equipLoc string
---@return boolean?
local function CheckClass(itemID, classID, subclassID, equipLoc)
    local _, class = UnitClass("player")
    local builtIn = BuiltIn(classID, subclassID, equipLoc, class, UnitLevel("player"))
    if classID == WEAPON and subclassID == THROWN or classID == ARMOR and subclassID >= LIBRAM then return builtIn end
    local check = CurrentCheck()
    local ok, answer = pcall(check.Check, itemID, builtIn)
    if ok then return answer end
    Addon.Log("fit", check.key, tostring(answer))
    return builtIn
end

---Whether an item's tooltip says it is for other classes ("Classes: Mage, Warlock").
---@param itemID number
---@return boolean
local function IsForOthers(itemID)
    ---@diagnostic disable-next-line: wrong-flavor-api
    local data = C_TooltipInfo and C_TooltipInfo.GetItemByID(itemID)
    if not data then return false end
    ---@type string
    local label = ITEM_CLASSES_ALLOWED:match("^(.-)%%s")
    for _, line in ipairs(data.lines) do
        local text = line.leftText
        if text and not issecretvalue(text) and text:find(label, 1, true) == 1 then
            return not text:find((UnitClass("player")), 1, true)
        end
    end
    return false
end

---The names of the player's professions, as recipes name them.
---@type table<string, true>
local professions = {}

local function ReadProfessions()
    if next(professions) then return end
    if GetProfessions then
        for _, index in pairs({ GetProfessions() }) do
            if index then professions[GetProfessionInfo(index)] = true end
        end
    else
        ---@diagnostic disable-next-line: wrong-flavor-api
        for index = 1, GetNumSkillLines() do
            ---@diagnostic disable-next-line: wrong-flavor-api
            professions[GetSkillLineInfo(index)] = true
        end
    end
end

---Item ID or link -> how it fits, until something about the player changes.
---@type table<number|string, string>
local known = {}

---Forgets how every item fits, and draws the window again.
function Addon:ForgetFits()
    wipe(known)
    wipe(professions)
    self:UpdateWindow()
    self:RecountDungeons()
end

---The player changed. These events can come many at a time, so the window follows a moment later.
function Addon:OnPlayerChanged()
    wipe(known)
    wipe(professions)
    self:QueueWindow()
    self:RecountDungeons()
end

---Works out how an item fits the player.
---@param itemID number
---@param link string? nil while the game still loads the item
---@return string fit a value of Addon.fits
local function FindFit(itemID, link)
    local _, _, subtype, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    local fit = fits.mine
    if IsForOthers(itemID) then
        fit = fits.no
    elseif classID == RECIPE then
        ReadProfessions()
        if subclassID ~= BOOK and not professions[subtype] then fit = fits.no end
    elseif classID == WEAPON or classID == ARMOR then
        local class = CheckClass(itemID, classID, subclassID, equipLoc)
        if class == nil then
            fit = fits.no
        elseif not class then
            fit = fits.other
        elseif link then
            local isShield = classID == ARMOR and subclassID == SHIELD
            if not Addon:SuitsSpecs(GetStats(link) or {}, isShield) then fit = fits.other end
        end
    end
    return fit
end

---How an item fits the player. Until the game has the item's data, its stats do not count yet. One
---that cannot be judged counts as the player's, so it is not overlooked.
---@param itemID number
---@param ownLink string? the link of one that drops, which can have stats of its own ("of the Bear")
---@return string fit a value of Addon.fits
---@return boolean isKnown false while the game still loads the item
function Addon:GetFit(itemID, ownLink)
    local key = ownLink or itemID
    if known[key] then return known[key], true end
    local _, link = C_Item.GetItemInfo(key)
    local ok, fit = pcall(FindFit, itemID, link)
    if not ok then
        Addon.Log("fit", "item " .. itemID, tostring(fit))
        fit = fits.mine
    end
    if link then known[key] = fit end
    return fit, link ~= nil
end

---Which of the player's specs gear is for, by its stats.
---@param itemID integer
---@param ownLink string? the link of one that drops
---@return string? names nil when it is for all of them, or not known yet
function Addon:GetSpecNames(itemID, ownLink)
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    local _, link = C_Item.GetItemInfo(ownLink or itemID)
    if not link or classID ~= WEAPON and classID ~= ARMOR then return nil end
    return self:NameSpecs(GetStats(link) or {}, classID == ARMOR and subclassID == SHIELD)
end

---Whether it matters to whom an item goes: gear and recipes, not cloth or potions.
---@param itemID integer
---@return boolean
function Addon.IsPersonal(itemID)
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    return classID == WEAPON or classID == ARMOR or classID == RECIPE
end

---The suffix ID in a link, as of one "of the Bear"; 0 or nothing for an item without.
local SUFFIX = "|Hitem:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)"

---Whether the player has an item, worn, in the bags or in the bank. The game counts by item ID, so
---for one with a suffix it cannot say: the player's may have other stats.
---@param itemID integer
---@param ownLink string? the link of one that drops
---@return boolean
function Addon.HasItem(itemID, ownLink)
    local suffix = ownLink and ownLink:match(SUFFIX)
    if suffix and suffix ~= "0" then return false end
    return C_Item.GetItemCount(itemID, true) > 0
end

---Whether an item is for the player and not there yet.
---@param itemID integer
---@return boolean isForPlayer
---@return boolean isKnown false while the game still loads the item
function Addon:IsForPlayer(itemID)
    local fit, isKnown = self:GetFit(itemID)
    return fit == fits.mine and not Addon.HasItem(itemID), isKnown
end

---The items CountToCome has had, as bosses can share one.
---@type table<integer, true>
local counted = {}

---What the bosses still alive have for the player.
---@param run SpoilsightRun
---@return integer? items nil when no boss of the run has known loot
---@return integer bosses
---@return boolean isKnown false while the game still loads an item
function Addon:CountToCome(run)
    wipe(counted)
    local items, bosses, hasLoot, allKnown = 0, 0, false, true
    for index, boss in ipairs(run.dungeon.bosses) do
        local loot = self:GetBossLoot(boss.key)
        hasLoot = hasLoot or loot ~= nil
        local hasItem = false
        for _, item in ipairs(loot and not run.killed[index] and loot.items or {}) do
            local isForPlayer, isKnown = self:IsForPlayer(item.itemID)
            allKnown = allKnown and isKnown
            if isForPlayer then
                hasItem = true
                if not counted[item.itemID] then items = items + 1 end
                counted[item.itemID] = true
            end
        end
        if hasItem then bosses = bosses + 1 end
    end
    return hasLoot and items or nil, bosses, allKnown
end

---Follows what changes about the player. Era does not have every event.
function Addon:SetupFit()
    for _, event in ipairs({ "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "PLAYER_SPECIALIZATION_CHANGED" }) do
        if C_EventUtils.IsEventValid(event) then self:RegisterEvent(event, "OnPlayerChanged") end
    end
end

---The page with the class check and the specs.
---@return table
function Addon:FitOptions()
    return {
        type = "group",
        name = L.FIT,
        order = 20,
        args = {
            desc = { type = "description", name = L.FIT_DESC, order = 1 },
            specs = {
                type = "multiselect",
                name = L.SPECS,
                desc = L.SPECS_DESC,
                order = 2,
                hidden = function()
                    return #Addon:GetSpecs() == 0
                end,
                values = function()
                    local values = {}
                    for _, spec in ipairs(Addon:GetSpecs()) do
                        values[spec.id] = spec.name
                    end
                    return values
                end,
                ---@param _ table AceConfig's info
                ---@param id integer
                get = function(_, id)
                    for _, spec in ipairs(Addon:GetSpecs()) do
                        if spec.id == id then return Addon:IsSpecOn(spec) end
                    end
                end,
                ---@param _ table AceConfig's info
                ---@param id integer
                ---@param on boolean
                set = function(_, id, on)
                    Addon:SetSpecOn(id, on)
                end,
            },
            check = {
                type = "select",
                name = L.CHECK,
                desc = L.CHECK_DESC,
                order = 3,
                width = 1.5,
                values = function()
                    local values = {}
                    for _, check in ipairs(checks) do
                        if IsLoaded(check) then values[check.key] = check.name end
                    end
                    return values
                end,
                get = function()
                    return CurrentCheck().key
                end,
                ---@param _ table AceConfig's info
                ---@param value string
                set = function(_, value)
                    local profile = Addon.db.profile
                    profile.classCheck = value
                    Addon:ForgetFits()
                end,
            },
            upgrades = Addon:UpgradeOption(),
        },
    }
end
