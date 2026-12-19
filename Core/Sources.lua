local _, ns = ...

-- The loot and rate sources. A loot source says which items a boss drops, a rate source how likely
-- each one is. Every source the player has checked and whose addon is installed is asked; a boss's
-- items are merged by itemID, the first source in the player's order winning, and each item's
-- chance comes from the first rate source that has a solid one. The adapters are in Sources\.

---@type Addon
local Addon = ns

local SOLID_KILLS = 20 -- a chance on fewer kills gives way to another source's

---The two kinds of source.
Addon.sourceKinds = { loot = "loot", rate = "rate" }

---kind -> the registered adapters, in no order.
---@type table<string, SpoilsightSource[]>
local registered = { loot = {}, rate = {} }

---A boss's key -> the merged loot, made once until a setting changes.
---@type table<number|string, SpoilsightBossLoot|false>
local cache = {}

---Forgets the merged loot, after a setting or the profile changed, and shows it anew.
function Addon:ForgetLoot()
    wipe(cache)
    self:UpdateWindow()
    self:RecountDungeons()
end

---Adds a source. `priority` gives the default order, lowest first. On Era, one whose addon is only
---there for Forever is left out.
---@param kind string a value of Addon.sourceKinds
---@param source SpoilsightSource
function Addon:RegisterSource(kind, source)
    if source.forever and Addon.isEra then return end
    local list = registered[kind]
    list[#list + 1] = source
    wipe(cache)
end

---The player's settings for one kind of source.
---@param kind string
---@return SpoilsightSourceSettings
local function Settings(kind)
    return Addon.db.profile.sources[kind]
end

---The sources of a kind in the player's order: those in the saved order first, then the rest by
---their priority.
---@param kind string
---@return SpoilsightSource[]
function Addon:GetSources(kind)
    local rank = {}
    for i, key in ipairs(Settings(kind).order) do
        rank[key] = i
    end
    local list = {}
    for i, source in ipairs(registered[kind]) do
        list[i] = source
    end
    ---@param a SpoilsightSource
    ---@param b SpoilsightSource
    table.sort(list, function(a, b)
        local ra, rb = rank[a.key], rank[b.key]
        if ra or rb then return (ra or math.huge) < (rb or math.huge) end
        return a.priority < b.priority
    end)
    return list
end

---A source's name, as the options and the tooltips show it; its key when there is no such source.
---@param kind string
---@param key string
---@return string
function Addon:GetSourceName(kind, key)
    for _, source in ipairs(registered[kind]) do
        if source.key == key then return source.name end
    end
    return key
end

---@param kind string
---@param key string
---@return boolean
function Addon:IsSourceOn(kind, key)
    return not Settings(kind).off[key]
end

---@param kind string
---@param key string
---@param on boolean
function Addon:SetSourceOn(kind, key, on)
    Settings(kind).off[key] = not on or nil
    self:ForgetLoot()
end

-- Every call into a source is in a pcall, so a source whose addon changed is left out with a line in
-- the log rather than breaking the window.

---Logs a source's error.
---@param source SpoilsightSource
---@param what string
---@param problem string|table|nil the error pcall caught
local function Failed(source, what, problem)
    Addon.Log("sources", source.key .. " " .. what, tostring(problem))
end

---@param source SpoilsightSource
---@return boolean
local function IsAvailable(source)
    local ok, available = pcall(source.IsAvailable)
    if not ok then Failed(source, "IsAvailable", available) end
    return ok and available == true
end

---Moves a source one place up (-1) or down (+1) in the order, past those that are not installed;
---the whole order is saved.
---@param kind string
---@param key string
---@param step integer
function Addon:MoveSource(kind, key, step)
    local sources = self:GetSources(kind)
    local order, from = {}, nil
    for i, source in ipairs(sources) do
        order[i] = source.key
        if source.key == key then from = i end
    end
    local to = from and from + step
    while to and sources[to] and not IsAvailable(sources[to]) do
        to = to + step
    end
    if not from or not sources[to] then return end
    order[from], order[to] = order[to], order[from]
    Settings(kind).order = order
    self:ForgetLoot()
end

---A boss as a loot source knows it, when the answer has the right shape.
---@param source SpoilsightSource
---@param key number|string
---@return SpoilsightFoundBoss?
local function FoundBoss(source, key)
    local ok, found = pcall(source.GetBoss --[[@as fun(key: number|string): SpoilsightFoundBoss?]], key)
    if not ok then
        Failed(source, "GetBoss", found)
        return nil
    end
    if type(found) == "table" and type(found.items) == "table" then return found end
    return nil
end

---An item's chance as a rate source knows it: chance, drops and kills, each a number or nil.
---@param source SpoilsightSource
---@param npcID number
---@param itemID number
---@return number? chance
---@return number? drops
---@return number? kills
local function Chance(source, npcID, itemID)
    local ok, chance, drops, kills =
        pcall(source.GetChance --[[@as fun(npcID: number, itemID: number): number?, number?, number?]], npcID, itemID)
    if not ok then Failed(source, "GetChance", chance) end
    if not ok or type(chance) ~= "number" then return nil end
    return chance, type(drops) == "number" and drops or nil, type(kills) == "number" and kills or nil
end

---The sources of a kind the player wants and has installed, in order.
---@param kind string
---@return SpoilsightSource[]
local function Usable(kind)
    local list = {}
    for _, source in ipairs(Addon:GetSources(kind)) do
        if Addon:IsSourceOn(kind, source.key) and IsAvailable(source) then list[#list + 1] = source end
    end
    return list
end

---Whether a chance rests on too few kills to say much. A source that gives no kills is trusted.
---@param kills number?
---@return boolean
function Addon.IsThin(kills)
    return kills ~= nil and kills < SOLID_KILLS
end

---The chance of each item, from the first rate source with a solid one; else the first thin one.
---@param npcID number
---@param items SpoilsightLootItem[]
local function AddChances(npcID, items)
    local sources = Usable(Addon.sourceKinds.rate)
    for _, item in ipairs(items) do
        for _, source in ipairs(sources) do
            local chance, drops, kills = Chance(source, npcID, item.itemID)
            local thin = Addon.IsThin(kills)
            if chance and not (thin and item.chance) then
                item.chance, item.drops, item.kills, item.rateSource = chance, drops, kills, source.key
                if not thin then break end
            end
        end
    end
end

---A source whose addon is not installed: greyed out, with what to look for.
---@param source SpoilsightSource
---@param order integer
---@return table
local function MissingOption(source, order)
    local L = Addon.L
    return {
        type = "toggle",
        name = source.name .. " " .. L.SOURCE_MISSING,
        desc = L.SOURCE_INSTALL:format(source.addon),
        order = order,
        width = "full",
        disabled = true,
        get = function()
            return false
        end,
    }
end

---The options of one kind of source: per installed source a checkbox and buttons to move it up or
---down the order, and below those the ones the player could install.
---@param kind string
---@param name string
---@param order integer
---@return table
local function KindOptions(kind, name, order)
    local L = Addon.L
    local args = {}
    ---@type SpoilsightSource[]
    local sources = {}
    for i, source in ipairs(Addon:GetSources(kind)) do
        if IsAvailable(source) then
            sources[#sources + 1] = source
        else
            args[source.key] = MissingOption(source, 100 + i)
        end
    end
    for i, source in ipairs(sources) do
        local key = source.key
        args[key] = {
            type = "toggle",
            name = source.name,
            order = i * 3,
            width = 1.4,
            get = function()
                return Addon:IsSourceOn(kind, key)
            end,
            ---@param _ table AceConfig's info
            ---@param value boolean
            set = function(_, value)
                Addon:SetSourceOn(kind, key, value)
            end,
        }
        args[key .. "Up"] = {
            type = "execute",
            name = L.MOVE_UP,
            order = i * 3 + 1,
            width = 0.5,
            disabled = i == 1,
            func = function()
                Addon:MoveSource(kind, key, -1)
            end,
        }
        args[key .. "Down"] = {
            type = "execute",
            name = L.MOVE_DOWN,
            order = i * 3 + 2,
            width = 0.5,
            disabled = i == #sources,
            func = function()
                Addon:MoveSource(kind, key, 1)
            end,
        }
    end
    return { type = "group", inline = true, name = name, order = order, args = args }
end

---The Sources tab of the options.
---@return table
function Addon:SourceOptions()
    local L = self.L
    return {
        type = "group",
        name = L.SOURCES,
        order = 10,
        args = {
            desc = { type = "description", name = L.SOURCES_DESC, order = 1 },
            loot = KindOptions(Addon.sourceKinds.loot, L.SOURCES_LOOT, 2),
            rate = KindOptions(Addon.sourceKinds.rate, L.SOURCES_RATE, 3),
            follow = {
                type = "toggle",
                name = L.FOLLOW,
                desc = L.FOLLOW_DESC,
                order = 4,
                width = "full",
                get = function()
                    return Addon.db.profile.followSources
                end,
                ---@param _ table AceConfig's info
                ---@param value boolean
                set = function(_, value)
                    local profile = Addon.db.profile
                    profile.followSources = value
                    Addon:FollowInSources()
                end,
            },
        },
    }
end

---The bosses of an instance, from the first usable loot source that knows it.
---@param instanceID integer
---@return SpoilsightDungeon?
function Addon:GetDungeon(instanceID)
    for _, source in ipairs(Usable(Addon.sourceKinds.loot)) do
        if source.GetDungeon then
            local ok, dungeon = pcall(source.GetDungeon, instanceID)
            if not ok then
                Failed(source, "GetDungeon", dungeon)
            elseif type(dungeon) == "table" and type(dungeon.bosses) == "table" and dungeon.bosses[1] then
                return dungeon
            end
        end
    end
    return nil
end

---Every dungeon the loot sources know. A next source only adds those of which no boss is in an
---earlier one's, as each has names of its own for the same dungeon.
---@return SpoilsightListedDungeon[]
function Addon:GetDungeons()
    ---@type SpoilsightListedDungeon[]
    local list = {}
    ---@type table<number|string, true>
    local known = {}
    for _, source in ipairs(Usable(Addon.sourceKinds.loot)) do
        local ok, dungeons = pcall(source.GetDungeons --[[@as fun(): SpoilsightListedDungeon[] ]])
        if not ok then Failed(source, "GetDungeons", dungeons) end
        local first = #list + 1
        for _, dungeon in ipairs(ok and dungeons or {}) do
            local isNew = true
            for _, boss in ipairs(dungeon.bosses) do
                isNew = isNew and not known[boss.key]
            end
            if isNew and #dungeon.bosses > 0 then list[#list + 1] = dungeon end
        end
        for i = first, #list do
            for _, boss in ipairs(list[i].bosses) do
                known[boss.key] = true
            end
        end
    end
    return list
end

---The name of an encounter's boss, as the first source that knows the encounter has it.
---@param encounterID integer
---@return string?
function Addon:GetEncounterBoss(encounterID)
    for _, source in ipairs(Usable(Addon.sourceKinds.loot)) do
        if source.GetEncounter then
            local ok, name = pcall(source.GetEncounter, encounterID)
            if not ok then
                Failed(source, "GetEncounter", name)
            elseif type(name) == "string" then
                return name
            end
        end
    end
    return nil
end

---Opens the source's own window at an item.
---@param item SpoilsightLootItem
function Addon:OpenItem(item)
    for _, source in ipairs(registered.loot) do
        if source.key == item.opener and source.OpenItem then
            local ok, problem = pcall(source.OpenItem, item.itemID)
            if not ok then Failed(source, "OpenItem", problem) end
        end
    end
end

---The sources whose window has the hook, and the boss each window was last put at.
---@type table<string, true>, table<string, number|string>
local hooked, shownAt = {}, {}

---The boss the sources' windows should be at; nil when they are to be left alone.
---@return number|string?
local function BossToShow()
    local run = Addon:GetShownRun()
    if not Addon.db.profile.followSources or not run or run.away then return nil end
    return run.dungeon.bosses[run.current].key
end

---@param source SpoilsightSource
local function ShowBoss(source)
    local key = BossToShow()
    if not key or not Addon:IsSourceOn(Addon.sourceKinds.loot, source.key) then return end
    shownAt[source.key] = key
    local ok, problem = pcall(source.ShowBoss --[[@as fun(key: number|string)]], key)
    if not ok then Failed(source, "ShowBoss", problem) end
end

---A source's own window, when it has one that can follow.
---@param source SpoilsightSource
---@return Frame?
local function WindowOf(source)
    if not source.GetWindow then return nil end
    local ok, window = pcall(source.GetWindow)
    return ok and window or nil
end

---Puts the sources' own windows at the run's boss: an open one now, a closed one each time the player
---opens it. It opens none itself.
function Addon:FollowInSources()
    local key = BossToShow()
    if not key then return end
    for _, source in ipairs(Usable(Addon.sourceKinds.loot)) do
        local window = WindowOf(source)
        if window then
            if not hooked[source.key] then
                hooked[source.key] = true
                window:HookScript("OnShow", function()
                    ShowBoss(source)
                end)
            end
            if window:IsShown() and shownAt[source.key] ~= key then ShowBoss(source) end
        end
    end
end

---A boss's loot from every usable loot source, merged by itemID, with the drop chances; nil when
---no source knows the boss.
---@param key number|string its npcID, or its name when the source of the list has none
---@return SpoilsightBossLoot?
function Addon:GetBossLoot(key)
    if cache[key] ~= nil then return cache[key] or nil end
    local boss = { key = key, items = {} }
    local byID = {}
    for _, source in ipairs(Usable(Addon.sourceKinds.loot)) do
        local found = FoundBoss(source, key)
        if found then
            boss.name = boss.name or found.name
            boss.dungeon = boss.dungeon or found.dungeon
            for _, itemID in ipairs(found.items) do
                if type(itemID) == "number" then
                    local item = byID[itemID]
                    if not item then
                        item = { itemID = itemID, source = source.key, sources = {} }
                        byID[itemID] = item
                        boss.items[#boss.items + 1] = item
                    end
                    item.sources[source.key] = true
                    if source.OpenItem and not item.opener then item.opener = source.key end
                end
            end
        end
    end
    if #boss.items == 0 then
        cache[key] = false
        return nil
    end
    if type(key) == "number" then AddChances(key, boss.items) end
    cache[key] = boss
    return boss
end
