-- tests/modules/Loot/Settings_spec.lua -- PURE settings of the Loot page (plan M3 F5).
local helper = dofile("tests/helper.lua")

local ns = helper.newNS()
helper.loadModule("QuantumDungeonTools/modules/Loot/core/Roll.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/Loot/core/Settings.lua", "QuantumDungeonTools", ns)
local Roll, Settings = ns.LootRoll, ns.LootSettings

local WORDS = {
  after = { stay = "se pega al votar", line = "solo la línea", hide = "desaparece al votar" },
  result = "resultado %d s",
  extras = { both = "con spec y BOE", spec = "con spec", boe = "con BOE", none = "sin spec ni BOE" },
}

describe("LootSettings", function()
  it("valores por defecto del lienzo y campos aditivos sobre un db viejo de F1", function()
    local db = { enabled = true, linger = 20, list = "hover" }
    Roll.applyDefaults(db)
    assert_eq(db.linger, 20)
    assert_eq(db.afterVote, "stay")
    assert_eq(db.price, "vendor")
    assert_true(db.spec)
    assert_true(db.boe)
    assert_false(db.dungeonOnly)
  end)

  it("get: un valor desconocido o ausente se lee como el de por defecto", function()
    assert_eq(Settings.get({ linger = 7 }, "linger"), 10)
    assert_eq(Settings.get({ price = "auction" }, "price"), "auction")
    assert_eq(Settings.get({}, "spec"), true)
    assert_eq(Settings.get({ spec = false }, "spec"), false)
    assert_eq(Settings.get(nil, "list"), "hover")
  end)

  it("set: rechaza lo que no está en las opciones; los switches guardan booleano", function()
    local db = {}
    assert_false(Settings.set(db, "linger", 15))
    assert_eq(db.linger, nil)
    assert_true(Settings.set(db, "linger", 30))
    assert_true(Settings.set(db, "boe", nil))
    assert_eq(db.boe, false)
  end)

  it("cambiados, reset (el switch del módulo no se toca) y aviso de recarga", function()
    local db = { enabled = false }
    Roll.applyDefaults(db)
    assert_eq(Settings.changedCount(db), 0)
    Settings.set(db, "list", "always")
    Settings.set(db, "spec", false)
    assert_eq(Settings.changedCount(db), 2)
    assert_true(Settings.isChanged(db, "list"))
    Settings.reset(db)
    assert_eq(Settings.changedCount(db), 0)
    assert_false(db.enabled)
    assert_true(Settings.needsReload(true, db))
    assert_false(Settings.needsReload(false, db))
  end)

  it("resumen del plegable", function()
    local db = {}
    assert_eq(Settings.summary(db, WORDS), "se pega al votar · resultado 10 s · con spec y BOE")
    Settings.set(db, "spec", false)
    Settings.set(db, "afterVote", "hide")
    assert_eq(Settings.summary(db, WORDS), "desaparece al votar · resultado 10 s · con BOE")
    Settings.set(db, "boe", false)
    assert_eq(Settings.summary(db, WORDS), "desaparece al votar · resultado 10 s · sin spec ni BOE")
  end)
end)
