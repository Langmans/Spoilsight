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
---@field enterModes { minimized: "minimized", open: "open", closed: "closed" }

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal

---@class AddonProfile
---@field sources table<string, SpoilsightSourceSettings> per kind of source
---@field onEnter string what the window does on entering a dungeon, a value of Addon.enterModes
---@field position SpoilsightPosition

---The window's top left corner, once the player has moved it.
---@class SpoilsightPosition
---@field left? number
---@field top? number

---@class SpoilsightSourceSettings
---@field order string[] the source keys in the player's order; sources not in it follow by priority
---@field off table<string, true> the sources switched off

---A loot or rate source: an adapter for another addon (Sources\).
---@class SpoilsightSource
---@field key string saved in the settings
---@field name string shown in the options
---@field priority integer the default order, lowest first
---@field IsAvailable fun(): boolean its addon is loaded and has its data
---@field GetBoss? fun(key: number|string): SpoilsightFoundBoss? a loot source: the boss's items
---@field GetDungeon? fun(instanceID: integer): SpoilsightDungeon? a loot source: an instance's bosses
---@field GetEncounter? fun(encounterID: integer): string? a loot source: the boss of an encounter
---@field OpenItem? fun(itemID: number) a loot source: opens its own window at the item
---@field GetChance? fun(npcID: number, itemID: number): number?, number?, number? a rate source: chance in percent, drops, kills

---A boss as one loot source knows it.
---@class SpoilsightFoundBoss
---@field name? string
---@field dungeon? string
---@field items number[] item IDs

---A boss's loot merged from every source.
---@class SpoilsightBossLoot
---@field key number|string the boss's npcID, or its name when the source has none
---@field name? string
---@field dungeon? string
---@field items SpoilsightLootItem[]

---An instance as a loot source knows it: its bosses in order.
---@class SpoilsightDungeon
---@field name string
---@field bosses SpoilsightDungeonBoss[]

---@class SpoilsightDungeonBoss
---@field key number|string for GetBossLoot
---@field name string
---@field rare? boolean not always there: a rare spawn, or summoned

---The dungeon the window shows (Core\Run.lua).
---@class SpoilsightRun
---@field instanceID integer
---@field dungeon SpoilsightDungeon
---@field killed table<integer, true> by the boss's place in the list
---@field current integer the boss that shows, by its place in the list
---@field open boolean the player wants the window
---@field minimized boolean only the title line
---@field listing boolean the list of bosses instead of the current one's loot
---@field away boolean the player left the dungeon

---@class SpoilsightWindow: Frame, BackdropTemplate
---@field title FontString
---@field subtitle FontString
---@field footer FontString
---@field titleButton Button
---@field previous Button
---@field next Button
---@field minimize Button
---@field close Button
---@field rows SpoilsightRow[]
---@field waiting boolean an item's name is still loading

---A line of the window: an item or a boss.
---@class SpoilsightRow: Button
---@field window SpoilsightWindow
---@field item? SpoilsightLootItem
---@field boss? integer
---@field icon Texture
---@field name FontString
---@field detail FontString
---@field right FontString
---@field open SpoilsightOpenButton

---@class SpoilsightOpenButton: Button
---@field row SpoilsightRow

---@class SpoilsightLootItem
---@field itemID number
---@field source string the first loot source in the order that has it
---@field sources table<string, true> every loot source that has it
---@field opener? string the first of those that can open its window at the item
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
