-- modules/InstanceTracker/core/Dungeons.lua -- PURE lookups over the generated DungeonData.
--
-- The lockout list (GetInstanceLockTimeRemainingEncounter) gives only localized names, in an
-- order that is not the route, and mixes rares with bosses (docs/11). This module answers, for
-- a boss name inside an instance: its route order and whether it is a rare. Names are English
-- in the data; `learned` (name -> encounterID, filled from ENCOUNTER_END by the wow/ layer)
-- covers other locales and names the data gets wrong.
local _, ns = ...

local Dungeons = {}
ns.InstanceDungeons = Dungeons

local byEncounter, byInstance -- built on first use

local function build()
  byEncounter, byInstance = {}, {}
  for _, d in ipairs(ns.InstanceDungeonData or {}) do
    local list = byInstance[d.instance]
    if not list then
      list = {}
      byInstance[d.instance] = list
    end
    for order, b in ipairs(d.bosses) do
      -- rare = "does not count" (rares, optionals and quest bosses alike, docs/16); kind tells
      -- the badge apart: nil for a real rare, "optional" or "quest".
      local kind = (b.optional and "optional") or (b.quest and "quest") or nil
      local info = { dungeon = d.key, order = order, rare = (b.rare or kind) and true or false,
        kind = kind, names = b.names }
      list[#list + 1] = info
      for _, id in ipairs(b.ids) do byEncounter[id] = info end
    end
  end
end

-- forEncounter(id) -> { dungeon, order, rare, kind, names } | nil
function Dungeons.forEncounter(id)
  if not byEncounter then build() end
  if type(id) ~= "number" then return nil end
  return byEncounter[id]
end

-- Lockout order of the dungeons whose wings share one lockout (docs/28): index i of
-- GetInstanceLockTimeRemainingEncounter -> encounterID. Measured in Forever 1.60.1 (enUS
-- SavedVariables, 2026-11-20): Vishas, Loksey, Herod, Fairbanks, Thalnos, Doan, Whitemane.
-- Fallback only (a client in another language, before ENCOUNTER_END taught us the names), and
-- only when the list has exactly this length.
Dungeons.LOCKOUT_ORDER = {
  [189] = { 444, 446, 448, 449, 445, 447, 450 },
}

-- find(instanceID, name, learned, index, size) -> { dungeon, order, rare, kind, names } | nil
-- A learned encounterID wins over the English names of the data; the lockout index is last.
function Dungeons.find(instanceID, name, learned, index, size)
  if not byEncounter then build() end
  if type(name) ~= "string" or name == "" then return nil end
  if type(learned) == "table" then
    local hit = Dungeons.forEncounter(learned[name])
    if hit then return hit end
  end
  for _, info in ipairs(byInstance[instanceID] or {}) do
    for _, n in ipairs(info.names) do
      if n == name then return info end
    end
  end
  local order = Dungeons.LOCKOUT_ORDER[instanceID]
  if order and type(index) == "number" and size == #order then
    return Dungeons.forEncounter(order[index])
  end
  return nil
end

-- hasWings(instanceID) -> true when several dungeon keys share this instanceID (Scarlet).
function Dungeons.hasWings(instanceID)
  if not byEncounter then build() end
  local seen, n = {}, 0
  for _, info in ipairs(byInstance[instanceID] or {}) do
    if not seen[info.dungeon] then
      seen[info.dungeon] = true
      n = n + 1
    end
  end
  return n > 1
end

-- Test hook: forget the index so a spec can swap ns.InstanceDungeonData.
function Dungeons._reset() byEncounter, byInstance = nil, nil end
