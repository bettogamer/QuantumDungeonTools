---@diagnostic disable: undefined-global
-- modules/Loot/wow/CheckM3.lua -- `/qdt check m3`: Forever probes for the Loot module (plan M3 F1).
--
-- MEASURES what F2-F5 take for granted and dumps it to QuantumDungeonToolsDB._checkM3, read by
-- scripts/read-check-m3.lua (the owner never reads it by hand).
--   /qdt check m3        static snapshot now (APIs, globals, Enum, frames) and ARM the recording:
--                        the next real rolls (in a group) are logged field by field. Survives /reload.
--   /qdt check m3 off    disarm and clear the dump.
-- While armed: an 80-line circular trace of the events, every C_LootHistory drop with each field
-- marked public / SECRET / nil, the game roll windows (GroupLootContainer, GroupLootFrameN) and
-- what the model (core/Roll.lua) made of it. Every call through pcall, every value through
-- issecretvalue first. Reads only: never moves, hides or hooks a game frame.
local _, ns = ...
local L = ns.L
local issecretvalue = ns.issecretvalue

local C = {}
ns.CheckM3 = C

local FORMAT = 1
local TRACE_MAX = 80
local LIST_MAX = 30
local CHAT_MAX = 20

local function enc(v)
  if issecretvalue(v) then return "SECRET" end
  local t = type(v)
  if t == "number" then return math.floor(v * 100 + 0.5) / 100 end
  if t == "nil" then return "nil" end
  if t == "boolean" or t == "string" then return v end
  if t == "table" and ns.issecrettable(v) then return "SECRET_TABLE" end
  return "<" .. t .. ">"
end

local function call(fn, ...)
  if type(fn) ~= "function" then return false, "absent" end
  return pcall(fn, ...)
end

-- All returns of a pcall'd call, encoded: { ok, r1, r2, ... }.
local function encCall(fn, ...)
  local res = { call(fn, ...) }
  local out = { ok = res[1] }
  if not res[1] then out.err = tostring(res[2]) return out end
  for i = 2, #res do out[i - 1] = enc(res[i]) end
  return out
end

local function push(list, item, max)
  list[#list + 1] = item
  while #list > max do table.remove(list, 1) end
end

local function root() return QuantumDungeonToolsDB and QuantumDungeonToolsDB._checkM3 end

-- Encodes every field of a table (one level), secret first.
local function fields(t)
  if type(t) ~= "table" then return enc(t) end
  if ns.issecrettable(t) then return "SECRET_TABLE" end
  local out = {}
  for k, v in pairs(t) do
    if type(k) == "string" then
      out[k] = (type(v) == "table" and not ns.issecrettable(v)) and "<table>" or enc(v)
    end
  end
  return out
end

---------------------------------------------------------------------------------------------
-- Readings
---------------------------------------------------------------------------------------------
local function point(f)
  local ok, p, rel, rp, x, y = call(f and f.GetPoint, f, 1)
  if not ok then return "err" end
  local relName
  if not issecretvalue(rel) and type(rel) == "table" and type(rel.GetName) == "function" then
    relName = select(2, pcall(rel.GetName, rel))
  end
  return { enc(p), enc(relName), enc(rp), enc(x), enc(y) }
end

local function windows()
  local out = {}
  local glc = _G.GroupLootContainer
  out.container = type(glc) == "table"
  out.updateFn = type(_G.GroupLootContainer_Update) == "function"
  if type(glc) == "table" then
    out.containerShown = enc(select(2, call(glc.IsShown, glc)))
    out.containerPoint = point(glc)
    out.rollFrames = type(glc.rollFrames) == "table" and #glc.rollFrames or enc(glc.rollFrames)
  end
  out.frames = {}
  for i = 1, 4 do
    local f = _G["GroupLootFrame" .. i]
    if type(f) == "table" then
      out.frames[i] = {
        shown = enc(select(2, call(f.IsShown, f))),
        rollID = enc(f.rollID),
        point = point(f),
        center = encCall(f.GetCenter, f),
        width = enc(select(2, call(f.GetWidth, f))),
        strata = enc(select(2, call(f.GetFrameStrata, f))),
        forbidden = enc(select(2, call(f.IsForbidden, f))),
      }
    else
      out.frames[i] = "absent"
    end
  end
  local IU = _G.InputUtil
  out.gamepad = type(IU) == "table" and encCall(IU.IsGamepadUIEnabled) or "absent"
  out.gamepadFrame = type(_G.GamepadGroupLootRollFrame) == "table"
  return out
end

local function readStatic()
  local s = { build = encCall(GetBuildInfo) }
  local H = C_LootHistory
  s.apis = {
    C_LootHistory = type(H) == "table",
    GetAllEncounterInfos = type(H) == "table" and type(H.GetAllEncounterInfos) == "function",
    GetSortedDropsForEncounter = type(H) == "table" and type(H.GetSortedDropsForEncounter) == "function",
    GetSortedInfoForDrop = type(H) == "table" and type(H.GetSortedInfoForDrop) == "function",
    GetInfoForEncounter = type(H) == "table" and type(H.GetInfoForEncounter) == "function",
    GetActiveLootRollIDs = type(GetActiveLootRollIDs) == "function",
    GetLootRollItemLink = type(GetLootRollItemLink) == "function",
    GetLootRollItemInfo = type(GetLootRollItemInfo) == "function",
    GetLootRollTimeLeft = type(GetLootRollTimeLeft) == "function",
    C_Item_GetItemInfo = type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function",
    GetItemInfo_global = type(_G.GetItemInfo) == "function",
  }
  local e = Enum and Enum.EncounterLootDropRollState
  s.enum = type(e) == "table" and fields(e) or "absent"
  local sep = Constants and Constants.CharacterNameSeparatorConsts
  s.surnameSep = type(sep) == "table" and enc(sep.CHARACTERNAME_SURNAME_SEPARATOR) or "absent"
  if type(H) == "table" then
    local ok, list = call(H.GetAllEncounterInfos)
    s.encounters = ok and (type(list) == "table" and not ns.issecrettable(list) and #list or enc(list)) or "err"
  end
  s.inInstance = encCall(IsInInstance)
  s.instance = encCall(GetInstanceInfo)
  s.windows = windows()
  return s
end

local function readDrop(encounterID, lootListKey)
  local H = C_LootHistory
  local d = { encounterID = enc(encounterID), lootListKey = enc(lootListKey), t = GetTime() }
  if type(H) ~= "table" then d.err = "no C_LootHistory" return d end
  local ok, info = call(H.GetSortedInfoForDrop, encounterID, lootListKey)
  if not ok then d.err = tostring(info) return d end
  d.info = fields(info)
  if type(info) == "table" and not ns.issecrettable(info) then
    d.winner = fields(info.winner)
    d.rolls = {}
    if type(info.rollInfos) == "table" and not ns.issecrettable(info.rollInfos) then
      for i, ri in ipairs(info.rollInfos) do d.rolls[i] = fields(ri) end
    end
  end
  local ok2, encInfo = call(H.GetInfoForEncounter, encounterID)
  d.encounter = ok2 and fields(encInfo) or "err"
  return d
end

local function readStart(rollID, rollTime)
  return {
    t = GetTime(), rollID = enc(rollID), rollTime = enc(rollTime),
    link = encCall(GetLootRollItemLink, rollID),
    info = encCall(GetLootRollItemInfo, rollID),
    left = encCall(GetLootRollTimeLeft, rollID),
    windows = windows(),
  }
end

-- What the model shows for a drop (the summary the UI will paint).
local function modelOf(why, drop)
  local s = ns.LootRoll.summary(drop)
  local rows = {}
  for i, r in ipairs(drop and drop.rows or {}) do
    rows[i] = { enc(r.name), r.vote, r.spec or "", enc(r.roll), r.winner and "W" or "", r.me and "ME" or "" }
  end
  return {
    t = GetTime(), why = why, rollID = drop and drop.rollID, key = drop and drop.key,
    item = drop and enc(drop.name or drop.link), open = drop and drop.open,
    voted = s.voted, total = s.total, need = s.need, myVote = s.myVote or "", done = s.done,
    winner = s.winner and enc(s.winner.name) or "", allPassed = s.allPassed, rows = rows,
  }
end

---------------------------------------------------------------------------------------------
-- Recording
---------------------------------------------------------------------------------------------
local EVENTS = { "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "LOOT_HISTORY_UPDATE_DROP",
  "PLAYER_ENTERING_WORLD", "CHAT_MSG_LOOT" }

local frame, hooked

local function trace(r, ev, ...)
  local parts = {}
  for i = 1, select("#", ...) do
    local v = enc((select(i, ...)))
    parts[i] = type(v) == "string" and v:sub(1, 40) or tostring(v)
  end
  push(r.trace, ("%.1f %s %s"):format(GetTime(), ev, table.concat(parts, " ")), TRACE_MAX)
end

local function onEvent(_, ev, ...)
  local r = root()
  if not (r and r.armed) then return end
  trace(r, ev, ...)
  if ev == "START_LOOT_ROLL" then
    push(r.starts, readStart(...), LIST_MAX)
  elseif ev == "LOOT_HISTORY_UPDATE_DROP" then
    push(r.drops, readDrop(...), LIST_MAX)
  elseif ev == "CHAT_MSG_LOOT" then
    local line = ...
    push(r.chat, issecretvalue(line) and "SECRET" or tostring(line):sub(1, 120), CHAT_MAX)
  end
end

local function arm()
  if not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(...)
      local ok, err = pcall(onEvent, ...)
      if not ok then
        local r = root()
        if r then push(r.errors, tostring(err), LIST_MAX) end
      end
    end)
  end
  for _, ev in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, ev) end
  if not hooked and ns.LootRolls then
    hooked = true
    ns.LootRolls:OnChange(function(why, drop)
      local r = root()
      if r and r.armed then push(r.model, modelOf(why, drop), LIST_MAX) end
    end)
  end
end

function C:Run(arg)
  if arg == "off" then
    if frame then frame:UnregisterAllEvents() end
    QuantumDungeonToolsDB._checkM3 = nil
    ns.say(L.CHECK_M3_OFF)
    return
  end
  local r = root() or {}
  QuantumDungeonToolsDB._checkM3 = r
  r.format, r.armed, r.at = FORMAT, true, date and date("%Y-%m-%d %H:%M") or ""
  r.trace, r.starts, r.drops = r.trace or {}, r.starts or {}, r.drops or {}
  r.model, r.chat, r.errors = r.model or {}, r.chat or {}, r.errors or {}
  r.static = readStatic()
  arm()
  local a, n = 0, 0
  for _, present in pairs(r.static.apis) do
    n = n + 1
    if present then a = a + 1 end
  end
  ns.say(L.CHECK_M3_ARMED:format(a, n))
end

-- PLAYER_LOGIN: re-arm the recording if it was on before the /reload.
function C:Init()
  local r = root()
  if r and r.armed then arm() end
end
