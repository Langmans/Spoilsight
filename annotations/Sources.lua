---@meta
-- The other addons' data the sources (Sources\) read: only the parts they use. None of these has a
-- versioned API except LootDBLua, so every adapter also checks the shape at run time.

---ForeverDungeonJournal's namespace.
---@class ForeverDungeonJournalNS
---@field DB table<string, ForeverDungeonJournalDungeon>
---@field GetBossSharedLoot? fun(dungeon: string, boss: ForeverDungeonJournalBoss): ForeverDungeonJournalRow[]?
---@field INSTANCE_ID_TO_DUNGEON table<integer, string> for one with several wings a name DB does not have
---@field RUNLOG_ENCOUNTERS table<integer, string[]> encounter ID -> { dungeon, boss }
---@field CurrentDungeon fun(): string? the dungeon or wing the player is in
---@field OpenItemSource fun(itemID: number): boolean opens the journal at the item
---@field IsFavouriteItem fun(itemID: number): boolean
---@field OpenBossPage fun(dungeon: string, place: integer) turns its window to a boss, without showing it

---@class ForeverDungeonJournalDungeon
---@field level? string "13-20", or "60"
---@field bosses? ForeverDungeonJournalBoss[]

---@class ForeverDungeonJournalBoss
---@field name string
---@field npcID? number
---@field loot? ForeverDungeonJournalRow[]
---@field rare? boolean
---@field optional? boolean
---@field trash? boolean the dungeon's trash, not a boss
---@field recipeTab? boolean the dungeon's recipes, not a boss
---@field childOf? string one of several that make up another boss
---@field trackerHidden? boolean summoned for a quest

---{ itemID, name, "Slot, Type", quality }
---@alias ForeverDungeonJournalRow (number|string)[]

---@type ForeverDungeonJournalNS?
ForeverDungeonJournal_NS = nil

---@type Frame?
ForeverDungeonJournalFrame = nil

---@class AtlasLootLib
---@field ItemDB AtlasLootItemDB
---@field Data { Droprate: AtlasLootDroprate }
---@field Addons? AtlasLootAddons
---@field Locales table<string, string>
---@field GUI? { frame: AtlasLootFrame? }
---@field db { GUI: { selected: (string|integer)[] } } the module, dungeon, boss, difficulty and page it shows

---@class AtlasLootSelector
---@field SetSelected fun(self: AtlasLootSelector, id: string|integer) chooses it as a click would; nothing when its list lacks it

---AtlasLoot's window.
---@class AtlasLootFrame: Frame
---@field moduleSelect AtlasLootSelector
---@field subCatSelect AtlasLootSelector
---@field boss AtlasLootSelector

---AtlasLoot's own addons, the favourites among them.
---@class AtlasLootAddons
---@field GetAddon fun(self: AtlasLootAddons, name: "Favourites"): AtlasLootFavourites?

---@class AtlasLootFavourites
---@field IsEnabled fun(self: AtlasLootFavourites): boolean
---@field IsFavouriteItemID fun(self: AtlasLootFavourites, itemID: number): (boolean|string[])? the sets it is in, for a part of one

---@class AtlasLootItemDB
---@field Get fun(self: AtlasLootItemDB, module: string): table<string, AtlasLootDungeon>?

---@class AtlasLootDroprate
---@field GetData fun(self: AtlasLootDroprate, npcID: number, itemID: number): number?

---A dungeon of a loot module; the module also holds AtlasLoot's own entries of other shapes.
---@class AtlasLootDungeon
---@field name? string
---@field InstanceID? integer several wings can have the same one
---@field MapID? integer the area, which a dungeon without a name is called by
---@field LevelRange? integer[] the level to enter, and the lowest and highest it is for
---@field items? AtlasLootBoss[]

---A boss: rows per difficulty under number keys.
---@class AtlasLootBoss
---@field name? string
---@field npcID? number|number[]
---@field specialType? string "rare" for one that is not always there
---@field ExtraList? boolean trash, keys and the like
---@field [integer] AtlasLootRow[]

---{ position, itemID or a header text, ... }
---@alias AtlasLootRow (number|string)[]

---@type AtlasLootLib?
AtlasLoot = nil

---@class LootDBLuaLib
---@field GetMobDrops fun(npcID: number): LootDBLuaDrop[]?

---@class LootDBLuaDrop
---@field itemID number
---@field chancePercent? number
---@field drops? number
---@field trials? number

---@type LootDBLuaLib?
LootDBLua = nil

---@class DropTablesLib
---@field GetChance fun(npcID: number, itemID: number): number?, number? the chance in percent, and the looted corpses

---@type DropTablesLib?
DropTablesData = nil

---Unfit-1.0.
---@class UnfitLib
---@field IsItemUnusable fun(self: UnfitLib, item: number): boolean?

---LibAppropriateItems-1.0.
---@class LibAppropriateItems
---@field IsAppropriate fun(self: LibAppropriateItems, item: number): boolean? true for the class's own armor, false for what it can wear too, nil for what it cannot

---Pawn. Whether an item should have its green arrow; nil when it does not know yet.
---@type (fun(link: string, checkLevel: boolean?): boolean?)?
PawnShouldItemLinkHaveUpgradeArrow = nil
---@type (fun(): boolean?)?
PawnIsReady = nil

---@class PawnItem

---One of the player's scales an item scores better for.
---@class PawnUpgrade
---@field LocalizedScaleName string "Mage: Fire", or the name the player gave it
---@field PercentUpgrade number 0.15 for 15%; 100 for an empty slot

---@type (fun(link: string): PawnItem)?
PawnGetItemData = nil
---@type (fun(item: PawnItem): PawnUpgrade[]?)?
PawnIsItemAnUpgrade = nil

---What Cheap Upgrades makes of an item for one spec.
---@class CheapUpgradesInfo
---@field state string "upgrade", or another verdict
---@field specName string
---@field pct? number the gain in percent; none for an empty slot
---@field reqLevel? integer when the player's level is too low

---@class CheapUpgradesAddon
---@field ctx? table what it knows of the player's gear, once it has looked
---@field WatchedInfo fun(self: CheapUpgradesAddon, link: string): { info: CheapUpgradesInfo }[]

---@type CheapUpgradesAddon?
CheapUpgrades = nil

---ForeverGear's public API.
---@class ForeverGearPublicAPI
---@field IsReady fun(self: ForeverGearPublicAPI): boolean
---@field IsUpgrade fun(self: ForeverGearPublicAPI, link: string): boolean
---@field GetActiveProfileName fun(self: ForeverGearPublicAPI): string?

---@type ForeverGearPublicAPI?
ForeverGearAPI = nil

---@class BlackthornesVerdict
---@field specName string
---@field percent? number the gain in percent, when there is something to compare with

---@class BlackthornesJudge
---@field Judge fun(self: BlackthornesJudge, link: string): BlackthornesVerdict?

---@class BlackthornesCompare: BlackthornesJudge
---@field WearableUpgrade fun(verdict: BlackthornesVerdict?): boolean

---@class BlackthornesEquipmentAddon
---@field Compare BlackthornesCompare
---@field OffSpec BlackthornesJudge no verdict when the player has no off-spec

---@type BlackthornesEquipmentAddon?
BlackthornesEquipment = nil

---Forever Leveling BiS's public API; GetGain since its version 2.
---A spec the player follows there.
---@class ForeverLevelingBiSLine
---@field label? string with its icon and class color

---@class ForeverLevelingBiSAPI
---@field IsUpgrade fun(link: string): boolean
---@field GetGain? fun(link: string, line?: integer): number?, boolean? the gain over what is worn, and whether it still loads
---@field GetSpecLines? fun(): ForeverLevelingBiSLine[]
---@field UPGRADE_GAIN? number the least gain it shows as an upgrade
---@field GetWishLists? fun(): ForeverLevelingBiSWishList[]? since version 6; nil before it has its data
---@field OnWishListChanged? fun(func: fun()) since version 6

---@class ForeverLevelingBiSWishList
---@field items { id: integer, by: string? }[] by: who added it, on a list of the account

---@type ForeverLevelingBiSAPI?
ForeverLevelingBiS_API = nil

---What GearMatic marks an item in the bags with.
---@class GearMaticVerdict
---@field upgrade boolean

---@class GearMaticOverlay
---@field MarkerVerdict fun(link: string): GearMaticVerdict?

---@class GearMaticAddon
---@field BagOverlay GearMaticOverlay
---@field db { global: { dropMapFavorites: table<integer, boolean>? } }

---@type GearMaticAddon?
GearMatic = nil

---What GearDelta makes of an item: per spec its change in percent; none for one that is worn.
---@class GearDeltaResult
---@field specs? table<string, { pct: number, specName: string }>

---@class GearDeltaModel
---@field CompareItem fun(self: GearDeltaModel, link: string): GearDeltaResult|false|nil false for what is no gear, nil while it loads

---@class GearDeltaAddon
---@field Model GearDeltaModel

---@type GearDeltaAddon?
GearDelta = nil

---@class AuctionatorAPI
---@field GetAuctionPriceByItemLink fun(caller: string, link: string): number?
---@field GetDisenchantPriceByItemLink fun(caller: string, link: string): number?

---@class AuctionatorAddon
---@field API { v1: AuctionatorAPI }

---@type AuctionatorAddon?
Auctionator = nil

---@class TradeSkillMasterAPI
---@field ToItemString fun(link: string): string?
---@field GetCustomPriceValue fun(source: string, item: string): number?

---@type TradeSkillMasterAPI?
TSM_API = nil

---LibForeverLoot-1.0. Its records are its own tables: only to be read.
---@class LibForeverLoot
---@field GetInstances fun(self: LibForeverLoot): LibForeverLootInstance[]
---@field GetInstancesForMap fun(self: LibForeverLoot, instanceID: integer): LibForeverLootInstance[]? one, or one per wing
---@field GetBossByCreature fun(self: LibForeverLoot, npcID: number): LibForeverLootBoss?
---@field GetBossByEncounter fun(self: LibForeverLoot, encounterID: integer): LibForeverLootBoss?
---@field GetInstanceName fun(self: LibForeverLoot, instance: LibForeverLootInstance): string in the game's language
---@field GetBossName fun(self: LibForeverLoot, boss: LibForeverLootBoss): string in the game's language

---@class LibForeverLootInstance
---@field kind string "dungeon", "raid" or "world"
---@field minLevel integer
---@field maxLevel integer
---@field bosses LibForeverLootBoss[]

---@class LibForeverLootBoss
---@field kind string "boss", "rare" or "chest"; "shared" and "trash" for what is not one boss's
---@field creatures? integer[] its npcIDs
---@field seen? integer the kills its chances rest on
---@field inShared? boolean all it drops is in the shared record
---@field loot number[] { itemID, chance, itemID, chance, … }; 0 for a chance not known

---@class SourceSeekLib
---@field GetDropChance fun(self: SourceSeekLib, itemID: number, kind: string, id: number): number?, number?, number? chance in percent, drops, samples

---@type SourceSeekLib?
SourceSeekDB = nil
