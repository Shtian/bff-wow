local _, ns = ...

local Story = {}
ns.Story = Story

local list = ns.Json.list

local FORMAT = 1
local ADDRESS = ("https://bffcamp.com/crews#BFF%d:"):format(FORMAT)
local MAX_LINK = 500000
local MAX_BYTES = 3500000
local MAX_CREWS = 20
local MAX_FRIENDS = 100
local MAX_CHARACTERS = 60
local MAX_PROFESSIONS = 20
local LATEST_TIME = 99999999999
local NEVER = 0
local MADE_UP_ID = "ex-"

local function tableOr(value)
  return type(value) == "table" and value or {}
end

local function utf16Length(value)
  local continued = select(2, value:gsub("[\128-\191]", ""))
  local surrogates = select(2, value:gsub("[\240-\247]", ""))
  return #value - continued + surrogates
end

local function text(longest)
  return function(value) return type(value) == "string" and utf16Length(value) <= longest end
end

local function matching(pattern, shortest, longest)
  return function(value)
    return type(value) == "string" and #value >= shortest and #value <= longest and value:find(pattern) ~= nil
  end
end

local function between(low, high)
  return function(value) return type(value) == "number" and value >= low and value <= high end
end

local function whole(low, high)
  local fits = between(low, high)
  return function(value) return fits(value) and value == math.floor(value) end
end

local function yes(value) return value == true end

local isKey = matching("^%a+$", 1, 24)
local isWrittenAsId = matching("^[a-z0-9%-]+$", 4, 40)
local isGuid = matching("^Player%-[%w_%-]+$", 8, 67)
local isTime = between(0, LATEST_TIME)
local isNumber = between(-LATEST_TIME, LATEST_TIME)
local isShortText = text(200)

local function isMemberId(value)
  return isWrittenAsId(value) and value:sub(1, #MADE_UP_ID) ~= MADE_UP_ID
end

local function isNumberOrText(value) return isNumber(value) or isShortText(value) end

local MEMBER = {
  displayName = text(60), main = text(80), joinedAt = isTime, left = yes, legacyPoints = whole(0, 1000000), bff = text(20),
}
local LOOK = { hat = isKey, pet = isKey }
local CHARACTER = {
  lastName = text(40), classFilename = isKey, raceFile = isKey, sex = whole(1, 9), level = whole(0, 999),
  deaths = whole(0, 1000000),
}
local PROFESSION = { id = whole(1, 99999), k = whole(0, 9999), m = whole(0, 9999) }
local FIRST = { t = isTime, d = isNumber, n = isNumberOrText, z = isShortText, s = isShortText, m = isNumber }
local CLEAR = { t = isTime, d = isNumber }
local RARE_KILL = { time = isTime, memberId = isWrittenAsId, quiet = yes, seen = isTime }
local RULESET = { name = text(40), faction = isKey }

local ONLY_OWN_OF_CHARACTER = { "lastPlayed", "zone", "mapId", "x", "y", "instance" }
local ONLY_OWN_OF_PROFESSION = { "n", "i", "s" }

local function fitting(from, shape)
  local kept = {}
  for field, fits in pairs(shape) do
    if fits(from[field]) then kept[field] = from[field] end
  end
  return kept
end

local function fitsWhole(from, shape)
  for field, fits in pairs(shape) do
    if not fits(from[field]) then return false end
  end
  return true
end

local function mapped(from, change)
  local made = {}
  for key, value in pairs(tableOr(from)) do
    if type(value) == "table" then made[key] = change(value, key) end
  end
  return made
end

local function inOrder(values, field)
  table.sort(values, function(a, b) return a[field] < b[field] end)
  return values
end

local function firstOf(values, most)
  local kept = {}
  for i = 1, math.min(#values, most) do kept[i] = values[i] end
  return kept
end

local function numberIn(from, field)
  return type(from[field]) == "number" and from[field] or NEVER
end

local function newestFirst(field, tie)
  return function(a, b)
    local x, y = numberIn(a, field), numberIn(b, field)
    if x ~= y then return x > y end
    return a[tie] < b[tie]
  end
end

local function professionsOf(character, isOwn)
  local kept = {}
  for _, profession in ipairs(tableOr(character.professions)) do
    if type(profession) == "table" and fitsWhole(profession, PROFESSION) and #kept < MAX_PROFESSIONS then
      local made = fitting(profession, PROFESSION)
      for _, field in ipairs(isOwn and ONLY_OWN_OF_PROFESSION or {}) do made[field] = profession[field] end
      kept[#kept + 1] = made
    end
  end
  return list(kept)
end

local function isCharacter(guid, character)
  return type(character) == "table" and isGuid(guid) and character.guid == guid and text(40)(character.name)
end

local function charactersOf(record, isOwn)
  local held = {}
  for guid, character in pairs(tableOr(record.characters)) do
    if isCharacter(guid, character) then held[#held + 1] = character end
  end
  table.sort(held, newestFirst("lastPlayed", "guid"))
  local kept = {}
  for i, character in ipairs(firstOf(held, MAX_CHARACTERS)) do
    local made = fitting(character, CHARACTER)
    made.guid, made.name = character.guid, character.name
    made.professions = professionsOf(character, isOwn)
    for _, field in ipairs(isOwn and ONLY_OWN_OF_CHARACTER or {}) do made[field] = character[field] end
    kept[i] = made
  end
  return list(inOrder(kept, "guid"))
end

local function withName(entry, shape, field, guid, names)
  local made = fitting(entry, shape)
  if isGuid(guid) then made[field], made.g = names[guid], guid end
  return made
end

local function memberOf(record, crew, isOwn)
  local made = fitting(record, MEMBER)
  made.id = record.id
  made.look = fitting(tableOr(record.look), LOOK)
  made.characters = charactersOf(record, isOwn)
  local function named(entry) return withName(entry, FIRST, "c", entry.c, crew.names) end
  made.catches, made.rares = mapped(record.catches, named), mapped(record.rares, named)
  made.clears = mapped(record.clears, function(clear)
    local party = {}
    for i, id in ipairs(tableOr(clear.m)) do party[i] = crew.ledger:resolve(id) end
    local kept = fitting(clear, CLEAR)
    kept.m = list(party)
    return kept
  end)
  return made
end

local function namesOf(slot)
  local names = {}
  local function learn(record)
    for guid, character in pairs(tableOr(tableOr(record).characters)) do
      if isCharacter(guid, character) then names[guid] = character.name end
    end
  end
  for _, gone in pairs(tableOr(tableOr(slot.diary).left)) do learn(tableOr(gone).record) end
  for _, record in pairs(tableOr(slot.records)) do learn(record) end
  return names
end

local function isMember(id, record)
  return type(record) == "table" and isMemberId(id) and record.id == id and isTime(record.version)
end

local function whoStayedFirst(a, b)
  if (a.left == true) ~= (b.left == true) then return b.left == true end
  return newestFirst("version", "id")(a, b)
end

local function friendsOf(crew)
  local held = {}
  for id, record in crew.ledger:records() do
    local isSomeoneElse = isMember(id, record) and id ~= crew.slot.memberId and not crew.ledger:isYou(record)
    if isSomeoneElse and not record.now then held[#held + 1] = record end
  end
  table.sort(held, whoStayedFirst)
  local friends = {}
  for i, record in ipairs(firstOf(held, MAX_FRIENDS)) do
    friends[i] = memberOf(record, crew, false)
    friends[i].version = record.version
  end
  return list(inOrder(friends, "id"))
end

local function youIn(crew)
  local own = crew.ledger:own()
  local me = memberOf(own, crew, true)
  me.version, me.playTimes = own.version, own.playTimes
  me.spares, me.claims, me.reactions = list(tableOr(own.spares)), list(tableOr(own.claims)), list(tableOr(own.reactions))
  return me
end

local function diaryOf(crew)
  local saved = ns.Diary.merge(crew.slot.diary, nil)
  local clears, former = {}, {}
  for i, clear in ipairs(saved.clears) do clears[i] = { d = clear.d, n = clear.n, p = list(clear.p) } end
  for guid, id in pairs(saved.former) do former[guid] = crew.ledger:resolve(id) end
  return {
    zones = saved.zones, milestones = saved.milestones, clears = list(clears), former = former,
    left = mapped(saved.left, function(gone)
      local record = memberOf(gone.record, crew, false)
      record.joined = gone.record.joined
      return { d = gone.d, record = record }
    end),
  }
end

local function isRemoved(crew, id)
  return crew.ledger:isRemoved(crew.ledger:resolve(id))
end

local function goalsOf(crew)
  local goals = tableOr(crew.slot.goals)
  return {
    reached = goals.reached, quiet = goals.quiet,
    clears = mapped(goals.clears, function(clear)
      local members = {}
      for id in pairs(tableOr(clear.members)) do members[crew.ledger:resolve(id)] = true end
      return { time = clear.time, quiet = clear.quiet, members = members }
    end),
    rareKills = mapped(goals.rareKills, function(kill)
      return withName(kill, RARE_KILL, "character", not isRemoved(crew, kill.memberId) and kill.character or nil, crew.names)
    end),
  }
end

local function reactionsOf(crew, entry)
  local kept = {}
  for _, reaction in ipairs(tableOr(entry.reactions)) do
    if not isRemoved(crew, tableOr(reaction).by) then kept[#kept + 1] = reaction end
  end
  return list(kept)
end

local function feedOf(crew)
  local entries = {}
  for i, entry in ipairs(tableOr(crew.slot.feed)) do
    local made = {}
    for field, value in pairs(tableOr(entry)) do made[field] = value end
    made.reactions = reactionsOf(crew, made)
    entries[i] = made
  end
  return list(entries)
end

local function joinsOf(crew)
  local kept = {}
  for id, time in pairs(tableOr(crew.slot.feedJoins)) do
    if not isRemoved(crew, id) then kept[id] = time end
  end
  return kept
end

local function playedBy(id, ruleset)
  local guids = {}
  for guid, used in pairs(tableOr(ruleset.lastUsed)) do
    if used == id then guids[guid] = true end
  end
  return guids
end

local function rulesetOf(entry)
  local made = fitting(entry, RULESET)
  made.id, made.realm, made.servers = entry.recordId, entry.realmName, list(tableOr(entry.serverIds))
  return made
end

local function ledgerOf(slot)
  local records = mapped(slot.records, function(record) return record end)
  return ns.Ledger.of({ memberId = slot.memberId, records = records, removed = slot.removed })
end

local function quiltOf(crew, weeks)
  local function whoIs(by)
    local id = crew.ledger:resolve(by)
    return not crew.ledger:isRemoved(id) and id or nil
  end
  local patches = ns.Quilt.patchesIn(crew.slot.quilt, whoIs)
  for week, patch in pairs(patches) do
    patch.start, patch.keys = weeks:startOf(week), list(patch.keys)
    for key, cloth in pairs(patch.cloth) do patch.cloth[key] = list(cloth) end
  end
  return { patches = patches }
end

local function crewContent(source, weeks)
  local slot = source.slot
  local crew = { slot = slot, ledger = ledgerOf(slot), names = namesOf(slot) }
  return {
    code = slot.crew.code, label = text(60)(slot.label) and slot.label or nil, left = source.isLeft,
    ruleset = rulesetOf(source.ruleset), characters = playedBy(source.id, source.ruleset),
    me = youIn(crew), friends = friendsOf(crew),
    removed = mapped(slot.removed, function(who) return { displayName = who.displayName } end),
    diary = diaryOf(crew), goals = goalsOf(crew), quilt = quiltOf(crew, weeks),
    feed = feedOf(crew), feedJoins = joinsOf(crew), removedAlts = slot.removedAlts,
    playTimes = slot.playTimes, questMarks = slot.questMarks,
    spareItems = slot.spareItems, nextSpare = slot.nextSpare,
    givenNames = slot.givenNames, spareWinners = slot.spareWinners,
  }
end

local function holds(ids, id)
  for _, other in ipairs(tableOr(ids)) do
    if other == id then return true end
  end
  return false
end

local function latestPlayed(slot)
  local latest = NEVER
  for _, character in pairs(tableOr(slot.records[slot.memberId].characters)) do
    latest = math.max(latest, numberIn(tableOr(character), "lastPlayed"))
  end
  return latest
end

local function crewIn(db, id)
  local slot = db.crews[id]
  if type(slot) ~= "table" or not text(40)(tableOr(slot.crew).code) or #slot.crew.code < 4 then return nil end
  if not isMember(slot.memberId, tableOr(slot.records)[slot.memberId]) then return nil end
  local ruleset = tableOr(tableOr(db.rulesets)[slot.ruleset])
  local isLeft = slot.crew.leaving == true or holds(ruleset.left, id)
  return {
    id = id, slot = slot, ruleset = ruleset, isLeft = isLeft,
    latest = isLeft and numberIn(slot, "leftAt") or latestPlayed(slot),
  }
end

local function crewsIn(db, playing)
  local crews = {}
  for id in pairs(tableOr(db.crews)) do crews[#crews + 1] = crewIn(db, id) end
  table.sort(crews, function(a, b)
    if (a.id == playing) ~= (b.id == playing) then return a.id == playing end
    if a.isLeft ~= b.isLeft then return b.isLeft end
    return newestFirst("latest", "id")(a, b)
  end)
  return crews
end

function Story.content(db, options)
  local crews, contents = crewsIn(db, options.playing), {}
  for i, crew in ipairs(crews) do contents[i] = crewContent(crew, options.weeks) end
  return {
    v = FORMAT, at = math.floor(options.now), bff = text(20)(options.version) and options.version or nil,
    settings = options.settings, crews = list(contents),
  }, crews
end

function Story.text(content)
  return ns.Json.write(content)
end

local function linkTo(content)
  local json = Story.text(content)
  if #json > MAX_BYTES then return nil end
  local link = ADDRESS .. ns.Payload.forAddress(json)
  return #link <= MAX_LINK and link or nil
end

function Story.link(db, options)
  local content, crews = Story.content(db, options)
  local contents, kept = content.crews.values, math.min(#crews, MAX_CREWS)
  local link
  while kept > 0 and not link do
    content.crews = list(firstOf(contents, kept))
    link = linkTo(content)
    if not link then kept = kept - 1 end
  end
  local left, dropped = 0, {}
  for i, crew in ipairs(crews) do
    if i > kept then
      dropped[#dropped + 1] = crew.id
    elseif crew.isLeft then
      left = left + 1
    end
  end
  return { text = link, crews = kept, left = left, dropped = dropped }
end

local function daysWithZones(diary)
  local days, zones, zoneCount = {}, {}, 0
  for _, byDay in pairs(diary.zones) do
    for day, visited in pairs(byDay) do
      days[day] = true
      for zone in visited:gmatch("(%d+):") do
        if not zones[zone] then zones[zone], zoneCount = true, zoneCount + 1 end
      end
    end
  end
  for _, byDay in pairs(diary.milestones) do
    for day in pairs(byDay) do days[day] = true end
  end
  for _, clear in ipairs(diary.clears) do days[clear.d] = true end
  return days, zoneCount
end

function Story.days(diary)
  local count, first = 0, nil
  for day in pairs((daysWithZones(diary))) do
    count, first = count + 1, math.min(first or day, day)
  end
  return count, first
end

function Story.daysAndZones(diary)
  local _, zoneCount = daysWithZones(diary)
  return (Story.days(diary)), zoneCount
end

local function sortedKeys(from)
  local keys = {}
  for key in pairs(from) do keys[#keys + 1] = key end
  table.sort(keys)
  return keys
end

local function homeIn(zones)
  local days, counts, home = {}, {}, nil
  local order = {}
  for _, guid in ipairs(sortedKeys(zones)) do
    for _, day in ipairs(sortedKeys(zones[guid])) do
      for zone in zones[guid][day]:gmatch("(%d+):") do
        local place = ns.Globe.place(tonumber(zone))
        if place and not days[place] then
          days[place], counts[place], order[#order + 1] = {}, 0, place
        end
        if place and not days[place][day] then
          days[place][day], counts[place] = true, counts[place] + 1
        end
      end
    end
  end
  for _, place in ipairs(order) do
    if not home or counts[place] > counts[home] then home = place end
  end
  return home
end

function Story.facts(diary, ledger)
  local friends = 0
  for id, record in ledger:records() do
    if id ~= ledger:memberId() and not record.left and not ledger:isYou(record) then friends = friends + 1 end
  end
  local days, zones = Story.daysAndZones(diary)
  return {
    days = days, zones = zones, clears = #diary.clears, friends = friends,
    fire = friends > 0 and ns.Globe.spot(homeIn(diary.zones)) or nil,
  }
end

local function counted(count, one, many)
  return count > 0 and ("%d %s"):format(count, count == 1 and one or many) or nil
end

function Story.words(facts)
  if facts.friends == 0 then
    return "Your story starts here", "It gets better with friends in it, and every day you play."
  end
  local parts = {}
  local function add(part) parts[#parts + 1] = part end
  add(counted(facts.zones, "zone", "zones"))
  add(counted(facts.clears, "dungeon clear", "dungeon clears"))
  add(counted(facts.friends, "friend", "friends"))
  return counted(math.max(1, facts.days), "day together", "days together"), ns.Text.list(parts)
end

function Story.crewsText(crews, left)
  if crews < 2 then return nil end
  local all = crews == 2 and "It has both your Crews in it" or ("It has all %d of your Crews in it"):format(crews)
  local gone = left == 1 and ", also one you've left" or left > 1 and (", also %d you've left"):format(left) or ""
  return all .. gone .. ". This one comes first."
end

function Story.droppedText(labels)
  if #labels == 0 then return nil end
  return ("There wasn't room for %s."):format(ns.Text.list(labels))
end
