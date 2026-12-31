local _, ns = ...

local CrewCard, Missions = ns.CrewCard, ns.Missions
local CardProgress = {}
CardProgress.__index = CardProgress
ns.CardProgress = CardProgress

local SIXTY = 60
local MINUTE = 60
local MAX_GAP = 60
local SURVIVE = 30
local AFTER_DEATH = 5 * MINUTE
-- WoW: skill lines 185 cooking and 129 first aid.
local COOKING, FIRST_AID = 185, 129

function CardProgress.new(deps)
  return setmetatable({
    slot = deps.slot,
    ledger = deps.ledger,
    now = deps.now,
    weeks = deps.weeks,
    statistics = deps.statistics,
    hardcore = deps.hardcore,
  }, CardProgress)
end

local function crewHasSixty(self)
  for _, record in ipairs(self.ledger:crewRecords()) do
    for _, character in pairs(record.characters) do
      if character.level >= SIXTY then return true end
    end
  end
  return false
end

local function thisWeek(self)
  local week = self.weeks:at(self.now())
  local saved = self.slot.cardProgress
  if type(saved) ~= "table" or saved.week ~= week then
    saved = { week = week, sixty = crewHasSixty(self), counts = {}, sets = {}, skills = {}, runs = {}, statistics = {} }
    self.slot.cardProgress = saved
  end
  return saved
end

function CardProgress:keys()
  local saved, code, hardcore = thisWeek(self), self.slot.crew.code, self.hardcore()
  local drawn = self.drawn
  if not (drawn and drawn.saved == saved and drawn.code == code and drawn.hardcore == hardcore) then
    drawn = { saved = saved, code = code, hardcore = hardcore,
      keys = CrewCard.draw(code, saved.week, { sixty = saved.sixty, hardcore = hardcore }) }
    self.drawn = drawn
  end
  return drawn.keys, saved.week
end

function CardProgress:keysOf(week)
  local keys, thisWeeks = self:keys()
  if week == thisWeeks then return keys end
  return CrewCard.draw(self.slot.crew.code, week, { sixty = crewHasSixty(self), hardcore = self.hardcore() })
end

function CardProgress:count(name, by)
  local counts = thisWeek(self).counts
  counts[name] = (counts[name] or 0) + (by or 1)
end

local function addTo(self, name, value)
  local sets = thisWeek(self).sets
  sets[name] = sets[name] or {}
  sets[name][value] = true
end

local function skillsOf(professions)
  local skills = {}
  for _, entry in ipairs(professions or {}) do skills[entry.id] = entry.k end
  return skills
end

local function professionsRaised(self, before, after)
  local saved = thisWeek(self).skills
  local had = skillsOf(before)
  for id, skill in pairs(skillsOf(after)) do
    if had[id] and skill > had[id] then saved[id] = (saved[id] or 0) + skill - had[id] end
  end
  for _, news in ipairs(ns.Professions.news(before, after)) do
    if news.milestone then self:count("milestones") end
  end
end

local function runOf(self, guid)
  local runs = thisWeek(self).runs
  runs[guid] = runs[guid] or { levels = 0, best = 0 }
  return runs[guid]
end

local function levelled(self, guid, levels)
  self:count("levels", levels)
  if guid ~= self.ledger:own().main then self:count("altLevels", levels) end
  local run = runOf(self, guid)
  if run.died then
    run.died, run.levels = nil, levels - 1
  else
    run.levels = run.levels + levels
  end
  run.best = math.max(run.best, run.levels)
end

function CardProgress:characterChanged(before, after, deaths)
  if deaths > 0 then
    self:count("deaths", deaths)
    local saved = thisWeek(self)
    saved.diedAt, saved.huggedAt = self.now(), nil
    local run = runOf(self, after.guid)
    run.died, run.levels = true, 0
  end
  if after.level > before.level then levelled(self, after.guid, after.level - before.level) end
  professionsRaised(self, ns.Professions.store(before.professions), ns.Professions.store(after.professions))
end

function CardProgress:encounterWon(instanceType, clearedName)
  if instanceType == "party" then self:count("dungeonBosses") end
  local instance = clearedName and ns.Clears.instance(clearedName)
  if not instance then return end
  if instance.kind == "raid" then
    self:count("raidClears")
    addTo(self, "raids", instance.name)
  else
    self:count("dungeonClears")
    addTo(self, "dungeons", instance.name)
  end
end

function CardProgress:rareSlain(kill)
  if type(kill) ~= "table" or type(kill.npcId) ~= "number" then return end
  if kill.guid then
    if (thisWeek(self).sets.slain or {})[kill.guid] then return end
    addTo(self, "slain", kill.guid)
  end
  self:count("rares")
  local listed = ns.Rares.byId(kill.npcId)
  if kill.elite or (listed and listed.elite) then self:count("rareElites") end
end

function CardProgress:caught(loot)
  for _, item in ipairs(type(loot) == "table" and loot.items or {}) do
    local id = ns.Catches.typeOf(item.itemId)
    if id then addTo(self, "catches", id) end
    if ns.Catches.isNatPagles(id) then self:count("pagleFish") end
  end
end

local function neededStatistics(self)
  local ids, listed = {}, {}
  for _, key in ipairs((self:keys())) do
    local mission = Missions.byKey(key)
    for _, id in ipairs(mission and mission.statistics or {}) do
      if not listed[id] then ids[#ids + 1] = id end
      listed[id] = true
    end
  end
  return ids
end

local function readings(self, guid)
  local saved = thisWeek(self).statistics
  saved[guid] = saved[guid] or {}
  return saved[guid]
end

local MOMENTS = {
  zone = function(self)
    local own, guid = self.ledger:own(), self.ledger:playing()
    local character = own and guid and own.characters[guid]
    if character and character.zone and character.zone ~= "" then addTo(self, "zonesWavedIn", character.zone) end
  end,
  elite = function(self, moment)
    if moment.target == "elite" then thisWeek(self).huggedAt = self.now() end
  end,
  died = function(self)
    local diedAt = thisWeek(self).diedAt
    if diedAt and self.now() - diedAt <= AFTER_DEATH then self:count("deathsRegretted") end
  end,
  kill = function(self, moment)
    if moment.target == "kill" then self:count("killsMourned") end
  end,
  dungeon = function(self, moment)
    if moment.instanceType == "party" then self:count("dungeonLaughs") end
  end,
}

local function emoted(self, id, moment)
  for _, key in ipairs((self:keys())) do
    local mission = Missions.byKey(key)
    if mission and mission.moment and mission.statistics[1] == id then MOMENTS[mission.moment](self, moment) end
  end
end

local function survivedHug(self)
  local saved = thisWeek(self)
  if saved.huggedAt and self.now() - saved.huggedAt >= SURVIVE then
    saved.huggedAt = nil
    self:count("elitesHugged")
  end
end

function CardProgress:readStatistics(moment)
  local guid = self.ledger:playing()
  local values = guid and self.statistics(neededStatistics(self))
  if not values then return end
  local held = readings(self, guid)
  for id, value in pairs(values) do
    local reading = held[id]
    if not reading then
      held[id] = { from = value, last = value }
    elseif type(value) ~= "number" or type(reading.last) ~= "number" or value > reading.last then
      if value ~= reading.last then emoted(self, id, moment or {}) end
      reading.last = value
    end
  end
end

local function lacksBaseline(self)
  local guid = self.ledger:playing()
  if not guid then return false end
  local held = readings(self, guid)
  for _, id in ipairs(neededStatistics(self)) do
    if not held[id] then return true end
  end
  return false
end

local function rest(self, resting)
  local now, last = self.now(), self.lastTick
  self.lastTick = now
  if resting and last and now > last and now - last <= MAX_GAP then self:count("secondsResting", now - last) end
end

function CardProgress:tick(resting)
  rest(self, resting)
  local own, guid = self.ledger:own(), self.ledger:playing()
  local character = own and guid and own.characters[guid]
  if character and character.zone and character.zone ~= "" then addTo(self, "zones", character.zone) end
  survivedHug(self)
  if lacksBaseline(self) then self:readStatistics() end
end

local function grown(reading, anyChange)
  if anyChange then return reading.last ~= reading.from and 1 or 0 end
  if type(reading.last) == "number" and type(reading.from) == "number" then return reading.last - reading.from end
  return 0
end

local function statisticsGrown(saved, mission)
  local total = 0
  for _, held in pairs(saved.statistics) do
    for _, id in ipairs(mission.statistics) do
      if held[id] then total = total + grown(held[id], mission.anyChange) end
    end
  end
  return total
end

local function size(set)
  local n = 0
  for _ in pairs(set or {}) do n = n + 1 end
  return n
end

local function highest(values)
  local top = 0
  for _, value in pairs(values) do top = math.max(top, value) end
  return top
end

local function sum(values)
  local total = 0
  for _, value in pairs(values) do total = total + value end
  return total
end

local function longestRun(saved)
  local best = 0
  for _, run in pairs(saved.runs) do best = math.max(best, run.best) end
  return best
end

local COUNTED = {
  zones = function(saved) return size(saved.sets.zones) end,
  zonesWavedIn = function(saved) return size(saved.sets.zonesWavedIn) end,
  differentDungeons = function(saved) return size(saved.sets.dungeons) end,
  catchTypes = function(saved) return size(saved.sets.catches) end,
  raid = function(saved, mission) return saved.sets.raids and saved.sets.raids[mission.raid] and 1 or 0 end,
  deathlessLevels = longestRun,
  bestProfession = function(saved) return highest(saved.skills) end,
  professionsRaised = function(saved) return size(saved.skills) end,
  bestSecondary = function(saved) return math.max(saved.skills[COOKING] or 0, saved.skills[FIRST_AID] or 0) end,
  professionLevels = function(saved) return sum(saved.skills) end,
  minutesResting = function(saved) return math.floor((saved.counts.secondsResting or 0) / MINUTE) end,
}

function CardProgress:of(key)
  local mission, saved = Missions.byKey(key), thisWeek(self)
  if mission.statistics and not mission.moment then return statisticsGrown(saved, mission) end
  local counted = COUNTED[mission.counts]
  return counted and counted(saved, mission) or saved.counts[mission.counts] or 0
end

function CardProgress:markDone()
  local own = self.ledger:own()
  if not own then return false end
  local keys, week = self:keys()
  local new = {}
  local already = CrewCard.squaresOf(own.card, week) or {}
  for _, key in ipairs(keys) do
    local mission = Missions.byKey(key)
    if mission and not already[key] and self:of(key) >= mission.need then new[#new + 1] = key end
  end
  if #new == 0 then return false end
  return self.ledger:changeOwn(function(record)
    local changed = false
    for _, key in ipairs(new) do changed = CrewCard.markDone(record, week, key, self.now()) or changed end
    return changed
  end)
end
