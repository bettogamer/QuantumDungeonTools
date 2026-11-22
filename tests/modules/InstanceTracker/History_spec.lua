-- tests/modules/InstanceTracker/History_spec.lua -- PURE History tab model (plan M1 F6).
local helper = dofile("tests/helper.lua")

local ns = helper.newNS()
helper.loadModule("QuantumDungeonTools/core/Format.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/InstanceTracker/core/Run.lua", "QuantumDungeonTools", ns)
helper.loadModule("QuantumDungeonTools/modules/InstanceTracker/core/History.lua", "QuantumDungeonTools", ns)
local History = ns.InstanceHistory

local L = { today = "Hoy", yesterday = "Ayer",
            months = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic" } }

-- A saved run (Run:toTable shape) started at `at`, `len` seconds long (nil = unfinished).
local function saved(o)
  local at = o.at or 100000
  return { instanceID = o.id or 2999, name = o.name or "Ruins of Lordaeron", difficulty = o.diff or "Normal",
           startedAt = at, finishedAt = o.len and (at + o.len) or nil, endedAt = (not o.len) and (at + 600) or nil,
           pausedTotal = 0, deaths = o.deaths or 0, xp = o.xp or 0, copper = o.copper or 0,
           rep = o.rep, group = o.group, char = o.char, pb = o.pb, newRecord = o.newRecord, bosses = o.bosses or {},
           members = o.members, wing = o.wing, instanceName = o.instanceName, level = o.level, levels = o.levels }
end

describe("InstanceHistory", function()
  it("guarda 100 runs", function() assert_eq(History.MAX, 100) end)

  it("charName quita el reino", function()
    assert_eq(History.charName("Kael-Stormrage"), "Kael")
    assert_eq(History.charName("Kael"), "Kael")
    assert_eq(History.charName(nil), nil)
  end)

  it("options lista mazmorras, dificultades y personajes sin repetir, ordenados", function()
    local list = { saved({ char = "Kael-R" }), saved({ id = 36, name = "Deadmines", char = "Brenna-R" }),
                   saved({ diff = "Heroic", char = "Kael-R" }), saved({}) }
    local o = History.options(list)
    assert_eq(#o.dungeons, 2)
    assert_eq(o.dungeons[1].label, "Deadmines")
    assert_eq(o.dungeons[1].key, "36")
    assert_eq(#o.difficulties, 2)
    assert_eq(o.difficulties[1], "Heroic")
    assert_eq(#o.chars, 2)
    assert_eq(o.chars[1].label, "Brenna")
    assert_eq(o.chars[2].key, "Kael-R")
  end)

  it("filter combina mazmorra, dificultad y personaje; nil = todas; las runs sin char solo con Todos", function()
    local list = { saved({ char = "Kael-R" }), saved({ id = 36, name = "Deadmines", char = "Kael-R" }),
                   saved({ diff = "Heroic", char = "Brenna-R" }), saved({}) }
    assert_eq(#History.filter(list, {}), 4)
    assert_eq(#History.filter(list, { dungeon = "2999" }), 3)
    assert_eq(#History.filter(list, { dungeon = "2999", difficulty = "Normal" }), 2)
    assert_eq(#History.filter(list, { char = "Kael-R" }), 2)
    assert_eq(#History.filter(list, { dungeon = "2999", char = "Kael-R" }), 1)
    assert_eq(History.filter(list, { char = "Kael-R" })[2].name, "Deadmines")   -- keeps the order
  end)

  it("dateLabel dice Hoy / Ayer / día y mes", function()
    local now = os.time({ year = 2026, month = 11, day = 14, hour = 20, min = 0 })
    local today = os.time({ year = 2026, month = 11, day = 14, hour = 19, min = 42 })
    local yest = os.time({ year = 2026, month = 11, day = 13, hour = 22, min = 10 })
    local old = os.time({ year = 2026, month = 11, day = 10, hour = 20, min = 4 })
    assert_eq(History.dateLabel(today, now, os.date, L), "Hoy 19:42")
    assert_eq(History.dateLabel(yest, now, os.date, L), "Ayer 22:10")
    assert_eq(History.dateLabel(old, now, os.date, L), "10 nov 20:04")
    assert_eq(History.dateLabel(nil, now, os.date, L), History.DASH)
  end)

  it("row: récord, atrasada contra el récord, sin terminar y primera vez", function()
    local rec = History.row(saved({ len = 1791, newRecord = true, pb = { total = 1900 } }))
    assert_eq(rec.kind, "record")
    assert_eq(rec.time, "29:51")
    local behind = History.row(saved({ len = 1900, pb = { total = 1791 } }))
    assert_eq(behind.kind, "behind")
    assert_eq(behind.delta, "+1:49")
    local ahead = History.row(saved({ len = 1780, pb = { total = 1791 } }))
    assert_eq(ahead.kind, "ahead")
    local open = History.row(saved({}))
    assert_eq(open.kind, "unfinished")
    assert_eq(open.time, History.DASH)
    assert_eq(History.row(saved({ len = 2000 })).kind, "first")
  end)

  it("row: hora, personaje, compañeros (+N / solo) y ala aparte del nombre", function()
    local at = os.time({ year = 2026, month = 11, day = 21, hour = 18, min = 25 })
    local r = History.row(saved({ at = at, len = 1800, group = "Jun,Mira-Other,Tor", char = "Kael-R", deaths = 3 }),
      { date = os.date })
    assert_eq(r.hour, "18:55")
    assert_eq(r.party, 3)
    assert_eq(r.char, "Kael")
    assert_eq(r.deaths, 3)
    local bare = History.row(saved({ len = 1800 }))
    assert_eq(bare.party, 0)
    assert_eq(bare.char, nil)
    assert_eq(bare.hour, History.DASH)
    local wing = History.row(saved({ len = 900, name = "Scarlet Monastery: Library", instanceName = "Scarlet Monastery",
      wing = "ScarletMonasteryLibrary" }), { wings = { ScarletMonasteryLibrary = "Biblioteca" } })
    assert_eq(wing.dungeon, "Scarlet Monastery")
    assert_eq(wing.wing, "Biblioteca")
    assert_eq(History.row(saved({ len = 900 })).wing, nil)
  end)

  it("members: los guardados con clase y rol; las runs viejas, nombres del grupo y el jugador", function()
    local m = History.members(saved({ members = { { name = "Kael", class = "PALADIN", self = true },
      { name = "Tor", class = "WARRIOR", role = "TANK", race = "Human", sex = 2 } } }))
    assert_eq(#m, 2)
    assert_eq(m[1].self, true)
    assert_eq(m[2].role, "TANK")
    assert_eq(m[2].bare, nil)
    local old = History.members(saved({ group = "Ann,Bob", char = "Kael-R" }))
    assert_eq(#old, 3)
    assert_eq(old[1].name, "Ann")
    assert_eq(old[1].bare, true)
    assert_eq(old[3].self, true)
    assert_eq(#History.members(saved({})), 0)
  end)

  it("summary: completas e incompletas, media y mejor solo de las terminadas", function()
    local s = History.summary({ saved({ len = 1800 }), saved({ len = 2000 }), saved({}) })
    assert_eq(s.count, 3)
    assert_eq(s.done, 2)
    assert_eq(s.unfinished, 1)
    assert_eq(s.mean, 1900)
    assert_eq(s.best, 1800)
    local empty = History.summary({})
    assert_eq(empty.count, 0)
    assert_eq(empty.mean, nil)
  end)

  it("columns: hora fija, el resto por fr, gap y padding (6 columnas)", function()
    local cols = History.columns(800, 12, 6)
    assert_eq(#cols, 6)
    assert_eq(cols[1].x, 6)
    assert_eq(cols[1].w, 56)
    local free = 800 - 12 - 5 * 12 - 56
    assert_eq(cols[2].w, math.floor(free * 1.8 / 4.8))
    assert_eq(cols[6].w, math.floor(free * 1.2 / 4.8))
    local right = cols[6].x + cols[6].w
    assert_true(right >= 793 and right <= 794)
    for _, c in ipairs(History.columns(10, 8, 4)) do assert_eq(c.w, 0) end
  end)

  it("cells pinta récord, atrasada, adelantada, sin terminar y primera con su tono", function()
    local L2 = { record = "récord", unfinished = "sin terminar", solo = "Solo", party = "+%d" }
    local rec = History.cells(History.row(saved({ len = 1791, newRecord = true, char = "Kael-R" })), L2)
    assert_eq(rec.delta.text, "récord")
    assert_eq(rec.delta.tone, "ahead")
    assert_eq(rec.time.tone, "ahead")
    assert_eq(rec.record, true)
    assert_eq(rec.char.tone, "muted")
    assert_eq(rec.group.text, "Solo")
    assert_eq(rec.difficulty, "Normal")
    local behind = History.cells(History.row(saved({ len = 1900, pb = { total = 1791 } })), L2)
    assert_eq(behind.delta.text, "+1:49")
    assert_eq(behind.delta.tone, "behind")
    assert_eq(behind.time.tone, "text")
    assert_eq(behind.char.text, History.DASH)
    assert_eq(behind.char.tone, "pending")
    local ahead = History.cells(History.row(saved({ len = 1700, pb = { total = 1791 } })), L2)
    assert_eq(ahead.delta.tone, "ahead")
    local open = History.cells(History.row(saved({ group = "Ann,Bob" })), L2)
    assert_eq(open.delta.text, "sin terminar")
    assert_eq(open.time.tone, "pending")
    assert_eq(open.group.text, "+2")
    assert_eq(open.group.tone, "muted")
    local first = History.cells(History.row(saved({ len = 1800 })), L2)
    assert_eq(first.delta.text, History.DASH)
    assert_eq(first.hour.tone, "sand")
  end)

  it("footer: completas y las incompletas ocultas o mostradas", function()
    local L3 = { done1 = "1 run completa", done = "%d runs completas", hidden1 = "1 incompleta oculta",
                 hidden = "%d incompletas ocultas", open1 = "1 incompleta", open = "%d incompletas" }
    assert_eq(History.footer({ done = 9, unfinished = 1 }, false, L3), "9 runs completas \194\183 1 incompleta oculta")
    assert_eq(History.footer({ done = 9, unfinished = 2 }, true, L3), "9 runs completas \194\183 2 incompletas")
    assert_eq(History.footer({ done = 1, unfinished = 0 }, false, L3), "1 run completa")
    assert_eq(History.footer({}, false, L3), "0 runs completas")
  end)

  it("recordCount cuenta los récords válidos", function()
    assert_eq(History.recordCount({ a = { total = 1 }, b = { total = 2 }, c = {} }), 2)
    assert_eq(History.recordCount(nil), 0)
  end)
end)

-- docs/29: in a 770 px window the date lost its time ("13 nov 21..." x3) and the order looked
-- shuffled (the history is in archive order; an unfinished run is archived when it is closed).
describe("History: fecha legible y orden por fecha mostrada", function()
  it("la hora y la mazmorra nunca bajan de su ancho y el resto se reparte", function()
    local cols = History.columns(505, 12, 6)
    assert_eq(cols[1].w, 56)
    assert_true(cols[2].w >= 120, "mazmorra >= 120 px")
    local last = cols[#cols]
    assert_true(last.x + last.w <= 505 - 6 + 1, "no se sale del ancho")
  end)

  it("ordena por la fecha que se muestra, la más nueva primero", function()
    local list = {
      { name = "a", endedAt = 100 },           -- archived first (closed late), but older
      { name = "b", finishedAt = 300 },
      { name = "c", startedAt = 200 },
    }
    local out = History.filter(list, {})
    assert_eq(out[1].name, "b")
    assert_eq(out[2].name, "c")
    assert_eq(out[3].name, "a")
  end)
end)

-- docs/29 (owner, 2026-11-21): 6 columns, day separators, "Show unfinished" and a tooltip per row.
describe("History: separadores de día, incompletas y tooltip por fila", function()
  local LD = { today = "Hoy", yesterday = "Ayer", months = L.months,
               days = { "dom", "lun", "mar", "mié", "jue", "vie", "sáb" } }
  local now = os.time({ year = 2026, month = 11, day = 21, hour = 20, min = 0 })

  it("dayLabel: HOY / AYER con el día de la semana, en mayúsculas con tildes", function()
    local today = os.time({ year = 2026, month = 11, day = 21, hour = 19, min = 42 })
    local yest = os.time({ year = 2026, month = 11, day = 20, hour = 22, min = 10 })
    local old = os.time({ year = 2026, month = 11, day = 10, hour = 20, min = 4 })
    local wed = os.time({ year = 2026, month = 11, day = 18, hour = 20, min = 4 })
    assert_eq((History.dayLabel(today, now, os.date, LD)), "HOY \194\183 SÁB 21 NOV")
    assert_eq((History.dayLabel(yest, now, os.date, LD)), "AYER \194\183 VIE 20 NOV")
    assert_eq((History.dayLabel(old, now, os.date, LD)), "MAR 10 NOV")
    assert_eq((History.dayLabel(wed, now, os.date, LD)), "MIÉ 18 NOV")
    assert_eq(History.dayLabel(nil, now, os.date, LD), nil)
  end)

  it("items: un separador antes de la primera run de cada día", function()
    local d1 = os.time({ year = 2026, month = 11, day = 21, hour = 18, min = 0 })
    local d0 = os.time({ year = 2026, month = 11, day = 20, hour = 18, min = 0 })
    local list = { saved({ at = d1 + 600, len = 60 }), saved({ at = d1, len = 60 }), saved({ at = d0, len = 60 }) }
    local items = History.items(list, { now = now, date = os.date, L = LD })
    assert_eq(#items, 5)
    assert_eq(items[1].sep, true)
    assert_eq(items[2].row.hour, "18:11")
    assert_eq(items[3].row.hour, "18:01")
    assert_eq(items[4].sep, true)
    assert_eq(items[4].label, "AYER \194\183 VIE 20 NOV")
    assert_eq(items[5].run, list[3])
  end)

  it("filter: las incompletas solo pasan con el interruptor encendido", function()
    local list = { saved({ len = 60 }), saved({}) }
    assert_eq(#History.filter(list, { unfinished = false }), 1)
    assert_eq(#History.filter(list, { unfinished = true }), 2)
    assert_eq(#History.filter(list, {}), 2)
  end)

  it("detail: cabecera con ala y fecha, delta y récord, muertes y resultado", function()
    local at = os.time({ year = 2026, month = 11, day = 21, hour = 18, min = 23, sec = 20 })
    local d = History.detail(saved({ at = at, len = 1900, deaths = 1, pb = { total = 1791, splits = { A = 560 } },
      name = "Scarlet Monastery: Cathedral", instanceName = "Scarlet Monastery", wing = "ScarletMonasteryCathedral",
      char = "Kael-R", xp = 38900, levels = 1, level = 53, copper = 61500, rep = { ["Argent Dawn"] = 420 },
      bosses = { { name = "A", killed = true, killedAt = 582, wing = "ScarletMonasteryCathedral" },
                 { name = "B", wing = "ScarletMonasteryCathedral" } } }),
      { date = os.date, L = LD, wings = { ScarletMonasteryCathedral = "Catedral" } })
    assert_eq(d.dungeon, "Scarlet Monastery")
    assert_eq(d.difficulty, "Normal")
    assert_eq(d.sub, "Catedral \194\183 sáb 21 nov, 18:55")
    assert_eq(d.char, "Kael")
    assert_eq(d.time, "31:40")
    assert_eq(d.delta, "+1:49")
    assert_eq(d.deltaTone, "behind")
    assert_eq(d.record, 1791)
    assert_eq(d.deaths, 1)
    assert_eq(d.xp, 38900)
    assert_eq(d.level, 53)
    assert_eq(d.copper, 61500)
    assert_eq(d.rep[1].name, "Argent Dawn")
    assert_eq(d.bosses[1].time, "9:42")
    assert_eq(d.bosses[1].delta, "+0:22")
    assert_eq(d.bosses[2].time, History.DASH)
    assert_eq(d.bosses[2].delta, nil)
  end)

  it("detail: grupo por rol (tanque, sanador, daño, sin rol) y el jugador último de su rol", function()
    local d = History.detail(saved({ len = 60, members = {
      { name = "Kael", role = "DAMAGER", self = true }, { name = "Jun", role = "DAMAGER" },
      { name = "Zed" }, { name = "Mira", role = "HEALER" }, { name = "Tor", role = "TANK" } } }))
    local names = {}
    for i, m in ipairs(d.members) do names[i] = m.name end
    assert_eq(table.concat(names, ","), "Tor,Mira,Jun,Kael,Zed")
  end)

  it("detail: jefes por miembro sobre los jefes de la run; runs viejas sin columna", function()
    local d = History.detail(saved({ len = 60,
      bosses = { { name = "A", killed = true, killedAt = 10 }, { name = "B", killed = true, killedAt = 20 },
                 { name = "C", killed = true, killedAt = 30 } },
      members = { { name = "Tor", role = "TANK", kills = 3 }, { name = "Lun", role = "DAMAGER", kills = 1 },
                  { name = "Eli", role = "DAMAGER", kills = 5 } } }))
    assert_eq(d.showKills, true)
    assert_eq(d.members[1].killsText, "3/3")
    assert_eq(d.members[1].killsFull, true)
    assert_eq(d.members[2].killsText, "1/3")
    assert_eq(d.members[2].killsFull, false)
    assert_eq(d.members[3].killsText, "3/3")
    local old = History.detail(saved({ len = 60, members = { { name = "Tor" } } }))
    assert_eq(old.showKills, nil)
  end)

  it("detail: run sin terminar y run nueva sin récord previo", function()
    local open = History.detail(saved({}), { cellL = { unfinished = "sin terminar" } })
    assert_eq(open.delta, "sin terminar")
    assert_eq(open.timeTone, "pending")
    local first = History.detail(saved({ len = 1800, newRecord = true }))
    assert_eq(first.delta, nil)
    assert_eq(first.record, nil)
    assert_eq(first.timeTone, "ahead")
  end)
end)
