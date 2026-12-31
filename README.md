# Spoilsight

[![CI](https://github.com/Langmans/Spoilsight/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Spoilsight/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
![WoW Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20(11509)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Shows the loot of the dungeon you are in, boss by boss, with the drop chances and what is for you.

> [!NOTE]
> **Inspiration:** the loot tables in AtlasLoot and the dungeon journals. I wanted to see what a boss drops while
> I stand in front of it, without looking it up.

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
  one; without any of them there is no arrow. When that addon gives a percentage, the gain for the
  spec you play stands in green behind the item's type ("Retribution +75%"). The percentage on the
  right is the drop chance.
- On Forever, an item on a best-in-slot list for your spec says so in gold ("#2 BiS Retribution"),
  with an addon that has such lists. The line beside a roll says it too, and the tooltip says
  which list, for each of your specs.
  ForeverMyBIS has one for every level; the others are for level 60 and show from level 55.
  **Best in slot** on the Class and specs page picks which one, or none.
- With more than one spec, the tooltip and the line beside a roll say which one an item is for, and
  how much better it is when the upgrade addon tells ("Upgrade: Protection +5%").
- When an item comes up for need or greed, a line beside the roll window says what it is to you:
  on your wishlist, an upgrade, for you, not for your specs, or something you have. It works with
  the game's roll window and with those of ElvUI and EllesmereUI, and never rolls for you.
  **Help with rolls** in the options switches it off.
- Beside your group's frames stands each item that is rolled for, with what that member chose. Then
  comes the number, the winner in gold, and it fades away. It works with the frames of ElvUI,
  EllesmereUI and the game, not in a raid, and leaves it to NeedOrGreed when you have that.
- At the roll window stand the portraits of who chose, with the icon of their spec, or of their role
  while the spec is not known: those you have in ElvUI, Eltruism or WindTools, and the spec icons of
  your Details window. With ElvUI and EllesmereUI, which count the choices themselves, only
  of an odd need: red for what their class cannot use, or a rare item to sell that suits none of its
  specs; orange for what does not seem to suit them. Point at one for the name, the spec and the
  reason; nothing goes to the chat.
- A red one also plays a sound, one of the game's or any that your addons share through
  LibSharedMedia. The **Group rolls** page of the options has all of this.
- Below that line stands what the item sells for, all of the stack: at the vendor, and in the
  auction house when you have Auctionator or TradeSkillMaster and it does not bind on pickup.
  **With disenchant value** adds what disenchanting it gives; **Value beside a roll** switches it
  all off.
- An item that more bosses of the dungeon drop says so ("3 bosses"), and one that ordinary mobs drop
  too says "trash"; the tooltip names the bosses. What only ordinary mobs drop is not in the list.
- The **Loot** page of the options leaves kinds of loot out: shared, trash, recipes of professions
  you do not have, recipes you already know (Forever), or those of one profession. What is on your
  wishlist or just dropped always shows.
- In a group, the tooltip and the line beside a roll also show the class icons of the others the item is for:
  who wears that kind of armor or uses that weapon. In a dungeon their specs follow, and
  a Holy priest is then only there for what suits Holy. On Forever who has an addon with
  LibSpecialization, such as BigWigs, tells theirs at once, and Spoilsight tells the group yours.
  The others are inspected when they are near, so they need no addon.
- An item a quest in your log still needs has a question mark on its icon, and one that starts a
  quest an exclamation mark. Once you have done that quest, the item turns grey. With Questie or
  LibForeverData it also says why you cannot take a quest: the other faction, another class, a
  higher level or a quest that comes first. With Polestar, what its guide needs later is marked too.
- Under the list of bosses stands how much the ones still alive have for you, and how likely it is
  that something from your wishlist still drops.
- Click the star next to an item to put it on your wishlist. It then goes on top, its boss has a
  star in the list, and its tooltip names the boss and the dungeon wherever you see it. Entering
  the dungeon says in chat which boss has it, and so does the drop itself, until you have the
  item. The Wishlist page of the options has them all, per character.
- Favourites in the Dungeon Journal, AtlasLoot and GearMatic and the wish lists of Forever Leveling
  BiS count for the wishlist too, with a dim star. Untick an addon on the Wishlist page to leave it
  out.
- The icons beside it are your specs. The one you have most talents in counts, both with dual spec;
  click one to count it or not.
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
- The note in the title line of the loot window opens and closes that list, the gear in either
  window the options.
- The button on the minimap shows and hides the loot of your dungeon, or the list of dungeons when
  you are outside one; a right-click is for the options. **Minimap button** in the options takes
  it away. Titan Panel, ElvUI's datatexts and other data displays have the same button.
- `/spoil show` shows or hides the window, `/spoil show 389` that of any instance by its ID.
  `/spoil options` has what happens on entering, which sources are asked in what order, the specs,
  and the class check: the built-in one, or Unfit or LibAppropriateItems when an addon of yours
  brings it.

![The list of dungeons: the levels each is for, and how many wanted items, upgrades and items for you it has; beside it the tooltip of one, with the items, their bosses and their drop chances](media/dungeons.svg)

![The line beside the roll window: left of the game's own, right of ElvUI's bars, with what the item is to you and what it sells for](media/rollhelp.svg)

![What the group rolls: beside each party frame the items with that member's choice, then the number and the winner in gold; at the roll window the portraits of who chose, a need on what the class cannot use in red; below them the tooltips of three portraits, with the name, the spec and why the need is odd](media/grouprolls.svg)

![The tooltip of an item that dropped: where its drop chance comes from, and below it who rolled need, greed or pass and how high, the winner with a green check on top](media/rolls.svg)

![Every page of the options, one below the other: what the window does on entering a dungeon, its style, the boss portraits, which way it grows and the help with rolls; the addons it takes loot from; what an item shows; the group frames and the roll window; the wishlist](media/options.svg)

## Works with

On WoW: Forever the loot is built in, with
[LibForeverLoot](https://www.curseforge.com/wow/addons/libforeverloot) by Danpiel. Its drop chances
rest partly on data from [Efficient Games](https://efficient.games)
([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). On Classic Era Spoilsight needs
AtlasLoot. These add to it; the Sources page shows the ones you do not have in grey:

| Addon | Loot | Drop chances | Favourites |
|---|---|---|---|
| [Exehn's Dungeon Journal](https://www.curseforge.com/wow/addons/dungeonjournal) (Forever) | yes | | yes |
| AtlasLoot ([Forever](https://www.curseforge.com/wow/addons/atlasloot-forever), [Era](https://www.curseforge.com/wow/addons/atlaslootclassic)) | yes | from Classic | yes |
| [LibForeverLoot](https://www.curseforge.com/wow/addons/libforeverloot) (Forever), built in; installed as an addon too it can be newer | yes | from players, few kills for most bosses yet | |
| [SourceSeekDB](https://www.curseforge.com/wow/addons/sourceseekdb) (Forever) | | from Wowhead, with the number of kills | |
| [Forever Drop Tables Data](https://www.curseforge.com/wow/addons/forever-drop-tables-data) (Forever) | | from players, updated daily, few kills for bosses yet | |
| [LootDBLua](https://www.curseforge.com/wow/addons/lootdblua) (Forever) | | with the number of kills, few for bosses | |

The rest is optional. One of these says what is an upgrade. With more than one, **Automatic** takes
the first you have, in the order we think is best for that client:

| Addon | Forever | Era | Names the spec |
|---|---|---|---|
| [GearDelta](https://www.curseforge.com/wow/addons/gear-delta-for-wow-forever) | 1 | | yes |
| [ForeverMyBIS](https://www.curseforge.com/wow/addons/forevermybis-fmb), also for its best-in-slot lists | 2 | | yes |
| [ForeverGear](https://www.curseforge.com/wow/addons/forevergear) | 3 | | yes |
| [Forever Leveling BiS](https://www.curseforge.com/wow/addons/forever-leveling-bis), also for its wish lists | 4 | | yes |
| [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) | 5 | | yes |
| [Pawn](https://www.curseforge.com/wow/addons/pawn), on Forever best with the weights of [Pawn Companion](https://www.curseforge.com/wow/addons/pawn-forever-companion) | 6 | 1 | yes |
| [Blackthornes Equipment](https://www.curseforge.com/wow/addons/blackthornes-equipment) | 7 | | yes |
| [GearMatic](https://www.curseforge.com/wow/addons/gearmatic), also for its favourites | 8 | 2 | |

One of these has best-in-slot lists for Forever, in the order of **Automatic**:
[ForeverMyBIS](https://www.curseforge.com/wow/addons/forevermybis-fmb),
[BiS-Tooltip](https://www.curseforge.com/wow/addons/bis-tooltip) or
[Loon Best In Slot](https://github.com/lgallucci/LoonBestInSlot).

One of these knows auction prices and disenchant values, the first one for **Automatic**:
[Auctionator](https://www.curseforge.com/wow/addons/auctionator), which needs a scan now and then,
or [TradeSkillMaster](https://www.curseforge.com/wow/addons/tradeskill-master).

These know more about quests: [Questie](https://www.curseforge.com/wow/addons/questie), and on
Forever [Polestar](https://github.com/fitzforge/polestar) and its LibForeverData.

And these give the window its look: [ElvUI](https://tukui.org/elvui), with the shadow of
[Eltruism](https://www.curseforge.com/wow/addons/elvui-eltruism) or
[WindTools](https://www.curseforge.com/wow/addons/elvui-windtools), and
[EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui).

## For developers

How Spoilsight is built, and how to add to it:

1. [Layout](https://github.com/Langmans/Spoilsight/blob/main/docs/01-layout.md):
   what each file is, and how an event ends up in the window.
2. [Adapters](https://github.com/Langmans/Spoilsight/blob/main/docs/02-adapters.md):
   how other addons are asked, and adding one.
3. [Loot and drop chances](https://github.com/Langmans/Spoilsight/blob/main/docs/03-loot-and-chances.md):
   merging the sources, and the list of dungeons.
4. [The run](https://github.com/Langmans/Spoilsight/blob/main/docs/04-the-run.md):
   following the bosses, the drops and the rolls, also after a reload.
5. [What is for you](https://github.com/Langmans/Spoilsight/blob/main/docs/05-what-is-for-you.md):
   class, specs, upgrades, wishlist, quests and the group.
6. [Windows and styles](https://github.com/Langmans/Spoilsight/blob/main/docs/06-windows-and-styles.md):
   the windows, writing a style, and the line beside a roll.
7. [Development](https://github.com/Langmans/Spoilsight/blob/main/docs/07-development.md):
   tests, checks in the game, generated data and releases.
8. [The other addons](https://github.com/Langmans/Spoilsight/blob/main/docs/08-other-addons.md):
   what is used of each, and why they are in this order.

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/Spoilsight/blob/main/Licenses/README.md).
