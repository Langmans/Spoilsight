---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field WISH_ICON string the wishlist's star, for in a text
---@field UPGRADE_ICON string the green arrow, for in a text
---@field PADDING number between a window's edge and what is in it
---@field isEra boolean Classic Era rather than WoW: Forever
---@field startQuests table<integer, integer> item ID -> the quest it starts (Data\StartQuests.lua)
---@field db AddonDB
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository
---@field sourceKinds { loot: "loot", rate: "rate" }
---@field fits { mine: "mine", other: "other", no: "no" }
---@field enterModes { minimized: "minimized", wanted: "wanted", open: "open", closed: "closed" }

---A spec of the player's class (Core\Specs.lua).
---@class SpoilsightSpec
---@field id integer the retail game's for that talent tree
---@field group integer its group in Forever's talent tree
---@field name string
---@field english string its name in English
---@field icon number
---@field wants table<string, true> the stats that suit it
---@field shield? boolean it uses a shield

---Spec ID, its group in Forever's talent tree, the kind of spec, whether it uses a shield, its English name, and its icon.
---@class SpoilsightSpecData
---@field [1] integer
---@field [2] integer
---@field [3] string
---@field [4] boolean
---@field [5] string
---@field [6] integer

---C_Traits.GetGroupDisplayInfoByTreeID's: a group of Forever's talent tree, which is a tree to the player.
---@class SpoilsightTalentGroup
---@field groupID integer
---@field displayName string
---@field icon number

---C_Traits.GetGroupCurrencyInfo's: the points in such a group.
---@class SpoilsightTalentPoints
---@field traitNodeGroupID integer
---@field currencyInfos { spent: integer }[]

---One of the class checks to choose from (Core\Fit.lua).
---@class SpoilsightClassCheck: SpoilsightAdapter
---@field Check fun(itemID: number, builtIn: boolean?): boolean? true for the class's own kind, false for what it can use too, nil for what it cannot

---@class AddonChar
---@field specs? table<integer, true> the specs the player ticked
---@field run? SpoilsightRun the run of the last logout or reload, until it goes on
---@field wishes table<integer, SpoilsightWish> the starred items, by item ID

---Where a starred item drops (Core\Wishes.lua).
---@class SpoilsightWish
---@field boss string
---@field dungeon string

---@class AddonDB: AceDBObject-3.0
---@field char AddonChar
---@field profile AddonProfile
---@field global AddonGlobal

---@class AddonProfile
---@field sources table<string, SpoilsightSourceSettings> per kind of source
---@field followSources boolean the loot sources' own windows go to the run's boss
---@field onEnter string what the window does on entering a dungeon, a value of Addon.enterModes
---@field position SpoilsightPosition
---@field dungeons AddonDungeonSettings
---@field minimap LibDBIcon.button.DB the button on the minimap: hidden or not, and where
---@field classCheck string the key of the class check (Core\Fit.lua)
---@field onlyMine boolean the window leaves out what is not for the player
---@field hidden table<string, true> the kinds of loot left out (Core\Filter.lua)
---@field favouritesOff table<string, true> the keys of the addons whose favourites do not count (Wishlists\)
---@field rollHelp boolean a line beside the roll window (UI\RollHelp.lua)
---@field rollValue boolean what the item sells for, below that line
---@field rollDisenchant boolean and what disenchanting it gives
---@field prices string the key of the addon that knows prices, "auto" or "none" (Prices\)
---@field groupRolls boolean what the others roll, beside the group frames (UI\GroupRolls.lua)
---@field groupRollSide string the side of those frames: "auto", "LEFT" or "RIGHT"
---@field rollFaces string whose portraits show beside the roll window (UI\RollFaces.lua)
---@field ninjaSound string the name of a sound of LibSharedMedia (Core\Needs.lua)
---@field portraits boolean the bosses' faces show
---@field grow string where the window grows, a value of Addon.growModes
---@field style string the key of the window's style, or "auto" (UI\Style.lua)
---@field upgrades string the key of the addon that says what an upgrade is, "auto" or "none" (Upgrades\)
---@field bis string the key of the addon with the best-in-slot lists, "auto" or "none" (Bis\)

---The list of dungeons (UI\Dungeons.lua), and its top left corner once the player has moved it.
---@class AddonDungeonSettings
---@field all boolean also the dungeons that are not for the player's level
---@field sort string the key of a column
---@field left? number
---@field top? number

---The window's corner that stays put, once the player has moved it: the top left one, or the bottom
---left one when it grows up.
---@class SpoilsightPosition
---@field left? number
---@field top? number
---@field bottom? number
---@field grow? string the Addon.growModes value it was saved for

---@class SpoilsightSourceSettings
---@field order string[] the source keys in the player's order; sources not in it follow by priority
---@field off table<string, true> the sources switched off

---What another addon or library brings, as Core\Adapters.lua handles every kind.
---@class SpoilsightAdapter
---@field key string saved in the settings
---@field name string shown in the options
---@field addon? string what its addon is called on CurseForge, for who does not have it
---@field forever? boolean its addon is only there for Forever
---@field IsUsable fun(): boolean its addon is there and can be asked
---@field WhyMissing? fun(): string? what to say of it in a dropdown when it cannot be used; nil leaves it out

---What a function of an adapter can give; the caller knows which.
---@alias SpoilsightAnswer boolean|number|string|table|nil

---A list of one kind of adapter.
---@class SpoilsightAdapters
---@field topic string the category in the log
---@field setting? string the profile's field with the key of the chosen one
---@field missing? string what to say in a dropdown of one that is not there
---@field list SpoilsightAdapter[]

---@class SpoilsightAdapterOption
---@field name string
---@field desc string
---@field order integer
---@field auto? string the name of the automatic choice, for a kind that has it
---@field none? string the name of the choice for none
---@field OnChanged fun()

---An addon that can say what an upgrade is (Upgrades\).
---@class SpoilsightUpgradeSource: SpoilsightAdapter
---@field wait? number the seconds after which it has time for more, for one that spreads its work
---@field IsUpgrade fun(link: string): boolean? nil when it cannot say yet
---@field EachSpec? fun(link: string, Add: fun(name: string?, percent: number?)) the specs an upgrade is for, with the gain in percent

---An addon with best-in-slot lists (Bis\).
---@class SpoilsightBisSource: SpoilsightAdapter
---@field minLevel? integer the level its lists are of use from
---@field GetPlace fun(itemID: integer, spec: SpoilsightSpec, class: string): (integer|string)?, string? the place on the list, or a word for it, and the list's name

---A spec's places on ForeverMyBIS's lists, by item.
---@class SpoilsightBisPlaces
---@field made table? the addon's own list at the time
---@field level integer the player's
---@field ranks table<integer, integer>
---@field lists table<integer, string>

---The part of ForeverMyBIS that is used.
---@class ForeverMyBis
---@field meta ForeverMyBisMeta
---@field state ForeverMyBisState
---@field slots ForeverMyBisSlot[]
---@field loadouts table<string, table>
---@field Loadout fun(specID: string, faction: string, level: integer|string): table<string, ForeverMyBisEntry?>
---@field GameId fun(id: integer): integer the game's ID, for a copy with a random suffix
---@field specs table<string, table>
---@field INVTYPE_SLOTS table<string, table> the slots for the game's INVTYPE_ words
---@field Compare fun(link: string, specID: string): ForeverMyBisComparison?
---@field UpgradeVerdict fun(comparison: ForeverMyBisComparison, isRed: boolean?): boolean

---@class ForeverMyBisComparison
---@field pct integer? the gain; none against an empty slot
---@field red boolean? the player misses something it requires

---@class ForeverMyBisMeta
---@field minLevel integer
---@field maxLevel integer

---@class ForeverMyBisState
---@field faction string
---@field current table? the list in its window, a new table each time it is made

---@class ForeverMyBisSlot
---@field key string

---@class ForeverMyBisEntry
---@field p (integer|false)? the pick
---@field c ForeverMyBisChoice[]?

---@class ForeverMyBisChoice
---@field [1] integer the item
---@field [2] number its score

---@type ForeverMyBis?
ForeverMyBis = nil

---@class BistooltipEntry
---@field class_name string
---@field spec_name string
---@field slots BistooltipSlot[]

---@class BistooltipSlot
---@field ranks string

---@type table<integer, BistooltipEntry[]>?
Bistooltip_items = nil

---@type string[]?
Bistooltip_phases = nil

---The part of Loon Best In Slot that is used.
---@class LoonBestInSlot
---@field L table<string, string>
---@field ItemsByIdAndSpec table<integer, table<string, LoonEntry>>

---@class LoonEntry
---@field Bis string each list the item is on with its rank: "PreRaid Alt; Raid BIS"

---@type LoonBestInSlot?
LBIS = nil

---An addon that knows what items are worth (Prices\), in copper; nil or 0 for what it does not know.
---@class SpoilsightPriceSource: SpoilsightAdapter
---@field GetAuction fun(link: string): number?
---@field GetDisenchant fun(link: string): number?

---What knows about quests (Quests\); each has only the functions it can answer.
---@class SpoilsightQuestSource: SpoilsightAdapter
---@field GetStartQuest? fun(itemID: integer): integer? the quest an item starts
---@field IsNeeded? fun(itemID: integer): boolean a quest still asks for an item
---@field GetQuest? fun(questID: integer): SpoilsightQuest? what a quest asks of a character
---@field GetQuestName? fun(questID: integer): string?

---What a quest asks of a character; the masks are 0 or nil for everyone.
---@class SpoilsightQuest
---@field requiredLevel integer?
---@field requiredRaces integer?
---@field requiredClasses integer?
---@field preQuestGroup integer[]? the quests that all have to be done before
---@field preQuestSingle integer[]? the quests of which one has to be done before

---The part of LibForeverData that is used.
---@class LibForeverData
---@field Quest fun(questID: integer): SpoilsightQuest?
---@field Name fun(kind: string, id: integer): string?

---@type LibForeverData?
LibForeverData = nil

---The part of QuestieDB that is used. Types\ in QuestieDB has the rest.
---@class QuestieDBLibrary
---@field Item QuestieDBItems
---@field Quest QuestieDBQuests

---@class QuestieDBItems
---@field startQuest fun(itemID: integer): integer?

---@class QuestieDBQuests
---@field Exists fun(questID: integer): boolean
---@field name fun(questID: integer): string?
---@field requiredLevel fun(questID: integer): integer?
---@field requiredRaces fun(questID: integer): integer?
---@field requiredClasses fun(questID: integer): integer?
---@field preQuestGroup fun(questID: integer): integer[]?
---@field preQuestSingle fun(questID: integer): integer[]?

---@type QuestieDBLibrary?
LibQuestieDB = nil

---@type (fun(contract: integer, addonName: string): QuestieDBLibrary?)?
GetLibQuestieDB = nil

---@class PolestarAPI
---@field IsItemNeeded fun(itemID: integer): boolean

---@class PolestarAddon
---@field API PolestarAPI

---@type PolestarAddon?
Polestar = nil

---A way to learn the spec of a member of the group (Talents\).
---@class SpoilsightTalentSource: SpoilsightAdapter
---@field GetSpec fun(unit: string): SpoilsightSpec? nil when it does not know

---The part of LibSpecialization that is used: the spec is its group in Forever's talent tree.
---@class LibSpecialization
---@field RegisterGroup fun(owner: table, callback: fun(groupID: integer, role: string, position: string, player: string))

---An addon whose favourites count for the wishlist (Wishlists\).
---@class SpoilsightFavouriteSource: SpoilsightAdapter
---@field IsFavourite fun(itemID: integer): boolean

---A loot or rate source: an adapter for another addon (Sources\).
---@class SpoilsightSource: SpoilsightAdapter
---@field priority integer the default order, lowest first
---@field GetBoss? fun(key: number|string): SpoilsightFoundBoss? a loot source: the boss's items
---@field GetDungeon? fun(instanceID: integer): SpoilsightDungeon? a loot source: an instance's bosses
---@field GetDungeons? fun(): SpoilsightListedDungeon[] a loot source: every dungeon it knows, in no order
---@field GetEncounter? fun(encounterID: integer): string?, integer? a loot source: the boss of an encounter, and its npcID when known
---@field OpenItem? fun(itemID: number) a loot source: opens its own window at the item
---@field GetWindow? fun(): Frame? a loot source: its own window, once it is made; goes with ShowBoss
---@field ShowBoss? fun(key: number|string) a loot source: puts its own window at a boss, if it has that one
---@field GetChance? fun(npcID: number, itemID: number): number?, number?, number? a rate source: chance in percent, drops, kills

---A boss as one loot source knows it.
---@class SpoilsightFoundBoss
---@field name? string
---@field dungeon? string
---@field items number[] item IDs
---@field origins? SpoilsightOrigins where else in its dungeon they come from
---@field page? string the source's own key for the dungeon, for ShowBoss
---@field place? integer the boss's place in the source's list of that dungeon

---Where the items of one dungeon come from, as one loot source knows it.
---@class SpoilsightOrigins
---@field bosses table<integer, string[]> item ID -> the names of the bosses that drop it
---@field trash table<integer, true> the items ordinary mobs drop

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

---A dungeon, wing or raid of the list, with the levels it is for.
---@class SpoilsightListedDungeon: SpoilsightDungeon
---@field minLevel integer
---@field maxLevel integer

---@class SpoilsightDungeonBoss
---@field key number|string for GetBossLoot
---@field name string
---@field rare? boolean not always there: a rare spawn, or summoned

---The dungeon the window shows (Core\Run.lua).
---@class SpoilsightRun
---@field instanceID integer
---@field dungeon SpoilsightDungeon
---@field killed table<integer, true> by the boss's place in the list
---@field kills integer[] those places in the order they died
---@field drops table<integer, integer[]> the item IDs each boss dropped, by its place (Core\Drops.lua)
---@field encounters table<integer, integer> the encounter IDs of the dead ones, by their place
---@field current integer the boss that shows, by its place in the list
---@field open boolean the player wants the window
---@field minimized boolean only the title line
---@field deciding boolean the next draw sets minimized, by whether the boss has something for the player
---@field listing boolean the list of bosses instead of the current one's loot
---@field away boolean the player left the dungeon
---@field savedAt? integer the server's time at the last logout or reload
---@field levels? string the levels of a dungeon the player only looks into

---A kind of roll window (UI\RollHelp.lua).
---@class SpoilsightRollWindow
---@field name string of the frames, with a number after it, or of the list they are in
---@field side "LEFT"|"RIGHT" the side that is free
---@field hasCounts boolean it says how many chose what
---@field isList? boolean the windows are the rows of one frame
---@field pawn? string the name of Pawn's panel on such a window, with the same number

---A roll window of the game's or ElvUI's, or a row of EllesmereUI's.
---@class SpoilsightRollFrame: Frame
---@field rollID? integer
---@field data? SpoilsightRollRow

---What EllesmereUI keeps of a roll.
---@class SpoilsightRollRow
---@field rollID? integer
---@field link? string
---@field closed? boolean the player has chosen, or the roll is over

---An item the group rolls for (Core\GroupRolls.lua).
---@class SpoilsightGroupRoll
---@field key string
---@field rollID? integer only on Era
---@field link string
---@field itemID integer
---@field seenAt number
---@field decidedAt? number when it had a result
---@field place? integer beside the group frames; nil while all are taken
---@field choices SpoilsightRollChoice[]
---@field isHeard? boolean the sound for a ninja was played

---What somebody chose.
---@class SpoilsightRollChoice
---@field name string
---@field class string
---@field guid? string
---@field unit? string nil for somebody who is not in the group any more
---@field kind? string a value of Addon.choices; nil for who has not chosen
---@field roll? integer
---@field isWinner? boolean
---@field isSelf? boolean
---@field isOffSpec? boolean
---@field odd? string a value of Addon.needs
---@field reason? string why it is odd

---Somebody's choice on the screen (UI\RollBadge.lua).
---@class SpoilsightRollBadge: Frame
---@field mark Texture
---@field border Texture
---@field icon Texture
---@field choice Texture
---@field text FontString
---@field fade AnimationGroup only at a group frame
---@field spec Texture the spec or the role, only at a roll window
---@field shown? SpoilsightRollChoice only at a roll window

---@class SpoilsightColor
---@field r number
---@field g number
---@field b number

---The portraits at a roll window.
---@class SpoilsightFaceRow: Frame
---@field faces SpoilsightRollBadge[]

---@class SpoilsightUnitFrame: Button
---@field unit? string

---A drop in Forever's loot history: the types of the newer clients call its number lootListID.
---@class SpoilsightHistoryDrop
---@field lootListKey integer
---@field itemHyperlink string
---@field winner? EncounterLootDropRollInfo
---@field allPassed? boolean
---@field rollInfos EncounterLootDropRollInfo[]
---@field startTime number
---@field duration number

---C_LootHistory as Era has it.
---@class SpoilsightEraHistory
---@field GetNumItems fun(): integer
---@field GetItem fun(index: integer): integer, string?, integer, boolean, integer?, boolean
---@field GetPlayerInfo fun(index: integer, player: integer): string?, string?, integer?, integer?, boolean?, boolean?

---@class SpoilsightRollLabel: Frame
---@field rollText FontString
---@field valueText FontString

---What the addon's windows have in common (UI\Shell.lua), which a style dresses.
---@class SpoilsightShell: Frame, BackdropTemplate
---@field style SpoilsightStyle
---@field title FontString
---@field subtitle FontString
---@field footer FontString
---@field previous Button
---@field next Button
---@field minimize SpoilsightMinimizeButton
---@field close Button
---@field options Button opens or closes the options
---@field dungeons Button opens or closes the list of dungeons
---@field list SpoilsightList
---@field rows Button[]
---@field offset integer the rows of the list scrolled past

---The list of a window (Addon.CreateList).
---@class SpoilsightList
---@field top number how far its first row is below the window's padding
---@field rowHeight number
---@field maxRows integer what it shows at once
---@field FillRow fun(row: Button) puts the parts of a new row in it
---@field Update fun() draws the window again, after scrolling

---The list of dungeons (UI\Dungeons.lua).
---@class SpoilsightDungeonWindow: SpoilsightShell
---@field filter Button
---@field heads table<string, Button> by column
---@field rows SpoilsightDungeonRow[]

---@class SpoilsightDungeonRow: Button
---@field dungeon SpoilsightListedDungeon
---@field name FontString
---@field cells table<string, FontString> by column

---A column of the list of dungeons.
---@class SpoilsightColumn
---@field key string
---@field width number
---@field label string
---@field hint string

---What a dungeon has for the player (Core\Dungeons.lua).
---@class SpoilsightTally
---@field wanted integer
---@field upgrades integer
---@field mine integer
---@field finds SpoilsightFind[] the wanted items and the upgrades
---@field isUnsure boolean the game still loaded an item, or an addon could not say yet

---@class SpoilsightFind
---@field itemID integer
---@field boss string
---@field chance? number in percent
---@field isWanted boolean
---@field isUpgrade boolean

---The loot window (UI\Window.lua).
---@class SpoilsightWindow: SpoilsightShell
---@field titleButton Button
---@field portrait SpoilsightPortrait
---@field filter Button
---@field chips SpoilsightSpecButton[]
---@field rows SpoilsightRow[]
---@field waiting boolean the game still loads an item

---@class SpoilsightMinimizeButton: Button
---@field glyph FontString the plus or minus in EllesmereUI's look, which has no picture for it
---@field body Frame the frame below the title bar in Forever's look, which a single line hides

---A look of the window (UI\Styles).
---@class SpoilsightStyle: SpoilsightAdapter
---@field Window fun(frame: SpoilsightShell) dresses a window and its title line
---@field Row fun(row: SpoilsightRow)
---@field Chip fun(chip: SpoilsightSpecButton)
---@field Minimize fun(button: SpoilsightMinimizeButton, minimized: boolean) shows what a click does
---@field Portrait fun(portrait: SpoilsightPortrait, isLarge: boolean) dresses one; the large one is beside the window
---@field PlacePortrait fun(portrait: SpoilsightPortrait, height: number, minimized: boolean): number places the large one, shown or not, by a title line this high; returns how far it is left of the window

---The portrait in the corner of Forever's frame, and where the title line starts beside it.
---@class SpoilsightCorner
---@field size number the face's
---@field x number of its middle
---@field y number
---@field titleLeft number

---A boss's face (UI\Portrait.lua).
---@class SpoilsightPortrait: Button
---@field face Texture
---@field killed Texture
---@field border Texture the star or ring round the large one, where the look has one

---A spec to count or not.
---@class SpoilsightSpecButton: Button
---@field spec SpoilsightSpec

---A line of the window: an item or a boss.
---@class SpoilsightRow: Button
---@field item? SpoilsightLootItem
---@field boss? integer
---@field slot Frame the item's icon and what a style draws round it
---@field icon Texture
---@field tick Texture the item dropped this run
---@field upgrade Texture the item is an upgrade
---@field quest Texture the item starts a quest, or a quest needs it
---@field portrait SpoilsightPortrait
---@field killed Texture the boss is dead, where it has no portrait
---@field name FontString
---@field detail FontString
---@field right FontString
---@field open SpoilsightOpenButton
---@field star SpoilsightStarButton

---@class SpoilsightOpenButton: Button
---@field row SpoilsightRow

---Puts the row's item on the wishlist.
---@class SpoilsightStarButton: Button
---@field row SpoilsightRow
---@field icon Texture

---@class SpoilsightLootItem
---@field itemID number
---@field source string the first loot source in the order that has it
---@field sources table<string, true> every loot source that has it
---@field opener? string the first of those that can open its window at the item
---@field bosses? string[] the bosses of the dungeon that drop it, when there are more
---@field isTrash? boolean ordinary mobs of the dungeon drop it too
---@field chance? number in percent
---@field rateSource? string the rate source the chance came from
---@field drops? number how often it was seen to drop
---@field kills? number the kills the chance rests on

---@class AddonGlobal
---@field displays table<integer, integer> the display ID per npc ID (UI\Portrait.lua)
---@field dev? AddonDevData

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, true> the kinds taken

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)
