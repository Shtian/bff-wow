local _, ns = ...

local StoryNews = {}
StoryNews.__index = StoryNews
ns.StoryNews = StoryNews

local DAY = 24 * 60 * 60
local FRESH_FOR = 14 * DAY
local BETWEEN_ROWS = 14 * DAY
local BETWEEN_COUNTS = 30 * DAY
local SAME_RUN = 10 * 60
local FIRST_ROUND, ROUND = 30, 100
local ROUND_FRESH_DAYS = 14
local WEEK, WEEK_FRESH_UNTIL = 7, 13
local NEW_DAYS = 10
local IGNORED_ENOUGH = 2
local YEARS = { "A year", "Two years", "Three years", "Four years", "Five years" }

local function tableOr(value)
  return type(value) == "table" and value or {}
end

local function numberOr(value, default)
  return type(value) == "number" and value or default
end

local function tableIn(parent, key)
  if type(parent[key]) ~= "table" then parent[key] = {} end
  return parent[key]
end

local function dayOf(time)
  return math.floor(time / DAY)
end

local function daysIn(slot)
  return ns.Story.days(ns.Diary.merge(slot.diary, nil))
end

local function yearsIn(firstDay, now)
  return firstDay and ns.Text.years(firstDay * DAY, now) or 0
end

function StoryNews.new(db, fresh)
  if fresh then tableIn(db, "story").badgeDone = true end
  return setmetatable({ db = db }, StoryNews)
end

local function since(self, field, now)
  local time = tableOr(self.db.story)[field]
  return type(time) == "number" and now - time or math.huge
end

local function isEarlierRun(time, clearedAt)
  return type(time) == "number" and time <= clearedAt - SAME_RUN
end

local function wasClearedBefore(session, name, clearedAt)
  for _, record in session.ledger:records() do
    if isEarlierRun(tableOr(tableOr(record.clears)[name]).t, clearedAt) then return true end
  end
  local slot = session.slot
  if isEarlierRun(tableOr(tableOr(tableOr(slot.goals).clears)[name]).time, clearedAt) then return true end
  for _, clear in pairs(tableOr(tableOr(slot.diary).clears)) do
    if tableOr(clear).n == name and numberOr(clear.d, math.huge) < dayOf(clearedAt - SAME_RUN) then return true end
  end
  return false
end

function StoryNews.aboutToClear(session, name, now)
  local own = tableOr(session.ledger:own())
  if tableOr(own.clears)[name] or wasClearedBefore(session, name, now) then return end
  tableIn(tableIn(session.slot, "story"), "firstClears")[name] = now
end

function StoryNews.caughtUp(slot, now)
  local count, firstDay = daysIn(slot)
  slot.story = { mark = count, years = yearsIn(firstDay, now) }
end

function StoryNews.forget(slot)
  slot.story = nil
end

function StoryNews:diaryDeleted(now)
  tableIn(self.db, "story").readAt = now
end

function StoryNews:opened(now)
  local saved = tableIn(self.db, "story")
  saved.openedAt, saved.readAt, saved.badgeDone, saved.ignored = now, now, true, nil
end

function StoryNews:headlineSaid(now)
  tableIn(self.db, "story").saidAt = now
end

function StoryNews:mark(now, saysRows)
  if not tableOr(self.db.story).badgeDone then
    local saved = tableIn(self.db, "story")
    saved.badgeAt = saved.badgeAt or now
    if since(self, "badgeAt", now) < FRESH_FOR then return "new" end
    saved.badgeDone = true
  end
  local isUnread = since(self, "rowAt", now) < math.min(FRESH_FOR, since(self, "readAt", now))
  return saysRows and isUnread and "unread" or nil
end

local function yearRow(firstDay, said, now)
  local years = yearsIn(firstDay, now)
  if years <= numberOr(said, 0) or yearsIn(firstDay, now - FRESH_FOR - DAY) == years then return nil end
  return (YEARS[years] or years .. " years") .. " ago, Our story began"
end

local function roundRow(days, mark, atLeast)
  local round = days >= ROUND and days - days % ROUND or FIRST_ROUND
  if round < atLeast or mark >= round or days < round or days - round >= ROUND_FRESH_DAYS then return nil end
  return round .. " days together, all in Our story"
end

local function clearRow(session, now)
  local clears = tableIn(tableIn(session.slot, "story"), "firstClears")
  local newest
  for name, time in pairs(clears) do
    if type(time) ~= "number" or now - time > FRESH_FOR or wasClearedBefore(session, name, time) then
      clears[name] = nil
    elseif not newest or time > clears[newest] then
      newest = name
    end
  end
  if not newest then return nil end
  session.slot.story.firstClears = nil
  return ("Your first clear of %s is in Our story"):format(newest)
end

local function rowFor(self, session, now)
  local story = tableOr(session.slot.story)
  local days, firstDay = daysIn(session.slot)
  local mark = numberOr(story.mark, 0)
  local isIgnored = numberOr(tableOr(self.db.story).ignored, 0) >= IGNORED_ENOUGH
  local rare = yearRow(firstDay, story.years, now) or roundRow(days, mark, isIgnored and ROUND or FIRST_ROUND)
  if rare or isIgnored then return rare end
  local clear = clearRow(session, now)
  if clear then return clear end
  if days >= WEEK and days <= WEEK_FRESH_UNTIL and mark < WEEK and not tableOr(self.db.story).openedAt then
    return "Our story has its first week in it"
  end
  if days - mark >= NEW_DAYS and since(self, "rowAt", now) >= BETWEEN_COUNTS then
    return ("Our story has %d new days to read"):format(days - mark)
  end
  return nil
end

function StoryNews:takeRow(session, now)
  if since(self, "saidAt", now) < BETWEEN_ROWS then return nil end
  local text = rowFor(self, session, now)
  if not text then return nil end
  local saved, story = tableIn(self.db, "story"), tableIn(session.slot, "story")
  local days, firstDay = daysIn(session.slot)
  story.mark, story.years = days, math.max(numberOr(story.years, 0), yearsIn(firstDay, now))
  saved.saidAt, saved.rowAt, saved.ignored = now, now, numberOr(saved.ignored, 0) + 1
  return { text = text, page = "story" }
end
