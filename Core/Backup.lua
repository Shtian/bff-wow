local _, ns = ...

local Backup = {}
ns.Backup = Backup

local LATEST_TIME = 99999999999
local LEVEL_UNKNOWN = 0
local NEVER = 0
local SHOWN_CREWS = 5

local function tableOr(value)
  return type(value) == "table" and value or {}
end

local function orNil(map)
  return next(map) ~= nil and map or nil
end

local function isText(value) return type(value) == "string" and value ~= "" end
local function isNumber(value) return type(value) == "number" end
local function isNumberOrText(value) return isNumber(value) or isText(value) end
local function isTime(value) return isNumber(value) and value >= 0 and value <= LATEST_TIME end
local function isCount(value) return isNumber(value) and value >= 0 and value == math.floor(value) end
local function isFraction(value) return isNumber(value) and value >= 0 and value <= 1 end
local function isYes(value) return value == true end

local MEMBER = {
  id = isText, displayName = isText, main = isText, joinedAt = isTime, left = isYes, legacyPoints = isCount, bff = isText,
}
local LOOK = { hat = isText, pet = isText }
local CHARACTER = {
  guid = isText, name = isText, lastName = isText, classFilename = isText, raceFile = isText, sex = isCount, level = isCount,
  deaths = isCount,
}
local OWN_CHARACTER = {
  lastPlayed = isTime, zone = isText, mapId = isCount, x = isFraction, y = isFraction, instance = isText,
}
local PROFESSION = { id = isCount, n = isText, i = isNumberOrText, k = isCount, m = isCount, s = isYes }
local CATCH = { t = isTime, d = isCount, n = isCount, z = isText, s = isText, m = isCount }
local RARE = { t = isTime, d = isCount, n = isText, z = isText, s = isText, m = isCount }
local CLEAR = { t = isTime, d = isCount }
local GOAL_CLEAR = { time = isTime, quiet = isYes, seen = isTime }
local RARE_KILL = { time = isTime, memberId = isText, quiet = isYes, seen = isTime }
local ENTRY = {
  kind = isText, time = isTime, memberId = isText, guid = isText, text = isText, own = isYes, seen = isYes, from = isCount,
  level = isCount, count = isCount, to = isCount, joinedAt = isTime, skillLine = isCount, profession = isText,
  icon = isNumberOrText, milestone = isCount, points = isCount, track = isText, rung = isCount, spare = isCount,
  item = ns.SpareRules.validItem, recipient = isText, catch = isCount, itemId = isCount, fish = isText, who = isText,
  week = isCount, mission = isText,
}
local NEEDED = {
  joined = { "text" }, left = { "text" }, newCharacter = { "text", "level" }, ding = { "text", "from", "level" },
  maxLevel = { "text", "from", "level" }, death = { "text", "count" }, newProfession = { "text" },
  professionSkill = { "text" }, professionMaxed = { "text" }, legacyPoints = { "text", "points" }, goal = { "text" },
  gave = { "item", "spare", "recipient" }, rareFind = { "text", "itemId", "who", "fish" },
  card = { "text", "week" }, epic = { "text", "week", "mission" },
}
local OF_THE_CREW = { goal = true, card = true, epic = true }
local REACTION = { by = isText, n = isNumber, time = isTime, seen = isYes }

local function damaged() error("damaged", 0) end

local function fitting(from, shape)
  local kept = {}
  for field, fits in pairs(shape) do
    if fits(tableOr(from)[field]) then kept[field] = from[field] end
  end
  return kept
end

local function hasAll(entry, fields)
  for _, field in ipairs(fields) do
    if entry[field] == nil then return false end
  end
  return true
end

local function onlyDigits(key)
  return key:find("^%d+$") and tonumber(key) or nil
end

local function numberIfDigits(key)
  return onlyDigits(key) or key
end

local function asItIs(key) return key end

local function mapped(from, keyOf, change)
  local made = {}
  for key, value in pairs(tableOr(from)) do
    local name = type(key) == "string" and keyOf(key)
    if name then made[name] = change(value) end
  end
  return made
end

local function listed(from, change)
  local made = {}
  for _, value in ipairs(tableOr(from)) do made[#made + 1] = change(value) end
  return made
end

local function when(fits)
  return function(value)
    if fits(value) then return value end
  end
end

local function numbered(fits)
  return function(from) return mapped(from, onlyDigits, when(fits)) end
end

local function named(fits)
  return function(from) return mapped(from, asItIs, when(fits)) end
end

local function professionsOf(character, needed)
  return orNil(listed(character.professions, function(saved)
    local profession = fitting(saved, PROFESSION)
    return hasAll(profession, needed) and profession or nil
  end))
end

local function charactersOf(saved, isOwn)
  local made = {}
  for _, from in pairs(tableOr(saved.characters)) do
    local character = fitting(from, CHARACTER)
    if hasAll(character, { "guid", "name" }) then
      character.professions = professionsOf(from, isOwn and { "id", "k", "m", "n" } or { "id", "k", "m" })
      if isOwn then
        for field, value in pairs(fitting(from, OWN_CHARACTER)) do character[field] = value end
        if character.mapId == 0 then character.mapId = nil end
        character.level, character.lastPlayed = character.level or LEVEL_UNKNOWN, character.lastPlayed or NEVER
      end
      made[character.guid] = character
    end
  end
  return made
end

local function withWho(shape, needed, field)
  return function(saved)
    local entry = fitting(saved, shape)
    if not hasAll(entry, needed) then return nil end
    entry[field] = when(isText)(saved.g)
    return entry
  end
end

local function memberOf(saved, isOwn)
  saved = tableOr(saved)
  local member = fitting(saved, MEMBER)
  local at = isOwn and "t" or "d"
  member.look = orNil(fitting(saved.look, LOOK))
  member.characters = charactersOf(saved, isOwn)
  member.catches = orNil(mapped(saved.catches, numberIfDigits, withWho(CATCH, { at }, "c")))
  member.rares = orNil(mapped(saved.rares, onlyDigits, withWho(RARE, { at }, "c")))
  member.clears = orNil(mapped(saved.clears, asItIs, function(from)
    local clear = fitting(from, CLEAR)
    if not clear[at] then return nil end
    clear.m = listed(from.m, when(isText))
    return clear
  end))
  return member
end

local function youIn(saved)
  local me = memberOf(saved.me, true)
  if not me.id or not isTime(saved.me.version) then damaged() end
  local from = saved.me
  me.version = from.version
  me.playTimes = ns.PlayTimes.valid(from.playTimes) and from.playTimes or nil
  me.spares, me.claims, me.reactions = from.spares, from.claims, from.reactions
  local nobody = { id = me.id, version = 0, characters = {} }
  local checked = ns.OwnCopies.merge(nobody, me)
  checked.version, checked.after = me.version, nil
  return checked
end

local function diaryOf(saved)
  saved = tableOr(saved)
  local left = mapped(saved.left, asItIs, function(gone)
    gone = tableOr(gone)
    local record = memberOf(gone.record, false)
    record.joined = when(isCount)(tableOr(gone.record).joined)
    return { d = gone.d, record = record }
  end)
  local days = numbered(isText)
  return ns.Diary.merge({
    zones = mapped(saved.zones, asItIs, days), milestones = mapped(saved.milestones, asItIs, days),
    clears = saved.clears, left = left, former = saved.former,
  }, nil)
end

local function withoutRemoved(diary, slot, ledger)
  local checked = ns.Diary.new({ slot = { diary = diary }, ledger = ledger })
  for id, who in pairs(slot.removed) do
    checked:memberRemoved(id, { characters = tableOr(tableOr(who).guids) })
  end
  return diary
end

local function isEmpty(diary)
  for _, part in pairs(diary) do
    if next(part) ~= nil then return false end
  end
  return true
end

local function goalsOf(saved)
  saved = tableOr(saved)
  return {
    reached = mapped(saved.reached, asItIs, numbered(isTime)),
    quiet = mapped(saved.quiet, asItIs, numbered(isYes)),
    clears = mapped(saved.clears, asItIs, function(from)
      local clear = fitting(from, GOAL_CLEAR)
      if not clear.time then return nil end
      clear.members = named(isYes)(from.members)
      return clear
    end),
    rareKills = mapped(saved.rareKills, onlyDigits, withWho(RARE_KILL, { "time", "memberId" }, "character")),
  }
end

local function feedOf(saved)
  local feed = listed(saved, function(from)
    local entry = fitting(from, ENTRY)
    local needed = NEEDED[entry.kind]
    if not needed or not entry.time or not hasAll(entry, needed) then return nil end
    if OF_THE_CREW[entry.kind] then
      entry.seen = true
    elseif not entry.memberId then
      return nil
    end
    entry.reactions = orNil(listed(from.reactions, function(given)
      local reaction = fitting(given, REACTION)
      return hasAll(reaction, { "by", "time" }) and reaction or nil
    end))
    return entry
  end)
  local place = {}
  for i, entry in ipairs(feed) do place[entry] = i end
  table.sort(feed, function(a, b)
    if a.time ~= b.time then return a.time < b.time end
    return place[a] < place[b]
  end)
  return feed
end

local function playTimesOf(saved)
  saved = tableOr(saved)
  if not isTime(saved.since) then return nil end
  return {
    since = saved.since, weeks = mapped(saved.weeks, onlyDigits, numbered(isNumber)),
    elsewhere = ns.PlayTimes.valid(saved.elsewhere) and saved.elsewhere or nil,
  }
end

local function filled(into, from)
  into = tableOr(into)
  for key, value in pairs(from) do
    if into[key] == nil then into[key] = value end
  end
  return into
end

local function filledWithin(into, from)
  into = tableOr(into)
  for key, values in pairs(from) do into[key] = filled(into[key], values) end
  return into
end

local function isEarlier(time, had)
  return not isNumber(had) or time < had
end

local function mergedGoals(goals, from)
  goals = tableOr(goals)
  goals.reached, goals.quiet = tableOr(goals.reached), tableOr(goals.quiet)
  for track, steps in pairs(from.reached) do
    local reached, quiet = tableOr(goals.reached[track]), tableOr(goals.quiet[track])
    for step, time in pairs(steps) do
      if isEarlier(time, reached[step]) then
        reached[step], quiet[step] = time, tableOr(from.quiet[track])[step]
      end
    end
    goals.reached[track], goals.quiet[track] = reached, quiet
  end
  goals.clears, goals.rareKills = tableOr(goals.clears), tableOr(goals.rareKills)
  for name, clear in pairs(from.clears) do
    local had = goals.clears[name]
    if had then
      if isEarlier(clear.time, had.time) then had.time, had.quiet = clear.time, clear.quiet end
      had.members = filled(had.members, clear.members)
    else
      goals.clears[name] = clear
    end
  end
  for id, kill in pairs(from.rareKills) do
    if not goals.rareKills[id] or isEarlier(kill.time, goals.rareKills[id].time) then goals.rareKills[id] = kill end
  end
  return goals
end

local function serverIdsOf(record)
  local ids = {}
  for guid in pairs(tableOr(tableOr(record).characters)) do
    local id = ns.Slots.serverIdOf(guid)
    if id then ids[id] = true end
  end
  return ids
end

local function isYours(slot, me)
  local records = tableOr(slot.records)
  if records[me.id] then return true end
  local yours = serverIdsOf(records[slot.memberId])
  for id in pairs(serverIdsOf(me)) do
    if yours[id] then return true end
  end
  return false
end

local function heldSlot(db, entry, key, code, me)
  for _, list in ipairs(entry and { entry.crews, entry.left } or {}) do
    for _, id in ipairs(list) do
      if tableOr(tableOr(db.crews[id]).crew).code == code then return id end
    end
  end
  for id, slot in pairs(db.crews) do
    slot = tableOr(slot)
    if tableOr(slot.crew).code == code and (not entry or slot.ruleset == nil) and isYours(slot, me) then
      if entry then ns.Slots.placeIn(db, entry, key, id) end
      return id
    end
  end
  return nil
end

local function newSlot(db, entry, key, saved, code, memberId, random)
  local id = ns.Slots.newId(db.crews, random)
  local isLeft = saved.left == true or nil
  db.crews[id] = {
    ruleset = key, memberId = memberId, crew = { code = code, joined = true, left = isLeft },
    feed = feedOf(saved.feed), feedJoins = named(isTime)(saved.feedJoins),
    removedAlts = mapped(saved.removedAlts, asItIs, named(isYes)), playTimes = playTimesOf(saved.playTimes),
  }
  if entry then
    local list = isLeft and entry.left or entry.crews
    list[#list + 1] = id
  end
  return id
end

local function mergeIntoYours(slot, own, me)
  me.id = own.id
  local merged, renumbered = ns.OwnCopies.merge(own, me)
  merged.after, merged.version, merged.left = own.after, own.version, own.left
  slot.records[own.id] = merged
  ns.Spares.renumber(slot, renumbered)
end

local function takeBackYourId(slot, ledger, me)
  local own = slot.records[slot.memberId]
  local held = slot.records[me.id]
  if not own then
    slot.records[me.id], slot.memberId = me, me.id
  elseif ledger:resolve(me.id) == slot.memberId or (held and held.left) then
    mergeIntoYours(slot, own, me)
  else
    if me.version > ledger:version(me.id) then slot.removed[me.id], slot.records[me.id] = nil, me end
    slot.movedTo = me.id
    return me.id
  end
  return nil
end

local function restoreSpares(slot, saved, onceYouAre)
  ns.Spares.takeBack(slot, {
    spareItems = mapped(saved.spareItems, asItIs, numbered(isText)),
    givenNames = numbered(isText)(saved.givenNames), spareWinners = numbered(isText)(saved.spareWinners),
  }, onceYouAre)
end

local function noteRemoved(slot, saved)
  for id, who in pairs(tableOr(saved.removed)) do
    if isText(id) and not slot.records[id] and not slot.removed[id] and type(who) == "table" then
      slot.removed[id] = { displayName = when(isText)(who.displayName) }
    end
  end
end

local function orEmpty(value)
  if value == nil then return {} end
  return value
end

local function patchOf(from)
  from = tableOr(from)
  return {
    keys = from.keys, done = orEmpty(from.done), cloth = orEmpty(from.cloth), finished = from.finished, epic = from.epic,
    prize = from.prize,
  }
end

local function restoreQuilt(slot, saved, savedId, onceYouAre)
  local ledger = ns.Ledger.of(slot)
  local function whoIs(by)
    local id = ledger:resolve(by)
    if id == savedId and not onceYouAre then id = slot.memberId end
    return not ledger:isRemoved(id) and id or nil
  end
  local function personOf(id) return id == slot.memberId and onceYouAre or id end
  local patches = ns.Quilt.patchesIn({ patches = mapped(tableOr(saved.quilt).patches, onlyDigits, patchOf) }, whoIs)
  if next(patches) == nil then return end
  slot.quilt = ns.Quilt.merge(slot.quilt, patches, { code = slot.crew.code, whoIs = whoIs, personOf = personOf })
end

local function restoreCrew(db, saved, random)
  saved = tableOr(saved)
  local code = ns.CrewCode.normalise(saved.code)
  if not code then damaged() end
  local me = youIn(saved)
  local savedId = me.id
  local ruleset = tableOr(saved.ruleset)
  local entry, key = ns.Slots.entryFor(db, {
    name = ruleset.name, realmName = ruleset.realm, recordId = ruleset.id, faction = ruleset.faction,
  }, listed(ruleset.servers, when(isText)))
  local id = heldSlot(db, entry, key, code, me) or newSlot(db, entry, key, saved, code, me.id, random)
  local slot = db.crews[id]
  slot.records, slot.removed = tableOr(slot.records), tableOr(slot.removed)
  local ledger = ns.Ledger.of(slot)
  local highestSpare = ns.SpareRules.nextId(me.spares, when(isCount)(saved.nextSpare))
  local onceYouAre = takeBackYourId(slot, ledger, me)
  local diary = withoutRemoved(diaryOf(saved.diary), slot, ns.Ledger.of(slot))
  if not isEmpty(diary) then
    slot.diary, slot.diaryFilled = ns.Diary.merge(slot.diary, diary), true
  end
  slot.goals = mergedGoals(slot.goals, goalsOf(saved.goals))
  slot.label = slot.label or when(isText)(saved.label)
  noteRemoved(slot, saved)
  restoreQuilt(slot, saved, savedId, onceYouAre)
  slot.questMarks = filledWithin(slot.questMarks, mapped(saved.questMarks, asItIs, numbered(isYes)))
  restoreSpares(slot, saved, onceYouAre)
  slot.nextSpare = ns.SpareRules.nextId(slot.records[slot.memberId].spares, math.max(slot.nextSpare or 1, highestSpare))
  if entry and entry.lastUsed and not saved.left then
    for guid in pairs(named(isYes)(saved.characters)) do
      if entry.lastUsed[guid] == nil then entry.lastUsed[guid] = id end
    end
  end
  return id
end

function Backup.read(pasted)
  local json, reason = ns.Payload.fromBackup(pasted)
  if not json then return nil, reason end
  local content = tableOr(ns.Json.read(json))
  if not isTime(content.at) or type(tableOr(content.crews)[1]) ~= "table" then return nil, "damaged" end
  return content
end

function Backup.holds(content, guid)
  for _, crew in ipairs(content.crews) do
    for _, character in pairs(tableOr(tableOr(tableOr(crew).me).characters)) do
      if tableOr(character).guid == guid then return true end
    end
  end
  return false
end

local function crewText(saved)
  saved = tableOr(saved)
  local ruleset, label = when(isText)(tableOr(saved.ruleset).name), when(isText)(saved.label)
  local crew = (label and label .. ", a Crew" or "A Crew") .. (ruleset and " on " .. ruleset or "")
  if saved.left == true then return crew .. " you left" end
  local days = ns.Story.daysAndZones(diaryOf(saved.diary))
  if days == 0 then return crew end
  return ("%s, with %d %s in its Diary"):format(crew, days, days == 1 and "day" or "days")
end

function Backup.summary(content)
  local lines = {}
  for i = 1, math.min(#content.crews, SHOWN_CREWS) do lines[i] = crewText(content.crews[i]) end
  local more = #content.crews - #lines
  if more > 0 then lines[#lines + 1] = more == 1 and "One more Crew" or ("%d more Crews"):format(more) end
  if next(tableOr(content.settings)) ~= nil then lines[#lines + 1] = "The settings you had changed" end
  return lines
end

function Backup.into(db, content, random)
  local copied = ns.Ledger.copied
  local changed = { crews = copied(tableOr(db.crews)), rulesets = copied(tableOr(db.rulesets)) }
  local ids = {}
  local ok = pcall(function()
    for _, saved in ipairs(copied(content.crews)) do ids[#ids + 1] = restoreCrew(changed, saved, random) end
  end)
  if not ok then return nil, "damaged" end
  db.crews, db.rulesets = changed.crews, changed.rulesets
  return ids
end
