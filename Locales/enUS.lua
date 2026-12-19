local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.GENERAL_DESC = "Shows the loot of the dungeon you are in, boss by boss, with the drop chances."
L.HELP_OPTIONS = "opens or closes the options"
L.HELP_SHOW = "shows or hides the loot window; with an instance ID, that dungeon's (389: Ragefire Chasm)"

L.ON_ENTER = "On entering a dungeon"
L.ON_ENTER_DESC =
    "What the loot window does when you enter a dungeon. It moves to a boss when you pull it, and on to the next when it dies."
L.ENTER_MINIMIZED = "Show one line"
L.ENTER_OPEN = "Show the whole window"
L.ENTER_CLOSED = "Nothing"

L.NO_DUNGEON = "You are not in a dungeon whose loot is known."
L.UNKNOWN_DUNGEON = "No loot source knows instance %d."
L.BOSS_OF = "%s, %d of %d"
L.KILLED = "%d of %d killed"
L.RARE = "Rare or summoned"
L.LOADING = "Loading..."
L.NO_LOOT = "No known loot."
L.SCROLLED = "%d-%d of %d"
L.OF_KILLS = "(%d of %d kills)"
L.OPEN_ITEM = "Open in the Dungeon Journal"

L.SOURCES = "Sources"
L.SOURCES_DESC =
    "Where the loot and the drop chances come from. Every checked source that is installed is asked; when two disagree, the higher one in the list wins."
L.SOURCES_LOOT = "Loot"
L.SOURCES_RATE = "Drop chances"
L.SOURCE_MISSING = "Not installed."
L.MOVE_UP = "Up"
L.MOVE_DOWN = "Down"
