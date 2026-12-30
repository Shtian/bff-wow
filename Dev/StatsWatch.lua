local _, ns = ...

local StatsWatch = {}
ns.StatsWatch = StatsWatch

StatsWatch.SECRET = "<secret>"
StatsWatch.LOG_MAX = 500
StatsWatch.SETTLE = 0.5
StatsWatch.POLL = 5

StatsWatch.CARD = {
  { id = 98, mission = "Hand in quests" },
  { id = 349, mission = "Take flights" },
  { id = 353, mission = "Hearth home" },
  { id = 931, mission = "Meet a new faction" },
  { id = 329, mission = "Post auctions" },
  { id = 330, mission = "Buy at auction" },
  { id = 932, mission = "Set foot in dungeons" },
  { id = 107, mission = "Kill creatures" },
  { id = 345, mission = "Drink health potions" },
  { id = 839, mission = "Play a battleground" },
  { id = 840, mission = "Win a battleground" },
  { id = 588, mission = "Honorable kills" },
  { id = 319, mission = "Win a duel" },
  { id = 1456, mission = "Fish up things" },
  { id = 1729, mission = "Learn a recipe" },
  { id = 1730, mission = "Learn a recipe" },
  { id = 178, mission = "Learn a recipe" },
  { id = 1734, mission = "Learn a recipe" },
  { id = 1735, mission = "Learn a recipe" },
  { id = 1740, mission = "Learn a recipe" },
  { id = 3216, mission = "Learn a recipe" },
  { id = 1741, mission = "Learn a recipe" },
  { id = 1745, mission = "Learn a recipe" },
  { id = 1748, mission = "Learn a recipe" },
  { id = 344, mission = "Use bandages" },
  { id = 923, mission = "Drink an elixir" },
  { id = 64222, mission = "Set up camp" },
  { id = 1148, mission = "Send something by mail" },
  { id = 346, mission = "Have drinks" },
  { id = 1042, mission = "Hug people" },
  { id = 1047, mission = "Facepalm" },
  { id = 1067, mission = "Play the violin" },
  { id = 1066, mission = "LOL" },
  { id = 1065, mission = "Wave" },
  { id = 108, mission = "Kill critters" },
  { id = 347, mission = "Eat meals" },
  { id = 114, mission = "Die from falling" },
  { id = 112, mission = "Drown" },
}

local onCard = {}
for _, stat in ipairs(StatsWatch.CARD) do onCard[stat.id] = true end

local Reader = {}
Reader.__index = Reader

function StatsWatch.reader(game)
  return setmetatable({ game = game, names = {} }, Reader)
end

function Reader:plain(value)
  if self.game.isSecret and self.game.isSecret(value) then return StatsWatch.SECRET end
  if value == nil then return nil end
  -- WoW: money comes back with coin textures, and a lone | breaks an edit box's text.
  return (tostring(value):gsub("|", "||"))
end

function Reader:statistic(...)
  local ok, value, _, id = pcall(self.game.statistic, ...)
  if not ok then return nil end
  if self.game.isSecret and self.game.isSecret(id) then id = nil end
  return self:plain(value), id
end

function Reader:name(id)
  if not self.names[id] then
    local ok, _, name = pcall(self.game.info, id)
    self.names[id] = ok and self:plain(name) or "?"
  end
  return self.names[id]
end

function Reader:all()
  local values, count = {}, 0
  for _, category in pairs(self.game.categories() or {}) do
    for index = 1, self.game.count(category) or 0 do
      local value, id = self:statistic(category, index)
      if id and values[id] == nil then
        values[id] = value or "nil"
        count = count + 1
      end
    end
  end
  return values, count
end

function Reader:card()
  local values = {}
  for _, stat in ipairs(StatsWatch.CARD) do values[stat.id] = self:statistic(stat.id) or "nil" end
  return values
end

function StatsWatch.changes(before, after)
  local changes = {}
  for id, value in pairs(after) do
    if before[id] ~= value then
      changes[#changes + 1] = { id = id, from = before[id] or "nil", to = value, card = onCard[id] }
    end
  end
  table.sort(changes, function(a, b) return a.id < b.id end)
  return changes
end

function StatsWatch.describe(change)
  return ("%s (%d): %s -> %s%s, %s"):format(change.name, change.id, change.from, change.to,
    change.card and " [card]" or "", change.heard and "with CRITERIA_UPDATE" or "found by the poll")
end

function StatsWatch.format(report)
  local lines = { report.build, "" }
  local function add(text, ...) lines[#lines + 1] = select("#", ...) > 0 and text:format(...) or text end

  add("CARD STATISTICS, read by ID, per Character")
  local seen = {}
  for guid, check in pairs(report.checks) do seen[#seen + 1] = { guid = guid, check = check } end
  table.sort(seen, function(a, b) return a.guid < b.guid end)
  for i, one in ipairs(seen) do add("  %d = %s, %s", i, one.check.name, one.check.when) end
  for _, stat in ipairs(StatsWatch.CARD) do
    local values = {}
    for i, one in ipairs(seen) do values[i] = one.check.values[stat.id] or "nil" end
    add("  %d  %s · %s · %s", stat.id, stat.mission, report.name(stat.id), table.concat(values, "  /  "))
  end

  add("")
  add("CHANGES SEEN (%d)", #report.log)
  for _, change in ipairs(report.log) do
    add("  %s  %s  %s", change.when, change.character, StatsWatch.describe(change))
  end
  return table.concat(lines, "\n")
end

local WIDTH = 760
local HEIGHT = 520
local INTRO = "Press Ctrl+C to copy the whole report, then paste it to whoever asked for it."
local HELP = "BFF stats: /bffdev stats starts and stops watching · /bffdev stats show · /bffdev stats clear"

local reader
local window
local listener
local watching

local function gameReader()
  -- WoW: the statistics functions are missing where the game has no statistics.
  if not (GetStatisticsCategoryList and GetCategoryNumAchievements and GetStatistic and GetAchievementInfo) then
    return nil
  end
  reader = reader or StatsWatch.reader({
    categories = GetStatisticsCategoryList,
    count = GetCategoryNumAchievements,
    statistic = GetStatistic,
    info = GetAchievementInfo,
    isSecret = issecretvalue,
  })
  return reader
end

local function saved()
  BFF_DB.devStats = BFF_DB.devStats or { log = {}, checks = {} }
  return BFF_DB.devStats
end

local function now()
  return date("%Y-%m-%d %H:%M:%S")
end

local function characterName()
  return reader:plain((UnitName("player"))) or "?"
end

local function checkCard()
  local guid = reader:plain(UnitGUID("player")) or "?"
  saved().checks[guid] = { name = characterName(), when = now(), values = reader:card() }
end

local function record(change)
  change.when, change.character = now(), characterName()
  local log = saved().log
  log[#log + 1] = change
  while #log > StatsWatch.LOG_MAX do table.remove(log, 1) end
  print("BFF stats: " .. StatsWatch.describe(change))
end

local function look()
  local values = reader:all()
  local heard = watching.heard
  watching.heard = false
  for _, change in ipairs(StatsWatch.changes(watching.values, values)) do
    change.name, change.heard = reader:name(change.id), heard
    record(change)
  end
  watching.values = values
end

local function onCriteriaUpdate()
  if not watching or watching.heard then return end
  local run = watching
  run.heard = true
  C_Timer.After(StatsWatch.SETTLE, function()
    if watching == run then look() end
  end)
end

local function start()
  local values, count = reader:all()
  checkCard()
  watching = { values = values, heard = false }
  watching.poll = C_Timer.NewTicker(StatsWatch.POLL, function()
    if not watching.heard then look() end
  end)
  if not listener then
    listener = CreateFrame("Frame")
    listener:SetScript("OnEvent", onCriteriaUpdate)
  end
  listener:RegisterEvent("CRITERIA_UPDATE")
  print(("BFF stats: watching %d statistics. Every change is printed and saved. /bffdev stats stops, /bffdev stats show opens the report.")
    :format(count))
end

local function stop()
  look()
  checkCard()
  watching.poll:Cancel()
  watching = nil
  listener:UnregisterEvent("CRITERIA_UPDATE")
  print("BFF stats: stopped. /bffdev stats show opens the report.")
end

local function show()
  checkCard()
  local gameVersion, build, _, interface = GetBuildInfo()
  window = window or ns.Skin.copyWindow("BFFStatsWatch", WIDTH, HEIGHT, "BFF statistics", INTRO)
  window:ShowText(StatsWatch.format({
    build = ("BFF %s · game %s (build %s) · interface %s"):format(
      tostring(ns.VERSION), tostring(gameVersion), tostring(build), tostring(interface)),
    checks = saved().checks,
    log = saved().log,
    name = function(id) return reader:name(id) end,
  }))
end

function StatsWatch.command(word)
  if not gameReader() then return print("BFF stats: this game has no statistics to read.") end
  if word == "" then
    if watching then return stop() end
    return start()
  end
  if word == "show" then return show() end
  if word == "clear" then
    BFF_DB.devStats = nil
    return print("BFF stats: log and checks cleared.")
  end
  print(HELP)
end
