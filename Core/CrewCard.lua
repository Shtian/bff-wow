local _, ns = ...

local Missions = ns.Missions
local CrewCard = {}
ns.CrewCard = CrewCard

local MODULUS = 2147483647
local MIDDLE = 5
local EPIC_EVERY = 4
local FIRE = "fire"

CrewCard.MIDDLE = MIDDLE
CrewCard.FIRE = FIRE
CrewCard.TO_FINISH = 8
CrewCard.GOLD = "gold"
CrewCard.PRIZES = { "feast", "bard", "lights", "whelp", "hats", "fair", "greenFire", "fireworks" }

CrewCard.PRIZE_WORDS = {
  feast = "a feast by the fire",
  bard = "a bard drops by",
  lights = "northern lights over the Camp",
  whelp = "a whelp moves in",
  hats = "party hats for everyone",
  fair = "the fair comes to town",
  greenFire = "the fire burns green",
  fireworks = "fireworks over the Camp",
  gold = "a golden whelp and a golden fire",
}

local function hash(text)
  local h = 5381
  for i = 1, #text do h = (h * 33 + text:byte(i)) % MODULUS end
  return h
end

local function randomFrom(text)
  local x = hash(text)
  if x == 0 then x = 1 end
  local function step() x = (x * 16807) % MODULUS end
  for _ = 1, 4 do step() end
  return function(n)
    step()
    return x % n
  end
end

local function shuffled(list, random)
  local out = {}
  for i, item in ipairs(list) do out[i] = item end
  for i = #out, 2, -1 do
    local j = random(i) + 1
    out[i], out[j] = out[j], out[i]
  end
  return out
end

local function neighboursClash(ring)
  for i, mission in ipairs(ring) do
    if mission.kind == ring[i % #ring + 1].kind then return true end
  end
  return false
end

local function without(missions, unwanted)
  local kept = {}
  for _, mission in ipairs(missions) do
    if not unwanted(mission) then kept[#kept + 1] = mission end
  end
  return kept
end

local function ringOf(code, group, hardcore)
  local missions = without(group.missions, function(mission) return hardcore and mission.deadly end)
  local random = randomFrom(code .. group.name)
  local ring = shuffled(missions, random)
  while group.take > 1 and neighboursClash(ring) do ring = shuffled(missions, random) end
  return ring
end

local function canBeSeen(mission)
  if not mission.raid then return true end
  for _, name in pairs(ns.Clears.FINAL_BOSSES) do
    if name == mission.raid then return true end
  end
  return false
end

local function epicOf(code, week, sixty)
  local block = math.floor(week / EPIC_EVERY)
  if randomFrom(code .. ":epic:" .. block)(EPIC_EVERY) ~= week % EPIC_EVERY then return FIRE end
  local raid = sixty and block % 2 == 0
  local ring = shuffled(raid and Missions.RAIDS or Missions.EPICS, randomFrom(code .. (raid and "raids" or "epics")))
  local mission = ring[(raid and block / 2 or block) % #ring + 1]
  return canBeSeen(mission) and mission.key or Missions.RAIDS[1].key
end

function CrewCard.draw(code, week, options)
  options = options or {}
  local picked = {}
  for _, group in ipairs(Missions.GROUPS) do
    local ring = ringOf(code, group, options.hardcore)
    for i = 0, group.take - 1 do picked[#picked + 1] = ring[(week * group.take + i) % #ring + 1].key end
  end
  local keys = shuffled(picked, randomFrom(code .. ":" .. week))
  table.insert(keys, MIDDLE, epicOf(code, week, options.sixty))
  return keys
end

function CrewCard.middles(code, week)
  local middles = {}
  for _, sixty in ipairs({ false, true }) do
    local key = epicOf(code, week, sixty)
    if key ~= FIRE then middles[key] = true end
  end
  return middles
end

function CrewCard.prize(code, week)
  local ring = shuffled(CrewCard.PRIZES, randomFrom(code .. "prizes"))
  return ring[week % #ring + 1]
end

function CrewCard.squaresOf(card, week)
  if type(card) ~= "table" then return nil end
  if card.w == week then return card.d end
  if card.last and card.last.w == week then return card.last.d end
  return nil
end

local function byTime(a, b)
  if a.time ~= b.time then return a.time < b.time end
  return a.id < b.id
end

local function whoDid(records, week, keys)
  local who, seen = {}, {}
  for _, record in ipairs(records) do
    local squares = CrewCard.squaresOf(record.card, week) or {}
    for key in pairs(keys) do
      local time = squares[key]
      if time and not seen[record.id] then
        seen[record.id] = { id = record.id, time = time }
        who[#who + 1] = seen[record.id]
      elseif time then
        seen[record.id].time = math.min(seen[record.id].time, time)
      end
    end
  end
  table.sort(who, byTime)
  return who
end

local function epicDone(records, week, middles, shown)
  local first
  for key in pairs(middles) do
    local by = whoDid(records, week, { [key] = true })
    local epic = by[1] and { key = key, by = by, time = by[1].time }
    if epic and key == shown then return epic end
    if epic and (not first or epic.time < first.time or epic.time == first.time and key < first.key) then first = epic end
  end
  return first
end

function CrewCard.fill(code, week, keys, records)
  local squares, onCard = {}, {}
  local count, finishedAt = 0, 0
  for i, key in ipairs(keys) do
    if i ~= MIDDLE then
      onCard[key] = true
      local by = whoDid(records, week, { [key] = true })
      squares[i] = { key = key, by = by }
      if by[1] then
        count, finishedAt = count + 1, math.max(finishedAt, by[1].time)
      end
    end
  end
  local middles = CrewCard.middles(code, week)
  local isEpic = keys[MIDDLE] ~= FIRE
  squares[MIDDLE] = { key = keys[MIDDLE], by = whoDid(records, week, isEpic and middles or onCard) }
  local epic = isEpic and epicDone(records, week, middles, keys[MIDDLE]) or nil
  for key in pairs(middles) do onCard[key] = true end
  return {
    week = week,
    squares = squares,
    count = count,
    finishedAt = count == CrewCard.TO_FINISH and finishedAt or nil,
    epic = epic,
    joined = #whoDid(records, week, onCard),
  }
end

function CrewCard.markDone(record, week, key, time)
  local card = record.card
  if not card or card.w < week then
    card = { w = week, d = {}, last = card and card.w == week - 1 and { w = card.w, d = card.d } or nil }
  end
  if card.w ~= week or card.d[key] then return false end
  card.d[key] = time
  record.card = card
  return true
end

local function validWeek(week)
  if type(week) ~= "table" or type(week.w) ~= "number" or week.w ~= math.floor(week.w) then return false end
  if type(week.d) ~= "table" then return false end
  for key, time in pairs(week.d) do
    if type(key) ~= "string" or type(time) ~= "number" then return false end
  end
  return true
end

local function hasAll(a, b)
  for key in pairs(a and a.d or {}) do
    if not (b and b.w == a.w and b.d[key]) then return false end
  end
  return true
end

local function sameWeek(a, b)
  return hasAll(a, b) and hasAll(b, a)
end

function CrewCard.same(a, b)
  if not (a and b) then return a == b end
  return a.w == b.w and sameWeek(a, b) and sameWeek(a.last, b.last)
end

function CrewCard.valid(card)
  return validWeek(card) and (card.last == nil or validWeek(card.last))
end

local function earliestOf(a, b)
  local merged = {}
  for _, squares in ipairs({ a or {}, b or {} }) do
    for key, time in pairs(squares) do merged[key] = math.min(merged[key] or time, time) end
  end
  return merged
end

function CrewCard.combined(a, b)
  if not CrewCard.valid(a) then return CrewCard.valid(b) and b or nil end
  if not CrewCard.valid(b) then return a end
  local week = math.max(a.w, b.w)
  local function both(w) return earliestOf(CrewCard.squaresOf(a, w), CrewCard.squaresOf(b, w)) end
  local before = both(week - 1)
  return { w = week, d = both(week), last = next(before) and { w = week - 1, d = before } or nil }
end
