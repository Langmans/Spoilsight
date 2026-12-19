-- Who else in the group an item is for (Core\Group.lua).

local CHOKER, BRACERS, CHEST, STAFF, CLOAK, PATTERN = 270227, 271096, 271099, 6000, 6001, 270230

---An icon of a class as the texts have it.
---@param class string
---@return string
local function icon(class)
    return "|A:classicon-" .. class .. ":14:14|a"
end

---A paladin in a group with others.
---@param group table[] { class, level? } each
---@param opts table? NewClient options
---@return table client
local function clientWith(group, opts)
    opts = opts or {}
    opts.class = "PALADIN"
    local client = NewClient(opts):login()
    client.items[STAFF] = { "Staff", "Weapon", "Staves", "INVTYPE_2HWEAPON", 2, 10 }
    client.items[CLOAK] = { "Cloak", "Armor", "Cloth", "INVTYPE_CLOAK", 4, 1 }
    client.group = group
    return client
end

describe("who else an item is for", function()
    for name, era in pairs(CLIENTS) do
        it("shows the classes that wear that armor or use that weapon: " .. name, function()
            local client = clientWith({ { "MAGE" }, { "ROGUE" }, { "PRIEST" }, { "HUNTER" } }, { era = era })
            assert.are.equal(icon("mage") .. icon("priest"), client.Addon:GetGroupIcons(BRACERS))
            assert.are.equal(icon("hunter"), client.Addon:GetGroupIcons(CHEST))
            assert.are.equal(icon("mage") .. icon("priest") .. icon("hunter"), client.Addon:GetGroupIcons(STAFF))
        end)
    end

    it("says nothing of what everyone can use, or nobody else", function()
        local client = clientWith({ { "ROGUE" } })
        for _, itemID in ipairs({ CHOKER, CLOAK, PATTERN, BRACERS }) do
            assert.is_nil(client.Addon:GetGroupIcons(itemID))
        end
        client.group = {}
        assert.is_nil(client.Addon:GetGroupIcons(BRACERS))
    end)

    it("counts a class there is more of, and leaves the player out in a raid", function()
        local client = clientWith({ { "PRIEST" }, { "MAGE" }, { "PRIEST" }, { "MAGE" } })
        client.raidIndex = 2
        assert.are.equal(icon("priest") .. "2" .. icon("mage"), client.Addon:GetGroupIcons(BRACERS))
    end)

    it("goes by their level, or the player's when the game hides it", function()
        local client = clientWith({ { "WARRIOR", 30 } })
        assert.are.equal(icon("warrior"), client.Addon:GetGroupIcons(CHEST))
        client.group[1][2] = 50
        assert.is_nil(client.Addon:GetGroupIcons(CHEST))
        client.group[1][2], client.level = SECRET, 20
        assert.are.equal(icon("warrior"), client.Addon:GetGroupIcons(CHEST))
    end)

    it("leaves out who the game does not know yet, or hides", function()
        local client = clientWith({ {}, { SECRET }, { "MAGE" } })
        assert.are.equal(icon("mage"), client.Addon:GetGroupIcons(BRACERS))
    end)
end)
