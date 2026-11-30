-- tests/modules/Loot/View_spec.lua -- PURE view and example of the Loot panels (plan M3 F2).
local helper = dofile("tests/helper.lua")

local ns = helper.newNS()
helper.loadModule("QuantumDungeonTools/core/Brand.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/core/Style.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/Loot/core/Roll.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/Loot/core/Style.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/Loot/core/View.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/Loot/core/Demo.lua", "QuantumDungeonTools", ns)
local View, Demo, S = ns.LootView, ns.LootDemo, ns.LootStyle

local WORDS = { you = "Tú", main = "Principal", off = "Secundaria" }

describe("LootView", function()
  it("expanded: siempre con un objeto; con varios solo con el ratón o en «siempre»", function()
    assert_true(View.expanded("hover", 1, false))
    assert_false(View.expanded("hover", 2, false))
    assert_true(View.expanded("hover", 2, true))
    assert_true(View.expanded("always", 3, false))
  end)

  it("fila: «—» sin tirada, «Tú» por isSelf, spec solo con Necesidad, atenuada si elige", function()
    local r = View.row({ name = "Vaal Kast", vote = "need", spec = "off", me = true }, WORDS)
    assert_eq(r.roll, "—")
    assert_eq(r.rollTone, "muted")
    assert_eq(r.name, "Tú")
    assert_eq(r.spec, "Secundaria")
    assert_false(r.dim)
    local w = View.row({ name = "Celes", vote = "wait" }, WORDS)
    assert_true(w.dim)
    assert_eq(w.spec, nil)
    local g = View.row({ name = "Isolde", vote = "greed", spec = "main", roll = 40 }, WORDS)
    assert_eq(g.spec, nil)
    assert_eq(g.roll, "40")
    assert_eq(g.rollTone, "text")
    assert_eq(View.row({ name = "B", vote = "need", roll = 87, winner = true }).rollTone, "ahead")
  end)

  it("panel: «Votos n/total» y recorte a maxRows", function()
    local drop = { rows = {
      { name = "A", vote = "need" }, { name = "B", vote = "pass" }, { name = "C", vote = "wait" },
    } }
    local p = View.panel(drop, WORDS, 2)
    assert_eq(p.votes, "2/3")
    assert_eq(p.need, 1)
    assert_eq(#p.rows, 2)
    assert_eq(p.hidden, 1)
  end)

  it("cada voto tiene icono y color", function()
    for _, v in ipairs({ "need", "greed", "pass", "wait" }) do
      assert_true(S.VOTE_ICON[v] ~= nil)
      assert_true(S.VOTE_COLOR[v] ~= nil)
    end
  end)
end)

describe("LootDemo", function()
  it("«one»: abre el objeto, llegan los votos y termina con Brakka 87", function()
    local d = Demo.new("one", 0)
    assert_true(Demo.advance(d, 0))
    assert_eq(#d.store.drops, 1)
    assert_true(d.store.drops[1].rollID < 0)
    Demo.advance(d, 4.6)
    local p = View.panel(d.store.drops[1], WORDS)
    assert_eq(p.votes, "4/5")
    Demo.advance(d, 8.0)
    local drop = d.store.drops[1]
    assert_eq(drop.winner.name, "Brakka")
    assert_eq(drop.winner.roll, 87)
    assert_eq(ns.LootRoll.summary(drop).myVote, "need")
  end)

  it("«many»: tres objetos en el orden del lienzo, el anillo acaba en «todos pasaron»", function()
    local d = Demo.new("many", 0)
    Demo.advance(d, 1)
    assert_eq(#d.store.drops, 3)
    assert_eq(d.store.drops[1].name, "Smelting Pants")
    assert_eq(d.store.drops[2].name, "Cruel Barb")
    Demo.advance(d, 20)
    assert_true(d.store.drops[3].allPassed)
    assert_false(Demo.finished(d))
    ns.LootRoll.expire(d.store, 40, 10)
    assert_true(Demo.finished(d))
  end)

  it("nombre desconocido: nil", function()
    assert_eq(Demo.new("nope", 0), nil)
  end)
end)
