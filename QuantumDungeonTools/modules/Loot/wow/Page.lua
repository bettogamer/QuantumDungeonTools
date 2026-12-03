---@diagnostic disable: undefined-global
-- modules/Loot/wow/Page.lua -- the Loot module's page in the main window (plan M3 F5, artboard
-- AppBotinPreview «Botín · Página del módulo con vista previa»).
--
-- Header + one Summary tab, in a scroll:
--   MODULE: switch (applied on reload, like the Instance Tracker), /qdt loot, «See the last
--     result» (F3: disabled until then) and «Try an example» (the on-screen example).
--   ROLL WINDOW: our own fold «What it shows and for how long», six settings in two columns
--     (gold dot when off their default) and under them the live preview (wow/Preview.lua).
--   PRICE: Vendor / Auction / Don't show, as radio cards, and the auction addon detected.
--   Foot: «Reset the module ›» (second click confirms).
-- What acts already: enabled (reload), linger, list and spec. afterVote, boe, dungeonOnly and
-- price are stored now and act from F3 / F4.
local _, ns = ...
local L = ns.L
local Settings = ns.LootSettings

local Page = {}
ns.LootPage = Page

local RAIL = 8              -- Craft.Scroll's rail (see the Instance Tracker page)
local CONFIRM_SECS = 4      -- «Reset the module» asks for a second click within this time
local DOT_MASK = [[Interface\CharacterFrame\TempPortraitAlphaMask]]
local SELECT_W = 170        -- artboard
local ROW_H = 58            -- a cell: label + a hint of up to two lines (the 46 of the IT cut them)
local HINT_LINE = 12        -- one line of FONT.winRowSub, for the wrapping notes
local CONTROL_MIN, TEXT_MIN = 110, 110
local PRICE_H, PRICE_GAP, RADIO = 64, 10, 16
local CELLS = { { "afterVote", "select" }, { "linger", "select" }, { "list", "select" },
  { "spec", "switch" }, { "boe", "switch" }, { "dungeonOnly", "switch" } }

local Style, C, FONT, S
local kit, Craft, B, Weave
local P = {}
local cells = {}            -- key -> { dot, control, kind }
local prices = {}           -- { id, frame, radio }
local moduleListeners = {}
local silent = false

local function db() return ns.db.loot end
local function UI() return ns.LootUI end

------------------------------------------------------------------------------
-- Module switch (shared with the Home card of the main window)
------------------------------------------------------------------------------
function Page:OnModuleChange(fn) moduleListeners[#moduleListeners + 1] = fn end

function Page:ModuleOn() return Settings.isOn(db()) end

function Page:SetModuleOn(on)
  db().enabled = on and true or false
  for _, fn in ipairs(moduleListeners) do fn(Settings.isOn(db())) end
end

local function setSwitch(sw, v)
  if sw:GetChecked() == v then return end
  silent = true
  sw:SetChecked(v)
  silent = false
end

------------------------------------------------------------------------------
-- Pieces
------------------------------------------------------------------------------
local function icon(parent, name, color)
  local t = parent:CreateTexture(nil, "ARTWORK")
  Craft.Icons.Apply(t, name, S.pageIcon)
  t:SetSize(S.pageIcon, S.pageIcon)
  local c = color or C.muted
  t:SetVertexColor(c.r, c.g, c.b, 1)
  return t
end

local function dot(parent)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetSize(S.pageDot, S.pageDot)
  kit.setColor(t, C.gold)
  local m = parent:CreateMaskTexture()
  m:SetTexture(DOT_MASK, "CLAMPTOBLACKADDITIONAL", "CLAMPTOBLACKADDITIONAL")
  m:SetAllPoints(t)
  t:AddMaskTexture(m)
  return t
end

local function button(parent, textValue, primary, onClick)
  return Craft.Button:Create(parent, { text = textValue, variant = not primary and "outline" or nil,
    size = "sm", fontFlags = "", onClick = onClick })
end

local function summaryWords()
  return { after = L.LOOT_P_AFTER_SUM, result = L.LOOT_P_RESULT_SUM, extras = L.LOOT_P_EXTRAS_SUM }
end

------------------------------------------------------------------------------
-- Refresh
------------------------------------------------------------------------------
local function refreshPrice()
  local cur = Settings.get(db(), "price")
  for _, p in ipairs(prices) do
    local on = p.id == cur
    p.radio:SetValue(on and p.id or nil, true)
    kit.colorBorder(p.border, on and C.goldTag or C.hairline)
    p.wash:SetShown(on)
  end
end

local function refreshSettings()
  if not P.summary then return end
  local d = db()
  for key, cell in pairs(cells) do
    cell.dot:SetShown(Settings.isChanged(d, key))
    if cell.kind == "switch" then
      setSwitch(cell.control, Settings.get(d, key))
    elseif cell.control:GetValue() ~= Settings.get(d, key) then
      cell.control:SetValue(Settings.get(d, key))
    end
  end
  P.summary:SetText(Settings.summary(d, summaryWords()))
  refreshPrice()
end

local function refreshModule()
  if not P.moduleSwitch then return end
  setSwitch(P.moduleSwitch, Settings.isOn(db()))
  P.reloadHint:SetShown(Settings.needsReload(ns.lootLoaded, db()))
  P.try:SetText(UI() and UI():DemoRunning() and L.LOOT_P_STOP or L.LOOT_P_TRY)
end

local function refreshAuction()
  if not P.auction then return end
  local found
  for _, a in ipairs(Settings.AUCTION_ADDONS) do
    local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, a[1])
    if ok and loaded then
      found = a[2]
      break
    end
  end
  P.auction:SetText(found and L.LOOT_P_AUCTION_FOUND:format(found) or L.LOOT_P_AUCTION_NONE)
end

local function refreshAll()
  refreshModule()
  refreshSettings()
  refreshAuction()
end

-- A setting changed on the page: the dot, the summary, and whoever draws with it.
local function changed(key)
  refreshSettings()
  if key == "list" or key == "spec" then
    if ns.LootPreview then ns.LootPreview:Refresh() end
    if UI() then UI().Schedule() end
  end
end

------------------------------------------------------------------------------
-- Blocks
------------------------------------------------------------------------------
local function card(parent, anchor, h)
  local f = B.box(parent, nil, C.hairline)
  f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -S.pageLabelGap)
  f:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
  f:SetHeight(h)
  return f
end

local function buildModule(parent, anchor)
  local f = card(parent, anchor, S.pageCardH)
  local name = B.text(f, FONT.winModule, C.cream)
  name:SetPoint("LEFT", S.pagePadX, 0)
  name:SetText(L.MW_LOOT)
  P.moduleSwitch = Craft.Switch:Create(f, { checked = Settings.isOn(db()),
    onChange = function(v) if not silent then Page:SetModuleOn(v) end end })
  local sf = P.moduleSwitch:GetFrame()
  sf:SetPoint("LEFT", name, "RIGHT", 14, 0)
  local cmd = B.text(f, FONT.winRowSub, C.tickIdle)
  cmd:SetPoint("LEFT", sf, "RIGHT", 14, 0)
  cmd:SetText("/qdt loot")
  P.reloadHint = B.text(f, FONT.winRowSub, C.gold)
  P.reloadHint:SetPoint("LEFT", cmd, "RIGHT", 14, 0)
  P.reloadHint:SetText(L.IT_P_RELOAD_HINT)
  P.try = button(f, L.LOOT_P_TRY, true, function()
    if not UI() then return end
    if UI():DemoRunning() then UI():Demo("off") else UI():Demo("one") end
    refreshModule()
  end)
  P.try:GetFrame():SetPoint("RIGHT", f, "RIGHT", -S.pagePadX, 0)
  P.last = button(f, L.LOOT_P_LAST, false, nil)
  P.last:SetEnabled(false)   -- F3: «See the last result»
  P.last:GetFrame():SetPoint("RIGHT", P.try:GetFrame(), "LEFT", -8, 0)
  return f
end

local function options(key)
  local list = {}
  for i, v in ipairs(Settings.OPTIONS[key]) do
    list[i] = { value = v, label = L.LOOT_OPT[key][v] or tostring(v) }
  end
  return list
end

-- One cell: dot, label + hint, and the control on the right (a select or a switch).
local function buildCell(parent, key, kind)
  local cell = CreateFrame("Frame", nil, parent)
  cell:SetHeight(ROW_H)
  local rule = B.hline(cell, C.hairlineSoft)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  cell.vrule = cell:CreateTexture(nil, "BORDER")
  cell.vrule:SetWidth(1)
  kit.setColor(cell.vrule, C.hairlineSoft)
  cell.vrule:SetPoint("TOPRIGHT")
  cell.vrule:SetPoint("BOTTOMRIGHT")

  local d = dot(cell)
  d:SetPoint("LEFT", S.pagePadX, 0)
  local entry = { dot = d, kind = kind }
  if kind == "select" then
    entry.control = Craft.Select:Create(cell, { options = options(key), value = Settings.get(db(), key),
      size = "sm", width = SELECT_W, onSelect = function(v)
        if v == Settings.get(db(), key) then return end
        Settings.set(db(), key, v)
        changed(key)
      end })
  else
    entry.control = Craft.Switch:Create(cell, { checked = Settings.get(db(), key),
      onChange = function(v)
        if silent then return end
        Settings.set(db(), key, v)
        changed(key)
      end })
  end
  local ctrl = entry.control:GetFrame()
  ctrl:SetPoint("RIGHT", cell, "RIGHT", -S.pagePadX, 0)

  local texts = L.LOOT_SET[key] or { key, "" }
  local k = B.text(cell, FONT.winRow, C.cream)
  k:SetPoint("TOPLEFT", cell, "TOPLEFT", S.pagePadX + S.pageDot + S.pageIconGap, -9)
  k:SetPoint("RIGHT", ctrl, "LEFT", -S.pageIconGap, 0)
  k:SetText(texts[1])
  local h = B.text(cell, FONT.winRowSub, C.muted)
  h:SetPoint("TOPLEFT", k, "BOTTOMLEFT", 0, -2)
  h:SetPoint("RIGHT", ctrl, "LEFT", -S.pageIconGap, 0)
  h:SetJustifyV("TOP")
  h:SetWordWrap(true)
  h:SetMaxLines(2)
  h:SetText(texts[2])
  cells[key] = entry
  return cell
end

-- «What it shows and for how long»: header (chevron, title, summary) over a body that folds
-- with a Weave tween; the body holds the settings grid and the preview.
local function buildFold(parent, anchor, onHeight)
  local f = B.box(parent, nil, C.hairline)
  f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -S.pageLabelGap)
  f:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
  f:SetClipsChildren(true)

  local head = CreateFrame("Button", nil, f)
  head:SetPoint("TOPLEFT")
  head:SetPoint("TOPRIGHT")
  head:SetHeight(S.pageFoldH)
  local chev = icon(head, "chevron-down")
  chev:SetPoint("LEFT", S.pagePadX, 0)
  local title = B.text(head, FONT.winModule, C.cream)
  title:SetPoint("LEFT", chev, "RIGHT", S.pageIconGap, 0)
  title:SetText(L.LOOT_P_LOOK)
  P.summary = B.text(head, FONT.winRowSub, C.muted)
  P.summary:SetPoint("LEFT", title, "RIGHT", S.pageIconGap, 0)

  local body = CreateFrame("Frame", nil, f)
  body:SetPoint("TOPLEFT", head, "BOTTOMLEFT")
  body:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT")
  local top = B.hline(body, C.hairlineSoft)
  top:SetPoint("TOPLEFT")
  top:SetPoint("TOPRIGHT")

  local list = {}
  for i, spec in ipairs(CELLS) do list[i] = buildCell(body, spec[1], spec[2]) end
  local cols = 2
  local fixed = S.pagePadX * 2 + S.pageDot + S.pageIconGap * 2
  local padX, padTop, padBottom = S.pagePadX, 12, 14

  local wrap = CreateFrame("Frame", nil, body)
  local bodyH, lastP = 0, nil
  local function measure()
    local h = 1 + math.ceil(#CELLS / cols) * ROW_H + padTop + ns.LootPreview:Height() + padBottom
    if h == bodyH then return end
    bodyH = h
    body:SetHeight(bodyH)
    if lastP then
      f:SetHeight(S.pageFoldH + lastP * bodyH)
      onHeight()
    end
  end

  local function layout()
    local bw = body:GetWidth()
    if bw <= 0 then return end
    cols = (bw / 2 >= fixed + CONTROL_MIN + TEXT_MIN) and 2 or 1
    local w = math.floor(bw / cols)
    for i, cell in ipairs(list) do
      local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
      cell:ClearAllPoints()
      cell:SetPoint("TOPLEFT", body, "TOPLEFT", col * w, -(1 + line * ROW_H))
      cell:SetWidth(col == cols - 1 and bw - col * w or w)
      cell.vrule:SetShown(col < cols - 1)
    end
    local sw = math.max(CONTROL_MIN, math.min(SELECT_W, w - fixed - TEXT_MIN))
    for _, e in pairs(cells) do
      if e.kind == "select" then e.control:GetFrame():SetWidth(sw) end
    end
    wrap:ClearAllPoints()
    wrap:SetPoint("TOPLEFT", body, "TOPLEFT", padX, -(1 + math.ceil(#CELLS / cols) * ROW_H + padTop))
    wrap:SetPoint("RIGHT", body, "RIGHT", -padX, 0)
    measure()
  end

  local pv = ns.LootPreview:Build(wrap, measure)
  pv:SetPoint("TOPLEFT")
  pv:SetPoint("TOPRIGHT")
  wrap:SetHeight(1)
  body:SetScript("OnSizeChanged", layout)
  layout()

  local m = kit.ctx:get()
  local open = Weave.signal(true)
  local prog = Weave.tween(Weave.computed(function() return open() and 1 or 0 end),
    { duration = m.motionBase or 0.2, easing = Weave.easing[m.motionEasing] or Weave.easing.outQuad })
  P.foldFx = Weave.effect(function()
    local p = prog()
    if type(p) ~= "number" then return end
    lastP = p
    f:SetHeight(S.pageFoldH + p * bodyH)
    body:SetAlpha(p)
    body:SetShown(p > 0)
    chev:SetRotation((1 - p) * math.pi / 2)
    onHeight()
  end)
  head:SetScript("OnClick", function() open:set(not open:peek()) end)
  return f
end

local function selectPrice(id)
  if Settings.get(db(), "price") ~= id then
    Settings.set(db(), "price", id)
    changed("price")
  else
    refreshPrice()
  end
end

-- PRICE: three radio cards (Vendor / Auction / Don't show) and the auction addon line.
local function buildPrice(parent, anchor)
  local f = card(parent, anchor, 12 + PRICE_H + 10 + 16 + HINT_LINE + 12)   -- note: 2 lines
  local row = CreateFrame("Frame", nil, f)
  row:SetPoint("TOPLEFT", f, "TOPLEFT", S.pagePadX, -12)
  row:SetPoint("TOPRIGHT", f, "TOPRIGHT", -S.pagePadX, -12)
  row:SetHeight(PRICE_H)
  for i, id in ipairs(Settings.OPTIONS.price) do
    local b = CreateFrame("Button", nil, row)
    b:SetHeight(PRICE_H)
    local wash = b:CreateTexture(nil, "BACKGROUND")
    wash:SetAllPoints()
    kit.setColor(wash, C.goldWash)
    local border = kit.newBorder(b)
    local radio = Craft.RadioGroup:Create(b, { options = { { value = id, label = "" } },
      value = nil, width = RADIO, onChange = function(v) if v then selectPrice(v) end end })
    radio:GetFrame():SetPoint("TOPLEFT", b, "TOPLEFT", 12, -10)
    local texts = L.LOOT_PRICE[id]
    local k = B.text(b, FONT.winRow, C.cream)
    k:SetPoint("TOPLEFT", b, "TOPLEFT", 12 + RADIO + 10, -10)
    k:SetPoint("RIGHT", b, "RIGHT", -12, 0)
    k:SetText(texts[1])
    local h = B.text(b, FONT.winRowSub, C.muted)
    h:SetPoint("TOPLEFT", k, "BOTTOMLEFT", 0, -3)
    h:SetPoint("RIGHT", b, "RIGHT", -12, 0)
    h:SetWordWrap(true)
    h:SetText(texts[2])
    b:SetScript("OnClick", function() selectPrice(id) end)
    prices[i] = { id = id, frame = b, radio = radio, border = border, wash = wash }
  end
  local function layout()
    local w = math.floor((row:GetWidth() - PRICE_GAP * (#prices - 1)) / #prices)
    if w <= 0 then return end
    for i, p in ipairs(prices) do
      p.frame:ClearAllPoints()
      p.frame:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * (w + PRICE_GAP), 0)
      p.frame:SetWidth(w)
    end
  end
  row:SetScript("OnSizeChanged", layout)
  layout()

  local info = icon(f, "info")
  info:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 0, -12)
  P.auction = B.text(f, FONT.winRowSub, C.muted)
  P.auction:SetPoint("TOPLEFT", info, "TOPRIGHT", 8, 0)
  P.auction:SetPoint("RIGHT", f, "RIGHT", -S.pagePadX, 0)
  P.auction:SetJustifyV("TOP")
  P.auction:SetWordWrap(true)
  P.auction:SetMaxLines(2)
  return f
end

local function disarm()
  P.armed = nil
  if P.reset then P.reset:SetText(L.LOOT_P_RESET) end
end

local function buildFoot(parent, anchor)
  local f = CreateFrame("Frame", nil, parent)
  f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
  f:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
  f:SetHeight(S.pageFootH)
  P.reset = Craft.Button:Create(f, { text = L.LOOT_P_RESET, variant = "link", tone = "primary",
    size = "sm", fontFlags = "", onClick = function()
      if not P.armed then           -- first click arms, the second one resets
        P.armed = true
        P.reset:SetText(L.IT_P_CONFIRM)
        C_Timer.After(CONFIRM_SECS, function() if P.armed then disarm() end end)
        return
      end
      disarm()
      Settings.reset(db())
      refreshSettings()
      changed("list")
    end })
  P.reset:GetFrame():SetPoint("RIGHT", f, "RIGHT", -2, 0)
  return f
end

local function buildSummary(frame)
  local scroll = Craft.Scroll:Create(frame, {})
  local sf = scroll:GetFrame()
  sf:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  sf:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", RAIL, 0)
  local thumb, thumbTex = scroll._scrollThumb, scroll._thumbTex
  if thumb and thumbTex then
    thumb:HookScript("OnEnter", function() thumbTex:SetColorTexture(C.muted.r, C.muted.g, C.muted.b, 1) end)
  end
  local child = scroll:GetScrollChild()
  child:SetHeight(1)

  local last
  local function fit()
    local top, bottom = child:GetTop(), last and last:GetBottom()
    if top and bottom then child:SetHeight(math.max(1, top - bottom + S.pageBottom)) end
  end

  local label = B.label(child, L.IT_P_MODULE)
  label:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -S.pageTop)
  local block = buildModule(child, label)
  label = B.label(child, L.LOOT_P_WINDOW)
  label:SetPoint("TOPLEFT", block, "BOTTOMLEFT", 0, -S.pageBlockGap)
  block = buildFold(child, label, fit)
  label = B.label(child, L.LOOT_P_PRICE)
  label:SetPoint("TOPLEFT", block, "BOTTOMLEFT", 0, -S.pageBlockGap)
  block = buildPrice(child, label)
  last = buildFoot(child, block)
  child:SetScript("OnShow", fit)
  child:SetScript("OnSizeChanged", fit)
  fit()
end

------------------------------------------------------------------------------
-- Build (called once by wow/MainWindow.lua)
------------------------------------------------------------------------------
function Page:Build(page, blocks)
  kit = ns.Kit:Get()
  Craft, B = kit.Craft, blocks
  Weave = LibStub("Weave-1.0")
  Style = ns.InstanceTrackerStyle   -- the page tokens (pageRowH...) are shared by the module pages
  C, FONT, S = Style.C, Style.FONT, Style.SIZE

  local head = B.header(page, L.MW_LOOT, L.LOOT_P_SUB, L.LOOT_P_KICKER)
  head.rule:Hide()
  local tabs = Craft.Tabs:Create(page, { variant = "line", defaultTab = "summary",
    tabs = { { id = "summary", label = L.IT_P_SUMMARY } } })
  local tf = tabs:GetFrame()
  tf:SetPoint("TOPLEFT", head.sub, "BOTTOMLEFT", 0, -12)
  tf:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -B.padX, 0)
  buildSummary(tabs:GetContentFrame("summary"))

  if UI() then UI():OnDemoChange(function() if page:IsVisible() then refreshModule() end end) end
  page:SetScript("OnShow", refreshAll)   -- the example and the addons change outside the page
  self:OnModuleChange(refreshModule)
  refreshAll()
end

return Page
