# Adapters

Whatever comes from another addon or library goes through an adapter: a small
table with a `key`, a `name`, `IsUsable()` and the questions of its kind. The rest
of Spoilsight only knows the kind, never the addon behind it.

| Kind | Folder | Register with | Who is asked |
|---|---|---|---|
| Loot | `Sources\` | `RegisterSource(sourceKinds.loot, …)` | all that are ticked, merged |
| Drop chance | `Sources\` | `RegisterSource(sourceKinds.rate, …)` | in the player's order, until one has a solid answer |
| Upgrade | `Upgrades\` | `RegisterUpgradeSource(…)` | one: chosen, or the first there is |
| Best in slot | `Bis\` | `RegisterBisSource(…)` | one: chosen, or the first there is |
| Favourites | `Wishlists\` | `RegisterFavouriteSource(…)` | all that are ticked |
| Prices | `Prices\` | `RegisterPriceSource(…)` | one: chosen, or the first there is |
| Style | `UI\Styles\` | `RegisterStyle(…)` | one: chosen, or the first there is |
| Class check | in `Core\Fit.lua` | a row in `classChecks` | one: chosen, else the built-in |

The exact fields and their types are in `annotations\Addon.lua`
(`SpoilsightAdapter` and the classes that extend it).

## What they share

`Core\Adapters.lua`. `Addon.NewAdapters(topic, setting, missing)` makes the list of
one kind: `topic` is its category in the log, `setting` the profile's field with
the chosen key, `missing` what a dropdown says of one that is not there.

| Method | What it does |
|---|---|
| `Add(adapter)` | keeps them in order; leaves out a `forever` one on Era |
| `IsUsable(adapter)` | whether its addon is there and can be asked |
| `Call(adapter, name, …)` | calls a function of it in a `pcall`: what breaks goes to the log and counts as no answer |
| `Find(key)` | the adapter with that key |
| `Choice()`, `Current()` | the player's choice, and the adapter that counts now; automatic again when the chosen one is gone |
| `Dropdown(option)` | the option to choose one, the missing ones in grey at the end |
| `Toggle(adapter, …)` | the checkbox for one, grey when its addon is missing |

Always go through `Call`: most of these addons have no API, so any of them can
change its internals in an update. Then only that adapter's answers are gone.

The methods are on one shared metatable, so a list costs one table and a call one
lookup.

## The questions per kind

**Loot**

| Function | Gives |
|---|---|
| `GetBoss(key)` | `{ name, dungeon, items = { itemID, … } }`; `key` is the npc ID, or the boss's name when the source has no ID |
| `GetDungeon(instanceID)` | `{ name, bosses = { { key, name, rare }, … } }` in order |
| `GetDungeons()` | all it knows, with `minLevel` and `maxLevel`, for the list of dungeons |
| `GetEncounter(encounterID)` | the name of that encounter's boss, and its npc ID when the source has it: that finds the boss in another source's list, whatever it is called there |
| `OpenItem(itemID)` | opens its own window there: the book beside an item |
| `GetWindow()`, `ShowBoss(key)` | its own window, to follow the run |

`GetBoss` and `GetDungeons` are always asked; the others may be left out. `priority` is its place in the default order.

**Drop chance**: `GetChance(npcID, itemID)` gives the chance in percent, and when
known the drops seen and the kills it rests on. Also with a `priority`.

**Upgrade**: `IsUpgrade(link)` gives `true`, `false`, or `nil` for "cannot say
yet"; `nil` makes the window ask again. `EachSpec(link, Add)` is optional and
calls `Add(specName, percent)` for each spec it is an upgrade for. `wait` is how
many seconds it needs before it is worth asking again, for an addon that spreads
its work over the frames.

**Best in slot**: `GetPlace(itemID, spec, class)` gives the item's place on the
spec's list, a number, or a word for lists without places; and the name of that
list. `nil` when it is on none. `spec.english` and `class` ("PALADIN") are the same
in every language. `minLevel` is the level its lists are of use from.

**Favourites**: `IsFavourite(itemID)`.

**Prices**: `GetAuction(link)` and `GetDisenchant(link)` in copper, for one item;
`nil` or 0 for not known.

**Talents**: `GetSpec(unit)` gives the spec of a member of the group, or `nil`. There is
nothing to choose: the first that knows one counts.

**Quests**: each function may be left out, and the first that has an answer counts.

| Function | Gives |
|---|---|
| `GetStartQuest(itemID)` | the quest an item starts |
| `GetQuest(questID)` | what a quest asks: `requiredLevel`, `requiredRaces`, `requiredClasses` (masks), `preQuestGroup` (all needed), `preQuestSingle` (one will do) |
| `GetQuestName(questID)` | its name |
| `IsNeeded(itemID)` | whether a quest still asks for an item |

The first two are asked once per item and quest. The core works out from `GetQuest`
whether the player can take it; the adapter only hands over the facts.

**Style**: see [06-windows-and-styles.md](06-windows-and-styles.md).

## Adding one

An upgrade addon as the example; the others go the same way.

1. A file `Upgrades\Example.lua`:

   ```lua
   local _, ns = ...

   -- Example (Forever), through its public API.

   ---@type Addon
   local Addon = ns

   Addon:RegisterUpgradeSource({
       key = "example", -- saved in the settings: never change it
       name = "Example",
       forever = true, -- leave out when it is there for Era too
       IsUsable = function()
           return ExampleAPI ~= nil
       end,
       IsUpgrade = function(link)
           return (ExampleAPI --[[@as ExampleLib]]).IsUpgrade(link)
       end,
   })
   ```

2. A line in `Upgrades\Upgrades.xml`. Its place there is the order Automatic
   follows; say why in [08-other-addons.md](08-other-addons.md).
3. The parts of its API you use, as types in `annotations\Sources.lua`.
4. Its folder name in `OptionalDeps` of the `.toc` of each client it is for, so it
   loads before Spoilsight.
5. A spec with a stand-in for it, in `tests/upgrades_spec.lua`. For loot addons the
   stand-ins are in `tests/loot_addons.lua`.
6. Its row in the README's table under "Works with".

Use only what the other addon's licence and API allow: call it, copy nothing.
