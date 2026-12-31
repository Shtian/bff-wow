local _, ns = ...

local CrewCard, Missions = ns.CrewCard, ns.Missions
local CardView = {}
ns.CardView = CardView

local DAY = 24 * 60 * 60
local NAMES = 3
local UNKNOWN = { words = "A mission this BFF doesn't know", need = 1 }

local function groupOf(key)
  local mission = Missions.byKey(key)
  return mission and mission.group or CrewCard.FIRE
end

local function timeLeft(resetAt, now)
  local days = math.ceil((resetAt - now) / DAY)
  return days <= 1 and "Last day" or ("%d days left"):format(days)
end

local function doers(deps, by)
  local list, me = {}, deps.ledger:memberId()
  for _, done in ipairs(by) do
    local you = done.id == me
    local record = deps.ledger:record(done.id)
    local main = record and ns.Roster.main(record, deps.now)
    local doer = {
      name = you and "You" or ns.Roster.nameOf(deps.ledger, done.id, deps.now), you = you,
      classFilename = main and main.classFilename, date = ns.Text.shortDate(done.time, deps.utcOffset),
    }
    if you then table.insert(list, 1, doer) else list[#list + 1] = doer end
  end
  return list
end

local function shortened(names)
  if #names <= NAMES then return names, nil end
  return { names[1], names[2] }, #names - 2
end

local function fireSquare(square, alone)
  local count = #square.by
  square.words = "The fire"
  square.status = count == 0 and "Any mission lights it" or alone and "Lit" or ("%d by the fire"):format(count)
  square.note = "Any of the week's missions lights it."
  return square
end

local function describe(deps, filled, patch, alone)
  local key = filled.key
  local mission = Missions.byKey(key) or UNKNOWN
  local square = {
    key = key, group = groupOf(key), cloth = ns.Quilt.coloursOf(patch, key), isDone = patch.done[key] ~= nil,
    by = doers(deps, filled.by),
  }
  square.isNew = square.isDone and deps.quilt:isNew(key)
  square.isEpic = square.group == "epic"
  if key == CrewCard.FIRE then return fireSquare(square, alone) end
  square.words, square.glyph, square.need = mission.words, mission.glyph, mission.need
  local you = square.by[1] ~= nil and square.by[1].you
  square.count = not you and mission ~= UNKNOWN and math.min(deps.card:of(key), mission.need) or nil
  local progress = square.count and mission.need > 1 and square.count > 0
    and ("%s of %s"):format(ns.Text.grouped(square.count), ns.Text.grouped(mission.need)) or nil
  if square.by[1] then
    square.names, square.more = shortened(square.by)
  elseif square.isDone then
    square.status = "Done"
  else
    square.status = progress or square.isEpic and "Epic, a bonus" or "Open"
  end
  square.progress = progress and "You: " .. progress or nil
  if square.isEpic then
    square.note = "An epic, a bonus. The other eight are enough" .. (deps.quilt:stake(deps.week) and " for the week's prize." or ".")
  elseif square.isDone and not you and mission ~= UNKNOWN then
    square.note = "Do it too, to add your colour."
  end
  return square
end

local function patchView(deps, sewn)
  local patch = sewn.patch
  local squares = {}
  for i, key in ipairs(patch.keys) do
    squares[i] = { group = groupOf(key), isDone = patch.done[key] ~= nil, cloth = ns.Quilt.coloursOf(patch, key) }
  end
  return {
    week = sewn.week, squares = squares, isFinished = patch.finished ~= nil, hasEpic = patch.epic ~= nil,
    title = "Week of " .. ns.Text.shortDate(deps.weeks:startOf(sewn.week), deps.utcOffset),
    text = ("%d of %d%s"):format(sewn.count, CrewCard.TO_FINISH, patch.epic and ", and the epic" or ""),
  }
end

local function prizeView(deps, week, patch)
  local prize, isWon = deps.quilt:stake(week)
  local words = prize and CrewCard.PRIZE_WORDS[prize]
  local ends = ns.Text.shortDate(deps.weeks:startOf(week + 2), deps.utcOffset)
  local note = prize and "Do all 8 and it comes to your Camp, until the end of next week. Anyone in the Crew can do any of them."
  if prize and isWon then note = ("It's in your Camp until %s."):format(ends) end
  return {
    isWon = patch.finished ~= nil or isWon == true, before = prize and "This week's prize" or "This week",
    over = patch.finished and "The Crew did all 8!" or "The Crew did the epic!",
    title = words and words:sub(1, 1):upper() .. words:sub(2) or nil, note = note,
    camp = prize and deps.scene and deps.scene(prize) or nil,
  }
end

function CardView.of(deps)
  local quilt = deps.quilt
  local week = deps.weeks:at(deps.now)
  local patch = quilt:thisWeeks()
  if not patch then return nil end
  local records = deps.ledger:crewRecords()
  local filled = CrewCard.fill(deps.code, week, patch.keys, records)
  local alone = #records == 1
  local view = {
    crew = deps.code, week = week, count = quilt.countOf(patch), toFinish = CrewCard.TO_FINISH, isFinished = patch.finished ~= nil,
    left = timeLeft(deps.weeks:startOf(week + 1), deps.now), squares = {}, quilt = {},
    foot = alone and "Friends who join your Crew get the same missions" or "Do one that's done to add your colour",
    joined = not alone and ("%d of %d have joined in"):format(filled.joined, #records) or nil,
  }
  deps.week = week
  for i, square in ipairs(filled.squares) do view.squares[i] = describe(deps, square, patch, alone) end
  for i, sewn in ipairs(quilt:patches()) do view.quilt[i] = patchView(deps, sewn) end
  view.prize = prizeView(deps, week, patch)
  view.current = patchView(deps, { week = week, patch = patch, count = view.count })
  view.current.title = "This week"
  local newlySewn = quilt:newlySewn()
  for i, sewn in ipairs(view.quilt) do view.sewnOn = sewn.week == newlySewn and i or view.sewnOn end
  view.weeks = #view.quilt == 0 and "Your first patch" or ("%d weeks"):format(#view.quilt + 1)
  return view
end
