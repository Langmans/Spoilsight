-- What the others in the group roll: at the group frames, at the roll window, and the sound for a need
-- on what somebody cannot use (Core\GroupRolls.lua, Core\Needs.lua, UI\GroupRolls.lua, UI\RollFaces.lua).

local CHOKER, BRACERS, HELM, CHEST, PATTERN, CLOTH = 270227, 271096, 252512, 271099, 270230, 2589
local BOSS = 2732
local GAME, ELVUI, ELLESMERE = "GroupLootFrame1", "ElvUI_LootRollFrame1", "EllesmereUILootRolls"
local NEED, NEED_OFFSPEC, GREED, NO_ROLL, PASS = 0, 1, 3, 4, 5
local STEALING, MURLOC = 540560, 556000
local GOLD, RED, ORANGE = "gold", "red", "orange"

---@param itemID integer
---@return string
local function linkOf(itemID)
    return "|cff0070dd|Hitem:" .. itemID .. "::::|h[Name]|h|r"
end

---A mage in a group with a warrior and a priest.
---@param opts table? NewClient options
---@return table client
local function newClient(opts)
    opts = opts or {}
    opts.class = "MAGE"
    local client = NewClient(opts)
    client:login()
    client.items[CLOTH] = { "Linen Cloth", "Tradeskill", "Cloth", "INVTYPE_NON_EQUIP_IGNORE", 7, 5 }
    client.group = {
        { "WARRIOR", 60, name = "Thorgar", surname = not opts.era and "Stone" or nil },
        { "PRIEST", 60, name = "Lumina", surname = not opts.era and "Vale" or nil },
    }
    return client
end

---A group frame as an addon or the game has it.
---@param name string
---@param unit string
---@param centerX number?
---@return table
local function groupFrame(name, unit, centerX)
    local frame = CreateFrame("Button", name)
    frame.unit, frame.centerX = unit, centerX
    return frame
end

---A drop in the loot history; the choices are { state, roll, isWinner } for party1, party2 and so on.
---@param client table
---@param key integer
---@param itemID integer
---@param choices table[]
---@param fields table? of the drop
---@return table drop
local function drop(client, key, itemID, choices, fields)
    local drops = client.lootHistory[BOSS] or {}
    client.lootHistory[BOSS] = drops
    local new = { lootListKey = key, itemHyperlink = linkOf(itemID), startTime = client.time, duration = 60 }
    new.rollInfos = {}
    for i, choice in ipairs(choices) do
        local member = client.group[i]
        new.rollInfos[i] = {
            playerName = member.name .. " " .. member.surname,
            playerGUID = "Player-" .. i,
            playerClass = member[1],
            isSelf = false,
            state = choice[1],
            roll = choice[2],
            isWinner = choice[3] == true,
        }
        if choice[3] then new.winner = new.rollInfos[i] end
    end
    for field, value in pairs(fields or {}) do
        new[field] = value
    end
    local place = #drops + 1
    for i, old in ipairs(drops) do
        if old.lootListKey == key and old.itemHyperlink == new.itemHyperlink then
            place, new.startTime = i, old.startTime
        end
    end
    drops[place] = new
    client:fire("LOOT_HISTORY_UPDATE_DROP", BOSS, key):advance(0.1)
    return new
end

---What a badge shows: its choice, the number, and the colour of its mark.
---@param badge table
---@return string
local function read(badge)
    local choice = badge.choice.texture or ""
    local kinds = { Dice = "need", Coin = "greed", Pass = "pass", DE = "disenchant", Waiting = "waiting" }
    local text = kinds[choice:match("UI%-GroupLoot%-(%a+)%-Up") or choice:match("ReadyCheck%-(%a+)")] or choice
    if badge.mark:IsShown() then
        local _, green, blue = unpack(badge.mark.color)
        text = text .. " " .. (green > 0.7 and GOLD or green > 0.3 and ORANGE or RED)
        assert(blue < 0.5)
    end
    local below = badge.text:GetText()
    return below and below ~= "" and text .. " " .. below or text
end

---The badges at a frame, from the frame outwards.
---@param client table
---@param frame table
---@return string
local function badgesAt(client, frame)
    local found = {}
    for _, badge in ipairs(client.frames) do
        local _, anchor, _, x = badge:GetPoint()
        if badge.choice and badge:IsShown() and anchor == frame and badge.parent == UIParent then
            found[#found + 1] = { math.abs(x), read(badge) }
        end
    end
    table.sort(found, function(a, b)
        return a[1] < b[1]
    end)
    for i, badge in ipairs(found) do
        found[i] = badge[2]
    end
    return table.concat(found, ", ")
end

---The portraits at a roll window.
---@param client table
---@param window table
---@return string
---@return table[] badges
local function facesAt(client, window)
    local found, badges = {}, {}
    for _, badge in ipairs(client.frames) do
        local row = badge.parent
        if badge.choice and badge:IsShown() and row and row.parent == window and row:IsShown() then
            found[#found + 1], badges[#badges + 1] = read(badge), badge
        end
    end
    return table.concat(found, ", "), badges
end

---A window with a roll.
---@param client table
---@param name string
---@param itemID integer
---@return table
local function rollWindow(client, name, itemID)
    local window = _G[name] or CreateFrame("Frame", name)
    client.rolls[itemID] = linkOf(itemID)
    window.rollID = itemID
    window:Show()
    client:fire("START_LOOT_ROLL", itemID, 60000):advance(0.1)
    return window
end

---@param key string
---@return table
local function option(key)
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.groupRolls.args[key]
end

describe("the rolls at the group frames", function()
    for _, name in ipairs({
        "ElvUF_PartyGroup1UnitButton2",
        "ERFPartyHeaderUnitButton2",
        "CompactPartyFrameMember2",
        "CompactRaidFrame2",
        "PartyMemberFrame2",
    }) do
        it("show at " .. name, function()
            local client = newClient()
            local frame = groupFrame(name, "party1")
            drop(client, 1, CHOKER, { { GREED }, { NO_ROLL } })
            assert.are.equal("greed", badgesAt(client, frame))
            assert.are.same({}, client.errors)
        end)
    end

    it("show at the game's own party frames, and at one that has its unit as an attribute", function()
        local client = newClient()
        local member = groupFrame("Any", "party1")
        _G.PartyFrame = { MemberFrame1 = member }
        local other = groupFrame("ERFPartyHeaderUnitButton1")
        other.attributes = { unit = "party2" }
        drop(client, 1, CHOKER, { { NEED }, { NO_ROLL } })
        assert.are.equal("need", badgesAt(client, member))
        assert.are.equal("waiting", badgesAt(client, other))
        _G.PartyFrame = nil
    end)

    it("leave out a hidden frame, and all of them in a raid", function()
        local client = newClient()
        local frame = groupFrame("ElvUF_PartyGroup1UnitButton1", "party1")
        local shown = groupFrame("CompactPartyFrameMember1", "party1")
        frame:Hide()
        drop(client, 1, CHOKER, { { GREED } })
        assert.are.equal("", badgesAt(client, frame))
        assert.are.equal("greed", badgesAt(client, shown))
        client.raidIndex = 2
        client:fire("GROUP_ROSTER_UPDATE"):advance(0.5)
        assert.are.equal("", badgesAt(client, shown))
    end)

    it("have the number and a golden winner once it is decided, and fade away", function()
        local client = newClient()
        local one, two = groupFrame("PartyMemberFrame1", "party1"), groupFrame("PartyMemberFrame2", "party2")
        drop(client, 1, CHOKER, { { NEED }, { NO_ROLL } })
        drop(client, 1, CHOKER, { { NEED, 87, true }, { NO_ROLL } })
        assert.are.equal("need gold 87", badgesAt(client, one))
        assert.are.equal("", badgesAt(client, two))
        client:advance(4)
        assert.are.equal("need gold 87", badgesAt(client, one))
        client:advance(3)
        assert.are.equal("", badgesAt(client, one))
        -- The history still has it, but it does not come back.
        client:fire("LOOT_HISTORY_UPDATE_DROP", BOSS, 1):advance(0.1)
        assert.are.equal("", badgesAt(client, one))
    end)

    it("come again when the boss drops the same the next time it dies", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { NEED, 88, true } })
        client:advance(10)
        assert.are.equal("", badgesAt(client, frame))
        client.lootHistory[BOSS] = nil
        drop(client, 1, CHOKER, { { NEED } })
        assert.are.equal("need", badgesAt(client, frame))
    end)

    it("have no mark when a need cannot be judged", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        client.Addon.JudgeNeed = error
        drop(client, 1, CHOKER, { { NEED } })
        assert.are.equal("need", badgesAt(client, frame))
        assert.are.same({}, client.errors)
    end)

    it("go too when everybody passed", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { NO_ROLL }, { NO_ROLL } })
        drop(client, 1, CHOKER, { { PASS } }, { allPassed = true })
        assert.are.equal("pass", badgesAt(client, frame))
        client:advance(7)
        assert.are.equal("", badgesAt(client, frame))
    end)

    it("keep an item in its place, and give a new one the first that is free", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { NEED } })
        drop(client, 2, BRACERS, { { GREED } })
        assert.are.equal("need, greed", badgesAt(client, frame))
        drop(client, 1, CHOKER, { { NEED, 12, true } })
        client:advance(7)
        assert.are.equal("greed", badgesAt(client, frame))
        drop(client, 3, HELM, { { PASS } })
        assert.are.equal("pass, greed", badgesAt(client, frame))
    end)

    it("are for four items; a fifth waits for a free place", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        for key, itemID in ipairs({ CHOKER, BRACERS, PATTERN, CLOTH }) do
            drop(client, key, itemID, { { GREED } })
        end
        drop(client, 5, CHOKER, { { PASS } })
        assert.are.equal("greed, greed, greed, greed", badgesAt(client, frame))
        drop(client, 2, BRACERS, { { GREED, 3, true } })
        client:advance(7)
        assert.are.equal("greed, pass, greed, greed", badgesAt(client, frame))
    end)

    it("leave out what was rolled for before the player came, and forget what never ends", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { NEED, 12, true } }, { startTime = client.time - 600 })
        assert.are.equal("", badgesAt(client, frame))
        drop(client, 2, CHOKER, { { NEED } })
        assert.are.equal("need", badgesAt(client, frame))
        client:advance(200)
        assert.are.equal("", badgesAt(client, frame))
    end)

    it("are on the side with room, or on the one the player wants", function()
        local client = newClient()
        local left, right =
            groupFrame("PartyMemberFrame1", "party1", 100), groupFrame("PartyMemberFrame2", "party2", 1800)
        drop(client, 1, CHOKER, { { NEED }, { GREED } })
        local function sideOf(frame)
            for _, badge in ipairs(client.frames) do
                local _, anchor, side = badge:GetPoint()
                if badge.choice and badge:IsShown() and anchor == frame then return side end
            end
        end
        assert.are.equal("RIGHT", sideOf(left))
        assert.are.equal("LEFT", sideOf(right))
        option("side").set({}, "LEFT")
        assert.are.equal("LEFT", sideOf(left))
        right.centerX = SECRET
        option("side").set({}, "auto")
        assert.are.equal("RIGHT", sideOf(right))
    end)

    it("leave out what the game hides", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { SECRET } })
        drop(client, 2, CHOKER, { { NEED } }, { itemHyperlink = SECRET })
        drop(client, 3, CHOKER, { { NEED } }, { winner = SECRET })
        assert.are.equal("", badgesAt(client, frame))
        assert.are.same({}, client.errors)
    end)

    it("can be switched off, and are off with NeedOrGreed", function()
        local client = newClient()
        local frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { NEED } })
        assert.is_false(option("frames").disabled())
        option("frames").set({}, false)
        assert.are.equal("", badgesAt(client, frame))
        assert.is_true(option("side").disabled())
        option("frames").set({}, true)
        assert.are.equal("need", badgesAt(client, frame))

        client = newClient({ addons = { NeedOrGreed = "NeedOrGreed" } })
        frame = groupFrame("PartyMemberFrame1", "party1")
        drop(client, 1, CHOKER, { { NEED } })
        assert.are.equal("", badgesAt(client, frame))
        assert.is_true(option("frames").disabled())
    end)

    it("break nothing when something in them breaks", function()
        local client = newClient()
        groupFrame("PartyMemberFrame1", "party1").GetCenter = error
        drop(client, 1, CHOKER, { { NEED } })
        client.lootHistory[BOSS] = { {} }
        client:fire("LOOT_HISTORY_UPDATE_DROP", BOSS, 1):advance(0.1)
        C_LootHistory.GetSortedDropsForEncounter = error
        client:fire("LOOT_HISTORY_UPDATE_DROP", BOSS, 1):advance(0.1)
        assert.are.same({}, client.errors)
    end)

    it("come from Era's own list of rolls", function()
        local client = newClient({ era = true })
        local one, two = groupFrame("PartyMemberFrame1", "party1"), groupFrame("PartyMemberFrame2", "party2")
        client.group[2].surname = "Doomhowl"
        local item = { rollID = 7, link = linkOf(CHOKER), players = { { "Thorgar", "WARRIOR", 1 } } }
        item.players[2] = { "Lumina-Doomhowl", "PRIEST" }
        client.lootItems = {
            item,
            { rollID = 3, link = linkOf(BRACERS), isDone = true, players = { { "Thorgar", "WARRIOR", 1, 5, true } } },
            { rollID = 2, link = linkOf(BRACERS), isMasterLoot = true, players = { { "Thorgar", "WARRIOR" } } },
        }
        client:fire("LOOT_HISTORY_ROLL_CHANGED", 1, 1):advance(0.1)
        assert.are.equal("need", badgesAt(client, one))
        assert.are.equal("waiting", badgesAt(client, two))
        item.players = { { "Thorgar", "WARRIOR", 1, 44 }, { "Lumina-Doomhowl", "PRIEST", 1, 45, true } }
        item.isDone = true
        client:fire("LOOT_HISTORY_ROLL_COMPLETE"):advance(0.1)
        assert.are.equal("need 44", badgesAt(client, one))
        assert.are.equal("need gold 45", badgesAt(client, two))
        client:advance(7)
        assert.are.equal("", badgesAt(client, two))
        assert.are.same({}, client.errors)
    end)
end)

describe("the portraits at the roll window", function()
    after_each(function()
        _G.ElvUI, _G.Details = nil, nil
    end)

    it("are of everybody who chose at the game's window, which has no numbers", function()
        local client = newClient()
        local window = rollWindow(client, GAME, CHOKER)
        drop(client, 1, CHOKER, { { GREED }, { NO_ROLL } })
        assert.are.equal("greed TS", (facesAt(client, window)))
        drop(client, 1, CHOKER, { { GREED }, { PASS } })
        local text, badges = facesAt(client, window)
        assert.are.equal("greed TS, pass LV", text)
        assert.are.equal("party1", badges[1].icon.portraitOf)
    end)

    it("are only of who needs what is not for them where the window has the numbers", function()
        local client = newClient()
        client.group[1][2] = 30 -- a warrior still wears mail then
        local window = rollWindow(client, ELVUI, CHEST)
        drop(client, 1, CHEST, { { NEED }, { GREED } })
        assert.are.equal("", (facesAt(client, window)))
        drop(client, 1, CHEST, { { NEED }, { NEED } })
        assert.are.equal("need red LV", (facesAt(client, window)))
        option("faces").set({}, "all")
        assert.are.equal("need TS, need red LV", (facesAt(client, window)))
        option("faces").set({}, "none")
        assert.are.equal("", (facesAt(client, window)))
        option("faces").set({}, "odd")
        assert.are.equal("need red LV", (facesAt(client, window)))
    end)

    it("are beside EllesmereUI's rows, which stay once the player has chosen", function()
        local client = newClient()
        local list = CreateFrame("Frame", ELLESMERE)
        local row, sample = CreateFrame("Frame", nil, list), CreateFrame("Frame", nil, list)
        row.data, sample.data = { rollID = 5, link = linkOf(CHEST) }, {}
        client.rolls[5] = linkOf(CHEST)
        drop(client, 1, CHEST, { { GREED }, { NEED } })
        assert.are.equal("need red LV", (facesAt(client, row)))
        local lines = 0
        for _, frame in ipairs(client.frames) do
            if frame.rollText and frame.parent == row then
                lines = lines + 1
                assert.are.equal(client.Addon.L.ROLL_NO, frame.rollText:GetText():sub(1, #client.Addon.L.ROLL_NO))
            end
        end
        assert.are.equal(1, lines)
        row.data.closed, client.rolls[5] = true, nil
        client:fire("CANCEL_LOOT_ROLL", 5):advance(0.1)
        assert.are.equal("need red LV", (facesAt(client, row)))
        row.data = nil
        client:fire("CANCEL_LOOT_ROLL", 5):advance(0.1)
        assert.are.equal("", (facesAt(client, row)))
    end)

    it("push the line beside the window aside", function()
        local client = newClient()
        local window = rollWindow(client, GAME, CHOKER)
        local function lineX()
            for _, frame in ipairs(client.frames) do
                if frame.rollText and frame.parent == window then return (select(4, frame:GetPoint())) end
            end
        end
        local before = lineX()
        drop(client, 1, CHOKER, { { GREED }, { PASS } })
        assert.is_true(lineX() < before - 40)
        window.rollID = nil
        client:fire("CANCEL_LOOT_ROLL", CHOKER):advance(0.1)
        assert.are.equal("", (facesAt(client, window)))
    end)

    it("have the first three letters of a name without a surname", function()
        local client = newClient({ era = true })
        local window = rollWindow(client, GAME, CHOKER)
        client.lootItems = {
            { rollID = 9, link = linkOf(CHOKER), players = { { "Lumina", "PRIEST", 0 } } },
            {
                rollID = CHOKER,
                link = linkOf(CHOKER),
                players = {
                    { "Thorgar-Doomhowl", "WARRIOR", 1 },
                    { "Zo\195\171tje", "PRIEST", 2 },
                    { "Bo", "MAGE", 3 },
                },
            },
        }
        client:fire("LOOT_HISTORY_FULL_UPDATE"):advance(0.1)
        local text, badges = facesAt(client, window)
        assert.are.equal("need Tho, greed Zo\195\171, disenchant Bo", text)
        -- Nobody in the group by that name: the class's icon.
        assert.are.equal("classicon-mage", badges[3].icon.atlas)
    end)

    it("are of the roll that still goes on when the same item dropped twice", function()
        local client = newClient()
        drop(client, 1, CHOKER, { { GREED, 4, true } })
        local window = rollWindow(client, GAME, CHOKER)
        drop(client, 2, CHOKER, { { PASS } })
        assert.are.equal("pass TS", (facesAt(client, window)))
    end)

    it("have the role icon of ElvUI and the spec icon of Details when those are there", function()
        local client = newClient()
        local window = rollWindow(client, ELVUI, CHOKER)
        _G.ElvUI = { { db = {}, private = {}, Media = { Textures = { Tank = "elv-tank" } } } }
        client.group[1].role = "TANK"
        client.Addon.GetMemberSpec = function(unit)
            return unit == "party2" and client.Addon.GetSpecByGroup(11622) or nil
        end
        option("faces").set({}, "all")
        drop(client, 1, CHOKER, { { GREED }, { PASS } })
        local _, badges = facesAt(client, window)
        assert.are.equal("elv-tank", badges[1].spec.texture)
        assert.are.equal(136207, badges[2].spec.texture)
        _G.Details = {
            class_specs_coords = { [258] = { 0.5, 0.6, 0.7, 0.8 } },
            GetInstance = function()
                return { row_info = { use_spec_icons = true, spec_file = "details-specs" } }
            end,
        }
        client:fire("GROUP_ROSTER_UPDATE"):advance(0.1)
        _, badges = facesAt(client, window)
        assert.are.equal("details-specs", badges[2].spec.texture)
        assert.are.same({}, client.errors)
    end)

    it("have the spec's icon, or that of the role while the spec is not known", function()
        local client = newClient()
        local window = rollWindow(client, GAME, CHOKER)
        client.group[1].role = "TANK"
        drop(client, 1, CHOKER, { { GREED }, { PASS } })
        local _, badges = facesAt(client, window)
        assert.are.equal("ui-lfg-roleicon-tank-micro", badges[1].spec.atlas)
        assert.is_true(badges[1].spec:IsShown())
        assert.is_false(badges[2].spec:IsShown())
        -- Shadow, of another class than the player's: the game does not give its icon.
        client.Addon.GetMemberSpec = function(unit)
            return unit == "party2" and client.Addon.GetSpecByGroup(11622) or nil
        end
        drop(client, 1, CHOKER, { { GREED }, { PASS } })
        _, badges = facesAt(client, window)
        assert.are.equal(136207, badges[2].spec.texture)
        assert.is_true(badges[2].spec:IsShown())
        local lines = {}
        function GameTooltip.AddLine(_, text)
            lines[#lines + 1] = text
        end
        badges[2].scripts.OnEnter(badges[2])
        assert.are.same({ "Lumina Vale", "Shadow" }, lines)
    end)

    it("have no icon for a role the game hides, or of who left", function()
        local client = newClient()
        local window = rollWindow(client, GAME, CHOKER)
        client.group[1].role = SECRET
        drop(client, 1, CHOKER, { { GREED } })
        local _, badges = facesAt(client, window)
        assert.is_false(badges[1].spec:IsShown())
        client.group[1].role = "HEALER"
        client:fire("GROUP_ROSTER_UPDATE"):advance(0.1)
        assert.is_true(badges[1].spec:IsShown())
        client.group = {}
        client:fire("GROUP_ROSTER_UPDATE"):advance(0.1)
        assert.is_false(badges[1].spec:IsShown())
    end)

    it("say who it is and why it is odd", function()
        local client = newClient()
        local window = rollWindow(client, GAME, CHEST)
        drop(client, 1, CHEST, { { PASS }, { NEED } })
        local _, badges = facesAt(client, window)
        local lines = {}
        function GameTooltip.AddLine(_, text)
            lines[#lines + 1] = text
        end
        badges[1].scripts.OnEnter(badges[1])
        assert.are.same({ "Thorgar Stone" }, lines)
        lines = {}
        badges[2].scripts.OnEnter(badges[2])
        assert.are.same({ "Lumina Vale", client.Addon.L.NEED_CANNOT }, lines)
        badges[2].scripts.OnLeave(badges[2])
    end)

    it("break nothing when something in them breaks", function()
        local client = newClient()
        local window = rollWindow(client, GAME, CHOKER)
        _G.SetPortraitTexture = error
        drop(client, 1, CHOKER, { { GREED } })
        assert.are.equal("", (facesAt(client, window)))
        assert.are.same({}, client.errors)
    end)
end)

describe("a need", function()
    local client
    before_each(function()
        client = newClient()
    end)

    ---@param itemID integer
    ---@param class string
    ---@param unit string?
    ---@param fields table?
    ---@return string? odd
    ---@return string? reason
    local function judge(itemID, class, unit, fields)
        local choice = { class = class, unit = unit }
        for key, value in pairs(fields or {}) do
            choice[key] = value
        end
        return client.Addon.JudgeNeed(itemID, linkOf(itemID), choice)
    end

    it("is a ninja's when the class cannot use the item", function()
        assert.are.equal("ninja", (judge(CHEST, "PRIEST", "party2")))
        assert.are.equal("ninja", (judge(CHEST, "PRIEST")))
    end)

    it("is nothing for the class's own kind, and for what anybody can use", function()
        for _, case in ipairs({
            { CHEST, "PALADIN" },
            { BRACERS, "PRIEST" },
            { CHOKER, "WARRIOR" },
            { CLOTH, "WARRIOR" },
            { PATTERN, "WARRIOR" },
            { CHEST, "DEATHKNIGHT" },
        }) do
            if case[2] == "PALADIN" then client.group[1][2] = 30 end
            assert.is_nil((judge(case[1], case[2], "party1")))
        end
        assert.is_nil((judge(CHEST, "MAGE", nil, { isSelf = true })))
    end)

    it("is doubtful for a lighter armour, until the spec says more", function()
        assert.are.same({ "doubtful", client.Addon.L.NEED_ARMOR }, { judge(BRACERS, "WARRIOR", "party1") })
        client.Addon.GetMemberSpec = function()
            return { name = "Holy" }
        end
        client.Addon.IsForSpec = function()
            return true
        end
        assert.is_nil((judge(BRACERS, "PALADIN", "party1")))
        -- Not for theirs, but for another spec of the class.
        client.Addon.IsForSpec = function(_, _, spec)
            return spec.id ~= nil
        end
        assert.are.equal("ninja", (judge(BRACERS, "PALADIN", "party1")))
        assert.are.same({ "doubtful", "Its stats do not suit Holy." }, { judge(BRACERS, "PRIEST", "party2") })
    end)

    it("is a ninja's for a rare item that can be sold and suits none of the class's specs", function()
        local L = client.Addon.L
        local RING, SPIRIT, STRENGTH = 9001, { ITEM_MOD_SPIRIT_SHORT = 5 }, { ITEM_MOD_STRENGTH_SHORT = 5 }
        local ON_PICKUP, ON_EQUIP, UNCOMMON, RARE = 1, 2, 2, 3
        local function ring(stats, bind, quality)
            client.items[RING] = { "Ring", "Armor", "Misc", "INVTYPE_FINGER", 4, 0, stats, 100, bind, quality }
        end
        ring(SPIRIT, ON_EQUIP, RARE)
        assert.are.same({ "ninja", L.NEED_SALE }, { judge(RING, "WARRIOR", "party1") })
        assert.are.same({ "ninja", L.NEED_SALE }, { judge(RING, "WARRIOR") })
        assert.is_nil((judge(RING, "PRIEST", "party2")))
        assert.is_nil((judge(RING, "PALADIN")))
        assert.is_nil((judge(RING, "DEATHKNIGHT")))
        ring(SPIRIT, ON_PICKUP, RARE)
        assert.are.same({ "doubtful", L.NEED_NO_SPEC }, { judge(RING, "WARRIOR") })
        ring(SPIRIT, ON_EQUIP, UNCOMMON)
        assert.are.same({ "doubtful", L.NEED_NO_SPEC }, { judge(RING, "WARRIOR") })
        ring(STRENGTH, ON_EQUIP, RARE)
        assert.are.equal("ninja", (judge(RING, "MAGE")))
        -- Strength is attack power to a rogue as well.
        assert.is_nil((judge(RING, "ROGUE")))
        -- Lighter armour that no spec wants, without knowing which one they are.
        client.items[RING] = { "Robe", "Armor", "Cloth", "INVTYPE_ROBE", 4, 1, SPIRIT, 100, ON_PICKUP, RARE }
        assert.are.same({ "ninja", L.NEED_ARMOR }, { judge(RING, "WARRIOR") })
    end)

    it("is doubtful when the game says it is for the other spec", function()
        assert.are.equal("doubtful", (judge(BRACERS, "PRIEST", "party2", { isOffSpec = true })))
        local frame = groupFrame("PartyMemberFrame2", "party2")
        drop(client, 1, BRACERS, { { PASS }, { NEED_OFFSPEC } })
        assert.are.equal("need orange", badgesAt(client, frame))
    end)
end)

describe("the sound for a ninja", function()
    it("is that of a character at loot that is not theirs, once for an item", function()
        local client = newClient()
        drop(client, 1, CHEST, { { NO_ROLL }, { NO_ROLL } })
        assert.are.same({}, client.sounds)
        drop(client, 1, CHEST, { { NO_ROLL }, { NEED } })
        drop(client, 1, CHEST, { { NEED }, { NEED } })
        assert.are.same({ STEALING }, client.sounds)
        -- Only doubtful.
        drop(client, 2, BRACERS, { { NEED }, { NO_ROLL } })
        assert.are.same({ STEALING }, client.sounds)
    end)

    it("is the default when the client does not have the file of the chosen one", function()
        local client = newClient()
        client.missingSound = MURLOC
        option("sound").set({}, "Murloc")
        assert.are.same({ STEALING }, client.sounds)
    end)

    it("is one of all that addons share, or none", function()
        local client = newClient()
        local media = LibStub("LibSharedMedia-3.0")
        media:Register("sound", "Airhorn", 1234)
        local sound = option("sound")
        assert.is_truthy(LibStub("AceGUI-3.0"):GetWidgetVersion(sound.dialogControl))
        local values = sound.values()
        assert.are.equal("Airhorn", values.Airhorn)
        assert.are.equal("Murloc", values.Murloc)
        assert.is_not_nil(values["That would be stealing! (male night elf)"])
        assert.is_not_nil(values["Such strength (Salramm)"])
        -- Choosing one plays it.
        sound.set({}, "Airhorn")
        sound.set({}, "Murloc")
        assert.are.same({ 1234, MURLOC }, client.sounds)
        assert.are.equal("Murloc", sound.get())
        sound.set({}, "None")
        drop(client, 1, CHEST, { { NO_ROLL }, { NEED } })
        assert.are.equal(2, #client.sounds)
        -- The addon that brought it is gone.
        client.Addon.db.profile.ninjaSound = "Gone"
        drop(client, 2, CHEST, { { NO_ROLL }, { NEED } })
        assert.are.equal(STEALING, client.sounds[3])
        assert.are.equal("That would be stealing! (female human)", sound.get())
    end)
end)
