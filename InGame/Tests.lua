--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist and what they return. tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, Exists = Unit.AreEqual, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

-- A failed check ends its test, and Exists does not say of what. So names are looked up as a list, and
-- a test compares all that are missing with "" at once.

---Adds the names that are not there to the missing ones.
---@param missing string[]
---@param names string[] with dots for what is in a table: C_Timer.After
---@param root table? where to look, the globals without one
local function LookUp(missing, names, root)
    for _, name in ipairs(names) do
        local value = (root or _G) --[[@as WoWUnitValue]]
        for key in name:gmatch("[^.]+") do
            value = (type(value) == "table" and value[key] or nil) --[[@as WoWUnitValue]]
        end
        if not value then missing[#missing + 1] = name end
    end
end

---Adds the atlases the client does not have to the missing ones.
---@param missing string[]
---@param atlases string[]
local function LookUpAtlases(missing, atlases)
    for _, atlas in ipairs(atlases) do
        if not C_Texture.GetAtlasInfo(atlas) then missing[#missing + 1] = atlas end
    end
end

---What the styles ask of ElvUI and EllesmereUI (UI\Styles), for the one that is loaded.
function Tests:SkinCallsExist()
    local missing = {}
    if ElvUI then
        local engine = (ElvUI --[[@as ElvUIEngine[] ]])[1]
        LookUp(missing, { "HandleNextPrevButton", "HandleCloseButton", "HandleIcon" }, engine:GetModule("Skins"))
        LookUp(missing, { "Media.Textures.PlusButton", "Media.Textures.MinusButton" }, engine)
        LookUp(missing, { "UIParent.SetTemplate" })
    end
    if EllesmereUI then LookUp(missing, { "EllesmereUI.RegisterSkin" }) end
    if not Addon.isEra then
        LookUpAtlases(missing, {
            "Talents-Main-Ring-c60",
            "UI-Frame-Metal-CornerTopLeft",
            "RedButton-Exit",
            "RedButton-Expand",
            "RedButton-MiniCondense",
        })
    end
    AreEqual("", table.concat(missing, ", "))
    if not Addon.isEra then
        -- Forever's own art, in the size the strips are cut for.
        AreEqual(95, (C_Texture.GetAtlasInfo("UI-Frame-Metal-CornerTopLeft") --[[@as AtlasInfo]]).width)
    end
    Exists(Addon:GetStyle())
end

function Tests:CallsExist()
    local missing = {}
    LookUp(missing, {
        "C_Timer.After",
        "C_AddOns.GetAddOnMetadata",
        "Settings.RegisterAddOnCategory",
        "Screenshot",
        "GetInstanceInfo",
        "GetRealZoneText",
        "C_Item.GetItemInfo",
        "C_Item.GetItemInfoInstant",
        "C_Item.GetItemQualityColor",
        "IsModifiedClick",
        "HandleModifiedItemClick",
        "C_EventUtils.IsEventValid",
        "GetNumLootItems",
        "GetLootSlotLink",
        "GetLootRollItemLink",
        "tContains",
        "GetServerTime",
        "INSTANCE_RESET_SUCCESS",
        "SetPortraitTextureFromCreatureDisplayID",
        "ITEM_CLASSES_ALLOWED",
    })
    if Addon.isEra then
        LookUp(missing, { "GetNumTalentTabs" })
    else
        LookUp(missing, { "C_ClassTalents.GetActiveConfigID", "C_LootHistory.GetSortedDropsForEncounter" })
    end
    LookUpAtlases(missing, { "ChallengeMode-SpikeyStar", "BossBanner-PortraitBorder" })
    AreEqual("", table.concat(missing, ", "))
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(C_Item.GetItemStats or GetItemStats)
end

-- The fourth value is the hex code, not an alpha to pass on to SetTextColor.
function Tests:QualityColorEndsInHex()
    AreEqual("string", type((select(4, C_Item.GetItemQualityColor(3)))))
end

---What the wishlist asks of the client (Core\Wishes.lua): one of the two ways to add to a tooltip.
function Tests:WishlistCallsExist()
    local missing = {}
    LookUp(missing, { "C_Item.GetItemCount", "Item.CreateFromItemID" })
    LookUpAtlases(missing, { "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off" })
    AreEqual("", table.concat(missing, ", "))
    Exists(GameTooltip:HasScript("OnTooltipSetItem") or TooltipDataProcessor.AddTooltipPostCall)
end

---The quest log, which each client reads in its own way, and the group (Core\Quests.lua, Core\Group.lua).
function Tests:QuestAndGroupCallsExist()
    local missing = {}
    LookUp(missing, {
        "C_QuestLog.GetQuestObjectives",
        "C_QuestLog.IsQuestFlaggedCompleted",
        "ITEM_STARTS_QUEST",
        "UnitInRaid",
    })
    if Addon.isEra then
        LookUp(missing, { "GetQuestLogTitle" })
    else
        LookUp(missing, { "C_QuestLog.GetInfo" })
    end
    LookUpAtlases(missing, { "classicon-priest" })
    AreEqual("", table.concat(missing, ", "))
end

---What the adapters in Quests\ ask of the addons that are loaded, for An Unsent Letter (2874), which
---starts the Alliance's Bazil Thredd (373).
function Tests:QuestAddonsAnswer()
    local questie = GetLibQuestieDB and GetLibQuestieDB(5, Addon.NAME) or LibQuestieDB
    if questie then
        AreEqual(373, questie.Item.startQuest(2874))
        AreEqual(true, questie.Quest.Exists(373))
        AreEqual("number", type(questie.Quest.requiredRaces(373)))
        AreEqual("string", type(questie.Quest.name(373)))
    end
    if LibForeverData then
        local quest = LibForeverData.Quest(373) --[[@as SpoilsightQuest]]
        AreEqual("number", type(quest.requiredRaces))
        AreEqual("number", type(quest.requiredLevel))
        AreEqual("string", type(LibForeverData.Name("quest", 373)))
    end
    if Polestar then AreEqual("boolean", type(Polestar.API.IsItemNeeded(2874))) end
end

---The arrow, and what the adapters in Upgrades\ ask of the addons that are loaded.
function Tests:UpgradeCallsExist()
    local missing = {}
    LookUpAtlases(missing, { "bags-greenarrow" })
    if PawnIsReady then
        LookUp(missing, { "PawnShouldItemLinkHaveUpgradeArrow", "PawnIsItemAnUpgrade", "PawnGetItemData" })
    end
    if ForeverLevelingBiS_API then LookUp(missing, { "ForeverLevelingBiS_API.IsUpgrade" }) end
    if CheapUpgrades then LookUp(missing, { "CheapUpgrades.WatchedInfo" }) end
    if ForeverGearAPI then LookUp(missing, { "ForeverGearAPI.GetActiveProfileName" }) end
    if BlackthornesEquipment then
        LookUp(missing, { "BlackthornesEquipment.Compare.WearableUpgrade", "BlackthornesEquipment.OffSpec.Judge" })
    end
    if GearMatic then LookUp(missing, { "GearMatic.BagOverlay.MarkerVerdict" }) end
    if GearDelta then LookUp(missing, { "GearDelta.Model.CompareItem" }) end
    if ForeverMyBis then
        LookUp(missing, {
            "ForeverMyBis.Compare",
            "ForeverMyBis.UpgradeVerdict",
            "ForeverMyBis.INVTYPE_SLOTS.INVTYPE_NECK",
        })
        -- The names that Spoilsight makes for the player's own specs.
        for _, spec in ipairs(Addon:GetSpecs()) do
            LookUp(missing, { "ForeverMyBis.specs." .. Addon.GetSpecSlug(spec) })
        end
    end
    AreEqual("", table.concat(missing, ", "))
end

---What the adapters in Bis\ read of the addons that are loaded, whose tables are no promised API.
function Tests:BisListsAreThere()
    if ForeverMyBis then
        local head = ForeverMyBis.Loadout("paladin-holy", "alliance", 60).head --[[@as ForeverMyBisEntry]]
        AreEqual("table", type(head.c))
        Exists(ForeverMyBis.slots[1].key)
        Exists(ForeverMyBis.GameId(2874))
    end
    if Bistooltip_items then
        local items = Bistooltip_items --[[@as table<integer, BistooltipEntry[]>]]
        for _, entries in pairs(items) do
            AreEqual("string", type(entries[1].slots[1].ranks))
            break
        end
        Exists((Bistooltip_phases --[[@as string[] ]])[1])
    end
    if LBIS then
        local _, specs = next(LBIS.ItemsByIdAndSpec)
        local _, entry = next(specs --[[@as table<string, LoonEntry>]])
        AreEqual("string", type((entry --[[@as LoonEntry]]).Bis))
    end
end

---The roll windows the line is put beside (UI\RollHelp.lua): the game's own are there at login, and
---ElvUI's bars unless they are switched off.
function Tests:RollWindowsExist()
    local missing = {}
    LookUp(missing, { "GroupLootFrame1", "GroupLootFrame4", "GameFontNormalOutline", "GameFontNormalSmall" })
    AreEqual("", table.concat(missing, ", "))
end

---What the rolls of the group need (Core\GroupRolls.lua, UI\RollFaces.lua, Core\Needs.lua).
function Tests:GroupRollsCanBeRead()
    local missing = {}
    LookUp(missing, { "SetPortraitTexture", "PlaySoundFile" })
    if Addon.isEra then
        LookUp(missing, { "C_LootHistory.GetNumItems", "C_LootHistory.GetItem", "C_LootHistory.GetPlayerInfo" })
    end
    AreEqual("", table.concat(missing, ", "))
    if not Addon.isEra then
        ---@diagnostic disable-next-line: wrong-flavor-api
        AreEqual("number", type(C_LootHistory.GetLootHistoryTime()))
    end
    Exists(LibStub("LibSharedMedia-3.0"):Fetch("sound", Addon.db.profile.ninjaSound))
end

---The launcher (UI\Launcher.lua) and its button on the minimap, and the pictures of the buttons to
---the other windows. Whether the button shows is not asked: addons that gather minimap buttons in a
---panel of their own (GoodAddons, WindTools) hide it.
function Tests:LauncherIsThere()
    Exists(LibStub("LibDataBroker-1.1"):GetDataObjectByName(Addon.NAME))
    Exists(LibStub("LibDBIcon-1.0"):GetMinimapButton(Addon.NAME))
    Exists(GetFileIDFromPath("Interface\\Buttons\\UI-OptionsButton"))
    Exists(GetFileIDFromPath("Interface\\Buttons\\UI-GuildButton-PublicNote-Up"))
end

---What an item sells for (Core\Prices.lua), and what the adapters in Prices\ ask of the addons that
---are loaded. A hearthstone is always known, and worth nothing.
function Tests:PriceCallsExist()
    local missing = {}
    LookUp(missing, { "GetLootRollItemInfo", "C_CurrencyInfo.GetCoinTextureString" })
    if Auctionator then
        LookUp(missing, {
            "Auctionator.API.v1.GetAuctionPriceByItemLink",
            "Auctionator.API.v1.GetDisenchantPriceByItemLink",
        })
    end
    if TSM_API then LookUp(missing, { "TSM_API.ToItemString", "TSM_API.GetCustomPriceValue" }) end
    AreEqual("", table.concat(missing, ", "))
    AreEqual("string", type(C_CurrencyInfo.GetCoinTextureString(12345)))
    local name, _, _, _, _, _, _, _, _, _, vendor, classID, _, bindType = C_Item.GetItemInfo(6948)
    if name then
        AreEqual(0, vendor)
        AreEqual("number", type(classID))
        AreEqual(1, bindType)
    end
end

---All three talent trees of the class (Core\Specs.lua), and on Forever how the points are read.
function Tests:SpecsAreKnown()
    AreEqual(3, #Addon:GetSpecs())
    if not Addon.isEra then
        local missing = {}
        LookUp(missing, {
            "GetNumSpecGroups",
            "C_SpecializationInfo.GetCombatConfigIDForSpecGroup",
            "C_Traits.GetGroupCurrencyInfo",
        })
        AreEqual("", table.concat(missing, ", "))
    end
end

---The recipe subclasses have names, for the checkboxes (Core\Filter.lua).
function Tests:ProfessionsHaveNames()
    Exists(C_Item.GetItemSubClassInfo(9, 2))
    Exists(ITEM_SPELL_KNOWN)
end

---What inspecting the group needs (Talents\Inspect.lua).
function Tests:GroupCanBeInspected()
    local missing = {}
    LookUp(missing, { "NotifyInspect", "CanInspect", "CheckInteractDistance" })
    if not Addon.isEra then
        LookUp(missing, { "C_Traits.HasValidInspectData", "Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID" })
    end
    AreEqual("", table.concat(missing, ", "))
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end
--@end-debug@
