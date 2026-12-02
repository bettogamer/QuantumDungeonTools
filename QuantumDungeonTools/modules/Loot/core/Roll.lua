-- modules/Loot/core/Roll.lua -- PURE LOGIC (Lua 5.1, ZERO WoW API).
--
-- The model of the Loot module (plan M3 F1): every item up for a Need/Greed vote, who voted
-- what, their rolls and the winner. The wow/ layer feeds it raw readings of the game
-- (START_LOOT_ROLL + C_LootHistory) and reads back drops, sorted rows and a summary.
--
-- An item has two identities: the roll window (rollID, START_LOOT_ROLL) and the loot history
-- entry ((encounterID, lootListKey), LOOT_HISTORY_UPDATE_DROP). Either can arrive first; they
-- are bound by itemID, oldest unbound first (same heuristic as the Need addon, docs/31 §2).
-- A history entry that never meets a roll window is not shown: this module lives under the
-- game's window (v1 scope, docs/33 owner decisions).
--
-- Every value from the game goes through clean() first: the secret detector is INJECTED by
-- wow/ (Roll.setSecretDetector) and a secret value counts as "no data", never as an error.
local _, ns = ...

local Roll = {}
ns.LootRoll = Roll

Roll.UNFINISHED_TTL = 300   -- seconds an item without a result is kept (then dropped silently)
Roll.PENDING_TTL = 300      -- seconds a history entry waits for its roll window
Roll.LAST_MAX = 10          -- delivered results kept for "Show the last result" (memory only)

-- Module settings (db.loot), additive: a missing field takes its default (no DB_VERSION bump).
-- Allowed values and the page helpers live in core/Settings.lua (plan M3 F5).
Roll.DEFAULTS = {
  enabled = true,
  afterVote = "stay",    -- "stay" | "line" | "hide" (F3)
  linger = 10,           -- seconds the delivered result stays (5 | 10 | 20 | 30)
  list = "hover",        -- "hover" | "always"
  spec = true,           -- Main / Off next to each Need
  boe = true,            -- BOE tag (F4)
  dungeonOnly = false,   -- only in a dungeon group (F3)
  price = "vendor",      -- "vendor" | "auction" | "none" (F4)
}

function Roll.applyDefaults(db)
  if type(db) ~= "table" then return end
  for k, v in pairs(Roll.DEFAULTS) do
    if db[k] == nil then db[k] = v end
  end
end

---------------------------------------------------------------------------------------------
-- Secret values (injected detector; default: nothing is secret)
---------------------------------------------------------------------------------------------
local isSecret = function() return false end

function Roll.setSecretDetector(fn)
  isSecret = type(fn) == "function" and fn or function() return false end
end

-- The guard goes BEFORE any truth test on the value (global taint rule).
local function clean(v)
  if isSecret(v) then return nil end
  return v
end
Roll.clean = clean

local function str(v)
  v = clean(v)
  if type(v) == "string" and v ~= "" then return v end
  return nil
end

local function num(v)
  v = clean(v)
  if type(v) == "number" and v == v then return v end
  return nil
end

local function bool(v)
  v = clean(v)
  return v == true
end

-- "|cff...|Hitem:12345:...|h[Name]|h|r" -> 12345 (Forever links color with |cnIQ3:, same item:).
function Roll.itemIDFromLink(link)
  link = str(link)
  if not link then return nil end
  return tonumber(link:match("item:(%d+)"))
end

---------------------------------------------------------------------------------------------
-- Votes
---------------------------------------------------------------------------------------------
Roll.VOTE = { NEED = "need", GREED = "greed", PASS = "pass", WAIT = "wait" }

-- Enum.EncounterLootDropRollState as Need reads it in Forever (docs/31 §2). wow/ passes the
-- live Enum when it exists; these numbers are only the fallback.
Roll.STATES = { NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, Pass = 5 }

-- state -> vote, spec ("main" | "off" | nil). Transmog counts as Need with no spec (plan M3
-- point 4: the canvas has no icon for it). Anything else is still choosing.
function Roll.voteOf(state, states)
  state = num(state)
  states = type(states) == "table" and states or Roll.STATES
  if state == nil then return Roll.VOTE.WAIT end
  if state == states.NeedMainSpec then return Roll.VOTE.NEED, "main" end
  if state == states.NeedOffSpec then return Roll.VOTE.NEED, "off" end
  if state == states.Transmog then return Roll.VOTE.NEED, nil end
  if state == states.Greed then return Roll.VOTE.GREED end
  if state == states.Pass then return Roll.VOTE.PASS end
  return Roll.VOTE.WAIT
end

-- Sort rank of a vote: Need main before off (and before transmog), then Greed, Pass, waiting.
local function rank(row)
  if row.vote == Roll.VOTE.NEED then
    if row.spec == "main" then return 1 end
    if row.spec == "off" then return 1.5 end
    return 1.75
  end
  if row.vote == Roll.VOTE.GREED then return 2 end
  if row.vote == Roll.VOTE.PASS then return 3 end
  return 4
end

-- Winner first; then by vote rank; then roll high to low (no roll last); then by name.
local function before(a, b)
  if a.winner ~= b.winner then return a.winner end
  local ra, rb = rank(a), rank(b)
  if ra ~= rb then return ra < rb end
  local xa, xb = a.roll or -1, b.roll or -1
  if xa ~= xb then return xa > xb end
  return (a.name or "") < (b.name or "")
end

function Roll.sortRows(rows)
  table.sort(rows, before)
  return rows
end

-- One rollInfo of C_LootHistory -> a row. Fields read one by one through clean().
function Roll.rowFrom(info, states)
  if type(info) ~= "table" then return nil end
  local vote, spec = Roll.voteOf(info.state, states)
  return {
    name = str(info.playerName),
    class = str(info.playerClass),
    guid = str(info.playerGUID),
    vote = vote,
    spec = spec,
    roll = num(info.roll),
    winner = bool(info.isWinner),
    me = bool(info.isSelf),
  }
end

---------------------------------------------------------------------------------------------
-- Store
---------------------------------------------------------------------------------------------
function Roll.newStore()
  return {
    drops = {},     -- array, oldest first: the items on screen (open or lingering)
    pending = {},   -- history entries still waiting for their roll window
    last = {},      -- delivered results, newest first (≤ LAST_MAX)
  }
end

local function keyOf(encounterID, lootListKey)
  if encounterID == nil or lootListKey == nil then return nil end
  return tostring(encounterID) .. ":" .. tostring(lootListKey)
end
Roll.keyOf = keyOf

function Roll.find(store, rollID)
  rollID = num(rollID)
  if rollID == nil then return nil end
  for _, d in ipairs(store.drops) do
    if d.rollID == rollID then return d end
  end
  return nil
end

local function findByKey(store, key)
  for _, d in ipairs(store.drops) do
    if d.key == key then return d end
  end
  return nil
end

-- Applies a parsed history entry to a drop: rows, winner, all passed, done.
local function applyEntry(drop, entry, now)
  drop.key = entry.key
  drop.encounterID = entry.encounterID
  drop.encounterName = entry.encounterName or drop.encounterName
  drop.link = drop.link or entry.link
  drop.rows = entry.rows
  drop.allPassed = entry.allPassed
  drop.winner = entry.winner
  if (drop.winner or drop.allPassed) and not drop.doneAt then drop.doneAt = now end
end

-- Parses a C_LootHistory drop info (GetSortedInfoForDrop) into a plain entry.
-- Returns nil when the info is unusable (no item).
function Roll.entryFrom(encounterID, lootListKey, info, encounterName, states)
  if type(info) ~= "table" then return nil end
  encounterID, lootListKey = num(encounterID), clean(lootListKey)
  local key = keyOf(encounterID, lootListKey)
  if not key then return nil end
  local link = str(info.itemHyperlink)
  local rows = {}
  local winner
  if type(info.rollInfos) == "table" then
    for _, ri in ipairs(info.rollInfos) do
      local row = Roll.rowFrom(ri, states)
      if row then
        rows[#rows + 1] = row
        if row.winner and not winner then winner = row end
      end
    end
  end
  -- The history may name a winner that is not in the rows (it left the group).
  if not winner and type(info.winner) == "table" then
    local name = str(info.winner.playerName)
    if name then
      winner = { name = name, class = str(info.winner.playerClass), me = bool(info.winner.isSelf), winner = true }
    end
  end
  Roll.sortRows(rows)
  return {
    key = key, encounterID = encounterID, encounterName = str(encounterName),
    link = link, itemID = Roll.itemIDFromLink(link),
    rows = rows, allPassed = bool(info.allPassed),
    winner = winner and { name = winner.name, class = winner.class, roll = winner.roll, me = winner.me } or nil,
  }
end

-- START_LOOT_ROLL. item = { link, name, icon, quality, bop } (raw); rollTime in ms.
-- Returns the drop (new, or the existing one after a /reload re-hook).
function Roll.start(store, rollID, item, now, rollTime)
  rollID = num(rollID)
  if rollID == nil then return nil end
  local drop = Roll.find(store, rollID)
  if not drop then
    item = type(item) == "table" and item or {}
    local link = str(item.link)
    drop = {
      rollID = rollID, open = true, startedAt = now,
      link = link, itemID = Roll.itemIDFromLink(link),
      name = str(item.name), icon = clean(item.icon), quality = num(item.quality), bop = bool(item.bop),
      rows = {},
    }
    store.drops[#store.drops + 1] = drop
    -- A history entry that arrived first: oldest pending with the same item.
    if drop.itemID then
      for i, p in ipairs(store.pending) do
        if p.entry.itemID == drop.itemID then
          table.remove(store.pending, i)
          applyEntry(drop, p.entry, now)
          break
        end
      end
    end
  end
  local ms = num(rollTime)
  if ms then drop.endsAt = now + ms / 1000 end
  return drop
end

-- LOOT_HISTORY_UPDATE_DROP, already parsed with entryFrom. Returns the drop it updated, or nil
-- when it is kept pending (or refreshed while pending).
function Roll.history(store, entry, now)
  if type(entry) ~= "table" or not entry.key then return nil end
  local drop = findByKey(store, entry.key)
  if not drop and entry.itemID then
    -- Oldest drop of the same item not bound to the history yet.
    for _, d in ipairs(store.drops) do
      if not d.key and d.itemID == entry.itemID then drop = d break end
    end
  end
  if drop then
    applyEntry(drop, entry, now)
    return drop
  end
  for _, p in ipairs(store.pending) do
    if p.entry.key == entry.key then
      p.entry = entry
      return nil
    end
  end
  store.pending[#store.pending + 1] = { entry = entry, at = now }
  return nil
end

-- CANCEL_LOOT_ROLL: the game window is gone (you voted, or the time ran out).
function Roll.cancel(store, rollID)
  local drop = Roll.find(store, rollID)
  if drop then drop.open = false end
  return drop
end

-- CANCEL_ALL_LOOT_ROLLS.
function Roll.cancelAll(store)
  for _, d in ipairs(store.drops) do d.open = false end
end

function Roll.isDone(drop)
  return drop ~= nil and drop.doneAt ~= nil
end

-- Housekeeping: a finished drop stays `linger` seconds and moves to `last`; an unfinished one
-- is dropped after UNFINISHED_TTL; a pending history entry after PENDING_TTL.
-- Returns true when something changed.
function Roll.expire(store, now, linger)
  linger = num(linger) or Roll.DEFAULTS.linger
  local changed = false
  for i = #store.drops, 1, -1 do
    local d = store.drops[i]
    if d.doneAt and now - d.doneAt >= linger then
      table.remove(store.drops, i)
      table.insert(store.last, 1, d)
      changed = true
    elseif not d.doneAt and now - (d.startedAt or now) >= Roll.UNFINISHED_TTL then
      table.remove(store.drops, i)
      changed = true
    end
  end
  while #store.last > Roll.LAST_MAX do table.remove(store.last) end
  for i = #store.pending, 1, -1 do
    if now - store.pending[i].at >= Roll.PENDING_TTL then table.remove(store.pending, i) end
  end
  return changed
end

---------------------------------------------------------------------------------------------
-- Summary (what the strip / card header says: "Votes 3/5", "1 Need", "missing 1", your vote)
---------------------------------------------------------------------------------------------
function Roll.summary(drop)
  local s = { voted = 0, total = 0, missing = 0, need = 0, greed = 0, pass = 0,
    myVote = nil, mySpec = nil, winner = nil, allPassed = false, done = false }
  if type(drop) ~= "table" then return s end
  for _, row in ipairs(drop.rows or {}) do
    s.total = s.total + 1
    if row.vote == Roll.VOTE.WAIT then
      s.missing = s.missing + 1
    else
      s.voted = s.voted + 1
      s[row.vote] = s[row.vote] + 1
    end
    if row.me and row.vote ~= Roll.VOTE.WAIT then s.myVote, s.mySpec = row.vote, row.spec end
  end
  s.winner = drop.winner
  s.allPassed = drop.allPassed == true
  s.done = drop.doneAt ~= nil
  return s
end
