-- tests/modules/Loot/Roll_spec.lua -- PURE model of the Loot module (plan M3 F1).
local helper = dofile("tests/helper.lua")

local ns = helper.newNS()
helper.loadModule("QuantumDungeonTools/modules/Loot/core/Roll.lua", "QuantumDungeonTools", ns)
local Roll = ns.LootRoll

local LINK = "|cff1eff00|Hitem:2042:0:0|h[Cruel Barb]|h|r"
local LINK2 = "|cnIQ2:|Hitem:6084:0:0|h[Smelting Pants]|h|r"

local function ri(name, state, roll, extra)
  local t = { playerName = name, playerClass = "WARRIOR", state = state, roll = roll }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end

local function info(link, rolls, extra)
  local t = { itemHyperlink = link, rollInfos = rolls }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end

describe("LootRoll: votos y orden", function()
  it("voteOf traduce los estados del juego (Transmog cuenta como Necesidad sin spec)", function()
    assert_eq(Roll.voteOf(0), "need")
    assert_eq(select(2, Roll.voteOf(0)), "main")
    assert_eq(select(2, Roll.voteOf(1)), "off")
    assert_eq(Roll.voteOf(2), "need")
    assert_eq(select(2, Roll.voteOf(2)), nil)
    assert_eq(Roll.voteOf(3), "greed")
    assert_eq(Roll.voteOf(5), "pass")
    assert_eq(Roll.voteOf(4), "wait")
    assert_eq(Roll.voteOf(nil), "wait")
  end)

  it("voteOf usa el Enum vivo si se le pasa", function()
    local states = { NeedMainSpec = 10, NeedOffSpec = 11, Transmog = 12, Greed = 13, Pass = 15 }
    assert_eq(Roll.voteOf(13, states), "greed")
    assert_eq(Roll.voteOf(3, states), "wait")
  end)

  it("ordena: ganador, Necesidad principal, secundaria, Codicia, Pasar, eligiendo; tirada y nombre", function()
    local rows = {
      { name = "Celes", vote = "wait" },
      { name = "Grimtusk", vote = "pass", roll = 99 },
      { name = "Isolde", vote = "greed", roll = 40 },
      { name = "Tu", vote = "need", spec = "off", roll = 90 },
      { name = "Brakka", vote = "need", spec = "main", roll = 30 },
      { name = "Abel", vote = "need", spec = "main", roll = 30 },
      { name = "Zed", vote = "greed", roll = 80, winner = true },
    }
    Roll.sortRows(rows)
    local names = {}
    for i, r in ipairs(rows) do names[i] = r.name end
    assert_eq(table.concat(names, ","), "Zed,Abel,Brakka,Tu,Isolde,Grimtusk,Celes")
  end)

  it("itemIDFromLink lee enlaces clásicos y los de Forever (|cnIQ)", function()
    assert_eq(Roll.itemIDFromLink(LINK), 2042)
    assert_eq(Roll.itemIDFromLink(LINK2), 6084)
    assert_eq(Roll.itemIDFromLink("no link"), nil)
    assert_eq(Roll.itemIDFromLink(nil), nil)
  end)
end)

describe("LootRoll: ventana del juego e historial", function()
  it("history antes que la ventana: queda pendiente y se enlaza al llegar START_LOOT_ROLL", function()
    local store = Roll.newStore()
    local e = Roll.entryFrom(7, 1, info(LINK, { ri("Brakka", 0, nil) }))
    assert_eq(Roll.history(store, e, 100), nil)
    assert_eq(#store.pending, 1)
    local d = Roll.start(store, 55, { link = LINK, name = "Cruel Barb" }, 101, 60000)
    assert_eq(#store.pending, 0)
    assert_eq(d.key, "7:1")
    assert_eq(#d.rows, 1)
    assert_eq(d.endsAt, 161)
  end)

  it("ventana antes que history: se enlaza por itemID, el drop sin enlazar más antiguo", function()
    local store = Roll.newStore()
    local a = Roll.start(store, 1, { link = LINK }, 10, 60000)
    local b = Roll.start(store, 2, { link = LINK }, 11, 60000)
    local d = Roll.history(store, Roll.entryFrom(7, 1, info(LINK, {})), 12)
    assert_true(d == a)
    d = Roll.history(store, Roll.entryFrom(7, 2, info(LINK, {})), 12)
    assert_true(d == b)
    -- an update of a bound key goes to the same drop
    d = Roll.history(store, Roll.entryFrom(7, 1, info(LINK, { ri("Brakka", 3, nil) })), 13)
    assert_true(d == a)
    assert_eq(a.rows[1].vote, "greed")
  end)

  it("start dos veces con el mismo rollID (re-enganche tras /reload) no duplica", function()
    local store = Roll.newStore()
    Roll.start(store, 5, { link = LINK }, 1, 60000)
    Roll.start(store, 5, { link = LINK }, 30, 31000)
    assert_eq(#store.drops, 1)
    assert_eq(store.drops[1].endsAt, 61)
  end)

  it("ganador y todos pasaron marcan el fin; cancel solo cierra la ventana", function()
    local store = Roll.newStore()
    local d = Roll.start(store, 1, { link = LINK }, 0, 60000)
    Roll.cancel(store, 1)
    assert_false(d.open)
    assert_false(Roll.isDone(d))
    Roll.history(store, Roll.entryFrom(7, 1, info(LINK, {
      ri("Brakka", 0, 87, { isWinner = true }), ri("Isolde", 3, 40),
    })), 20)
    assert_true(Roll.isDone(d))
    assert_eq(d.winner.name, "Brakka")
    assert_eq(d.winner.roll, 87)

    local d2 = Roll.start(store, 2, { link = LINK2 }, 0, 60000)
    Roll.history(store, Roll.entryFrom(7, 2, info(LINK2, { ri("Isolde", 5, nil) }, { allPassed = true })), 21)
    assert_true(Roll.isDone(d2))
    assert_true(d2.allPassed)
  end)

  it("ganador que ya no está en las filas: sale de info.winner", function()
    local e = Roll.entryFrom(7, 1, info(LINK, {}, { winner = { playerName = "Ido", playerClass = "MAGE" } }))
    assert_eq(e.winner.name, "Ido")
  end)

  it("cancelAll cierra todas las ventanas", function()
    local store = Roll.newStore()
    Roll.start(store, 1, { link = LINK }, 0, 1000)
    Roll.start(store, 2, { link = LINK2 }, 0, 1000)
    Roll.cancelAll(store)
    assert_false(store.drops[1].open)
    assert_false(store.drops[2].open)
  end)
end)

describe("LootRoll: permanencia y último resultado", function()
  it("lo terminado se queda linger segundos y pasa a last (más nuevo primero)", function()
    local store = Roll.newStore()
    local d = Roll.start(store, 1, { link = LINK }, 0, 60000)
    Roll.history(store, Roll.entryFrom(7, 1, info(LINK, { ri("Brakka", 0, 87, { isWinner = true }) })), 50)
    assert_false(Roll.expire(store, 59, 10))
    assert_true(Roll.expire(store, 60, 10))
    assert_eq(#store.drops, 0)
    assert_true(store.last[1] == d)
  end)

  it("lo no terminado se descarta a los 300 s, sin pasar a last", function()
    local store = Roll.newStore()
    Roll.start(store, 1, { link = LINK }, 0, 60000)
    assert_false(Roll.expire(store, 299, 10))
    assert_true(Roll.expire(store, 300, 10))
    assert_eq(#store.last, 0)
  end)

  it("last guarda como mucho LAST_MAX y los pendientes caducan", function()
    local store = Roll.newStore()
    for i = 1, Roll.LAST_MAX + 3 do
      Roll.start(store, i, { link = LINK }, 0, 1000)
      Roll.history(store, Roll.entryFrom(7, i, info(LINK, {}, { allPassed = true })), 0)
    end
    Roll.expire(store, 100, 10)
    assert_eq(#store.last, Roll.LAST_MAX)
    Roll.history(store, Roll.entryFrom(9, 1, info(LINK2, {})), 100)
    Roll.expire(store, 100 + Roll.PENDING_TTL, 10)
    assert_eq(#store.pending, 0)
  end)
end)

describe("LootRoll: resumen", function()
  it("cuenta votos, faltan, Necesidad y tu voto (por isSelf, no por nombre)", function()
    local store = Roll.newStore()
    local d = Roll.start(store, 1, { link = LINK }, 0, 60000)
    Roll.history(store, Roll.entryFrom(7, 1, info(LINK, {
      ri("Brakka", 0, nil), ri("Vaal Kast", 1, nil, { isSelf = true }), ri("Isolde", 3, nil),
      ri("Grimtusk", 5, nil), ri("Celes", 9, nil),
    })), 1)
    local s = Roll.summary(d)
    assert_eq(s.total, 5)
    assert_eq(s.voted, 4)
    assert_eq(s.missing, 1)
    assert_eq(s.need, 2)
    assert_eq(s.greed, 1)
    assert_eq(s.pass, 1)
    assert_eq(s.myVote, "need")
    assert_eq(s.mySpec, "off")
    assert_false(s.done)
  end)

  it("sin datos no rompe", function()
    local s = Roll.summary(nil)
    assert_eq(s.total, 0)
  end)
end)

describe("LootRoll: secret values", function()
  it("un campo secreto cuenta como «sin dato» y no rompe la fila ni el orden", function()
    Roll.setSecretDetector(helper.isFakeSecret)
    local secret = helper.newFakeSecret
    local e = Roll.entryFrom(7, 1, info(LINK, {
      ri(secret(), 0, secret(), { isSelf = secret(), isWinner = secret() }),
      ri("Isolde", secret(), 40),
    }))
    assert_eq(#e.rows, 2)
    assert_eq(e.rows[1].name, nil)
    assert_eq(e.rows[1].roll, nil)
    assert_false(e.rows[1].me)
    assert_eq(e.rows[2].vote, "wait")
    Roll.setSecretDetector(nil)
  end)

  it("enlace, rollID o clave secretos: no hay drop ni entrada", function()
    Roll.setSecretDetector(helper.isFakeSecret)
    local store = Roll.newStore()
    assert_eq(Roll.start(store, helper.newFakeSecret(), { link = LINK }, 0, 1000), nil)
    assert_eq(Roll.entryFrom(7, helper.newFakeSecret(), info(LINK, {})), nil)
    local d = Roll.start(store, 3, { link = helper.newFakeSecret() }, 0, 1000)
    assert_eq(d.itemID, nil)
    Roll.setSecretDetector(nil)
  end)
end)

describe("LootRoll: ajustes", function()
  it("applyDefaults rellena sin pisar lo guardado", function()
    local db = { linger = 30 }
    Roll.applyDefaults(db)
    assert_eq(db.linger, 30)
    assert_eq(db.enabled, true)
  end)
end)
