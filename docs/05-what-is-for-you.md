# What is for you

## How an item fits

`Addon:GetFit(itemID, link)` in `Core\Fit.lua` gives one of `Addon.fits`:

| Value | Meaning | In the window |
|---|---|---|
| `mine` | for the player | bright, on top |
| `other` | usable, but not the class's armour type or not for the specs | dimmer |
| `no` | not usable, or its quest is done | dimmest, at the end |

In this order, the first that applies:

1. The item starts a quest that is done, or its tooltip names other classes
   ("Classes: …", only on Forever, as Era gives no tooltip as data): `no`.
2. A recipe: `no` without the profession. Class books are left to rule 1.
3. Gear: the class check, then the specs.
4. Anything else is `mine`.

An item that cannot be judged because something breaks counts as `mine`, so it is
not overlooked. The answer is kept per item until the level, talents, skills or
quests change. The second value is `false` while the game still loads the item: ask
again later.

Pass the link of an item that really drops. It can have stats of its own ("of the
Bear") that the item ID does not tell.

## The class check

Built in are tables with the armour and weapons of each class, shields and relics
included. Until level 40 leather also counts as a hunter's and shaman's own, and mail as a
warrior's and paladin's.

The option **Class check** can put Unfit or LibAppropriateItems in its place, when
another addon brings that library. The built-in one still decides on relics and
thrown weapons, and when the library fails. Unfit only says what cannot be used,
so which armour is the class's own comes from the built-in tables.

## Specs

`Core\Specs.lua`. The player's specs are the three talent trees.

- **Era** has them as tabs: `GetNumTalentTabs`, `GetTalentTabInfo`.
- **Forever** has one spec per class, named after the class, which tells nothing.
  Its talents are one tree, and what the player sees as three trees are groups in
  it:

  | Call | Gives |
  |---|---|
  | `C_ClassTalents.GetActiveConfigID` | the talents in use |
  | `C_Traits.GetConfigInfo` | their tree |
  | `C_Traits.GetGroupDisplayInfoByTreeID` | the groups, with name and icon |
  | `C_Traits.GetGroupCurrencyInfo` | the points in each group |
  | `C_SpecializationInfo.GetCombatConfigIDForSpecGroup` | the talents of one half of a dual spec |

  `classSpecs` in that file says which group is which spec.

Which specs count:

1. The ones the player ticked, saved per character.
2. Else the spec with the most points, on Forever of each half of a dual spec.
3. Else all of them, before the first point.

The game does not say which spec an item is for, so that goes by its stats. Each
kind of spec (melee, agile, ranged, tank, caster, healer) has the stats it wants. An
item suits a spec when it has one of those, or none that tells specs apart, such as
only stamina. A shield only suits a spec that uses one.

## Upgrades

Spoilsight does not compare gear itself. `Addon:GetUpgrade(itemID, link)` asks one
other addon, and gives `nil` when that cannot say yet. Not asked for an item the
player has or cannot use.

- The window, the rolls and the list of dungeons keep asking for what is not
  known, with the adapter's `wait` in between, until nothing new came in for 2.5
  seconds (`Addon.PATIENCE`). What was answered is kept meanwhile.
- `GetUpgradeSpecs` names the specs with their gain, "Fury +12%". For an addon that
  does not name them, the ticked specs the stats suit are named, unless that is all
  of them.
- `GetUpgradeGain` is the one gain an item's row has room for: that of
  `Addon:GetMainSpec()`, the tree most points of the talents in use are in, or else the
  first the addon names. The window asks it once, together with the arrow.

## Best in slot

`Core\Bis.lua`. `Addon:GetBis(itemID, spec)` asks one other addon for an item's place on
its list for a spec.

- The row has room for one: that of `Addon:GetMainSpec()`, or else of the first ticked spec
  that has one. It leaves the spec's name out when the gain before it has it already.
- The tooltip has a line per ticked spec, with which list it is and which addon says so.
- An item on more lists counts for the first: before raids, then with them.
- A druid's Feral has two lists in every addon, for damage and for tanking. The better
  place of the two counts.
- It changes nothing about how an item fits, and not whether the window opens by itself.

## Who else it is for

`Core\Group.lua`, in an item's tooltip and beside a roll: the classes in the group that
wear that armour or use that weapon. What every class can use has no such line.

`Addon.GetMemberSpec` adds their specs, from the first adapter in `Talents\` that knows one:

`LibSpecialization.lua` (Forever) has what the others' own addons say, at any distance and
also in combat. The library, embedded, does the sending: it tells the group the player's
spec and talents, and asks for those of the others. It only hears from who has an addon with
it, BigWigs for one. It names a spec by its group in the talent tree; the English name is in
`Core\Specs.lua`.

`Inspect.lua` finds out the rest by inspecting, which needs no addon on their side:

- In a dungeon, one member every 2 seconds, not in combat nor while the player looks at
  someone themself, and only who is close enough. Who gives no answer is asked 5 times.
- The game then has their talents as if they were the player's: on Era with the second
  argument of `GetTalentTabInfo`, on Forever under `INSPECT_TRAIT_CONFIG_ID`.
- What another addon inspects is read too.
- A member whose spec is known is only named for items that suit it. The game gives the
  talents in use, so not the other half of a dual spec.
- It is kept by GUID until the next loading screen. A member whose GUID the game hides
  counts by class only.

## The wishlist

`Core\Wishes.lua`. A star puts an item on the list, per character, with its boss and
dungeon, so a tooltip needs no loot source.

An item is *wanted* (`Addon:IsWanted`) while it is starred, or a favourite in another
addon, and the player has none, bank included. Only then is it on top, marked in the
list of bosses and said in chat. Chat names it once per run, not after a reload.

Most addons do not tell when a favourite is added, so an open window follows at its
next redraw. Forever Leveling BiS does, and the window follows at once.

The chance under the list of bosses is that of one wanted item or more from the
bosses still alive: 1 minus the chance that all of them stay away. It says "about",
as a boss picks one item out of a group and a rare boss need not be there, and "at
least" when a wanted item has no known chance. In whole percents, never above 99.

## Quest items

`Core\Quests.lua`.

- **Needed by a quest**: a quest's objectives only have the item's name ("Name: 0/5"
  or "0/5 Name"). It is compared whole, so "Aetherwisp" is not taken for "Aetherwisp
  Bracers". Polestar adds what its guide needs for a quest further on.
- **Starts a quest**: which one, the adapters in `Quests\` tell, Questie first and
  `Data\StartQuests.lua` last. No call of the game gives it;
  [07-development.md](07-development.md) says how to make that file again after a patch.
- **Done**: with the quest known, `C_QuestLog.IsQuestFlaggedCompleted` tells.
- **Blocked**: Questie or LibForeverData knows what the quest asks. Of the wrong
  faction, race or class, the item is `no`: that never changes. A level too low or a
  quest to do first only turns the exclamation mark grey.
- A mask of races has a bit per race: its ID minus one, but 32 and 33 for the Skyborne
  (race 95 and 96). `bit.band` stops at 32 bits, so the masks are read by division.
- An item newer than that file is still recognised on Forever, by the line in its
  tooltip. That line does not say which quest, so such an item never turns grey.

## Already there

`Addon.HasItem(itemID, link)`: worn, in the bags or in the bank. The game counts by
item ID, so an item with a suffix is never called "already there": the player's may
have other stats.

Under the list of bosses stands what is still to come: the items for the player that
the bosses still alive have, rare bosses included, an item two bosses share once.

## Who else in the group

`Core\Group.lua` gives class icons for the tooltip and the line beside a roll.

- Classes only, no names: those can be hidden in a dungeon. A class that is hidden or
  not loaded yet is left out; such a level counts as the player's.
- Only for gear that says something about a class: its own kind of armour by level, and
  the weapons, shields and relics it uses. Nothing for jewelry, cloaks and recipes.
- Specs of others are not known, so a hunter counts for every bow.
- Always by the built-in class check, as the libraries only know the player's class.

## Odd needs

`Addon.JudgeNeed` in `Core\Needs.lua` looks at a need of somebody else, for armour and
weapons:

| The item | Their spec | Mark |
|---|---|---|
| their class cannot use it | any | red |
| its stats suit no spec of their class; rare or better and binds when equipped | any | red |
| its stats suit no spec of their class; lighter armour | any | red |
| its stats suit no spec of their class; anything else | any | orange |
| lighter armour than their class wears | known, and the stats do not suit it | red |
| lighter armour than their class wears | not known | orange |
| lighter armour than their class wears | known, and the stats suit it | none |
| their own kind, or jewelry and cloaks | known, and the stats do not suit it | orange |
| anything the game itself calls off-spec | any | orange |

The first row that fits counts. An item without stats that tell specs apart, like one with only
stamina, suits every spec. Strength counts for a rogue here, as it is attack power to them too.

It is a mark on the screen, with the reason in the portrait's tooltip; nothing goes to the
chat. The first red need for an item also plays a sound of LibSharedMedia. When the client
does not have the file of the chosen one, it plays the default.
