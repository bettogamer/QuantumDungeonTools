---@diagnostic disable: undefined-global
-- modules/Loot/wow/Rolls.lua -- the game side of the Loot module (plan M3 F1).
--
-- Listens to the Need/Greed roll events and C_LootHistory and feeds the pure model
-- (core/Roll.lua). No UI here: the UI (F2+) subscribes with Rolls:OnChange(fn).
--   START_LOOT_ROLL(rollID, rollTime ms)        a game roll window opened
--   LOOT_HISTORY_UPDATE_DROP(encounterID, key)   votes / rolls / winner of a drop changed
--   CANCEL_LOOT_ROLL(rollID), CANCEL_ALL_LOOT_ROLLS   the game window closed
--   PLAYER_ENTERING_WORLD                        re-hook open rolls after a /reload
-- Every game call goes through call(): pcall, and the model cleans every value with the
-- injected issecretvalue before touching it. Never moves or hides a game frame.
local _, ns = ...
local Roll = ns.LootRoll

local Rolls = {}
ns.LootRolls = Rolls

Rolls.store = Roll.newStore()

local listeners = {}
local ticker

-- pcall a global API that may be missing in this client. Returns ok, ... (ok=false if absent).
local function call(fn, ...)
  if type(fn) ~= "function" then return false end
  return pcall(fn, ...)
end

local function issecrettable(t) return ns.issecrettable(t) end

local function states()
  local e = Enum and Enum.EncounterLootDropRollState
  return type(e) == "table" and e or nil
end

local function linger()
  return ns.db and ns.db.loot and ns.db.loot.linger
end

function Rolls:OnChange(fn)
  listeners[#listeners + 1] = fn
end

local function changed(why, drop)
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn, why, drop)
    if not ok and geterrorhandler then geterrorhandler()(err) end
  end
end

-- One-second housekeeping, only while there is something on screen or pending.
local function tick()
  local store = Rolls.store
  if Roll.expire(store, GetTime(), linger()) then changed("expire") end
  if #store.drops == 0 and #store.pending == 0 and ticker then
    ticker:Cancel()
    ticker = nil
  end
end

local function ensureTicker()
  if not ticker and C_Timer and C_Timer.NewTicker then ticker = C_Timer.NewTicker(1, tick) end
end

---------------------------------------------------------------------------------------------
-- Readings
---------------------------------------------------------------------------------------------
-- GetLootRollItemInfo: texture, name, count, quality, bindOnPickUp, ... (raw; the model cleans).
function Rolls.readItem(rollID)
  local item = {}
  local ok, link = call(GetLootRollItemLink, rollID)
  if ok then item.link = link end
  local ok2, icon, name, _, quality, bop = call(GetLootRollItemInfo, rollID)
  if ok2 then
    item.icon, item.name, item.quality, item.bop = icon, name, quality, bop
  end
  return item
end

-- C_LootHistory drop -> parsed entry (or nil).
function Rolls.readEntry(encounterID, lootListKey)
  local H = C_LootHistory
  if type(H) ~= "table" then return nil end
  local ok, info = call(H.GetSortedInfoForDrop, encounterID, lootListKey)
  if not ok or type(info) ~= "table" or issecrettable(info) then return nil end
  local encName
  local ok2, enc = call(H.GetInfoForEncounter, encounterID)
  if ok2 and type(enc) == "table" and not issecrettable(enc) then encName = enc.encounterName end
  return Roll.entryFrom(encounterID, lootListKey, info, encName, states())
end

---------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------
local handlers = {}

function handlers.START_LOOT_ROLL(rollID, rollTime)
  local drop = Roll.start(Rolls.store, rollID, Rolls.readItem(rollID), GetTime(), rollTime)
  if drop then
    ensureTicker()
    changed("start", drop)
  end
end

function handlers.LOOT_HISTORY_UPDATE_DROP(encounterID, lootListKey)
  local entry = Rolls.readEntry(encounterID, lootListKey)
  if not entry then return end
  local drop = Roll.history(Rolls.store, entry, GetTime())
  ensureTicker()
  if drop then changed("history", drop) end
end

function handlers.CANCEL_LOOT_ROLL(rollID)
  local drop = Roll.cancel(Rolls.store, rollID)
  if drop then changed("cancel", drop) end
end

function handlers.CANCEL_ALL_LOOT_ROLLS()
  Roll.cancelAll(Rolls.store)
  changed("cancel")
end

-- After a /reload the game windows are still open but the model is empty: re-hook them,
-- with the time they have left. The history of each is picked up by its next update.
function handlers.PLAYER_ENTERING_WORLD()
  local ok, ids = call(GetActiveLootRollIDs)
  if not ok or type(ids) ~= "table" or issecrettable(ids) then return end
  for _, rollID in ipairs(ids) do
    local okT, left = call(GetLootRollTimeLeft, rollID)
    handlers.START_LOOT_ROLL(rollID, okT and left or nil)
  end
end

local frame
function Rolls:Init()
  if frame then return end
  Roll.setSecretDetector(ns.issecretvalue)
  frame = CreateFrame("Frame")
  for ev in pairs(handlers) do pcall(frame.RegisterEvent, frame, ev) end
  frame:SetScript("OnEvent", function(_, ev, ...)
    local fn = handlers[ev]
    if not fn then return end
    local ok, err = pcall(fn, ...)
    if not ok and geterrorhandler then geterrorhandler()(err) end
  end)
end

-- Last delivered results (newest first), for "Show the last result" (F3).
function Rolls:Last() return self.store.last end
