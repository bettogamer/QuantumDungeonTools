-- modules/Loot/core/Settings.lua -- PURE: the Loot module's settings (plan M3 F5, artboard
-- AppBotinPreview). Defaults live in Roll.DEFAULTS (db.loot is additive); this file knows
-- which values each setting accepts, what counts as "changed" (the gold dot), the reset and
-- the summary line of the «What it shows» fold. No WoW API.
local _, ns = ...
local Roll = ns.LootRoll

local Settings = {}
ns.LootSettings = Settings

-- Selects: allowed values, in the order the page lists them.
Settings.OPTIONS = {
  afterVote = { "stay", "line", "hide" },
  linger = { 5, 10, 20, 30 },
  list = { "hover", "always" },
  price = { "vendor", "auction", "none" },
}
Settings.SWITCHES = { spec = true, boe = true, dungeonOnly = true }

-- Every setting the page shows (the module switch is not one: Reset leaves it alone).
Settings.KEYS = { "afterVote", "linger", "list", "spec", "boe", "dungeonOnly", "price" }

-- Auction addons the price can come from (F4), in the order they are asked.
-- { folder name, name shown on the page }.
Settings.AUCTION_ADDONS = {
  { "Auctionator", "Auctionator" },
  { "TradeSkillMaster", "TSM" },
  { "Auc-Advanced", "Auctioneer" },
  { "AuctionMaster", "AuctionMaster" },
}

local function allowed(key, v)
  local opts = Settings.OPTIONS[key]
  if not opts then return false end
  for _, o in ipairs(opts) do
    if o == v then return true end
  end
  return false
end

function Settings.isOn(db) return not (type(db) == "table" and db.enabled == false) end

function Settings.needsReload(loadedOn, db)
  return (loadedOn and true or false) ~= Settings.isOn(db)
end

-- The value in effect: a missing or unknown value reads as the default.
function Settings.get(db, key)
  local v
  if type(db) == "table" then v = db[key] end   -- not `and/or`: false is a real value
  if Settings.SWITCHES[key] then
    if v == nil then return Roll.DEFAULTS[key] end
    return v and true or false
  end
  if allowed(key, v) then return v end
  return Roll.DEFAULTS[key]
end

-- Stores `v` if the setting accepts it. Returns true when it was stored.
function Settings.set(db, key, v)
  if type(db) ~= "table" then return false end
  if Settings.SWITCHES[key] then
    db[key] = v and true or false
    return true
  end
  if not allowed(key, v) then return false end
  db[key] = v
  return true
end

function Settings.isChanged(db, key)
  return Settings.get(db, key) ~= Roll.DEFAULTS[key]
end

function Settings.changedCount(db)
  local n = 0
  for _, key in ipairs(Settings.KEYS) do
    if Settings.isChanged(db, key) then n = n + 1 end
  end
  return n
end

-- Every page setting back to its default; the module switch stays as it is.
function Settings.reset(db)
  if type(db) ~= "table" then return end
  for _, key in ipairs(Settings.KEYS) do db[key] = Roll.DEFAULTS[key] end
end

-- The fold's summary: «stays after the vote · result 10 s · with spec and BOE».
-- words = { after = { stay, line, hide }, result = "result %d s",
--           extras = { both, spec, boe, none } }
function Settings.summary(db, words)
  local spec, boe = Settings.get(db, "spec"), Settings.get(db, "boe")
  local extras = (spec and boe and "both") or (spec and "spec") or (boe and "boe") or "none"
  local parts = {
    words.after[Settings.get(db, "afterVote")],
    words.result:format(Settings.get(db, "linger")),
    words.extras[extras],
  }
  return table.concat(parts, " · ")
end

return Settings
