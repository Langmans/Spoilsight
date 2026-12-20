# Spoilsight: design

When the player gets close to a dungeon boss, a small window shows that boss's
loot table. It is quick to close or minimize, marks what is for the player's
class and specs, and gives drop chances.

Targets: **WoW Forever** (interface 16001) first, then **Classic Era** (11509)
where the data allows.

Sources worth reading again: LibAppropriateItems
(`repos.wowace.com/wow/libappropriateitems-1-0`) and EllesmereUI
(`github.com/EllesmereGaming/EllesmereUI`, all rights reserved: use its API, do
not copy its code).

The window:
- One window per boss.
- A header with the boss name, the dungeon, "3 of 6" and the distance, plus
  minimize and close buttons.
- A filter that switches between "For me" and "All".
- One row per item: icon, name in its quality colour, slot and type, a fit
  marker, and the drop chance with a source tag.
- Minimized, it is one line: the boss name plus "2 for you".

## What every kind of adapter shares

Loot, chances, upgrades, favourites, styles and class checks all come from other
addons or libraries. `Core/Adapters.lua` has what they share; `Addon.NewAdapters`
makes the list of one kind.

| Part | What it does |
|---|---|
| `Add` | keeps them in order; leaves a Forever-only one out on Era |
| `IsUsable`, `Call` | ask in a `pcall`: what breaks goes to the log and counts as no answer |
| `Current` | the one that counts, for a kind where one is chosen: the player's, else the first usable one |
| `Dropdown` | the option to choose one, with the missing ones in grey |
| `Toggle` | the checkbox for one, for a kind where all count |

An adapter has `key`, `name` and `IsUsable()`, and the questions of its own kind.

## Loot data: source adapters, all asked at once

Decided 2026-12-19: every loot addon is an **adapter** with the same shape
(`GetBoss(npcID)` → items with itemID and, when known, the drop
chance and where it came from, `Open(itemID)`). The options list every adapter
with a **checkbox**. All checked adapters that are available are asked at
once, and their answers are merged by itemID:

- An item in any source is shown once. A small source tag says where it came
  from (DJ, AL).
- When the sources disagree on a field, the first adapter in the **priority
  order** wins (a list the player can reorder). The default is Dungeon Journal,
  then AtlasLoot.
- Drop chances come from **rate adapters** of their own (see Drop chances),
  not from the loot adapters.
- The "open" button opens the source that delivered the item; when both did,
  the first in the priority order.
- A new loot addon is one new adapter file, with no change elsewhere. Era only
  has the AtlasLoot adapter available.

### ForeverDungeonJournal (Exehn, `/dj`, v3.0.11, Forever only)

- Namespace global `ForeverDungeonJournal_NS` (FDJ). No public API: internal
  data, may change between versions. Guard every access.
- `Data/Dungeons.lua`: per dungeon `bosses = { { name, npcID, aliases, loot = {
  {itemID, name, "Slot, Type", quality}, ... } } }`. Items may carry `dropNote`.
- `Data/SharedLoot.lua`: items that drop from many bosses, per dungeon per boss.
- Boss positions on the dungeon map: `Systems/MapMarkers.lua` (targets with
  `x`, `y`, `mapID`; it computes distance to the player itself, line ~152).
  Player position via `C_Map.GetBestMapForUnit` + `C_Map.GetPlayerMapPosition`,
  all wrapped in `pcall`.
- **No drop chances.** `Core/Journal.lua:6318` calls
  `FDJ.DropChanceText(dungeon, boss, itemID)` but nothing defines it in 3.0.11.
  If it appears later, use it first.
- Open at an item: `FDJ.OpenItemSource(itemID)` (Systems/ItemSource.lua:250)
  opens the journal at the boss that drops it. Internal, use `pcall`.

### AtlasLootClassic ("AtlasLoot Forever", Era + Forever)

- `AtlasLootClassic_DungeonsAndRaids`: `data.lua`, `forever.lua`; bosses carry
  `npcID`. No boss coordinates.
- `droprate.lua`: `[npcID] = { [itemID] = percent }`, read through
  `AtlasLoot.Data.Droprate:GetData(npcID, itemID)`. **Classic numbers**; the
  new Forever items (ids 25xxxx/27xxxx) are missing entirely.
- `AtlasLootClassic/Data/ClassFilter.lua`: own class bitmask filter by slot,
  item class/subclass and stats.
- `Core/TargetScan.lua` has its target/mouseover scanner disabled because of
  secret-value errors on modern clients: unit GUIDs are not a safe proximity
  trigger on Forever.
- Open the window: `AtlasLoot.GUI.frame:Show()`; with `enableAutoSelect` it
  picks the current instance and boss itself. Explicit selection (internal):
  `frame.moduleSelect:SetSelected(module)`, `frame.subCatSelect:SetSelected(instance)`,
  `frame.boss:SetSelected(index)`.

### Other data looked at

- **LibForeverData** (Polestar): `item` records hold `sources` with `chance`,
  but only for quest-related items, not dungeon gear.
- **LibItemDB / Polestar_ItemDB**: item data only, no boss→loot mapping.
- **thott.bot**: gives the Classic Era community percentage, flagged "Forever
  may differ". No Forever drop rates found anywhere.

### More sources found (survey of 2026-12-19)

**Raccoon** (github.com/yenst/raccoon, MIT, 16001) already does this: a loot
card per boss, from 7 source addons through `Providers\*.lua` and
`RaccoonAPI.RegisterProvider`. It recognises the boss by target or mouseover
GUID, nameplates and `ENCOUNTER_START` (`Core.lua:338, 625-683`). Read it before
writing Spoilsight's adapters, and settle what Spoilsight adds on top of it.

Forever hides which creature is targeted inside instances: `UnitGUID` there can
be a secret value. The trigger has to use `ENCOUNTER_START`, the instance's boss
list or the player's position.

Possible adapters, most useful first:

| Source | Clients | Licence | Data | Chances |
|---|---|---|---|---|
| LootDBLua (astroVermilion, CurseForge `lootdblua`) | Forever (16001; an older TBC file too) | data CC BY-SA 4.0 / CC BY 4.0; no licence for the code: call its API, copy nothing | `LootDBLua.GetMobDrops(npcID)` → `{itemID, name, drops, trials, chance, chancePercent, provenance, zone, context, lootMode}`, best first; `GetSourcesForItem(itemID)`, `GetDropChance(itemID, npcID, "npc")` | measured on Forever: Drop Tables, Everloot and Efficient Games, with hits/trials, plus the player's own recorded loot windows |
| SourceSeekDB | Forever | GPL-3 | `SourceSeekDB:GetNPCLoot(npcID)`, documented API, ~16 MB, trash mixed in | Wowhead Forever, with sample counts |
| DropTables_Data | Forever | CC BY-SA 4.0 | `DropTablesData.GetChance(npcId, itemId)`; chances only | measured on Forever |
| Lootified (Continued) | Forever | GPL-3 | `LootifiedAddon.Data.Instances[i].bosses[j]`, internal | CMaNGOS/Wowhead |
| Spyglass | Forever | MIT | `Spyglass.Data:GetBossLoot(encounterID or -npcID)`, documented | recorded plus curated |
| DungeonSmart | Forever | GPL-3 | `DungeonSmart.instances[key].bosses[i]`, internal | yes |
| Polestar Codex | Forever | GPL-3 | LoadOnDemand, `Codex.Instance(key).bosses` | on the item |
| WhatItDrops | Forever (no Era) | GPL-3 | `WhatItDropsFull[npcID]` | CMaNGOS plus Forever-measured |
| Pint's Dungeon Journal | Era + Forever | GPL-3 | `PintsJournalData`, keyed by boss **name** (English only) | yes |
| DungeonQuestAtlas | Forever | All rights reserved | public API has no loot | — |
| Blizzard Encounter Journal | Forever? | — | `EJ_*` functions are in the API dump; whether they return loot is an in-game check | — |

**LootDBLua** (v3.0.0, 2026-12-05) is the strongest source for drop chances on
Forever:
- `GetMobDrops(npcID)` and `GetSourcesForItem(itemID)` are deliberately
  public (`Bindings.lua`: "available to other addons").
- Each row carries `drops` and `trials`, so the window can show "12% (240
  kills)" and dim chances that rest on a thin sample. It sorts that way
  itself: observed with 20 or more trials first.
- It records the player's own loot windows (`LootDBRegistryDB`), so the
  chances get better with play.
- Gaps: it has no boss list and no instance grouping (rows carry a zone
  name), and trash mobs are in it too. Use it as the chance layer on top of
  a source that knows the bosses (FDJ, AtlasLoot), and as a fallback list
  of drops by npcID.
- The data is a dated snapshot in a 1.6 MB file that is always loaded.

Era has only AtlasLootClassic and Pint's. Forever profession plans (2513xx,
2527xx, 2539xx) show up in many sources with almost no chance: filter them out
or put them in a group of their own. Every source except SourceSeekDB,
Spyglass, DropTables and the DQA API exposes unversioned internal tables, so
each adapter checks the format and runs in `pcall`.

## Drop chances: rate adapters

Decided 2026-12-19. Which items a boss drops and how likely each one is are
two separate questions. Drop chances get adapters of their own, apart from the
loot adapters:

- A rate adapter answers `GetChance(npcID, itemID)` with a chance, and
  optionally the number of drops and of kills it rests on, plus a short
  source tag.
- The options list the rate adapters with a checkbox and a priority order,
  as for the loot sources. Per item, the first checked adapter with an
  answer wins.
- When the drops and kills are known, they are shown ("12%, 240 kills"). A
  chance resting on fewer than 20 kills is dimmed.
- A chance on fewer than 20 kills gives way to the next adapter's. It only
  shows when there is no better one.
- Nothing when no adapter knows the item.

Measured on 2026-12-19 over the journal's 2497 boss items:

| Adapter | Items with a chance | On 20+ kills |
|---|---|---|
| SourceSeekDB | 2265 | 2243 |
| LootDBLua | 1142 listed, many without a chance | 0 |
| AtlasLoot (Classic) | 1033, none of the new Forever items | no counts |

Rate adapters, in default order:
1. **SourceSeekDB** (Forever): `GetDropChance(item, "npc", id)`, Wowhead's
   numbers for Forever with the drops and samples.
2. **LootDBLua** (Forever): `GetMobDrops`, with drops and kills. Good for
   ordinary mobs, thin for bosses.
3. **AtlasLoot** `droprate.lua` (Era and Forever): Classic numbers, tagged
   "Classic".
4. **DropTables_Data** (Forever): `DropTablesData.GetChance`. Not built.
5. Loot adapters that bring their own chance (Lootified, Spyglass,
   DungeonSmart) can also register as a rate adapter.

Raccoon was tried by Ruben on 2026-12-19 and rejected. Spoilsight goes ahead
on its own design.

## Class check: adapter behind an option

Option **Class check**: Built-in / Unfit-1.0 / LibAppropriateItems-1.0
(`Core/Fit.lua`). Falls back to built-in when the chosen library is not loaded
or fails, and for relics and thrown weapons. A "Classes:" line in the tooltip
goes before any of them (Forever only: Era has no `C_TooltipInfo`). Recipes are
for who has the profession.
The three-level result: **for you** / **wearable, not your armor type** /
**can't use**.

### Unfit-1.0 (Jaliborc)

- `Unfit:IsItemUnusable(item)`, `Unfit:IsClassUnusable(itemClass, subclass, slot)`.
- TOC covers Retail, the Classic flavours, 16001 and 11509. MINOR 14, GPLv3
  with an embedding exception.
- Player's own class only (`UnitClassBase('player')` at load). Blacklist per
  class: lower armor types count as usable. Answers "can equip" only.

### LibAppropriateItems-1.0 (Kemayo, BSD, WowAce git)

- `CanEquip(item [, class])`, `IsAppropriate(item [, class])`: three values,
  `true` = appropriate, `false` = can equip but not the main armor type,
  `nil` = can't equip. Any class (classFile or classID).
- `IsAppropriateForPlayer(item)`: **master only (MINOR 4, 2026-11-21, untagged)**.
  Uses `IsPlayerSpell` proficiency spells, so a hunter below 40 gets leather as
  appropriate, and mail returns the unlock level as second value. Cache reset
  on `SPELLS_CHANGED`.
- Latest tag v3 = MINOR 3 (2024-09-13), which CurseForge ships; no
  `IsAppropriateForPlayer` there. Check for the function before calling.
- TOC on master: `120105, 16001`. An older copy (MINOR 3) is embedded in
  AppearanceTooltip, whose TOC includes 11509.
- Gaps for Classic: class tables are retail data. Relics (Libram/Idol/Totem)
  missing → "can't equip"; Thrown missing for warrior/rogue/hunter; no check of
  class-restricted items (TODO in the source). Classic weapon differences
  (paladin polearms, druid fist weapons) still to verify on warcraft.wiki.gg.

### Built-in layer (always on top of the adapter)

- Own class table for armor/weapon types, including relics and thrown.
- `C_Item.IsItemSpecificToPlayerClass` (present in Forever's APIDump) for
  "Classes: …" items.
- The "not your armor type" level comes from here when the adapter only
  answers can/can't.

### Other libraries looked at, not used as code

Neither has a licence that allows copying, and both are from 2011 (Cataclysm),
so only ideas are taken.

- **LibCanUse-1.0**: never had a repo of its own. It lived in
  github.com/jacobh0/EminentDKP `Libs/LibCanUse-1.0/` (2011, removed 2012 as
  "just not working properly"), and has no licence.
  - `CanUseItem(class, link)`: scans the first 8 tooltip lines, then checks
    them against a per-class table (armor type, primary stats, weapons,
    one-hand only, extras such as Relic and Shield).
  - Ideas taken:
    - The table's shape.
    - The "Classes:" check, done here on `C_TooltipInfo` lines, matched to
      `ITEM_CLASSES_ALLOWED` and mapped back with `LOCALIZED_CLASS_NAMES_MALE`.
    - The primary stat as a separate "appropriate" level next to "can equip".
  - Our own tables are keyed by itemClassID/subClassID, not tooltip text.
- **LibItemFilter-0.1** (Hascat, repos.wowace.com/wow/libitemfilter): "All
  Rights Reserved", with no class logic at all.
  - Predicates for binding, item class, slot, quality, stats and sockets,
    combined with AND/OR/NOT filters.
  - Idea taken: the loot window's filter checkboxes as composable predicates.

## Specs (dual spec)

- The game gives no spec fit on Forever. The first probe (2026-12-19) showed
  `C_Item.GetItemSpecInfo` returns nothing for these items, and at least one of
  `GetNumSpecializations` / `GetSpecialization` / `GetLootSpecialization` is
  missing. Forever has no native Encounter Journal (0 tiers), and the item
  spec data lives there. Raccoon is no help: it only reads the Encounter
  Journal and has no spec logic of its own.
- The player's specs (`Core/Specs.lua`) are the talent trees. Era has three
  (`GetNumTalentTabs`, `GetTalentTabInfo`).
- Forever's `GetNumSpecializations` is 1: one spec named after the class. Its
  talents are one tree per class, and what the player sees as three trees are
  groups in it: `C_Traits.GetGroupDisplayInfoByTreeID` has their names and icons,
  `C_Traits.GetGroupCurrencyInfo` the points in each. The group IDs are the ones
  LibSpecialization and Chattynator Specialisation Icons use.
- LibSpecialization itself is not used: it only gives the active half of a dual
  spec, and it sends messages to the group. Both halves are read here, each from
  the talents of its spec group (`GetCombatConfigIDForSpecGroup`).
- One chip per spec of the class. The spec with the most points counts, of both
  halves of a dual spec, until the player ticks one; on Era, and before the first
  point, all do. Ticks are saved per character.
- Spec fit goes by the item's stats: it suits a spec when it has a stat that
  spec wants, or none that tells specs apart (stamina, armour). Shields only
  suit the specs that use one. Pawn's scales could go before this later.
- Tooltip scanning tells nothing about specs, only about classes.

## Trigger

Opening on distance or target does not work inside a Forever dungeon. Measured
in Ragefire Chasm with Oggleflint as the target (2026-12-19):

| Call | Result |
|---|---|
| `UnitGUID`, `UnitName` | secret |
| `UnitCreatureID` | nil (needs unit identity access) |
| `UnitIsBossMob` | false, for a boss |
| `UnitClassification` | `elite`, as for trash |
| `GetBestMapForUnit`, `GetPlayerMapPosition(213, …)`, `UnitPosition` | nil |
| `GetInstanceInfo` | readable, instanceID 389 |
| `ENCOUNTER_START` | readable, 2732 "Oggleflint" |

So the encounter events drive it (`Core/Run.lua`):

- **On entering**: the dungeon's bosses by instanceID, minimised, or open, or
  nothing, as the options say. AtlasLoot has `InstanceID` per dungeon, the
  Dungeon Journal `INSTANCE_ID_TO_DUNGEON`. Of an instance with several wings
  the journal says which one the player is in (`CurrentDungeon`); it may only
  know later, so it is asked again on every pull.
- **On the pull**: `ENCOUNTER_START` selects the boss, by the journal's
  `RUNLOG_ENCOUNTERS` (272 of its 274 encounters are in a boss list), else by
  name. A pull of a boss that was ticked off means a new run: the ticks go.
- **On the kill**: `ENCOUNTER_END` ticks the boss off and selects the next one
  that is not rare. The journal's saved data shows the event arrives on
  Forever; Spoilsight's own use of it is an in-game check.

The player's choice stays: closed stays closed and minimised stays minimised
for the whole run, also after leaving and coming back.

With **Whole if it has loot for you** (`enterModes.wanted`, not the default)
the window decides again at each next boss: whole when an item is for the
player and not there yet, or is on the wishlist, else one line. While the game
still loads an item it is one line, and opens when that item turns out to be
for the player. What the player does then stays until the next boss; closed
stays closed for the whole run.

## What dropped this run

`Core/Drops.lua`, not checked in the game yet:

- Seen in `LOOT_OPENED`, `START_LOOT_ROLL` and `CHAT_MSG_LOOT`. None names the
  boss, so an item counts for the last boss killed that has it on its loot
  table. A message about an item that was already noted stays with that boss: a
  roll can end after the next kill.
- The rolls (`Core/Rolls.lua`) come from
  `C_LootHistory.GetSortedDropsForEncounter(encounterID)`, asked when drawing.
  Era has an older loot history without encounters: no rolls there.

## A run after a reload

The run (kills, drops, current boss, window) is saved at logout, per character,
and goes on when the player enters the same dungeon within an hour. No addon
can read which copy of a dungeon it is in: `GetInstanceInfo` has the dungeon's
ID, and the GUIDs that have the copy's are hidden on Forever. So a new run is
recognised by the reset message (`INSTANCE_RESET_SUCCESS`), by the pull of a
boss that was dead, or by the hour. A reset only the group leader is told of
is noticed at that pull.

## Portraits

`UI/Portrait.lua`, not checked in the game yet:

- `SetPortraitTextureFromCreatureDisplayID` draws the face; both clients have
  it. The sources know npc IDs, not display IDs.
- A model nobody sees (`PlayerModel:SetCreature(npcID)`) says the display ID
  once it is loaded (`OnModelLoaded`, `GetDisplayInfo`). One at a time, three
  tries of 3 seconds each session. A found ID is kept in the saved data.
- A boss without npc ID in the source has no portrait.
- The game's look has the golden star of the challenge mode banner round the
  one beside the window and the boss banner's ring round the small ones. ElvUI
  and EllesmereUI get the square inside the round face.

## Already there, and still to come

- An item the player has (`C_Item.GetItemCount` with the bank) is a group of its
  own after what is for the player: dimmed, "You have this", and not in any
  count. `BAG_UPDATE_DELAYED` draws the window again.
- Under the list of bosses: how many items for the player the bosses still alive
  have, and how many of those bosses there are. An item two bosses share counts
  once. Rare bosses count too.
- Below that: the chance that they drop a wanted item, one or more. Each item's
  chance counts on its own (1 minus the chance that all of them stay away), also
  at each boss that shares it. "About", as a boss picks one item out of a group,
  and a rare boss need not be there. "At least" when a wanted item has no known
  chance. In whole percents, never above 99.

## Upgrade arrow: another addon says it

Spoilsight does not compare gear itself, other addons do that already (Ruben,
2026-12-19). It asks one of them, chosen in a dropdown that works like Style:
Automatic takes the first one there is, missing ones are grey at the end.

| Addon | CurseForge downloads | Clients | What is asked |
|---|---|---|---|
| Pawn | 135M | Forever, Era | `PawnShouldItemLinkHaveUpgradeArrow(link)`, made for other addons; nil = ask again |
| Forever Leveling BiS | 2.0M | Forever | `ForeverLevelingBiS_API.GetGain(link, line)`, its public API, for each of `GetSpecLines()`; version 1 has only `IsUpgrade(link)` |
| Cheap Upgrades | 1.7M | Forever | `CheapUpgrades:WatchedInfo(link)`, internal: a verdict per spec the player follows |
| ForeverGear | 398K | Forever | `ForeverGearAPI:IsUpgrade(link)`, its public API; the profile in use only |
| Blackthornes Equipment | 298K | Forever | `BlackthornesEquipment.Compare:Judge(link)` and `.OffSpec:Judge(link)`, internal |
| GearMatic | 245K | Forever, Era | `GearMatic.BagOverlay.MarkerVerdict(link).upgrade`, internal |
| GearDelta | not found | Forever | `GearDelta.Model:CompareItem(link)`, internal: current, second and planned spec |

Each has an adapter in `Upgrades/` that calls `Addon:RegisterUpgradeSource`;
their order in `Upgrades.xml` is the one Automatic follows, the best first. That
is a judgement from their code and descriptions, not from comparing their
answers in the game:

| | Forever | Why there |
|---|---|---|
| 1 | GearDelta | works out each stat from the player's own talents, for the current, second and planned spec |
| 2 | ForeverGear | profiles made for Forever, and a public API |
| 3 | Forever Leveling BiS | made for Forever, a documented API with the main spec and up to three off specs |
| 4 | Cheap Upgrades | made for Forever, a verdict per spec the player follows; no API |
| 5 | Pawn | made to be asked and has scales for Forever, but fixed weights per spec |
| 6 | Blackthornes Equipment | main and off-spec; no API |
| 7 | GearMatic | no API, names no spec, and its first no does not count |

On Era only Pawn and GearMatic are there, in that order.

- **For which spec**: a player can roll for an off-spec too, so an adapter can
  have `EachSpec`, which names the specs with their gain ("Fire +12%"). Pawn,
  Cheap Upgrades, ForeverGear, Forever Leveling BiS (a gain in points, so without
  it), Blackthornes Equipment and GearDelta have it. For GearMatic, and for what is no upgrade, the ticked specs the stats suit are
  named, unless that is all of them.
- The downloads are from December 2026. Those of Pawn and Forever Leveling BiS
  are from search results, not from the live pages.
- Forever Leveling BiS describes its API in `API.md` in its download (version 8 in
  1.20.0). `GetWishList` there could become a source of favourites.
- Looked at and left out: GearFinder Forever and Pro Item Forever keep all in
  their own files, with nothing to ask from outside. LootOptimizer Forever
  judges a slot in the bags or the loot window, not a link. ForeverForge Auction
  and Poise were not looked into.
- Not asked for an item the player has or cannot use.
- **Who spreads the work**, read in their code in December 2026:

  | Addon | Its limit | Past it |
  |---|---|---|
  | Pawn | 8.3 ms each quarter of a second, and it keeps no answers | nil |
  | GearMatic | 60 items or 10 ms a frame | no, for everything |
  | the other five | none | |

  So an adapter can have `wait`: the seconds before it is worth asking again
  (Pawn 0.25, GearMatic 0.05, else 0.3). It is no option: it follows from that
  addon's code, not from taste.
- The window, the rolls and the list of dungeons keep asking for what is not
  known yet, until nothing new came in for 2.5 seconds (`Addon.PATIENCE`). What
  is answered is kept meanwhile.
- GearMatic's no past its limit looks like any other. The adapter stays below the
  limit (50 items, 4 ms: a quarter of a frame at 60 a second), and only believes
  a no of a later moment, as GearMatic's own bags may have used up the frame.
- One whose addon breaks, on any question, counts as not there.

## Help with rolls

`UI/RollHelp.lua` puts one line beside the roll window: on the wishlist, an
upgrade, already there, or how the item fits. It never rolls.

- **Two windows**: the game's `GroupLootFrame1` to `4` and ElvUI's
  `ElvUI_LootRollFrame1` and on. Both keep the roll in `rollID`.
- **Which side**: left of the game's window, as Pawn has its upgrade panel on
  the right. While that panel shows, the line leaves the upgrade out. Right of
  ElvUI's bars, which have the item's icon on the left.
- **When**: the line is a child of the window, so it draws when the window
  shows, also for a roll that had to wait for a free one. ElvUI fills a bar
  again without hiding it, so the start and the end of every roll draw all.
- **The item's own link** counts, not its ID: what drops can have stats of its
  own ("of the Bear").
- **It cannot break the roll windows**: it draws from a timer of its own, after
  the window is filled, changes nothing on it and hooks nothing. Each window's
  line is in a `pcall`, so an odd item costs only its own line, with a word in
  the log. The loot window's rows work the same way.
- The game counts what the player has by item ID, so an item with a suffix is
  never called "already there": the player's may have other stats.
- Cloth, potions and the like get no line, unless they are on the wishlist.
- The window for a controller on Forever is another one, and gets no line.
- Not checked in the game yet.

### What it sells for

A smaller grey line below it, at every roll, as cloth and potions have a price too.
`Core/Prices.lua` makes the text; the addons that know prices have an adapter in
`Prices/`.

| What | From | When |
|---|---|---|
| Vendor | the game, `C_Item.GetItemInfo` | when it can be sold |
| AH | Auctionator, or TradeSkillMaster's `DBMarket` | not for what binds on pickup, nor quest items |
| Disenchant | Auctionator, or TradeSkillMaster's `Destroy` | gear, and only with its option on (Ruben, 2026-12-19) |

- All for the whole stack that is rolled for. From 1 gold the copper is left out,
  from 100 gold the silver too.
- Auctionator comes first: it is there for Forever and Era with the same public
  API (`Auctionator.API.v1`), and needs no other program for its prices. They are
  from the player's own last scan. Its disenchant value is 0 when it knows no
  price for what comes out, so 0 counts as not known.
- Oribos Exchange has a function for this too, and no disenchant value; left out.
  aux has nothing for other addons.

## Quest items

`Core/Quests.lua`: the question mark of a quest giver on what a quest in the log
still needs, the exclamation mark on what starts one; also beside a roll.

- The game says neither by item ID. A quest's objectives have the item's name
  ("Name: 0/5" or "0/5 Name"), compared whole, so "Aetherwisp" is not taken for
  "Aetherwisp Bracers".
- Which quest an item starts is in the game's item table, which no call gives:
  `Data/StartQuests.lua`, for both clients, written by `tools/start-quests.lua`.
  Run that again after a patch.
- With the quest known, `C_QuestLog.IsQuestFlaggedCompleted` says whether it is
  done. Such an item has a grey mark, does not count for the player and goes to
  the end of the list.
- For an item newer than the table there is `ITEM_STARTS_QUEST`, a line in its
  tooltip that only Forever gives as data. It does not say which quest, so such an
  item never turns grey.

## Who else in the group it is for

`Core/Group.lua`: class icons in the tooltip and behind the line beside a roll,
for need or greed.

- Classes only, no names: those can be secret in a dungeon. A class or level that
  is secret or not loaded yet is left out, or counts as the player's level.
- Only gear that says something about a class: its own kind of armor by level,
  and the weapons, shields and relics it uses. Nothing for jewelry, cloaks and
  recipes. Specs are not known of others, so a hunter counts for every bow.
- The built-in class check is asked (`Addon.IsForClass`), as the other libraries
  only know the player's own class.

## Where the window grows

Option **Grows**: Automatic / Down / Up. The saved place is the corner that
stays put: top left, or bottom left when the window grows up. Automatic decides
when the window is let go: up when its middle is in the lower half of the
screen. The way it was saved for is kept with the place, so another setting
makes the next draw save it anew from where the window is.

## Position in the journal

The journal does compute a live position in dungeons, through the waypoint
arrow (`Systems/DungeonPosition.lua`), but takes over the player's waypoint for
it and does not share the result. Not used.

Era: target and position not tested yet.

## Skins

Option **Style**: Automatic / Game / Forever / ElvUI / EllesmereUI. Automatic
picks the first that can be used: EllesmereUI, ElvUI, Forever, Game. One of an
addon the player does not have is grey at the end of the list, as are the
missing sources. AceConfig cannot disable one entry of a dropdown, so a click on
it changes nothing.

Each style is a file in `UI/Styles/` that calls `Addon:RegisterStyle`; their
order in `Styles.xml` is the one Automatic follows. `UI/Style.lua` picks the one
that counts and has what they share (`Addon.styleParts`). A style dresses the
parts `UI/Window.lua` makes, once. A skin cannot be taken off again, so another style gets a new window. An item's
icon has a frame of its own (`row.slot`), because ElvUI and EllesmereUI draw
their border on the icon's parent: it hides with it in the list of bosses.

- **Game**: the tooltip's backdrop and the game's own buttons. Not
  `ButtonFrameTemplate`: its title bar is too big for a window of one line.
- **Forever**: the frame of Forever's own windows, only there (its art has
  `c60` in the atlas names).
  - The pictures are those of the game's `ButtonFrameTemplateNoPortrait`
    nineslice. Its corners are about 95 high, too high for a window of one line
    or a few rows. So the title bar (40.5) and the bottom line (20) are cut out
    of them, with the sides between.
  - A single line is the title bar alone: the list and the rest of the frame go.
  - The portrait sits in the corner, in the bronze ring of the talent window
    (`Talents-Main-Ring-c60`). The game's own portrait corner is not used: it
    would show an empty ring for a boss without a face.
  - It asks for the plain atlas names, as the game's windows do. That these
    give the `c60` art, 95 wide, is checked by a WoWUnit test.
- **ElvUI**: `SetTemplate` and the Skins module (`HandleNextPrevButton`,
  `HandleCloseButton`, `HandleIcon`) plus Eltruism/WindTools shadows, as in the
  other ElvUI_* skins. `HandleCloseButton` insets what can be clicked for a
  button of 32; that is undone. Fonts follow ElvUI's by themselves: it changes
  the game's font objects.
- **EllesmereUI** (Forever + Retail only, not Era): official API,
  `SKINNING_API.md` in its repo. `EllesmereUI.RegisterSkin(name, function(S) end)`,
  `## OptionalDeps: EllesmereUI`. Only runs when the user has its
  "Blizz UI Enhanced" module enabled; otherwise a silent no-op → use Game style.
  Keep `S` for rows created later; primitives are idempotent. `S.apiVersion` 4:
  `S.Shell`, `S.Button`, `S.CloseButton`, `S.ItemButton` (else `S.SquareIcon`),
  `S.SetTabSelection` for spec chips, `S.OnLooksChanged` for own colours.
  Licence is all rights reserved: use the API, copy no code.

## Button next to an item

Option **Open in**: Automatic / Dungeon Journal / AtlasLoot; the button hides
when neither is loaded. Uses the internal calls listed above, each in `pcall`.
Shift-click on the item = chat link, Ctrl-click = dressing room.

## Wishlist

A star next to an item puts it on the wishlist, per character. The boss and
the dungeon are saved with it, so a tooltip needs no loot source. An item is
*wanted* while it is starred and the player has none (`GetItemCount`, bank
included): only then is it on top, marked in the list and said in chat. Chat
names it once per run, not after a reload. Tooltips get their line through
`OnTooltipSetItem` on Era, where a recipe runs that script twice, and through
`TooltipDataProcessor` on Forever.

### Favourites in other addons

`Core/Favourites.lua`, with an adapter per addon in `Wishlists/`. A favourite
there is wanted like an own star, so it is on top, marked and said in chat. Its
star is dim; a click puts the item on the own list as well. All that are there
count, with a checkbox each on the Wishlist page.

| Addon | Client | Read through |
|---|---|---|
| Dungeon Journal | Forever | `ForeverDungeonJournal_NS.IsFavouriteItem(itemID)` |
| AtlasLoot | both | `AtlasLoot.Addons:GetAddon("Favourites"):IsFavouriteItemID(itemID)`, the lists active for the character |
| GearMatic | both | `GearMatic.db.global.dropMapFavorites[itemID]`, no function for it |

None of them tells when a star is added, so an open window follows at its next
redraw.

## The sources' windows follow the boss

An option on the Sources page, off by default (`followSources`). Spoilsight
opens no window of another addon: in a dungeon the Dungeon Journal's or
AtlasLoot's own is at the run's boss each time the player opens it, and goes
along while it is open.

- An adapter that can do this has `GetWindow()` and `ShowBoss(key)`;
  `FollowInSources` in `Core/Sources.lua` does the rest. It hooks the window's
  `OnShow`, as both pick the dungeon's first boss there.
- An open window moves once per boss, so a page the player turned to stays until
  the run goes on.
- Dungeon Journal: `OpenBossPage(dungeon, place)`, which turns the page without
  showing the window.
- AtlasLoot: `SetSelected` on its module, dungeon and boss selectors, as its own
  "auto select" does. Its list has the dungeons of one game version; when the
  dungeon is not in it, nothing changes.

## The list of dungeons

`/spoil dungeons`: `UI/Dungeons.lua` draws it, `Core/Dungeons.lua` counts.

- A loot adapter's `GetDungeons()` gives every dungeon it knows with its levels.
  Dungeon Journal has them as "13-20" per page, AtlasLoot as `LevelRange` (the
  level to enter, then the lowest and highest it is for). AtlasLoot's raids have
  none and count as 60; its world bosses are left out.
- The sources name the same dungeon differently, so a next one only adds those
  of which no boss is known yet. That way wings split up in one source and
  whole in another do not show twice.
- By default only those with the player's level between the two, ends included.
- Counting goes boss by boss, at most 5 ms a frame. An item counts once per
  dungeon. The order stays until all is counted, so the list does not jump.
- Items still loading, and upgrades an addon cannot tell yet, are asked for
  again (see Upgrade arrow).
- It counts again after a change of bags, wishes, specs, level, sources or
  upgrade addon, only while the list is open.
- A click looks into a dungeon: a run of its own in the loot window (`viewed` in
  `Core/Run.lua`), in front of the real one, which goes on untouched. Closing
  it, a pull or entering a dungeon brings the real one back.

`UI/Shell.lua` has what both windows share: the title line, the list that
scrolls, the footer, dragging, the filter button and the hints. A style dresses a
shell.

## Open questions for the game

The in-game checks are in `tasks\01-todo\` (local, per client).
