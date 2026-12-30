# Layout

Spoilsight asks other addons for loot, each through an adapter, and shows the
answers in one window that follows the dungeon run. On WoW: Forever it brings one
of them itself, the library LibForeverLoot.

```
Spoilsight_<Client>.toc  _Forever (WoW: Forever) and _Vanilla (Classic Era): the same
                  files, other OptionalDeps. Each loads embeds.xml, then the rest;
                  Forever's also LibSpecialization and LibForeverLoot
embeds.xml        Ace3, LibDataBroker, LibDBIcon, LibSharedMedia, LibElvLook and LibAskAround, loaded
                  from Libs\ (not in the repository)
Locales\enUS.lua  the texts (AceLocale)
Core\Core.xml     the core, in this order:
  Addon.lua       the AceAddon object, names, SpoilsightDB and its defaults,
                  OnInitialize, OnEnable and OnProfile
  Debug.lua       Addon.Log: a line in _DebugLog, when that is installed
  Adapters.lua    the lists of adapters, on LibAskAround (02-adapters.md)
  Items.lua       one item: name, link, whether the player has it, tooltip lines
  Sources.lua     loot and drop chances: asks, merges and keeps them
  Specs.lua       the player's specs, which count, and the stats each wants
  Fit.lua         whether an item is for the player, and the class checks
  Filter.lua      the kinds of loot the player leaves out, and the labels for them
  Group.lua       who else in the group an item is for
  Quests.lua      items that start a quest, or that a quest needs
  Favourites.lua  other addons' favourites
  Upgrades.lua    whether an item is an upgrade, as another addon says
  Bis.lua         an item's place on a best-in-slot list, as another addon has it
  Prices.lua      what an item sells for
  Run.lua         the dungeon run: its bosses, the dead ones, the current one
  Drops.lua       what the bosses of this run dropped
  Rolls.lua       who rolled what for a drop
  Needs.lua       whether somebody's need is odd, and the sound for it
  GroupRolls.lua  the rolls that go on now, and what each member chose
  Wishes.lua      the wishlist
  Dungeons.lua    counts what each dungeon has for the player
  Commands.lua    /spoil and /spoilsight
  Options.lua     the options, in the game's settings and in their own window
  Dev.lua         screenshots while testing; a --@debug@ block, not in releases
Data\             generated: StartQuests.lua, which item starts which quest
Quests\           quest adapters, a file per addon, and one for the own data
Sources\          loot and rate adapters, a file per addon
Upgrades\         upgrade adapters, a file per addon
Bis\              best-in-slot adapters, a file per addon
Wishlists\        favourite adapters, a file per addon
Prices\           price adapters, a file per addon
Talents\          the specs of the others in the group, a file per way to learn them
UI\
  Portrait.lua    the bosses' faces
  Style.lua       which style counts, and what styles share
  Styles\         a file per style
  Shell.lua       what both windows share: title line, list, footer, dragging
  Window.lua      the loot window
  Dungeons.lua    the list of dungeons
  RollBadge.lua   a small square with somebody's choice
  GroupRolls.lua  those squares at the group frames
  RollFaces.lua   and as portraits at the roll windows
  RollHelp.lua    finds the roll windows, and the lines beside them
  Launcher.lua    the launcher for data displays, and its button on the minimap
InGame\Tests.lua  WoWUnit tests that run in the game; not in releases
annotations\      types for the editor and the lint (not in the .toc)
tests\            the specs, the simulated client and the tooling
tools\            scripts that write Data\
docs\             this documentation; media\ has the README's pictures
```

## Names

Every name the game or another addon sees is made from the folder's name:
`Addon.NAME` and `Addon.Global("Window")`. So `SpoilsightDB`, `SpoilsightWindow`
and `/spoilsight` follow when the folder is renamed. Only the `.toc` files'
names and their `SavedVariables` line, `.wowluarc.json` and `SLASH_ALIAS` in
`Core\Addon.lua` are written out. `tests/names_spec.lua` loads the addon as
"Tester" to prove it.

## From event to window

State and drawing are apart. The core keeps the run and answers questions about
items; the windows keep nothing of it and draw anew from what the core says.

```mermaid
flowchart TD
    E["Game events<br>ENCOUNTER_START, LOOT_OPENED, ..."] --> R["Run.lua, Drops.lua<br>the run"]
    P["Player events<br>level, talents, bags, quests"] --> F["Fit.lua, Quests.lua<br>forget what was known"]
    O["Options, profile"] --> S["Sources.lua<br>forgets the merged loot"]
    R --> U["UpdateWindow or QueueWindow"]
    F --> U
    S --> U
    U --> W["Window.lua draws the run"]
    W -->|GetBossLoot| L["Sources\ adapters"]
    W -->|GetFit| C["class check, specs"]
    W -->|GetUpgrade| G["Upgrades\ adapter"]
    W -->|IsWanted| X["wishlist, Wishlists\ adapters"]
```

- `Addon:UpdateWindow()` draws at once, for what the player did.
- `Addon:QueueWindow()` draws 0.2 seconds later, once for all that changes
  together, for events that come many at a time.
- `Addon:RecountDungeons()` does the same for the list of dungeons, and nothing
  while that is closed.

## Saved data

`SpoilsightDB` is an AceDB with a shared default profile. The defaults, with
what each field is, are in `Core\Addon.lua`; their types are `AddonProfile`,
`AddonChar` and `AddonGlobal` in `annotations\Addon.lua`.

| Where | What |
|---|---|
| `profile` | every setting on the options pages, and the places of the windows |
| `char` | the ticked specs, the wishlist, and the run to go on with after a reload |
| `global` | the bosses' display IDs, for their portraits |

## Values the game hides

Forever hides some values from addons in a dungeon ("secret values"): comparing
one or using it as a key is an error. Ask `Addon.IsSecret(value)` before touching
a name, GUID, class, level, chat text or roll that came from the game.
