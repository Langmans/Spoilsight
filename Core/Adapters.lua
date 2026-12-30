local _, ns = ...

-- What every kind of adapter for another addon has in common: the loot and rate sources, the
-- upgrade addons, the favourites, the styles and the class checks. The lists are LibAskAround's;
-- here is what Spoilsight adds: its log, its settings, and who is there for which client.

---@type Addon
local Addon = ns
local L = Addon.L
local lib = LibStub("LibAskAround-1.0") --[[@as LibAskAround]]

---A list of one kind of adapter. What breaks in one goes to the log.
---@param topic string the category in the log
---@param setting string? the profile's field with the key of the chosen one, for a kind that has one
---@return LibAskAroundList
function Addon.NewAdapters(topic, setting)
    ---@type LibAskAroundOptions
    local options = {
        onError = function(adapter, question, message)
            Addon.Log(topic, adapter.key .. " " .. question, message)
        end,
    }
    if setting then
        options.getChoice = function()
            return (Addon.db.profile --[[@as table<string, string>]])[setting]
        end
        ---@param key string
        options.setChoice = function(key)
            local profile = Addon.db.profile --[[@as table<string, string>]]
            profile[setting] = key
        end
    end
    return lib:New(options)
end

---Adds an adapter to a list, after those that were there. On Era, one whose addon is only there for
---Forever is left out.
---@param adapters LibAskAroundList
---@param adapter SpoilsightAdapter
function Addon.AddAdapter(adapters, adapter)
    if adapter.forever and Addon.isEra then return end
    adapters:Add(adapter)
end

---A checkbox for one adapter: grey, with what to install, when its addon is not there.
---@param adapters LibAskAroundList
---@param adapter SpoilsightAdapter
---@param option LibAskAroundToggle its texts are added here
---@return table
function Addon.AdapterToggle(adapters, adapter, option)
    option.missing = L.SOURCE_MISSING
    option.desc = adapter.addon and L.SOURCE_INSTALL:format(adapter.addon)
    return adapters:Toggle(adapter, option)
end
