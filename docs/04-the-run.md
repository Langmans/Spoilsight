# The run

`Core\Run.lua` keeps one table, the run (`SpoilsightRun` in
`annotations\Addon.lua`): the dungeon, which bosses are dead, what they dropped,
the boss that shows, and whether the window is open or one line. A boss is known
in it by its place in the dungeon's list.

## What drives it

| Event | What happens |
|---|---|
| `PLAYER_ENTERING_WORLD` | in a dungeon or raid the run starts, or goes on; outside it the window goes away |
| `ENCOUNTER_START` | the window goes to that boss |
| `ENCOUNTER_END`, a kill | the boss is ticked off, and the next one that is not rare shows |
| `CHAT_MSG_SYSTEM`, the reset message | the run is over |

Distance and target cannot drive it. Measured on Forever in Ragefire Chasm with a
boss as the target:

| Call | Result |
|---|---|
| `UnitGUID`, `UnitName` | hidden |
| `UnitCreatureID` | nil |
| `UnitIsBossMob` | false, for a boss |
| `UnitClassification` | `elite`, as for trash |
| `GetBestMapForUnit`, `GetPlayerMapPosition`, `UnitPosition` | nil |
| `GetInstanceInfo` | readable, with the instance ID |
| `ENCOUNTER_START` | readable, with ID and name |

The boss of an encounter is found by the name a source has for its ID, else by the
game's own name. Which wing of an instance the player is in may only be known
later, so the dungeon is looked up again on every pull. Another wing than before
is a new run.

## The window's state

`onEnter` in the options says how a new run starts (`Addon.enterModes`): one line,
whole, closed, or whole if it has loot for the player. What the player does then
stays: closed stays closed and one line stays one line for the whole run, also
after leaving and coming back.

With "whole if it has loot for you" the window decides again at each next boss
(`run.deciding`). It is whole when an item is for the player and not there yet, or
is on the wishlist, else one line. While the game still loads an item it is one
line, and it opens when that item turns out to be for the player.

## Looking into another dungeon

A click in the list of dungeons makes a second run, `viewed`, in front of the real
one, which goes on untouched. Closing it, a pull, or entering a dungeon brings the
real one back.

- `Addon:GetShownRun()` is what the window draws.
- `Addon:GetRun()` is the real one: drops go there.

## After a reload

The run is saved at logout and on a reload, per character, and goes on when the
player enters the same dungeon within an hour.

No call says which copy of a dungeon the player is in: `GetInstanceInfo` has the
dungeon's ID, and the GUIDs that hold the copy's are hidden on Forever. So a new
run is recognised by the reset message, by the pull of a boss that was dead, or by
the hour. A reset that only the group leader is told of is noticed at that pull.

## Drops

`Core\Drops.lua` sees an item in the player's own loot window (`LOOT_OPENED`), when
it is rolled for (`START_LOOT_ROLL`), and in chat when somebody gets it
(`CHAT_MSG_LOOT`).

None of these names the boss. So an item counts for the last boss killed that has
it on its loot table, and anything else is no drop. A chat line about an item that
was already noted adds nothing, as a roll can end after the next kill.

## Rolls

`Core\Rolls.lua` asks the game's loot history for an encounter when the window
draws, and keeps nothing (`C_LootHistory.GetSortedDropsForEncounter`). Who has not
chosen is in the list until the item has gone to somebody. A roll of which the
game hides a part is left out. Era has an older loot history without encounters,
so there are no rolls in its tooltips.

## The rolls that go on now

`Core\GroupRolls.lua` keeps the rolls of this moment, for the badges at the group
frames and the portraits at the roll window
([06-windows-and-styles.md](06-windows-and-styles.md)).

| | Forever | Era |
|---|---|---|
| Events | `LOOT_HISTORY_UPDATE_DROP` | `LOOT_HISTORY_ROLL_CHANGED`, `_ROLL_COMPLETE`, `_FULL_UPDATE` |
| Read | all drops of that encounter | the 20 newest of the list |
| A roll is known by | encounter, number, item and start time | its roll ID |
| Members are found by | GUID | name |

- A roll shows from its first event until 6 seconds after its result: 5 to read it, 1 to
  fade. Without a result it goes after 3 minutes. One that was over before it was seen,
  as after a reload, does not show.
- Each has one of four places, the first that is free, and keeps it. A fifth waits.
- What the game hides is left out. An error in reading is logged and costs that update.
