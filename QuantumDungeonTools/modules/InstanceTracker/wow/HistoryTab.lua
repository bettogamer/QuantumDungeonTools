---@diagnostic disable: undefined-global
-- modules/InstanceTracker/wow/HistoryTab.lua -- the History tab of the module page (plan M1 F6d,
-- artboard «Instance Tracker · Historial: detalle en modal», docs/29).
--
-- Filter bar (three Craft.Select: dungeon, difficulty, character; the "Show unfinished" switch,
-- off by default; "Instances last hour" on the right), the column header outside the scroll,
-- the table inside a Craft.Scroll (day separators + one row per run, frames made once and
-- reused) and the footer. Clicking a row opens its detail (group, result, bosses) in a
-- Craft.Dialog modal over the main window (artboard «Historial: detalle en modal»).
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
local Dlg = {}      -- the detail dialog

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
-- Detail dialog (artboard «Historial: detalle en modal», owner 2026-11-21): a click on a row
-- opens a Craft.Dialog centered on the main window, modal over that window only (Esc and the
-- X close it); Previous / Next in its footer walk the filtered list without closing.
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

local function dlgText(font, color, justify)
  local fs = B.text(Dlg.body, font, color, justify)
  fs:SetWordWrap(false)
  fs:SetNonSpaceWrap(false)
  return fs
end

local function dlgLabel(i)
  local fs = Dlg.labels[i]
  if fs then return fs end
  fs = dlgText(FONT.tipSection, C.muted)
  Dlg.labels[i] = fs
  return fs
end

-- The small header over a section's right column (GROUP: "BOSSES" over the "2/3").
local function dlgLabelRight(i)
  local fs = Dlg.labelsR[i]
  if fs then return fs end
  fs = dlgText(FONT.tipNote, C.muted, "RIGHT")
  Dlg.labelsR[i] = fs
  return fs
end

local function dlgLine(i)
  local line = Dlg.lines[i]
  if line then return line end
  line = CreateFrame("Frame", nil, Dlg.body)
  line.race = line:CreateTexture(nil, "ARTWORK")
  line.race:SetSize(S.tipRace, S.tipRace)
  line.role = line:CreateTexture(nil, "ARTWORK")
  line.role:SetSize(S.tipRole, S.tipRole)
  line.left = B.text(line, FONT.tipText)
  line.left:SetWordWrap(false)
  line.right = B.text(line, FONT.tipText, nil, "RIGHT")
  line.right:SetWordWrap(false)
  line.kills = B.text(line, FONT.histSmall, nil, "RIGHT")
  line.kills:SetWordWrap(false)
  line.kills:SetWidth(S.tipKills)
  line.kills:SetPoint("RIGHT", line, "RIGHT", 0, 0)
  Dlg.lines[i] = line
  return line
end

-- spec = { icons, race (atlas), role (TANK...), left, leftColor, right, rightColor, rightFont,
--          killsCol (the column is there), kills ("2/3" | nil: blank), killsColor }
local function fillLine(line, spec, inner)
  local x = 0
  local col = spec.killsCol and S.tipKills or 0
  line.kills:SetShown(spec.killsCol and spec.kills ~= nil)
  if spec.killsCol and spec.kills then kit.setText(line.kills, spec.kills, spec.killsColor or C.tickIdle) end
  line.right:ClearAllPoints()
  line.right:SetPoint("RIGHT", line, "RIGHT", -col, 0)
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
  kit.applyFontOf(line.right, spec.rightFont or FONT.tipText)
  kit.setText(line.left, spec.left, spec.leftColor or C.sand)
  line.left:ClearAllPoints()
  line.left:SetPoint("LEFT", line, "LEFT", x, 0)
  line.right:SetShown(spec.right ~= nil)
  local room = inner - x - col
  if spec.right then
    kit.setText(line.right, spec.right, spec.rightColor or C.cream)
    room = room - math.ceil(line.right:GetStringWidth()) - S.tipIconGap
  end
  fit(line.left, room)
  local h = math.ceil(math.max(line.left:GetStringHeight(), spec.right and line.right:GetStringHeight() or 0))
  -- A member row is as tall as its race icon even without icons (older runs): same rhythm.
  if spec.icons or spec.member then h = math.max(h, S.tipRace) end
  line:SetSize(inner, h)
  return h
end

-- The sections of the dialog as label + line specs; empty ones are left out.
local function sections(d)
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
    group[#group + 1] = { member = true, icons = icons, race = raceAtlas(m.race, m.sex), role = m.role,
      left = History.charName(m.name), leftColor = m.class and classColor(m.class) or C.cream,
      right = note, rightColor = C.tickIdle, rightFont = FONT.tipNote,
      -- "2/3": muted when there for every boss, sand when they missed some (artboard).
      killsCol = d.showKills, kills = m.killsText, killsColor = m.killsFull and C.tickIdle or C.sand }
  end
  if #group > 0 then
    out[#out + 1] = { label = L.IT_H_T_GROUP, lines = group, rightLabel = d.showKills and L.IT_H_T_BOSSES or nil }
  end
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

-- Paints the body (time line + sections) and returns its height.
local function renderBody(d, inner)
  local f = Dlg.body
  paint(f.time, d.time, d.timeTone)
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
  local y = math.ceil(f.time:GetStringHeight())
  local nl, nline = 0, 0
  for _, sec in ipairs(sections(d)) do
    y = y + S.tipSection + S.tipLabelTop
    nl = nl + 1
    local lbl = dlgLabel(nl)
    lbl:SetText(sec.label)
    lbl:ClearAllPoints()
    lbl:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
    lbl:Show()
    local rl = dlgLabelRight(nl)
    rl:SetShown(sec.rightLabel ~= nil)
    if sec.rightLabel then
      rl:SetText(sec.rightLabel)
      rl:ClearAllPoints()
      rl:SetPoint("BOTTOMRIGHT", lbl, "BOTTOMLEFT", inner, 0)
    end
    y = y + math.ceil(lbl:GetStringHeight())
    for _, spec in ipairs(sec.lines) do
      y = y + (spec.member and S.tipMemberGap or S.tipLine)
      nline = nline + 1
      local line = dlgLine(nline)
      local h = fillLine(line, spec, inner)
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
      line:Show()
      y = y + h
    end
  end
  for i = nl + 1, #Dlg.labels do Dlg.labels[i]:Hide() end
  for i = nl + 1, #Dlg.labelsR do Dlg.labelsR[i]:Hide() end
  for i = nline + 1, #Dlg.lines do Dlg.lines[i]:Hide() end
  return y
end

local function markSelected(run)
  for _, r in ipairs(rows) do
    local sel = run ~= nil and r:IsShown() and r.run == run
    r.selected = sel
    r.select:SetShown(sel)
    r.bar:SetShown(sel)
    r.hover:SetShown(not sel and r:IsMouseOver())
    r.chev:SetShown(sel or r:IsMouseOver())
    local c = sel and C.gold or C.muted
    r.chev:SetVertexColor(c.r, c.g, c.b, 1)
  end
end

-- Paints the run at position `i` of the shown list into the dialog (open or not).
local function showRun(i)
  local list = P.order or {}
  local t = list[i]
  local d = t and History.detail(t, rowOpts())
  if not d then return false end
  Dlg.index, Dlg.run = i, t
  local dlg = Dlg.dialog
  dlg:SetTitle(d.dungeon)
  -- The difficulty badge rides right after the title text (Craft's title has no slot for it).
  local title = dlg._title
  Dlg.tag:SetShown(d.difficulty ~= nil and title ~= nil)
  if d.difficulty and title then
    kit.setTag(Dlg.tag, d.difficulty, C.sand, C.goldSoft)
    Dlg.tag:ClearAllPoints()
    Dlg.tag:SetPoint("LEFT", title, "LEFT", math.ceil(title:GetStringWidth()) + S.histTagGap, 0)
  end
  local sub = {}
  if d.sub then sub[#sub + 1] = d.sub end
  if d.char then sub[#sub + 1] = d.char end
  local content = dlg:GetContent()
  local inner = math.floor(content:GetWidth() or 0)
  if inner <= 0 then inner = S.dlgW - 2 * S.dlgPad end
  content:SetHeight(math.max(1, renderBody(d, inner) - S.dlgLift))
  dlg:SetDescription(#sub > 0 and table.concat(sub, " \194\183 ") or " ")   -- re-runs the layout
  Dlg.pos:SetText(L.IT_H_POS:format(i, #list))
  Dlg.prev:SetEnabled(i > 1)
  Dlg.next:SetEnabled(i < #list)
  markSelected(t)
  return true
end

local function closeDetail()
  Dlg.run, Dlg.index = nil, nil
  markSelected(nil)
end

local function buildDialog()
  -- Esc: Craft puts both the dialog and the main window in UISpecialFrames, and Blizzard's
  -- CloseSpecialWindows hides EVERY shown one, so Esc closed the window too. Fallback (FR to
  -- Craft): the dialog stays out of UISpecialFrames and eats Esc itself; every other key goes
  -- on to the game. In combat the propagation cannot change: Esc then closes both, as before.
  local dlg = Craft.Dialog:Create(P.pane, { title = "", description = " ", modal = "window",
    fontFlags = "", onClose = closeDetail, closeOnEscape = false })
  Dlg.dialog = dlg
  -- Darker backdrop (owner, 2026-11-21: 25 % in total, Craft fixes it at 10 %). Fallback (FR-156
  -- to Craft): one more black layer INSIDE Craft's own backdrop (`dlg._overlay`, private: only
  -- read, with a guard), so it covers the same window and fades and hides with it.
  local overlay = dlg._overlay
  if overlay and overlay.CreateTexture then
    local dim = overlay:CreateTexture(nil, "BACKGROUND", nil, 1)
    dim:SetAllPoints(overlay)
    dim:SetColorTexture(0, 0, 0, S.dlgDim)
  end
  local frame = dlg:GetFrame()
  -- Built in combat: no keyboard at all (it could not let the other keys through).
  if not InCombatLockdown() then
    frame:EnableKeyboard(true)
    frame:SetPropagateKeyboardInput(true)
  end
  frame:SetScript("OnKeyDown", function(self, key)
    local esc = key == "ESCAPE"
    if not InCombatLockdown() then self:SetPropagateKeyboardInput(not esc) end
    if esc then dlg:Hide() end
  end)
  frame:SetWidth(S.dlgW)
  frame:HookScript("OnHide", closeDetail)   -- Esc hides the frame directly
  Dlg.tag = kit.newTag(frame, FONT.histTag, S.tagPadX, 0)
  -- Craft leaves 8 px under the header plus a 16 px gap before the content: the body goes up
  -- `dlgLift` so the time sits where the artboard has it (14 px under the description).
  local content = dlg:GetContent()
  local body = CreateFrame("Frame", nil, content)
  body:SetPoint("TOPLEFT", content, "TOPLEFT", 0, S.dlgLift)
  body:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, S.dlgLift)
  body:SetHeight(1)
  Dlg.body = body
  body.time = dlgText(FONT.dlgTime, C.cream)
  body.time:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
  body.delta = dlgText(FONT.dlgDelta, C.cream)
  body.record = dlgText(FONT.tipSub, C.muted)
  body.deaths = dlgText(FONT.tipText, C.red, "RIGHT")
  Dlg.labels, Dlg.labelsR, Dlg.lines = {}, {}, {}
  -- Footer: Previous · "3 of 9" · Next (Craft.Button outline, sm)
  dlg:ShowFooter(S.dlgFootH)
  local foot = dlg:GetFooter()
  Dlg.prev = Craft.Button:Create(foot, { text = L.IT_H_PREV, variant = "outline", size = "sm",
    icon = "chevron-left", fontFlags = "", onClick = function()
      if Dlg.index then showRun(Dlg.index - 1) end
    end })
  Dlg.prev:GetFrame():SetPoint("LEFT", foot, "LEFT", S.dlgPad, 0)
  Dlg.next = Craft.Button:Create(foot, { text = L.IT_H_NEXT, variant = "outline", size = "sm",
    icon = "chevron-right", iconPosition = "right", fontFlags = "", onClick = function()
      if Dlg.index then showRun(Dlg.index + 1) end
    end })
  Dlg.next:GetFrame():SetPoint("RIGHT", foot, "RIGHT", -S.dlgPad, 0)
  Dlg.pos = B.text(foot, FONT.tipText, C.muted, "CENTER")
  Dlg.pos:SetPoint("CENTER", foot, "CENTER", 0, 0)
end

-- The main window: the outermost frame of the page below UIParent.
local function mainWindow()
  local f = P.pane
  while f and f.GetParent and f:GetParent() and f:GetParent() ~= UIParent do f = f:GetParent() end
  return f
end

-- Always opens in the middle of the main window (owner, 2026-11-21): Craft only centers it
-- until the user drags it (even a click on its header counts), so it is re-anchored on every
-- open. Anchored to the window, it follows the window if that one moves.
local function openDetail(run)
  if not Dlg.dialog then buildDialog() end
  for i, t in ipairs(P.order or {}) do
    if t == run then
      if showRun(i) then
        Dlg.dialog:Show()
        local frame, win = Dlg.dialog:GetFrame(), mainWindow()
        if win then
          frame:ClearAllPoints()
          frame:SetPoint("CENTER", win, "CENTER", 0, 0)
        end
      end
      return
    end
  end
end

-- After a Refresh: the open dialog follows its run in the new list (or closes if it is gone).
local function syncDetail()
  if not (Dlg.dialog and Dlg.run) then return end
  for i, t in ipairs(P.order or {}) do
    if t == Dlg.run then
      showRun(i)
      return
    end
  end
  Dlg.dialog:Hide()
  closeDetail()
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
  local cols = History.columns(width - S.histGutter, S.histGap, S.histPadX)
  r.cols = cols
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

-- Hover only lights the row and shows the chevron (nothing opens: owner, 2026-11-21).
local function rowEnter(r)
  if r.selected then return end
  r.hover:Show()
  r.chev:Show()
end

local function rowLeave(r)
  if r.selected then return end
  r.hover:Hide()
  r.chev:Hide()
end

local function rowClick(r, button)
  if button == "LeftButton" and r.run then openDetail(r.run) end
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
  setColor(r.hover, C.goldWash)
  r.hover:Hide()
  r.select = r:CreateTexture(nil, "BACKGROUND", nil, 2)
  r.select:SetAllPoints()
  setColor(r.select, C.rowSelected)
  r.select:Hide()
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
  -- Chevron in the right gutter of the row (no column of its own): "this opens".
  r.chev = r:CreateTexture(nil, "ARTWORK")
  r.chev:SetSize(S.histChevron, S.histChevron)
  r.chev:SetPoint("RIGHT", r, "RIGHT", -S.histChevronX, 0)
  Craft.Icons.Apply(r.chev, "chevron-right", S.histChevron)
  r.chev:SetVertexColor(C.muted.r, C.muted.g, C.muted.b, 1)
  r.chev:Hide()
  r:SetScript("OnEnter", rowEnter)
  r:SetScript("OnLeave", rowLeave)
  r:SetScript("OnMouseUp", rowClick)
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
  r.hover:SetShown(false)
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
    local cols = History.columns(P.head:GetWidth() - S.histGutter, S.histGap, S.histPadX)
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
  local list = history()
  lastSig = signature(list)
  syncFilters(list)
  local base = History.filter(list, activeFilter(false))   -- for the footer's counts
  local f = History.filter(list, activeFilter(true))
  local items = History.items(f, rowOpts())
  P.order = {}
  for _, it in ipairs(items) do
    if it.row then P.order[#P.order + 1] = it.run end
  end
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
  for i = nr + 1, #rows do
    rows[i]:Hide()
    rows[i].run = nil
  end
  for i = ns_ + 1, #seps do seps[i]:Hide() end
  shown = nr
  P.child:SetHeight(math.max(1, y))
  P.empty:SetText(#list == 0 and L.IT_H_EMPTY or L.IT_H_NO_MATCH)
  P.empty:SetShown(nr == 0)
  P.footLeft:SetText(History.footer(History.summary(base), showOpen, FOOT_L))
  self:RefreshHour()
  layoutBar()
  markSelected(Dlg.run)
  syncDetail()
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
