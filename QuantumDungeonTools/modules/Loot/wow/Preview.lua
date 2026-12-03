---@diagnostic disable: undefined-global
-- modules/Loot/wow/Preview.lua -- the live preview on the Loot page (plan M3 F5, artboard
-- AppBotinPreview «Vista previa»).
--
-- A dark box with the REAL panel (UI.NewPanel / UI.PaintPanel) over the example replica, fed
-- by a still frame of the example (Demo.at -> View.panel), with tabs «Not voted · You voted ·
-- Several · Delivered». «You voted» and «Delivered» stay disabled until F3 draws them.
-- It answers at once to the settings that already act: `list` (Several: always open or on
-- hover; the hover is live) and `spec`.
-- No pool and no anchoring to the game: its panels and replicas belong to the box.
local _, ns = ...
local L = ns.L
local Demo, View = ns.LootDemo, ns.LootView
local LS = ns.LootStyle

local Preview = {}
ns.LootPreview = Preview

local TABS = { "vote", "voted", "many", "done" }
local LIVE = { vote = true, many = true }   -- tabs with content before F3
local TAB_W = 104                           -- artboard: each trigger 104 px
local PAD_TOP, PAD_BOTTOM = 26, 30          -- room for the «example» tag / the caption
local HEAD_H, GAP = 50, 10                  -- title row (tabs are 32 high) + hint line, and gap
local SLOT_GAP = 16                         -- between items: room for the «game window» tag

local kit, Craft, B, C, FONT
local P = { tab = "vote", slots = {} }      -- slot = { replica, panel }
local onHeight

local function setting(key) return ns.LootSettings.get(ns.db.loot, key) end

-- The still frame of the current tab: its drops, top to bottom as the game stacks them
-- (the first item sits at the bottom, like the example on screen).
local function frame()
  local spec = Demo.PREVIEW[P.tab]
  local d = spec and Demo.at(spec[1], spec[2])
  if not d then return {}, 0 end
  local drops = {}
  for i = #d.store.drops, 1, -1 do drops[#drops + 1] = d.store.drops[i] end
  return drops, d.now
end

local function slot(i)
  local s = P.slots[i]
  if s then return s end
  s = { replica = ns.LootUI.NewReplica(P.stage) }
  s.replica.tag:SetText(L.LOOT_PV_GAME)   -- artboard: «ventana del juego» (the box is the example)
  s.panel = ns.LootUI.NewPanel(P.stage, function() Preview:Paint() end)
  s.panel:SetPoint("TOPLEFT", s.replica, "BOTTOMLEFT", 0, 0)
  s.panel:SetPoint("TOPRIGHT", s.replica, "BOTTOMRIGHT", 0, 0)
  P.slots[i] = s
  return s
end

-- Box height that fits the tallest state of the tab, so hovering never moves the page.
local function stageHeight(views, mode)
  local UI, R = ns.LootUI, LS.REPLICA
  local n = #views
  if n == 0 then return PAD_TOP + PAD_BOTTOM end
  local sum, extra = 0, 0
  for _, v in ipairs(views) do
    local open = View.expanded(mode, n, false)
    local h = UI.PanelHeight(v, open)
    sum = sum + R.h + h
    if not open then extra = math.max(extra, UI.PanelHeight(v, true) - h) end
  end
  return PAD_TOP + sum + extra + (n - 1) * SLOT_GAP + PAD_BOTTOM
end

-- Repaints the panels (hover, settings). Cheap: a still frame, five rows each.
function Preview:Paint()
  if not P.stage then return end
  local UI = ns.LootUI
  local mode = setting("list")
  for i, d in ipairs(P.drops or {}) do
    local s = P.slots[i]
    local v = View.panel(d, UI.Words(), LS.SIZE.maxRows, UI.ViewOpts())
    UI.Place(s.panel, UI.PaintPanel(s.panel, v, View.expanded(mode, #P.drops, s.panel.hovered)))
  end
end

-- Rebuilds the box for the current tab and settings (tab change, `list`, `spec`).
function Preview:Refresh()
  if not P.stage then return end
  local UI = ns.LootUI
  local drops, now = frame()
  P.drops = drops
  local views = {}
  for i, d in ipairs(drops) do
    local s = slot(i)
    UI.FillReplica(s.replica, d, now)
    s.replica:ClearAllPoints()
    if i == 1 then
      s.replica:SetPoint("TOP", P.stage, "TOP", 0, -PAD_TOP)
    else
      s.replica:SetPoint("TOP", P.slots[i - 1].panel, "BOTTOM", 0, -SLOT_GAP)
    end
    s.replica:Show()
    s.panel:Show()
    views[i] = View.panel(d, UI.Words(), LS.SIZE.maxRows, UI.ViewOpts())
  end
  for i = #drops + 1, #P.slots do
    local s = P.slots[i]
    s.replica:Hide()
    s.panel:Hide()
    s.panel.entering = true
  end
  self:Paint()
  local caption = L.LOOT_PV_CAPTION[P.tab]
  if P.tab == "many" then caption = caption[setting("list")] or caption.hover end
  P.caption:SetText(caption or "")
  local h = stageHeight(views, setting("list"))
  if h ~= P.stageH then
    P.stageH = h
    P.stage:SetHeight(h)
    P.root:SetHeight(HEAD_H + GAP + h)
    if onHeight then onHeight() end
  end
end

function Preview:Height() return P.root and P.root:GetHeight() or 0 end

-- Builds the block (title, tabs, box) inside `parent`; returns its frame. heightChanged()
-- runs when the box grows or shrinks (the fold re-measures).
function Preview:Build(parent, heightChanged)
  kit = ns.Kit:Get()
  Craft = kit.Craft
  local Style = ns.InstanceTrackerStyle
  C, FONT = Style.C, Style.FONT
  B = { text = function(p, font, color, justify)
    local fs = kit.newText(p, font)
    fs:SetShadowOffset(0, 0)
    fs:SetJustifyH(justify or "LEFT")
    if color then fs:SetTextColor(color.r, color.g, color.b, color.a or 1) end
    return fs
  end }
  onHeight = heightChanged

  local root = CreateFrame("Frame", nil, parent)
  P.root = root
  local title = B.text(root, FONT.winRow, C.cream)
  title:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -2)
  title:SetText(L.LOOT_PV_TITLE)

  local items = {}
  for i, id in ipairs(TABS) do items[i] = { id = id, label = L.LOOT_PV_TAB[id] } end
  local tabs = Craft.Tabs:Create(root, { fill = true, defaultTab = P.tab, tabs = items,
    onTabChange = function(id)
      if not LIVE[id] or id == P.tab then return end
      P.tab = id
      Preview:Refresh()
    end })
  local tf = tabs:GetFrame()
  tf:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, 0)
  tf:SetSize(TAB_W * #TABS, 32)
  for _, id in ipairs(TABS) do
    if not LIVE[id] then tabs:SetTabEnabled(id, false) end
  end

  local hint = B.text(root, FONT.winRowSub, C.muted)
  -- Under the tabs, full width: beside them it had ~150 px and was cut after three words.
  hint:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -36)
  hint:SetPoint("RIGHT", root, "RIGHT", 0, 0)
  hint:SetText(L.LOOT_PV_HINT)

  local stage = CreateFrame("Frame", nil, root)
  stage:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -(HEAD_H + GAP))
  stage:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, -(HEAD_H + GAP))
  stage:SetClipsChildren(true)
  local bg = stage:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  kit.setColor(bg, C.sidebar)   -- the artboard's darker well (palette: navy over black)
  kit.colorBorder(kit.newBorder(stage), C.hairline)
  P.stage = stage
  P.caption = B.text(stage, FONT.winRowSub, C.tickIdle)
  P.caption:SetPoint("BOTTOMLEFT", stage, "BOTTOMLEFT", 12, 10)
  P.caption:SetPoint("RIGHT", stage, "RIGHT", -12, 0)

  self:Refresh()
  return root
end

return Preview
