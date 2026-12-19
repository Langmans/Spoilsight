---@meta
-- The other addons' data the sources (Sources\) read: only the parts they use. None of these has a
-- versioned API except LootDBLua, so every adapter also checks the shape at run time.

---ForeverDungeonJournal's namespace.
---@class ForeverDungeonJournalNS
---@field DB table<string, ForeverDungeonJournalDungeon>
---@field GetBossSharedLoot? fun(dungeon: string, boss: ForeverDungeonJournalBoss): ForeverDungeonJournalRow[]?

---@class ForeverDungeonJournalDungeon
---@field bosses? ForeverDungeonJournalBoss[]

---@class ForeverDungeonJournalBoss
---@field name string
---@field npcID? number
---@field loot? ForeverDungeonJournalRow[]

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
---@field items? AtlasLootBoss[]

---A boss: rows per difficulty under number keys.
---@class AtlasLootBoss
---@field name? string
---@field npcID? number|number[]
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
