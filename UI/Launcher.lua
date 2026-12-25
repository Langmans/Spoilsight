local _, ns = ...

-- The addon as a LibDataBroker launcher: for displays such as Titan Panel and ElvUI's datatexts, and
-- as a button on the minimap through LibDBIcon.

---@type Addon
local Addon = ns
local L = Addon.L

local ICON = C_AddOns.GetAddOnMetadata(Addon.NAME, "IconTexture") --[[@as string]]

---A right-click is for the options, any other for the loot window in a dungeon and the list of
---dungeons outside one.
---@param _ Frame? the display's
---@param button string
local function OnClick(_, button)
    local run = Addon:GetRun()
    if button == "RightButton" then
        Addon:OpenOptions()
    elseif run and not run.away then
        Addon:ToggleWindow()
    else
        Addon:ToggleDungeons()
    end
end

---@param tooltip GameTooltip
local function OnTooltipShow(tooltip)
    tooltip:AddLine(Addon.NAME)
    tooltip:AddLine(L.LAUNCHER_CLICK, 1, 1, 1)
    tooltip:AddLine(L.LAUNCHER_RIGHT_CLICK, 1, 1, 1)
end

---Shows or hides the button as the profile has it, at its place.
function Addon:UpdateMinimapButton()
    LibStub("LibDBIcon-1.0"):Refresh(Addon.NAME, self.db.profile.minimap)
end

function Addon:SetupLauncher()
    local launcher = LibStub("LibDataBroker-1.1"):NewDataObject(Addon.NAME, {
        type = "launcher",
        label = Addon.NAME,
        icon = ICON,
        OnClick = OnClick,
        OnTooltipShow = OnTooltipShow,
    })
    LibStub("LibDBIcon-1.0"):Register(Addon.NAME, launcher, self.db.profile.minimap)
end

---@return table
function Addon:MinimapOption()
    return {
        type = "toggle",
        name = L.MINIMAP,
        desc = L.MINIMAP_DESC,
        order = 11,
        get = function()
            return not self.db.profile.minimap.hide
        end,
        ---@param _ table AceConfig's info
        ---@param show boolean
        set = function(_, show)
            self.db.profile.minimap.hide = not show
            self:UpdateMinimapButton()
        end,
    }
end
