# Loot and drop chances

`Core\Sources.lua`. Which items a boss drops and how likely each one is are two
questions, with adapters of their own.

## A boss's loot

`Addon:GetBossLoot(key)` asks every loot source that is ticked and installed, in
the player's order, and merges the answers by item ID:

- Each item is in the list once, in the order of the first source that has it.
- The boss's name and dungeon come from the first source that knows them.
- `opener` is the first source that can open its own window at the item: the
  book beside it goes there. Without one there is no book.

A source also gives `origins`, one table per dungeon, filled with `Addon.AddOrigins`: which
bosses drop an item, and what is on its page for ordinary mobs. From that an item gets
`bosses`, when there is more than one, and `isTrash`. A page for ordinary mobs is no boss,
so what is only there is not shown.

`Core\Filter.lua` has the kinds the player can leave out, by those two marks and by recipe.
`Addon:IsHidden(item)` answers for the list and for every count. `profile.hidden` only holds
the unchecked ones, so a new kind starts as shown. A recipe is known when its tooltip says
so, which needs `C_TooltipInfo`, so only on Forever.

The result is kept per boss until a source, its order or the profile changes
(`Addon:ForgetLoot`). `nil` means no source knows the boss.

By default the Dungeon Journal comes first, then LibForeverLoot, then AtlasLoot.

## Its chances

For each item the rate sources are asked in order:

- The first chance on 20 kills or more counts, as does one of a source that does
  not say how many kills it has (`Addon.IsThin`).
- A chance on fewer kills is only used when no source has a better one. The
  window shows it in grey.
- Nothing is shown when no source knows the item.
- Chances of two sources are not averaged: both can rest on the same kills, and then
  those would count twice. The tooltip names the source.

By default SourceSeekDB comes first, then Forever Drop Tables, LibForeverLoot, LootDBLua, and last
AtlasLoot's numbers from Classic. [08-other-addons.md](08-other-addons.md) has what that order rests on.

A boss that a source only knows by name has loot, but no chances: those go by npc
ID.

## The dungeons

- `GetDungeon(instanceID)`: the bosses of an instance, from the first source that
  knows it. Of an instance with several wings the Dungeon Journal only has the
  wing the player is in; LibForeverLoot and AtlasLoot give those of all wings together.
- `GetEncounterBoss(encounterID)`: the boss of an encounter, by name, and by npc ID when the
  source has that.
- `GetDungeons()`: every dungeon, for the list. The sources name the same
  dungeon differently, so a next source only adds those of which no boss is known
  yet. That way wings that are split up in one source and whole in another do
  not show twice.

## The sources' windows follow the boss

The option on the Sources page (`followSources`), off by default. Spoilsight opens
no window of another addon. In a dungeon, the Dungeon Journal's or AtlasLoot's own
is at the run's boss each time the player opens it, and goes along while it is
open.

- `Addon:FollowInSources()` does this for each source with `GetWindow` and
  `ShowBoss`. It hooks the window's `OnShow`, once, as both pick the dungeon's
  first boss there.
- An open window moves once per boss, so a page the player turned to stays until
  the run goes on.
- AtlasLoot's list has the dungeons of one game version. When the dungeon is not
  in it, nothing changes.

## The list of dungeons

`/spoil dungeons`: `UI\Dungeons.lua` draws it, `Core\Dungeons.lua` counts.

- By default only the dungeons with the player's level between their two, ends
  included.
- Counting goes boss by boss, at most 5 ms a frame. An item counts once per
  dungeon. The order stays until all is counted, so the list does not jump.
- What is not known yet, because the game loads an item or the upgrade addon
  needs time, is counted again in a next round. It stops when 2.5 seconds
  (`Addon.PATIENCE`) brought nothing new.
- It counts again after a change of bags, wishes, specs, level, sources or
  upgrade addon, only while the list is open.
- A click looks into a dungeon: a run of its own in the loot window, in front of
  the real one ([04-the-run.md](04-the-run.md)).
