-- modules/InstanceTracker/core/History.lua -- PURE LOGIC (Lua 5.1, ZERO WoW API).
--
-- What the History tab of the main window shows (plan M1 F6, artboard «Instance Tracker ·
-- Historial»): the account-wide list of the last runs (db.instanceTracker.history, newest
-- first, Run:toTable() rows), its filters (dungeon, difficulty, character) and one display
-- row per run, the day separators and the hover tooltip of a row (docs/29). Runs saved before
-- F6 have no `char`: they show "—" and only match "All".
--
-- Injected: `date` (os.date-compatible: date("*t", ts) -> { year, month, day, hour, min });
-- the wow/ layer passes the global `date`, the specs pass os.date.
local _, ns = ...
local Format = ns.Format
local Run = ns.InstanceRun

local History = {}
ns.InstanceHistory = History

History.MAX = 100   -- runs kept, account-wide (owner, 2026-11-12)
History.DASH = "\226\128\148"   -- U+2014, "no value" in a cell

local function num(v) return type(v) == "number" and v == v end
local function str(v) return type(v) == "string" and v ~= "" end

-- Dungeon key of a saved run: instanceID when known (locale-proof), else the name. A wing is
-- a dungeon of its own (docs/28): "189:ScarletMonasteryLibrary".
function History.dungeonKey(t)
  if type(t) ~= "table" then return nil end
  if t.instanceID ~= nil and t.instanceID ~= "" then
    if str(t.wing) then return tostring(t.instanceID) .. ":" .. t.wing end
    return tostring(t.instanceID)
  end
  if str(t.name) then return t.name end
  return nil
end

-- "Kael-Realm" -> "Kael" (the realm only matters to tell characters apart).
function History.charName(char)
  if not str(char) then return nil end
  return (char:match("^([^%-]+)")) or char
end

------------------------------------------------------------------------------
-- Filters
------------------------------------------------------------------------------
-- Values the three selects offer, from what the history actually holds:
--   { dungeons = { { key, label } ... }, difficulties = { "Normal", ... }, chars = { { key, label } ... } }
-- sorted by label. "All" is not included: the UI adds it first.
function History.options(list)
  local out = { dungeons = {}, difficulties = {}, chars = {} }
  local seenD, seenF, seenC = {}, {}, {}
  for _, t in ipairs(type(list) == "table" and list or {}) do
    local key = History.dungeonKey(t)
    if key and not seenD[key] then
      seenD[key] = true
      out.dungeons[#out.dungeons + 1] = { key = key, label = str(t.name) and t.name or key }
    end
    if str(t.difficulty) and not seenF[t.difficulty] then
      seenF[t.difficulty] = true
      out.difficulties[#out.difficulties + 1] = t.difficulty
    end
    if str(t.char) and not seenC[t.char] then
      seenC[t.char] = true
      out.chars[#out.chars + 1] = { key = t.char, label = History.charName(t.char) }
    end
  end
  table.sort(out.dungeons, function(a, b) return a.label < b.label end)
  table.sort(out.difficulties)
  table.sort(out.chars, function(a, b) return a.label < b.label end)
  return out
end

-- The date a row shows (and sorts by): when it finished, was left, or started.
function History.when(t)
  if type(t) ~= "table" then return nil end
  for _, k in ipairs({ "finishedAt", "endedAt", "startedAt" }) do
    if num(t[k]) then return t[k] end
  end
end

-- f = { dungeon = key | nil, difficulty = string | nil, char = string | nil, unfinished = bool };
-- nil = all; unfinished runs only pass with f.unfinished (the "Show unfinished" switch, off by
-- default: docs/29).
-- Newest first BY THE DATE SHOWN: the history is in archive order, and an unfinished run is
-- archived when it is closed, maybe hours later (the dates looked shuffled, docs/29 §c).
-- Runs without a date keep their place relative to each other.
function History.filter(list, f)
  f = f or {}
  local out, pos = {}, {}
  for _, t in ipairs(type(list) == "table" and list or {}) do
    if type(t) == "table"
      and (f.dungeon == nil or History.dungeonKey(t) == f.dungeon)
      and (f.difficulty == nil or t.difficulty == f.difficulty)
      and (f.char == nil or t.char == f.char)
      and (f.unfinished == nil or f.unfinished or t.finishedAt ~= nil) then
      out[#out + 1] = t
      pos[t] = #out
    end
  end
  table.sort(out, function(a, b)
    local wa, wb = History.when(a), History.when(b)
    if wa and wb and wa ~= wb then return wa > wb end
    if (wa ~= nil) ~= (wb ~= nil) then return wa ~= nil end
    return pos[a] < pos[b]
  end)
  return out
end

------------------------------------------------------------------------------
-- Dates
------------------------------------------------------------------------------
-- L = { today, yesterday, months = { "jan"... }, days = { "sun", "mon"... } } (days: wday order).
local function sameDay(a, b) return a.year == b.year and a.month == b.month and a.day == b.day end

local function dayWord(d, L)
  return (L.days or {})[d.wday] or ""
end

-- "19:42": the time of the day a row shows (its day is the separator above it).
function History.hourLabel(ts, date)
  if not num(ts) or type(date) ~= "function" then return History.DASH end
  local d = date("*t", ts)
  return string.format("%d:%02d", d.hour, d.min)
end

-- "Hoy 19:42" / "Ayer 22:10" / "10 nov 20:04".
function History.dateLabel(ts, now, date, L)
  if not num(ts) or type(date) ~= "function" then return History.DASH end
  L = L or {}
  local d = date("*t", ts)
  local hm = string.format("%d:%02d", d.hour, d.min)
  if num(now) then
    if sameDay(d, date("*t", now)) then return (L.today or "Today") .. " " .. hm end
    if sameDay(d, date("*t", now - 86400)) then return (L.yesterday or "Yesterday") .. " " .. hm end
  end
  local month = (L.months or {})[d.month] or tostring(d.month)
  return string.format("%d %s %s", d.day, month, hm)
end

-- "sáb 21 nov, 18:55" (the tooltip says the whole date: the row only has the time).
function History.fullDate(ts, date, L)
  if not num(ts) or type(date) ~= "function" then return nil end
  L = L or {}
  local d = date("*t", ts)
  local month = (L.months or {})[d.month] or tostring(d.month)
  local day = dayWord(d, L)
  return string.format("%s%d %s, %d:%02d", day ~= "" and (day .. " ") or "", d.day, month, d.hour, d.min)
end

-- string.upper for the labels of the locales we ship: Lua's upper leaves UTF-8 letters alone.
local UPPER = { ["\195\161"] = "\195\129", ["\195\169"] = "\195\137", ["\195\173"] = "\195\141",
  ["\195\179"] = "\195\147", ["\195\186"] = "\195\154", ["\195\177"] = "\195\145", ["\195\188"] = "\195\156" }
function History.upper(s)
  if type(s) ~= "string" then return s end
  return (s:upper():gsub("\195[\161\169\173\179\186\177\188]", UPPER))
end

-- Day separator of the table: "HOY · SÁB 21 NOV" / "AYER · VIE 20 NOV" / "MAR 10 NOV".
-- Returns the label and the day key ("2026-11-21") rows are grouped by.
function History.dayLabel(ts, now, date, L)
  if not num(ts) or type(date) ~= "function" then return nil end
  L = L or {}
  local d = date("*t", ts)
  local month = (L.months or {})[d.month] or tostring(d.month)
  local day = dayWord(d, L)
  local text = string.format("%s%d %s", day ~= "" and (day .. " ") or "", d.day, month)
  if num(now) then
    if sameDay(d, date("*t", now)) then
      text = (L.today or "Today") .. " \194\183 " .. text
    elseif sameDay(d, date("*t", now - 86400)) then
      text = (L.yesterday or "Yesterday") .. " \194\183 " .. text
    end
  end
  return History.upper(text), string.format("%04d-%02d-%02d", d.year, d.month, d.day)
end

------------------------------------------------------------------------------
-- Rows
------------------------------------------------------------------------------
-- Members of a saved run: { name, class, race, sex, role, self, kills } (Tracker, from
-- 0.1.0-beta.5; everyone who was in the group, kills = bosses killed while in it).
-- Runs saved before only have the party names (run.group) and the player (run.char): they
-- come back as bare names, `bare = true` (no class, race nor role: the tooltip shows names).
function History.members(t)
  if type(t) ~= "table" then return {} end
  local out = {}
  if type(t.members) == "table" and #t.members > 0 then
    for _, m in ipairs(t.members) do
      if type(m) == "table" and str(m.name) then
        out[#out + 1] = { name = m.name, class = str(m.class) and m.class or nil,
          race = str(m.race) and m.race or nil, sex = num(m.sex) and m.sex or nil,
          role = str(m.role) and m.role or nil, self = m.self == true or nil,
          kills = num(m.kills) and m.kills or nil }
      end
    end
    return out
  end
  if str(t.group) then
    for part in t.group:gmatch("[^,]+") do out[#out + 1] = { name = part, bare = true } end
  end
  if str(t.char) then out[#out + 1] = { name = t.char, self = true, bare = true } end
  return out
end

-- How many went with the player: party members, not counting the player.
local function companions(t)
  local n = 0
  for _, m in ipairs(History.members(t)) do
    if not m.self then n = n + 1 end
  end
  return n
end

-- The dungeon name a row shows and its wing apart: a wing run keeps the instance name in
-- `instanceName` and its own label in `name` ("Scarlet Monastery: Library", docs/28).
-- wings = L.IT_WINGS ({ [wingKey] = "Library" }).
local function dungeonAndWing(t, wings)
  if str(t.wing) then
    local wing = type(wings) == "table" and wings[t.wing] or nil
    return str(t.instanceName) and t.instanceName or t.name, wing
  end
  return t.name, nil
end

-- One display row for a saved run.
--   kind = "record" (it set the record) | "behind" | "ahead" (vs the record it raced against)
--        | "unfinished" | "first" (no record to compare with)
-- opts = { now, date, L = { today, yesterday, months, days }, wings = L.IT_WINGS }.
function History.row(t, opts)
  opts = opts or {}
  local run = Run.fromTable(t)
  if not run then return nil end
  local done = run:isFinished()
  local elapsed = run:elapsed()
  local ts = run.finishedAt or run.endedAt or run.startedAt
  local dungeon, wing = dungeonAndWing(t, opts.wings)
  local n = companions(t)
  local row = {
    date = History.dateLabel(ts, opts.now, opts.date, opts.L),
    hour = History.hourLabel(ts, opts.date),
    char = History.charName(t.char),
    dungeon = dungeon,
    wing = wing,
    difficulty = run.difficulty,
    elapsed = done and elapsed or nil,
    time = done and Format.clock(elapsed) or History.DASH,
    deaths = num(run.deaths) and run.deaths or 0,
    copper = num(run.copper) and run.copper or 0,
    party = n,   -- companions; 0 = solo
  }
  if not done then
    row.kind = "unfinished"
  elseif run.newRecord then
    row.kind = "record"
  elseif run.pb and num(run.pb.total) then
    local d = elapsed - run.pb.total
    row.kind = d > 0 and "behind" or "ahead"
    row.delta = Format.delta(d)
  else
    row.kind = "first"
  end
  return row
end

-- The table as a list of items: { sep = true, label } before the first run of every day, then
-- { row = <History.row>, run = <saved table> }. `list` is already filtered and sorted.
function History.items(list, opts)
  opts = opts or {}
  local out, lastDay = {}, false
  for _, t in ipairs(type(list) == "table" and list or {}) do
    local row = History.row(t, opts)
    if row then
      local label, day = History.dayLabel(History.when(t), opts.now, opts.date, opts.L)
      if day ~= lastDay and label then out[#out + 1] = { sep = true, label = label } end
      lastDay = day
      out[#out + 1] = { row = row, run = t }
    end
  end
  return out
end

-- Counts for the footer: { done, unfinished } over the runs that pass the OTHER filters.
function History.summary(list)
  local done, unfinished, sum, best = 0, 0, 0, nil
  for _, t in ipairs(type(list) == "table" and list or {}) do
    local run = Run.fromTable(t)
    if run and run:isFinished() then
      local e = run:elapsed()
      done, sum = done + 1, sum + e
      if not best or e < best then best = e end
    elseif run then
      unfinished = unfinished + 1
    end
  end
  return { count = done + unfinished, done = done, unfinished = unfinished,
           mean = done > 0 and sum / done or nil, best = best }
end

------------------------------------------------------------------------------
-- Table layout and cells (the wow/ tab paints exactly this)
------------------------------------------------------------------------------
-- The 6 columns of the artboard grid (owner, 2026-11-21: fewer columns, the rest in the row's
-- tooltip). `px` = fixed width; `fr` = CSS fr weight; `min` = pixels it never goes under.
History.COLUMNS = {
  { key = "hour", px = 56 }, { key = "dungeon", fr = 1.8, min = 120 }, { key = "time", fr = 0.6 },
  { key = "delta", fr = 0.7 }, { key = "group", fr = 0.5 }, { key = "char", fr = 1.2 },
}

-- CSS grid over a row `width` wide with `pad` on both sides and `gap` between columns:
-- { { x, w } ... } in whole pixels (x from the row's left edge). Never negative.
function History.columns(width, gap, pad)
  local cols = History.COLUMNS
  gap, pad = gap or 0, pad or 0
  local free = math.max(0, (width or 0) - 2 * pad - (#cols - 1) * gap)
  local fixed, pool, rest = {}, free, 0
  for i, c in ipairs(cols) do
    if c.px then
      fixed[i] = math.min(c.px, pool)
      pool = pool - fixed[i]
    else
      rest = rest + c.fr
    end
  end
  -- A column whose share is under its `min` takes the min; the rest share what is left by fr.
  local changed = true
  while changed do
    changed = false
    for i, c in ipairs(cols) do
      if not fixed[i] and c.min and rest > 0 and pool * c.fr / rest < c.min and c.min <= pool then
        fixed[i], pool, rest, changed = c.min, pool - c.min, rest - c.fr, true
      end
    end
  end
  local out, x = {}, pad
  for i, c in ipairs(cols) do
    local exact = fixed[i] or (rest > 0 and pool * (c.fr or 0) / rest or 0)
    out[i] = { x = math.floor(x + 0.5), w = math.floor(exact) }
    x = x + exact + gap
  end
  return out
end

-- Text + tone of every text cell of a display row (artboard colors). The dungeon cell also
-- carries its difficulty badge and wing line. Tones: core/Style.lua TONE names or palette roles.
-- L = { record, unfinished, solo = "Solo", party = "+%d" }.
function History.cells(row, L)
  L = L or {}
  local D = History.DASH
  local kind = row.kind
  local time = kind == "record" and "ahead" or (kind == "unfinished" and "pending" or "text")
  local delta, deltaTone
  if kind == "record" then
    delta, deltaTone = L.record or "record", "ahead"
  elseif kind == "unfinished" then
    delta, deltaTone = L.unfinished or "unfinished", "pending"
  elseif kind == "behind" or kind == "ahead" then
    delta, deltaTone = row.delta, kind
  else
    delta, deltaTone = D, "pending"
  end
  local party = (row.party or 0) > 0 and (L.party or "+%d"):format(row.party) or (L.solo or "Solo")
  return {
    hour = { text = row.hour, tone = "sand" },
    dungeon = { text = row.dungeon or D, tone = "text" },
    difficulty = row.difficulty ~= "" and row.difficulty or nil,
    wing = row.wing,
    time = { text = row.time, tone = time },
    delta = { text = delta, tone = deltaTone },
    group = { text = party, tone = "muted" },
    char = { text = row.char or D, tone = row.char and "muted" or "pending" },
    record = kind == "record",
  }
end

-- "9 completed runs · 1 unfinished hidden" (the unfinished part only when there are some).
-- s = History.summary; shown = the "Show unfinished" switch.
-- L = { done1, done, hidden1, hidden, open1, open } (formats with %d).
function History.footer(s, shown, L)
  L = L or {}
  s = s or {}
  local done, open = s.done or 0, s.unfinished or 0
  local parts = { (done == 1 and (L.done1 or "1 completed run") or (L.done or "%d completed runs")):format(done) }
  if open > 0 then
    local fmt
    if shown then
      fmt = open == 1 and (L.open1 or "1 unfinished") or (L.open or "%d unfinished")
    else
      fmt = open == 1 and (L.hidden1 or "1 unfinished hidden") or (L.hidden or "%d unfinished hidden")
    end
    parts[2] = fmt:format(open)
  end
  return table.concat(parts, " \194\183 ")
end

------------------------------------------------------------------------------
-- Detail of a row (artboard «Historial: detalle en modal», a Craft.Dialog)
------------------------------------------------------------------------------
local ROLE_RANK = { TANK = 1, HEALER = 2, DAMAGER = 3 }

-- History.detail(t, opts) -> what the detail dialog of a row paints:
--   { dungeon, difficulty, sub (wing · full date), char, time, timeTone, delta, deltaTone,
--     record (sec | nil), deaths, members = { History.members ... sorted },
--     xp, levels, level, copper, rep = { { name, amount } }, bosses = { { name, time, delta } } }
-- Members: tank, healer, damage, unknown; the player last of their role.
function History.detail(t, opts)
  opts = opts or {}
  local run = Run.fromTable(t)
  if not run then return nil end
  local row = History.row(t, opts)
  local dungeon, wing = dungeonAndWing(t, opts.wings)
  local date = History.fullDate(History.when(t), opts.date, opts.L)
  local sub = {}
  if wing then sub[#sub + 1] = wing end
  if date then sub[#sub + 1] = date end
  local out = {
    dungeon = dungeon or History.DASH,
    difficulty = str(run.difficulty) and run.difficulty or nil,
    char = History.charName(t.char),
    sub = #sub > 0 and table.concat(sub, " \194\183 ") or nil,
    deaths = row.deaths,
    copper = row.copper,
    xp = num(run.xp) and run.xp > 0 and run.xp or nil,
    levels = num(run.levels) and run.levels > 0 and run.levels or nil,
    level = num(t.level) and t.level or nil,
    rep = run:repList(),
  }
  if row.kind == "unfinished" then
    out.time, out.timeTone = Format.clock(run:elapsed()), "pending"
    out.delta, out.deltaTone = (opts.cellL or {}).unfinished or "unfinished", "pending"
  else
    out.time = row.time
    out.timeTone = row.kind == "record" and "ahead" or "text"
    if run.pb and num(run.pb.total) then
      local d = run:elapsed() - run.pb.total
      out.delta, out.deltaTone = Format.delta(d), d > 0 and "behind" or "ahead"
      out.record = run.pb.total
    end
  end
  local members = History.members(t)
  for i, m in ipairs(members) do m.pos = i end
  table.sort(members, function(a, b)
    local ra, rb = ROLE_RANK[a.role or ""] or 4, ROLE_RANK[b.role or ""] or 4
    if ra ~= rb then return ra < rb end
    if (a.self == true) ~= (b.self == true) then return not a.self end
    return a.pos < b.pos
  end)
  for _, m in ipairs(members) do m.pos = nil end
  out.members = members
  local bosses = {}
  local splits = run.pb and run.pb.splits or {}
  for _, b in ipairs(run.bosses) do
    if not b.rare and not b.preKilled then
      local e = { name = b.name, time = History.DASH }
      if b.killed and num(b.killedAt) then
        e.time = Format.clock(b.killedAt)
        if num(splits[b.name]) then e.delta = Format.delta(b.killedAt - splits[b.name]) end
      end
      bosses[#bosses + 1] = e
    end
  end
  out.bosses = bosses
  -- Bosses each member was there for, over the bosses of the run ("2/3", artboard «detalle en
  -- modal»). Only when the run saved it (0.1.0-beta.5+): older runs leave the column out.
  local total = #bosses
  for _, m in ipairs(members) do
    if m.kills and total > 0 then
      local k = math.min(m.kills, total)
      m.killsText, m.killsFull = k .. "/" .. total, k >= total
      out.showKills = true
    end
  end
  return out
end

-- Distinct dungeon + difficulty pairs with a record (the Summary tab: "récord en 9 mazmorras").
function History.recordCount(records)
  local n = 0
  for _, rec in pairs(type(records) == "table" and records or {}) do
    if type(rec) == "table" and num(rec.total) then n = n + 1 end
  end
  return n
end

return History
