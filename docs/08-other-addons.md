# The other addons

What Spoilsight uses of each addon, why they are in this order, and what was looked at
and left out. Read in their code in December 2026; most have no API, so it can change.

## Loot

| Addon | Clients | Through |
|---|---|---|
| Exehn's Dungeon Journal | Forever | its namespace `ForeverDungeonJournal_NS`, no API |
| [LibForeverLoot](https://github.com/Danpiel/LibForeverLoot) | Forever | `LibStub("LibForeverLoot-1.0")`, [documented](https://github.com/Danpiel/LibForeverLoot#functions) |
| AtlasLoot | Forever, Era | `AtlasLoot.ItemDB`, no API |

**Dungeon Journal**: `DB[dungeon].bosses` has each boss with its npc ID and loot,
`GetBossSharedLoot` what several bosses share, `INSTANCE_ID_TO_DUNGEON` and
`RUNLOG_ENCOUNTERS` the game's instance and encounter IDs, `CurrentDungeon` the wing the
player is in. `OpenItemSource` opens it at an item and `OpenBossPage` turns it to a boss
without showing it. It has no drop chances. A few of its bosses have no npc ID.

**LibForeverLoot**: embedded, in Forever's `.toc` only, so there is loot without another addon.
When the player has it as an addon too, LibStub keeps the newest copy.
It has a record per dungeon or wing, with the instance ID, the levels and the bosses, each with its npc IDs, encounter ID, loot and chances, and names in the game's language. It is before
AtlasLoot because it is made for Forever and has the encounters. Loot that several bosses share is
one record per dungeon that does not say which bosses. Only a boss marked `inShared`, which has
nothing else, gets it; for the others the shared items come from the Dungeon Journal. It has no
window.

**AtlasLoot**: its dungeons are in a module of its own that loads at the first question.
A dungeon has an `InstanceID`, shared by its wings, and `LevelRange`; raids have none and
count as 60. Its window is set through the module, dungeon and boss selectors, as its own
"auto select" does.

## Drop chances

Measured over the journal's 2497 boss items:

| Addon | Items with a chance | On 20 kills or more |
|---|---|---|
| SourceSeekDB | 2265 | 2243 |
| LootDBLua | 1142 listed, many without a chance | 0 |
| AtlasLoot | 1033, none of the items new in Forever | does not say |

So SourceSeekDB comes first. It has Wowhead's numbers for Forever
(`SourceSeekDB:GetDropChance`, a documented API). Forever Drop Tables Data
(`DropTablesData.GetChance`, made for other addons) is second: its counts come from players
and grow daily, but a boss has few kills so far. LibForeverLoot is third. Of its 308 bosses and
rares with an npc ID (release 2026.12.30.2, against Forever Drop Tables 2026.12.20):

| | Forever Drop Tables | LibForeverLoot |
|---|---|---|
| Bosses with more kills than the other | 260 | 28 |
| Bosses with 20 kills or more | 100 | 20 |

Both count [EG Link](https://github.com/JIVESCORP/eg-link-output-wowf)'s kills, one more reason
not to add chances up. SourceSeekDB's numbers are from elsewhere. The chance LibForeverLoot has for
shared loot is not used, as it does not say on how many kills it rests.

LootDBLua (`GetMobDrops`, made for other addons) is good for ordinary mobs and thin for bosses. AtlasLoot's numbers are from Classic
and are named so.

## Upgrades

| | Addon | Asked through | Why there |
|---|---|---|---|
| 1 | GearDelta | `GearDelta.Model:CompareItem`, internal | weighs each stat by the player's own talents, for the current, second and planned spec |
| 2 | ForeverMyBIS | `ForeverMyBis.Compare` and `UpgradeVerdict`, internal | weights per spec for Forever, counts set bonuses and what Hit and Defense the player still needs; any spec |
| 3 | ForeverGear | `ForeverGearAPI:IsUpgrade`, public | profiles made for Forever; the one in use only |
| 4 | Forever Leveling BiS | `ForeverLevelingBiS_API.GetGain`, public | made for Forever, the main spec and off specs |
| 5 | Cheap Upgrades | `CheapUpgrades:WatchedInfo`, internal | made for Forever, a verdict per spec the player follows |
| 6 | Pawn | `PawnShouldItemLinkHaveUpgradeArrow`, made for other addons | has scales for Forever, but fixed weights per spec |
| 7 | Blackthornes Equipment | `Compare:Judge` and `OffSpec:Judge`, internal | main spec and off-spec |
| 8 | GearMatic | `BagOverlay.MarkerVerdict`, internal | names no spec, and its first no does not count |

Era has Pawn and GearMatic, in that order. The order is a judgement from their code and
descriptions, not from comparing their answers in the game.

How much they do at a time:

| Addon | Its limit | Past it |
|---|---|---|
| Pawn | about 8 ms in each quarter of a second | says it does not know yet |
| GearMatic | 60 items or 10 ms a frame | says no to everything |
| the others | none | |

GearMatic's no past its limit looks like any other. So its adapter stays below the limit
(50 items, 4 ms), and only believes a no of a later moment, as GearMatic's own bags may
have used up the frame.

Pawn Companion (`Pawn_Forever`) adds scales for Forever to Pawn and reads tooltip lines that Pawn
misses. It needs no adapter: Pawn's answers count it. The adapter only takes "Forever" off the
names of its scales.

ForeverMyBIS is asked for each ticked spec. It weighs an item for the spec in use against what
the player wears, and for another against the best they own for it. Its adapter keeps the answers
of one frame, as a row asks for the arrow and for the gain. What the player cannot wear yet is no
upgrade to it. The option for its own arrows does not count here.

Left out: GearFinder Forever and Pro Item Forever keep all to themselves. LootOptimizer
Forever judges a slot in the bags or the loot window, not a link.

## Best in slot

All for Forever, in the order of **Automatic**. None of them promises an API.

| | Addon | Through | Why there |
|---|---|---|---|
| 1 | ForeverMyBIS | its global `ForeverMyBis`: `Loadout(specID, faction, level)` | a list for every level from 10, and at 60 one before raids and one with them |
| 2 | BiS-Tooltip | the globals `Bistooltip_items` and `Bistooltip_phases` | places per list, for level 60 |
| 3 | Loon Best In Slot | its global `LBIS`: `ItemsByIdAndSpec` | only best or alternative, for level 60; also the player's own lists |

ForeverMyBIS makes a new table for each question, from data that it unpacks the first time.
So the adapter reads a spec's list once and keeps the places by item, until the player's
level changes or ForeverMyBIS makes its own list anew (`state.current`).

Left out: SpecBisTooltip (also for Era) and F1 Forever keep their lists to themselves.
AtlasBIStooltips, part of AtlasLoot Forever, has a list per spec in the global `sliccNote` and
could get an adapter.

## Favourites

| Addon | Clients | Through |
|---|---|---|
| Dungeon Journal | Forever | `ForeverDungeonJournal_NS.IsFavouriteItem` |
| AtlasLoot | Forever, Era | its Favourites addon's `IsFavouriteItemID`: the lists active for the character |
| GearMatic | Forever, Era | `GearMatic.db.global.dropMapFavorites`, no function for it |
| Forever Leveling BiS | Forever | `ForeverLevelingBiS_API.GetWishLists`, public since its version 6: all lists, without what other characters put on those of the account |

## Prices

| Addon | Through | Why there |
|---|---|---|
| Auctionator | `Auctionator.API.v1` | the same public API on both clients, and no other program needed; the prices are from the player's last scan |
| TradeSkillMaster | `TSM_API`: `DBMarket` and `Destroy` | |

Auctionator's disenchant value is 0 when it knows no price for what comes out, so 0
counts as not known. Oribos Exchange has no disenchant value and aux nothing for other
addons; both are left out.

## Quests

| Addon | Clients | Through | What for |
|---|---|---|---|
| Questie | Forever, Era | `GetLibQuestieDB`, QuestieDB's interface for other addons; an older QuestieDB has only the global `LibQuestieDB` | the quest an item starts, and what that quest asks |
| LibForeverData | Forever | `LibForeverData.Quest` and `Name`, documented in its `Core.lua` | what a quest asks |
| Polestar | Forever | `Polestar.API.IsItemNeeded` | whether its guide or the quest log still needs an item |

Of LibForeverData's quests that an item starts, 390 are the same in `Data\StartQuests.lua`,
one differs and two are only there. So the own data is enough for that, and what these
addons add is whether the player can take the quest. LibForeverData finds no quest by its
item without reading all of them, so it is not asked for that.

## Class checks

| Library | What it says | What it lacks |
|---|---|---|
| Unfit-1.0 | whether the player's class can use an item | which armour is the class's own |
| LibAppropriateItems-1.0 | the same, and whether it is the class's own kind | its tables are for retail: no relics, no thrown weapons |

Neither is embedded: they are only offered when another addon brings them.

LibCanUse-1.0 and LibItemFilter-0.1 are from 2011 and have no licence that allows copying.
The idea of reading "Classes:" in the tooltip and of a level between usable and not usable
came from the first.

LibSpecialization (in BigWigs) is used for the specs of the group, with inspecting for who has
no addon with it. It is not used for the player's own: it only gives the active half of a
dual spec. Details inspects too, but keeps the
game's own spec ID, which on Forever only says the class. LibGroupTalents is from 2011.

## The rolls of the group

- **NeedOrGreed** (Forever) shows the choices at the group frames too. With it installed
  Spoilsight leaves those frames to it, and keeps the portraits at the roll window.
- **LibSharedMedia-3.0** is embedded for the sounds: the list has those of every addon that
  shares some, and Spoilsight adds a few of the game's own files to it.
  [LibTakeYourPick-1.0](https://github.com/Langmans/LibTakeYourPick-1.0) shows that list, quick
  however long it is, with a speaker for each.
- **[LibElvLook-1.0](https://github.com/Langmans/LibElvLook-1.0)** is embedded for the role and
  spec icons on the portraits. It reads which ones the player has on in ElvUI, Eltruism, WindTools
  and Details, and leaves the game's when there are none.

## Other sources of loot

Possible adapters that were looked at and are not built:

| Addon | Clients | Licence | What it has |
|---|---|---|---|
| Spyglass | Forever | MIT | `Spyglass.Data:GetBossLoot`, documented; by encounter ID instead of npc ID, and its chances do not say on how many kills |
| Lootified (Continued) | Forever | GPL-3 | loot and chances per boss, internal |
| DungeonSmart | Forever | GPL-3 | loot and chances per boss, internal |
| Polestar Codex | Forever | GPL-3 | loot with the chance on the item, loads on demand |
| WhatItDrops | Forever | GPL-3 | drops per npc ID |
| Pint's Dungeon Journal | Forever, Era | GPL-3 | loot by the boss's English name |

Raccoon (Forever, MIT) is an addon of the same kind, with a loot card per boss from seven
source addons.

Forever's own Encounter Journal is empty, so the game itself gives no loot and no specs
per item.
