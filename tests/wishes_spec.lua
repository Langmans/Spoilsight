-- The wishlist (Core\Wishes.lua): starred items in the window, the chat, the tooltips and the options.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local CHOKER, BRACERS, HELM, STAVE = 270227, 271096, 252512, 270228
local STAR = "|A:auctionhouse-icon-favorite:12:12|a"

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---@param opts table? NewClient options
---@return table client
local function newClient(opts)
    local client = lootAddons.clientWith({ fdj = true, atlasloot = opts and opts.era }, opts)
    client.Addon.db.profile.onEnter = "open"
    return client
end

---The names on the rows that show.
---@return string[]
local function names()
    local list = {}
    for _, row in ipairs(window().rows) do
        if row:IsShown() then list[#list + 1] = row.name:GetText() end
    end
    return list
end

---@param button table
local function click(button)
    button.scripts.OnClick(button, "LeftButton")
end

---The row of an item.
---@param itemID integer
---@return table
local function rowOf(itemID)
    for _, row in ipairs(window().rows) do
        if row:IsShown() and row.item and row.item.itemID == itemID then return row end
    end
    error("no row for " .. itemID)
end

---Notes the lines added to a tooltip.
---@param tooltip table
---@return string[]
local function linesOf(tooltip)
    local lines = {}
    tooltip.AddLine = function(_, line)
        lines[#lines + 1] = line
    end
    return lines
end

describe("the wishlist", function()
    after_each(lootAddons.remove)

    for name, era in pairs(CLIENTS) do
        it("gets an item by its star, and loses it again: " .. name, function()
            local client = newClient({ era = era }):enter(HALL_OF_THANES)
            local star = rowOf(BRACERS).star
            assert.are.equal("auctionhouse-icon-favorite-off", star.icon.atlas)
            click(star)
            star = rowOf(BRACERS).star
            assert.are.equal("auctionhouse-icon-favorite", star.icon.atlas)
            local wish = client.Addon.db.char.wishes[BRACERS]
            assert.are.equal(era and "Faldrim (AtlasLoot)" or "Faldrim Anvilmar", wish.boss)
            assert.are.equal("Hall of Thanes", wish.dungeon)
            click(star)
            assert.are.same({}, client.Addon.db.char.wishes)
            assert.are.same({}, client.errors)
        end)

        it("is named in the item's tooltip, wherever that is: " .. name, function()
            local client = newClient({ era = era })
            client.Addon:ToggleWish(CHOKER, "Cookie", "The Deadmines")
            for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
                local lines = linesOf(tooltip)
                client:itemTooltip(tooltip, HELM)
                client:itemTooltip(tooltip, nil)
                assert.are.same({}, lines)
                client:itemTooltip(tooltip, CHOKER)
                assert.are.same({ STAR .. " On your wishlist: Cookie, The Deadmines" }, lines)
            end
            if not era then client:itemTooltip(GameTooltip, SECRET) end
            assert.are.same({}, client.errors)
        end)
    end

    it("is on top of the loot, also when only what is for you shows", function()
        local client = newClient():enter(HALL_OF_THANES)
        assert.are.equal("Ephemeral Choker", names()[1])
        click(rowOf(HELM).star)
        assert.are.equal("Brawler's Leather Helm", names()[1])
        assert.are.equal(1, window().rows[1].alpha)
        client.Addon.db.profile.onlyMine = true
        client.Addon:UpdateWindow()
        assert.are.equal("Brawler's Leather Helm", names()[1])
        -- What dropped still goes first.
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        client:fire("CHAT_MSG_LOOT", "Bea receives loot: |cff0070dd|Hitem:" .. CHOKER .. "::::|h[Choker]|h|r.")
        client.Addon:SelectBoss(1)
        assert.are.equal("Ephemeral Choker", names()[1])
    end)

    it("marks its bosses in the list and on the single line, until the player has the item", function()
        local client = newClient():enter(HALL_OF_THANES)
        click(rowOf(HELM).star)
        click(rowOf(CHOKER).star)
        click(window().titleButton)
        local rows = window().rows
        assert.are.equal(STAR .. " 2", rows[1].right:GetText())
        assert.are.equal("", rows[2].right:GetText())
        assert.is_false(rows[1].star:IsShown())
        local lines = linesOf(GameTooltip)
        rows[1].scripts.OnEnter(rows[1])
        assert.are.equal(2, #lines)
        assert.truthy(lines[1]:find(STAR, 1, true))

        client.owned[HELM] = 1
        client.Addon:UpdateWindow()
        assert.are.equal(STAR .. " 1", rows[1].right:GetText())
        click(window().titleButton)
        click(window().minimize)
        assert.are.equal(STAR .. " Faldrim Anvilmar: 1 for you", window().title:GetText())
        client.owned[CHOKER] = 1
        client.Addon:UpdateWindow()
        assert.are.equal("Faldrim Anvilmar", window().title:GetText())
    end)

    it("is said in chat on entering, once, with the boss", function()
        local client = newClient()
        client.Addon.db.profile.onEnter = "closed"
        client.Addon:ToggleWish(HELM, "Faldrim Anvilmar", "Hall of Thanes")
        client.Addon:ToggleWish(STAVE, "Plunder", "Hall of Thanes")
        client.Addon:ToggleWish(BRACERS, "Faldrim Anvilmar", "Hall of Thanes")
        client.owned[BRACERS] = 1
        client:enter(HALL_OF_THANES)
        assert.is_true(client:printedContains("[Brawler's Leather Helm] from your wishlist: Faldrim Anvilmar"))
        assert.is_true(client:printedContains("[Golemheart Stave] from your wishlist: Plunder"))
        assert.is_false(client:printedContains("[Aetherwisp Bracers]"))
        wipe(client.printed)
        client:enter(nil)
        client:enter(HALL_OF_THANES)
        assert.are.same({}, client.printed)
        -- Nor after a reload.
        client:logout()
        client = newClient({ saved = CopyTable(Saved()) }):enter(HALL_OF_THANES)
        assert.is_false(client:printedContains("from your wishlist"))
    end)

    it("is said in chat when an item of it drops", function()
        local client = newClient():enter(HALL_OF_THANES)
        click(rowOf(HELM).star)
        client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
        client.lootSlots = { "|cff0070dd|Hitem:" .. CHOKER .. "::::|h[Choker]|h|r" }
        client:fire("LOOT_OPENED")
        assert.is_false(client:printedContains("dropped"))
        client.lootSlots = { "|cff0070dd|Hitem:" .. HELM .. "::::|h[Helm]|h|r" }
        client:fire("LOOT_OPENED")
        assert.is_true(client:printedContains("[Brawler's Leather Helm] from your wishlist dropped!"))
    end)

    it("has a page in the options, where an item can be taken off", function()
        local client = newClient():enter(HALL_OF_THANES)
        local function page()
            return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.wishes.args
        end
        assert.is_false(page().empty.hidden)
        client.Addon:ToggleWish(STAVE, "Plunder", "Hall of Thanes")
        client.Addon:ToggleWish(7710, "Houndmaster", "Monastery: Library")
        client.Addon:ToggleWish(HELM, "Faldrim Anvilmar", "Hall of Thanes")
        local args = page()
        assert.is_true(args.empty.hidden)
        local helm, stave, stick = args["item" .. HELM], args["item" .. STAVE], args.item7710
        assert.truthy(helm.name:find("Brawler's Leather Helm", 1, true))
        assert.truthy(helm.name:find("Faldrim Anvilmar, Hall of Thanes", 1, true))
        -- By dungeon, then by boss.
        assert.is_true(helm.order < stave.order and stave.order < stick.order)
        -- A name the game still loads comes when it has it.
        assert.truthy(stick.name:find("Loading", 1, true))
        client:loadItem(7710, { "Loksey's Stick", "Weapon", "Staves", "INVTYPE_2HWEAPON", 2, 10 })
        assert.truthy(page().item7710.name:find("Loksey's Stick", 1, true))
        assert.is_true(helm.get())
        helm.set(nil, false)
        assert.is_nil(page()["item" .. HELM])
    end)

    describe("the chance on one", function()
        ---The list of bosses in the Hall of Thanes, with drop chances.
        ---@param chances table<integer, number> by item ID
        ---@return table client
        local function listing(chances)
            local client = newClient()
            _G.SourceSeekDB = {
                GetDropChance = function(_, itemID)
                    return chances[itemID], 100, 1000
                end,
            }
            client:enter(HALL_OF_THANES)
            click(window().titleButton)
            return client
        end

        ---@return string?
        local function chanceLine()
            return (window().footer:GetText():match("Wishlist: .*"))
        end

        it("stands under the bosses, of those still alive together", function()
            local client = listing({ [CHOKER] = 20, [HELM] = 50, [STAVE] = 10 })
            assert.is_nil(chanceLine())
            client.Addon:ToggleWish(CHOKER, "Faldrim Anvilmar", "Hall of Thanes")
            assert.are.equal("Wishlist: about 20% that one still drops.", chanceLine())
            client.Addon:ToggleWish(HELM, "Faldrim Anvilmar", "Hall of Thanes")
            client.Addon:ToggleWish(STAVE, "Plunder", "Hall of Thanes")
            -- 1 - 0.8 * 0.5 * 0.9
            assert.are.equal("Wishlist: about 64% that one still drops.", chanceLine())
            client:fire("ENCOUNTER_END", 9001, "Faldrim Anvilmar", 1, 5, 1)
            click(window().titleButton)
            assert.are.equal("Wishlist: about 10% that one still drops.", chanceLine())
            client.owned[STAVE] = 1
            client.Addon:UpdateWindow()
            assert.is_nil(chanceLine())
            assert.are.same({}, client.errors)
        end)

        it("is the least it can be when not every chance is known", function()
            local client = listing({ [CHOKER] = 0.5 })
            client.Addon:ToggleWish(HELM, "Faldrim Anvilmar", "Hall of Thanes")
            assert.is_nil(chanceLine())
            client.Addon:ToggleWish(CHOKER, "Faldrim Anvilmar", "Hall of Thanes")
            assert.are.equal("Wishlist: at least 0.5% that one still drops.", chanceLine())
        end)

        it("makes the window a line higher, and is never a promise", function()
            local client = listing({ [CHOKER] = 99.9 })
            local height = window():GetHeight()
            client.Addon:ToggleWish(CHOKER, "Faldrim Anvilmar", "Hall of Thanes")
            assert.are.equal("Wishlist: about 99% that one still drops.", chanceLine())
            assert.are.equal(height + 12, window():GetHeight())
        end)
    end)

    it("says what the star does", function()
        local client = newClient():enter(HALL_OF_THANES)
        local star = rowOf(HELM).star
        star.scripts.OnEnter(star)
        assert.are.equal(client.Addon.L.WISHLIST, GameTooltip:GetText())
        star.scripts.OnLeave(star)
        assert.is_false(GameTooltip:IsShown())
    end)
end)
