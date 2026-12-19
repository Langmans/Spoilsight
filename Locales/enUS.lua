local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.GENERAL_DESC = "Shows the loot of the dungeon you are in, boss by boss, with the drop chances."
L.HELP_OPTIONS = "opens or closes the options"
L.HELP_SHOW = "shows or hides the loot window; with an instance ID, that dungeon's (389: Ragefire Chasm)"

L.ON_ENTER = "On entering a dungeon"
L.ON_ENTER_DESC =
    "What the loot window does when you enter a dungeon. It moves to a boss when you pull it, and on to the next when it dies. Whole if it has loot for you: at each next boss it opens for items you can use and do not have, or that are on your wishlist, else it is one line."
L.ENTER_MINIMIZED = "Show one line"
L.ENTER_WANTED = "Whole if it has loot for you"
L.ENTER_OPEN = "Show the whole window"
L.ENTER_CLOSED = "Nothing"
L.STYLE = "Style"
L.STYLE_DESC =
    "The look of the loot window. Automatic takes EllesmereUI's or ElvUI's when you use one of those, else Forever's own where the game has it."
L.STYLE_AUTO = "Automatic"
L.STYLE_GAME = "Game"
L.STYLE_FOREVER = "Forever"
L.STYLE_OFF = "(its skinning is off)"
L.GROW = "Grows"
L.GROW_DESC =
    "Which way the window gets higher for a longer list. Automatic: up while the window is in the lower half of the screen, else down."
L.GROW_AUTO = "Automatic"
L.GROW_DOWN = "Down"
L.GROW_UP = "Up"
L.PORTRAITS = "Boss portraits"
L.PORTRAITS_DESC = "The face of the boss beside the window, and a small one by each boss in the list."
L.ROLL_HELP = "Help with rolls"
L.ROLL_HELP_DESC =
    "When an item comes up for need or greed, a line beside the roll window says what it is to you. It never rolls for you."
L.ROLL_WISH = "Wishlist"
L.ROLL_UPGRADE = "Upgrade"
L.ROLL_UPGRADE_FOR = "Upgrade: %s"
L.ROLL_MINE = "For you"
L.ROLL_OTHER = "Not for your specs"
L.ROLL_NO = "You cannot use this"

L.FIT = "Class and specs"
L.FIT_DESC =
    "An item is for you when your class wears that kind of armor or can use that weapon, and its stats suit one of the ticked specs."
L.SPECS = "Specs"
L.SPECS_DESC = "Until you tick or untick one, your active specs count. Saved per character."
L.CHECK = "Class check"
L.CHECK_DESC =
    "What decides which armor and weapons your class can use. The other choices show when an addon of yours brings that library."
L.CHECK_BUILTIN = "Built-in"
L.UPGRADES = "Upgrade arrow"
L.UPGRADES_DESC =
    "Which addon says what an upgrade is for you; those items get a green arrow. Automatic: the first one of the list that you have."
L.UPGRADES_NONE = "None"
L.UPGRADE = "Upgrade, says %s"
L.UPGRADE_FOR = "Upgrade, says %s: %s"
L.QUEST_STARTS = "Starts a quest"
L.QUEST_NEEDS = "For a quest of yours"
L.FOR_SPECS = "For %s"
L.FOR_GROUP = "In your group for %s"
L.FIT_OTHER = "You can use this, but it does not suit your armor type or specs."
L.FIT_NO = "Your class or professions cannot use this."
L.FOR_ME = "For me"
L.ALL = "All"
L.FILTER_DESC = "Show everything, or only what is for you"
L.FOR_YOU = "%s: %d for you"
L.NOTHING_FOR_YOU = "Nothing for you (%d items)."
L.SPEC_DESC = "Click to count this spec, or not"

L.NO_DUNGEON = "You are not in a dungeon whose loot is known."
L.UNKNOWN_DUNGEON = "No loot source knows instance %d."
L.BOSS_OF = "%s, %d of %d"
L.KILLED = "%d of %d killed"
L.RARE = "Rare or summoned"
L.LOADING = "Loading..."
L.NO_LOOT = "No known loot."
L.SCROLLED = "%d-%d of %d"
L.OWNED = "You have this"
-- The game picks the word after |4 by the number before it.
L.TO_COME = "Still to come: %d |4item:items; for you, from %d |4boss:bosses;."
L.NONE_TO_COME = "Nothing for you is still to come."
L.OF_KILLS = "(%d of %d kills)"
L.OPEN_ITEM = "Open in the Dungeon Journal"

L.WISHLIST = "Wishlist"
L.WISHLIST_DESC =
    "The items you starred in the loot window, saved per character. Untick one to take it off. Entering a dungeon says which boss has one, until you have the item."
L.WISHLIST_EMPTY = "Nothing yet: click the star next to an item in the loot window."
L.WISH_DESC = "Click to put this item on your wishlist, or take it off"
L.WISH_HERE = "%s from your wishlist:"
L.WISH_DROPPED = "%s from your wishlist dropped!"
L.WISH_FROM = "On your wishlist: %s, %s"
L.WISH_PLACE = "%s, %s"

L.SOURCES = "Sources"
L.SOURCES_DESC =
    "Where the loot and the drop chances come from. Every checked source that is installed is asked; when two disagree, the higher one in the list wins."
L.SOURCES_LOOT = "Loot"
L.SOURCES_RATE = "Drop chances"
L.SOURCE_MISSING = "(not installed)"
L.SOURCE_INSTALL = "Install the addon %s to use this source. You can find it on CurseForge."
L.MOVE_UP = "Up"
L.MOVE_DOWN = "Down"
