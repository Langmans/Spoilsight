local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles.

---@type Addon
local Addon = ns
local L = Addon.L

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 520
local MIN_WIDTH, MIN_HEIGHT = 460, 400
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---Why a choice cannot be used now; nil for one that can, and for one this client never has.
---@param choice SpoilsightChoice
---@return string?
local function MissingReason(choice)
    if choice.IsUsable() or not choice.WhyMissing then return nil end
    return choice.WhyMissing()
end

---A dropdown of things that other addons bring: those that can be used now, and in grey at the end
---those the player could get. A dropdown cannot disable one entry, so a click on a grey one is
---ignored.
---@param option SpoilsightChoiceOption
---@return table
function Addon.ChoiceOption(option)
    local choices = option.choices
    return {
        type = "select",
        name = option.name,
        desc = option.desc,
        order = option.order,
        width = 1.5,
        values = function()
            local values = {}
            for _, entry in ipairs(option.always) do
                values[entry.key] = entry.name
            end
            for _, choice in ipairs(choices) do
                local reason = MissingReason(choice)
                if reason then
                    values[choice.key] = "|cff808080" .. choice.name .. " " .. reason .. "|r"
                elseif choice.IsUsable() then
                    values[choice.key] = choice.name
                end
            end
            return values
        end,
        sorting = function()
            local keys = {}
            for i, entry in ipairs(option.always) do
                keys[i] = entry.key
            end
            for _, choice in ipairs(choices) do
                if choice.IsUsable() then keys[#keys + 1] = choice.key end
            end
            for _, choice in ipairs(choices) do
                if MissingReason(choice) then keys[#keys + 1] = choice.key end
            end
            return keys
        end,
        get = option.get,
        ---@param _ table AceConfig's info
        ---@param value string
        set = function(_, value)
            for _, choice in ipairs(choices) do
                if choice.key == value and not choice.IsUsable() then return end
            end
            option.set(value)
        end,
    }
end

---@return table
function Addon:GetOptionsTable()
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = {
            general = {
                type = "group",
                name = L.GENERAL,
                order = 1,
                args = {
                    desc = { type = "description", name = L.GENERAL_DESC, order = 1 },
                    onEnter = {
                        type = "select",
                        name = L.ON_ENTER,
                        desc = L.ON_ENTER_DESC,
                        order = 2,
                        width = 1.5,
                        values = {
                            [Addon.enterModes.minimized] = L.ENTER_MINIMIZED,
                            [Addon.enterModes.wanted] = L.ENTER_WANTED,
                            [Addon.enterModes.open] = L.ENTER_OPEN,
                            [Addon.enterModes.closed] = L.ENTER_CLOSED,
                        },
                        sorting = {
                            Addon.enterModes.minimized,
                            Addon.enterModes.wanted,
                            Addon.enterModes.open,
                            Addon.enterModes.closed,
                        },
                        get = function()
                            return Addon.db.profile.onEnter
                        end,
                        ---@param _ table AceConfig's info
                        ---@param value string
                        set = function(_, value)
                            local profile = Addon.db.profile
                            profile.onEnter = value
                        end,
                    },
                    style = Addon:StyleOption(),
                    portraits = Addon:PortraitOption(),
                    grow = Addon:GrowOption(),
                    rollHelp = Addon:RollHelpOption(),
                    dungeons = Addon:DungeonsOption(),
                    -- Only in a copy straight from the repository (Core\Dev.lua).
                    dev = Addon.DevOptions and Addon:DevOptions() or nil,
                },
            },
            sources = Addon:SourceOptions(),
            fit = Addon:FitOptions(),
            wishes = Addon:WishOptions(),
            profiles = ProfileOptions(),
        },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, function()
        return self:GetOptionsTable()
    end)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    -- Every other tab becomes a page under it, in the window's order.
    ---@type table<string, { name: string, order: number }>
    local tabs = self:GetOptionsTable().args
    ---@type string[]
    local keys = {}
    for key in pairs(tabs) do
        if key ~= "general" then keys[#keys + 1] = key end
    end
    ---@param a string
    ---@param b string
    table.sort(keys, function(a, b)
        return tabs[a].order < tabs[b].order
    end)
    for _, key in ipairs(keys) do
        dialog:AddToBlizOptions(addonName, tabs[key].name, addonName, key)
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end
