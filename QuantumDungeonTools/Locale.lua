---@diagnostic disable: undefined-global
-- Locale.lua -- i18n. enUS is the base/fallback; other locales override it.
-- User-visible text only: internal lookup keys are NEVER localized.
local _, ns = ...

local L = {}
ns.L = L

-- enUS (base)
L.MSG_LOADED   = "%s v%s loaded. Type /qdt for options."
L.MSG_ON       = "on"
L.MSG_OFF      = "off"
L.HELP_USAGE   = "usage: /qdt [help | it | it compact | it demo | it alert | new | history | auto | info | check f1|f2]"
L.HELP_LINES   = {
  "/qdt -- open the main window",
  "/qdt it -- show/hide the Instance Tracker widget",
  "/qdt it compact -- one-line widget, bosses on hover (on/off)",
  "/qdt it demo <live | done | first | compact | off> -- preview a state of the widget",
  "/qdt it mark <marker> -- raid marker of the right click on a boss (default: skull)",
  "/qdt it alert <toast | cap | near> -- preview the end-of-run toast or the instance alerts",
  "/qdt new -- forget the current run and start a new one",
  "/qdt history -- opens the run history",
  "/qdt auto -- open the window automatically inside dungeons (on/off)",
  "/qdt minimap -- show/hide the minimap icon",
  "/qdt lens -- Minimap Lens on/off (dev, M2)",
  "/qdt loot -- the Loot page (settings and preview)",
  "/qdt info -- version",
  "/qdt check f1 [label | off] -- Forever probes snapshot (dev)",
  "/qdt check f2 -- widget and Craft self-test (dev)",
  "/qdt check m3 [off] -- Loot probes: records the next rolls (dev)",
  "/qdt loot demo [one | many | off] -- Loot: example of the vote panels (dev, M3)",
}

-- Instance Tracker
L.IT_TITLE          = "Instance Tracker"
L.IT_NO_RUN         = "No active run."
L.IT_STATS          = "Bosses %d/%s  |  %s  |  XP +%s"
L.IT_NEW_RUN        = "new run started."
L.IT_RUN_CLOSED     = "run closed (you are not in a dungeon)."
L.IT_AUTO           = "auto show: %s"
-- Wings that share one instance (docs/28): "<dungeon>: <wing>"
L.IT_WING_NAME      = "%s: %s"
L.IT_WINGS          = {
  ScarletMonasteryGraveyard = "Graveyard", ScarletMonasteryLibrary = "Library",
  ScarletMonasteryArmory = "Armory", ScarletMonasteryCathedral = "Cathedral",
}

-- Instance Tracker widget (plan M1 F2)
L.IT_BOSSES         = "Bosses %s"
L.IT_VS_PB          = "vs. record %s"
L.IT_FIRST_TAG      = "FIRST TIME"
L.IT_RARE           = "RARE"
L.IT_OPTIONAL       = "OPTIONAL"
L.IT_QUEST          = "QUEST"
L.IT_MARK           = "right click on a boss puts %s on it."
L.IT_MARK_USAGE     = "usage: /qdt it mark <1-8 | star | circle | diamond | triangle | moon | square | cross | skull>"
L.IT_FIRST_HINT     = "this run will set your record"
L.IT_NEW_RECORD     = "NEW RECORD %s"
L.IT_DEATH          = "%d death"
L.IT_DEATHS         = "%d deaths"
L.IT_XP_RUN         = "%s XP this run"
L.IT_XP_GAINED_LV   = " · %d level"
L.IT_XP_GAINED_LVS  = " · %d levels"
L.IT_XP_LEVEL       = "Lv %d · %d%%"
L.IT_XP_RESTED      = " · rested %d%%"
L.IT_XP_SHORT       = "%s XP"
L.IT_RECORD         = "Record"
L.IT_AGE_TODAY      = "today"
L.IT_AGE_DAY        = "%d day ago"
L.IT_AGE_DAYS       = "%d days ago"
L.IT_WAITING        = "reading the boss list..."
L.IT_HINT           = "Drag to move. Right-click: hide until the next zone change."
L.IT_COMPACT        = "compact mode: %s"
L.IT_DEMO           = "demo '%s' shown. '/qdt it demo off' goes back to the real run."
L.IT_DEMO_OFF       = "demo off."
L.IT_DEMO_USAGE     = "demo states: %s, off"
L.IT_NO_CRAFT       = "the Craft library did not load: the widget is disabled."
-- Hover detail (F4b)
L.IT_D_PACE         = "PACE"
L.IT_D_XP_HOUR      = "XP / hour"
L.IT_D_GOLD_HOUR    = "Gold / hour"
L.IT_D_TO_LEVEL     = "To level %d"
L.IT_D_RUN          = "~%d run"
L.IT_D_RUNS         = "~%d runs"
L.IT_D_TRASH        = "Trash"
L.IT_D_TRASH_PCT    = "%d/%d · %d %%"
L.IT_D_TRASH_ONE    = "%d mob"
L.IT_D_TRASH_N      = "%d mobs"
L.IT_D_AWAY         = "Outside the dungeon"
L.IT_D_REP          = "REPUTATION"
L.IT_D_RECORDS      = "RECORDS"
L.IT_D_PERSONAL     = "Personal"
L.IT_D_GROUP        = "With this group (%d)"
L.IT_D_INSTANCES    = "INSTANCES IN THE LAST HOUR · %d/%d"
L.IT_D_NEXT_SLOT    = "Next slot"
L.IT_D_THEN_SLOT    = "Then"
L.IT_D_IN           = "in %s"
L.IT_D_EMPTY        = "Nothing to show yet."
-- Alerts (plan M1 F5, artboard Avisos)
L.IT_A_CAP_TITLE    = "Instance limit: %d/%d"
L.IT_A_CAP_BODY     = "You cannot enter a new dungeon for %s."
L.IT_A_CAP_BODY_NOW = "You cannot enter a new dungeon right now."
L.IT_A_CAP_NOTE     = "Going back to your current copy is still allowed."
L.IT_A_NEAR         = "Instances %d/%d in the last hour · next slot in %s"
L.IT_A_DONE         = "Run complete"
L.IT_A_RECORD       = "NEW RECORD"
L.IT_A_VS_RECORD    = "vs record"
L.IT_A_DEATHS       = "Deaths"
L.IT_A_XP           = "XP"
L.IT_A_GOLD         = "Gold"
L.IT_A_REP          = "Rep."
L.IT_A_SHARE        = "Share with group"
L.IT_A_HISTORY      = "History"
L.IT_A_NO_GROUP     = "not in a group: nothing sent."
L.IT_A_SEND_FAIL    = "the game did not let the line through."
L.IT_A_W_RECORD     = "new record"
L.IT_A_W_DEATH1     = "1 death"
L.IT_A_W_DEATHN     = "%d deaths"
L.IT_A_USAGE        = "alert previews: toast, cap, near"
L.CHECK_F2_SAVED    = "check f2: %d/%d ok (%s). Saved to QuantumDungeonToolsDB._checkF2."
L.CHECK_F2_FAIL     = "  FAIL %s: %s"

-- /qdt check f1 (dev probes, plan M1 F1)
L.CHECK_F1_SAVED  = "check f1: snapshot %d saved (%s)."
L.CHECK_F1_LOCK   = "lockout: %s/%s killed, %d encounter rows"
L.CHECK_F1_TARGET = "target zoneUID: %s"
L.CHECK_F1_STATIC = "globals %d/%d present, events %d/%d valid"
L.CHECK_F1_ARMED  = "passive log ON (survives /reload). '/qdt check f1 off' clears it."
L.CHECK_F1_OFF    = "check f1: data cleared, passive log OFF."

-- /qdt check m2 (dev probes, plan M2 F1)
L.CHECK_M3_ARMED = "check m3: %d/%d loot APIs present. Recording the next rolls (survives /reload)."
L.CHECK_M3_OFF   = "check m3: recording OFF, data cleared."
-- Loot (plan M3 F2): vote panels under the game's roll window.
L.LOOT_VOTES      = "Votes"
L.LOOT_NEED_N     = "%d Need"
L.LOOT_YOU        = "You"
L.LOOT_MAIN       = "Main"
L.LOOT_OFF        = "Off"
L.LOOT_EXAMPLE    = "example"
L.LOOT_DEMO       = "loot example: %s ('/qdt loot demo off' to stop)."
L.LOOT_DEMO_OFF   = "loot example stopped."
L.LOOT_DEMO_USAGE = "usage: /qdt loot demo [one | many | off]"
L.LOOT_PAD_NOTICE = "Loot: with the gamepad UI the game has no roll windows to hang the vote list"
  .. " from, so it is not shown."
-- Module page (plan M3 F5, artboard AppBotinPreview)
L.LOOT_P_KICKER   = "Loot / Summary"
L.LOOT_P_SUB      = "Who voted what, their rolls and who takes it, under the game's roll window."
L.LOOT_P_TRY      = "Try an example"
L.LOOT_P_STOP     = "Stop the example"
L.LOOT_P_LAST     = "See the last result"
L.LOOT_P_WINDOW   = "ROLL WINDOW"
L.LOOT_P_LOOK     = "What it shows and for how long"
L.LOOT_P_PRICE    = "PRICE"
L.LOOT_P_RESET    = "Reset the module ›"
L.LOOT_P_AFTER_SUM  = { stay = "stays after voting", line = "only the line after voting", hide = "gone after voting" }
L.LOOT_P_RESULT_SUM = "result %d s"
L.LOOT_P_EXTRAS_SUM = { both = "with spec and BOE", spec = "with spec", boe = "with BOE", none = "no spec, no BOE" }
L.LOOT_SET = {   -- { label, hint } per setting
  afterVote   = { "After voting", "The game closes its window" },
  linger      = { "Show the result", "Then it fades out" },
  list        = { "Vote list", "With several items at once" },
  spec        = { "Main / off spec", "Next to each Need" },
  boe         = { "BOE tag", "If it binds when equipped" },
  dungeonOnly = { "Only in a dungeon group", "Elsewhere, the game's window alone" },
}
L.LOOT_OPT = {
  afterVote = { stay = "Stays in place", line = "Only the line", hide = "Disappears" },
  linger = { [5] = "5 seconds", [10] = "10 seconds", [20] = "20 seconds", [30] = "30 seconds" },
  list = { hover = "Opens on hover", always = "Always open" },
}
L.LOOT_PRICE = {
  vendor  = { "Vendor", "What a merchant pays you. Always available." },
  auction = { "Auction", "Last price from your auction addon, with its age." },
  none    = { "Don't show", "No price on the card." },
}
L.LOOT_P_AUCTION_FOUND = "Auction: read from %s (detected). TSM, Auctioneer or AuctionMaster work"
  .. " too. With none, the vendor price is shown."
L.LOOT_P_AUCTION_NONE  = "Auction: no auction addon detected (Auctionator, TSM, Auctioneer or"
  .. " AuctionMaster), so the vendor price is shown."
L.LOOT_PV_TITLE   = "Preview"
L.LOOT_PV_GAME    = "game window"
L.LOOT_PV_HINT    = "The real panel with a made-up group. It changes as you touch the settings above."
L.LOOT_PV_TAB     = { vote = "Not voted", voted = "You voted", many = "Several", done = "Delivered" }
L.LOOT_PV_CAPTION = {
  vote = "Under the game's window while you choose.",
  many = { hover = "Several at once: hover one to open it.", always = "Several at once: all open." },
}
L.CHECK_M2_TOUR       = "check m2: tour started (~36 s). Watch the minimap, do not touch it."
L.CHECK_M2_TOUR_DONE  = "check m2: tour done. Restore diffs: size %d, scale %d. Errors: %d."
L.CHECK_M2_AB_A       = "SetSize only"
L.CHECK_M2_AB_B       = "SetSize + one zoom step"
L.CHECK_M2_AB_C       = "SetSize + zoom nudge"
L.CHECK_M2_AB_D       = "SetScale"
L.CHECK_M2_AB_DONE    = "check m2 ab: done. Which variant flickered or kept the old terrain?"
L.CHECK_M2_ON         = "check m2: lens ON (survives /reload). '/qdt check m2 off' restores it."
L.CHECK_M2_OFF        = "check m2: lens OFF, %d fields differ from before."
L.CHECK_M2_NOT_ON     = "check m2: the lens is not on ('/qdt check m2 on')."
L.CHECK_M2_COMBAT     = "check m2: armed, the lens opens and closes in your next combat."
L.CHECK_M2_COMBAT_DONE = "check m2 combat: apply %s, restore %s, errors %d."
L.CHECK_M2_RESET      = "check m2: data cleared."
L.CHECK_M2_BUSY       = "check m2: a step is still running (or the lens is on)."
L.CHECK_M2_FAIL       = "check m2: could not apply the lens (see the dump)."
L.CHECK_M2_USAGE      = "check m2 [ab | on | off | alpha | combat | reset]"

-- Minimap Lens (plan M2 F2)
L.LENS_FAIL           = "Minimap Lens: could not change the minimap (%s)."
-- Coexistence toast (plan M2 F3, artboard LensAviso A)
L.LENS_SOFT_TITLE     = "Minimap Lens in soft mode"
L.LENS_PINNED_TITLE   = "Minimap Lens grows in place"
L.LENS_SOFT_BODY      = "%s keeps putting the minimap back. The lens stays on,"
  .. " but stops correcting it so they do not fight."
L.LENS_PINNED_EUI     = "The minimap is pinned in EllesmereUI, so the lens grows in place."
  .. " Unpin it in EllesmereUI's unlock mode to move the lens."
L.LENS_PINNED         = "%s holds the minimap in place, so the lens grows there."
L.LENS_OTHER_UI       = "Another addon"
L.LENS_GOT_IT         = "Got it"
L.LENS_NOTICE_USAGE   = "lens notice <soft | pinned>"
-- Triggers (plan M2 F4, artboard LensReposo)
L.LENS_BINDING        = "Minimap Lens"
L.LENS_TIP_CLICK      = "Click"
L.LENS_TIP_ON         = "enlarge the minimap"
L.LENS_TIP_OFF        = "put the minimap back"
L.LENS_TIP_KEY        = "Key"
L.LENS_TIP_NO_KEY     = "not set"
L.LENS_TIP_HINT       = "Set it in Options > Keybindings > AddOns > Minimap Lens."
-- Module page + mover (plan M2 F5, artboards AppLens / LensMover)
L.LENS_MODULE_OFF     = "Minimap Lens is off. Turn it on in /qdt > Minimap Lens."
L.LENS_SETTINGS       = "Lens settings"
L.LENS_MOVER_SUB      = "Drag to place it · %d%%"
L.LENS_MOVER_RESET    = "Reset position"
L.LENS_MOVER_DONE     = "Done"
L.LENS_P_KICKER       = "Minimap Lens / Summary"
L.LENS_P_SUB          = "The big minimap when you ask for it: key, magnifier by the minimap or /qdt lens."
  .. " Leaving the dungeon puts it back."
L.LENS_P_MOVE         = "Move the lens"
L.LENS_P_TRY          = "Try the lens"
L.LENS_P_CLOSE        = "Close the lens"
L.LENS_P_LENS         = "LENS"
L.LENS_P_LOOK         = "How it looks"
L.LENS_P_SQUARE       = "square"
L.LENS_P_OPACITY_N    = "opacity %d%%"
L.LENS_P_GATHER_OFF   = "herbs and ores hidden"
L.LENS_P_GATHER_KEEP  = "tracking untouched"
L.LENS_P_RESET        = "Reset the lens ›"
L.LENS_SET = {   -- { label, hint } per lens setting
  size          = { "Size", "Vs. the normal minimap" },
  opacity       = { "Opacity", "Under 100%, caves may show blank: reopen the lens" },
  hideGathering = { "Hide herbs and ores", "Only while it is on; restored afterwards" },
  locked        = { "Lock position", "The lens cannot be dragged" },
  corner        = { "Magnifier corner", "Where the button sits on the minimap" },
  hoverOnly     = { "Magnifier only on hover",
    "Shows only when the mouse is over the minimap, lens open or not" },
}
L.LENS_CORNER = { BL = "Bottom left", BR = "Bottom right", TL = "Top left", TR = "Top right" }
L.LENS_P_SHORTCUT     = "SHORTCUT"
L.LENS_P_TOGGLE       = "Toggle the lens"
L.LENS_P_NO_KEY       = "NOT SET"
L.LENS_P_KEYS_PATH    = "Options › Keybindings › AddOns › Minimap Lens"
L.LENS_P_OPEN_KEYS    = "Open Keybindings"
L.LENS_P_COEXIST      = "COEXISTENCE"
L.LENS_P_SOFT         = "SOFT MODE"
L.LENS_P_NORMAL       = "BLIZZARD"
L.LENS_P_DETECTED     = "%s minimap detected"
L.LENS_P_BLIZZARD     = "Blizzard's minimap"
L.LENS_P_HELP_NONE    = "Nobody else moves the minimap: the lens changes it and puts it back as it was."
L.LENS_P_HELP_EUI     = "EllesmereUI resets the minimap: the lens re-applies after it and warns you once if it insists."
L.LENS_P_HELP_ELVUI   = "With ElvUI's «Reset Zoom» on, ElvUI puts the zoom back after a few seconds, lens on too."
L.LENS_P_HELP_OTHER   = "Another addon shapes the minimap: the lens re-applies after it and warns you"
  .. " once if it insists."

-- Main window (plan M1 F6b)
L.MW_HOME          = "Home"
L.MW_HOME_SUB      = "What is going on in your dungeon, and every module one click away."
L.MW_DUNGEONS      = "DUNGEONS"
L.MW_LENS          = "Minimap Lens"
L.MW_LENS_DESC     = "Big minimap inside the dungeon"
L.MW_LOOT          = "Loot"
L.MW_LOOT_DESC     = "Who voted what on each item, under the game's roll window"
L.MW_SOON          = "SOON"
L.MW_SOON_TIP      = "Coming soon"
L.MW_SOON_TITLE    = "Coming soon"
L.MW_SOON_DESC     = "This page arrives in a future version."
L.MW_GENERAL       = "General settings"
L.MW_GENERAL_SUB   = "What applies to the whole addon, not to one module."
L.MW_G_MINIMAP     = "MINIMAP"
L.MW_G_ICON        = "Minimap icon"
L.MW_G_ICON_HINT   = "Click: Home · Shift+click: History · drag it along the minimap edge"
L.MM_HISTORY       = "Run history"
L.MM_HIDE          = "Hide the icon"
L.MM_TOGGLED       = "Minimap icon: %s (/qdt minimap)."
L.MM_TIP_LINES     = { { "Click", "open the window" }, { "Shift+click", "run history" },
  { "Right click", "menu" }, { "Drag", "move the icon" } }
L.MW_NEWS          = "What's new"
L.MW_NEWS_SUB      = "What changed in each version."
L.MW_NEWS_DEV      = "In development"
L.MW_NEWS_UNREL    = "NOT RELEASED"
L.MW_NEWS_MORE     = "Showing the %d latest versions."
L.MW_NEWS_CHANGES  = "%d changes"
L.MW_NEWS_ONE      = "1 change"
L.MW_NEWS_EMPTY    = "Nothing to show yet."
L.MW_RELOAD        = "Reload UI"
L.MW_CLOSE         = "Close"
L.MW_NOW           = "NOW"
L.MW_OPEN          = "OPEN"
L.MW_MODULES       = "MODULES"
L.MW_HOUR          = "Instances last hour"
L.MW_NOW_RECORD    = "record %s"
L.MW_VS_RECORD     = "%s vs record"
L.MW_NO_RUN_HINT   = "The run starts when you enter a dungeon."
L.MW_OPEN_HISTORY  = "Run history"
L.MW_OPEN_HISTORY_SUB = "100 runs of the account, with filters"
L.MW_OPEN_WIDGET   = "Instance Tracker widget"
L.MW_OPEN_WIDGET_SUB = "Shows on its own inside a dungeon"
L.MW_OPEN_ALERTS   = "Alert preview"
L.MW_OPEN_ALERTS_SUB = "10/10 alert, 8/10 strip and toast"
L.MW_OPEN_MOVE     = "Move frames"
L.MW_OPEN_MOVE_SUB = "Unlocks the widget and the alerts"
L.MW_BTN_OPEN      = "Open"
L.MW_BTN_SHOW      = "Show"
L.MW_BTN_TRY       = "Try"
L.MW_BTN_MOVE      = "Move"
L.MW_CONFIGURE     = "Configure ›"
L.MW_IT_DESC       = "Run time, records, gold and XP, instances per hour"
-- Instance Tracker page of the main window (F6c, artboard «Instance Tracker · Resumen»)
L.IT_MODULE_OFF    = "Instance Tracker is off: turn it on in /qdt and reload the UI."
L.IT_P_SUMMARY     = "Summary"
L.IT_P_HISTORY     = "History"
L.IT_P_KICKER      = "Instance Tracker / %s"
L.IT_P_SUB         = "Run time against your record, bosses, gold and XP, and the 10 instances per hour limit."
L.IT_P_MODULE      = "MODULE"
L.IT_P_WIDGET      = "WIDGET"
L.IT_P_RUN         = "RUN"
L.IT_P_TOGGLE      = "Turn Instance Tracker on or off"
L.IT_P_RELOAD_HINT = "Applies when you reload the UI"
L.IT_P_WHAT        = "What it shows"
L.IT_P_STATES      = { live = "In progress", done = "Completed", first = "First time" }
L.IT_P_PREVIEW     = "Preview · sample data"
L.IT_P_PREVIEW_CMP = "Preview · sample data · the boss list shows on mouseover"
L.IT_P_LINES       = "%d of %d lines"
L.IT_P_FULL        = "full"
L.IT_P_COMPACT     = "compact"
L.IT_P_AUTO        = "opens on entering"
L.IT_P_MANUAL      = "opens by hand"
L.IT_P_CHANGED1    = "1 setting changed from its default"
L.IT_P_CHANGEDN    = "%d settings changed from their default"
L.IT_P_DEFAULTS    = "Every setting on its default"
L.IT_P_RESET       = "Reset the widget ›"
L.IT_P_CURRENT     = "Current run"
L.IT_P_NO_RUN      = "No run: it starts when you enter a dungeon"
L.IT_P_RESET_RUN   = "Reset the run"
L.IT_P_CONFIRM     = "Sure? Click again"
L.IT_P_HIST_LINE   = "%d of %d runs saved · record in %d dungeons"
L.IT_P_SEE_HISTORY = "See history ›"
L.IT_H_DUNGEON     = "Dungeon"
L.IT_H_DIFFICULTY  = "Difficulty"
L.IT_H_CHAR        = "Character"
L.IT_H_ALL_F       = "All"
L.IT_H_ALL_M       = "All"
L.IT_H_HOUR        = "Instances last hour"
L.IT_H_COLS        = { hour = "Time", dungeon = "Dungeon", time = "Duration", delta = "vs. record",
                       group = "Group", char = "Character" }
L.IT_H_RECORD      = "record"
L.IT_H_UNFINISHED  = "unfinished"
L.IT_H_BEST        = "record %s"
L.IT_H_SOLO        = "Solo"
L.IT_H_PARTY       = "+%d"
L.IT_H_SHOW_OPEN   = "Show unfinished"
L.IT_H_DONE1       = "1 completed run"
L.IT_H_DONE        = "%d completed runs"
L.IT_H_HIDDEN1     = "1 unfinished hidden"
L.IT_H_HIDDEN      = "%d unfinished hidden"
L.IT_H_OPEN1       = "1 unfinished"
L.IT_H_OPEN        = "%d unfinished"
L.IT_H_HINT        = "Click a run to see its detail · the last %d are kept"
L.IT_H_PREV        = "Previous"
L.IT_H_NEXT        = "Next"
L.IT_H_POS         = "%d of %d"
L.IT_H_T_GROUP     = "GROUP"
L.IT_H_T_RESULT    = "RESULT"
L.IT_H_T_BOSSES    = "BOSSES"
L.IT_H_T_XP        = "XP"
L.IT_H_T_GOLD      = "Gold"
L.IT_H_T_LEVEL     = "level %d"
L.IT_H_T_LEVELS1   = "+1 level"
L.IT_H_T_LEVELS    = "+%d levels"
L.IT_H_T_YOU       = "you"
L.IT_H_EMPTY       = "No runs yet: one is saved when you finish a dungeon or leave it with a boss down."
L.IT_H_NO_MATCH    = "No run matches these filters."
L.IT_H_TODAY       = "Today"
L.IT_H_YESTERDAY   = "Yesterday"
L.IT_H_MONTHS      = { "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec" }
L.IT_H_DAYS        = { "sun", "mon", "tue", "wed", "thu", "fri", "sat" }   -- os.date wday order
L.IT_SET = {   -- { label, hint } per Settings.WIDGET key
  autoShow    = { "Show when entering a dungeon", "Hides on its own outside" },
  compact     = { "Compact mode", "One line; the list shows on hover" },
  showBosses  = { "Boss list", "Bosses and rares with time and delta" },
  showTimeBar = { "Time bar", "Against the record, with splits" },
  showXPBar   = { "XP bar", "Only if you are not max level" },
  showTotals  = { "Totals row", "Gold and reputation of the run" },
  pingMarker  = { "Marker on right click", "On a live boss of the list" },
  locked      = { "Lock position", "The widget cannot be dragged" },
}
L.IT_MARKER_NAMES  = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }

local locale = GetLocale()
-- Supported: enUS (default) and Latin American Spanish (esMX, owner 2026-11-12). esES gets the
-- same Latin American text rather than falling back to English.
if locale == "esES" or locale == "esMX" then
  L.MSG_LOADED   = "%s v%s cargado. Escribe /qdt para opciones."
  L.MSG_ON       = "activado"
  L.MSG_OFF      = "desactivado"
  L.HELP_USAGE   = "uso: /qdt [help | it | it compact | it demo | it alert | new | history | auto | info | check f1|f2]"
  L.HELP_LINES   = {
    "/qdt -- abrir la ventana principal",
    "/qdt it -- mostrar/ocultar el widget del Instance Tracker",
    "/qdt it compact -- widget en una línea, jefes al pasar el mouse (sí/no)",
    "/qdt it demo <live | done | first | compact | off> -- ver un estado del widget",
    "/qdt it mark <marca> -- marca del clic derecho en un jefe (por defecto: calavera)",
    "/qdt it alert <toast | cap | near> -- ver el toast de fin de run o los avisos de instancias",
    "/qdt new -- olvidar la run actual y empezar otra",
    "/qdt history -- abre el historial de runs",
    "/qdt auto -- abrir la ventana sola al entrar en mazmorras (sí/no)",
    "/qdt minimap -- mostrar/ocultar el icono del minimapa",
    "/qdt lens -- Minimap Lens encendida/apagada (dev, M2)",
    "/qdt loot -- la página de Botín (ajustes y vista previa)",
    "/qdt info -- versión",
    "/qdt check f1 [etiqueta | off] -- foto de las sondas de Forever (dev)",
    "/qdt check f2 -- autoprueba del widget y de Craft (dev)",
  }

  L.IT_TITLE          = "Instance Tracker"
  L.IT_NO_RUN         = "Sin run activa."
  L.IT_STATS          = "Jefes %d/%s  |  %s  |  XP +%s"
  L.IT_NEW_RUN        = "nueva run iniciada."
  L.IT_RUN_CLOSED     = "run cerrada (no estás en una mazmorra)."
  L.IT_AUTO           = "mostrar automáticamente: %s"
  L.IT_WINGS          = {
    ScarletMonasteryGraveyard = "Cementerio", ScarletMonasteryLibrary = "Biblioteca",
    ScarletMonasteryArmory = "Armería", ScarletMonasteryCathedral = "Catedral",
  }

  L.IT_BOSSES         = "Jefes %s"
  L.IT_VS_PB          = "vs. récord %s"
  L.IT_FIRST_TAG      = "PRIMERA VEZ"
  L.IT_RARE           = "RARO"
  L.IT_OPTIONAL       = "OPCIONAL"
  L.IT_QUEST          = "QUEST"
  L.IT_MARK           = "clic derecho en un jefe le pone %s."
  L.IT_MARK_USAGE     = "uso: /qdt it mark <1-8 | estrella | circulo | diamante | triangulo | luna | cuadrado"
    .. " | cruz | calavera>"
  L.IT_FIRST_HINT     = "esta run fijará tu récord"
  L.IT_NEW_RECORD     = "NUEVO RÉCORD %s"
  L.IT_DEATH          = "%d muerte"
  L.IT_DEATHS         = "%d muertes"
  L.IT_XP_RUN         = "%s XP en la run"
  L.IT_XP_GAINED_LV   = " · %d nivel"
  L.IT_XP_GAINED_LVS  = " · %d niveles"
  L.IT_XP_LEVEL       = "Nv %d · %d%%"
  L.IT_XP_RESTED      = " · descanso %d%%"
  L.IT_XP_SHORT       = "%s XP"
  L.IT_RECORD         = "Récord"
  L.IT_AGE_TODAY      = "hoy"
  L.IT_AGE_DAY        = "hace %d día"
  L.IT_AGE_DAYS       = "hace %d días"
  L.IT_WAITING        = "leyendo la lista de jefes..."
  L.IT_HINT           = "Arrastra para moverlo. Clic derecho: ocultar hasta el próximo cambio de zona."
  L.IT_COMPACT        = "modo compacto: %s"
  L.IT_DEMO           = "demo '%s' en pantalla. '/qdt it demo off' vuelve a la run real."
  L.IT_DEMO_OFF       = "demo desactivada."
  L.IT_DEMO_USAGE     = "estados de la demo: %s, off"
  L.IT_NO_CRAFT       = "la librería Craft no cargó: el widget está desactivado."
  L.IT_D_PACE         = "RITMO"
  L.IT_D_XP_HOUR      = "XP / hora"
  L.IT_D_GOLD_HOUR    = "Oro / hora"
  L.IT_D_TO_LEVEL     = "Para nivel %d"
  L.IT_D_RUN          = "~%d run"
  L.IT_D_RUNS         = "~%d runs"
  L.IT_D_TRASH        = "Trash"
  L.IT_D_TRASH_PCT    = "%d/%d · %d %%"
  L.IT_D_TRASH_ONE    = "%d bicho"
  L.IT_D_TRASH_N      = "%d bichos"
  L.IT_D_AWAY         = "Fuera de la mazmorra"
  L.IT_D_REP          = "REPUTACIÓN"
  L.IT_D_RECORDS      = "RÉCORDS"
  L.IT_D_PERSONAL     = "Personal"
  L.IT_D_GROUP        = "Con este grupo (%d)"
  L.IT_D_INSTANCES    = "INSTANCIAS EN LA ÚLTIMA HORA · %d/%d"
  L.IT_D_NEXT_SLOT    = "Siguiente hueco"
  L.IT_D_THEN_SLOT    = "Después"
  L.IT_D_IN           = "en %s"
  L.IT_D_EMPTY        = "Todavía no hay nada que mostrar."
  L.IT_A_CAP_TITLE    = "Límite de instancias: %d/%d"
  L.IT_A_CAP_BODY     = "No podrás entrar en una mazmorra nueva hasta dentro de %s."
  L.IT_A_CAP_BODY_NOW = "Ahora mismo no puedes entrar en una mazmorra nueva."
  L.IT_A_CAP_NOTE     = "Volver a tu copia actual sigue permitido."
  L.IT_A_NEAR         = "Instancias %d/%d en la última hora · siguiente hueco en %s"
  L.IT_A_DONE         = "Run completada"
  L.IT_A_RECORD       = "NUEVO RÉCORD"
  L.IT_A_VS_RECORD    = "vs récord"
  L.IT_A_DEATHS       = "Muertes"
  L.IT_A_XP           = "XP"
  L.IT_A_GOLD         = "Oro"
  L.IT_A_REP          = "Rep."
  L.IT_A_SHARE        = "Compartir en grupo"
  L.IT_A_HISTORY      = "Historial"
  L.IT_A_NO_GROUP     = "no estás en grupo: no se envió nada."
  L.IT_A_SEND_FAIL    = "el juego no dejó pasar la línea."
  L.IT_A_W_RECORD     = "nuevo récord"
  L.IT_A_W_DEATH1     = "1 muerte"
  L.IT_A_W_DEATHN     = "%d muertes"
  L.IT_A_USAGE        = "vistas de los avisos: toast, cap, near"
  L.CHECK_F2_SAVED    = "check f2: %d/%d ok (%s). Guardado en QuantumDungeonToolsDB._checkF2."
  L.CHECK_F2_FAIL     = "  FALLA %s: %s"
  L.CHECK_M2_TOUR       = "check m2: ronda en marcha (~36 s). Mira el minimapa sin tocarlo."
  L.CHECK_M2_TOUR_DONE  = "check m2: ronda terminada. Diferencias al restaurar: tamaño %d, escala %d. Errores: %d."
  L.CHECK_M2_AB_A       = "solo SetSize"
  L.CHECK_M2_AB_B       = "SetSize + un paso de zoom"
  L.CHECK_M2_AB_C       = "SetSize + empujón de zoom"
  L.CHECK_M2_AB_D       = "SetScale"
  L.CHECK_M2_AB_DONE    = "check m2 ab: listo. ¿Qué variante parpadeó o dejó el terreno viejo?"
  L.CHECK_M2_ON         = "check m2: lente ENCENDIDA (sobrevive al /reload). '/qdt check m2 off' la restaura."
  L.CHECK_M2_OFF        = "check m2: lente APAGADA, %d campos distintos de antes."
  L.CHECK_M2_NOT_ON     = "check m2: la lente no está encendida ('/qdt check m2 on')."
  L.CHECK_M2_COMBAT     = "check m2: armado, la lente se abre y se cierra en tu próximo combate."
  L.CHECK_M2_COMBAT_DONE = "check m2 combate: aplicar %s, restaurar %s, errores %d."
  L.CHECK_M2_RESET      = "check m2: datos borrados."
  L.CHECK_M2_BUSY       = "check m2: hay un paso en marcha (o la lente está encendida)."
  L.CHECK_M2_FAIL       = "check m2: no se pudo aplicar la lente (ver el volcado)."

  L.LENS_FAIL           = "Minimap Lens: no se pudo cambiar el minimapa (%s)."
  L.LENS_SOFT_TITLE     = "Minimap Lens en modo suave"
  L.LENS_PINNED_TITLE   = "Minimap Lens crece en su sitio"
  L.LENS_SOFT_BODY      = "%s ha vuelto a colocar el minimapa. La lente sigue activa,"
    .. " pero deja de corregirlo para no pelear con él."
  L.LENS_PINNED_EUI     = "El minimapa está pegado en EllesmereUI, así que la lente crece en su sitio."
    .. " Despégalo en su modo desbloqueo para poder moverla."
  L.LENS_PINNED         = "%s sujeta el minimapa en su sitio, así que la lente crece ahí."
  L.LENS_OTHER_UI       = "Otro addon"
  L.LENS_GOT_IT         = "Entendido"
  L.LENS_BINDING        = "Minimap Lens"
  L.LENS_TIP_CLICK      = "Clic"
  L.LENS_TIP_ON         = "agrandar el minimapa"
  L.LENS_TIP_OFF        = "devolver el minimapa a su sitio"
  L.LENS_TIP_KEY        = "Atajo"
  L.LENS_TIP_NO_KEY     = "sin asignar"
  L.LENS_TIP_HINT       = "Asígnalo en Opciones › Atajos › AddOns › Minimap Lens."
  L.LENS_MODULE_OFF     = "Minimap Lens está apagada. Actívala en /qdt › Minimap Lens."
  L.LENS_SETTINGS       = "Ajustes de la lente"
  L.LENS_MOVER_SUB      = "Arrastra para colocarla · %d%%"
  L.LENS_MOVER_RESET    = "Restablecer posición"
  L.LENS_MOVER_DONE     = "Hecho"
  L.LENS_P_KICKER       = "Minimap Lens / Resumen"
  L.LENS_P_SUB          = "El minimapa en grande cuando lo pidas: atajo, lupa junto al minimapa o /qdt lens."
    .. " Al salir de la mazmorra vuelve a su sitio."
  L.LENS_P_MOVE         = "Mover la lente"
  L.LENS_P_TRY          = "Probar la lente"
  L.LENS_P_CLOSE        = "Cerrar la lente"
  L.LENS_P_LENS         = "LENTE"
  L.LENS_P_LOOK         = "Cómo se ve"
  L.LENS_P_SQUARE       = "cuadrada"
  L.LENS_P_OPACITY_N    = "opacidad %d%%"
  L.LENS_P_GATHER_OFF   = "hierbas y minas ocultas"
  L.LENS_P_GATHER_KEEP  = "rastreo sin tocar"
  L.LENS_P_RESET        = "Restablecer la lente ›"
  L.LENS_SET = {
    size          = { "Tamaño", "Vs. el minimapa normal" },
    opacity       = { "Opacidad", "Bajo 100 %, en cuevas puede no verse: reábrela" },
    hideGathering = { "Ocultar hierbas y minas", "Solo mientras está activa; luego se restaura" },
    locked        = { "Bloquear posición", "La lente no se arrastra" },
    corner        = { "Esquina de la lupa", "Dónde va el botón en el minimapa" },
    hoverOnly     = { "Lupa solo al pasar el ratón",
      "Aparece solo al pasar por el minimapa, con la lente abierta o cerrada" },
  }
  L.LENS_CORNER = { BL = "Abajo a la izquierda", BR = "Abajo a la derecha", TL = "Arriba a la izquierda",
    TR = "Arriba a la derecha" }
  L.LENS_P_SHORTCUT     = "ATAJO"
  L.LENS_P_TOGGLE       = "Alternar la lente"
  L.LENS_P_NO_KEY       = "SIN ASIGNAR"
  L.LENS_P_KEYS_PATH    = "Opciones › Atajos › AddOns › Minimap Lens"
  L.LENS_P_OPEN_KEYS    = "Abrir Atajos"
  L.LENS_P_COEXIST      = "CONVIVENCIA"
  L.LENS_P_SOFT         = "MODO SUAVE"
  L.LENS_P_NORMAL       = "BLIZZARD"
  L.LENS_P_DETECTED     = "Minimapa de %s detectado"
  L.LENS_P_BLIZZARD     = "Minimapa de Blizzard"
  L.LENS_P_HELP_NONE    = "Nadie más mueve el minimapa: la lente lo cambia y lo devuelve igual."
  L.LENS_P_HELP_EUI     = "EllesmereUI recoloca el minimapa: la lente se reaplica después y te avisa"
    .. " una vez si insiste."
  L.LENS_P_HELP_ELVUI   = "Con «Reiniciar zoom» activado en ElvUI, ElvUI devuelve el zoom a los pocos "
    .. "segundos, también con la lente."
  L.LENS_P_HELP_OTHER   = "Otro addon da forma al minimapa: la lente se reaplica después y te avisa una vez si insiste."

  L.CHECK_F1_SAVED  = "check f1: foto %d guardada (%s)."
  L.CHECK_F1_LOCK   = "lockout: %s/%s muertos, %d filas de jefe"
  L.CHECK_F1_TARGET = "zoneUID del objetivo: %s"
  L.CHECK_F1_STATIC = "globales %d/%d presentes, eventos %d/%d válidos"
  L.CHECK_F1_ARMED  = "registro pasivo ACTIVADO (sobrevive a /reload). '/qdt check f1 off' lo borra."
  L.CHECK_F1_OFF    = "check f1: datos borrados, registro pasivo DESACTIVADO."

  -- Ventana principal (plan M1 F6b)
  L.MW_HOME          = "Inicio"
  L.MW_HOME_SUB      = "Lo que pasa ahora en tu mazmorra, y cada módulo a un clic."
  L.MW_DUNGEONS      = "MAZMORRAS"
  L.MW_LENS          = "Minimap Lens"
  L.MW_LENS_DESC     = "Minimapa grande dentro de la mazmorra"
  L.MW_LOOT          = "Botín"
  L.MW_LOOT_DESC     = "Quién votó qué en cada objeto, bajo la ventana de votar del juego"
  L.MW_SOON          = "PRONTO"
  L.MW_SOON_TIP      = "Pronto"
  L.MW_SOON_TITLE    = "Muy pronto"
  L.MW_SOON_DESC     = "Esta página llega en una próxima versión."
  L.MW_GENERAL       = "Ajustes generales"
  L.MW_GENERAL_SUB   = "Lo que vale para todo el addon, no para un módulo."
  L.MW_G_MINIMAP     = "MINIMAPA"
  L.MW_G_ICON        = "Icono del minimapa"
  L.MW_G_ICON_HINT   = "Clic: Inicio · Mayús+clic: Historial · arrástralo por el borde del minimapa"
  L.MM_HISTORY       = "Historial de runs"
  L.MM_HIDE          = "Ocultar el icono"
  L.MM_TOGGLED       = "Icono del minimapa: %s (/qdt minimap)."
  L.MM_TIP_LINES     = { { "Clic", "abrir la ventana" }, { "Mayús+clic", "Historial de runs" },
    { "Clic derecho", "menú" }, { "Arrastrar", "mover el icono" } }
  L.MW_NEWS          = "Novedades"
  L.MW_NEWS_SUB      = "Qué cambió en cada versión."
  L.MW_NEWS_DEV      = "En desarrollo"
  L.MW_NEWS_UNREL    = "SIN PUBLICAR"
  L.MW_NEWS_MORE     = "Se muestran las %d últimas versiones."
  L.MW_NEWS_CHANGES  = "%d cambios"
  L.MW_NEWS_ONE      = "1 cambio"
  L.MW_NEWS_EMPTY    = "Aún no hay novedades."
  L.MW_RELOAD        = "Recargar UI"
  L.MW_CLOSE         = "Cerrar"
  L.MW_NOW           = "AHORA"
  L.MW_OPEN          = "ABRIR"
  L.MW_MODULES       = "MÓDULOS"
  L.MW_HOUR          = "Instancias última hora"
  L.MW_NOW_RECORD    = "récord %s"
  L.MW_VS_RECORD     = "%s vs récord"
  L.MW_NO_RUN_HINT   = "La run empieza al entrar en una mazmorra."
  L.MW_OPEN_HISTORY  = "Historial de runs"
  L.MW_OPEN_HISTORY_SUB = "100 runs de la cuenta, con filtros"
  L.MW_OPEN_WIDGET   = "Widget del Instance Tracker"
  L.MW_OPEN_WIDGET_SUB = "Se ve solo dentro de una mazmorra"
  L.MW_OPEN_ALERTS   = "Vista previa de avisos"
  L.MW_OPEN_ALERTS_SUB = "Aviso 10/10, franja 8/10 y toast"
  L.MW_OPEN_MOVE     = "Mover marcos"
  L.MW_OPEN_MOVE_SUB = "Desbloquea el widget y los avisos"
  L.MW_BTN_OPEN      = "Abrir"
  L.MW_BTN_SHOW      = "Mostrar"
  L.MW_BTN_TRY       = "Probar"
  L.MW_BTN_MOVE      = "Mover"
  L.MW_CONFIGURE     = "Configurar ›"
  L.MW_IT_DESC       = "Tiempo de run, récords, oro y XP, instancias por hora"
  L.IT_MODULE_OFF    = "Instance Tracker está apagado: enciéndelo en /qdt y recarga la UI."
  L.IT_P_SUMMARY     = "Resumen"
  L.IT_P_HISTORY     = "Historial"
  L.IT_P_SUB         = "Tiempo de run frente a tu récord, jefes, oro y XP, y el límite de 10 instancias por hora."
  L.IT_P_MODULE      = "MÓDULO"
  L.IT_P_WIDGET      = "WIDGET"
  L.IT_P_RUN         = "RUN"
  L.IT_P_TOGGLE      = "Activar o apagar Instance Tracker"
  L.IT_P_RELOAD_HINT = "Se aplica al recargar la UI"
  L.IT_P_WHAT        = "Qué enseña"
  L.IT_P_STATES      = { live = "En curso", done = "Completada", first = "Primera vez" }
  L.IT_P_PREVIEW     = "Vista previa · datos de ejemplo"
  L.IT_P_PREVIEW_CMP = "Vista previa · datos de ejemplo · la lista de jefes sale al pasar el ratón"
  L.IT_P_LINES       = "%d de %d líneas"
  L.IT_P_FULL        = "completo"
  L.IT_P_COMPACT     = "compacto"
  L.IT_P_AUTO        = "se abre al entrar"
  L.IT_P_MANUAL      = "se abre a mano"
  L.IT_P_CHANGED1    = "1 ajuste cambiado de su valor por defecto"
  L.IT_P_CHANGEDN    = "%d ajustes cambiados de su valor por defecto"
  L.IT_P_DEFAULTS    = "Todos los ajustes con su valor por defecto"
  L.IT_P_RESET       = "Restablecer el widget ›"
  L.IT_P_CURRENT     = "Run actual"
  L.IT_P_NO_RUN      = "Sin run: empieza al entrar en una mazmorra"
  L.IT_P_RESET_RUN   = "Reiniciar la run"
  L.IT_P_CONFIRM     = "¿Seguro? Otro clic"
  L.IT_P_HIST_LINE   = "%d de %d runs guardadas · récord en %d mazmorras"
  L.IT_P_SEE_HISTORY = "Ver historial ›"
  L.IT_H_DUNGEON     = "Mazmorra"
  L.IT_H_DIFFICULTY  = "Dificultad"
  L.IT_H_CHAR        = "Personaje"
  L.IT_H_ALL_F       = "Todas"
  L.IT_H_ALL_M       = "Todos"
  L.IT_H_HOUR        = "Instancias última hora"
  L.IT_H_COLS        = { hour = "Hora", dungeon = "Mazmorra", time = "Tiempo", delta = "vs. récord",
                         group = "Grupo", char = "Personaje" }
  L.IT_H_RECORD      = "récord"
  L.IT_H_UNFINISHED  = "sin terminar"
  L.IT_H_BEST        = "récord %s"
  L.IT_H_SOLO        = "Solo"
  L.IT_H_PARTY       = "+%d"
  L.IT_H_SHOW_OPEN   = "Ver incompletas"
  L.IT_H_DONE1       = "1 run completa"
  L.IT_H_DONE        = "%d runs completas"
  L.IT_H_HIDDEN1     = "1 incompleta oculta"
  L.IT_H_HIDDEN      = "%d incompletas ocultas"
  L.IT_H_OPEN1       = "1 incompleta"
  L.IT_H_OPEN        = "%d incompletas"
  L.IT_H_HINT        = "Haz clic en una run para ver su detalle · se guardan las últimas %d"
  L.IT_H_PREV        = "Anterior"
  L.IT_H_NEXT        = "Siguiente"
  L.IT_H_POS         = "%d de %d"
  L.IT_H_T_GROUP     = "GRUPO"
  L.IT_H_T_RESULT    = "RESULTADO"
  L.IT_H_T_BOSSES    = "JEFES"
  L.IT_H_T_XP        = "XP"
  L.IT_H_T_GOLD      = "Oro"
  L.IT_H_T_LEVEL     = "subes a %d"
  L.IT_H_T_LEVELS1   = "+1 nivel"
  L.IT_H_T_LEVELS    = "+%d niveles"
  L.IT_H_T_YOU       = "tú"
  L.IT_H_EMPTY       = "Aún no hay runs: se guarda una al terminar una mazmorra o al salir con algún jefe muerto."
  L.IT_H_NO_MATCH    = "Ninguna run coincide con estos filtros."
  L.IT_H_TODAY       = "Hoy"
  L.IT_H_YESTERDAY   = "Ayer"
  L.IT_H_MONTHS      = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic" }
  L.IT_H_DAYS        = { "dom", "lun", "mar", "mié", "jue", "vie", "sáb" }
  L.IT_SET = {
    autoShow    = { "Mostrar al entrar en una mazmorra", "Fuera se oculta solo" },
    compact     = { "Modo compacto", "Una línea; la lista sale con el mouse" },
    showBosses  = { "Lista de jefes", "Jefes y raros con tiempo y delta" },
    showTimeBar = { "Barra de tiempo", "Frente al récord, con splits" },
    showXPBar   = { "Barra de XP", "Solo si no eres nivel máximo" },
    showTotals  = { "Fila de totales", "Oro y reputación de la run" },
    pingMarker  = { "Marca al clic derecho", "Sobre un jefe vivo de la lista" },
    locked      = { "Bloquear posición", "El widget no se arrastra" },
  }
  L.IT_MARKER_NAMES  = { "Estrella", "Círculo", "Diamante", "Triángulo", "Luna", "Cuadrado", "Cruz", "Calavera" }
  -- Loot (plan M3 F2)
  L.LOOT_VOTES      = "Votos"
  L.LOOT_NEED_N     = "%d Necesidad"
  L.LOOT_YOU        = "Tú"
  L.LOOT_MAIN       = "Principal"
  L.LOOT_OFF        = "Secundaria"
  L.LOOT_EXAMPLE    = "ejemplo"
  L.LOOT_DEMO       = "ejemplo de botín: %s ('/qdt loot demo off' para pararlo)."
  L.LOOT_DEMO_OFF   = "ejemplo de botín parado."
  L.LOOT_DEMO_USAGE = "uso: /qdt loot demo [one | many | off]"
  L.LOOT_PAD_NOTICE = "Botín: con la interfaz de mando el juego no tiene ventanas de votar de las"
    .. " que colgar la lista de votos, así que no se muestra."
  L.LOOT_P_KICKER   = "Botín / Resumen"
  L.LOOT_P_SUB      = "Quién votó qué, sus tiradas y quién se lo lleva, pegado a la ventana de votar del juego."
  L.LOOT_P_TRY      = "Probar con un ejemplo"
  L.LOOT_P_STOP     = "Parar el ejemplo"
  L.LOOT_P_LAST     = "Ver el último resultado"
  L.LOOT_P_WINDOW   = "VENTANA DE VOTOS"
  L.LOOT_P_LOOK     = "Qué enseña y cuánto dura"
  L.LOOT_P_PRICE    = "PRECIO"
  L.LOOT_P_RESET    = "Restablecer el módulo ›"
  L.LOOT_P_AFTER_SUM  = { stay = "se pega al votar", line = "solo la línea al votar", hide = "desaparece al votar" }
  L.LOOT_P_RESULT_SUM = "resultado %d s"
  L.LOOT_P_EXTRAS_SUM = { both = "con spec y BOE", spec = "con spec", boe = "con BOE", none = "sin spec ni BOE" }
  L.LOOT_SET = {
    afterVote   = { "Después de votar", "El juego cierra su ventana" },
    linger      = { "Mostrar el resultado", "Luego se desvanece" },
    list        = { "Lista de votos", "Con varios objetos a la vez" },
    spec        = { "Spec principal / secundaria", "Junto a cada Necesidad" },
    boe         = { "Etiqueta BOE", "Si se liga al equiparse" },
    dungeonOnly = { "Solo en grupo de mazmorra", "Fuera, la ventana del juego sola" },
  }
  L.LOOT_OPT = {
    afterVote = { stay = "Se queda en su sitio", line = "Solo la línea", hide = "Desaparece" },
    linger = { [5] = "5 segundos", [10] = "10 segundos", [20] = "20 segundos", [30] = "30 segundos" },
    list = { hover = "Se despliega con el ratón", always = "Siempre desplegada" },
  }
  L.LOOT_PRICE = {
    vendor  = { "Vendedor", "Lo que te paga un mercader. Siempre disponible." },
    auction = { "Subasta", "Último precio de tu addon de subasta, con su antigüedad." },
    none    = { "No mostrar", "Sin precio en la tarjeta." },
  }
  L.LOOT_P_AUCTION_FOUND = "Subasta: se lee de %s (detectado). También vale TSM, Auctioneer o"
    .. " AuctionMaster. Sin ninguno, se enseña el de vendedor."
  L.LOOT_P_AUCTION_NONE  = "Subasta: no hay addon de subasta (Auctionator, TSM, Auctioneer o"
    .. " AuctionMaster), así que se enseña el de vendedor."
  L.LOOT_PV_TITLE   = "Vista previa"
  L.LOOT_PV_GAME    = "ventana del juego"
  L.LOOT_PV_HINT    = "El panel de verdad con un grupo inventado. Cambia al tocar los ajustes de arriba."
  L.LOOT_PV_TAB     = { vote = "Sin votar", voted = "Ya votaste", many = "Varios", done = "Entregado" }
  L.LOOT_PV_CAPTION = {
    vote = "Pegado debajo de la ventana del juego mientras eliges.",
    many = { hover = "Varios a la vez: pasa el ratón por una para desplegarla.",
      always = "Varios a la vez: todas desplegadas." },
  }
end
