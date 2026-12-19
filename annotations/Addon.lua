---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field isEra boolean Classic Era rather than WoW: Forever
---@field db AddonDB
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository
---@field sourceKinds { loot: "loot", rate: "rate" }

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal

---@class AddonProfile
---@field sources table<string, SpoilsightSourceSettings> per kind of source

---@class SpoilsightSourceSettings
---@field order string[] the source keys in the player's order; sources not in it follow by priority
---@field off table<string, true> the sources switched off

---A loot or rate source: an adapter for another addon (Sources\).
---@class SpoilsightSource
---@field key string saved in the settings
---@field name string shown in the options
---@field priority integer the default order, lowest first
---@field IsAvailable fun(): boolean its addon is loaded and has its data
---@field GetBoss? fun(npcID: number): SpoilsightFoundBoss? a loot source: the boss's items
---@field GetChance? fun(npcID: number, itemID: number): number?, number?, number? a rate source: chance in percent, drops, kills

---A boss as one loot source knows it.
---@class SpoilsightFoundBoss
---@field name? string
---@field dungeon? string
---@field items number[] item IDs

---A boss's loot merged from every source.
---@class SpoilsightBossLoot
---@field npcID number
---@field name? string
---@field dungeon? string
---@field items SpoilsightLootItem[]

---@class SpoilsightLootItem
---@field itemID number
---@field source string the first loot source in the order that has it
---@field sources table<string, true> every loot source that has it
---@field chance? number in percent
---@field rateSource? string the rate source the chance came from
---@field drops? number how often it was seen to drop
---@field kills? number the kills the chance rests on

---@class AddonGlobal
---@field dev? AddonDevData

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, true> the kinds taken

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)
