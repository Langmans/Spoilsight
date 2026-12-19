-- A run that goes on after a /reload or a logout in the dungeon (Core\Run.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES, MONASTERY = 3065, 189
local CHOKER = 270227
local HOUR = 3600

---@param opts table? NewClient options
---@return table client
local function newClient(opts)
    local client = lootAddons.clientWith({ fdj = true, atlasloot = true }, opts)
    client.Addon.db.profile.onEnter = "minimized"
    return client
end

---A run with the first boss dead and one drop, the window open.
---@param opts table? NewClient options
---@return table client
local function runWithAKill(opts)
    local client = newClient(opts):enter(HALL_OF_THANES)
    client.Addon:GetRun().minimized = false
    client:fire("ENCOUNTER_START", 9001, "Faldrim Anvilmar", 1, 5)
    client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
    client:fire("CHAT_MSG_LOOT", "You receive loot: |cff0070dd|Hitem:" .. CHOKER .. "::::|h[Choker]|h|r.")
    return client
end

---Logs out and comes back, as a /reload does too.
---@param client table
---@param later number? seconds before the player is back
---@param opts table? NewClient options
---@return table client the new one, not in a dungeon yet
local function reload(client, later, opts)
    client:logout()
    opts = opts or {}
    opts.saved = CopyTable(Saved())
    local after = newClient(opts)
    after.time = client.time + (later or 5)
    return after
end

describe("a run after a reload", function()
    after_each(lootAddons.remove)

    for name, era in pairs(CLIENTS) do
        it("goes on with its kills, drops and window: " .. name, function()
            local before = runWithAKill({ era = era })
            local wanted = CopyTable(before.Addon:GetRun())
            local client = reload(before, 5, { era = era }):enter(HALL_OF_THANES)
            local run = client.Addon:GetRun()
            for _, key in ipairs({ "killed", "kills", "drops", "encounters", "current", "open", "minimized" }) do
                assert.are.same(wanted[key], run[key])
            end
            assert.are.same({}, client.errors)
        end)
    end

    it("also when the player closed the window", function()
        local before = runWithAKill()
        before.Addon:ToggleWindow()
        local client = reload(before):enter(HALL_OF_THANES)
        assert.is_false(client.Addon:GetRun().open)
        assert.are.same({ true }, client.Addon:GetRun().killed)
    end)

    it("starts over after an hour, or in another dungeon", function()
        local client = reload(runWithAKill(), HOUR + 1):enter(HALL_OF_THANES)
        assert.are.same({}, client.Addon:GetRun().killed)
        client = reload(runWithAKill()):enter(MONASTERY)
        assert.are.same({}, client.Addon:GetRun().killed)
    end)

    it("is still there after a reload outside, and after two", function()
        local client = reload(runWithAKill())
        client:enter(nil)
        client = reload(client):enter(HALL_OF_THANES)
        assert.are.same({ true }, client.Addon:GetRun().killed)
    end)

    it("starts over when a dead boss is pulled again", function()
        local client = reload(runWithAKill()):enter(HALL_OF_THANES)
        client:fire("ENCOUNTER_START", 9001, "Faldrim Anvilmar", 1, 5)
        assert.are.same({}, client.Addon:GetRun().killed)
        assert.are.same({}, client.Addon:GetRun().drops)
    end)

    it("starts over when the dungeon was reset, reloaded or not", function()
        local message = "Zone " .. HALL_OF_THANES .. " has been reset."
        local client = runWithAKill()
        client:enter(nil)
        client:fire("CHAT_MSG_SYSTEM", "Zone 1 has been reset.")
        client:fire("CHAT_MSG_SYSTEM", SECRET)
        client:enter(HALL_OF_THANES)
        assert.are.same({ true }, client.Addon:GetRun().killed)
        client:enter(nil)
        client:fire("CHAT_MSG_SYSTEM", message)
        client:enter(HALL_OF_THANES)
        assert.are.same({}, client.Addon:GetRun().killed)

        client = reload(runWithAKill()):enter(nil)
        client:fire("CHAT_MSG_SYSTEM", message)
        client:enter(HALL_OF_THANES)
        assert.are.same({}, client.Addon:GetRun().killed)
        assert.are.same({}, client.errors)
    end)
end)
