-- modules/Loot/core/View.lua -- PURE: what a Loot panel paints for one item (plan M3 F2).
--
-- Turns a drop of the model (core/Roll.lua) into plain values the wow/ UI draws without
-- thinking: the header counts, and one row per player with its icon, roll text, tone, name
-- and spec. User-facing words come in `words` (the UI passes the locale), so this file stays
-- testable and language-free.
local _, ns = ...
local Roll = ns.LootRoll

local View = {}
ns.LootView = View

View.DASH = "—"   -- roll not revealed yet (artboard: «La tirada sale cuando el juego la revela»)

-- Expanded (header + rows) or folded (one line)? Setting `list`: "always" | "hover".
-- With one item on screen it is always expanded (artboard LootFlujo 1); with several, each
-- strip folds unless the mouse is over it (LootVarios A).
function View.expanded(mode, openCount, hovered)
  if mode == "always" then return true end
  if hovered then return true end
  return (openCount or 0) <= 1
end

-- One row. words = { you = "You", main = "Main", off = "Off" }. hideSpec: setting `spec` off.
function View.row(r, words, hideSpec)
  words = words or {}
  local waiting = r.vote == Roll.VOTE.WAIT
  local roll, rollTone = View.DASH, "muted"
  if r.roll then
    roll = tostring(r.roll)
    rollTone = r.winner and "ahead" or "text"
  end
  local spec
  if not hideSpec and r.vote == Roll.VOTE.NEED and r.spec then spec = r.spec == "main" and words.main or words.off end
  return {
    vote = r.vote,
    roll = roll, rollTone = rollTone,
    class = r.class,
    name = r.me and (words.you or r.name) or (r.name or "?"),
    me = r.me,
    winner = r.winner,
    spec = spec,
    dim = waiting,
  }
end

-- Everything a panel shows for a drop. maxRows cuts the list (no scroll in v1).
-- opts = { spec = false } hides the Main / Off tag (setting `spec`).
function View.panel(drop, words, maxRows, opts)
  local hideSpec = type(opts) == "table" and opts.spec == false
  local s = Roll.summary(drop)
  local rows = {}
  for i, r in ipairs(drop and drop.rows or {}) do
    if maxRows and i > maxRows then break end
    rows[#rows + 1] = View.row(r, words, hideSpec)
  end
  return {
    voted = s.voted, total = s.total, missing = s.missing, need = s.need,
    votes = ("%d/%d"):format(s.voted, s.total),
    myVote = s.myVote, done = s.done, allPassed = s.allPassed, winner = s.winner,
    rows = rows,
    hidden = s.total - #rows,
  }
end

return View
