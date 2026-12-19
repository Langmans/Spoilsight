local _, ns = ...

-- What every kind of adapter for another addon has in common: the loot and rate sources, the
-- upgrade addons, the favourites, the styles and the class checks. An adapter has a key, a name and
-- IsUsable; a list of them knows which can be used, calls them so that one that breaks costs only
-- its own answer, and makes the options to choose from them.

---@type Addon
local Addon = ns
local L = Addon.L

local AUTO, NONE = "auto", "none"

---@class SpoilsightAdapters
local Adapters = {}
Adapters.__index = Adapters

---A list of one kind of adapter.
---@param topic string the category in the log
---@param setting string? the profile's field with the key of the chosen one, for a kind that has one
---@param missing string? what to say in the options of one that is not there; nil leaves it out
---@return SpoilsightAdapters
function Addon.NewAdapters(topic, setting, missing)
    return setmetatable({ topic = topic, setting = setting, missing = missing, list = {} }, Adapters)
end

---Adds an adapter, after those that were there. On Era, one whose addon is only there for Forever is
---left out.
---@param adapter SpoilsightAdapter
function Adapters:Add(adapter)
    if adapter.forever and Addon.isEra then return end
    self.list[#self.list + 1] = adapter
end

---@param adapters SpoilsightAdapters
---@param adapter SpoilsightAdapter
---@param name string
---@param ok boolean
---@param ... SpoilsightAnswer what the call gave, or the error
---@return boolean ok
---@return SpoilsightAnswer ...
local function Checked(adapters, adapter, name, ok, ...)
    ---@diagnostic disable-next-line: unknown-return-type
    if ok then return true, ... end
    Addon.Log(adapters.topic, adapter.key .. " " .. name, tostring((...)))
    return false
end

---Calls a function of an adapter. When its addon breaks, that goes to the log and nothing comes back.
---@param adapter SpoilsightAdapter
---@param name string
---@param ... SpoilsightAnswer|function
---@return boolean ok
---@return SpoilsightAnswer ... what the function gives
function Adapters:Call(adapter, name, ...)
    local functions = adapter --[[@as table<string, fun(...): SpoilsightAnswer ...>]]
    return Checked(self, adapter, name, pcall(functions[name], ...))
end

---Whether the adapter's addon is there and can be asked.
---@param adapter SpoilsightAdapter
---@return boolean
function Adapters:IsUsable(adapter)
    local _, isUsable = self:Call(adapter, "IsUsable")
    return isUsable and true or false
end

---@param key string?
---@return SpoilsightAdapter?
function Adapters:Find(key)
    for _, adapter in ipairs(self.list) do
        if adapter.key == key then return adapter end
    end
    return nil
end

---The player's choice: a key, automatic, or none. Automatic too when the chosen addon is gone.
---@return string
function Adapters:Choice()
    local saved = (Addon.db.profile --[[@as table<string, string>]])[self.setting]
    local chosen = self:Find(saved)
    if saved == NONE or chosen and self:IsUsable(chosen) then return saved end
    return AUTO
end

---The adapter that counts now: the chosen one, else the first that can be used.
---@return SpoilsightAdapter?
function Adapters:Current()
    local choice = self:Choice()
    if choice == NONE then return nil end
    for _, adapter in ipairs(self.list) do
        if (choice == AUTO or choice == adapter.key) and self:IsUsable(adapter) then return adapter end
    end
    return nil
end

---Why an adapter cannot be used now; nil for one that can, and for one this client never has.
---@param adapter SpoilsightAdapter
---@return string?
function Adapters:MissingReason(adapter)
    if self:IsUsable(adapter) then return nil end
    if adapter.WhyMissing then return adapter.WhyMissing() end
    return self.missing
end

---A dropdown to choose one: first automatic and none when the kind has those, then what can be used
---now, and in grey at the end what the player could get. A dropdown cannot disable one entry, so a
---click on a grey one is ignored.
---@param option SpoilsightAdapterOption
---@return table
function Adapters:Dropdown(option)
    return {
        type = "select",
        name = option.name,
        desc = option.desc,
        order = option.order,
        width = 1.5,
        values = function()
            local values = { [AUTO] = option.auto, [NONE] = option.none }
            for _, adapter in ipairs(self.list) do
                local reason = self:MissingReason(adapter)
                if reason then
                    values[adapter.key] = "|cff808080" .. adapter.name .. " " .. reason .. "|r"
                elseif self:IsUsable(adapter) then
                    values[adapter.key] = adapter.name
                end
            end
            return values
        end,
        sorting = function()
            local keys = { option.auto and AUTO }
            if option.none then keys[#keys + 1] = NONE end
            for _, adapter in ipairs(self.list) do
                if self:IsUsable(adapter) then keys[#keys + 1] = adapter.key end
            end
            for _, adapter in ipairs(self.list) do
                if self:MissingReason(adapter) then keys[#keys + 1] = adapter.key end
            end
            return keys
        end,
        get = function()
            if option.auto then return self:Choice() end
            local current = self:Current()
            return current and current.key
        end,
        ---@param _ table AceConfig's info
        ---@param key string
        set = function(_, key)
            local chosen = self:Find(key)
            if chosen and not self:IsUsable(chosen) then return end
            local profile = Addon.db.profile --[[@as table<string, string>]]
            profile[self.setting] = key
            option.OnChanged()
        end,
    }
end

---A checkbox for one adapter: grey, with what to install, when its addon is not there.
---@param adapter SpoilsightAdapter
---@param order integer
---@param IsOn fun(): boolean
---@param SetOn fun(on: boolean)
---@return table
function Adapters:Toggle(adapter, order, IsOn, SetOn)
    local isUsable = self:IsUsable(adapter)
    return {
        type = "toggle",
        name = isUsable and adapter.name or adapter.name .. " " .. L.SOURCE_MISSING,
        desc = not isUsable and adapter.addon and L.SOURCE_INSTALL:format(adapter.addon) or nil,
        order = order,
        width = "full",
        disabled = not isUsable,
        get = function()
            return isUsable and IsOn()
        end,
        ---@param _ table AceConfig's info
        ---@param value boolean
        set = function(_, value)
            SetOn(value)
        end,
    }
end
