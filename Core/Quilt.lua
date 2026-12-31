local _, ns = ...

local CrewCard, Missions = ns.CrewCard, ns.Missions
local Quilt = {}
Quilt.__index = Quilt
ns.Quilt = Quilt

local COLOURS = 8
local SHADES = 3
local LATEST_TIME = 99999999999
local LATEST_WEEK = 99999
local FINISHED_STEPS = { 1, 3, 5, 10, 25, 50 }

local function isTable(value) return type(value) == "table" end
local function isNumber(value) return type(value) == "number" end
local function isText(value) return type(value) == "string" end

local function every(values, isKey, isValue)
  if not isTable(values) then return false end
  for key, value in pairs(values) do
    if not (isKey(key) and isValue(value)) then return false end
  end
  return true
end

local function isThread(thread)
  return isTable(thread) and isText(thread.class) and isNumber(thread.shade) and (thread.by == nil or isText(thread.by))
end

local function isList(values, isValue)
  if not isTable(values) then return false end
  local count = 0
  for _ in pairs(values) do count = count + 1 end
  for i = 1, count do
    if not isValue(values[i]) then return false end
  end
  return true
end

local function isCloth(cloth)
  return isList(cloth, isThread)
end

local function isWin(win)
  return win == nil or isTable(win) and isNumber(win.time) and isNumber(win.seen)
end

local function isPrize(prize)
  return isText(prize) and CrewCard.PRIZE_WORDS[prize] ~= nil
end

local function isPatch(patch)
  return isTable(patch) and isList(patch.keys, isText) and #patch.keys == CrewCard.TO_FINISH + 1
    and every(patch.done, isText, isNumber) and every(patch.cloth, isText, isCloth)
    and isWin(patch.finished) and isWin(patch.epic) and (patch.epic == nil or isText(patch.epic.key))
end

local function isTime(value) return isNumber(value) and value >= 0 and value <= LATEST_TIME end

local function isWeek(value)
  return isNumber(value) and value >= 0 and value <= LATEST_WEEK and value == math.floor(value)
end

local function hasRealTimes(patch)
  for _, win in pairs({ patch.finished, patch.epic }) do
    if not (isTime(win.time) and isTime(win.seen)) then return false end
  end
  return every(patch.done, isText, isTime)
end

local function copiedWin(win, key)
  return win and { key = key, time = win.time, seen = win.seen, quiet = win.quiet == true or nil }
end

local function copiedCloth(cloth, whoIs)
  local copy, had = {}, {}
  for _, thread in ipairs(cloth) do
    local shade = math.max(1, math.min(SHADES, math.floor(thread.shade)))
    local by = thread.by and whoIs(thread.by)
    if not (by and had[by]) then copy[#copy + 1] = { class = thread.class, shade = shade, by = by } end
    if by then had[by] = true end
  end
  return copy
end

local function copied(patch, whoIs)
  if not (isPatch(patch) and hasRealTimes(patch)) then return nil end
  local copy = {
    keys = {}, done = {}, cloth = {}, prize = isPrize(patch.prize) and patch.prize or nil,
    finished = copiedWin(patch.finished), epic = copiedWin(patch.epic, patch.epic and patch.epic.key),
  }
  for i, key in ipairs(patch.keys) do copy.keys[i] = key end
  for key, time in pairs(patch.done) do copy.done[key] = time end
  for key, cloth in pairs(patch.cloth) do copy.cloth[key] = copiedCloth(cloth, whoIs) end
  return copy
end

function Quilt.patchesIn(saved, whoIs)
  local patches = {}
  for week, patch in pairs(isTable(saved) and isTable(saved.patches) and saved.patches or {}) do
    if isWeek(week) then patches[week] = copied(patch, whoIs) end
  end
  return patches
end

local function mended(saved)
  saved = isTable(saved) and saved or {}
  local patches = {}
  for week, patch in pairs(isTable(saved.patches) and saved.patches or {}) do
    if isNumber(week) and isPatch(patch) then
      patches[week] = patch
      if not isPrize(patch.prize) then patch.prize = nil end
    end
  end
  saved.patches = patches
  for _, field in ipairs({ "told", "looked" }) do
    local marks = saved[field]
    if not (isTable(marks) and isNumber(marks.w) and isTable(marks.d)) then saved[field] = nil end
  end
  if saved.looked and not isNumber(saved.looked.sewn) then saved.looked = nil end
  local earlier = saved.earlier
  if not (isTable(earlier) and isNumber(earlier.w) and isPrize(earlier.prize)) then saved.earlier = nil end
  return saved
end

function Quilt.new(deps)
  local slot = deps.slot
  slot.quilt = mended(slot.quilt)
  return setmetatable({ saved = slot.quilt, slot = slot, ledger = deps.ledger, card = deps.card, now = deps.now,
    weeks = deps.weeks, following = deps.following, showsPrize = deps.showsPrize }, Quilt)
end

local function byJoining(a, b)
  local x, y = a.joinedAt or 0, b.joinedAt or 0
  if x ~= y then return x < y end
  return a.id < b.id
end

function Quilt:threads()
  local records, taken, threads = self.ledger:crewRecords(), {}, {}
  table.sort(records, byJoining)
  for _, record in ipairs(records) do
    local main = ns.Roster.main(record, self.now())
    local class = main and main.classFilename or "NONE"
    taken[class] = math.min((taken[class] or 0) + 1, SHADES)
    threads[record.id] = { class = class, shade = taken[class], by = record.id }
  end
  return threads
end

local function wasHere(self, week)
  local own = self.ledger:own()
  return own ~= nil and (own.joinedAt == nil or own.joinedAt < self.weeks:startOf(week + 1))
end

local function patchOf(self, week, isThisWeek)
  local patches = self.saved.patches
  if not patches[week] then
    if not isThisWeek and not wasHere(self, week) then return nil end
    patches[week] = { keys = self.card:keysOf(week), done = {}, cloth = {} }
  elseif isThisWeek and not patches[week].finished then
    patches[week].keys = self.card:keysOf(week)
  end
  return patches[week]
end

local function isBefore(time, other)
  return time ~= nil and (other == nil or time < other)
end

local function sewnTogether(first, second, personOf)
  local everyone, known, longest = {}, 0, 0
  for _, cloth in ipairs({ first, second }) do
    local size, counted = 0, {}
    for _, thread in ipairs(cloth) do
      local who = thread.by and personOf(thread.by)
      if not (who and counted[who]) then size = size + 1 end
      if who then counted[who] = true end
      if who and not everyone[who] then everyone[who], known = true, known + 1 end
    end
    longest = math.max(longest, size)
  end
  local sewn, had, nameless = {}, {}, longest - known
  for _, cloth in ipairs({ first, second }) do
    for _, thread in ipairs(cloth) do
      local who = thread.by and personOf(thread.by)
      if who and not had[who] then
        had[who], sewn[#sewn + 1] = true, thread
      elseif not who and nameless > 0 then
        nameless, sewn[#sewn + 1] = nameless - 1, thread
      end
    end
  end
  return sewn
end

local function sewIn(self, patch, key, time, cloth)
  if patch.imported then
    local held, first, second = patch.done[key], patch.cloth[key] or {}, cloth
    if isBefore(time, held) then first, second = second, first end
    cloth = sewnTogether(first, second, function(id) return (self.ledger:resolve(id)) end)
    time = math.min(time, held or time)
  end
  patch.done[key], patch.cloth[key] = time, cloth
end

local function sew(self, week, patch)
  local filled = CrewCard.fill(self.slot.crew.code, week, patch.keys, self.ledger:crewRecords())
  local threads = self:threads()
  for _, square in ipairs(filled.squares) do
    if square.by[1] then
      local cloth = {}
      for i, done in ipairs(square.by) do cloth[i] = threads[done.id] end
      sewIn(self, patch, square.key, square.by[1].time, cloth)
    end
  end
  return filled
end

local function countOf(patch)
  local count, last = 0, 0
  for i, key in ipairs(patch.keys) do
    if i ~= CrewCard.MIDDLE and patch.done[key] then count, last = count + 1, math.max(last, patch.done[key]) end
  end
  return count, last
end

local function firstWin(here, from)
  return isBefore(from and from.time, here and here.time) and from or here
end

local function withMiddle(patch, middle)
  local own = patch.keys[CrewCard.MIDDLE]
  if patch.done[own] and own ~= middle and own ~= CrewCard.FIRE and middle ~= CrewCard.FIRE then
    patch.done[middle], patch.done[own] = patch.done[own], nil
    patch.cloth[middle], patch.cloth[own] = patch.cloth[own], nil
  end
  return patch
end

local function mergedPatch(here, from, personOf)
  local keys = from.finished and not here.finished and from.keys or here.keys
  here, from = withMiddle(here, keys[CrewCard.MIDDLE]), withMiddle(from, keys[CrewCard.MIDDLE])
  local merged = {
    keys = keys, done = {}, cloth = {}, finished = firstWin(here.finished, from.finished), epic = firstWin(here.epic, from.epic),
    prize = from.prize == CrewCard.GOLD and from.prize or here.prize or from.prize,
  }
  for _, patch in ipairs({ here, from }) do
    for key, time in pairs(patch.done) do merged.done[key] = math.min(time, merged.done[key] or time) end
    for key in pairs(patch.cloth) do
      local first, second = here, from
      if isBefore(from.done[key], here.done[key]) then first, second = from, here end
      merged.cloth[key] = merged.cloth[key] or sewnTogether(first.cloth[key] or {}, second.cloth[key] or {}, personOf)
    end
  end
  return merged
end

local function finishQuietly(patch, code, week)
  local count, last = countOf(patch)
  if patch.finished or count < CrewCard.TO_FINISH then return end
  patch.finished = { time = last, seen = last, quiet = true }
  patch.prize = patch.prize or CrewCard.prize(code, week)
end

local function markImported(patch, held)
  patch.imported = true
  for _, field in ipairs({ "finished", "epic" }) do
    local win, own = patch[field], held and held[field]
    local isYours = own and not own.imported and own.time == (win and win.time)
    if win and not isYours then win.imported = true end
  end
end

function Quilt.merge(saved, patches, options)
  saved = mended(saved)
  for week, from in pairs(patches) do
    local held = saved.patches[week]
    local here = copied(held, options.whoIs)
    local patch = here and mergedPatch(here, from, options.personOf) or from
    if here then finishQuietly(patch, options.code, week) end
    markImported(patch, held)
    saved.patches[week] = patch
  end
  return saved
end

local function names(self, by)
  local list, me = {}, self.ledger:memberId()
  for _, done in ipairs(by) do
    if done.id == me then table.insert(list, 1, "You") else list[#list + 1] = ns.Roster.nameOf(self.ledger, done.id, self.now()) end
  end
  return ns.Text.list(list)
end

local function finished(self, week, patch, quiet, isThisWeek)
  local count, last = countOf(patch)
  if patch.finished or count < CrewCard.TO_FINISH then return nil end
  patch.finished = { time = last, seen = self.now(), quiet = quiet or nil }
  if quiet then return nil end
  return { kind = "card", week = week, text = isThisWeek and "The Crew did all of this week's missions!"
    or "The Crew did all of last week's missions!" }
end

local function prizeFor(self, week, epic, card)
  return epic and CrewCard.GOLD or card and CrewCard.prize(self.slot.crew.code, week) or nil
end

local function keepPrize(self, week, patch)
  if patch.epic or not patch.prize then patch.prize = prizeFor(self, week, patch.epic, patch.finished) end
end

local function rememberEarlier(self, week)
  local earlier = self.saved.earlier
  local kept = earlier and earlier.w == week
  local filled = CrewCard.fill(self.slot.crew.code, week, self.card:keysOf(week), self.ledger:crewRecords())
  local prize = prizeFor(self, week, filled.epic, filled.finishedAt)
  if prize == CrewCard.GOLD or prize and not kept then self.saved.earlier = { w = week, prize = prize } end
end

local function wonAt(self, week)
  local patch, earlier = self.saved.patches[week], self.saved.earlier
  if patch then return patch.prize end
  return earlier and earlier.w == week and earlier.prize or nil
end

function Quilt:prize()
  if not self.slot.crew then return nil end
  local thisWeek = self.weeks:at(self.now())
  local prize = wonAt(self, thisWeek)
  if prize then return prize, thisWeek end
  prize = wonAt(self, thisWeek - 1)
  return prize, prize and thisWeek - 1
end

function Quilt:stake(week)
  if not self.showsPrize() then return nil end
  local patch = self.saved.patches[week]
  local won = patch and patch.prize
  return won or CrewCard.prize(self.slot.crew.code, week), won ~= nil
end

local function withPrize(self, news)
  local prize, week = self:prize()
  for _, item in ipairs(news) do
    if item.kind == "card" and item.week == week and prize ~= CrewCard.GOLD and self.showsPrize() then
      item.text = item.text .. " " .. ns.Text.sentence(CrewCard.PRIZE_WORDS[prize])
    end
  end
  return news
end

local function epicDone(self, week, patch, quiet, filled)
  local epic = filled.epic
  if patch.epic or not epic then return nil end
  patch.epic = { key = epic.key, time = epic.time, seen = self.now(), quiet = quiet or nil }
  if quiet then return nil end
  return { kind = "epic", week = week, mission = epic.key,
    text = ("%s %s. Epic!"):format(names(self, epic.by), Missions.byKey(epic.key).done) }
end

local function marksOf(self, week)
  local marks = { w = week, d = {} }
  local patch = self.saved.patches[week]
  for key in pairs(patch and patch.done or {}) do marks.d[key] = true end
  return marks
end

local function markTold(self, week)
  self.saved.told = marksOf(self, week)
end

local function lastSewn(self)
  local thisWeek, last = self.weeks:at(self.now()), 0
  for week, patch in pairs(self.saved.patches) do
    if week < thisWeek and next(patch.done) then last = math.max(last, week) end
  end
  return last
end

function Quilt:seen()
  local looked = marksOf(self, self.weeks:at(self.now()))
  looked.sewn = lastSewn(self)
  self.saved.looked = looked
end

function Quilt:isNew(key)
  local looked = self.saved.looked
  return not (looked and looked.w == self.weeks:at(self.now()) and looked.d[key])
end

function Quilt:newlySewn()
  local looked, last = self.saved.looked, lastSewn(self)
  return looked and last > looked.sewn and last or nil
end

function Quilt:update(quiet)
  if not self.ledger:own() then return {} end
  local thisWeek = self.weeks:at(self.now())
  local news = {}
  for week = thisWeek - 1, thisWeek do
    local patch = patchOf(self, week, week == thisWeek)
    if patch then
      local filled = sew(self, week, patch)
      news[#news + 1] = finished(self, week, patch, quiet, week == thisWeek)
      news[#news + 1] = epicDone(self, week, patch, quiet, filled)
      keepPrize(self, week, patch)
    else
      rememberEarlier(self, week)
    end
  end
  self.week = thisWeek
  if self.following then markTold(self, thisWeek) end
  return withPrize(self, news)
end

function Quilt:isWeekOver()
  return self.week ~= self.weeks:at(self.now())
end

function Quilt:takeNewSquares()
  self.following = true
  local week = self.weeks:at(self.now())
  local patch, told = self.saved.patches[week], self.saved.told
  markTold(self, week)
  if not (patch and told) then return nil end
  local had = told.w == week and told.d or {}
  local filled = CrewCard.fill(self.slot.crew.code, week, patch.keys, self.ledger:crewRecords())
  local count, by, listed = 0, {}, { [self.ledger:memberId()] = true }
  for _, square in ipairs(filled.squares) do
    if square.key ~= CrewCard.FIRE and square.by[1] and not had[square.key] then
      local others = false
      for _, done in ipairs(square.by) do
        others = others or done.id ~= self.ledger:memberId()
        if not listed[done.id] then
          listed[done.id] = true
          by[#by + 1] = done
        end
      end
      if others then count = count + 1 end
    end
  end
  if count == 0 then return nil end
  table.sort(by, function(a, b) return a.time < b.time or (a.time == b.time and a.id < b.id) end)
  return ("%d weekly %s done by %s"):format(count, count == 1 and "mission" or "missions", names(self, by))
end

local function changeDoers(self, change)
  for _, patch in pairs(self.saved.patches) do
    for _, cloth in pairs(patch.cloth) do
      for _, thread in ipairs(cloth) do thread.by = thread.by and change(thread.by) end
    end
  end
end

function Quilt:memberRemoved(id)
  changeDoers(self, function(by) return self.ledger:resolve(by) ~= id and by or nil end)
end

function Quilt:becameOneMember(folded)
  changeDoers(self, function(by) return by == folded.goes and folded.stays or by end)
end

function Quilt.coloursOf(patch, key)
  local cloth, colours = patch.cloth[key] or {}, {}
  for i = 1, math.min(#cloth, COLOURS) do colours[i] = { class = cloth[i].class, shade = cloth[i].shade } end
  return colours
end

function Quilt:thisWeeks()
  return self.ledger:own() and patchOf(self, self.weeks:at(self.now()), true) or nil
end

function Quilt:patches()
  local thisWeek, list = self.weeks:at(self.now()), {}
  for week, patch in pairs(self.saved.patches) do
    if week < thisWeek then list[#list + 1] = { week = week, patch = patch, count = countOf(patch) } end
  end
  table.sort(list, function(a, b) return a.week < b.week end)
  while list[1] and not next(list[1].patch.done) do table.remove(list, 1) end
  return list
end

Quilt.countOf = countOf

local function won(self, field)
  local list = {}
  for week, patch in pairs(self.saved.patches) do
    if patch[field] then list[#list + 1] = { week = week, time = patch[field].time, seen = patch[field].seen,
      quiet = patch[field].quiet == true or patch[field].imported == true, key = patch[field].key } end
  end
  table.sort(list, function(a, b)
    if a.time ~= b.time then return a.time < b.time end
    return a.week < b.week
  end)
  return list
end

function Quilt:finishedCards()
  local cards, steps = won(self, "finished"), {}
  for _, step in ipairs(FINISHED_STEPS) do
    local card = cards[step]
    if card then
      card.rung = step
      card.label = step == 1 and "First week" or ("%d weeks"):format(step)
      card.text = step == 1 and "The Crew did all the missions of a week!"
        or ("The Crew did all the missions of %d weeks!"):format(step)
      steps[#steps + 1] = card
    end
  end
  return steps
end

function Quilt:firstEpics()
  local firsts, had = {}, {}
  for _, epic in ipairs(won(self, "epic")) do
    local mission = Missions.byKey(epic.key)
    if mission and not had[epic.key] then
      had[epic.key] = true
      epic.rung, epic.isRaid = #firsts + 1, mission.counts == "raid" or mission.counts == "raidClears"
      epic.label = mission.words
      epic.text = ("The Crew %s!"):format(mission.done)
      firsts[#firsts + 1] = epic
    end
  end
  return firsts
end
