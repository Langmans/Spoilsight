# Windows and styles

## The shell

`UI\Shell.lua` has what the loot window and the list of dungeons share:

| Function | Makes or draws |
|---|---|
| `CreateShell(name, width, OnMoved)` | a window with a title line, its buttons and a footer, not dressed yet |
| `CreateList(frame, list)` | a list that scrolls with the mouse wheel; `list` is a `SpoilsightList` |
| `DrawList(frame, count, Draw)` | the rows it is scrolled to; makes a row once and reuses it |
| `DrawFooter(frame, text)` | the text at the bottom |
| `CreateFilter`, `CreateText`, `Draggable`, `ShowHint` | the smaller parts |

A window draws itself whole each time from the run and the settings. Rows, icons and
lists are made once and filled again.

## From window to window

- The title line has a button to the list of dungeons and one to the options. The single line
  leaves them out, which gives its title their room, and the list of dungeons has only the options.
- The title and the portrait go between a boss and the list of bosses. Pointing at them gives the
  title in full, as a long one is cut off, and what a click does.
- `UI\Launcher.lua` is a LibDataBroker launcher, named after the addon's folder. LibDBIcon puts it
  on the minimap; its settings table, with the button's place, is `profile.minimap`. Other data
  displays show the launcher on their own, also with the minimap button switched off.

## The loot window

`Addon:UpdateWindow()` in `UI\Window.lua`:

- It hides when there is no run, the player left the dungeon, or closed it.
- The items are in groups: dropped this run, wanted, for the player, already there,
  usable, not usable. **For me** leaves out the last two.
- Each row is drawn in a `pcall`, so an odd item costs only its own row, with a line
  in the log.
- When the game still loads an item, `window.waiting` is set and
  `GET_ITEM_INFO_RECEIVED` draws again.
- When the upgrade addon needs time, the window draws again after its `wait`. The
  arrow of before stays until then, so nothing blinks.

## Where it grows

The option **Grows**: Automatic, Down or Up. The saved place is the corner that stays
put: top left, or bottom left when the window grows up. Automatic decides when the
window is let go: up when its middle is in the lower half of the screen. The setting
it was saved for is kept with the place, so another setting makes the next draw save
it anew from where the window is.

## Portraits

`UI\Portrait.lua`. The game draws a face from a display ID, while the sources know npc
IDs. A model nobody sees (`PlayerModel:SetCreature(npcID)`) tells the display ID once it
is loaded.

- One boss at a time, 3 seconds each, at most three tries a session.
- A found ID is kept in the saved data.
- A boss without npc ID in the source has no portrait.

## Styles

A style is an adapter in `UI\Styles\` (see [02-adapters.md](02-adapters.md)). It
dresses the parts of a window, each once:

| Function | When |
|---|---|
| `Window(frame)` | a new window, with its title line and buttons |
| `Row(row)` | a new row of the loot window |
| `Chip(chip)` | a new spec button |
| `Portrait(portrait, isLarge)` | a new portrait: the large one by the window, or a small one in a row |
| `Minimize(button, minimized)` | each draw: the plus or the minus |
| `PlacePortrait(portrait, height, minimized)` | each draw: places the large one; gives how far it is left of the window, so it stays on the screen |

`Addon.styleParts` has what more than one uses: a square portrait, a part left as it is.

A skin cannot be taken off again, so another style gets a new window
(`Addon:RestyleWindow`). An item's icon has a frame of its own (`row.slot`), because
ElvUI and EllesmereUI draw their border on the icon's parent; that way it hides with
the icon in the list of bosses.

Automatic takes the first that can be used, in the order of `Styles.xml`:

- **EllesmereUI**: through its skinning API (`EllesmereUI.RegisterSkin`), which it hands
  out at login and only with its skinning switched on. Not on Era.
- **ElvUI**: its templates and Skins module, with the shadow of Eltruism or WindTools
  when those have it on, through LibElvLook-1.0. Its close button leaves a part of itself that cannot be
  clicked; that is undone.
- **Forever**: the bronze frame of Forever's own windows. Its corners are too high for a
  window of one line, so the title bar and the bottom line are cut out of them. One
  line is the title bar alone. The large portrait sits in a ring in the corner. Not on
  Era.
- **Game**: a tooltip's backdrop and the game's own buttons. Always there.

## Beside a roll

`UI\RollHelp.lua` puts a line beside the roll window with what the item is to the
player, and a smaller one below it with what it sells for. It never rolls.

- **Which windows**: the game's `GroupLootFrame1` and on, and ElvUI's
  `ElvUI_LootRollFrame1` and on. Both keep the roll in `rollID`. EllesmereUI's rows have no
  name: they are the children of `EllesmereUILootRolls`, with the roll in `data`. Forever's
  window for a controller is another one and gets no line.
- **Which side**: left of the game's window, as Pawn has its panel on the right; while
  that shows, the line leaves the upgrade out. Right of the bars of ElvUI and EllesmereUI,
  which have the icon on the left.
- **When**: the line is a child of the window, so it draws when the window shows, also
  for a roll that waited for a free one. ElvUI fills a bar again without hiding it, so
  the start and the end of every roll draw them all.
- **It cannot break the roll windows**: it draws from a timer of its own after the
  window is filled, and hooks and changes nothing on it. Each line is in a `pcall`.
- The first line ends with the class icons of the others it is for, and in gold with its place
  on a best-in-slot list (`Addon:BisLabel`).
- Cloth, potions and the like only get a line when they are wanted or for a quest. The
  price shows for everything.

What it sells for is in `Core\Prices.lua`, all for the whole stack:

| Amount | From | When |
|---|---|---|
| Vendor | the game | when it can be sold |
| AH | the price addon | not for what binds on pickup, nor quest items |
| Disenchant | the price addon | gear, with its option on |

From 1 gold the copper is left out, from 100 gold the silver too.

## What the group rolls

Both draw the rolls of [04-the-run.md](04-the-run.md) with the same small square, made in
`UI\RollBadge.lua`: a picture, a border, the choice in the corner, a text below, and a mark
around it for the winner (gold) or an odd need (red or orange,
[05-what-is-for-you.md](05-what-is-for-you.md)).

**At the roll window**, `UI\RollFaces.lua`: portraits with a border in the class colour and
the initials, or the first three letters of a name without a surname.

- They sit between the window and the line, which moves aside for them.
- Top left is the icon of their spec, or of the role they have in the group while the spec is not
  known; nothing without either. The game only gives the spec icons of the player's class and of
  who was inspected, so `Core\Specs.lua` has those of its `TalentTab` data for the rest.
  LibElvLook-1.0 goes first: the spec icons of Details' first window while that shows specs, and
  the role icons of ElvUI's party frames, which can be Eltruism's or WindTools'.
- Automatic shows everybody who chose at the game's window, and only the odd needs at the
  bars of ElvUI and EllesmereUI, which show the numbers themselves.
- Forever's history does not say which roll of the window it is, so there it goes by the item.

**At the group frames**, `UI\GroupRolls.lua`: the item, and after the result the number.

- The frames are found by name, at each draw: ElvUI's party, EllesmereUI's party, the game's
  raid-style party and its own party frames. The first frame that shows a unit counts.
- Badges are frames of their own on `UIParent`, anchored to the group frame. The group frames
  are protected in combat, so nothing on them is changed.
- Automatic puts them on the side towards the middle of the screen.
- Nothing in a raid, nor with NeedOrGreed, which shows the same there.
