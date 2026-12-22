-- What an item is to the player, beside the roll window (UI\RollHelp.lua).

local CHOKER, CHEST, PATTERN, CLOTH = 270227, 271099, 270230, 2589
local GAME, ELVUI = "GroupLootFrame", "ElvUI_LootRollFrame"

---@param itemID integer
---@return string
local function linkOf(itemID)
    return "|cff0070dd|Hitem:" .. itemID .. "::::|h[Name]|h|r"
end

---A logged-in mage with the roll windows of the game or of ElvUI.
---@param prefix string
---@param opts table? NewClient options
---@return table client
local function newClient(prefix, opts)
    opts = opts or {}
    opts.class = "MAGE"
    local client = NewClient(opts)
    if prefix == ELVUI then CreateFrame("Frame", ELVUI .. 1):Hide() end
    client:login()
    client.items[CLOTH] = { "Linen Cloth", "Tradeskill", "Cloth", "INVTYPE_NON_EQUIP_IGNORE", 7, 5 }
    return client
end

---An item comes up for a roll in a window.
---@param client table
---@param itemID integer
---@param prefix string?
---@return table frame
local function roll(client, itemID, prefix)
    local frame = _G[(prefix or GAME) .. 1]
    client.rolls[itemID] = client.rolls[itemID] or linkOf(itemID)
    frame.rollID = itemID
    frame:Show()
    client:fire("START_LOOT_ROLL", itemID, 60000):advance(0.1)
    return frame
end

---What stands beside a window; nil when nothing does.
---@param client table
---@param frame table
---@param line "rollText"|"valueText"? the first line when left out
---@return string?
local function textBeside(client, frame, line)
    for _, child in ipairs(client.frames) do
        if child.parent == frame and child.rollText and child:IsShown() then
            local text = child[line or "rollText"]:GetText()
            return text ~= "" and text or nil
        end
    end
    return nil
end

---@param client table
---@param text string
---@param part string
local function has(client, text, part)
    assert.truthy(text and text:find(client.Addon.L[part], 1, true), part .. " is not in: " .. tostring(text))
end

describe("the roll helper", function()
    after_each(function()
        _G.PawnIsReady, _G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnUI_LootUpgradeAdvisor1 = nil, nil, nil
    end)

    for _, prefix in ipairs({ GAME, ELVUI }) do
        for name, era in pairs(CLIENTS) do
            it("says what an item is to the player: " .. prefix .. ", " .. name, function()
                local client = newClient(prefix, { era = era })
                has(client, textBeside(client, roll(client, CHOKER, prefix)), "ROLL_MINE")
                has(client, textBeside(client, roll(client, CHEST, prefix)), "ROLL_NO")
                client.owned[CHOKER] = 1
                has(client, textBeside(client, roll(client, CHOKER, prefix)), "OWNED")
                assert.are.same({}, client.errors)
            end)
        end
    end

    it("says when the item does not suit the specs or armor", function()
        local client = newClient(GAME)
        client.Addon.GetFit = function()
            return "other", true
        end
        has(client, textBeside(client, roll(client, CHOKER)), "ROLL_OTHER")
    end)

    it("names the specs: the upgrade addon's, or else the ones the stats suit", function()
        local client = newClient(GAME)
        client.Addon.GetSpecNames = function()
            return "Fire"
        end
        assert.are.equal("For Fire", textBeside(client, roll(client, CHOKER)))
        _G.PawnIsReady = function()
            return true
        end
        _G.PawnShouldItemLinkHaveUpgradeArrow = _G.PawnIsReady
        local text = textBeside(client, roll(client, CHOKER))
        assert.truthy(text:find("Upgrade: Fire", 1, true))
        client.Addon.GetUpgradeSpecs = function()
            return "Frost +12%"
        end
        text = textBeside(client, roll(client, CHOKER))
        assert.truthy(text:find("Upgrade: Frost +12%", 1, true))
    end)

    it("ends with the item's place on a best-in-slot list", function()
        local client = newClient(GAME)
        local said
        client.Addon.BisLabel = function(_, itemID, text)
            said = text
            return itemID == CHOKER and "  #2 BiS Fire" or ""
        end
        client.group = { { "MAGE" } }
        assert.truthy(textBeside(client, roll(client, CHOKER)):find("^For you.*  #2 BiS Fire$"))
        -- Told what the line says, so the spec is not named twice.
        assert.truthy(said:find("^For you"))
        assert.is_nil(textBeside(client, roll(client, CLOTH)))
        client.Addon.BisLabel = function()
            return "  #2 BiS"
        end
        assert.is_nil(textBeside(client, roll(client, CLOTH)))
    end)

    it("shows who else in the group the item is for", function()
        local client = newClient(GAME)
        client.group = { { "PRIEST" }, { "WARRIOR" } }
        assert.are.equal("For you (|A:classicon-priest:14:14|a)", textBeside(client, roll(client, 271096)))
        assert.are.equal("For you", textBeside(client, roll(client, CHOKER)))
        assert.is_nil(textBeside(client, roll(client, CLOTH)))
    end)

    it("says that a quest needs the item, or starts from it", function()
        local client = newClient(GAME)
        client.quests = { [77] = { { type = "item", text = "Linen Cloth: 0/5", finished = false } } }
        client:fire("QUEST_LOG_UPDATE")
        has(client, textBeside(client, roll(client, CLOTH)), "QUEST_NEEDS")
        client.tooltipLines = { ITEM_STARTS_QUEST }
        has(client, textBeside(client, roll(client, CHOKER)), "QUEST_STARTS")
        client = newClient(GAME)
        client.Addon.startQuests[CHOKER] = 373
        client.questsDone[373] = true
        assert.are.equal(client.Addon.L.QUEST_DONE, textBeside(client, roll(client, CHOKER)))
    end)

    it("puts the wishlist first, also for what is no gear", function()
        local client = newClient(GAME)
        assert.is_nil(textBeside(client, roll(client, CLOTH)))
        client.Addon:ToggleWish(CLOTH, "Boss", "Dungeon")
        client.Addon:ToggleWish(PATTERN, "Boss", "Dungeon")
        has(client, textBeside(client, roll(client, CLOTH)), "ROLL_WISH")
        has(client, textBeside(client, roll(client, PATTERN)), "ROLL_WISH")
    end)

    it("says an upgrade, unless Pawn already says so on that window", function()
        local client = newClient(GAME)
        _G.PawnIsReady = function()
            return true
        end
        _G.PawnShouldItemLinkHaveUpgradeArrow = function(link)
            return link == linkOf(CHOKER)
        end
        has(client, textBeside(client, roll(client, CHOKER)), "ROLL_UPGRADE")
        client.Addon:ToggleWish(CHOKER, "Boss", "Dungeon")
        local both = textBeside(client, roll(client, CHOKER))
        has(client, both, "ROLL_WISH")
        assert.truthy(both:find("bags-greenarrow", 1, true))
        client.Addon:ToggleWish(CHOKER, "Boss", "Dungeon")
        _G.PawnUI_LootUpgradeAdvisor1 = CreateFrame("Frame")
        has(client, textBeside(client, roll(client, CHOKER)), "ROLL_MINE")
    end)

    it("goes by the stats of the very item, such as one of the Bear", function()
        local client = newClient(GAME)
        local link = "|Hitem:271096::::::1200|h[Aetherwisp Bracers of the Bear]|h"
        client.links[link] = { "Aetherwisp Bracers of the Bear", "Armor", "Cloth", "INVTYPE_WRIST", 4, 1 }
        local asked
        client.Addon.SuitsSpecs = function()
            return asked
        end
        asked = true
        assert.are.equal("mine", (client.Addon:GetFit(271096)))
        asked = false
        client.rolls[1] = link
        assert.are.equal("other", (client.Addon:GetFit(271096, link)))
        assert.are.equal("mine", (client.Addon:GetFit(271096)))
    end)

    it("waits for an item the game still loads, but not for ever", function()
        local client = newClient(GAME)
        local item = client.items[CHOKER]
        client.items[CHOKER] = nil
        local frame = roll(client, CHOKER)
        assert.is_nil(textBeside(client, frame))
        client.items[CHOKER] = item
        client:advance(0.5)
        has(client, textBeside(client, frame), "ROLL_MINE")

        client.items[CHOKER] = nil
        client.Addon:ForgetFits()
        roll(client, CHOKER)
        local asked = 0
        _G.GetLootRollItemLink = function()
            asked = asked + 1
        end
        for _ = 1, 40 do
            client:advance(0.3)
        end
        assert.is_true(asked > 1 and asked < 15)
    end)

    it("follows a window that takes the next roll, and empties with it", function()
        local client = newClient(ELVUI)
        local frame = roll(client, CHOKER, ELVUI)
        client.rolls[2] = linkOf(CHEST)
        frame.rollID = 2
        client:fire("CANCEL_LOOT_ROLL", CHOKER):advance(0.1)
        has(client, textBeside(client, frame), "ROLL_NO")
        frame.rollID = nil
        client:fire("CANCEL_LOOT_ROLL", 2):advance(0.1)
        assert.is_nil(textBeside(client, frame))
        -- A window that shows later, for a roll that had to wait.
        frame.rollID = CHOKER
        for _, child in ipairs(client.frames) do
            if child.parent == frame and child.rollText then child.scripts.OnShow(child) end
        end
        client:advance(0.1)
        has(client, textBeside(client, frame), "ROLL_MINE")
    end)

    it("is a kind of dev screenshot", function()
        local client = newClient(GAME, { dev = true })
        LibStub("AceConfigRegistry-3.0")
            :GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.dev.args.on
            .set({}, true)
        roll(client, CHOKER)
        assert.is_true(client:printedContains("dev] roll window"))
    end)

    it("can be switched off", function()
        local client = newClient(GAME)
        local option =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.rollHelp
        assert.is_true(option.get())
        local frame = roll(client, CHOKER)
        option.set({}, false)
        assert.is_nil(textBeside(client, frame))
        option.set({}, true)
        has(client, textBeside(client, frame), "ROLL_MINE")
    end)
end)

describe("the value beside a roll", function()
    ---@param key string
    ---@return table
    local function option(key)
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args[key]
    end

    ---A roll on an item with a vendor price and a way to bind.
    ---@param client table
    ---@param itemID integer
    ---@param vendor integer
    ---@param bindType integer?
    ---@return string?
    local function valueOf(client, itemID, vendor, bindType)
        client.items[itemID][8], client.items[itemID][9] = vendor, bindType
        return textBeside(client, roll(client, itemID), "valueText")
    end

    ---Auctionator's own functions for other addons; nil for what it does not know.
    ---@param auction integer?
    ---@param disenchant integer?
    local function installAuctionator(auction, disenchant)
        _G.Auctionator = {
            API = {
                v1 = {
                    GetAuctionPriceByItemLink = function(caller, link)
                        assert(caller == TOC_NAME and type(link) == "string")
                        return auction
                    end,
                    GetDisenchantPriceByItemLink = function()
                        return disenchant
                    end,
                },
            },
        }
    end

    after_each(function()
        _G.Auctionator, _G.TSM_API = nil, nil
    end)

    for name, era in pairs(CLIENTS) do
        it("is the vendor's price without an addon for the rest: " .. name, function()
            local client = newClient(GAME, { era = era })
            assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512))
            assert.is_nil(valueOf(client, CHOKER, 0))
            assert.are.same({}, client.errors)
        end)

        it("has the auction price for what can be sold there: " .. name, function()
            local client = newClient(GAME, { era = era })
            installAuctionator(25000)
            assert.are.equal("Vendor 85s 12c, AH 2g 50s", valueOf(client, CHOKER, 8512, 2))
            assert.are.equal("AH 2g 50s", valueOf(client, CHOKER, 0, 2))
            -- Bound on pickup, and a quest item.
            assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512, 1))
            assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512, 4))
            installAuctionator(nil)
            assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512, 2))
        end)
    end

    it("leaves out the small coins of a large amount", function()
        local client = newClient(GAME)
        assert.are.equal("Vendor 1g 23s", valueOf(client, CHOKER, 12345))
        assert.are.equal("Vendor 123g", valueOf(client, CHOKER, 1234567))
    end)

    it("counts the whole stack, also of what gets no other line", function()
        local client = newClient(GAME)
        client.rollCounts[CLOTH] = 3
        assert.are.equal("Vendor 39c", valueOf(client, CLOTH, 13))
        assert.is_nil(textBeside(client, roll(client, CLOTH)))
    end)

    it("has the disenchant value only when the player wants it, and for gear", function()
        local client = newClient(GAME)
        installAuctionator(nil, 4000)
        assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512))
        option("rollDisenchant").set({}, true)
        assert.are.equal("Vendor 85s 12c, Disenchant 40s", valueOf(client, CHOKER, 8512, 1))
        assert.are.equal("Vendor 13c", valueOf(client, CLOTH, 13))
        -- It says 0 when it does not know the price of what comes out.
        installAuctionator(nil, 0)
        assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512))
    end)

    it("comes from TradeSkillMaster when that is the one", function()
        local client = newClient(GAME)
        _G.TSM_API = {
            ToItemString = function(link)
                return "i:" .. link:match("item:(%d+)")
            end,
            GetCustomPriceValue = function(source, item)
                assert(item == "i:" .. CHOKER)
                return source == "DBMarket" and 30000 or source == "Destroy" and 5000 or nil
            end,
        }
        option("rollDisenchant").set({}, true)
        assert.are.equal("Vendor 85s 12c, AH 3g, Disenchant 50s", valueOf(client, CHOKER, 8512))
        installAuctionator(20000, 1000)
        assert.are.equal("Vendor 85s 12c, AH 2g, Disenchant 10s", valueOf(client, CHOKER, 8512))
        option("prices").set({}, "tsm")
        assert.are.equal("Vendor 85s 12c, AH 3g, Disenchant 50s", valueOf(client, CHOKER, 8512))
        option("prices").set({}, "none")
        assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512))
    end)

    it("waits for an item the game still loads", function()
        local client = newClient(GAME)
        local item = client.items[CLOTH]
        client.items[CLOTH] = nil
        local frame = roll(client, CLOTH)
        assert.is_nil(textBeside(client, frame, "valueText"))
        client.items[CLOTH], item[8] = item, 13
        client:advance(0.5)
        assert.are.equal("Vendor 13c", textBeside(client, frame, "valueText"))
    end)

    it("keeps to the vendor when the price addon breaks, or the game hides the count", function()
        local client = newClient(GAME)
        installAuctionator(1)
        _G.Auctionator.API.v1.GetAuctionPriceByItemLink = error
        client.rollCounts[CHOKER] = SECRET
        assert.are.equal("Vendor 85s 12c", valueOf(client, CHOKER, 8512))
        assert.are.same({}, client.errors)
    end)

    it("goes with the roll, and can be switched off", function()
        local client = newClient(GAME)
        client.items[CHOKER][8] = 8512
        local frame = roll(client, CHOKER)
        option("rollValue").set({}, false)
        assert.is_nil(textBeside(client, frame, "valueText"))
        has(client, textBeside(client, frame), "ROLL_MINE")
        option("rollValue").set({}, true)
        assert.are.equal("Vendor 85s 12c", textBeside(client, frame, "valueText"))
        assert.is_false(option("rollValue").disabled())
        option("rollHelp").set({}, false)
        assert.is_nil(textBeside(client, frame, "valueText"))
        assert.is_true(option("rollValue").disabled())
        assert.is_true(option("rollDisenchant").disabled())
        assert.is_true(option("prices").disabled())
    end)
end)
