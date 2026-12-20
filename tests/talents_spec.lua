-- The specs of the others in the group (Talents\), and what they say of who an item is for
-- (Core\Group.lua).

local DUNGEON = 3065
local BRACERS, STAFF = 271096, 6000
local INTELLECT, STRENGTH = { ITEM_MOD_INTELLECT_SHORT = 10 }, { ITEM_MOD_STRENGTH_SHORT = 10 }

-- The talent trees of two classes, with Forever's group of each.
local WARRIOR = { { 11650, "Arms" }, { 11657, "Fury" }, { 11670, "Protection" } }
local PRIEST = { { 11608, "Discipline" }, { 11615, "Holy" }, { 11622, "Shadow" } }
local SHAMAN = { { 11326, "Elemental" }, { 11363, "Enhancement" }, { 11362, "Restoration" } }

---@param class string
---@param name string? the spec, when it is known
---@return string
local function icon(class, name)
    return "|A:classicon-" .. class .. ":14:14|a" .. (name and " " .. name or "")
end

---A paladin in a dungeon with others.
---@param group table[]
---@param opts table? NewClient options
---@return table client
local function clientWith(group, opts)
    opts = opts or {}
    opts.class = "PALADIN"
    local client = NewClient(opts):login()
    client.items[STAFF] = { "Staff", "Weapon", "Staves", "INVTYPE_2HWEAPON", 2, 10, INTELLECT }
    client.group = group
    return client:enter(DUNGEON)
end

describe("the specs of the group", function()
    for name, era in pairs(CLIENTS) do
        it("come from their talents, one member at a time, and say who an item is for: " .. name, function()
            local client = clientWith({
                { "SHAMAN", 60, specs = SHAMAN, points = { 5, 31, 0 } },
                { "PRIEST", 60, specs = PRIEST, points = { 0, 20, 31 } },
            }, { era = era })
            -- Until they are known it goes by class.
            assert.are.equal(icon("shaman") .. icon("priest"), client.Addon:GetGroupIcons(STAFF))
            client:advance(2.1)
            assert.are.same({ "party1" }, client.inspects)
            client:advance(10)
            assert.are.same({ "party1", "party2" }, client.inspects)
            assert.are.equal(icon("priest", "Shadow"), client.Addon:GetGroupIcons(STAFF))
            client.items[STAFF][7] = STRENGTH
            assert.are.equal(icon("shaman", "Enhancement"), client.Addon:GetGroupIcons(STAFF))
            assert.are.same({}, client.errors)
        end)
    end

    it("are counted per spec, next to who is not known", function()
        local client = clientWith({
            { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 } },
            { "MAGE", 60, far = true },
            { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 } },
            { "PRIEST", 60, specs = PRIEST, points = { 0, 0, 31 } },
        })
        client:advance(10)
        assert.are.equal(
            table.concat({ icon("priest", "Holy") .. " x2", icon("mage"), icon("priest", "Shadow") }, "  "),
            client.Addon:GetGroupIcons(BRACERS)
        )
    end)

    it("show in the line beside a roll as soon as they are known", function()
        local client = clientWith({ { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 } } })
        client:advance(1)
        local draws = 0
        client.Addon.DrawRolls = function()
            draws = draws + 1
        end
        client:advance(3)
        assert.are.equal(1, draws)
    end)

    it("wait for the end of a fight, the player's own inspecting and who is out of range", function()
        local member = { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 }, far = true }
        local client = clientWith({ member })
        client:advance(5)
        member.far, client.inCombat = false, true
        client:advance(5)
        client.inCombat, _G.InspectFrame = false, CreateFrame("Frame")
        client:advance(5)
        assert.are.same({}, client.inspects)
        _G.InspectFrame:Hide()
        client:advance(5)
        assert.are.same({ "party1" }, client.inspects)
    end)

    it("are not asked for outside a dungeon, and only again in the next one", function()
        local member = { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 } }
        local client = clientWith({ member })
        client:advance(5):enter(nil):advance(5)
        assert.are.equal(1, #client.inspects)
        member.points = { 0, 0, 31 }
        client:enter(DUNGEON):advance(5)
        assert.are.equal(2, #client.inspects)
        assert.are.equal(icon("priest", "Shadow"), client.Addon:GetGroupIcons(BRACERS))
    end)

    it("are asked of who joins later", function()
        local client = clientWith({})
        client:advance(5)
        client.group = { { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 } } }
        client:fire("GROUP_ROSTER_UPDATE"):advance(5)
        assert.are.equal(icon("priest", "Holy"), client.Addon:GetGroupIcons(BRACERS))
    end)

    it("are given up for who never answers, and left out for who has no talents", function()
        local client = clientWith({ { "MAGE" }, { "PRIEST", 8, specs = PRIEST, points = { 0, 0, 0 } } })
        client:advance(60)
        local asked = {}
        for _, unit in ipairs(client.inspects) do
            asked[unit] = (asked[unit] or 0) + 1
        end
        assert.are.same({ party1 = 5, party2 = 1 }, asked)
        assert.are.equal(icon("mage") .. icon("priest"), client.Addon:GetGroupIcons(BRACERS))
    end)

    it("also come from what another addon inspects, but not of a stranger or a hidden player", function()
        local member = { "WARRIOR", 60, specs = WARRIOR, points = { 0, 0, 31 }, far = true }
        local client = clientWith({ member, { "PRIEST", 60, guid = SECRET } })
        client.inspectee = member
        client:fire("INSPECT_READY", "Player-99")
        client:fire("INSPECT_READY", SECRET)
        assert.is_nil(client.Addon.GetMemberSpec("party1"))
        client:fire("INSPECT_READY", "Player-1")
        assert.are.equal("Protection", client.Addon.GetMemberSpec("party1").name)
        client:advance(5)
        assert.is_nil(client.Addon.GetMemberSpec("party2"))
        assert.are.same({}, client.inspects)
    end)

    it("come at once from who has an addon with LibSpecialization, and nobody inspects them", function()
        local client = clientWith({
            { "PRIEST", 60, name = "Ana", surname = "Bel", far = true },
            { "PRIEST", 60, name = "Cas", specs = PRIEST, points = { 0, 31, 0 } },
            { "PRIEST", 60, name = SECRET, far = true },
        })
        client.inCombat = true
        client:fire("CHAT_MSG_ADDON", "LibSpec", "11622,abc", "PARTY", "Ana Bel")
        assert.are.equal("Shadow", client.Addon.GetMemberSpec("party1").name)
        assert.is_nil(client.Addon.GetMemberSpec("party2"))
        assert.is_nil(client.Addon.GetMemberSpec("party3"))
        client.inCombat, client.group[1].far = false, false
        client:advance(10)
        assert.are.same({ "party2" }, client.inspects)
        assert.are.equal("Holy", client.Addon.GetMemberSpec("party2").name)
        client:fire("CHAT_MSG_ADDON", "LibSpec", "11608,abc", "PARTY", "Ana Bel")
        assert.are.equal("Discipline", client.Addon.GetMemberSpec("party1").name)
        client:fire("CHAT_MSG_ADDON", "LibSpec", "11608,abc", "PARTY", "Cas")
        assert.are.equal("Discipline", client.Addon.GetMemberSpec("party2").name)
        assert.are.same({}, client.errors)
    end)

    it("of a group the talent tree does not have are nobody's", function()
        assert.is_nil(clientWith({}).Addon.GetSpecByGroup(1))
    end)

    it("count for everyone while the game still loads the item", function()
        local client = clientWith({ { "PRIEST", 60, specs = PRIEST, points = { 0, 31, 0 } } })
        client:advance(5)
        client.items[STAFF][7] = STRENGTH
        assert.is_nil(client.Addon:GetGroupIcons(STAFF))
        C_Item.GetItemInfo = function() end
        assert.are.equal(icon("priest", "Holy"), client.Addon:GetGroupIcons(STAFF))
    end)
end)
