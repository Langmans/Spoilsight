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

---@class ForeverDungeonJournalDungeon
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

---@class AtlasLootLib
---@field ItemDB AtlasLootItemDB
---@field Data { Droprate: AtlasLootDroprate }

---@class AtlasLootItemDB
---@field Get fun(self: AtlasLootItemDB, module: string): table<string, AtlasLootDungeon>?

---@class AtlasLootDroprate
---@field GetData fun(self: AtlasLootDroprate, npcID: number, itemID: number): number?

---A dungeon of a loot module; the module also holds AtlasLoot's own entries of other shapes.
---@class AtlasLootDungeon
---@field name? string
---@field InstanceID? integer several wings can have the same one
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

---Forever Leveling BiS's public API; GetGain since its version 2.
---@class ForeverLevelingBiSAPI
---@field IsUpgrade fun(link: string): boolean
---@field GetGain? fun(link: string): number?, boolean? the gain over what is worn, and whether it still loads

---@type ForeverLevelingBiSAPI?
ForeverLevelingBiS_API = nil

---What GearMatic marks an item in the bags with.
---@class GearMaticVerdict
---@field upgrade boolean

---@class GearMaticOverlay
---@field MarkerVerdict fun(link: string): GearMaticVerdict?

---@class GearMaticAddon
---@field BagOverlay GearMaticOverlay

---@type GearMaticAddon?
GearMatic = nil

---What GearDelta makes of an item: per spec its change in percent; none for one that is worn.
---@class GearDeltaResult
---@field specs? table<string, { pct: number }>

---@class GearDeltaModel
---@field CompareItem fun(self: GearDeltaModel, link: string): GearDeltaResult|false|nil false for what is no gear, nil while it loads

---@class GearDeltaAddon
---@field Model GearDeltaModel
---@field IconSpecResult fun(self: GearDeltaAddon, result: GearDeltaResult): { pct: number }? for the spec it shows on icons

---@type GearDeltaAddon?
GearDelta = nil

---@class SourceSeekLib
---@field GetDropChance fun(self: SourceSeekLib, itemID: number, kind: string, id: number): number?, number?, number? chance in percent, drops, samples

---@type SourceSeekLib?
SourceSeekDB = nil
