---@diagnostic disable: undefined-global
-- modules/InstanceTracker/wow/HistoryTab.lua -- the History tab of the module page (plan M1 F6d,
-- artboard «Instance Tracker · Historial con tooltip por fila», docs/29).
--
-- Filter bar (three Craft.Select: dungeon, difficulty, character; the "Show unfinished" switch,
-- off by default; "Instances last hour" on the right), the column header outside the scroll,
-- the table inside a Craft.Scroll (day separators + one row per run, frames made once and
-- reused) and the footer. Hovering a row opens its tooltip (group, result, bosses): our own
-- frame, not Craft.Tooltip (columns, icons and mixed colors, docs/30), animated with Weave.
-- WHAT each cell and the tooltip say comes from core/History.lua (pure, tested); colors and
-- sizes from core/Style.lua. Works with the module switched off: it only reads the saved history.
-- Built by wow/Page.lua with the main window's building blocks.
local _, ns = ...
local L = ns.L

local Tab = {}
ns.InstanceHistoryTab = Tab

local RAIL = 8      -- Craft.Scroll's rail (Craft px): it goes into the page margin, as on Summary
local ALL = "*"     -- the "All" option of every filter

local History, Hourly, Format = ns.InstanceHistory, ns.InstanceHourly, ns.Format
local Style, C, FONT, S
local Craft, B, kit
local P = {}        -- widgets
local rows, seps = {}, {}   -- reused row and day separator frames
local filters = { dungeon = ALL, difficulty = ALL, char = ALL }
local showOpen = false      -- "Show unfinished" (docs/29: off by default)
local optionSig = {}
local shown, lastSig = 0, nil
local Tip = {}      -- the row tooltip

local function db() return ns.db.instanceTracker end
local function history() return db().history or {} end

local function tone(name) return Style.TONE[name] or C[name] or C.cream end

local function paint(fs, text, toneName)
  fs:SetText(text or History.DASH)
  local c = tone(toneName)
  fs:SetTextColor(c.r, c.g, c.b, c.a or 1)
end

local function setColor(tex, c) tex:SetColorTexture(c.r, c.g, c.b, c.a or 1) end

local function newCell(parent, font)
  local fs = B.text(parent, font)
  fs:SetWordWrap(false)
  fs:SetNonSpaceWrap(false)
  return fs
end

-- Cuts `fs` with "..." to `room` px when its text is wider (width 0 = natural).
local function fit(fs, room)
  fs:SetWidth(0)
  if math.ceil(fs:GetStringWidth()) > room then fs:SetWidth(math.max(1, room)) end
end

local DATE_L, FOOT_L, CELL_L

local function rowOpts()
  return { now = time(), date = date, L = DATE_L, wings = L.IT_WINGS, cellL = CELL_L }
end

------------------------------------------------------------------------------
-- Filters
------------------------------------------------------------------------------
local function withAll(label, list)
  local out = { { value = ALL, label = label } }
  for _, o in ipairs(list) do out[#out + 1] = o end
  return out
end

-- Rebuilds a Select's options only when they changed; a value that is gone falls back to All.
local function syncOptions(key, sel, options)
  local parts = {}
  for i, o in ipairs(options) do parts[i] = tostring(o.value) end
  local sig = table.concat(parts, "\0")
  if optionSig[key] ~= sig then
    optionSig[key] = sig
    sel:SetOptions(options)
  end
  local found = false
  for _, o in ipairs(options) do if o.value == filters[key] then found = true end end
  if not found then filters[key] = ALL end
  sel:SetValue(filters[key])
end

local function syncFilters(list)
  local o = History.options(list)
  local dungeons, diffs, chars = {}, {}, {}
  for i, d in ipairs(o.dungeons) do dungeons[i] = { value = d.key, label = d.label } end
  for i, d in ipairs(o.difficulties) do diffs[i] = { value = d, label = d } end
  for i, c in ipairs(o.chars) do chars[i] = { value = c.key, label = c.label } end
  syncOptions("dungeon", P.dungeon, withAll(L.IT_H_ALL_F, dungeons))
  syncOptions("difficulty", P.difficulty, withAll(L.IT_H_ALL_F, diffs))
  syncOptions("char", P.char, withAll(L.IT_H_ALL_M, chars))
end

-- The three selects (and, when `withOpen`, the "Show unfinished" switch).
local function activeFilter(withOpen)
  local f = {}
  for k, v in pairs(filters) do if v ~= ALL then f[k] = v end end
  if withOpen then f.unfinished = showOpen end
  return f
end

------------------------------------------------------------------------------
-- Row tooltip (artboard: 350 px, solid panel, gold border; header, GROUP, RESULT, BOSSES)
------------------------------------------------------------------------------
local ROLE_ICON = { TANK = "shield", HEALER = "heart-plus", DAMAGER = "swords" }
local ROLE_TONE = { TANK = "turquoise", HEALER = "gold", DAMAGER = "red" }

-- Race icon of the game's atlas ("raceicon-nightelf-female"); nil when the client has none.
local RACE_ATLAS = { scourge = "undead" }
local function raceAtlas(race, sex)
  if type(race) ~= "string" then return nil end
  local r = race:lower()
  local name = ("raceicon-%s-%s"):format(RACE_ATLAS[r] or r, sex == 3 and "female" or "male")
  if not (C_Texture and C_Texture.GetAtlasInfo) then return nil end
  local ok, info = pcall(C_Texture.GetAtlasInfo, name)
  return ok and info and name or nil
end

-- Class color and name of a saved member (tokens from our own SavedVariables: never secret).
local function classColor(class)
  local t = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if type(t) == "table" and type(t.r) == "number" then return { r = t.r, g = t.g, b = t.b, a = 1 } end
  return C.cream
end

local function className(class, sex)
  if not class then return nil end
  local names = sex == 3 and LOCALIZED_CLASS_NAMES_FEMALE or LOCALIZED_CLASS_NAMES_MALE
  return type(names) == "table" and names[class] or nil
end

local function tipText(font, color, justify)
  local fs = B.text(Tip.frame, font, color, justify)
  fs:SetWordWrap(false)
  fs:SetNonSpaceWrap(false)
  return fs
end

local function tipLabel(i)
  local fs = Tip.labels[i]
  if fs then return fs end
  fs = tipText(FONT.tipSection, C.muted)
  Tip.labels[i] = fs
  return fs
end

local function tipLine(i)
  local line = Tip.lines[i]
  if line then return line end
  line = CreateFrame("Frame", nil, Tip.frame)
  line.race = line:CreateTexture(nil, "ARTWORK")
  line.race:SetSize(S.tipRace, S.tipRace)
  line.role = line:CreateTexture(nil, "ARTWORK")
  line.role:SetSize(S.tipRole, S.tipRole)
  line.left = B.text(line, FONT.tipText)
  line.left:SetWordWrap(false)
  line.right = B.text(line, FONT.tipText, nil, "RIGHT")
  line.right:SetWordWrap(false)
  line.right:SetPoint("RIGHT", line, "RIGHT", 0, 0)
  Tip.lines[i] = line
  return line
end

-- spec = { icons, race (atlas), role (TANK...), left, leftColor, leftFont, right, rightColor, rightFont }
local function fillLine(line, spec, inner)
  local x = 0
  line.race:SetShown(spec.icons and spec.race ~= nil)
  line.role:SetShown(spec.icons and spec.role ~= nil)
  if spec.icons then
    line.race:ClearAllPoints()
    line.race:SetPoint("LEFT", line, "LEFT", x, 0)
    if spec.race then line.race:SetAtlas(spec.race) end
    x = x + S.tipRace + S.tipIconGap
    line.role:ClearAllPoints()
    line.role:SetPoint("LEFT", line, "LEFT", x, 0)
    if spec.role then
      Craft.Icons.Apply(line.role, ROLE_ICON[spec.role], S.tipRole)
      local c = tone(ROLE_TONE[spec.role])
      line.role:SetVertexColor(c.r, c.g, c.b, 1)
    end
    x = x + S.tipRole + S.tipIconGap   -- unknown role: the slot stays, the names stay aligned
  end
  kit.applyFontOf(line.left, spec.leftFont or FONT.tipText)
  kit.applyFontOf(line.right, spec.rightFont or FONT.tipText)
  kit.setText(line.left, spec.left, spec.leftColor or C.sand)
  line.left:ClearAllPoints()
  line.left:SetPoint("LEFT", line, "LEFT", x, 0)
  line.right:SetShown(spec.right ~= nil)
  local room = inner - x
  if spec.right then
    kit.setText(line.right, spec.right, spec.rightColor or C.cream)
    room = room - math.ceil(line.right:GetStringWidth()) - S.tipIconGap
  end
  fit(line.left, room)
  local h = math.ceil(math.max(line.left:GetStringHeight(), spec.right and line.right:GetStringHeight() or 0))
  if spec.icons then h = math.max(h, S.tipRace) end
  line:SetSize(inner, h)
  return h
end

-- The sections of the tooltip as label + line specs; empty ones are left out.
local function tipSections(d)
  local out = {}
  -- GROUP: tank, healer, damage, unknown; the player last of their role, "you · Paladin".
  local group, icons = {}, false
  for _, m in ipairs(d.members) do
    if not m.bare then icons = true end
  end
  for _, m in ipairs(d.members) do
    local cls = className(m.class, m.sex)
    local note = cls
    if m.self then note = cls and (L.IT_H_T_YOU .. " \194\183 " .. cls) or L.IT_H_T_YOU end
    group[#group + 1] = { icons = icons, race = raceAtlas(m.race, m.sex), role = m.role,
      left = History.charName(m.name), leftColor = m.class and classColor(m.class) or C.cream,
      right = note, rightColor = C.tickIdle, rightFont = FONT.tipNote }
  end
  if #group > 0 then out[#out + 1] = { label = L.IT_H_T_GROUP, lines = group } end
  -- RESULT: XP (+ the level it reached), gold, reputation per faction.
  local result = {}
  if d.xp then
    local xp = "+" .. Format.thousands(d.xp)
    if d.levels then
      local lv = d.level and L.IT_H_T_LEVEL:format(d.level)
        or (d.levels == 1 and L.IT_H_T_LEVELS1 or L.IT_H_T_LEVELS:format(d.levels))
      xp = xp .. " \194\183 " .. lv
    end
    result[#result + 1] = { left = L.IT_H_T_XP, right = xp, rightColor = C.xpLight }
  end
  if d.copper and d.copper > 0 then
    result[#result + 1] = { left = L.IT_H_T_GOLD, right = ns.InstanceTrackerUI.coinText(d.copper) }
  end
  for _, r in ipairs(d.rep or {}) do
    result[#result + 1] = { left = r.name, right = (r.amount > 0 and "+" or "") .. Format.thousands(r.amount) }
  end
  if #result > 0 then out[#out + 1] = { label = L.IT_H_T_RESULT, lines = result } end
  -- BOSSES: split of each kill and its delta against the record's split (muted: docs/30 §5).
  local bosses = {}
  for _, b in ipairs(d.bosses) do
    local right = b.time
    if b.delta then right = right .. " " .. Style.code("muted") .. b.delta .. "|r" end
    bosses[#bosses + 1] = { left = b.name, right = right }
  end
  if #bosses > 0 then out[#out + 1] = { label = L.IT_H_T_BOSSES, lines = bosses } end
  return out
end

local function renderTip(d)
  local f = Tip.frame
  local inner = S.tipW - 2 * S.tipPad
  local y = S.tipPad
  -- Header: dungeon + difficulty badge, wing · date, then the time, delta, record and deaths.
  kit.setText(f.title, d.dungeon, C.cream)
  f.tag:SetShown(d.difficulty ~= nil)
  local tagW = 0
  if d.difficulty then
    kit.setTag(f.tag, d.difficulty, C.sand, C.goldSoft)
    tagW = math.ceil(f.tag:GetWidth()) + S.histTagGap
  end
  fit(f.title, inner - tagW)
  f.title:ClearAllPoints()
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", S.tipPad, -y)
  y = y + math.ceil(math.max(f.title:GetStringHeight(), d.difficulty and f.tag:GetHeight() or 0)) + S.tipLine
  f.sub:SetShown(d.sub ~= nil)
  if d.sub then
    kit.setText(f.sub, d.sub, C.muted)
    fit(f.sub, inner)
    f.sub:ClearAllPoints()
    f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", S.tipPad, -y)
    y = y + math.ceil(f.sub:GetStringHeight()) + S.tipLine
  end
  y = y + S.tipTimeTop
  paint(f.time, d.time, d.timeTone)
  f.time:ClearAllPoints()
  f.time:SetPoint("TOPLEFT", f, "TOPLEFT", S.tipPad, -y)
  local last = f.time
  f.delta:SetShown(d.delta ~= nil)
  if d.delta then
    paint(f.delta, d.delta, d.deltaTone)
    f.delta:ClearAllPoints()
    f.delta:SetPoint("BOTTOMLEFT", last, "BOTTOMRIGHT", S.tipTimeGap, 0)
    last = f.delta
  end
  f.record:SetShown(d.record ~= nil)
  if d.record then
    paint(f.record, L.IT_H_BEST:format(Format.clock(d.record)), "muted")
    f.record:ClearAllPoints()
    f.record:SetPoint("BOTTOMLEFT", last, "BOTTOMRIGHT", S.tipTimeGap, 0)
  end
  f.deaths:SetShown(d.deaths > 0)
  if d.deaths > 0 then
    paint(f.deaths, (d.deaths == 1 and L.IT_DEATH or L.IT_DEATHS):format(d.deaths), "behind")
    f.deaths:ClearAllPoints()
    f.deaths:SetPoint("BOTTOMRIGHT", f.time, "BOTTOMLEFT", inner, 0)
  end
  y = y + math.ceil(f.time:GetStringHeight())
  -- Sections
  local nl, nline = 0, 0
  for _, sec in ipairs(tipSections(d)) do
    y = y + S.tipSection + S.tipLabelTop
    nl = nl + 1
    local lbl = tipLabel(nl)
    lbl:SetText(sec.label)
    lbl:ClearAllPoints()
    lbl:SetPoint("TOPLEFT", f, "TOPLEFT", S.tipPad, -y)
    lbl:Show()
    y = y + math.ceil(lbl:GetStringHeight())
    for _, spec in ipairs(sec.lines) do
      y = y + S.tipLine
      nline = nline + 1
      local line = tipLine(nline)
      local h = fillLine(line, spec, inner)
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", f, "TOPLEFT", S.tipPad, -y)
      line:Show()
      y = y + h
    end
  end
  for i = nl + 1, #Tip.labels do Tip.labels[i]:Hide() end
  for i = nline + 1, #Tip.lines do Tip.lines[i]:Hide() end
  f:SetSize(S.tipW, y + S.tipPad)
end

-- Next to the hovered row, from the Duration column (the artboard), below it; above when the
-- screen has no room under the row. `v` = the motion (0..1): it slides into place.
local function placeTip(v)
  local r, f = Tip.anchor, Tip.frame
  if not r then return end
  local rowW = r:GetWidth() or 0
  local x = math.max(0, math.min(r.tipX or 0, rowW - S.tipW))
  local slide = (1 - (v or 1)) * Tip.slide
  f:ClearAllPoints()
  local bottom = r:GetBottom()
  if bottom and bottom - S.tipOffset - f:GetHeight() < 0 then
    f:SetPoint("BOTTOMLEFT", r, "TOPLEFT", x, S.tipOffset - slide)
  else
    f:SetPoint("TOPLEFT", r, "BOTTOMLEFT", x, -S.tipOffset + slide)
  end
end

-- Motion (memory «Componentes animados»): the theme's overlay tokens, as Craft's popovers.
local function tipMotion()
  local Weave = LibStub("Weave-1.0")
  local m = kit.ctx:get()
  Tip.slide = m.motionSlide or 8
  Tip.goal = Weave.signal(0)
  Tip.tween = Weave.tween(Tip.goal, { duration = m.motionFast or 0.12,
    easing = Weave.easing[m.motionEasing] or Weave.easing.outQuad })
  Tip.fx = Weave.effect(function()
    local v = Tip.tween()
    if type(v) ~= "number" then return end
    Tip.v = v
    Tip.frame:SetAlpha(v)
    placeTip(v)
    if v <= 0 and Tip.goal:peek() == 0 then Tip.frame:Hide() end
  end)
end

local function showTip(r)
  if not (Tip.frame and r.run) then return end
  local d = History.detail(r.run, rowOpts())
  if not d then return end
  Tip.anchor = r
  renderTip(d)
  local f = Tip.frame
  if not f:IsShown() then
    f:SetAlpha(0)
    f:Show()
  end
  placeTip(Tip.v or 0)   -- another row while it is shown: the effect does not run again
  Tip.goal:set(1)
end

local function hideTip(now)
  if not Tip.goal then return end
  Tip.goal:set(0)
  if now then Tip.tween:snap(0) end
end

local function buildTip(pane)
  local f = CreateFrame("Frame", nil, pane)
  f:SetFrameStrata("TOOLTIP")
  f:SetClampedToScreen(true)
  f:Hide()
  Tip.frame = f
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  setColor(bg, C.panel)
  kit.colorBorder(kit.newBorder(f), C.tipBorder)
  f.title = tipText(FONT.tipTitle, C.cream)
  f.tag = kit.newTag(f, FONT.histTag, S.tagPadX, 0)
  f.tag:SetPoint("LEFT", f.title, "RIGHT", S.histTagGap, 0)
  f.sub = tipText(FONT.tipSub, C.muted)
  f.time = tipText(FONT.tipTime, C.cream)
  f.delta = tipText(FONT.tipText, C.cream)
  f.record = tipText(FONT.tipSub, C.muted)
  f.deaths = tipText(FONT.tipText, C.red, "RIGHT")
  Tip.labels, Tip.lines = {}, {}
  tipMotion()
  pane:HookScript("OnHide", function() hideTip(true) end)
end

------------------------------------------------------------------------------
-- Table
------------------------------------------------------------------------------
-- The dungeon cell: name + difficulty badge, the wing on a second line (4 px of air).
local function placeDungeon(r)
  local c = r.cols and r.cols[2]
  if not c then return end
  local wing = r.wing:IsShown()
  local wingH = wing and math.ceil(r.wing:GetStringHeight()) or 0
  local nameH = math.ceil(r.name:GetStringHeight())
  local lift = wing and (wingH + S.histWingGap) / 2 or 0
  r.name:ClearAllPoints()
  r.name:SetPoint("LEFT", r, "LEFT", c.x, lift)
  local tagW = r.tag:IsShown() and (math.ceil(r.tag:GetWidth()) + S.histTagGap) or 0
  fit(r.name, c.w - tagW)
  if wing then
    r.wing:ClearAllPoints()
    r.wing:SetPoint("TOPLEFT", r, "LEFT", c.x, lift - nameH / 2 - S.histWingGap)
    r.wing:SetWidth(math.max(1, c.w))
  end
end

local CELL_COLS = { hour = 1, time = 3, delta = 4, char = 6 }

local function layoutRow(r, width)
  local cols = History.columns(width, S.histGap, S.histPadX)
  r.cols = cols
  r.tipX = cols[3].x
  for key, i in pairs(CELL_COLS) do
    local fs, c = r[key], cols[i]
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", r, "LEFT", c.x, 0)
    fs:SetWidth(math.max(1, c.w))
  end
  local g = cols[5]
  r.users:ClearAllPoints()
  r.users:SetPoint("LEFT", r, "LEFT", g.x, 0)
  r.party:ClearAllPoints()
  r.party:SetPoint("LEFT", r.users, "RIGHT", S.histIconGap, 0)
  r.party:SetWidth(math.max(1, g.w - S.histUsers - S.histIconGap))
  placeDungeon(r)
end

local function rowEnter(r)
  r.hover:Show()
  r.bar:Show()
  showTip(r)
end

local function rowLeave(r)
  r.hover:Hide()
  r.bar:Hide()
  hideTip()
end

local function getRow(i)
  local r = rows[i]
  if r then return r end
  r = CreateFrame("Frame", nil, P.child)
  r:SetHeight(S.histRowH)
  r:EnableMouse(true)
  r.wash = r:CreateTexture(nil, "BACKGROUND")
  r.wash:SetAllPoints()
  setColor(r.wash, C.recordWash)
  r.hover = r:CreateTexture(nil, "BACKGROUND", nil, 1)
  r.hover:SetAllPoints()
  setColor(r.hover, C.goldHover)
  r.hover:Hide()
  r.bar = r:CreateTexture(nil, "ARTWORK")
  r.bar:SetPoint("TOPLEFT")
  r.bar:SetPoint("BOTTOMLEFT")
  r.bar:SetWidth(S.histHoverBar)
  setColor(r.bar, C.gold)
  r.bar:Hide()
  local rule = B.hline(r, C.hairlineSoft)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  r.hour = newCell(r, FONT.histCell)
  r.name = newCell(r, FONT.histCell)
  r.tag = kit.newTag(r, FONT.histTag, S.tagPadX, 0)
  r.tag:SetPoint("LEFT", r.name, "RIGHT", S.histTagGap, 0)
  r.wing = newCell(r, FONT.histTag)
  r.time = newCell(r, FONT.histCell)
  r.delta = newCell(r, FONT.histCell)
  r.users = r:CreateTexture(nil, "ARTWORK")
  r.users:SetSize(S.histUsers, S.histUsers)
  Craft.Icons.Apply(r.users, "users", S.histUsers)
  r.users:SetVertexColor(C.muted.r, C.muted.g, C.muted.b, 1)
  r.party = newCell(r, FONT.histSmall)
  r.char = newCell(r, FONT.histSmall)
  r:SetScript("OnEnter", rowEnter)
  r:SetScript("OnLeave", rowLeave)
  layoutRow(r, P.child:GetWidth())
  rows[i] = r
  return r
end

local function getSep(i)
  local s = seps[i]
  if s then return s end
  s = CreateFrame("Frame", nil, P.child)
  s:SetHeight(S.histSepH)
  s.text = newCell(s, FONT.histSep)
  s.text:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", S.histPadX, S.histSepPadB)
  s.text:SetPoint("RIGHT", s, "RIGHT", -S.histPadX, 0)
  local rule = B.hline(s, C.goldRule)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  seps[i] = s
  return s
end

local function fillRow(r, item)
  local cells = History.cells(item.row, CELL_L)
  r.run = item.run
  paint(r.hour, cells.hour.text, cells.hour.tone)
  paint(r.name, cells.dungeon.text, cells.dungeon.tone)
  r.tag:SetShown(cells.difficulty ~= nil)
  if cells.difficulty then kit.setTag(r.tag, cells.difficulty, C.sand, C.goldSoft) end
  r.wing:SetShown(cells.wing ~= nil)
  if cells.wing then paint(r.wing, cells.wing, "muted") end
  paint(r.time, cells.time.text, cells.time.tone)
  paint(r.delta, cells.delta.text, cells.delta.tone)
  paint(r.party, cells.group.text, cells.group.tone)
  paint(r.char, cells.char.text, cells.char.tone)
  r.wash:SetShown(cells.record)
  placeDungeon(r)
  r:Show()
end

local function place(frame, y, h)
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", P.child, "TOPLEFT", 0, -y)
  frame:SetPoint("TOPRIGHT", P.child, "TOPRIGHT", 0, -y)
  frame:SetHeight(h)
end

local function relayout()
  if P.head then
    local cols = History.columns(P.head:GetWidth(), S.histGap, S.histPadX)
    for i, col in ipairs(History.COLUMNS) do
      local fs, c = P.headCells[col.key], cols[i]
      fs:ClearAllPoints()
      fs:SetPoint("LEFT", P.head, "LEFT", c.x, 0)
      fs:SetWidth(math.max(1, c.w))
    end
  end
  local w = P.child and P.child:GetWidth() or 0
  if w <= 0 then return end
  for _, r in ipairs(rows) do layoutRow(r, w) end
end

------------------------------------------------------------------------------
-- Refresh
------------------------------------------------------------------------------
function Tab:RefreshHour()
  if not P.hourNum then return end
  local h = Hourly.snapshot(db().hourly, time())
  local s = ("%d/%d"):format(h.count, h.limit)
  P.hourNum:SetText(s)
  P.footHourNum:SetText(s)
end

-- The bar at the window's minimum width does not hold the three filters, the switch and the
-- hour count: the selects shrink (dungeon first) down to their minimum, then the hour count
-- moves to the footer, then the filter labels go (the column header names the same things).
-- Measured, so it follows the font.
local function layoutBar()
  local w = P.bar and P.bar:GetWidth() or 0
  if w <= 0 then return end
  local labels = 0
  for _, fs in ipairs(P.filterLabels) do
    fs:SetText(fs.full)
    labels = labels + fs:GetStringWidth()
  end
  local switch = S.histShowGap + (P.open:GetFrame():GetWidth() or 0)
  local gaps = 3 * S.histLabelGap + 2 * S.histGroupGap + switch
  local hourW = S.histGroupGap + P.hourLabel:GetStringWidth() + 4 + P.hourNum:GetStringWidth()
  local want = { S.histDungeonW, S.histDiffW, S.histCharW }
  local min = { S.histDungeonMin, S.histDiffMin, S.histCharMin }
  local function fitSelects(room)
    local widths, sum = {}, 0
    for i = 1, 3 do widths[i] = want[i]; sum = sum + want[i] end
    for i = 1, 3 do   -- shrink in order until it fits
      if sum <= room then break end
      local cut = math.min(widths[i] - min[i], sum - room)
      widths[i], sum = widths[i] - cut, sum - cut
    end
    return widths, sum <= room
  end
  local inBar, withLabels = true, true
  local widths, ok = fitSelects(w - gaps - labels - hourW)
  if not ok then
    inBar = false
    widths, ok = fitSelects(w - gaps - labels)
  end
  if not ok then
    withLabels = false
    widths = fitSelects(w - gaps)
  end
  for _, fs in ipairs(P.filterLabels) do
    if not withLabels then fs:SetText("") end
  end
  for i, sel in ipairs(P.selects) do sel:GetFrame():SetWidth(widths[i]) end
  P.hourLabel:SetShown(inBar)
  P.hourNum:SetShown(inBar)
  P.footHour:SetShown(not inBar)
  P.footHourNum:SetShown(not inBar)
  -- The left text ends before whatever is next to it: it truncates, never overlaps (docs/29 §1.4).
  P.footLeft:ClearAllPoints()
  P.footLeft:SetPoint("LEFT", P.foot, "LEFT", S.histPadX, 0)
  P.footLeft:SetPoint("RIGHT", inBar and P.footHint or P.footHour, "LEFT", -12, 0)
end

local function signature(list)
  local first = list[1]
  return #list .. ":" .. tostring(type(first) == "table" and first.startedAt or "")
end

function Tab:Refresh()
  if not P.child then return end
  hideTip(true)
  local list = history()
  lastSig = signature(list)
  syncFilters(list)
  local base = History.filter(list, activeFilter(false))   -- for the footer's counts
  local f = History.filter(list, activeFilter(true))
  local items = History.items(f, rowOpts())
  local y, nr, ns_ = 0, 0, 0
  for _, it in ipairs(items) do
    if it.sep then
      ns_ = ns_ + 1
      local s = getSep(ns_)
      s.text:SetText(it.label)
      local c = tone("gold")
      s.text:SetTextColor(c.r, c.g, c.b, 1)
      place(s, y, S.histSepH)
      s:Show()
      y = y + S.histSepH
    else
      nr = nr + 1
      local r = getRow(nr)
      place(r, y, S.histRowH)
      fillRow(r, it)
      y = y + S.histRowH
    end
  end
  for i = nr + 1, #rows do rows[i]:Hide() end
  for i = ns_ + 1, #seps do seps[i]:Hide() end
  shown = nr
  P.child:SetHeight(math.max(1, y))
  P.empty:SetText(#list == 0 and L.IT_H_EMPTY or L.IT_H_NO_MATCH)
  P.empty:SetShown(nr == 0)
  P.footLeft:SetText(History.footer(History.summary(base), showOpen, FOOT_L))
  self:RefreshHour()
  layoutBar()
end

-- Clock tick of the page (only while the tab is on screen): the hour count moves with time,
-- and a run that lands in the history repaints the table.
function Tab:Tick()
  if not (P.pane and P.pane:IsVisible()) then return end
  if signature(history()) ~= lastSig then self:Refresh() else self:RefreshHour() end
end

------------------------------------------------------------------------------
-- Build (called once by wow/Page.lua)
------------------------------------------------------------------------------
local function onFilter()
  Tab:Refresh()
  if P.scroll then P.scroll:ScrollToTop() end
end

local function filter(bar, anchor, key, labelText, width)
  local lbl = B.text(bar, FONT.winSub, C.muted)
  if anchor then
    lbl:SetPoint("LEFT", anchor, "RIGHT", S.histGroupGap, 0)
  else
    lbl:SetPoint("LEFT", bar, "LEFT", 0, 0)
  end
  lbl.full = labelText
  lbl:SetText(labelText)
  P.filterLabels[#P.filterLabels + 1] = lbl
  local sel = Craft.Select:Create(bar, { options = { { value = ALL, label = labelText } }, value = ALL,
    size = "sm", width = width, onSelect = function(v)
      filters[key] = v
      onFilter()
    end })
  sel:GetFrame():SetPoint("LEFT", lbl, "RIGHT", S.histLabelGap, 0)
  P.selects[#P.selects + 1] = sel
  return sel
end

function Tab:Build(pane, blocks)
  kit = ns.Kit:Get()
  Craft, B = kit.Craft, blocks
  Style = ns.InstanceTrackerStyle
  C, FONT, S = Style.C, Style.FONT, Style.SIZE
  DATE_L = { today = L.IT_H_TODAY, yesterday = L.IT_H_YESTERDAY, months = L.IT_H_MONTHS, days = L.IT_H_DAYS }
  FOOT_L = { done1 = L.IT_H_DONE1, done = L.IT_H_DONE, hidden1 = L.IT_H_HIDDEN1, hidden = L.IT_H_HIDDEN,
             open1 = L.IT_H_OPEN1, open = L.IT_H_OPEN }
  CELL_L = { record = L.IT_H_RECORD, unfinished = L.IT_H_UNFINISHED, solo = L.IT_H_SOLO, party = L.IT_H_PARTY }
  P.pane = pane

  -- Filter bar
  local bar = CreateFrame("Frame", nil, pane)
  bar:SetPoint("TOPLEFT")
  bar:SetPoint("TOPRIGHT")
  bar:SetHeight(S.histBarH)
  P.bar, P.filterLabels, P.selects = bar, {}, {}
  local rule = B.hline(bar)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  P.dungeon = filter(bar, nil, "dungeon", L.IT_H_DUNGEON, S.histDungeonW)
  P.difficulty = filter(bar, P.dungeon:GetFrame(), "difficulty", L.IT_H_DIFFICULTY, S.histDiffW)
  P.char = filter(bar, P.difficulty:GetFrame(), "char", L.IT_H_CHAR, S.histCharW)
  P.open = Craft.Checkbox:Create(bar, { checked = showOpen, label = L.IT_H_SHOW_OPEN,
    onChange = function(v)
      showOpen = v == true
      onFilter()
    end })
  P.open:GetFrame():SetPoint("LEFT", P.char:GetFrame(), "RIGHT", S.histShowGap, 0)
  P.hourNum = B.text(bar, FONT.histHour, C.gold)
  P.hourNum:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
  local hour = B.text(bar, FONT.winSub, C.muted)
  hour:SetPoint("RIGHT", P.hourNum, "LEFT", -4, 0)
  hour:SetText(L.IT_H_HOUR)
  P.hourLabel = hour
  bar:SetScript("OnSizeChanged", layoutBar)

  -- Column header (outside the scroll: it stays put)
  local head = CreateFrame("Frame", nil, pane)
  head:SetPoint("TOPLEFT", bar, "BOTTOMLEFT")
  head:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT")
  head:SetHeight(S.histHeadH)
  rule = B.hline(head)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  P.head, P.headCells = head, {}
  for _, col in ipairs(History.COLUMNS) do
    local fs = newCell(head, FONT.histHead)
    paint(fs, L.IT_H_COLS[col.key], "muted")
    P.headCells[col.key] = fs
  end
  head:SetScript("OnSizeChanged", relayout)

  -- Footer: "9 completed runs · 1 unfinished hidden" · hint and how many are kept
  local foot = CreateFrame("Frame", nil, pane)
  foot:SetPoint("BOTTOMLEFT")
  foot:SetPoint("BOTTOMRIGHT")
  foot:SetHeight(S.histFootH)
  rule = B.hline(foot)
  rule:SetPoint("TOPLEFT")
  rule:SetPoint("TOPRIGHT")
  P.foot = foot
  local hint = B.text(foot, FONT.winRowSub, C.muted, "RIGHT")
  hint:SetPoint("RIGHT", foot, "RIGHT", -S.histPadX, 0)
  hint:SetText(L.IT_H_HINT:format(History.MAX))
  P.footHint = hint
  -- The hour count when the bar has no room for it (layoutBar): chained left of the hint, not
  -- pinned to the center (it overlapped the left text in a 770 px window, docs/29 §1.4).
  P.footHourNum = B.text(foot, FONT.histHead, C.gold)
  P.footHourNum:SetPoint("RIGHT", hint, "LEFT", -12, 0)
  P.footHour = B.text(foot, FONT.winRowSub, C.muted)
  P.footHour:SetPoint("RIGHT", P.footHourNum, "LEFT", -4, 0)
  P.footHour:SetText(L.IT_H_HOUR)
  P.footLeft = B.text(foot, FONT.winRowSub, C.muted)
  P.footLeft:SetWordWrap(false)
  P.footLeft:SetPoint("LEFT", foot, "LEFT", S.histPadX, 0)
  P.footLeft:SetPoint("RIGHT", hint, "LEFT", -12, 0)
  P.footHour:Hide()
  P.footHourNum:Hide()

  -- Table
  local scroll = Craft.Scroll:Create(pane, {})
  local sf = scroll:GetFrame()
  sf:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
  sf:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", RAIL, 0)
  local thumb, thumbTex = scroll._scrollThumb, scroll._thumbTex   -- same hover as Summary
  if thumb and thumbTex then
    thumb:HookScript("OnEnter", function() thumbTex:SetColorTexture(C.muted.r, C.muted.g, C.muted.b, 1) end)
  end
  local child = scroll:GetScrollChild()
  child:SetHeight(1)
  child:SetScript("OnSizeChanged", relayout)
  P.scroll, P.child = scroll, child
  P.empty = B.text(child, FONT.winSub, C.muted)
  P.empty:SetPoint("TOPLEFT", child, "TOPLEFT", S.histPadX, -S.histPadX * 3)
  P.empty:SetPoint("RIGHT", child, "RIGHT", -S.histPadX, 0)

  buildTip(pane)
  relayout()
end

-- For /qdt check f2 (plain values only).
function Tab:Snapshot()
  local n = 0
  for _ in pairs(P.headCells or {}) do n = n + 1 end
  return { built = P.child ~= nil, cols = n, shown = shown, pool = #rows, seps = #seps,
    saved = #history(), filtered = #History.filter(history(), activeFilter(true)) }
end

return Tab
