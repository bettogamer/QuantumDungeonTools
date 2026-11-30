-- scripts/read-check-m3.lua -- REDUCER for QuantumDungeonToolsDB._checkM3 (plan M3, F1).
-- Usage (from the repo root):
--   lua scripts/read-check-m3.lua [path\to\SavedVariables\QuantumDungeonTools.lua]
-- Without a path it takes the first account under the Forever WTF folder.
-- Prints a summary: which APIs exist, which fields arrive public / SECRET / nil (counted over
-- every recorded drop), the game windows, and what the model made of each update.
local path = arg[1]
if not path then
  local wtf = "F:/Games/World of Warcraft/_forever_/WTF/Account/"
  local p = io.popen('dir /b /ad "' .. wtf:gsub("/", "\\") .. '" 2>nul')
  for name in p:lines() do
    if name ~= "SavedVariables" then
      path = wtf .. name .. "/SavedVariables/QuantumDungeonTools.lua"
      break
    end
  end
  p:close()
end
assert(path, "no account folder found: pass the path")
local env = {}
assert(loadfile(path, "t", env))()
local c = (env.QuantumDungeonToolsDB or {})._checkM3
if not c then print("no _checkM3 in " .. path .. " (run /qdt check m3, then /reload or log out)") return end

local function str(v)
  if type(v) ~= "table" then return tostring(v) end
  local parts = {}
  for i, x in ipairs(v) do parts[i] = str(x) end
  for k, x in pairs(v) do
    if type(k) ~= "number" then parts[#parts + 1] = k .. "=" .. str(x) end
  end
  return "{" .. table.concat(parts, " ") .. "}"
end

local function sorted(t)
  local keys = {}
  for k in pairs(t or {}) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  return keys
end

-- Field -> { public = n, SECRET = n, nil = n }
local function tally(acc, rec)
  if type(rec) ~= "table" then return end
  for k, v in pairs(rec) do
    local kind = (v == "SECRET" or v == "SECRET_TABLE") and v or (v == "nil" and "nil" or "public")
    acc[k] = acc[k] or {}
    acc[k][kind] = (acc[k][kind] or 0) + 1
  end
end

local function printTally(title, acc)
  print(title)
  for _, k in ipairs(sorted(acc)) do
    local t = acc[k]
    print(("  %-22s public %-3d SECRET %-3d nil %d"):format(k, t.public or 0, (t.SECRET or 0) + (t.SECRET_TABLE or 0), t["nil"] or 0))
  end
end

local s = c.static or {}
print(("armed=%s  at=%s  build=%s"):format(tostring(c.armed), tostring(c.at), str(s.build)))
print("static (last /qdt check m3):")
for _, k in ipairs(sorted(s.apis)) do print(("  api %-28s %s"):format(k, tostring(s.apis[k]))) end
print("  enum " .. str(s.enum))
print("  surnameSep " .. str(s.surnameSep) .. "   encounters " .. str(s.encounters))
print("  instance " .. str(s.instance))
print("  windows " .. str(s.windows))

print(("\n%d starts, %d history updates, %d model updates, %d chat lines, %d errors"):format(
  #(c.starts or {}), #(c.drops or {}), #(c.model or {}), #(c.chat or {}), #(c.errors or {})))

local acc = {}
for _, st in ipairs(c.starts or {}) do
  print(("  start t=%s rollID=%s time=%s link=%s info=%s left=%s"):format(str(st.t), str(st.rollID),
    str(st.rollTime), str(st.link), str(st.info), str(st.left)))
  print("    windows " .. str(st.windows))
end

local info, rolls, winner, encounter = {}, {}, {}, {}
for _, d in ipairs(c.drops or {}) do
  if d.err then print("  history err " .. tostring(d.err)) end
  tally(info, d.info)
  tally(winner, d.winner)
  tally(encounter, d.encounter)
  for _, r in ipairs(d.rolls or {}) do tally(rolls, r) end
end
printTally("\nhistory info fields:", info)
printTally("rollInfos fields (every player of every update):", rolls)
printTally("winner fields:", winner)
printTally("encounter fields:", encounter)

print("\nmodel (last 12):")
local m = c.model or {}
for i = math.max(1, #m - 11), #m do
  local x = m[i]
  local rows = {}
  for j, r in ipairs(x.rows or {}) do rows[j] = table.concat(r, "/") end
  print(("  %s %s roll=%s key=%s open=%s votes %s/%s need=%s me=%s done=%s winner=%s allPassed=%s | %s"):format(
    tostring(x.why), tostring(x.item), tostring(x.rollID), tostring(x.key), tostring(x.open), tostring(x.voted),
    tostring(x.total), tostring(x.need), tostring(x.myVote), tostring(x.done), tostring(x.winner),
    tostring(x.allPassed), table.concat(rows, ", ")))
end

print("\nchat (secret or not):")
for _, l in ipairs(c.chat or {}) do print("  " .. l) end
for _, e in ipairs(c.errors or {}) do print("  ERROR " .. e) end
print("\ntrace (last 20):")
local t = c.trace or {}
for i = math.max(1, #t - 19), #t do print("  " .. t[i]) end
