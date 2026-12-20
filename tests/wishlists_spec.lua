-- The favourites of other addons (Wishlists\), which count for the wishlist (Core\Wishes.lua).

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local HELM, STAVE = 252512, 270228

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---@return table
local function wishPage()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.wishes.args
end

---A client in the Hall of Thanes.
---@param Prepare fun()? puts favourites in the addons before entering
---@return table client
local function newClient(Prepare)
    local client = lootAddons.clientWith({ fdj = true })
    client.Addon.db.profile.onEnter = "open"
    if Prepare then Prepare() end
    return client:enter(HALL_OF_THANES)
end

---Puts the helm in the Dungeon Journal's favourites.
local function starInJournal()
    ForeverDungeonJournal_NS.IsFavouriteItem = function(itemID)
        return itemID == HELM
    end
end

describe("another addon's favourite", function()
    after_each(function()
        lootAddons.remove()
        _G.GearMatic, _G.ForeverLevelingBiS_API = nil, nil
    end)

    it("is wanted: on top, counted by its boss, said in chat", function()
        local client = newClient(starInJournal)
        local row = window().rows[1]
        assert.are.equal(HELM, row.item.itemID)
        assert.is_true(client:printedContains("[Brawler's Leather Helm] from your wishlist: Faldrim Anvilmar"))
        -- The star is dim, and says whose favourite it is; a click puts it on the own list too.
        assert.are.equal("auctionhouse-icon-favorite", row.star.icon.atlas)
        assert.are.equal(0.5, row.star.icon:GetAlpha())
        local lines = {}
        GameTooltip.AddLine = function(_, line)
            lines[#lines + 1] = line
        end
        row.star.scripts.OnEnter(row.star)
        assert.truthy(table.concat(lines, "\n"):find("A favourite in Dungeon Journal", 1, true))
        row.star.scripts.OnClick(row.star, "LeftButton")
        assert.are.equal(1, window().rows[1].star.icon:GetAlpha())
        assert.are.same({}, client.errors)
    end)

    it("no longer counts once the player has the item, or unticked that addon", function()
        local client = newClient(starInJournal)
        assert.is_true(client.Addon:IsWanted(HELM))
        local toggle = wishPage().others.args.journal
        assert.is_true(toggle.get())
        toggle.set(nil, false)
        assert.is_false(toggle.get())
        assert.is_false(client.Addon:IsWanted(HELM))
        toggle.set(nil, true)
        assert.is_true(client.Addon:IsWanted(HELM))
        client.owned[HELM] = 1
        assert.is_false(client.Addon:IsWanted(HELM))
    end)

    it("comes from AtlasLoot, in a list or a set, while its favourites are on", function()
        local isEnabled = true
        local client = newClient(function()
            _G.AtlasLoot = {
                Addons = {
                    GetAddon = function(_, name)
                        assert.are.equal("Favourites", name)
                        return {
                            IsEnabled = function()
                                return isEnabled
                            end,
                            IsFavouriteItemID = function(_, itemID)
                                if itemID == STAVE then return { "a list" } end
                            end,
                        }
                    end,
                },
            }
        end)
        assert.are.equal("AtlasLoot", client.Addon:GetFavouriteSource(STAVE))
        assert.is_nil(client.Addon:GetFavouriteSource(HELM))
        isEnabled = false
        assert.is_nil(client.Addon:GetFavouriteSource(STAVE))
    end)

    it("comes from GearMatic, also before the first star there", function()
        local client = newClient(function()
            _G.GearMatic = { db = { global = {} } }
        end)
        assert.is_nil(client.Addon:GetFavouriteSource(STAVE))
        _G.GearMatic.db.global.dropMapFavorites = { [STAVE] = true }
        assert.are.equal("GearMatic", client.Addon:GetFavouriteSource(STAVE))
    end)

    it("comes from any of Forever Leveling BiS's lists, but not what another character put on one", function()
        local lists
        local OnChanged
        local client = newClient(function()
            _G.ForeverLevelingBiS_API = {
                GetWishLists = function()
                    return lists
                end,
                OnWishListChanged = function(func)
                    assert.is_nil(OnChanged)
                    OnChanged = func
                end,
            }
        end)
        -- It has no lists before its own data is loaded.
        assert.is_nil(client.Addon:GetFavouriteSource(STAVE))
        lists = {
            { name = "Wish list", items = { { id = 1 } } },
            {
                name = "Ours",
                account = true,
                items = { { id = STAVE, by = UnitName("player") }, { id = HELM, by = "Alt" } },
            },
        }
        assert.are.equal("Forever Leveling BiS", client.Addon:GetFavouriteSource(STAVE))
        assert.is_nil(client.Addon:GetFavouriteSource(HELM))
        assert.are_not.equal(HELM, window().rows[1].item.itemID)
        -- A star there shows here at once.
        lists = { { name = "Wish list", items = { { id = HELM } } } }
        OnChanged()
        client:advance(0.5)
        assert.are.equal(HELM, window().rows[1].item.itemID)
        assert.is_nil(client.Addon:GetFavouriteSource(STAVE))
        assert.are.same({}, client.errors)
    end)

    it("does not come from a version of Forever Leveling BiS without those lists", function()
        local client = newClient(function()
            _G.ForeverLevelingBiS_API = {}
        end)
        assert.is_true(wishPage().others.args.flbis.disabled)
        assert.is_nil(client.Addon:GetFavouriteSource(STAVE))
    end)

    it("of an addon that is not there is a grey line in the options", function()
        newClient(starInJournal)
        local others = wishPage().others.args
        assert.is_false(others.journal.disabled)
        assert.is_true(others.gearmatic.disabled)
        assert.is_false(others.gearmatic.get())
        assert.truthy(others.gearmatic.name:find("(not installed)", 1, true))
    end)

    it("of an addon that breaks is none", function()
        local client = newClient(function()
            ForeverDungeonJournal_NS.IsFavouriteItem = function()
                error("boom")
            end
        end)
        assert.is_false(client.Addon:IsWanted(HELM))
        assert.are.same({}, client.errors)
    end)
end)
