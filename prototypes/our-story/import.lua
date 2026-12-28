local FORMAT = 1
local Import = {}

local function tableOr(value) return type(value) == "table" and value or {} end

local DIGITS = {}
for i = 0, 63 do
  DIGITS[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i + 1)] = i
end
DIGITS[("-"):byte()], DIGITS[("_"):byte()] = 62, 63

local function fromBase64(text)
  local out, held, bits = {}, 0, 0
  for i = 1, #text do
    local digit = DIGITS[text:byte(i)]
    if not digit then return nil end
    held, bits = held * 64 + digit, bits + 6
    if bits >= 8 then
      bits = bits - 8
      local unit = 2 ^ bits
      out[#out + 1] = string.char(math.floor(held / unit))
      held = held % unit
    end
  end
  return table.concat(out)
end

local function utf8(code)
  if code < 0x80 then return string.char(code) end
  if code < 0x800 then return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40) end
  if code < 0x10000 then
    return string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
  end
  return string.char(0xF0 + math.floor(code / 0x40000), 0x80 + math.floor(code / 0x1000) % 0x40,
    0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
end

local ESCAPED = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
local MAX_DEPTH = 30

local function fail() error("damaged", 0) end

local function readString(text, at)
  local out = {}
  while true do
    local from, to = text:find('^[^"\\]+', at)
    if from then out[#out + 1], at = text:sub(from, to), to + 1 end
    local char = text:sub(at, at)
    if char == '"' then return table.concat(out), at + 1 end
    if char ~= "\\" then fail() end
    local kind = text:sub(at + 1, at + 1)
    if kind == "u" then
      local code = tonumber(text:match("^%x%x%x%x", at + 2) or fail(), 16)
      at = at + 6
      if code >= 0xD800 and code < 0xDC00 then
        local low = tonumber(text:match("^\\u(%x%x%x%x)", at) or fail(), 16)
        code, at = 0x10000 + (code - 0xD800) * 0x400 + low - 0xDC00, at + 6
      end
      out[#out + 1] = utf8(code)
    else
      out[#out + 1], at = ESCAPED[kind] or fail(), at + 2
    end
  end
end

local readValue
local function skip(text, at) return text:find("[^ \t\r\n]", at) or fail() end

local function readObject(text, at, depth)
  local made = {}
  at = skip(text, at + 1)
  if text:sub(at, at) == "}" then return made, at + 1 end
  while true do
    if text:sub(at, at) ~= '"' then fail() end
    local key
    key, at = readString(text, at + 1)
    at = skip(text, at)
    if text:sub(at, at) ~= ":" then fail() end
    made[key], at = readValue(text, skip(text, at + 1), depth)
    at = skip(text, at)
    local char = text:sub(at, at)
    if char == "}" then return made, at + 1 end
    if char ~= "," then fail() end
    at = skip(text, at + 1)
  end
end

local function readList(text, at, depth)
  local made = {}
  at = skip(text, at + 1)
  if text:sub(at, at) == "]" then return made, at + 1 end
  while true do
    made[#made + 1], at = readValue(text, at, depth)
    at = skip(text, at)
    local char = text:sub(at, at)
    if char == "]" then return made, at + 1 end
    if char ~= "," then fail() end
    at = skip(text, at + 1)
  end
end

local WORDS = { { "true", true }, { "false", false }, { "null", nil } }
function readValue(text, at, depth)
  if depth > MAX_DEPTH then fail() end
  local char = text:sub(at, at)
  if char == '"' then return readString(text, at + 1) end
  if char == "{" then return readObject(text, at, depth + 1) end
  if char == "[" then return readList(text, at, depth + 1) end
  for _, word in ipairs(WORDS) do
    if text:sub(at, at + #word[1] - 1) == word[1] then return word[2], at + #word[1] end
  end
  local number = text:match("^-?%d+%.?%d*[eE]?[+-]?%d*", at) or fail()
  return tonumber(number) or fail(), at + #number
end

function Import.read(pasted)
  local text = pasted:gsub("%s+", ""):gsub("^%a+://[^#]*#", "")
  local format, data = text:match("^BFF(%d+):([%w%+/%-_]+)=*$")
  if not format then return nil, "notABackup" end
  if tonumber(format) > FORMAT then return nil, "tooNew" end
  local packed = fromBase64(data)
  local json = packed and LibStub("LibDeflate"):DecompressDeflate(packed)
  if not json then return nil, "damaged" end
  local ok, content = pcall(readValue, json, 1, 0)
  if not ok or type(tableOr(content).crews) ~= "table" or not content.crews[1] then return nil, "damaged" end
  return content
end

local function numbered(value, depth)
  if type(value) ~= "table" then return value end
  local made = {}
  for key, item in pairs(value) do
    local number = type(key) == "string" and key:match("^%d+$") and tonumber(key)
    made[number or key] = depth > 1 and numbered(item, depth - 1) or item
  end
  return made
end

local function whoById(entries, field)
  if type(entries) ~= "table" then return nil end
  for _, entry in pairs(entries) do
    if type(entry) == "table" then entry[field], entry.g = entry.g, nil end
  end
  return entries
end

local function byGuid(characters)
  local made = {}
  for _, character in pairs(tableOr(characters)) do
    if type(character) == "table" and type(character.guid) == "string" then
      local professions = {}
      for i, each in ipairs(tableOr(character.professions)) do professions[i] = each end
      character.professions = next(professions) and professions or nil
      character.lastPlayed = character.lastPlayed or 0
      made[character.guid] = character
    end
  end
  return made
end

local function memberOf(record)
  record.characters = byGuid(record.characters)
  record.catches = whoById(numbered(record.catches, 1), "c")
  record.rares = whoById(numbered(record.rares, 1), "c")
  record.clears = numbered(record.clears, 1)
  if record.playTimes then record.playTimes = numbered(record.playTimes, 3) end
  record.left = record.left or nil
  return record
end

local function diaryOf(diary)
  if type(diary) ~= "table" then return nil end
  for _, field in ipairs({ "zones", "milestones" }) do
    for guid, days in pairs(tableOr(diary[field])) do diary[field][guid] = numbered(days, 1) end
  end
  for _, gone in pairs(tableOr(diary.left)) do gone.record = memberOf(tableOr(gone.record)) end
  return diary
end

local function goalsOf(goals)
  if type(goals) ~= "table" then return nil end
  goals.reached, goals.quiet = numbered(goals.reached, 2), numbered(goals.quiet, 2)
  goals.rareKills = whoById(numbered(goals.rareKills, 1), "character")
  goals.clears = numbered(goals.clears, 1)
  return goals
end

local function filled(into, from)
  if from == nil then return into end
  into = tableOr(into)
  for key, value in pairs(from) do if into[key] == nil then into[key] = value end end
  return into
end

local function earliestSteps(into, from)
  into = tableOr(into)
  for track, steps in pairs(tableOr(from)) do
    into[track] = tableOr(into[track])
    for step, time in pairs(steps) do
      local had = into[track][step]
      if type(had) ~= "number" or type(time) == "number" and time < had then into[track][step] = time end
    end
  end
  return into
end

local function indexOf(list, value)
  for i, item in ipairs(tableOr(list)) do if item == value then return i end end
  return nil
end

local function rulesetKey(db, ruleset)
  for key, entry in pairs(db.rulesets) do
    if type(entry) == "table" and entry.faction == ruleset.faction then
      for _, id in ipairs(tableOr(ruleset.servers)) do if indexOf(entry.serverIds, id) then return key end end
    end
  end
  local base = ruleset.realm and "realm:" .. ruleset.realm or ruleset.id and "mode:" .. ruleset.id or "default"
  return ruleset.faction and base ~= "default" and base .. ":" .. ruleset.faction or base
end

local function entryFor(db, ruleset)
  local key = rulesetKey(db, ruleset)
  local entry = tableOr(db.rulesets[key])
  db.rulesets[key] = entry
  filled(entry, { name = ruleset.name, realmName = ruleset.realm, recordId = ruleset.id, faction = ruleset.faction })
  entry.serverIds = entry.serverIds or tableOr(ruleset.servers)
  entry.crews, entry.left, entry.lastUsed = tableOr(entry.crews), tableOr(entry.left), tableOr(entry.lastUsed)
  return entry, key
end

local function heldId(db, entry, code)
  for _, list in ipairs({ entry.crews, entry.left }) do
    for _, id in ipairs(list) do
      if tableOr(tableOr(db.crews[id]).crew).code == code then return id end
    end
  end
  return nil
end

local function highestSpare(record)
  local highest = 0
  for _, spare in ipairs(tableOr(record.spares)) do highest = math.max(highest, tonumber(spare.i) or 0) end
  return highest
end

local function renamed(list, renumbered)
  local made = {}
  for id, value in pairs(tableOr(list)) do made[renumbered[id] or id] = value end
  return made
end

local function renumberSpares(slot, renumbered)
  if not next(tableOr(renumbered)) then return end
  for guid, list in pairs(tableOr(slot.spareItems)) do slot.spareItems[guid] = renamed(list, renumbered) end
  slot.spareWinners, slot.givenNames = renamed(slot.spareWinners, renumbered), renamed(slot.givenNames, renumbered)
end

local function filledByCharacter(into, from)
  into = tableOr(into)
  for guid, list in pairs(tableOr(from)) do into[guid] = filled(into[guid], numbered(list, 1)) end
  return into
end

local function mergeYou(ns, slot, me, now)
  local ledger = ns.Ledger.of(slot, function() return now end)
  local own = slot.records[slot.memberId]
  if not own then
    slot.records[me.id], slot.memberId = me, me.id
  elseif ledger:resolve(me.id) == slot.memberId then
    me.id = slot.memberId
    local merged, renumbered = ns.OwnCopies.merge(own, me)
    renumberSpares(slot, renumbered)
    merged.after, merged.version, merged.left = own.after, own.version, own.left
    slot.records[slot.memberId] = merged
  elseif me.version > ledger:version(me.id) then
    slot.removed[me.id] = nil
    slot.records[me.id], slot.movedTo = me, me.id
  else
    slot.movedTo = me.id
  end
end

local function restoreCrew(ns, db, saved, now, random)
  local code = ns.CrewCode.normalise(tostring(saved.code))
  if not code or type(tableOr(saved.me).id) ~= "string" then return nil end
  local entry, key = entryFor(db, tableOr(saved.ruleset))
  local me = memberOf(saved.me)
  local id = heldId(db, entry, code)
  local isNew = id == nil
  if isNew then
    repeat id = ns.Ledger.newMemberId(random) until db.crews[id] == nil
    db.crews[id] = { ruleset = key, memberId = me.id, records = {}, removed = {}, via = {}, heard = {}, crew = { code = code, joined = true } }
    local list = saved.left and entry.left or entry.crews
    list[#list + 1] = id
    db.crews[id].feed, db.crews[id].feedJoins = saved.feed, saved.feedJoins
    db.crews[id].playTimes = saved.playTimes and numbered(saved.playTimes, 3)
  end
  local slot = db.crews[id]
  slot.records, slot.removed = tableOr(slot.records), tableOr(slot.removed)
  mergeYou(ns, slot, me, now)
  slot.diary = ns.Diary.merge(slot.diary, diaryOf(saved.diary))
  local goals = goalsOf(saved.goals)
  if goals then
    slot.goals = tableOr(slot.goals)
    slot.goals.reached = earliestSteps(slot.goals.reached, goals.reached)
    slot.goals.quiet = earliestSteps(slot.goals.quiet, goals.quiet)
    slot.goals.rareKills = filled(slot.goals.rareKills, goals.rareKills)
    slot.goals.clears = filled(slot.goals.clears, goals.clears)
  end
  slot.label = slot.label or saved.label
  for memberId, who in pairs(tableOr(saved.removed)) do
    if not slot.records[memberId] then slot.removed[memberId] = slot.removed[memberId] or who end
  end
  slot.questMarks = filled(slot.questMarks, numbered(saved.questMarks, 2))
  slot.spareItems = filledByCharacter(slot.spareItems, saved.spareItems)
  for _, field in ipairs({ "givenNames", "spareWinners" }) do slot[field] = filled(slot[field], numbered(saved[field], 1)) end
  slot.nextSpare = math.max(slot.nextSpare or 1, saved.nextSpare or 1, highestSpare(me) + 1, highestSpare(slot.records[slot.memberId]) + 1)
  if not saved.left and indexOf(entry.crews, id) then
    for guid in pairs(tableOr(saved.characters)) do entry.lastUsed[guid] = entry.lastUsed[guid] or id end
  end
  return id, isNew
end

function Import.summary(content)
  local days, characters = {}, {}
  for _, crew in ipairs(content.crews) do
    for _, field in ipairs({ "zones", "milestones" }) do
      for _, texts in pairs(tableOr(tableOr(crew.diary)[field])) do for day in pairs(texts) do days[day] = true end end
    end
    for _, character in pairs(tableOr(tableOr(crew.me).characters)) do characters[character.guid] = character.name end
  end
  local count = 0
  for _ in pairs(days) do count = count + 1 end
  return { at = content.at, crews = #content.crews, days = count, characters = characters }
end

function Import.into(ns, db, content, now, random)
  local changed = ns.Ledger.copied(db)
  changed.crews, changed.rulesets = tableOr(changed.crews), tableOr(changed.rulesets)
  local result = { new = 0, merged = 0 }
  local ok = pcall(function()
    for _, saved in ipairs(ns.Ledger.copied(content.crews)) do
      local id, isNew = restoreCrew(ns, changed, saved, now, random)
      local outcome = id and (isNew and "new" or "merged") or fail()
      result[outcome] = result[outcome] + 1
    end
  end)
  if not ok then return nil, "damaged" end
  for key, value in pairs(changed) do db[key] = value end
  return result
end

return Import
