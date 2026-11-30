-- modules/Loot/core/Style.lua -- PURE: the colors, sizes and fonts of the Loot panels (plan M3,
-- artboards LootFlujo / LootVarios). Palette roles and tones are addon-level (core/Style.lua):
-- this file inherits them (Style.extend) and adds the Loot-only alphas, sizes and fonts.
-- No hex anywhere else in the Loot UI.
local _, ns = ...
local Base = ns.Style
local rgba, HEX = Base.rgba, Base.HEX

local C = {
  headRule = rgba(HEX.white, 0.08),   -- rule under the panel header
  -- Vote icons (artboard legend): dice = Need (gold), coin = Greed (sand), pass/clock = muted.
  voteNeed = Base.C.gold,
  voteGreed = Base.C.sand,
  votePass = Base.C.muted,
  voteWait = Base.C.muted,
  -- Example replica of the game window: the panel navy darkened, gold edge (palette roles only).
  replicaBg = Base.over(Base.C.panel, { r = 0, g = 0, b = 0 }, 0.45),
  replicaEdge = rgba(HEX.gold, 0.35),
}

-- Canvas px (scaled by Base.GEO in Style.extend).
local SIZE = {
  padX = 10,          -- header, strip and rows
  headPadY = 7,       -- header "Votes 3/5 ... price"
  stripPadY = 6,      -- folded strip (several items)
  listPadY = 4,       -- list block, top and bottom
  rowPadY = 3,
  colGap = 8,         -- grid gap of a row
  iconCol = 18,       -- vote icon column
  iconSize = 15,
  rollCol = 26,       -- roll column (right aligned)
  classBox = 12,      -- class color square
  maxRows = 10,       -- dungeon groups are 5; anything past this is cut (no scroll in v1)
  stackGap = 4,       -- between the panels of the example stack
  headH = 29,         -- header: 7 + 15 line + 7
  stripH = 27,        -- folded strip: 6 + 15 line + 6
  rowH = 22,          -- row: 3 + 16 line + 3
}

-- Solid panels: no outline (owner rule), BettoGeo medium minimum.
local FONT = {
  lootHead    = { size = 12, weight = "medium", flags = "" },
  lootHeadNum = { size = 12, weight = "semibold", flags = "" },
  lootRow     = { size = 13, weight = "medium", flags = "" },
  lootRoll    = { size = 13, weight = "semibold", flags = "" },
  lootSpec    = { size = 11, weight = "medium", flags = "" },
}

local S = Base.extend({ C = C, SIZE = SIZE, FONT = FONT })
ns.LootStyle = S

-- Example replica of the game's roll window (docs/34: third-party geometry, not measured by us).
-- The game's own UI units: NOT scaled by GEO, so it is not in SIZE.
S.REPLICA = { w = 277, h = 67, icon = 34, iconX = 10, iconY = -11, nameX = 60, nameY = -15, nameW = 125,
  button = 32, needX = 202, needY = -7, passX = 240, passY = -5, greedX = 202, greedY = -34,
  barW = 190, barH = 8 }

-- Vote -> Lucide icon (Craft atlas) and color.
S.VOTE_ICON = { need = "dice-3", greed = "circle-dot", pass = "ban", wait = "clock" }
S.VOTE_COLOR = { need = C.voteNeed, greed = C.voteGreed, pass = C.votePass, wait = C.voteWait }
S.WAIT_ALPHA = 0.55   -- a player still choosing (artboard: opacity .55)

return S
