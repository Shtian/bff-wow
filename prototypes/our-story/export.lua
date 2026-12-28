local FORMAT = 1
local SITE = "https://bffcamp.com/crews#BFF" .. FORMAT .. ":"

local function tableOr(value) return type(value) == "table" and value or {} end

local function list(values)
  if #values == 0 then return nil end
  return { list = values }
end

local function pick(from, fields)
  local kept = {}
  for _, field in ipairs(fields) do kept[field] = from[field] end
  return kept
end

local function map(from, change)
  if type(from) ~= "table" then return nil end
  local made = {}
  for key, value in pairs(from) do made[tostring(key)] = change(value, key) end
  return made
end

local function same(value) return value end

local function sorted(from)
  local keys = {}
  for key in pairs(tableOr(from)) do keys[#keys + 1] = key end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local values = {}
  for i, key in ipairs(keys) do values[i] = from[key] end
  return values
end

local MEMBER = { "id", "version", "bff", "displayName", "main", "look", "joinedAt", "left", "legacyPoints" }
local CHARACTER = { "guid", "name", "lastName", "classFilename", "raceFile", "sex", "level", "deaths" }
local OWN_CHARACTER = { "lastPlayed", "zone", "mapId", "x", "y", "instance" }
local OWN = { "playTimes", "spares", "claims", "reactions" }
local SKIPPED_SETTINGS = {
  paused = true, panelPlace = true, toastPosition = true, pocketCampPosition = true,
}

local function namesIn(slot)
  local names = {}
  local function learn(record)
    for guid, character in pairs(tableOr(tableOr(record).characters)) do names[guid] = character.name end
  end
  for _, gone in pairs(tableOr(tableOr(slot.diary).left)) do learn(tableOr(gone).record) end
  for _, record in pairs(tableOr(slot.records)) do learn(record) end
  return names
end

local function named(names, field)
  return function(entry)
    local made = {}
    for key, value in pairs(entry) do made[key] = value end
    made[field], made.g = names[entry[field]], entry[field]
    return made
  end
end

local function professions(character)
  if type(character.professions) ~= "table" then return nil end
  local kept = {}
  for i, each in ipairs(sorted(character.professions)) do kept[i] = pick(each, { "id", "k", "m" }) end
  return list(kept)
end

local function member(record, names, own)
  local made = pick(record, MEMBER)
  local characters = {}
  for i, character in ipairs(sorted(record.characters)) do
    local kept = pick(character, CHARACTER)
    if own then for _, field in ipairs(OWN_CHARACTER) do kept[field] = character[field] end end
    kept.professions = professions(character)
    characters[i] = kept
  end
  made.characters = list(characters)
  made.catches = map(record.catches, named(names, "c"))
  made.rares = map(record.rares, named(names, "c"))
  made.clears = map(record.clears, function(clear)
    return { t = clear.t, d = clear.d, m = list(sorted(clear.m)) }
  end)
  if own then for _, field in ipairs(OWN) do made[field] = record[field] end end
  return made
end

local function steps(tracks) return map(tracks, function(track) return map(track, same) end) end

local function diaryOf(saved, names)
  if type(saved) ~= "table" then return nil end
  local clears = {}
  for i, clear in ipairs(tableOr(saved.clears)) do
    clears[i] = { d = clear.d, n = clear.n, p = list(sorted(clear.p)) }
  end
  return {
    zones = steps(saved.zones), milestones = steps(saved.milestones), former = saved.former,
    clears = list(clears),
    left = map(saved.left, function(gone)
      local record = member(gone.record, names, false)
      record.joined = gone.record.joined
      return { d = gone.d, record = record }
    end),
  }
end

local function goalsOf(goals, names)
  if type(goals) ~= "table" then return nil end
  return {
    reached = steps(goals.reached), quiet = steps(goals.quiet), clears = goals.clears,
    rareKills = map(goals.rareKills, named(names, "character")),
  }
end

local function playTimesOf(saved)
  if type(saved) ~= "table" then return nil end
  return { last = saved.last, since = saved.since, weeks = steps(saved.weeks) }
end

local function listed(ids, id)
  for _, other in ipairs(tableOr(ids)) do if other == id then return true end end
  return false
end

local function crew(id, slot, ruleset)
  local names = namesIn(slot)
  local friends = {}
  for i, record in ipairs(sorted(slot.records)) do
    if record.id ~= slot.memberId then friends[#friends + 1] = member(record, names, false) end
    assert(i)
  end
  local characters = {}
  for guid, used in pairs(tableOr(ruleset.lastUsed)) do
    if used == id then characters[guid] = true end
  end
  return {
    code = slot.crew.code, label = slot.label,
    left = listed(ruleset.left, id) or slot.crew.leaving == true,
    ruleset = { name = ruleset.name, realm = ruleset.realmName, id = ruleset.recordId, faction = ruleset.faction, servers = list(tableOr(ruleset.serverIds)) },
    characters = characters,
    me = member(slot.records[slot.memberId], names, true), friends = list(friends),
    removed = map(slot.removed, function(who) return { displayName = tableOr(who).displayName } end),
    feed = list(tableOr(slot.feed)), feedJoins = slot.feedJoins, removedAlts = slot.removedAlts,
    diary = diaryOf(slot.diary, names), goals = goalsOf(slot.goals, names),
    playTimes = playTimesOf(slot.playTimes),
    questMarks = map(slot.questMarks, same), spareItems = map(slot.spareItems, same), nextSpare = slot.nextSpare,
    givenNames = map(slot.givenNames, same), spareWinners = map(slot.spareWinners, same),
  }
end

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\" }
local function quoted(text)
  return '"' .. text:gsub('[%c"\\]', function(c) return ESCAPES[c] or ("\\u%04x"):format(c:byte()) end) .. '"'
end

local json
local function append(out, value)
  if type(value) == "string" then out[#out + 1] = quoted(value)
  elseif type(value) == "number" then out[#out + 1] = ("%.14g"):format(value)
  elseif type(value) == "boolean" then out[#out + 1] = tostring(value)
  elseif value.list then
    out[#out + 1] = "["
    for i, item in ipairs(value.list) do
      if i > 1 then out[#out + 1] = "," end
      append(out, item)
    end
    out[#out + 1] = "]"
  else
    local keys = {}
    for key in pairs(value) do keys[#keys + 1] = tostring(key) end
    table.sort(keys)
    out[#out + 1] = "{"
    for i, key in ipairs(keys) do
      if i > 1 then out[#out + 1] = "," end
      out[#out + 1] = quoted(key) .. ":"
      local item = value[key]
      if item == nil then item = value[tonumber(key)] end
      append(out, item)
    end
    out[#out + 1] = "}"
  end
end
function json(value)
  local out = {}
  append(out, value)
  return table.concat(out)
end

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local function base64url(bytes)
  local out = {}
  for i = 1, #bytes, 3 do
    local a, b, c = bytes:byte(i, i + 2)
    local n = a * 65536 + (b or 0) * 256 + (c or 0)
    for place = 3, b and (c and 0 or 1) or 2, -1 do
      local at = math.floor(n / 64 ^ place) % 64 + 1
      out[#out + 1] = ALPHABET:sub(at, at)
    end
  end
  return table.concat(out)
end

local Export = {}

function Export.table(db, now, version, settings)
  local crews = {}
  local ids = {}
  for id in pairs(db.crews) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local slot = db.crews[id]
    if type(slot) == "table" and slot.crew and tableOr(slot.records)[slot.memberId] then
      crews[#crews + 1] = crew(id, slot, tableOr(tableOr(db.rulesets)[slot.ruleset]))
    end
  end
  return { v = FORMAT, at = now, bff = version, settings = settings, crews = list(crews) }
end

function Export.settings(core)
  local fresh, changed = {}, {}
  for _, section in ipairs(core:settings()) do
    for _, setting in ipairs(section.settings) do fresh[setting.key] = setting.value end
  end
  for key, value in pairs(fresh) do
    if not SKIPPED_SETTINGS[key] and type(value) ~= "table" then changed[key] = value end
  end
  return changed
end

Export.json, Export.base64url, Export.SITE = json, base64url, SITE

function Export.link(content)
  local text = json(content)
  local packed = LibStub("LibDeflate"):CompressDeflate(text)
  return SITE .. base64url(packed), #text
end

return Export
