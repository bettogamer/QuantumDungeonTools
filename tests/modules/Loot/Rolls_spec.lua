-- tests/modules/Loot/Rolls_spec.lua -- wow/ layer of the Loot module (plan M3 F1): events -> model.
local wow = dofile("tests/wow_helper.lua")

local ADDON = "QuantumDungeonTools"
local LINK = "|cff1eff00|Hitem:2042:0:0|h[Cruel Barb]|h|r"

local function load(api)
  wow.installGlobals()
  local now = 100
  _G.GetTime = function() return now end
  _G.Enum = { EncounterLootDropRollState = { NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, Pass = 5 } }
  _G.GetLootRollItemLink = function() return LINK end
  _G.GetLootRollItemInfo = function() return 1234, "Cruel Barb", 1, 2, false end
  _G.GetLootRollTimeLeft = function() return 42000 end
  _G.GetActiveLootRollIDs = function() return api.active or {} end
  _G.C_LootHistory = {
    GetSortedInfoForDrop = function() return api.info end,
    GetInfoForEncounter = function() return api.encounter end,
  }
  local ns = wow.newNS()
  ns.issecretvalue = api.isSecret or function() return false end
  ns.issecrettable = function() return false end
  ns.db = { loot = { enabled = true, linger = 10 } }
  wow.loadModule("QuantumDungeonTools/modules/Loot/core/Roll.lua", ADDON, ns)
  wow.loadModule("QuantumDungeonTools/modules/Loot/wow/Rolls.lua", ADDON, ns)
  ns.LootRolls:Init()
  local frame = wow._frames[#wow._frames]
  return ns, frame, function(t) now = t end
end

describe("LootRolls (capa wow/)", function()
  it("START_LOOT_ROLL + LOOT_HISTORY_UPDATE_DROP llenan el modelo y avisan a los suscriptores", function()
    local api = {
      info = { itemHyperlink = LINK, rollInfos = {
        { playerName = "Brakka", playerClass = "WARRIOR", state = 0, roll = 87, isWinner = true },
        { playerName = "Vaal Kast", playerClass = "MAGE", state = 3, isSelf = true },
      } },
      encounter = { encounterName = "Mutanus" },
    }
    local ns, frame = load(api)
    local seen = {}
    ns.LootRolls:OnChange(function(why) seen[#seen + 1] = why end)
    frame:_fire("START_LOOT_ROLL", 7, 60000)
    frame:_fire("LOOT_HISTORY_UPDATE_DROP", 3, 1)
    local d = ns.LootRolls.store.drops[1]
    assert_eq(d.name, "Cruel Barb")
    assert_eq(d.endsAt, 160)
    assert_eq(d.encounterName, "Mutanus")
    assert_eq(d.winner.name, "Brakka")
    local s = ns.LootRoll.summary(d)
    assert_eq(s.myVote, "greed")
    assert_eq(table.concat(seen, ","), "start,history")
  end)

  it("CANCEL_LOOT_ROLL cierra la ventana sin borrar el objeto", function()
    local ns, frame = load({})
    frame:_fire("START_LOOT_ROLL", 7, 60000)
    frame:_fire("CANCEL_LOOT_ROLL", 7)
    assert_false(ns.LootRolls.store.drops[1].open)
    assert_eq(#ns.LootRolls.store.drops, 1)
  end)

  it("PLAYER_ENTERING_WORLD re-engancha las tiradas abiertas tras /reload", function()
    local ns, frame = load({ active = { 4, 5 } })
    frame:_fire("PLAYER_ENTERING_WORLD")
    assert_eq(#ns.LootRolls.store.drops, 2)
    assert_eq(ns.LootRolls.store.drops[1].endsAt, 142)
  end)

  it("sin C_LootHistory o con datos secretos no rompe", function()
    local api = { info = { itemHyperlink = LINK, rollInfos = { { playerName = "X", state = 0 } } } }
    local secret = wow.newFakeSecret()
    api.info.rollInfos[1].roll = secret
    api.isSecret = wow.isFakeSecret
    local ns, frame = load(api)
    frame:_fire("START_LOOT_ROLL", 7, 60000)
    frame:_fire("LOOT_HISTORY_UPDATE_DROP", 3, 1)
    assert_eq(ns.LootRolls.store.drops[1].rows[1].roll, nil)
    _G.C_LootHistory = nil
    frame:_fire("LOOT_HISTORY_UPDATE_DROP", 3, 2)
    assert_eq(#ns.LootRolls.store.pending, 0)
  end)

  it("un suscriptor que falla no corta a los demás", function()
    local ns, frame = load({})
    _G.geterrorhandler = function() return function() end end
    local ok = false
    ns.LootRolls:OnChange(function() error("boom") end)
    ns.LootRolls:OnChange(function() ok = true end)
    frame:_fire("START_LOOT_ROLL", 7, 60000)
    assert_true(ok)
    _G.geterrorhandler = nil
  end)
end)
