local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.GENERAL_DESC = "Shows the loot of the dungeon boss you are near, marked for your class and specs."
L.HELP_OPTIONS = "opens or closes the options"

L.SOURCES = "Sources"
L.SOURCES_DESC =
    "Where the loot and the drop chances come from. Every checked source that is installed is asked; when two disagree, the higher one in the list wins."
L.SOURCES_LOOT = "Loot"
L.SOURCES_RATE = "Drop chances"
L.SOURCE_MISSING = "Not installed."
L.MOVE_UP = "Up"
L.MOVE_DOWN = "Down"
