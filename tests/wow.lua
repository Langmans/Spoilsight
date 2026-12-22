-- A simulated WoW client, Forever or Classic Era: the API the addon and the Ace3 libraries touch, with
-- every value a test may want to vary exposed on the client object. NewClient() resets the globals
-- and loads the .toc's files (Ace3 included) into a fresh namespace, so tests never share state.
-- The load order and the .toc's metadata come from tests/helper.lua. Grow it with the addon: a new
-- call the addon makes gets its stand-in here, spec first.

-- What a hidden value looks like to the addon: only issecretvalue tells it apart.
SECRET = setmetatable({}, {
    __tostring = function()
        return "<secret>"
    end,
})

---A file's source as a release has it: the packager (BigWigsMods) comments out the lines
---between `--@debug@` and `--@end-debug@`, unless `dev` (a copy straight from the repository).
---The line count stays, so coverage still points at the right lines.
---@param file string
---@param dev boolean
---@return string
local function AsPackaged(file, dev)
    local handle = assert(io.open(file, "rb"))
    local source = handle:read("*a")
    handle:close()
    if dev or not source:find("--@debug@", 1, true) then return source end
    local lines, inDebug = {}, false
    for line in (source .. "\n"):gmatch("(.-)\r?\n") do
        if line:match("^%s*%-%-@end%-debug@") then
            inDebug = false
        elseif inDebug then
            line = "--" .. line
        elseif line:match("^%s*%-%-@debug@") then
            inDebug = true
        end
        lines[#lines + 1] = line
    end
    return table.concat(lines, "\n")
end

---Compiled once per run and kind of copy: a file's chunk runs again for every client, each time
---from the top.
---@type table<string, function>
local chunks = {}
---@param file string
---@param dev boolean
---@return function
local function Chunk(file, dev)
    local key = (dev and "dev:" or "release:") .. file
    chunks[key] = chunks[key] or assert(loadstring(AsPackaged(file, dev), "@" .. file))
    return chunks[key]
end

---The globals CreateFrame made for named frames, so the next client starts without them.
---@type table<string, true>
local namedFrames = {}

---Packs varargs with their count, nils included (Lua 5.1 has no table.pack).
local function pack(...)
    return { n = select("#", ...), ... }
end

-- WoW's Lua 5.1 passes xpcall's extra arguments on to the function, as Lua 5.2 does; plain 5.1
-- drops them. Ace3 relies on it (AceAddon calls OnInitialize as xpcall(func, handler, addon)).
local plainXpcall = xpcall
function xpcall(func, handler, ...)
    local args = pack(...)
    return plainXpcall(function()
        return func(unpack(args, 1, args.n))
    end, handler)
end

---@class TestClientOptions
---@field saved table? the saved variables as the saved file left them
---@field addonName string? the addon's folder name: every name it shows the game comes from it
---@field dev boolean? a copy straight from the repository: `--@debug@` blocks run
---@field era boolean? Classic Era instead of WoW: Forever; by default Forever when the addon has
---a Forever .toc
---@field locale string? the client's language, enUS by default
---@field addons table<string, string>? the other addons that are on, name -> title

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local addonName = opts.addonName or TOC_NAME
    local function noop() end
    local era = opts.era
    if era == nil then era = TOCS.forever == nil end
    local toc = era and TOCS.era or TOCS.forever
    local client = {
        time = 1000,
        frames = {},
        printed = {},
        errors = {},
        loggedIn = false,
        inCombat = false,
        screenshots = 0,
    }

    WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_CAMELOT = 1, 2, 18
    WOW_PROJECT_ID = era and WOW_PROJECT_CLASSIC or WOW_PROJECT_CAMELOT
    function GetLocale()
        return opts.locale or "enUS"
    end
    function GetTime()
        return client.time
    end
    function Screenshot()
        client.screenshots = client.screenshots + 1
    end
    function IsLoggedIn()
        return client.loggedIn
    end
    -- An error the addon or a library reports without raising is kept for the test to check.
    function geterrorhandler()
        return function(err)
            client.errors[#client.errors + 1] = tostring(err)
        end
    end
    function securecallfunction(func, ...)
        return func(...)
    end
    function hooksecurefunc(target, name, hook)
        if type(target) ~= "table" then
            target, name, hook = _G, target, name
        end
        local original = target[name]
        target[name] = function(...)
            local results = pack(original(...))
            hook(...)
            return unpack(results, 1, results.n)
        end
    end
    function InCombatLockdown()
        return client.inCombat
    end
    C_EventUtils = {
        IsEventValid = function()
            return true
        end,
    }
    issecretvalue = not era and function(value)
        return value == SECRET
    end or nil

    local class = opts.class or "PALADIN"
    -- client.group: the group, { class, level } each. In a party without the player; in a raid the
    -- player is in it too, at client.raidIndex.
    client.group = {}
    local function member(unit)
        local index = unit:match("^party(%d)$") or unit:match("^raid(%d+)$")
        return index and (client.group[tonumber(index)] or {})
    end
    function UnitGroupRolesAssigned(unit)
        local other = member(unit)
        return other and other.role or "NONE"
    end
    -- The second part of a member's name: the surname on Forever, the realm on Era.
    function UnitName(unit)
        local other = unit and member(unit)
        if other then return other.name, other.surname end
        return "Aldo"
    end
    -- What LibSpecialization asks to send the player's own spec; nothing is sent here.
    IsInGroup = function()
        return false
    end
    IsInGuild = IsInGroup
    C_ChatInfo = {
        SendAddonMessage = noop,
        RegisterAddonMessagePrefix = noop,
        InChatMessagingLockdown = IsInGroup,
    }
    function Ambiguate(name)
        return name
    end
    -- A member's name and surname; on Forever the second part is no realm.
    function UnitNameUnmodified(unit)
        local other = member(unit)
        if other then return other.name, other.surname end
        return UnitName()
    end
    function UnitClass(unit)
        local other = member(unit)
        if other then return other[1] and "Name", other[1] end
        return class:sub(1, 1) .. class:sub(2):lower(), class, class == "PALADIN" and 2 or 1
    end
    client.level = 60
    function UnitLevel(unit)
        local other = member(unit)
        return not other and client.level or other[2] or 60
    end
    function UnitInRaid()
        return client.raidIndex
    end
    function GetNumGroupMembers()
        local others = #client.group
        return others > 0 and not client.raidIndex and others + 1 or others
    end
    -- A member can have specs, { group ID, name } each, with points, the talents in each of them; far
    -- is one out of range. client.inspects: the units that were inspected. The answer comes a moment
    -- later, and is kept as client.inspectee until that to the next.
    client.inspects, client.inspectee = {}, nil
    function UnitGUID(unit)
        local other = member(unit)
        return not other and "Player-0" or other.guid or "Player-" .. unit:match("%d+$")
    end
    function CanInspect()
        return true
    end
    function CheckInteractDistance(unit)
        assert(not client.inCombat, "protected in combat")
        return not member(unit).far
    end
    function NotifyInspect(unit)
        client.inspects[#client.inspects + 1] = unit
        local guid, other = UnitGUID(unit), member(unit)
        C_Timer.After(0.2, function()
            client.inspectee = other
            client:fire("INSPECT_READY", guid)
        end)
    end
    InspectFrame = nil
    Constants = { TraitConsts = { INSPECT_TRAIT_CONFIG_ID = -1 } }
    -- client.specs: the groups of the class's one talent tree, { group ID, name }, as Forever has them;
    -- client.activeSpecs: the place in it of what each spec group has most points in, false for none.
    -- A spec group's talents have its own number as config ID. Era has client.talentTabs, the names of
    -- the trees, and client.talentPoints, the points in each.
    client.specs, client.activeSpecs, client.talentTabs, client.talentPoints = {}, {}, {}, {}
    GetNumSpecGroups, C_SpecializationInfo, C_ClassTalents, C_Traits, GetTalentTabInfo, GetNumTalentTabs =
        nil, nil, nil, nil, nil, nil
    if era then
        function GetNumTalentTabs()
            return #client.talentTabs
        end
        function GetTalentTabInfo(index, isInspect)
            if isInspect then
                local other = client.inspectee
                return index, other.specs[index][2], "", 136000 + index, other.points[index]
            end
            return index, client.talentTabs[index], "", 136000 + index, client.talentPoints[index] or 0
        end
    else
        function GetNumSpecGroups()
            return math.max(1, #client.activeSpecs)
        end
        C_SpecializationInfo = {
            -- None, so LibSpecialization has nothing to say of the player.
            GetSpecialization = noop,
            GetCombatConfigIDForSpecGroup = function(group)
                return #client.specs > 0 and group or nil
            end,
        }
        C_ClassTalents = {
            GetActiveConfigID = function()
                return #client.specs > 0 and 1 or nil
            end,
        }
        -- The talents of who was inspected have a config ID and a tree of their own.
        local INSPECTED, INSPECTED_TREE = -1, 2000
        C_Traits = {
            HasValidInspectData = function()
                return client.inspectee ~= nil and client.inspectee.specs ~= nil
            end,
            GetConfigInfo = function(configID)
                return { ID = configID, treeIDs = { configID == INSPECTED and INSPECTED_TREE or 1058 } }
            end,
            -- In no order: orderIndex says which comes first.
            GetGroupDisplayInfoByTreeID = function(treeID)
                local groups = {}
                for i, spec in ipairs(treeID == INSPECTED_TREE and client.inspectee.specs or client.specs) do
                    table.insert(groups, 1, {
                        groupID = spec[1],
                        treeID = 1058,
                        orderIndex = i,
                        displayName = spec[2],
                        icon = 136000 + i,
                    })
                end
                return groups
            end,
            GetGroupCurrencyInfo = function(configID, groupIDs)
                local top = client.activeSpecs[configID]
                local infos = {}
                for i, groupID in ipairs(groupIDs) do
                    local isTop = top and client.specs[top] and client.specs[top][1] == groupID
                    local spent = isTop and 20 or top and 3 or 0
                    if configID == INSPECTED then
                        for place, spec in ipairs(client.inspectee.specs) do
                            if spec[1] == groupID then spent = client.inspectee.points[place] end
                        end
                    end
                    infos[i] = { traitNodeGroupID = groupID, currencyInfos = { { spent = spent } } }
                end
                return infos
            end,
        }
    end
    -- client.professions: the names of the player's professions.
    client.professions = {}
    GetProfessions, GetProfessionInfo, GetNumSkillLines, GetSkillLineInfo = nil, nil, nil, nil
    if era then
        function GetNumSkillLines()
            return #client.professions
        end
        function GetSkillLineInfo(index)
            return client.professions[index]
        end
    else
        function GetProfessions()
            return client.professions[1] and 1, client.professions[2] and 2
        end
        function GetProfessionInfo(index)
            return client.professions[index]
        end
    end
    -- client.tooltipLines: the lines of every item's tooltip; only Forever gives them as data.
    ITEM_CLASSES_ALLOWED = "Classes: %s"
    C_TooltipInfo = not era
            and {
                GetItemByID = function()
                    if not client.tooltipLines then return nil end
                    local lines = {}
                    for i, text in ipairs(client.tooltipLines) do
                        lines[i] = { leftText = text }
                    end
                    return { lines = lines }
                end,
            }
        or nil
    ITEM_STARTS_QUEST = "This Item Begins a Quest"
    -- client.quests: the quest log, quest ID -> objectives, all below one header.
    -- client.questsDone: the IDs of the quests the player has done.
    client.quests, client.questsDone = {}, {}
    local function questIDs()
        local ids = {}
        for questID in pairs(client.quests) do
            ids[#ids + 1] = questID
        end
        table.sort(ids)
        return ids
    end
    local function countLog()
        return #questIDs() + 1
    end
    C_QuestLog = {
        GetQuestObjectives = function(questID)
            return client.quests[questID]
        end,
        IsQuestFlaggedCompleted = function(questID)
            return client.questsDone[questID] == true
        end,
        GetNumQuestLogEntries = not era and countLog or nil,
        GetInfo = not era and function(index)
            if index == 1 then return { isHeader = true, questID = 0 } end
            return { isHeader = false, questID = questIDs()[index - 1] }
        end or nil,
    }
    GetNumQuestLogEntries = era and countLog or nil
    GetQuestLogTitle = era
            and function(index)
                if index == 1 then return "Header", 0, nil, true, nil, nil, nil, 0 end
                return "Quest", 60, nil, false, nil, nil, nil, questIDs()[index - 1]
            end
        or nil
    client.race, client.faction = 1, "Alliance"
    function UnitRace()
        return "Human", "Human", client.race
    end
    function UnitFactionGroup()
        return client.faction, client.faction
    end
    function GetRealmName()
        return "Doomhowl"
    end
    GetNormalizedRealmName = GetRealmName
    function GetCurrentRegion()
        return 3
    end
    function GetCurrentRegionName()
        return "EU"
    end

    -- The client's bit library; plain Lua 5.1 has none.
    bit = {
        band = function(a, b)
            local result, place = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then result = result + place end
                a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
            end
            return result
        end,
    }

    -- WoW's string and table shorthands.
    strmatch, strfind, strsub, strlower, strupper, strlen, format, gsub =
        string.match, string.find, string.sub, string.lower, string.upper, string.len, string.format, string.gsub
    tinsert, tremove, tconcat = table.insert, table.remove, table.concat
    min, max, floor = math.min, math.max, math.floor
    -- Counts characters, not bytes; the names in the tests are ASCII, so bytes will do.
    strlenutf8 = string.len
    function strtrim(text, chars)
        chars = chars or " \t\r\n"
        local set = "[" .. chars:gsub("[%]%%%-%^]", "%%%0") .. "]"
        return (text:gsub("^" .. set .. "+", ""):gsub(set .. "+$", ""))
    end
    function strsplit(sep, text, limit)
        local parts, start = {}, 1
        while true do
            if limit and #parts == limit - 1 then break end
            local at = text:find(sep, start, true)
            if not at then break end
            parts[#parts + 1] = text:sub(start, at - 1)
            start = at + #sep
        end
        parts[#parts + 1] = text:sub(start)
        return unpack(parts)
    end
    string.split = strsplit
    function strjoin(sep, ...)
        return table.concat({ ... }, sep)
    end
    function wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    table.wipe = wipe
    function tostringall(...)
        local out = pack(...)
        for i = 1, out.n do
            out[i] = tostring(out[i])
        end
        return unpack(out, 1, out.n)
    end
    function CopyTable(source)
        local copy = {}
        for key, value in pairs(source) do
            copy[key] = type(value) == "table" and CopyTable(value) or value
        end
        return copy
    end

    -- Frames: a frame keeps its events, scripts, shown state, points, size, text and the like; any
    -- other capitalised method is a no-op.
    local Region = {}
    Region.__index = function(_, key)
        if Region[key] then return Region[key] end
        if type(key) == "string" and key:match("^%u") then return noop end
    end
    -- Showing a hidden frame and hiding a shown one run the script, then the hooks, as on the client.
    function Region:Show()
        if self.shown then return end
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
        for _, hook in ipairs(self.hooks.OnShow or {}) do
            hook(self)
        end
    end
    function Region:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
        for _, hook in ipairs(self.hooks.OnHide or {}) do
            hook(self)
        end
    end
    function Region:SetShown(shown)
        if shown then
            self:Show()
        else
            self:Hide()
        end
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function Region:SetResizeBounds(minWidth, minHeight)
        self.resizeBounds = { minWidth, minHeight }
    end
    function Region:RegisterEvent(event)
        assert(C_EventUtils.IsEventValid(event), "unknown event " .. event)
        self.events[event] = true
    end
    function Region:UnregisterEvent(event)
        self.events[event] = nil
    end
    function Region:UnregisterAllEvents()
        self.events = {}
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:GetScript(script)
        return self.scripts[script]
    end
    function Region:HookScript(script, handler)
        self.hooks[script] = self.hooks[script] or {}
        table.insert(self.hooks[script], handler)
    end
    function Region:GetName()
        return self.name
    end
    function Region:GetParent()
        return self.parent
    end
    -- Sizes: what was set, else a plausible number, so layout code that does arithmetic on them
    -- (AceGUI's) runs.
    function Region:SetWidth(width)
        self.width = width
    end
    function Region:SetHeight(height)
        self.height = height
    end
    function Region:SetSize(width, height)
        self.width, self.height = width, height
    end
    function Region:GetWidth()
        return self.width or 100
    end
    function Region:GetHeight()
        return self.height or 20
    end
    function Region:GetSize()
        return self:GetWidth(), self:GetHeight()
    end
    function Region:GetStringWidth()
        return #(self.text or "") * 6
    end
    Region.GetTextWidth = Region.GetStringWidth
    for _, getter in ipairs({ "GetStringHeight", "GetFrameLevel", "GetLeft", "GetBottom", "GetRight", "GetTop" }) do
        Region[getter] = function()
            return 0
        end
    end
    function Region:GetCenter()
        return self.centerX or 0, 0
    end
    function Region:SetTexture(texture)
        self.texture = texture
    end
    function Region:SetColorTexture(...)
        self.color = { ... }
    end
    function Region:GetAttribute(key)
        return self.attributes and self.attributes[key]
    end
    -- The frames only, as on the client.
    function Region:GetChildren()
        local children = {}
        for _, frame in ipairs(client.frames) do
            if frame.parent == self then children[#children + 1] = frame end
        end
        return unpack(children)
    end
    function Region:GetNumChildren()
        return select("#", self:GetChildren())
    end
    function Region:GetEffectiveScale()
        return 1
    end
    function Region:GetScale()
        return 1
    end
    function Region:SetAlpha(alpha)
        self.alpha = alpha
    end
    function Region:GetAlpha()
        return self.alpha or 1
    end
    -- The same point again takes the place of the earlier one, as on the client.
    function Region:SetPoint(point, relativeTo, relativePoint, x, y)
        local place = #self.points + 1
        for i, set in ipairs(self.points) do
            if set[1] == point then place = i end
        end
        self.points[place] = { point, relativeTo, relativePoint, x, y }
    end
    function Region:ClearAllPoints()
        self.points = {}
    end
    function Region:GetPoint(index)
        local p = self.points[index or 1]
        if p then return p[1], p[2], p[3], p[4], p[5] end
    end
    function Region:GetText()
        return self.text
    end
    function Region:SetText(text)
        self.text = text
    end
    -- Strict as on the client: numbers only, so a function's extra returns cannot slip in.
    function Region:SetTextColor(...)
        for i = 1, select("#", ...) do
            assert(type((select(i, ...))) == "number", "bad argument #" .. i .. " to 'SetTextColor'")
        end
        self.textColor = { ... }
    end
    function Region:SetFont(path, size, flags)
        self.font = { path, size, flags }
        return true
    end
    local function newRegion(fields)
        fields = fields or {}
        fields.shown = true
        fields.events, fields.scripts, fields.hooks, fields.points = {}, {}, {}, {}
        return setmetatable(fields, Region)
    end
    function Region:CreateTexture()
        return newRegion({ parent = self, kind = "Texture" })
    end
    function Region:CreateFontString()
        return newRegion({ parent = self, kind = "FontString" })
    end
    function Region:CreateAnimationGroup()
        return newRegion()
    end
    function Region:CreateAnimation()
        return newRegion()
    end
    -- A button's textures and label, made on first ask, as AceGUI's widgets style them.
    for _, getter in ipairs({
        "GetNormalTexture",
        "GetPushedTexture",
        "GetHighlightTexture",
        "GetDisabledTexture",
        "GetCheckedTexture",
        "GetFontString",
    }) do
        Region[getter] = function(self)
            local key = "_" .. getter
            if not rawget(self, key) then rawset(self, key, newRegion()) end
            return rawget(self, key)
        end
    end

    -- The last client's named frames are gone.
    for name in pairs(namedFrames) do
        _G[name], namedFrames[name] = nil, nil
    end
    function CreateFrame(kind, name, parent, template)
        local frame = newRegion({ kind = kind, name = name, parent = parent, template = template })
        client.frames[#client.frames + 1] = frame
        if name then
            _G[name], namedFrames[name] = frame, true
        end
        return frame
    end
    for i = 1, 4 do
        CreateFrame("Frame", "GroupLootFrame" .. i):Hide()
    end
    GameFontNormalOutline = newRegion({ name = "GameFontNormalOutline" })
    GameFontNormalSmall = newRegion({ name = "GameFontNormalSmall" })
    UIParent = newRegion({ name = "UIParent", width = 1920, height = 1080 })
    WorldFrame = newRegion()
    -- LibDBIcon puts its buttons on it, and works out their spot from its size.
    Minimap = newRegion({ name = "Minimap", width = 140, height = 140 })
    function Region:GetVertexColor()
        return 1, 1, 1, 1
    end
    -- Every file exists here.
    function GetFileIDFromPath()
        return 1
    end
    GameTooltip = newRegion({ name = "GameTooltip", shown = false })

    -- client.items: the items the game has loaded, itemID -> { name, type, subtype, equip location,
    -- class ID, subclass ID, stats, vendor price, bind type }; nil for one it still has to ask the
    -- server for.
    client.items = {
        [270227] = { "Ephemeral Choker", "Armor", "Miscellaneous", "INVTYPE_NECK", 4, 0 },
        [271096] = { "Aetherwisp Bracers", "Armor", "Cloth", "INVTYPE_WRIST", 4, 1 },
        [252512] = { "Brawler's Leather Helm", "Armor", "Leather", "INVTYPE_HEAD", 4, 2 },
        [271099] = { "Golemguard Chest", "Armor", "Mail", "INVTYPE_CHEST", 4, 3 },
        [270228] = { "Golemheart Stave", "Weapon", "Staves", "INVTYPE_2HWEAPON", 2, 10 },
        [270230] = { "Pattern: Girdle", "Recipe", "Tailoring", "INVTYPE_NON_EQUIP_IGNORE", 9, 2 },
    }
    INVTYPE_NECK, INVTYPE_WRIST, INVTYPE_HEAD, INVTYPE_CHEST = "Neck", "Wrist", "Head", "Chest"
    INVTYPE_2HWEAPON = "Two-Hand"
    -- client.links: the same for a link of its own, such as an item "of the Bear".
    client.links = { ["[Ephemeral Choker]"] = client.items[270227] }
    ---@param item integer|string an item ID or a link
    local function itemOf(item)
        return client.links[item] or client.items[tonumber(item) or tonumber(tostring(item):match("item:(%d+)"))]
    end
    ITEM_SPELL_KNOWN = "Already known"
    C_Item = {
        GetItemSubClassInfo = function(classID, subclassID)
            local names = { [0] = "Book", "Leatherworking", "Tailoring", "Engineering", "Blacksmithing", "Cooking" }
            return classID == 9 and names[subclassID] or nil
        end,
        GetItemInfo = function(idOrLink)
            local item = itemOf(idOrLink)
            if not item then return end
            local link = type(idOrLink) == "string" and idOrLink or "[" .. item[1] .. "]"
            local price, bindType = item[8] or 0, item[9] or 0
            return item[1],
                link,
                item[10] or 3,
                20,
                15,
                item[2],
                item[3],
                1,
                item[4],
                134440,
                price,
                item[5],
                item[6],
                bindType
        end,
        -- Known without asking the server, so also for an item that is not loaded.
        GetItemInfoInstant = function(idOrLink)
            local item = itemOf(idOrLink) or { nil, "Armor", "Cloth", "INVTYPE_CHEST", 4, 1 }
            return idOrLink, item[2], item[3], item[4], 134440, item[5], item[6]
        end,
    }
    -- A global on Era, in C_Item on Forever.
    GetItemStats = function(link)
        if link:find("item:", 1, true) then return itemOf(link)[7] or {} end
        for _, item in pairs(client.items) do
            if "[" .. item[1] .. "]" == link then return item[7] or {} end
        end
    end
    if not era then
        C_Item.GetItemStats, GetItemStats = GetItemStats, nil
    end
    function C_Item.GetItemQualityColor()
        return 0, 0.44, 0.87, "ff0070dd"
    end
    -- client.owned: how many of an item the player has, by item ID.
    client.owned = {}
    function C_Item.GetItemCount(itemID)
        return client.owned[itemID] or 0
    end
    local waiting = {}
    Item = {
        CreateFromItemID = function(_, itemID)
            return {
                ContinueOnItemLoad = function(_, callback)
                    if client.items[itemID] then
                        callback()
                    else
                        waiting[itemID] = waiting[itemID] or {}
                        table.insert(waiting[itemID], callback)
                    end
                end,
            }
        end,
    }
    ---The server answers for an item that was not loaded.
    function client:loadItem(itemID, item)
        self.items[itemID] = item
        for _, callback in ipairs(waiting[itemID] or {}) do
            callback()
        end
        waiting[itemID] = nil
    end
    -- Tooltips: on Era a script on each, elsewhere the post-calls.
    ItemRefTooltip = newRegion({ name = "ItemRefTooltip", shown = false })
    local postCalls = {}
    Enum = Enum or {}
    Enum.TooltipDataType = { Item = 0 }
    TooltipDataProcessor = not era
            and {
                AddTooltipPostCall = function(kind, callback)
                    assert(kind == Enum.TooltipDataType.Item)
                    postCalls[#postCalls + 1] = callback
                end,
            }
        or nil
    function Region:HasScript(script)
        return era == true or script ~= "OnTooltipSetItem"
    end
    function Region:SetAtlas(atlas)
        self.atlas = atlas
    end
    ---Shows an item's tooltip; nil for one whose item the game does not say.
    function client:itemTooltip(tooltip, itemID)
        if era then
            function tooltip.GetItem()
                return itemID and "Name", itemID and "|Hitem:" .. itemID .. "::::|h[Name]|h"
            end
            for _, hook in ipairs(tooltip.hooks.OnTooltipCleared or {}) do
                hook(tooltip)
            end
            -- Twice, as Era does for a recipe.
            for _ = 1, 2 do
                for _, hook in ipairs(tooltip.hooks.OnTooltipSetItem or {}) do
                    hook(tooltip)
                end
            end
        else
            for _, callback in ipairs(postCalls) do
                callback(tooltip, { id = itemID })
            end
        end
    end

    -- client.modified: shift or ctrl is down; client.linked: what was linked that way.
    client.linked = {}
    function IsModifiedClick()
        return client.modified == true
    end
    function HandleModifiedItemClick(link)
        client.linked[#client.linked + 1] = link
    end

    INSTANCE_RESET_SUCCESS = "%s has been reset."
    function GetServerTime()
        return 1700000000 + math.floor(client.time)
    end
    function GetRealZoneText(instanceID)
        return instanceID and "Zone " .. instanceID or "Azeroth"
    end
    -- client.instanceID: the instance the player is in, nil outside.
    -- client.lootSlots: the links in the open loot window, false for money; client.rolls: those rolled
    -- for, by roll ID.
    client.lootSlots, client.rolls = {}, {}
    function GetNumLootItems()
        return #client.lootSlots
    end
    function GetLootSlotLink(slot)
        return client.lootSlots[slot] or nil
    end
    function GetLootRollItemLink(rollID)
        return client.rolls[rollID]
    end
    -- client.rollCounts: how many of the item are rolled for, by roll ID; one when not set.
    client.rollCounts = {}
    function GetLootRollItemInfo(rollID)
        return 134440, "Name", client.rollCounts[rollID] or 1, 3
    end
    C_CurrencyInfo = {
        -- Like the game: what is zero is left out, and the coins are icons, here a letter.
        GetCoinTextureString = function(amount)
            local parts = {}
            for _, coin in ipairs({ { "g", 10000 }, { "s", 100 }, { "c", 1 } }) do
                local count = math.floor(amount / coin[2])
                amount = amount - count * coin[2]
                if count > 0 then parts[#parts + 1] = count .. coin[1] end
            end
            return table.concat(parts, " ")
        end,
    }
    -- client.lootHistory: per encounter ID the drops with their rolls. Era has a list of items
    -- instead, client.lootItems: { rollID, link, isDone, isMasterLoot, players }, each player as
    -- { name, class, roll type, roll, isWinner, isMe }.
    client.lootHistory, client.lootItems = {}, {}
    C_LootHistory = not era
            and {
                GetSortedDropsForEncounter = function(encounterID)
                    return client.lootHistory[encounterID]
                end,
                GetLootHistoryTime = GetTime,
            }
        or {
            GetNumItems = function()
                return #client.lootItems
            end,
            GetItem = function(index)
                local item = client.lootItems[index]
                return item.rollID, item.link, #item.players, item.isDone == true, nil, item.isMasterLoot == true
            end,
            GetPlayerInfo = function(index, player)
                return unpack(client.lootItems[index].players[player], 1, 6)
            end,
        }
    -- client.sounds: the sound files played. LibSharedMedia asks whether a file exists: here all do.
    client.sounds = {}
    C_UIFileAsset = {
        IsKnownFile = function()
            return true
        end,
    }
    function PlaySoundFile(file)
        if file == client.missingSound then return nil end
        client.sounds[#client.sounds + 1] = file
        return true, #client.sounds
    end
    function SetPortraitTexture(texture, unit)
        texture.portraitOf = unit
    end
    RAID_CLASS_COLORS = {}
    for _, name in ipairs({ "PALADIN", "MAGE", "ROGUE", "PRIEST" }) do
        RAID_CLASS_COLORS[name] = { colorStr = "fff48cba" }
    end
    function tContains(list, value)
        for _, other in ipairs(list) do
            if other == value then return true end
        end
        return false
    end

    C_Map = {
        GetAreaInfo = function(areaID)
            return "Area " .. areaID
        end,
    }
    -- In milliseconds; nothing here takes any time.
    function debugprofilestop()
        return client.time * 1000
    end

    function IsInInstance()
        return client.instanceID ~= nil, client.instanceID and "party" or "none"
    end
    function GetInstanceInfo()
        if client.instanceID then return "Instance", "party", 1, "Normal", 5, 0, false, client.instanceID end
        return "Azeroth", "none", 0, "", 0, 0, false, 0
    end

    -- Global strings and constants the Ace3 GUI reads.
    FONT_COLOR_CODE_CLOSE, NORMAL_FONT_COLOR_CODE = "|r", "|cffffd200"
    NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
    STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    ACCEPT, CANCEL, CLOSE, OKAY, NOT_BOUND, YES, NO = "Accept", "Cancel", "Close", "Okay", "Not Bound", "Yes", "No"

    -- The settings window: every page added, by ID; client.pageNames in the order they came.
    client.categories, client.pageNames = {}, {}
    local nextID = 1
    local function newCategory(frame, name, parent)
        local category = { frame = frame, name = name, parent = parent, ID = nextID }
        nextID = nextID + 1
        function category:GetID()
            return self.ID
        end
        return category
    end
    Settings = {
        RegisterCanvasLayoutCategory = newCategory,
        RegisterCanvasLayoutSubcategory = function(parent, frame, name)
            local category = newCategory(frame, name, parent)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = name
            return category
        end,
        RegisterAddOnCategory = function(category)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = category.name
        end,
        GetCategory = function(id)
            return client.categories[id]
        end,
        OpenToCategory = noop,
    }

    -- client.displays: the display ID per npc ID a model gets; the model says when it is loaded, and
    -- nothing for an npc that is not in it. client.creatures: every npc ID asked for.
    client.displays, client.creatures = {}, {}
    function Region:SetCreature(npcID)
        client.creatures[#client.creatures + 1] = npcID
        self.displayID = client.displays[npcID]
        if self.displayID and self.scripts.OnModelLoaded then self.scripts.OnModelLoaded(self) end
    end
    function Region:GetDisplayInfo()
        return self.displayID
    end
    function Region:SetDesaturated(desaturated)
        self.desaturated = desaturated
    end
    function Region:SetTexCoord(...)
        self.texCoord = { ... }
    end
    function SetPortraitTextureFromCreatureDisplayID(texture, displayID)
        texture.portrait = displayID
    end
    C_Texture = {
        -- Forever's own art (c60) is not on Era.
        GetAtlasInfo = function(atlas)
            if era and atlas:find("c60", 1, true) then return nil end
            return {
                atlas = atlas,
                file = 1,
                width = 95,
                height = 95,
                leftTexCoord = 0,
                rightTexCoord = 1,
                topTexCoord = 0,
                bottomTexCoord = 1,
            }
        end,
    }
    function Region:SetNormalAtlas(atlas)
        self:GetNormalTexture().atlas = atlas
    end

    -- client.timers: pending C_Timer callbacks; client:advance runs the ones that come due.
    client.timers = {}
    C_Timer = {
        After = function(seconds, callback)
            client.timers[#client.timers + 1] = { at = client.time + seconds, callback = callback }
        end,
        NewTicker = function(seconds, callback)
            local timer = { at = client.time + seconds, callback = callback, every = seconds }
            client.timers[#client.timers + 1] = timer
            function timer:Cancel()
                self.cancelled = true
            end
            return timer
        end,
    }

    -- client.printed: every chat line, whether through print or the default chat frame.
    DEFAULT_CHAT_FRAME = newRegion()
    function DEFAULT_CHAT_FRAME:AddMessage(text)
        client.printed[#client.printed + 1] = text
    end
    function print(...)
        client.printed[#client.printed + 1] = table.concat({ tostringall(...) }, " ")
    end

    C_AddOns = {
        GetAddOnMetadata = function(name, key)
            if name == addonName then return toc.metadata[key] end
            return key == "Title" and opts.addons and opts.addons[name] or nil
        end,
        IsAddOnLoaded = function(name)
            local loaded = opts.addons ~= nil and opts.addons[name] ~= nil
            return loaded, loaded
        end,
    }

    SlashCmdList = {}
    hash_SlashCmdList = {}
    _G[addonName .. "DB"] = opts.saved
    UISpecialFrames = {}

    -- The libraries keep themselves in globals; a fresh client starts without any.
    LibStub = nil
    local ns = {}
    for _, file in ipairs(toc.files) do
        Chunk(file, opts.dev == true)(addonName, ns)
    end
    -- client.Addon: the addon object, which is also the namespace the client hands its files.
    client.Addon = ns

    ---Delivers an event to every frame registered for it.
    function client:fire(event, ...)
        for _, frame in ipairs(self.frames) do
            if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
        end
        return self
    end

    ---Moves the clock on in steps of a tenth of a second: each step runs the timers that came due (a
    ---timer set by another one too) and draws a frame, so every shown frame's OnUpdate runs.
    function client:advance(seconds)
        local till = self.time + seconds
        while self.time < till - 0.001 do
            self.time = math.min(till, self.time + 0.1)
            local due = {}
            for i = #self.timers, 1, -1 do
                local timer = self.timers[i]
                if timer.cancelled then
                    table.remove(self.timers, i)
                elseif timer.at <= self.time + 0.001 then
                    table.insert(due, 1, timer)
                    if timer.every then
                        timer.at = timer.at + timer.every
                    else
                        table.remove(self.timers, i)
                    end
                end
            end
            for _, timer in ipairs(due) do
                timer.callback()
            end
            for _, frame in ipairs(self.frames) do
                local onUpdate = frame.scripts.OnUpdate
                if frame.shown and onUpdate then onUpdate(frame, 0.1) end
            end
        end
        return self
    end

    ---What the client does at login: ADDON_LOADED, PLAYER_LOGIN, then the loading screen ends.
    function client:login()
        self:fire("ADDON_LOADED", "SomeOtherAddon")
        self:fire("ADDON_LOADED", addonName)
        self.loggedIn = true
        self:fire("PLAYER_LOGIN")
        self:fire("PLAYER_ENTERING_WORLD", true, false)
        return self:advance(1)
    end

    ---Goes through a loading screen into an instance, or out of one (nil).
    function client:enter(instanceID)
        self.instanceID = instanceID
        return self:fire("PLAYER_ENTERING_WORLD", false, false)
    end

    function client:logout()
        return self:fire("PLAYER_LOGOUT")
    end

    ---Runs a line of the addon's slash command the way the chat box does; `command` picks another
    ---of its commands (the alias), the addon's own name by default.
    function client:slash(message, command)
        SlashCmdList["ACECONSOLE_" .. (command or addonName):upper()](message)
        return self:advance(0.5)
    end

    function client:printedContains(text)
        for _, line in ipairs(self.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end

    return client
end

function Saved()
    return _G[TOC_SAVED]
end
