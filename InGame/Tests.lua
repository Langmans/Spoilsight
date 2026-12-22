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

---What the styles ask of ElvUI and EllesmereUI (UI\Styles), for the one that is loaded.
function Tests:SkinCallsExist()
    if ElvUI then
        local engine = (ElvUI --[[@as ElvUIEngine[] ]])[1]
        local skin = engine:GetModule("Skins")
        Exists(skin.HandleNextPrevButton)
        Exists(skin.HandleCloseButton)
        Exists(skin.HandleIcon)
        Exists(engine.Media.Textures.PlusButton)
        Exists(engine.Media.Textures.MinusButton)
        Exists((UIParent --[[@as ElvUIFrame]]).SetTemplate)
    end
    if EllesmereUI then Exists(EllesmereUI.RegisterSkin) end
    if not Addon.isEra then
        -- Forever's own art, in the size the strips are cut for.
        Exists(C_Texture.GetAtlasInfo("Talents-Main-Ring-c60"))
        AreEqual(95, (C_Texture.GetAtlasInfo("UI-Frame-Metal-CornerTopLeft") --[[@as AtlasInfo]]).width)
        Exists(C_Texture.GetAtlasInfo("RedButton-Exit"))
        Exists(C_Texture.GetAtlasInfo("RedButton-Expand"))
        Exists(C_Texture.GetAtlasInfo("RedButton-MiniCondense"))
    end
    Exists(Addon:GetStyle())
end

function Tests:CallsExist()
    Exists(C_Timer.After)
    Exists(C_AddOns.GetAddOnMetadata)
    Exists(Settings.RegisterAddOnCategory)
    Exists(Screenshot)
    Exists(GetInstanceInfo)
    Exists(GetRealZoneText)
    Exists(C_Item.GetItemInfo)
    Exists(C_Item.GetItemInfoInstant)
    Exists(C_Item.GetItemQualityColor)
    Exists(IsModifiedClick)
    Exists(HandleModifiedItemClick)
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(C_Item.GetItemStats or GetItemStats)
    Exists(C_EventUtils.IsEventValid)
    Exists(GetNumLootItems)
    Exists(GetLootSlotLink)
    Exists(GetLootRollItemLink)
    Exists(tContains)
    Exists(GetServerTime)
    Exists(INSTANCE_RESET_SUCCESS)
    Exists(SetPortraitTextureFromCreatureDisplayID)
    Exists(C_Texture.GetAtlasInfo("ChallengeMode-SpikeyStar"))
    Exists(C_Texture.GetAtlasInfo("BossBanner-PortraitBorder"))
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(Addon.isEra or C_LootHistory.GetSortedDropsForEncounter)
    Exists(ITEM_CLASSES_ALLOWED)
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(Addon.isEra and GetNumTalentTabs or C_ClassTalents.GetActiveConfigID)
end

-- The fourth value is the hex code, not an alpha to pass on to SetTextColor.
function Tests:QualityColorEndsInHex()
    AreEqual("string", type((select(4, C_Item.GetItemQualityColor(3)))))
end

---What the wishlist asks of the client (Core\Wishes.lua): one of the two ways to add to a tooltip.
function Tests:WishlistCallsExist()
    Exists(C_Item.GetItemCount)
    Exists(Item.CreateFromItemID)
    Exists(C_Texture.GetAtlasInfo("auctionhouse-icon-favorite"))
    Exists(C_Texture.GetAtlasInfo("auctionhouse-icon-favorite-off"))
    Exists(GameTooltip:HasScript("OnTooltipSetItem") or TooltipDataProcessor.AddTooltipPostCall)
end

---The quest log, which each client reads in its own way, and the group (Core\Quests.lua, Core\Group.lua).
function Tests:QuestAndGroupCallsExist()
    Exists(C_QuestLog.GetQuestObjectives)
    Exists(C_QuestLog.IsQuestFlaggedCompleted)
    ---@diagnostic disable-next-line: wrong-flavor-api
    Exists(Addon.isEra and GetQuestLogTitle or C_QuestLog.GetInfo)
    Exists(ITEM_STARTS_QUEST)
    Exists(UnitInRaid)
    Exists(C_Texture.GetAtlasInfo("classicon-priest"))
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
    Exists(C_Texture.GetAtlasInfo("bags-greenarrow"))
    if PawnIsReady then
        Exists(PawnShouldItemLinkHaveUpgradeArrow)
        Exists(PawnIsItemAnUpgrade)
        Exists(PawnGetItemData)
    end
    if ForeverLevelingBiS_API then Exists(ForeverLevelingBiS_API.IsUpgrade) end
    if CheapUpgrades then Exists(CheapUpgrades.WatchedInfo) end
    if ForeverGearAPI then Exists(ForeverGearAPI.GetActiveProfileName) end
    if BlackthornesEquipment then
        Exists(BlackthornesEquipment.Compare.WearableUpgrade)
        Exists(BlackthornesEquipment.OffSpec.Judge)
    end
    if GearMatic then Exists(GearMatic.BagOverlay.MarkerVerdict) end
    if GearDelta then Exists(GearDelta.Model.CompareItem) end
    if ForeverMyBis then
        Exists(ForeverMyBis.Compare)
        Exists(ForeverMyBis.UpgradeVerdict)
        Exists(ForeverMyBis.INVTYPE_SLOTS.INVTYPE_NECK)
        -- The names that Spoilsight makes for the player's own specs.
        for _, spec in ipairs(Addon:GetSpecs()) do
            Exists(ForeverMyBis.specs[Addon.GetSpecSlug(spec)])
        end
    end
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
    Exists(GroupLootFrame1)
    Exists(GroupLootFrame4)
    Exists(GameFontNormalOutline)
    Exists(GameFontNormalSmall)
end

---What the rolls of the group need (Core\GroupRolls.lua, UI\RollFaces.lua, Core\Needs.lua).
function Tests:GroupRollsCanBeRead()
    if Addon.isEra then
        local history = C_LootHistory --[[@as SpoilsightEraHistory]]
        Exists(history.GetNumItems)
        Exists(history.GetItem)
        Exists(history.GetPlayerInfo)
    else
        ---@diagnostic disable-next-line: wrong-flavor-api
        AreEqual("number", type(C_LootHistory.GetLootHistoryTime()))
    end
    Exists(SetPortraitTexture)
    Exists(PlaySoundFile)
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
    Exists(GetLootRollItemInfo)
    AreEqual("string", type(C_CurrencyInfo.GetCoinTextureString(12345)))
    local name, _, _, _, _, _, _, _, _, _, vendor, classID, _, bindType = C_Item.GetItemInfo(6948)
    if name then
        AreEqual(0, vendor)
        AreEqual("number", type(classID))
        AreEqual(1, bindType)
    end
    if Auctionator then
        Exists(Auctionator.API.v1.GetAuctionPriceByItemLink)
        Exists(Auctionator.API.v1.GetDisenchantPriceByItemLink)
    end
    if TSM_API then
        Exists(TSM_API.ToItemString)
        Exists(TSM_API.GetCustomPriceValue)
    end
end

---All three talent trees of the class (Core\Specs.lua), and on Forever how the points are read.
function Tests:SpecsAreKnown()
    AreEqual(3, #Addon:GetSpecs())
    if not Addon.isEra then
        Exists(GetNumSpecGroups)
        Exists(C_SpecializationInfo.GetCombatConfigIDForSpecGroup)
        Exists(C_Traits.GetGroupCurrencyInfo)
    end
end

---The recipe subclasses have names, for the checkboxes (Core\Filter.lua).
function Tests:ProfessionsHaveNames()
    Exists(C_Item.GetItemSubClassInfo(9, 2))
    Exists(ITEM_SPELL_KNOWN)
end

---What inspecting the group needs (Talents\Inspect.lua).
function Tests:GroupCanBeInspected()
    Exists(NotifyInspect)
    Exists(CanInspect)
    Exists(CheckInteractDistance)
    if not Addon.isEra then
        Exists(C_Traits.HasValidInspectData)
        Exists(Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID)
    end
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end
--@end-debug@
