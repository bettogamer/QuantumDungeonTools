-- modules/Loot/core/Demo.lua -- PURE: "Try an example" for the Loot module (plan M3 F2).
--
-- A made-up group of 5 (the canvas names: Brakka, Isolde, Grimtusk, you, Celes) voting on one
-- item ("one") or on three at once ("many"). It drives a store of its OWN through the real
-- model (Roll.start / Roll.entryFrom / Roll.history), with history infos shaped like
-- C_LootHistory's, so the example exercises the same code a real roll does. rollIDs are
-- negative: they never collide with the game's.
local _, ns = ...
local Roll = ns.LootRoll

local Demo = {}
ns.LootDemo = Demo

Demo.NAMES = { "one", "many" }

local PLAYERS = {
  { playerName = "Brakka", playerClass = "WARRIOR" },
  { playerName = "Isolde", playerClass = "PALADIN" },
  { playerName = "Grimtusk", playerClass = "HUNTER" },
  { playerName = "Vaal Kast", playerClass = "MAGE", isSelf = true },
  { playerName = "Celes", playerClass = "PRIEST" },
}

local ITEMS = {
  { id = 5191, name = "Cruel Barb", icon = [[Interface\Icons\INV_Sword_04]] },
  { id = 5195, name = "Smelting Pants", icon = [[Interface\Icons\INV_Pants_03]] },
  { id = 5196, name = "Lavishly Jeweled Ring", icon = [[Interface\Icons\INV_Jewelry_Ring_03]] },
}

local S = Roll.STATES
local WAIT = 99   -- any state that is not a vote

local function link(item)
  return ("|cff1eff00|Hitem:%d::::::::|h[%s]|h|r"):format(item.id, item.name)
end

-- votes = { [playerIndex] = { state, roll, winner } }
local function info(item, votes, allPassed)
  local rolls = {}
  for i, p in ipairs(PLAYERS) do
    local v = votes[i] or {}
    rolls[i] = { playerName = p.playerName, playerClass = p.playerClass, isSelf = p.isSelf,
      state = v[1] or WAIT, roll = v[2], isWinner = v[3] }
  end
  return { itemHyperlink = link(item), rollInfos = rolls, allPassed = allPassed }
end

-- One item's script: a list of { at, votes } (cumulative), opened at `t`.
local function script(steps, slot, item, t, timeline)
  local rollID = -slot
  steps[#steps + 1] = { at = t, fn = function(store, now)
    Roll.start(store, rollID, { link = link(item), name = item.name, icon = item.icon, quality = 2 }, now, 60000)
  end }
  for _, s in ipairs(timeline) do
    steps[#steps + 1] = { at = t + s.at, fn = function(store, now)
      local e = Roll.entryFrom(-1, slot, info(item, s.votes, s.allPassed), "Example")
      Roll.history(store, e, now)
    end }
  end
end

local ONE = {
  { at = 0.1, votes = {} },
  { at = 1.2, votes = { { S.NeedMainSpec } } },
  { at = 2.2, votes = { { S.NeedMainSpec }, { S.Greed } } },
  { at = 3.2, votes = { { S.NeedMainSpec }, { S.Greed }, { S.Pass } } },
  { at = 4.5, votes = { { S.NeedMainSpec }, { S.Greed }, { S.Pass }, nil, { S.Greed } } },
  { at = 6.0, votes = { { S.NeedMainSpec }, { S.Greed }, { S.Pass }, { S.NeedOffSpec }, { S.Greed } } },
  { at = 8.0, votes = { { S.NeedMainSpec, 87, true }, { S.Greed }, { S.Pass }, { S.NeedOffSpec, 52 }, { S.Greed } } },
}

local MANY = {
  { -- Smelting Pants: still voting for a while
    { at = 0.1, votes = {} },
    { at = 2.0, votes = { { S.NeedMainSpec } } },
    { at = 5.0, votes = { { S.NeedMainSpec }, nil, { S.Greed } } },
    { at = 11.0, votes = { { S.NeedMainSpec, 61, true }, { S.Pass }, { S.Greed }, { S.Pass }, { S.Pass } } },
  },
  { -- Cruel Barb: you need it
    { at = 0.1, votes = {} },
    { at = 1.5, votes = { { S.NeedMainSpec }, { S.Greed }, { S.Pass } } },
    { at = 3.5, votes = { { S.NeedMainSpec }, { S.Greed }, { S.Pass }, { S.NeedMainSpec } } },
    { at = 9.0, votes = { { S.NeedMainSpec, 44 }, { S.Greed }, { S.Pass }, { S.NeedMainSpec, 90, true }, { S.Pass } } },
  },
  { -- Lavishly Jeweled Ring: everybody passes
    { at = 0.1, votes = {} },
    { at = 2.5, votes = { { S.Pass }, { S.Pass }, { S.Pass } } },
    { at = 7.0, votes = { { S.Pass }, { S.Pass }, { S.Pass }, { S.Pass }, { S.Pass } }, allPassed = true },
  },
}

-- A running example: { store, steps (sorted), next, t0, name }. nil for an unknown name.
function Demo.new(name, now)
  local steps = {}
  if name == "one" then
    script(steps, 1, ITEMS[1], 0, ONE)
  elseif name == "many" then
    local order = { 2, 1, 3 }   -- artboard LootVarios: Pants, Barb, Ring (top to bottom)
    for i, timeline in ipairs(MANY) do script(steps, i, ITEMS[order[i]], (i - 1) * 0.4, timeline) end
  else
    return nil
  end
  table.sort(steps, function(a, b) return a.at < b.at end)
  return { store = Roll.newStore(), steps = steps, next = 1, t0 = now, name = name }
end

-- Applies every step due at `now`. Returns true when something changed.
function Demo.advance(demo, now)
  local changed = false
  while demo.next <= #demo.steps and demo.steps[demo.next].at <= now - demo.t0 do
    demo.steps[demo.next].fn(demo.store, now)
    demo.next = demo.next + 1
    changed = true
  end
  return changed
end

-- Still frames for the page preview (plan M3 F5): which example, and how many seconds in.
-- "vote": 3 of 5 voted, two still choosing (artboard AppBotinPreview «Sin votar»).
-- "many": three items at once, 1-4 votes each, needs on two of them («Varios»).
Demo.PREVIEW = { vote = { "one", 3.5 }, many = { "many", 4.2 } }

-- The example `name` frozen `secs` seconds after it started (clock starts at 0).
function Demo.at(name, secs)
  local d = Demo.new(name, 0)
  if not d then return nil end
  Demo.advance(d, secs)
  d.now = secs
  return d
end

-- True once every step ran and nothing is left on screen.
function Demo.finished(demo)
  return demo.next > #demo.steps and #demo.store.drops == 0
end

return Demo
