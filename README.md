# Spoilsight

[![CI](https://github.com/Langmans/Spoilsight/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Spoilsight/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
![WoW Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20(11509)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Shows the loot of the dungeon you are in, boss by boss, with the drop chances and what is for you.

![The loot window three ways: a boss's loot with the drop chances, what is for the player on top and the rest dimmed; the list of bosses with the killed ones ticked off; and the single line it starts as. After a kill the drop has a green check and its winner](media/window.svg)

## Use

- On entering a dungeon a line shows with the first boss and how much it has for you. Click it for the loot, click the boss's
  name for the list of bosses, or step through them with the arrows.
- On a pull it moves to that boss. When the boss dies it is ticked off and the next one shows.
- **On entering a dungeon** in the options can also open it whole, leave it closed, or open it
  whole only at a boss that has loot for you. What you open or minimize yourself stays so until the
  next boss.
- The boss's face hangs beside the window, and a small one is by each boss in the list, grey once
  it is dead. **Boss portraits** in the options switches them off.
- What a killed boss dropped this run gets a green check and goes on top, the rest of its loot
  fades. Once the rolls are done it says who won. Point at it for every roll (Forever), and at a
  boss in the list for all its drops.
- A run goes on after a `/reload` or a logout of up to an hour.
- What is for you is brightest. Dimmer is what you can use but does not suit your armor type or
  specs, dimmest what you cannot use at all; the tooltip says which. **All** / **For me** leaves
  those out. What you already have, worn, in your bags or in the bank, is dimmed and says so.
- A green arrow is on what is an upgrade for you, as another addon says it, like Pawn or Cheap
  Upgrades ([all of them](#works-with)). **Upgrade arrow** on the Class and specs page picks which
  one; without any of them there is no arrow.
- With more than one spec, the tooltip and the line beside a roll say which one an item is for, and
  how much better it is when the upgrade addon tells ("Upgrade: Protection +5%").
- When an item comes up for need or greed, a line beside the roll window says what it is to you:
  on your wishlist, an upgrade, for you, not for your specs, or something you have. It works with
  the game's roll window and with ElvUI's, and never rolls for you. **Help with rolls** in the
  options switches it off.
- Below that line stands what the item sells for, all of the stack: at the vendor, and in the
  auction house when you have Auctionator or TradeSkillMaster and it does not bind on pickup.
  **With disenchant value** adds what disenchanting it gives; **Value beside a roll** switches it
  all off.
- In a group, the tooltip and the line beside a roll also show the class icons of the others the item is for:
  who wears that kind of armor or uses that weapon.
- An item a quest in your log still needs has a question mark on its icon, and one that starts a
  quest an exclamation mark. Once you have done that quest, the item turns grey.
- Under the list of bosses stands how much the ones still alive have for you, and how likely it is
  that something from your wishlist still drops.
- Click the star next to an item to put it on your wishlist. It then goes on top, its boss has a
  star in the list, and its tooltip names the boss and the dungeon wherever you see it. Entering
  the dungeon says in chat which boss has it, and so does the drop itself, until you have the
  item. The Wishlist page of the options has them all, per character.
- Favourites in the Dungeon Journal, AtlasLoot and GearMatic count for the wishlist too, with a dim
  star. Untick an addon on the Wishlist page to leave it out.
- The icons beside it are your specs. The one you have most talents in counts, both with dual spec
  (on Classic Era all three do); click one to count it or not.
- The book next to an item opens the Dungeon Journal there. Shift-click links an item.
- **Their windows follow the boss** on the Sources page (off at first): when you open the Dungeon
  Journal or AtlasLoot in a dungeon, it is at the boss you are at, and it goes along while open.
- A chance in grey rests on fewer than 20 kills. The tooltip says which source it is from.
- With ElvUI or EllesmereUI the window takes over its look, ElvUI's with the shadow of Eltruism or
  WindTools. Without those it has the bronze frame of WoW: Forever there, and a plain one on Era.
  **Style** in the options sets it by hand.
- The window is as high as its list. In the lower half of the screen it grows up, else down;
  **Grows** in the options sets it by hand.
- `/spoil dungeons`, or the button in the options, lists the dungeons for your level: the levels
  each is for, how many items of your wishlist and how many upgrades it has, and how much is for
  you at all. The button at the top shows all of them. Click a column to sort by it, point at a
  dungeon for the items and their bosses, click it for its loot.
- `/spoil show` shows or hides the window, `/spoil show 389` that of any instance by its ID.
  `/spoil options` has what happens on entering, which sources are asked in what order, the specs,
  and the class check: the built-in one, or Unfit or LibAppropriateItems when an addon of yours
  brings it.

![The list of dungeons: the levels each is for, and how many wanted items, upgrades and items for you it has; beside it the tooltip of one, with the items, their bosses and their drop chances](media/dungeons.svg)

![The line beside the roll window: left of the game's own, right of ElvUI's bars, with what the item is to you and what it sells for](media/rollhelp.svg)

![The tooltip of an item that dropped: where its drop chance comes from, and below it who rolled need, greed or pass and how high, the winner with a green check on top](media/rolls.svg)

![The General page of the options: what the window does on entering a dungeon, its style, the boss portraits, which way it grows and the help with rolls; beside it the Style list, with a style of an addon you do not have in grey](media/options.svg)

## Works with

Spoilsight has no loot data of its own. It needs at least one of these with loot; the Sources page
shows the ones you do not have in grey:

| Addon | Loot | Drop chances | Favourites |
|---|---|---|---|
| [Exehn's Dungeon Journal](https://www.curseforge.com/wow/addons/dungeonjournal) (Forever) | yes | | yes |
| AtlasLoot ([Forever](https://www.curseforge.com/wow/addons/atlasloot-forever), [Era](https://www.curseforge.com/wow/addons/atlaslootclassic)) | yes | from Classic | yes |
| [SourceSeekDB](https://www.curseforge.com/wow/addons/sourceseekdb) (Forever) | | from Wowhead, with the number of kills | |
| [LootDBLua](https://www.curseforge.com/wow/addons/lootdblua) (Forever) | | with the number of kills, few for bosses | |

The rest is optional. One of these says what is an upgrade. With more than one, **Automatic** takes
the first you have, in the order we think is best for that client:

| Addon | Forever | Era | Names the spec |
|---|---|---|---|
| [GearDelta](https://www.curseforge.com/wow/addons/gear-delta-for-wow-forever) | 1 | | yes |
| [ForeverGear](https://www.curseforge.com/wow/addons/forevergear) | 2 | | yes |
| [Forever Leveling BiS](https://www.curseforge.com/wow/addons/forever-leveling-bis) | 3 | | yes |
| [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) | 4 | | yes |
| [Pawn](https://www.curseforge.com/wow/addons/pawn) | 5 | 1 | yes |
| [Blackthornes Equipment](https://www.curseforge.com/wow/addons/blackthornes-equipment) | 6 | | yes |
| [GearMatic](https://www.curseforge.com/wow/addons/gearmatic), also for its favourites | 7 | 2 | |

One of these knows auction prices and disenchant values, the first one for **Automatic**:
[Auctionator](https://www.curseforge.com/wow/addons/auctionator), which needs a scan now and then,
or [TradeSkillMaster](https://www.curseforge.com/wow/addons/tradeskill-master).

And these give the window its look: [ElvUI](https://tukui.org/elvui), with the shadow of
[Eltruism](https://www.curseforge.com/wow/addons/elvui-eltruism) or
[WindTools](https://www.curseforge.com/wow/addons/elvui-windtools), and
[EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui).

## Development

- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).
