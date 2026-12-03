---@diagnostic disable: undefined-global
-- modules/Loot/wow/UI.lua -- the Loot panels (plan M3 F2, artboards LootFlujo 1 / LootVarios A).
--
-- One panel per item up for a vote, hung UNDER the game's roll window (GroupLootFrameN) by
-- anchoring: we never SetPoint / SetScale / Hide a game frame (Need does; we do not). With one
-- item the panel is expanded (header "Votes 3/5" + one row per player); with several, each is
-- a folded strip that unfolds under the mouse (setting `list` = "hover" | "always").
-- When the game has no roll windows (EllesmereUI's own loot list, gamepad UI: docs/34) nothing
-- is drawn and nothing errors.
-- The example ("/qdt loot demo one|many") draws a flat REPLICA of the game window in its place
-- (owner, 2026-11-30) and drives the real model with core/Demo.lua.
-- The page preview (wow/Preview.lua, plan M3 F5) builds its panels and replicas with the same
-- functions (UI.NewPanel / UI.PaintPanel / UI.NewReplica), under its own parent.
local _, ns = ...
local L = ns.L
local S = ns.LootStyle
local Roll, View, Demo = ns.LootRoll, ns.LootView, ns.LootDemo
local issecretvalue = ns.issecretvalue

local UI = {}
ns.LootUI = UI

local kit, Weave
local C, SZ, FONT, R = S.C, S.SIZE, S.FONT, S.REPLICA
local pool, byDrop = {}, {}       -- free panels; drop -> panel on screen
local demo, demoTicker            -- running example
local replicas = {}               -- demo drop -> replica frame
local holder                      -- example stack anchor
local scheduled = false
local demoListeners = {}

local function setColor(tex, c) tex:SetColorTexture(c.r, c.g, c.b, c.a or 1) end

local function text(parent, font, color)
  local fs = kit.newText(parent, font)
  fs:SetShadowOffset(0, 0)          -- solid panel: no shadow, no outline (owner rule)
  fs:SetShadowColor(0, 0, 0, 0)
  fs:SetJustifyH("LEFT")
  if color then fs:SetTextColor(color.r, color.g, color.b, color.a or 1) end
  return fs
end

local function words()
  return { you = L.LOOT_YOU, main = L.LOOT_MAIN, off = L.LOOT_OFF }
end
UI.Words = words

local function setting(key)
  local db = ns.db and ns.db.loot
  local v = db and db[key]
  if v == nil then v = Roll.DEFAULTS[key] end
  return v
end

-- What View.panel needs from the settings (setting `spec`).
local function viewOpts() return { spec = setting("spec") } end
UI.ViewOpts = viewOpts

local function classColor(class)
  local t = type(class) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if type(t) == "table" and type(t.r) == "number" then return t end
  return C.cream
end

------------------------------------------------------------------------------
-- Motion: one Weave tween per panel over { alpha, height } (Craft motionBase / motionEasing).
------------------------------------------------------------------------------
local function motion(p)
  local m = kit.ctx:get()
  p.duration = m.motionBase or 0.2
  p.goal = Weave.signal({ 0, SZ.stripH })
  p.tween = Weave.tween(p.goal, { duration = p.duration,
    easing = Weave.easing[m.motionEasing] or Weave.easing.outQuad })
  p.effect = Weave.effect(function()
    local v = p.tween()
    if type(v) ~= "table" then return end
    p:SetAlpha(v[1])
    p:SetHeight(math.max(1, v[2]))
  end)
end

------------------------------------------------------------------------------
-- Panel
------------------------------------------------------------------------------
local function newRow(p)
  local r = {}
  r.icon = p.list:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(SZ.iconSize, SZ.iconSize)
  r.roll = text(p.list, FONT.lootRoll)
  r.roll:SetJustifyH("RIGHT")
  r.roll:SetWidth(SZ.rollCol)
  r.box = p.list:CreateTexture(nil, "ARTWORK")
  r.box:SetSize(SZ.classBox, SZ.classBox)
  r.name = text(p.list, FONT.lootRow)
  r.spec = text(p.list, FONT.lootSpec, C.muted)
  r.spec:SetJustifyH("RIGHT")
  return r
end

local function placeRow(p, r, i)
  local y = -(SZ.listPadY + (i - 1) * SZ.rowH)
  local mid = y - SZ.rowH / 2
  r.icon:ClearAllPoints()
  r.icon:SetPoint("LEFT", p.list, "TOPLEFT", SZ.padX + (SZ.iconCol - SZ.iconSize) / 2, mid)
  r.roll:ClearAllPoints()
  r.roll:SetPoint("LEFT", p.list, "TOPLEFT", SZ.padX + SZ.iconCol + SZ.colGap, mid)
  r.box:ClearAllPoints()
  r.box:SetPoint("LEFT", r.roll, "RIGHT", SZ.colGap, 0)
  r.spec:ClearAllPoints()
  r.spec:SetPoint("RIGHT", p.list, "TOPRIGHT", -SZ.padX, mid)
  r.name:ClearAllPoints()
  r.name:SetPoint("LEFT", r.box, "RIGHT", SZ.colGap, 0)
  r.name:SetPoint("RIGHT", r.spec, "LEFT", -SZ.colGap, 0)
end

-- parent nil = on screen under the game window (UIParent, DIALOG); else the page preview.
-- onHover(p) runs when the mouse enters or leaves (default: refresh the game panels).
local function build(parent, onHover)
  local p = CreateFrame("Frame", nil, parent or UIParent)
  if not parent then p:SetFrameStrata("DIALOG") end
  p:SetClipsChildren(true)
  p:EnableMouse(true)
  p.bg = p:CreateTexture(nil, "BACKGROUND")
  p.bg:SetAllPoints()
  setColor(p.bg, C.panel)
  p.border = kit.newBorder(p)
  kit.colorBorder(p.border, C.hairline)
  -- Header / strip: "Votes" + "3/5" (+ " · 1 Need" when folded).
  p.label = text(p, FONT.lootHead, C.muted)
  p.num = text(p, FONT.lootHeadNum, C.cream)
  p.num:SetPoint("LEFT", p.label, "RIGHT", 3, 0)
  p.needs = text(p, FONT.lootHead, C.gold)
  p.needs:SetPoint("LEFT", p.num, "RIGHT", 0, 0)
  p.rule = p:CreateTexture(nil, "ARTWORK")
  p.rule:SetHeight(1)
  setColor(p.rule, C.headRule)
  p.rule:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -SZ.headH)
  p.rule:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -SZ.headH)
  p.list = CreateFrame("Frame", nil, p)
  p.list:SetPoint("TOPLEFT", p.rule, "BOTTOMLEFT")
  p.list:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT")
  p.rows = {}
  local function hover(on)
    p.hovered = on
    if onHover then onHover(p) else UI:Refresh() end
  end
  p:SetScript("OnEnter", function() hover(true) end)
  p:SetScript("OnLeave", function() hover(false) end)
  p:SetScript("OnUpdate", function(self, dt)
    if not self.leaving then return end
    self.leaveLeft = self.leaveLeft - dt
    if self.leaveLeft <= 0 then
      self.leaving = false
      self:Hide()
      pool[#pool + 1] = self
    end
  end)
  motion(p)
  return p
end

function UI.NewPanel(parent, onHover)
  local p = build(parent, onHover)
  p.entering = true
  p:SetAlpha(0)
  return p
end

local function acquire()
  local p = table.remove(pool) or build()
  p.leaving, p.hovered, p.entering = false, false, true
  p:SetAlpha(0)
  p:Show()
  return p
end

local function dismiss(p)
  if p.leaving then return end
  p.leaving = true
  p.leaveLeft = p.duration
  p.goal:set({ 0, p:GetHeight() })
end

-- Paints a panel from View.panel(); returns its target height.
local function paint(p, v, expanded)
  local headPad = expanded and SZ.headH or SZ.stripH
  p.label:ClearAllPoints()
  p.label:SetPoint("LEFT", p, "TOPLEFT", SZ.padX, -headPad / 2)
  p.label:SetText(L.LOOT_VOTES)
  p.num:SetText(v.votes)
  p.needs:SetText((not expanded and v.need > 0) and (" · " .. L.LOOT_NEED_N:format(v.need)) or "")
  p.rule:SetShown(expanded)
  p.list:SetShown(expanded)
  if not expanded then return SZ.stripH end
  for i, row in ipairs(v.rows) do
    local r = p.rows[i]
    if not r then
      r = newRow(p)
      p.rows[i] = r
      placeRow(p, r, i)
    end
    kit.Craft.Icons.Apply(r.icon, S.VOTE_ICON[row.vote] or "clock", SZ.iconSize)
    local ic = S.VOTE_COLOR[row.vote] or C.muted
    r.icon:SetVertexColor(ic.r, ic.g, ic.b, 1)
    local rt = S.tone(row.rollTone)
    r.roll:SetText(row.roll)
    r.roll:SetTextColor(rt.r, rt.g, rt.b, 1)
    local cc = classColor(row.class)
    setColor(r.box, cc)
    r.name:SetText(row.name)
    r.name:SetTextColor(cc.r, cc.g, cc.b, 1)
    r.spec:SetText(row.spec or "")
    local a = row.dim and S.WAIT_ALPHA or 1
    for _, piece in ipairs({ r.icon, r.roll, r.box, r.name, r.spec }) do
      piece:SetAlpha(a)
      piece:Show()
    end
  end
  for i = #v.rows + 1, #p.rows do
    local r = p.rows[i]
    for _, piece in ipairs({ r.icon, r.roll, r.box, r.name, r.spec }) do piece:Hide() end
  end
  return SZ.headH + SZ.listPadY * 2 + #v.rows * SZ.rowH
end
UI.PaintPanel = paint

-- Tweens a painted panel to height h (fades in the first time).
local function place(p, h)
  if p.entering then
    p.entering = false
    p.tween:snap({ 0, h })
  end
  p.goal:set({ 1, h })
end
UI.Place = place

-- Height of a panel for `v` without painting it (the preview sizes its box with it).
function UI.PanelHeight(v, expanded)
  if not expanded then return SZ.stripH end
  return SZ.headH + SZ.listPadY * 2 + #v.rows * SZ.rowH
end

------------------------------------------------------------------------------
-- Where each item's panel hangs: the game window showing its rollID, or the example replica.
------------------------------------------------------------------------------
local function shown(f)
  local ok, v = pcall(f.IsShown, f)
  return ok and not issecretvalue(v) and v == true
end

local function gameWindowFor(rollID)
  for i = 1, 4 do
    local f = _G["GroupLootFrame" .. i]
    if type(f) == "table" and shown(f) then
      local id = f.rollID
      if not issecretvalue(id) and type(id) == "number" and id == rollID then return f end
    end
  end
  return nil
end

-- Whether a panel of height h fits under `frame` before the screen's bottom edge. A frame we
-- cannot measure (pcall fails, secret, nil) counts as room: hang below, as before.
local function roomBelow(frame, p, h)
  local ok, bottom = pcall(frame.GetBottom, frame)
  if not ok or issecretvalue(bottom) or type(bottom) ~= "number" then return true end
  local okS, fs = pcall(frame.GetEffectiveScale, frame)
  local okP, ps = pcall(p.GetEffectiveScale, p)
  if not (okS and okP) or issecretvalue(fs) or issecretvalue(ps)
    or type(fs) ~= "number" or type(ps) ~= "number" then return true end
  return bottom * fs - h * ps >= 0
end

local function targets()
  local list = {}
  if demo then
    for _, d in ipairs(demo.store.drops) do
      if replicas[d] then list[#list + 1] = { drop = d, frame = replicas[d] } end
    end
    return list
  end
  local Rolls = ns.LootRolls
  if not (Rolls and ns.lootLoaded) then return list end
  for _, d in ipairs(Rolls.store.drops) do
    local f = d.open and gameWindowFor(d.rollID)
    if f then list[#list + 1] = { drop = d, frame = f } end
  end
  return list
end

function UI:Refresh()
  if not kit then return end
  local list = targets()
  local seen = {}
  local mode = setting("list")
  for _, t in ipairs(list) do
    local p = byDrop[t.drop]
    if not p or p.leaving then
      p = acquire()
      byDrop[t.drop] = p
    end
    seen[t.drop] = true
    local expanded = View.expanded(mode, #list, p.hovered)
    local v = View.panel(t.drop, words(), SZ.maxRows, viewOpts())
    local h = paint(p, v, expanded)
    p:ClearAllPoints()
    local ok
    -- Sides chosen by the OPEN height, so hovering a strip never flips it (and loses the hover).
    if roomBelow(t.frame, p, UI.PanelHeight(v, true)) then
      ok = pcall(p.SetPoint, p, "TOPLEFT", t.frame, "BOTTOMLEFT", 0, 0)
      ok = ok and pcall(p.SetPoint, p, "TOPRIGHT", t.frame, "BOTTOMRIGHT", 0, 0)
    else   -- window near the screen's bottom edge: hang above it instead of off-screen
      ok = pcall(p.SetPoint, p, "BOTTOMLEFT", t.frame, "TOPLEFT", 0, 0)
      ok = ok and pcall(p.SetPoint, p, "BOTTOMRIGHT", t.frame, "TOPRIGHT", 0, 0)
    end
    if not ok then
      dismiss(p)
    else
      place(p, h)
    end
  end
  for d, p in pairs(byDrop) do
    if not seen[d] then
      dismiss(p)
      byDrop[d] = nil
    end
  end
end

-- Coalesces the bursts (container update + OnShow + model change) into one refresh next frame.
local function schedule()
  if scheduled then return end
  scheduled = true
  C_Timer.After(0, function()
    scheduled = false
    UI:Refresh()
  end)
end
UI.Schedule = schedule

------------------------------------------------------------------------------
-- Example: replica of the game's roll window (flat, palette colors) + the demo model.
------------------------------------------------------------------------------
local function newReplica(parent)
  local f = CreateFrame("Frame", nil, parent or holder)
  f:SetSize(R.w, R.h)
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  setColor(f.bg, C.replicaBg)
  f.border = kit.newBorder(f)
  kit.colorBorder(f.border, C.replicaEdge)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetSize(R.icon, R.icon)
  f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", R.iconX, R.iconY)
  f.name = text(f, FONT.lootRow)
  f.name:SetPoint("TOPLEFT", f, "TOPLEFT", R.nameX, R.nameY)
  f.name:SetWidth(R.nameW)
  local function button(file, x, y)
    local b = f:CreateTexture(nil, "ARTWORK")
    b:SetSize(R.button, R.button)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
    b:SetTexture(file)
    return b
  end
  button([[Interface\Buttons\UI-GroupLoot-Dice-Up]], R.needX, R.needY)
  button([[Interface\Buttons\UI-GroupLoot-Pass-Up]], R.passX, R.passY)
  button([[Interface\Buttons\UI-GroupLoot-Coin-Up]], R.greedX, R.greedY)
  f.track = f:CreateTexture(nil, "ARTWORK")
  f.track:SetSize(R.barW, R.barH)
  f.track:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", R.iconX, 6)
  setColor(f.track, C.track)
  f.fill = f:CreateTexture(nil, "OVERLAY")
  f.fill:SetHeight(R.barH)
  f.fill:SetPoint("LEFT", f.track, "LEFT")
  setColor(f.fill, C.gold)
  f.tag = text(f, FONT.lootSpec, C.muted)
  f.tag:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -6, 2)
  f.tag:SetText(L.LOOT_EXAMPLE)
  return f
end
UI.NewReplica = newReplica

-- Puts a drop on a replica: icon, name in its quality color, time bar at `now`.
local function fillReplica(f, d, now)
  f.icon:SetTexture(d.icon)
  f.name:SetText(d.name or "")
  local q = ITEM_QUALITY_COLORS and d.quality and ITEM_QUALITY_COLORS[d.quality]
  local qc = (type(q) == "table" and type(q.r) == "number") and q or C.cream
  f.name:SetTextColor(qc.r, qc.g, qc.b, 1)
  local left = d.endsAt and math.max(0, d.endsAt - now) or 0
  f.fill:SetWidth(math.max(1, R.barW * left / 60))
end
UI.FillReplica = fillReplica

local function layoutReplicas(now)
  local y = 0
  local strip = SZ.stripH   -- room for the folded strip; an unfolded list overlaps, like the game's
  for _, d in ipairs(demo.store.drops) do
    local f = replicas[d]
    if not f then
      f = newReplica()
      replicas[d] = f
    end
    fillReplica(f, d, now)
    f:ClearAllPoints()
    f:SetPoint("BOTTOM", holder, "BOTTOM", 0, y)
    f:Show()
    y = y + R.h + strip + SZ.stackGap
  end
  for d, f in pairs(replicas) do
    local alive = false
    for _, x in ipairs(demo.store.drops) do if x == d then alive = true break end end
    if not alive then
      f:Hide()
      replicas[d] = nil
    end
  end
end

local function demoChanged()
  for _, fn in ipairs(demoListeners) do fn(demo ~= nil) end
end

local function stopDemo()
  local was = demo ~= nil
  if demoTicker then demoTicker:Cancel() end
  demoTicker = nil
  for d, f in pairs(replicas) do
    f:Hide()
    replicas[d] = nil
  end
  demo = nil
  UI:Refresh()
  if was then demoChanged() end
end

local function tickDemo()
  if not demo then return end
  local now = GetTime()
  Demo.advance(demo, now)
  Roll.expire(demo.store, now, setting("linger"))
  layoutReplicas(now)
  UI:Refresh()
  if Demo.finished(demo) then stopDemo() end
end

-- "/qdt loot demo one|many|off". Returns false for an unknown name.
function UI:Demo(name)
  if not kit then return false end
  if name == "off" then
    stopDemo()
    return true
  end
  local d = Demo.new(name, GetTime())
  if not d then return false end
  stopDemo()
  demo = d
  holder:ClearAllPoints()
  -- Where the game would show its windows: over its container if it exists (anchored only,
  -- never moved), else bottom center.
  local glc = _G.GroupLootContainer
  if type(glc) == "table" and not pcall(holder.SetPoint, holder, "BOTTOM", glc, "BOTTOM", 0, 0) then glc = nil end
  if type(glc) ~= "table" then holder:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220) end
  tickDemo()
  demoTicker = C_Timer.NewTicker(0.1, tickDemo)
  demoChanged()
  return true
end

function UI:DemoRunning() return demo ~= nil end

-- fn(running) when the example starts or stops (the page's «Try an example» button).
function UI:OnDemoChange(fn) demoListeners[#demoListeners + 1] = fn end

-- With the gamepad UI the game draws no roll windows we can hang from: say it once (plan F5).
local function gamepadNotice()
  local db = ns.db and ns.db.loot
  if not db or db.padNoticed or type(IsGamepadUIEnabled) ~= "function" then return end
  local ok, on = pcall(IsGamepadUIEnabled)
  if ok and not issecretvalue(on) and on == true then
    db.padNoticed = true
    ns.say(L.LOOT_PAD_NOTICE)
  end
end

------------------------------------------------------------------------------
function UI:Init()
  if kit then return end
  kit = ns.Kit and ns.Kit:Get()
  if not kit then return end
  Weave = LibStub("Weave-1.0")
  holder = CreateFrame("Frame", nil, UIParent)
  holder:SetSize(R.w, 1)
  holder:SetFrameStrata("DIALOG")
  if ns.LootRolls then ns.LootRolls:OnChange(schedule) end
  if type(GroupLootContainer_Update) == "function" then hooksecurefunc("GroupLootContainer_Update", schedule) end
  for i = 1, 4 do
    local f = _G["GroupLootFrame" .. i]
    if type(f) == "table" and type(f.HookScript) == "function" then
      pcall(f.HookScript, f, "OnShow", schedule)
      pcall(f.HookScript, f, "OnHide", schedule)
    end
  end
  if ns.lootLoaded then gamepadNotice() end
end
