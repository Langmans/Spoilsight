-- The looks of the loot window (UI\Styles), with stand-ins for ElvUI, Eltruism, WindTools and
-- EllesmereUI that note what they are asked to skin.

local lootAddons = require("tests.loot_addons")

local HALL_OF_THANES = 3065
local FALDRIM = 261306
local NO_ELVUI = "|cff808080ElvUI (not installed)|r"
local NO_ELLESMERE = "|cff808080EllesmereUI (not installed)|r"

---@return table
local function window()
    return _G[TOC_NAME .. "Window"]
end

---A table whose every function notes its name on the thing it gets first.
---@param fields table
---@return table
local function Recorder(fields)
    return setmetatable(fields, {
        __index = function(_, name)
            return function(...)
                local target = select(1, ...)
                if rawequal(target, fields) then target = select(2, ...) end
                target.skinned = target.skinned or {}
                target.skinned[name] = { ... }
            end
        end,
    })
end

---ElvUI's engine, with its Skins module.
---@param db table? its profile
---@param private table? its private settings
local function LoadElvUI(db, private)
    local skins = Recorder({})
    -- As ElvUI's own: made for a button of 32, it leaves little of a small one to click.
    function skins:HandleCloseButton(button)
        button.hitRect = { 6, 6, 7, 7 }
    end
    _G.ElvUI = {
        {
            db = db or {},
            private = private or {},
            Media = { Textures = { PlusButton = "ElvPlus", MinusButton = "ElvMinus" } },
            GetModule = function(_, name)
                return name == "Skins" and skins or nil
            end,
        },
    }
end

---EllesmereUI, which runs the callbacks at login and only with its skinning on: `run` does that.
---@return table
local function LoadEllesmere()
    local ellesmere = { skins = {}, S = Recorder({}) }
    ellesmere.RegisterSkin = function(name, apply)
        ellesmere.skins[name] = apply
    end
    function ellesmere.run()
        ellesmere.skins[TOC_NAME](ellesmere.S)
    end
    _G.EllesmereUI = ellesmere
    return ellesmere
end

---A client in the Hall of Thanes with the whole window open.
---@param opts table? NewClient options
---@return table client
local function inDungeon(opts)
    local client = lootAddons.clientWith({ fdj = true, atlasloot = true }, opts)
    client.Addon.db.profile.onEnter = "open"
    client.specs, client.activeSpecs = { { 11486, "Holy" }, { 11559, "Retribution" } }, { 2 }
    -- The methods of every frame: the ones ElvUI's toolkit adds, and those the stand-in leaves out.
    local frames = getmetatable(UIParent)
    function frames:SetTemplate(template)
        self.elvTemplate = template
    end
    function frames:CreateShadow(size)
        self.shadow = CreateFrame("Frame")
        self.shadow.size = size
    end
    function frames:SetBackdrop(backdrop)
        self.backdrop = backdrop
    end
    function frames:SetHitRectInsets(...)
        self.hitRect = { ... }
    end
    function frames:SetNormalTexture(texture)
        self:GetNormalTexture().texture = texture
    end
    return client:enter(HALL_OF_THANES)
end

---The Style dropdown of the options.
---@return table
local function option()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.style
end

describe("the style of the window", function()
    after_each(function()
        lootAddons.remove()
        _G.ElvUI, _G.ElvUI_EltreumUI, _G.WindTools, _G.EllesmereUI = nil, nil, nil, nil
    end)

    it("is the game's on Era without a skin addon", function()
        local client = inDungeon({ era = true })
        assert.are.same({}, client.errors)
        assert.is_table(window().backdrop)
        assert.truthy(window().minimize:GetNormalTexture().texture:find("Minus"))
        -- EllesmereUI is not made for Era, so it is not something to install there.
        assert.are.same({ auto = "Automatic", game = "Game", elvui = NO_ELVUI }, option().values())
    end)

    it("is Forever's own there without a skin addon", function()
        local client = inDungeon()
        local frame = window()
        assert.are.same({}, client.errors)
        assert.is_nil(frame.backdrop)
        assert.are.equal("RedButton-Exit", frame.close:GetNormalTexture().atlas)
        assert.are.equal("RedButton-MiniCondense", frame.minimize:GetNormalTexture().atlas)
        assert.are.same({
            auto = "Automatic",
            game = "Game",
            forever = "Forever",
            elvui = NO_ELVUI,
            ellesmere = NO_ELLESMERE,
        }, option().values())
    end)

    it("is only the title bar of Forever's frame by a single line", function()
        inDungeon()
        local frame = window()
        local body = frame.minimize.body
        assert.is_true(body:IsShown())
        frame.minimize.scripts.OnClick(frame.minimize)
        assert.is_false(body:IsShown())
        assert.are.equal("RedButton-Expand", frame.minimize:GetNormalTexture().atlas)
        frame.minimize.scripts.OnClick(frame.minimize)
        assert.is_true(body:IsShown())
    end)

    it("makes room for the portrait in the corner of Forever's frame, while there is one", function()
        local client = inDungeon()
        local frame = window()
        local function left()
            return (select(4, frame.previous:GetPoint()))
        end
        assert.is_false(frame.portrait:IsShown())
        local without = left()
        client.displays = { [FALDRIM] = 101 }
        client:advance(4)
        client.Addon:UpdateWindow()
        client:advance(1)
        assert.is_true(frame.portrait:IsShown())
        local large = left()
        assert.is_true(large > without)
        frame.minimize.scripts.OnClick(frame.minimize)
        assert.is_true(left() < large)
        assert.is_true(left() > without)
        frame.titleButton.scripts.OnClick(frame.titleButton)
        frame.titleButton.scripts.OnClick(frame.titleButton)
        assert.is_false(frame.portrait:IsShown())
        assert.are.equal(without, left())
        assert.are.same({}, client.errors)
    end)

    for name, era in pairs(CLIENTS) do
        it("is ElvUI's when that is loaded: " .. name, function()
            LoadElvUI()
            local client = inDungeon({ era = era })
            local frame = window()
            assert.are.same({}, client.errors)
            assert.are.equal("Transparent", frame.elvTemplate)
            assert.is_nil(frame.backdrop)
            assert.is_nil(frame.shadow)
            assert.are.equal("left", frame.previous.skinned.HandleNextPrevButton[3])
            assert.are.equal("right", frame.next.skinned.HandleNextPrevButton[3])
            assert.is_table(frame.rows[1].icon.skinned.HandleIcon)
            assert.is_table(frame.rows[1].open:GetNormalTexture().skinned.HandleIcon)
            for _, chip in ipairs(frame.chips) do
                assert.is_table(chip:GetNormalTexture().skinned.HandleIcon)
            end
        end)
    end

    it("leaves the whole close button to click in ElvUI's look", function()
        LoadElvUI()
        inDungeon()
        assert.are.same({ 0, 0, 0, 0 }, window().close.hitRect)
    end)

    it("shows in each look whether a click minimizes the window or opens it", function()
        LoadElvUI()
        local ellesmere = LoadEllesmere()
        local client = inDungeon()
        local button = window().minimize
        assert.are.equal("ElvMinus", button:GetNormalTexture().texture)
        button.scripts.OnClick(button)
        assert.are.equal("ElvPlus", button:GetNormalTexture().texture)
        ellesmere.run()
        button = window().minimize
        assert.are.equal("+", button.glyph:GetText())
        button.scripts.OnClick(button)
        assert.are.equal("-", button.glyph:GetText())
        assert.are.same({}, client.errors)
    end)

    it("has the shadow of Eltruism or WindTools in ElvUI's look, while those have it on", function()
        local coloured
        _G.ElvUI_EltreumUI = {
            ShadowColor = function(_, shadow)
                coloured = shadow
            end,
        }
        LoadElvUI({ ElvUI_EltreumUI = { skins = { shadow = { enable = true, length = 4 } } } })
        inDungeon()
        assert.are.equal(4, window().shadow.size)
        assert.are.equal(window().shadow, coloured)

        LoadElvUI({ ElvUI_EltreumUI = { skins = { shadow = { enable = false } } } })
        inDungeon()
        assert.is_nil(window().shadow)

        _G.ElvUI_EltreumUI = nil
        local skins = Recorder({})
        _G.WindTools = { { Modules = { Skins = skins } } }
        LoadElvUI(nil, { WT = { skins = { enable = true, shadow = true } } })
        inDungeon()
        assert.is_table(window().skinned.CreateShadow)
        LoadElvUI(nil, { WT = { skins = { enable = true, shadow = false } } })
        inDungeon()
        assert.is_nil(window().skinned)
    end)

    it("is EllesmereUI's from the moment that says so, before ElvUI's", function()
        LoadElvUI()
        local ellesmere = LoadEllesmere()
        local client = inDungeon()
        assert.are.equal("Transparent", window().elvTemplate)
        local old = window()
        ellesmere.run()
        local frame = window()
        assert.is_false(old:IsShown())
        assert.is_true(frame:IsShown())
        assert.is_table(frame.skinned.Shell)
        assert.is_table(frame.close.skinned.CloseButton)
        assert.are.equal("<", frame.previous.skinned.PageButton[2])
        assert.are.equal(">", frame.next.skinned.PageButton[2])
        assert.is_table(frame.title.skinned.Font)
        assert.is_table(frame.rows[1].name.skinned.Font)
        -- The border is on the icon's own frame, which hides with it.
        assert.are.equal(frame.rows[1].slot, frame.rows[1].icon.skinned.SquareIcon[2])
        assert.is_table(frame.chips[1]:GetNormalTexture().skinned.SquareIcon)
        assert.are.same({}, client.errors)
    end)

    it("can be chosen, from those that are there, and changes at once", function()
        LoadElvUI()
        inDungeon()
        assert.are.same({
            auto = "Automatic",
            game = "Game",
            forever = "Forever",
            elvui = "ElvUI",
            ellesmere = NO_ELLESMERE,
        }, option().values())
        assert.are.equal("auto", option().get())
        option().set(nil, "game")
        assert.are.equal("game", option().get())
        assert.is_table(window().backdrop)
        assert.is_true(window():IsShown())
        -- The same look again leaves the window alone.
        local frame = window()
        option().set(nil, "game")
        assert.are.equal(frame, window())
    end)

    it("is grey at the end of the list when it cannot be used, and then not chosen by a click", function()
        local client = inDungeon()
        local frame = window()
        assert.are.same({ "auto", "forever", "game", "ellesmere", "elvui" }, option().sorting())
        option().set(nil, "elvui")
        assert.are.equal("auto", option().get())
        assert.are.equal("auto", client.Addon.db.profile.style)
        assert.are.equal(frame, window())
    end)

    it("says of EllesmereUI that its skinning is off, until it hands that out", function()
        local ellesmere = LoadEllesmere()
        inDungeon()
        assert.are.equal("|cff808080EllesmereUI (its skinning is off)|r", option().values().ellesmere)
        ellesmere.run()
        assert.are.equal("EllesmereUI", option().values().ellesmere)
        assert.are.same({ "auto", "ellesmere", "forever", "game", "elvui" }, option().sorting())
    end)

    it("is picked by itself when the chosen one is gone", function()
        local client = inDungeon({ era = true })
        local profile = client.Addon.db.profile
        profile.style = "elvui"
        assert.are.equal("auto", option().get())
        client.Addon:RestyleWindow()
        assert.is_table(window().backdrop)
    end)

    it("goes along with another profile", function()
        LoadElvUI()
        local client = inDungeon()
        option().set(nil, "game")
        client.Addon.db:SetProfile("Other")
        assert.are.equal("Transparent", window().elvTemplate)
    end)

    it("has no empty icon frame by a boss", function()
        inDungeon()
        local frame = window()
        assert.is_true(frame.rows[1].slot:IsShown())
        frame.titleButton.scripts.OnClick(frame.titleButton)
        assert.is_false(frame.rows[1].slot:IsShown())
    end)
end)
