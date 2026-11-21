-- tests/modules/InstanceTracker/Wings_spec.lua -- Scarlet Monastery: one run per wing (docs/28).
-- Origin: owner run 2026-11-20. Graveyard then Library in one copy; the lockout listed the 7
-- bosses of the 4 wings (k=0/7) and the run never finished.
local helper = dofile("tests/helper.lua")

local ns = helper.newNS()
for _, f in ipairs({ "core/DungeonData.lua", "core/Dungeons.lua", "core/Wings.lua", "core/Run.lua",
  "core/Records.lua", "core/History.lua" }) do
  helper.loadModule("QuantumDungeonTools/modules/InstanceTracker/" .. f, "QuantumDungeonTools", ns)
end
local Dungeons, Wings, Run = ns.InstanceDungeons, ns.InstanceWings, ns.InstanceRun
local Records, History = ns.InstanceRecords, ns.InstanceHistory

-- The lockout of Scarlet as measured (SavedVariables :5193), in its own order.
local LOCKOUT = { "Interrogator Vishas", "Houndmaster Loksey", "Herod", "High Inquisitor Fairbanks",
  "Bloodmage Thalnos", "Arcanist Doan", "High Inquisitor Whitemane" }

local function lockout(killed, names)
  killed = killed or {}
  local list = {}
  for i, n in ipairs(names or LOCKOUT) do
    list[i] = { name = n, killed = killed[n] == true, index = i, size = #LOCKOUT }
  end
  return list
end

local function newRun(clock)
  clock = clock or { t = 1000 }
  return Run.new({ instanceID = 189, name = "Scarlet Monastery", difficulty = "Normal" }, {
    now = function() return clock.t end,
    resolve = function(id, name, index, size) return Dungeons.find(id, name, nil, index, size) end,
    hasWings = Dungeons.hasWings,
  }), clock
end

local function names(run)
  local out = {}
  for _, b in ipairs(run.bosses) do out[#out + 1] = b.name end
  return table.concat(out, ",")
end

describe("Dungeons: alas que comparten instancia", function()
  it("Scarlet (189) tiene alas; Ruins of Lordaeron no", function()
    assert_true(Dungeons.hasWings(189))
    assert_false(Dungeons.hasWings(2999))
  end)

  it("cada jefe sabe su ala", function()
    assert_eq(Dungeons.find(189, "Herod").dungeon, "ScarletMonasteryArmory")
    assert_eq(Dungeons.forEncounter(447).dungeon, "ScarletMonasteryLibrary")
    assert_eq(Dungeons.forEncounter(2779).dungeon, "ScarletMonasteryGraveyard")
  end)

  it("otro idioma: la posición en el lockout resuelve el jefe, solo con la longitud medida", function()
    assert_eq(Dungeons.find(189, "Arcanista Doan", nil, 6, 7).dungeon, "ScarletMonasteryLibrary")
    assert_eq(Dungeons.find(189, "Arcanista Doan", nil, 6, 8), nil)
    assert_eq(Dungeons.find(189, "Arcanista Doan"), nil)
  end)
end)

describe("Wings: puertas", function()
  local LIB = { map = 1420, x = 0.8535, y = 0.3239 }

  it("la semilla de la Library reconoce su puerta y no la de al lado", function()
    assert_eq(Wings.door(189, LIB), "ScarletMonasteryLibrary")
    assert_eq(Wings.door(189, { map = 1420, x = 0.8480, y = 0.3037 }), "ScarletMonasteryGraveyard")
    assert_eq(Wings.door(189, { map = 1420, x = 0.8600, y = 0.3239 }), nil)
    assert_eq(Wings.door(189, { map = 1, x = 0.8535, y = 0.3239 }), nil, "otro mapa")
  end)

  it("una muestra vieja no vale", function()
    assert_eq(Wings.fresh({ map = 1420, x = 0.5, y = 0.5, at = 100 }, 100 + Wings.MAX_AGE + 1), nil)
    assert_true(Wings.fresh({ map = 1420, x = 0.5, y = 0.5, at = 100 }, 120) ~= nil)
  end)

  it("aprende una puerta nueva y la usa; promedia las siguientes", function()
    local store = {}
    local armory = { map = 1420, x = 0.8560, y = 0.3150 }
    assert_eq(Wings.door(189, armory, store), nil)
    assert_true(Wings.learn(store, 189, "ScarletMonasteryArmory", armory))
    assert_eq(Wings.door(189, armory, store), "ScarletMonasteryArmory")
    Wings.learn(store, 189, "ScarletMonasteryArmory", { map = 1420, x = 0.8570, y = 0.3150 })
    assert_eq(store[189].ScarletMonasteryArmory.n, 2)
    assert_true(math.abs(store[189].ScarletMonasteryArmory.x - 0.8565) < 1e-9)
  end)

  it("lo aprendido manda sobre la semilla de la misma ala", function()
    local store = { [189] = { ScarletMonasteryLibrary = { map = 1420, x = 0.70, y = 0.70, n = 1 } } }
    assert_eq(Wings.door(189, LIB, store), nil)
    assert_eq(Wings.door(189, { map = 1420, x = 0.70, y = 0.70 }, store), "ScarletMonasteryLibrary")
  end)
end)

describe("Run: una run por ala", function()
  it("sin ala: enseña todo el lockout pero no termina nunca", function()
    local run = newRun()
    run:setBosses(lockout())
    assert_eq(run:total(), 7)
    run:markKilled("Herod")
    assert_false(run:isFinished())
  end)

  it("con el ala: solo sus jefes, y termina al matarlos", function()
    local run = newRun()
    assert_true(run:setWing("ScarletMonasteryGraveyard", true, "Scarlet Monastery: Graveyard"))
    run:setBosses(lockout())
    assert_eq(names(run), "Interrogator Vishas,Bloodmage Thalnos")
    assert_eq(run.name, "Scarlet Monastery: Graveyard")
    assert_eq(run.instanceName, "Scarlet Monastery")
    run:markKilled("Interrogator Vishas")
    assert_false(run:isFinished())
    run:markKilled("Bloodmage Thalnos")
    assert_true(run:isFinished())
  end)

  it("Armory: Herod solo cierra la run", function()
    local run = newRun()
    run:setWing("ScarletMonasteryArmory", true)
    run:setBosses(lockout())
    assert_eq(run:total(), 1)
    run:markKilled("Herod")
    assert_true(run:isFinished())
  end)

  it("la lista llega antes que el ala: al saberla se queda solo con la suya", function()
    local run = newRun()
    run:setBosses(lockout())
    run:setWing("ScarletMonasteryLibrary", true)
    assert_eq(names(run), "Houndmaster Loksey,Arcanist Doan")
    run:markKilled("Houndmaster Loksey")
    run:setBosses(lockout({ ["Houndmaster Loksey"] = true }))
    run:markKilled("Arcanist Doan")
    assert_true(run:isFinished())
  end)

  it("un ala probable (la puerta) se corrige; una segura no cambia", function()
    local run = newRun()
    run:setWing("ScarletMonasteryLibrary", false)
    run:setBosses(lockout())
    assert_true(run:setWing("ScarletMonasteryGraveyard", true))
    run:setBosses(lockout())
    assert_eq(names(run), "Interrogator Vishas,Bloodmage Thalnos")
    assert_false(run:setWing("ScarletMonasteryLibrary", true))
    assert_eq(run.wing, "ScarletMonasteryGraveyard")
  end)

  it("otro idioma: filtra por la posición en el lockout", function()
    local run = newRun()
    run:setWing("ScarletMonasteryLibrary", true)
    local es = { "Interrogador Vishas", "Maestro de canes Loksey", "Herod", "Alto inquisidor Fairbanks",
      "Mago sangriento Thalnos", "Arcanista Doan", "Alta inquisidora Melenablanca" }
    run:setBosses(lockout(nil, es))
    assert_eq(names(run), "Maestro de canes Loksey,Arcanista Doan")
  end)

  it("el reset del lockout se mide sobre la lista ENTERA, no la del ala", function()
    local run = newRun()
    run:setWing("ScarletMonasteryLibrary", true)
    run:setBosses(lockout({ ["Interrogator Vishas"] = true, ["Bloodmage Thalnos"] = true }))
    assert_eq(run.lockKilled, 2)
    assert_false(run:lockoutWasReset(lockout({ ["Interrogator Vishas"] = true, ["Bloodmage Thalnos"] = true })))
    assert_true(run:lockoutWasReset(lockout()))
  end)

  it("el ala sobrevive a toTable/fromTable", function()
    local run = newRun()
    run:setWing("ScarletMonasteryCathedral", true, "Scarlet Monastery: Cathedral")
    run.entryPos = { map = 1420, x = 0.85, y = 0.31 }
    run:setBosses(lockout())
    local back = Run.fromTable(run:toTable(), {
      resolve = function(id, name, i, n) return Dungeons.find(id, name, nil, i, n) end,
      hasWings = Dungeons.hasWings })
    assert_eq(back.wing, "ScarletMonasteryCathedral")
    assert_eq(back.wingSure, true)
    assert_eq(back.instanceName, "Scarlet Monastery")
    assert_eq(back.entryPos.x, 0.85)
    assert_eq(names(back), "High Inquisitor Fairbanks,High Inquisitor Whitemane")
  end)
end)

describe("Records/History: un ala es una mazmorra propia", function()
  it("claves de récord, trash e historial separadas por ala", function()
    local lib = { instanceID = 189, difficulty = "Normal", wing = "ScarletMonasteryLibrary" }
    local plain = { instanceID = 2999, difficulty = "Normal" }
    assert_eq(Records.key(lib), "189:ScarletMonasteryLibrary|Normal")
    assert_eq(Records.key(plain), "2999|Normal")
    assert_eq(Records.trashKey(lib), "189:ScarletMonasteryLibrary")
    assert_eq(Records.trashKey(plain), 2999)
    assert_eq(History.dungeonKey(lib), "189:ScarletMonasteryLibrary")
    assert_eq(History.dungeonKey(plain), "2999")
  end)
end)
