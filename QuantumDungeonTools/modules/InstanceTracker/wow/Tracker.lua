---@diagnostic disable: undefined-global
-- modules/InstanceTracker/wow/Tracker.lua -- WoW integration of the Instance Tracker.
--
-- Reads the game (instance, lockout boss list, ENCOUNTER_END, XP), feeds the pure Run model
-- (core/Run.lua), persists it in QuantumDungeonToolsDB.instanceTracker and notifies listeners
-- (the UI). Facts this relies on (measured in WoW Forever, docs/00-contexto-sesion-origen.md):
--   * GetInstanceLockTimeRemaining() -> _, _, total, killed   (works in Normal too)
--   * GetInstanceLockTimeRemainingEncounter(i) -> name, texture, isKilled
--   * There is NO player position inside instances: this module never asks for it there. It
--     samples it OUTSIDE (open world, public) to know the door of a wing (docs/28).
--   * The castGUID of the player's own spells (UNIT_SPELLCAST_SENT) is public inside
--     instances and carries the zoneUID of the COPY ("Cast-3-server-instanceID-zoneUID-...");
--     the GUIDs of target/mouseover/nameplates are secret there. It tells the leader's copy
--     from ours after joining a group, and a reset from a re-entry.
-- WoW Forever runs the 12.1.5 engine (secret values): every game value goes through
-- issecretvalue FIRST, and API calls go through pcall.
local _, ns = ...
local Run = ns.InstanceRun
local Records = ns.InstanceRecords
local ChatParse = ns.InstanceChatParse
local Guid = ns.InstanceGuid
local Hourly = ns.InstanceHourly
local Wings = ns.InstanceWings
local Dungeons = ns.InstanceDungeons
local issecretvalue = ns.issecretvalue

-- copyPending: we re-entered the instance of an existing run and do not know yet whether it
-- is the same copy; the lockout is not merged until the first cast tells us (it may belong
-- to the leader's copy, not to this run).
-- copyCheck: a loading screen just put us in an instance. Only the first usable cast after it
-- may say "another copy": the copy cannot change without a loading screen, so a different
-- zoneUID later in the same stay means this dungeon's castGUID does not carry the copy
-- (Excavation Site, CurseForge report 2026-11-20: 481/10 entries, the run reset on every cast).
-- copyRebase: a /reload or a login inside the instance. The copy is the same for sure, but the
-- castGUID zoneUID may not be (it changed across a /reload in Ruins of Lordaeron, 2026-11-20):
-- the first usable cast REPLACES the run's copy instead of comparing it.
local T = {
  listeners = {}, hourListeners = {}, finishListeners = {},
  inInstance = false, copyPending = false, copyCheck = false, copyRebase = false,
}
ns.InstanceTracker = T

local HISTORY_MAX = ns.InstanceHistory.MAX
local REFRESH_DELAY = 2   -- seconds after a kill before re-reading the lockout
-- Away longer than this = a new run (owner, plan M1 points 6 and 8a; same values as FDJ).
local RESUME_WINDOW = 90 * 60            -- run still open
local RESUME_WINDOW_FINISHED = 20 * 60   -- every counted boss already dead

local deps = {
  now = function() return time() end,
  isSecret = issecretvalue,
  -- Route order and rare flag from the dungeon table; `learned` (name -> encounterID, from
  -- ENCOUNTER_END) covers other locales and names the table gets wrong.
  resolve = function(instanceID, name, index, size)
    local learned = ns.db and ns.db.instanceTracker and ns.db.instanceTracker.learned
    return ns.InstanceDungeons.find(instanceID, name, learned, index, size)
  end,
  hasWings = function(instanceID) return ns.InstanceDungeons.hasWings(instanceID) end,
}
local OUTDOOR_TICK = 0.5   -- seconds between outdoor position samples (FDJ samples every 0.3)

------------------------------------------------------------------------------
-- Safe readers (secret guard first, then pcall'd probe)
------------------------------------------------------------------------------
local function scrubNum(v)
  if issecretvalue(v) then return nil end
  if v == nil then return nil end
  local ok, n = pcall(function() return v + 0 end)
  if ok then return n end
end

local function safeStr(v)
  if issecretvalue(v) then return nil end
  if type(v) == "string" and v ~= "" then return v end
end

local function db() return ns.db.instanceTracker end

-- Dungeons whose castGUID zoneUID changed inside one stay: there it cannot tell copies apart,
-- so it is ignored (the resume window and the reset message decide alone). Account-wide.
local function unstableCopy(instanceID)
  local u = db().unstableCopy
  return type(u) == "table" and u[instanceID] == true
end

local function markUnstableCopy(instanceID)
  local d = db()
  d.unstableCopy = type(d.unstableCopy) == "table" and d.unstableCopy or {}
  d.unstableCopy[instanceID] = true
end

-- { instanceID, name, difficulty } when inside a 5-man or raid instance, else nil.
local function currentInstance()
  local ok, name, itype, _, diffName, _, _, _, instanceID = pcall(GetInstanceInfo)
  if not ok or issecretvalue(itype) then return nil end
  if itype ~= "party" and itype ~= "raid" then return nil end
  instanceID = scrubNum(instanceID)
  if not instanceID then return nil end
  return { instanceID = instanceID, name = safeStr(name) or "?", difficulty = safeStr(diffName) or "" }
end

-- Lockout boss list of the CURRENT instance, or nil when the game has none (yet).
local function readBosses()
  if not GetInstanceLockTimeRemaining or not GetInstanceLockTimeRemainingEncounter then return nil end
  local ok, _, _, total = pcall(GetInstanceLockTimeRemaining)
  total = ok and scrubNum(total) or nil
  if not total or total <= 0 then return nil end
  local list = {}
  for i = 1, total do
    local ok2, name, _, killed = pcall(GetInstanceLockTimeRemainingEncounter, i)
    name = ok2 and safeStr(name) or nil
    if name then
      if issecretvalue(killed) then killed = false end
      list[#list + 1] = { name = name, killed = killed == true, index = i, size = total }
    end
  end
  if #list == 0 then return nil end
  return list
end

local function readXP()
  local xp, max, level = scrubNum(UnitXP("player")), scrubNum(UnitXPMax("player")), scrubNum(UnitLevel("player"))
  if xp and max and level then return { xp = xp, max = max, level = level } end
end

-- Max level of this character: the retail API first, the classic one as fallback (Forever has
-- not been measured for either: both under pcall, nil when neither answers).
local function maxLevel()
  local fns = { GetMaxLevelForPlayerExpansion or false, GetMaxPlayerLevel or false }   -- no nil holes
  for _, fn in ipairs(fns) do
    if fn then
      local ok, v = pcall(fn)
      v = ok and scrubNum(v) or nil
      if v and v > 0 then return v end
    end
  end
end

-- XP snapshot for the widget: { level, xp, max, rested, atMax } (plain numbers) or nil.
function T:XPSnapshot()
  local cur = readXP()
  if not cur then return nil end
  local rested
  if GetXPExhaustion then
    local ok, v = pcall(GetXPExhaustion)
    rested = ok and scrubNum(v) or nil
  end
  local cap = maxLevel()
  local disabled = false
  if IsXPUserDisabled then
    local ok, v = pcall(IsXPUserDisabled)
    disabled = ok and not issecretvalue(v) and v == true
  end
  cur.rested = rested or 0
  cur.atMax = disabled or (cap ~= nil and cur.level >= cap) or cur.max <= 0
  return cur
end

-- Party members as "Name" or "Name-Realm" (party units are never identity-restricted, but the
-- 12.1.5 engine still gets the secret guard first). Returns the Detail.groupKey signature.
function T:GroupKey()
  local names = {}
  for i = 1, 4 do
    local unit = "party" .. i
    local okE, exists = pcall(UnitExists, unit)
    if okE and not issecretvalue(exists) and exists then
      local ok, name, realm = pcall(UnitName, unit)
      name = ok and safeStr(name) or nil
      realm = ok and safeStr(realm) or nil
      if name then names[#names + 1] = realm and (name .. "-" .. realm) or name end
    end
  end
  return ns.InstanceTrackerDetail.groupKey(names)
end

-- One member of the group for the History tooltip (docs/29): { name, class, race, sex, role,
-- self }. Every value is checked with issecretvalue first (identity of party units is public
-- in 12.1.5, but the guard costs nothing); what does not come back public is left out.
local ROLES = { TANK = true, HEALER = true, DAMAGER = true }

local function call(fn, ...)
  if not fn then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

local function readMember(unit)
  local name, realm = call(UnitName, unit)
  name, realm = safeStr(name), safeStr(realm)
  if not name then return nil end
  local m = { name = realm and (name .. "-" .. realm) or name }
  local _, classFile = call(UnitClass, unit)
  m.class = safeStr(classFile)
  local _, raceFile = call(UnitRace, unit)
  m.race = safeStr(raceFile)
  m.sex = scrubNum((call(UnitSex, unit)))
  local role = call(UnitGroupRolesAssigned, unit)
  role = safeStr(role)
  m.role = role and ROLES[role] and role or nil
  return m
end

-- The player and the party members present.
function T:GroupMembers()
  local list = {}
  local me = readMember("player")
  if me then
    me.self = true
    list[1] = me
  end
  for i = 1, 4 do
    local unit = "party" .. i
    local exists = call(UnitExists, unit)
    if not issecretvalue(exists) and exists then
      local m = readMember(unit)
      if m then list[#list + 1] = m end
    end
  end
  return list
end

-- The group a run keeps is the last one seen while it was live (it finished with that one).
function T:SampleGroup()
  local run = self.run
  if run and not run:isFinished() and not run.closed and not run.pausedAt then
    run.group = self:GroupKey()
    run:mergeMembers(self:GroupMembers())   -- everyone who passed through the group stays
  end
end

local function requestLockout()
  if RequestRaidInfo then pcall(RequestRaidInfo) end
end

------------------------------------------------------------------------------
-- State
------------------------------------------------------------------------------
function T:OnChange(fn) self.listeners[#self.listeners + 1] = fn end

-- Persist + archive a finished run + tell the listeners. reason: "zone" | "data" | "tick".
function T:_notify(reason)
  local run = self.run
  if run and run:isFinished() and not run.archived then
    run.archived = true
    if Records.consider(db().records, run) then run.newRecord = true end
    Records.learnTrash(db().trash, run)
    self:_pushHistory(run)
    for _, fn in ipairs(self.finishListeners) do
      local ok, err = pcall(fn, run)
      if not ok then geterrorhandler()(err) end
    end
  end
  db().current = run and run:toTable() or nil
  for _, fn in ipairs(self.listeners) do
    local ok, err = pcall(fn, reason or "data")
    if not ok then geterrorhandler()(err) end
  end
end

function T:_pushHistory(run)
  local h = db().history
  table.insert(h, 1, run:toTable())
  while #h > HISTORY_MAX do table.remove(h) end
end

-- Closes the current run. Unfinished runs with at least one kill also go to the history
-- (marked as not completed); empty ones are dropped.
function T:_close()
  local run = self.run
  if run then run:close() end
  if run and not run.archived and run:killedCount() > 0 then
    run.archived = true
    self:_pushHistory(run)
  end
  self.run = nil
end

-- The difficulty may come empty on the first PLAYER_ENTERING_WORLD: fill it as soon as
-- GetInstanceInfo has it, and re-read the record (it is keyed by dungeon + difficulty).
local function fillDifficulty(run)
  local inst = currentInstance()
  if inst and inst.instanceID == run.instanceID and run:fillDifficulty(inst.difficulty) then
    run.pb = Records.get(db().records, run)
  end
end

-- "Name-Realm" of the player (own unit: never identity-restricted, guarded anyway).
local function charName()
  local ok, name, realm = pcall(UnitFullName, "player")
  name = ok and safeStr(name) or nil
  realm = ok and safeStr(realm) or nil
  if name and realm then return name .. "-" .. realm end
  return name
end

-- A new run races against the record of its dungeon + difficulty as it is NOW (a copy).
-- It keeps who ran it: the history is account-wide and filters by character (F6).
local function newRun(inst)
  local run = Run.new({ instanceID = inst.instanceID, name = inst.name, difficulty = inst.difficulty,
    waitCombat = true }, deps)
  run.char = charName()
  run.pb = Records.get(db().records, run)
  return run
end

-- The run clock starts at the first combat inside (Run:startClock); kills are a safety net in
-- case PLAYER_REGEN_DISABLED was missed (entered already in combat, /reload mid-pull).
function T:_startClock()
  local run = self.run
  if run and self.inInstance and run:startClock() then self:_notify("data") end
end

local function inCombat()
  local ok, v = pcall(UnitAffectingCombat, "player")
  return ok and not issecretvalue(v) and v == true
end

-- wing / sure / entryPos: dungeons with wings (docs/28), set before the first lockout read.
function T:StartRun(inst, copy, wing, sure, entryPos)
  self:_close()
  self.run = newRun(inst)
  self.copyPending = false
  if copy then self.run:observeCopy(copy) end
  self.run.entryPos = entryPos
  if wing then self:_setWing(self.run, wing, sure) end
  if inCombat() then self.run:startClock() end
  self:SampleGroup()
  self:Refresh()
end

-- Re-reads the lockout of the current instance and merges it into the run.
function T:Refresh()
  local run = self.run
  if run and self.inInstance then fillDifficulty(run) end
  if run and self.inInstance and not self.copyPending then
    local list = readBosses()
    if list then
      if run:lockoutWasReset(list) then
        local inst = { instanceID = run.instanceID, name = run.name, difficulty = run.difficulty }
        self:_close()
        self.run = newRun(inst)
        run = self.run
        self:SampleGroup()
      end
      run:setBosses(list)
    end
  end
  self:_notify("data")
end

------------------------------------------------------------------------------
-- Instances per hour (F5, core/Hourly.lua)
------------------------------------------------------------------------------

-- Walking into a copy that is new for us counts as one of the 10 per hour.
function T:_noteEntry(inst, copy)
  local e = Hourly.note(db().hourly, time(), {
    instanceID = inst.instanceID, name = inst.name, char = charName(), copy = copy })
  if e then
    for _, fn in ipairs(self.hourListeners) do
      local ok, err = pcall(fn, self:HourSnapshot())
      if not ok then geterrorhandler()(err) end
    end
  end
end

-- Called once when a run finishes (every counted boss dead): fn(run). The toast (F5c).
function T:OnFinish(fn) self.finishListeners[#self.finishListeners + 1] = fn end

-- Called after every entry that counted: fn(snapshot). The alerts (F5b) hang from here.
function T:OnHourEntry(fn) self.hourListeners[#self.hourListeners + 1] = fn end

-- { count, limit, slots, freeIn } (Hourly.snapshot): read on hover, not on the clock tick.
function T:HourSnapshot()
  return Hourly.snapshot(db().hourly, time())
end

------------------------------------------------------------------------------
-- Wings (docs/28): one run per wing of Scarlet Monastery
------------------------------------------------------------------------------

-- The last position OUTSIDE: { map, x, y, at }. Public in the open world; never read inside.
function T:SampleOutdoor()
  if self.inInstance or not C_Map or not C_Map.GetBestMapForUnit then return end
  local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
  map = ok and scrubNum(map) or nil
  if not map then return end
  local ok2, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
  if not ok2 or issecretvalue(pos) or type(pos) ~= "table" then return end
  local ok3, x, y = pcall(pos.GetXY, pos)
  x, y = ok3 and scrubNum(x) or nil, ok3 and scrubNum(y) or nil
  if not x or not y or (x == 0 and y == 0) then return end
  self.outdoor = { map = map, x = x, y = y, at = time() }
end

local function wingLabel(run, wing)
  local names = ns.L and ns.L.IT_WINGS
  local label = type(names) == "table" and names[wing]
  local fmt = ns.L and ns.L.IT_WING_NAME or "%s: %s"
  if not label then return nil end
  return fmt:format(run.instanceName or run.name or "?", label)
end

-- Sets the wing of a run (and re-reads its record: it is keyed by wing). Learns the door of the
-- entry the first time a boss confirms the wing.
function T:_setWing(run, wing, sure)
  local was = run.wingSure
  if not run:setWing(wing, sure, wingLabel(run, wing)) then return false end
  run.pb = Records.get(db().records, run)
  if run.wingSure and not was and run.entryPos then
    local d = db()
    d.doors = type(d.doors) == "table" and d.doors or {}
    Wings.learn(d.doors, run.instanceID, run.wing, run.entryPos)
  end
  return true
end

-- A boss of a dungeon with wings was pulled or died: its wing is sure. Another wing than the
-- run's sure one = another run (same copy, same stay: not a new entry of the hour).
function T:_wingFromBoss(encounterID, name)
  local run = self.run
  if not run or not self.inInstance or not run:hasWings() then return end
  local id = scrubNum(encounterID)
  local info = id and Dungeons.forEncounter(id)
  if not info then info = Dungeons.find(run.instanceID, safeStr(name), db().learned) end
  local wing = info and info.dungeon
  if not wing or (wing == run.wing and run.wingSure) then return end
  if run.wingSure then
    local inst = { instanceID = run.instanceID, name = run.instanceName or run.name, difficulty = run.difficulty }
    self:StartRun(inst, run.copy, wing, true, nil)
  elseif self:_setWing(run, wing, true) then
    self:Refresh()
  end
end

-- Entering a dungeon with wings through a door: (wing | nil, sample | nil).
function T:_door(instanceID)
  local sample = Wings.fresh(self.outdoor, time())
  self.outdoor = nil   -- one sample, one entry
  if not sample then return nil, nil end
  local pos = { map = sample.map, x = sample.x, y = sample.y }
  return Wings.door(instanceID, pos, db().doors), pos
end

-- fromLoading: called on PLAYER_ENTERING_WORLD (a loading screen). Only then can we be in
-- another instance or copy, so only then a run starts or an entry counts; ZONE_CHANGED_NEW_AREA
-- inside an instance just pauses/resumes (a sub-zone that changes what GetInstanceInfo says
-- must not reset the run nor count one entry per border crossed).
-- sameCopy: a /reload or a login (PLAYER_ENTERING_WORLD isReloadingUi/isInitialLogin): it
-- never moves us to another copy, so a resumed run keeps it and only rebases its zoneUID.
function T:CheckZone(fromLoading, sameCopy)
  local inst = currentInstance()
  self.inInstance = inst ~= nil
  local run = self.run
  if inst then
    local trustCopy = not unstableCopy(inst.instanceID)
    local door, entryPos
    if fromLoading and not sameCopy and Dungeons.hasWings(inst.instanceID) then
      door, entryPos = self:_door(inst.instanceID)
    end
    local canResume = run and run:canResume(inst, RESUME_WINDOW, RESUME_WINDOW_FINISHED)
    if canResume and run.wing and door and door ~= run.wing and run.wingSure then
      canResume = false   -- the door of another wing: another run (docs/28)
    elseif canResume and run.wing and not door and entryPos and run.entryPos
      and not Wings.near(entryPos, run.entryPos) then
      canResume = false   -- a door not learned yet, but not the one this run came through
    end
    if not canResume then
      if fromLoading then
        self:StartRun(inst, nil, door, false, entryPos)
        self:_noteEntry(inst)
        self.copyCheck = trustCopy
        self.copyRebase = false
      end
    else
      fillDifficulty(run)
      if door and not run.wingSure then self:_setWing(run, door, false) end
      -- Same dungeon again: resume the clock; same copy or not is confirmed by the first
      -- cast (_onCast), which starts a new run if it is another copy.
      run:resume()
      if fromLoading and sameCopy then
        self.copyPending = false
        self.copyCheck = false
        self.copyRebase = trustCopy and run.copy ~= nil
      elseif fromLoading then
        self.copyPending = trustCopy and run.copy ~= nil
        self.copyCheck = trustCopy
        self.copyRebase = false
      end
      self:Refresh()
    end
    requestLockout()   -- the answer (UPDATE_INSTANCE_INFO) refreshes again
  else
    self.copyCheck = false
    self.copyRebase = false
    if run then run:pause() end   -- outside: the clock stops until we come back
  end
  self:_notify("zone")
end

-- /qdt new: forget the current run and start over (inside an instance) or just close it.
function T:NewRun()
  local inst = currentInstance()
  self.inInstance = inst ~= nil
  if inst then
    self:StartRun(inst)
  else
    self:_close()
    self:_notify("data")
  end
end

function T:History() return db().history end

-- A castGUID of the player inside the instance: which copy is this?
function T:_onCast(castGUID)
  if issecretvalue(castGUID) or type(castGUID) ~= "string" then return end
  local run = self.run
  if not run or not self.inInstance then return end
  local g = Guid.parse(castGUID)
  if not g or g.type ~= "Cast" or g.instanceID ~= run.instanceID then return end
  if unstableCopy(run.instanceID) then
    if self.copyPending then
      self.copyPending = false
      self:Refresh()
    end
    return
  end
  if self.copyRebase and type(g.zoneUID) == "string" and not issecretvalue(g.zoneUID) then
    -- After a /reload or login: same copy, possibly a new zoneUID. Adopt it (run + hour list).
    self.copyRebase = false
    local old = run.copy
    if old ~= g.zoneUID then
      run.copy = g.zoneUID
      Hourly.rebindCopy(db().hourly, time(), run.instanceID, old, g.zoneUID)
      self:_notify("data")
    end
    return
  end
  local seen = run:observeCopy(g.zoneUID)
  if seen == nil then return end   -- unusable zoneUID: the check stays open for the next cast
  local checking = self.copyCheck
  self.copyCheck = false
  if seen == "other" and not checking then
    -- Same stay, other zoneUID: impossible for a real copy change (no loading screen). This
    -- dungeon's castGUID does not carry the copy: stop trusting it, keep the run.
    markUnstableCopy(run.instanceID)
    if self.copyPending then
      self.copyPending = false
      self:Refresh()
    end
    return
  end
  if seen == "other" then
    -- First cast after a loading screen, another copy of this dungeon (the group leader's, or
    -- a reset): new run. The old one goes to the history only if it had kills (_close).
    local inst = { instanceID = run.instanceID, name = run.name, difficulty = run.difficulty }
    self:StartRun(inst, g.zoneUID)
    self:_noteEntry(inst, g.zoneUID)
    requestLockout()
    return
  end
  if seen == "first" then
    -- The copy of the entry noted when we walked in: a re-entry of a copy already counted
    -- this hour stops counting here.
    Hourly.bindCopy(db().hourly, time(), run.instanceID, g.zoneUID)
  end
  if seen ~= nil and self.copyPending then
    self.copyPending = false
    self:Refresh()
  elseif seen == "first" then
    self:_notify("data")
  end
end

------------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------------
-- PLAYER_ENTERING_WORLD: isInitialLogin, isReloadingUi
function T:PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi)
  local login = not issecretvalue(isInitialLogin) and isInitialLogin == true
  local reload = not issecretvalue(isReloadingUi) and isReloadingUi == true
  self:CheckZone(true, login or reload)
end

-- Deaths only count inside the instance, while the run is live (Run:addDeath guards the rest).
function T:GROUP_ROSTER_UPDATE() self:SampleGroup() end
function T:PLAYER_DEAD()
  if self.run and self.inInstance and self.run:addDeath() then self:_notify("data") end
end
function T:ZONE_CHANGED_NEW_AREA() self:CheckZone(false) end
function T:UPDATE_INSTANCE_INFO() self:Refresh() end

-- Logging out (or /reload) inside the instance: pause, so the time offline never counts.
-- On login PLAYER_ENTERING_WORLD -> CheckZone resumes it (or starts a new run).
function T:PLAYER_LOGOUT()
  local run = self.run
  if run and run:pause() then db().current = run:toTable() end
end

local function bossDied(name, encounterID)
  T:_wingFromBoss(encounterID, name)   -- first: another wing's boss starts its own run
  T:_startClock()
  local run = T.run
  local changed = run and T.inInstance and run:noteBossDeath()   -- before markKilled: the last boss ends the run
  if run and T.inInstance and run:markKilled(safeStr(name)) then
    run:creditKill(T:GroupMembers(), safeStr(name))   -- who was in the group for this boss (before archiving)
    changed = true
  end
  if changed then T:_notify("data") end
  C_Timer.After(REFRESH_DELAY, function()
    requestLockout()
    T:Refresh()
  end)
end

-- Remembers name -> encounterID when the table knows that ID (persisted, locale-proof).
local function learn(encounterID, encounterName)
  local id, name = scrubNum(encounterID), safeStr(encounterName)
  if not id or not name or not ns.InstanceDungeons.forEncounter(id) then return end
  local d = db()
  d.learned = d.learned or {}
  if d.learned[name] ~= id then
    d.learned[name] = id
    if T.run then T.run:reclassify() end
  end
end

-- ENCOUNTER_END: encounterID, encounterName, difficultyID, groupSize, success
function T:ENCOUNTER_END(encounterID, encounterName, _, _, success)
  if issecretvalue(success) or success ~= 1 then return end
  learn(encounterID, encounterName)
  bossDied(encounterName, encounterID)
end

-- ENCOUNTER_START: encounterID, encounterName -- the pull already says the wing (docs/28).
function T:ENCOUNTER_START(encounterID, encounterName)
  learn(encounterID, encounterName)
  self:_wingFromBoss(encounterID, encounterName)
end

-- BOSS_KILL: encounterID, encounterName (may not exist in every client: registered with pcall)
function T:BOSS_KILL(_, encounterName) bossDied(encounterName) end

-- CHAT_MSG_SYSTEM "<instance> has been reset." (INSTANCE_RESET_SUCCESS, measured in Forever):
-- the next entry is a new copy, so the run of that dungeon ends here. It also covers runs saved
-- without a copy (castGUID) and members who reset without casting afterwards.
function T:CHAT_MSG_SYSTEM(text)
  local run = self.run
  if not run then return end
  local name = Run.resetName(INSTANCE_RESET_SUCCESS, text, issecretvalue)
  if name and name == (run.instanceName or run.name) then
    self:_close()
    self.copyPending = false
    self:_notify("data")
  end
end

-- Money and reputation lines (F4). Only inside, with a live run. A secret line is dropped and
-- counted as degraded (chat can be locked down in 12.x clients).
local function chatLine(self, text, apply)
  local run = self.run
  if not run or not self.inInstance then return end
  if issecretvalue(text) then
    run.degraded = (run.degraded or 0) + 1
    return
  end
  if type(text) ~= "string" then return end
  if apply(run, text) then self:_notify("data") end
end

function T:CHAT_MSG_MONEY(text)
  chatLine(self, text, function(run, t) return run:addMoney(ChatParse.money(t, _G)) end)
end

function T:CHAT_MSG_COMBAT_FACTION_CHANGE(text)
  chatLine(self, text, function(run, t) return run:addRep(ChatParse.rep(t, _G)) end)
end

-- PARTY_KILL: attackerGUID, targetGUID. Inside a dungeon of Forever the target is SECRET (docs/16
-- §FDJ): the event is only "the group landed a killing blow". Neither arg is touched; the boss
-- deaths are taken out by Run:noteBossDeath (F4c).
function T:PARTY_KILL()
  self:_startClock()
  if self.run and self.inInstance and not self.copyPending and self.run:addKill() then self:_notify("data") end
end

-- UNIT_SPELLCAST_SENT: unit, target, castGUID, spellID (only fires for the player)
function T:UNIT_SPELLCAST_SENT(unit, _, castGUID)
  if issecretvalue(unit) or unit ~= "player" then return end
  self:_onCast(castGUID)
end

-- XP is sampled, not trusted to one event: in WoW Forever PLAYER_XP_UPDATE never fired during
-- a whole dungeon at level 26 (Ruins of Lordaeron, 2026-11-13). Every sample adds the delta
-- since the previous one, so extra samples are harmless.
function T:SampleXP()
  local cur = readXP()
  local prev = self.xpPrev
  self.xpPrev = cur
  local run = self.run
  if not (cur and prev and run and self.inInstance) then return end
  run.level = cur.level   -- the History tooltip says the level it reached ("level 53")
  local changed = run:addXP(Run.xpDelta(prev, cur))
  if cur.level > prev.level and run:addLevels(cur.level - prev.level) then changed = true end
  if changed then self:_notify("data") end
end

function T:PLAYER_XP_UPDATE(unit)
  if issecretvalue(unit) or (unit ~= nil and unit ~= "player") then return end
  self:SampleXP()
end
function T:CHAT_MSG_COMBAT_XP_GAIN() self:SampleXP() end
function T:PLAYER_LEVEL_UP() C_Timer.After(1, function() T:SampleXP() end) end
function T:PLAYER_REGEN_ENABLED() self:SampleXP() end
function T:PLAYER_REGEN_DISABLED() self:_startClock() end
function T:QUEST_TURNED_IN() C_Timer.After(1, function() T:SampleXP() end) end

local EVENTS = {
  "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "UPDATE_INSTANCE_INFO",
  "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL", "PLAYER_XP_UPDATE", "CHAT_MSG_COMBAT_XP_GAIN",
  "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "QUEST_TURNED_IN", "UNIT_SPELLCAST_SENT",
  "CHAT_MSG_SYSTEM", "PLAYER_LOGOUT", "PLAYER_DEAD",
  "CHAT_MSG_MONEY", "CHAT_MSG_COMBAT_FACTION_CHANGE", "GROUP_ROSTER_UPDATE", "PARTY_KILL",
}

local frame
function T:Init()
  local saved = db().current
  if saved then self.run = Run.fromTable(saved, deps) end
  self.xpPrev = readXP()

  frame = frame or CreateFrame("Frame")
  for _, ev in ipairs(EVENTS) do
    pcall(frame.RegisterEvent, frame, ev)   -- unknown event in this client: skip, do not break
  end
  frame:SetScript("OnEvent", function(_, event, ...)
    local handler = T[event]
    if not handler then return end
    local ok, err = pcall(handler, T, ...)
    if not ok then geterrorhandler()(err) end
  end)
  if C_Timer and C_Timer.NewTicker and not self.outdoorTicker then
    self.outdoorTicker = C_Timer.NewTicker(OUTDOOR_TICK, function()
      local ok, err = pcall(T.SampleOutdoor, T)
      if not ok then geterrorhandler()(err) end
    end)
  end
end
