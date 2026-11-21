-- modules/InstanceTracker/core/Wings.lua -- PURE LOGIC (Lua 5.1, ZERO WoW API).
--
-- Dungeons whose wings share ONE instanceID and ONE lockout (Scarlet Monastery, 189: the lockout
-- lists the 7 bosses of the 4 wings, docs/28). Inside, nothing public tells the wings apart, so
-- the wing comes from:
--   * the door (probable): the last position OUTSIDE before the loading screen (open world, the
--     position is public there) next to the portal of a wing;
--   * the first boss (sure): its encounterID / name belongs to one wing (core/Dungeons).
-- Doors: seeds measured by ForeverDungeonJournal (ScarletWing.lua KNOWN_DOORS, game facts) plus
-- the doors QDT learns itself every time a boss confirms the wing of an entry (account-wide,
-- db.instanceTracker.doors[instanceID][wing] = { map, x, y, n }).
local _, ns = ...

local Wings = {}
ns.InstanceWings = Wings

Wings.MAX_AGE = 60       -- seconds: an outdoor sample older than this does not say the door
Wings.RADIUS = 0.005     -- map units (0..1): the 4 portals are ~0.007 apart in a row
Wings.LEARN_CAP = 5      -- a learned door is the mean of its last few entries, at most this weight

Wings.SEEDS = {
  [189] = {
    { wing = "ScarletMonasteryLibrary", map = 1420, x = 0.8535, y = 0.3239 },
    { wing = "ScarletMonasteryGraveyard", map = 1420, x = 0.8480, y = 0.3037 },
  },
}

local function num(v) return type(v) == "number" and v == v end

-- Doors of an instance: the learned ones win over the seed of the same wing.
local function doorsOf(instanceID, learned)
  local out, seen = {}, {}
  local mine = type(learned) == "table" and learned[instanceID]
  if type(mine) == "table" then
    for wing, d in pairs(mine) do
      if type(d) == "table" and num(d.map) and num(d.x) and num(d.y) then
        out[#out + 1] = { wing = wing, map = d.map, x = d.x, y = d.y }
        seen[wing] = true
      end
    end
  end
  for _, d in ipairs(Wings.SEEDS[instanceID] or {}) do
    if not seen[d.wing] then out[#out + 1] = d end
  end
  return out
end

-- fresh(pos, now) -> pos | nil: a usable outdoor sample taken at most MAX_AGE seconds ago.
function Wings.fresh(pos, now)
  if type(pos) ~= "table" or not num(pos.map) or not num(pos.x) or not num(pos.y) then return nil end
  if num(now) and num(pos.at) and now - pos.at > Wings.MAX_AGE then return nil end
  return pos
end

-- near(a, b) -> true when two entries came through the same door (same map, within RADIUS).
function Wings.near(a, b)
  if type(a) ~= "table" or type(b) ~= "table" or a.map ~= b.map then return false end
  if not num(a.x) or not num(a.y) or not num(b.x) or not num(b.y) then return false end
  local dx, dy = a.x - b.x, a.y - b.y
  return math.sqrt(dx * dx + dy * dy) <= Wings.RADIUS
end

-- door(instanceID, pos, learned, now) -> wing key | nil
-- pos = { map, x, y, at } (the last outdoor sample). Nearest door of the same map within RADIUS.
function Wings.door(instanceID, pos, learned, now)
  if type(pos) ~= "table" or not num(pos.map) or not num(pos.x) or not num(pos.y) then return nil end
  if num(now) and num(pos.at) and now - pos.at > Wings.MAX_AGE then return nil end
  local best, bestD
  for _, d in ipairs(doorsOf(instanceID, learned)) do
    if d.map == pos.map then
      local dx, dy = d.x - pos.x, d.y - pos.y
      local dist = math.sqrt(dx * dx + dy * dy)
      if dist <= Wings.RADIUS and (not bestD or dist < bestD) then best, bestD = d.wing, dist end
    end
  end
  return best
end

-- learn(store, instanceID, wing, pos) -> true if stored. store = db.instanceTracker.doors.
function Wings.learn(store, instanceID, wing, pos)
  if type(store) ~= "table" or not num(instanceID) or type(wing) ~= "string" or wing == "" then return false end
  if type(pos) ~= "table" or not num(pos.map) or not num(pos.x) or not num(pos.y) then return false end
  store[instanceID] = type(store[instanceID]) == "table" and store[instanceID] or {}
  local d = store[instanceID][wing]
  if type(d) ~= "table" or d.map ~= pos.map or not num(d.x) or not num(d.y) then
    store[instanceID][wing] = { map = pos.map, x = pos.x, y = pos.y, n = 1 }
    return true
  end
  local n = math.min(num(d.n) and d.n or 1, Wings.LEARN_CAP - 1)
  d.x = (d.x * n + pos.x) / (n + 1)
  d.y = (d.y * n + pos.y) / (n + 1)
  d.n = n + 1
  return true
end

return Wings
