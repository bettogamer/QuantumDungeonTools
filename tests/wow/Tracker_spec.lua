-- tests/wow/Tracker_spec.lua -- Instance Tracker (wow/) copy detection against a minimal mock.
-- Origin: CurseForge report 2026-11-20 on Excavation Site: Wetlands (2998): "it keeps resetting",
-- 481/10 instances per hour. Every cast with a different castGUID zoneUID started a new run and
-- counted one entry. The copy can only change across a loading screen (PLAYER_ENTERING_WORLD).
local wow = dofile("tests/wow_helper.lua")

local ADDON = "QuantumDungeonTools"
local IT = "QuantumDungeonTools/modules/InstanceTracker/"

local function setup()
  wow.installGlobals()
  local env = { clock = 1000000, inst = nil }
  _G.time = function() return env.clock end
  _G.GetInstanceInfo = function()
    local i = env.inst
    if not i then return "Wetlands", "none", 0, "", 5, 0, false, 0 end
    return i.name, "party", 1, i.diff or "Normal", 5, 0, false, i.id
  end
  _G.UnitXP = function() return 100 end
  _G.UnitXPMax = function() return 1000 end
  _G.UnitLevel = function() return 24 end
  _G.UnitFullName = function() return "Tester", "Realm" end
  _G.UnitExists = function() return false end
  _G.geterrorhandler = function() return function(e) error(e, 0) end end
  -- Lockout (env.lock = { names }, env.killed = { [name] = true }) and outdoor position (env.pos).
  _G.GetInstanceLockTimeRemaining = function()
    if not env.lock then return nil end
    local k = 0
    for _, n in ipairs(env.lock) do if env.killed and env.killed[n] then k = k + 1 end end
    return 0, false, #env.lock, k
  end
  _G.GetInstanceLockTimeRemainingEncounter = function(i)
    local n = env.lock and env.lock[i]
    return n, nil, n and env.killed and env.killed[n] or false
  end
  _G.C_Map = {
    GetBestMapForUnit = function() return env.pos and env.pos.map end,
    GetPlayerMapPosition = function()
      local p = env.pos
      return p and { GetXY = function() return p.x, p.y end }
    end,
  }

  local ns = wow.newNS()
  ns.issecretvalue = function() return false end
  for _, f in ipairs({ "QuantumDungeonTools/core/Format.lua", IT .. "core/Run.lua", IT .. "core/Records.lua",
    IT .. "core/History.lua", IT .. "core/Hourly.lua", IT .. "core/ChatParse.lua", IT .. "core/Guid.lua",
    IT .. "core/DungeonData.lua", IT .. "core/Dungeons.lua", IT .. "core/Wings.lua", IT .. "core/Detail.lua",
    IT .. "wow/Tracker.lua" }) do
    wow.loadModule(f, ADDON, ns)
  end
  ns.db = { instanceTracker = { history = {}, records = {}, trash = {}, hourly = {}, unstableCopy = {} } }
  local T = ns.InstanceTracker
  T:Init()
  local frame = wow._frames[#wow._frames]

  function env.enter(id, name) env.inst = { id = id, name = name }; frame:_fire("PLAYER_ENTERING_WORLD") end
  function env.leave() env.inst = nil; frame:_fire("PLAYER_ENTERING_WORLD") end
  function env.reload() frame:_fire("PLAYER_ENTERING_WORLD", false, true) end
  function env.cast(zoneUID)
    local guid = "Cast-3-6831-" .. env.inst.id .. "-" .. zoneUID .. "-1026-F53E335783"
    frame:_fire("UNIT_SPELLCAST_SENT", "player", nil, guid)
  end
  function env.hourCount() return T:HourSnapshot().count end
  env.T, env.ns, env.frame = T, ns, frame
  return env
end

describe("Tracker: copia por castGUID (wow/)", function()
  it("Excavation Site: un zoneUID distinto en cada cast no reinicia la run ni cuenta entradas", function()
    local env = setup()
    env.enter(2998, "Excavation Site: Wetlands")
    local run = env.T.run
    for z = 1, 20 do env.cast(tostring(z)) end
    assert_true(env.T.run == run, "la run es la misma: no se reinicia en cada cast")
    assert_eq(env.hourCount(), 1, "una sola entrada en la hora")
    assert_eq(env.ns.db.instanceTracker.unstableCopy[2998], true, "la mazmorra queda marcada")
  end)

  it("mazmorra marcada: al volver a entrar, otro zoneUID no abre run nueva", function()
    local env = setup()
    env.ns.db.instanceTracker.unstableCopy[2998] = true
    env.enter(2998, "Excavation Site: Wetlands")
    env.cast("1")
    local run = env.T.run
    env.leave()
    env.clock = env.clock + 60
    env.enter(2998, "Excavation Site: Wetlands")
    env.cast("2")
    env.cast("3")
    assert_true(env.T.run == run, "se reanuda la misma run")
    assert_eq(env.hourCount(), 1)
  end)

  it("mazmorra normal: tras una pantalla de carga, otro zoneUID sí es otra copia", function()
    local env = setup()
    env.enter(2999, "Ruins of Lordaeron")
    env.cast("5"); env.cast("5")
    local run = env.T.run
    assert_eq(env.hourCount(), 1)
    env.leave()
    env.clock = env.clock + 60
    env.enter(2999, "Ruins of Lordaeron")
    env.cast("6")
    assert_true(env.T.run ~= run, "copia del líder o reset: run nueva")
    assert_eq(env.T.run.copy, "6")
    assert_eq(env.hourCount(), 2)
    assert_eq(env.ns.db.instanceTracker.unstableCopy[2999], nil, "no se marca como inestable")
  end)

  it("mazmorra normal: volver a la misma copia no cuenta otra entrada", function()
    local env = setup()
    env.enter(2999, "Ruins of Lordaeron")
    env.cast("5")
    local run = env.T.run
    env.leave()
    env.clock = env.clock + 60
    env.enter(2999, "Ruins of Lordaeron")
    env.cast("5")
    assert_true(env.T.run == run)
    assert_eq(env.hourCount(), 1)
  end)

  -- Measured 2026-11-20 in Ruins of Lordaeron: zoneUID 5045554 before /reload, 2556610 after.
  it("un /reload dentro cambia el zoneUID: se adopta, sin run nueva ni entrada", function()
    local env = setup()
    env.enter(2999, "Ruins of Lordaeron")
    env.cast("5045554")
    local run = env.T.run
    env.reload()
    env.cast("2556610")
    env.cast("2556610")
    assert_true(env.T.run == run, "la run sigue tras el reload")
    assert_eq(env.T.run.copy, "2556610", "la copia adopta el zoneUID nuevo")
    assert_eq(env.hourCount(), 1)
    assert_eq(env.ns.db.instanceTracker.hourly[1].copy, "2556610", "la entrada también")
    assert_eq(env.ns.db.instanceTracker.unstableCopy[2999], nil)
    -- out and back into the same copy (new zoneUID kept): still one entry
    env.leave()
    env.clock = env.clock + 60
    env.enter(2999, "Ruins of Lordaeron")
    env.cast("2556610")
    assert_true(env.T.run == run)
    assert_eq(env.hourCount(), 1)
  end)

  it("tras el reload, otro zoneUID a mitad de estancia sí marca la mazmorra", function()
    local env = setup()
    env.enter(2998, "Excavation Site: Wetlands")
    env.cast("1")
    env.reload()
    env.cast("2")
    env.cast("3")
    assert_eq(env.ns.db.instanceTracker.unstableCopy[2998], true)
    assert_eq(env.hourCount(), 1)
  end)

  it("ZONE_CHANGED_NEW_AREA dentro no abre run ni cuenta entrada aunque cambie el instanceID", function()
    local env = setup()
    env.enter(2998, "Excavation Site: Wetlands")
    local run = env.T.run
    for i = 1, 10 do
      env.inst = { id = (i % 2 == 0) and 2998 or 4000, name = "Excavation Site: Wetlands" }
      env.frame:_fire("ZONE_CHANGED_NEW_AREA")
    end
    assert_true(env.T.run == run, "la run no se reinicia al cruzar subzonas")
    assert_eq(env.hourCount(), 1)
  end)
  it("el reloj de la run arranca con el primer combate dentro, no al entrar", function()
    local env = setup()
    env.enter(2999, "Ruins of Lordaeron")
    env.clock = env.clock + 240            -- waiting for the group inside
    assert_eq(env.T.run:elapsed(), 0)
    env.frame:_fire("PLAYER_REGEN_DISABLED")
    env.clock = env.clock + 30
    assert_eq(env.T.run:elapsed(), 30)
  end)

  it("si se pierde el combate, la primera muerte arranca el reloj", function()
    local env = setup()
    env.enter(2999, "Ruins of Lordaeron")
    env.clock = env.clock + 100
    env.frame:_fire("PARTY_KILL")
    assert_true(not env.T.run:isWaiting())
  end)
end)

-- Scarlet Monastery (docs/28): one run per wing. Owner run 2026-11-20: Graveyard then Library in
-- one copy, the lockout listed the 7 bosses of the 4 wings and the run never finished.
local SCARLET = { "Interrogator Vishas", "Houndmaster Loksey", "Herod", "High Inquisitor Fairbanks",
  "Bloodmage Thalnos", "Arcanist Doan", "High Inquisitor Whitemane" }

local function scarlet()
  local env = setup()
  env.lock = SCARLET
  env.ns.L = { IT_WING_NAME = "%s: %s", IT_WINGS = { ScarletMonasteryLibrary = "Library",
    ScarletMonasteryArmory = "Armory", ScarletMonasteryGraveyard = "Graveyard" } }
  function env.at(x, y) env.pos = { map = 1420, x = x, y = y }; env.T:SampleOutdoor() end
  function env.kill(id, name)
    env.frame:_fire("ENCOUNTER_END", id, name, 1, 5, 1)
    wow.drainTimers()
  end
  return env
end

local function bossNames(run)
  local out = {}
  for _, b in ipairs(run.bosses) do out[#out + 1] = b.name end
  return table.concat(out, ",")
end

describe("Tracker: alas de Scarlet Monastery (wow/)", function()
  it("la puerta de la Library da el ala; sus 2 jefes cierran la run", function()
    local env = scarlet()
    env.at(0.8535, 0.3239)
    env.enter(189, "Scarlet Monastery")
    local run = env.T.run
    assert_eq(run.wing, "ScarletMonasteryLibrary")
    assert_eq(run.name, "Scarlet Monastery: Library")
    assert_eq(bossNames(run), "Houndmaster Loksey,Arcanist Doan")
    env.kill(446, "Houndmaster Loksey")
    assert_eq(run.wingSure, true)
    env.kill(447, "Arcanist Doan")
    assert_true(run:isFinished(), "Library terminada con 2/2")
    assert_eq(env.ns.db.instanceTracker.history[1].wing, "ScarletMonasteryLibrary")
  end)

  it("otra puerta sin aprender: run nueva; Herod fija el Armory, aprende la puerta y la termina", function()
    local env = scarlet()
    env.at(0.8535, 0.3239)
    env.enter(189, "Scarlet Monastery")
    env.kill(446, "Houndmaster Loksey")
    local lib = env.T.run
    env.leave()
    env.clock = env.clock + 60
    env.at(0.8580, 0.3150)
    env.enter(189, "Scarlet Monastery")
    local run = env.T.run
    assert_true(run ~= lib, "otra puerta = otra run")
    assert_eq(run.wing, nil, "puerta desconocida: ala pendiente")
    assert_false(run:isFinished())
    env.kill(448, "Herod")
    assert_eq(run.wing, "ScarletMonasteryArmory")
    assert_true(run:isFinished(), "Armory: 1/1")
    local door = env.ns.db.instanceTracker.doors[189].ScarletMonasteryArmory
    assert_eq(door.x, 0.8580)
    -- Next time that door says Armory before any boss.
    env.leave()
    env.clock = env.clock + 3600
    env.at(0.8581, 0.3151)
    env.enter(189, "Scarlet Monastery")
    assert_eq(env.T.run.wing, "ScarletMonasteryArmory")
  end)

  it("misma estancia: un jefe de otra ala abre su propia run sin contar otra entrada", function()
    local env = scarlet()
    env.enter(189, "Scarlet Monastery")   -- no outdoor sample: wing unknown
    assert_eq(env.T.run:total(), 7)
    env.kill(444, "Interrogator Vishas")
    local gy = env.T.run
    assert_eq(gy.wing, "ScarletMonasteryGraveyard")
    assert_eq(bossNames(gy), "Interrogator Vishas,Bloodmage Thalnos")
    env.kill(446, "Houndmaster Loksey")
    local lib = env.T.run
    assert_true(lib ~= gy)
    assert_eq(lib.wing, "ScarletMonasteryLibrary")
    assert_eq(env.ns.db.instanceTracker.history[1].wing, "ScarletMonasteryGraveyard", "la del cementerio al historial")
    assert_eq(env.hourCount(), 1)
  end)

  it("el mensaje de reset usa el nombre de la instancia, no el del ala", function()
    local env = scarlet()
    _G.INSTANCE_RESET_SUCCESS = "%s has been reset."
    env.at(0.8535, 0.3239)
    env.enter(189, "Scarlet Monastery")
    env.leave()
    env.frame:_fire("CHAT_MSG_SYSTEM", "Scarlet Monastery has been reset.")
    assert_eq(env.T.run, nil)
  end)
end)
