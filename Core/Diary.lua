local _, ns = ...

local Diary = {}
Diary.__index = Diary
ns.Diary = Diary

local copied = ns.Ledger.copied

local DAY = 24 * 60 * 60
local MAX_ZONES_A_DAY = 20
local LARGEST_COUNT = 2 ^ 31 - 1
local ZONE = "^(%d+):(%d+)$"
local DEATHS = "^death:(%d+)$"
local MILESTONE_SHAPES = { "^%a+:%d+$", "^%a+:%d+:%d+$" }

local KEPT_OF_MEMBER = { "id", "displayName", "main", "look", "legacyPoints" }
local KEPT_OF_CHARACTER = {
  "guid", "name", "lastName", "classFilename", "raceFile", "sex", "level", "xp", "maxXp", "deaths", "professions",
}

local MILESTONES = {
  ding = { "level", "level" },
  maxLevel = { "level", "level" },
  death = { "death", "count" },
  newCharacter = { "new", "level" },
  newProfession = { "learned", "skillLine" },
  professionSkill = { "rank", "skillLine", "milestone" },
  professionMaxed = { "maxed", "skillLine" },
}

local function tableOr(value)
  return type(value) == "table" and value or {}
end

local function isCount(value)
  return type(value) == "number" and value >= 0 and value <= LARGEST_COUNT and value == math.floor(value)
end

local function numberedKeys(list)
  local keys = {}
  for key in pairs(tableOr(list)) do
    if type(key) == "number" then keys[#keys + 1] = key end
  end
  table.sort(keys)
  return keys
end

local function dayOf(time)
  local day = type(time) == "number" and math.floor(time / DAY)
  return isCount(day) and day or nil
end

function Diary.new(options)
  return setmetatable({
    slot = options.slot,
    ledger = options.ledger,
    on = options.on,
    zoneOf = options.zoneOf or function() return nil end,
  }, Diary)
end

local function tableAt(parent, key)
  if type(parent[key]) ~= "table" then parent[key] = {} end
  return parent[key]
end

local function area(self, name)
  return tableAt(tableAt(self.slot, "diary"), name)
end

local function peek(self, name)
  return tableOr(tableOr(self.slot.diary)[name])
end

local function textOf(self, name, guid, day)
  local text = tableOr(peek(self, name)[guid])[day]
  return type(text) == "string" and text or ""
end

local function write(self, name, guid, day, text)
  tableAt(area(self, name), guid)[day] = text
end

local function withItem(text, item)
  return text == "" and item or text .. "," .. item
end

local function has(text, part)
  return ("," .. text .. ","):find("," .. part, 1, true) ~= nil
end

local function itemCount(text)
  if text == "" then return 0 end
  return select(2, text:gsub(",", "")) + 1
end

function Diary:zone(guid, time, mapId, level)
  local day = dayOf(time)
  if not (self.on() and type(guid) == "string" and day and isCount(mapId) and isCount(level)) then return end
  local zone = self.zoneOf(mapId)
  if not isCount(zone) then return end
  local text = textOf(self, "zones", guid, day)
  if has(text, ("%d:"):format(zone)) or itemCount(text) >= MAX_ZONES_A_DAY then return end
  write(self, "zones", guid, day, withItem(text, ("%d:%d"):format(zone, level)))
end

local function milestoneOf(entry)
  local shape = MILESTONES[entry.kind]
  if not shape then return nil end
  local parts = { shape[1] }
  for i = 2, #shape do
    local value = entry[shape[i]]
    if not isCount(value) then return nil end
    parts[i] = ("%d"):format(value)
  end
  return table.concat(parts, ":")
end

local function withDeaths(text, item)
  local before, deaths, after = ("," .. text .. ","):match("^(.*,)death:(%d+)(,.*)$")
  if not deaths then return withItem(text, item) end
  local total = tonumber(deaths) + tonumber(item:match(DEATHS))
  return (before .. ("death:%d"):format(total) .. after):sub(2, -2)
end

local function withMilestone(text, item)
  if item:match(DEATHS) then return withDeaths(text, item) end
  if has(text, item .. ",") then return text end
  return withItem(text, item)
end

function Diary:entries(entries)
  if not self.on() then return end
  for _, listed in ipairs(entries) do
    local entry = tableOr(listed)
    local day, milestone = dayOf(entry.time), milestoneOf(entry)
    if day and milestone and type(entry.guid) == "string" then
      write(self, "milestones", entry.guid, day, withMilestone(textOf(self, "milestones", entry.guid, day), milestone))
    end
  end
end

function Diary:clear(name, time, guids)
  local day = dayOf(time)
  if not (self.on() and day) then return end
  local clears = area(self, "clears")
  clears[#clears + 1] = { d = day, n = name, p = guids }
end

local function firstsByDay(list, ...)
  local firsts = {}
  for key, entry in pairs(tableOr(list)) do
    local day = dayOf(tableOr(entry).t)
    if day then
      firsts[key] = { d = day }
      for _, field in ipairs({ ... }) do firsts[key][field] = copied(entry[field]) end
    end
  end
  return firsts
end

local function keptOf(record)
  local kept = {
    characters = {},
    joined = dayOf(record.joinedAt),
    catches = firstsByDay(record.catches, "n", "c"),
    rares = firstsByDay(record.rares, "n", "c"),
    clears = firstsByDay(record.clears, "m"),
  }
  for _, field in ipairs(KEPT_OF_MEMBER) do kept[field] = copied(record[field]) end
  for guid, character in pairs(record.characters) do
    local saved = {}
    for _, field in ipairs(KEPT_OF_CHARACTER) do saved[field] = copied(character[field]) end
    kept.characters[guid] = saved
  end
  return kept
end

local function charactersLeft(kept)
  return tableOr(tableOr(tableOr(kept).record).characters)
end

local function isMentioned(self, guid)
  if peek(self, "zones")[guid] or peek(self, "milestones")[guid] then return true end
  for _, clear in pairs(peek(self, "clears")) do
    for _, other in pairs(tableOr(tableOr(clear).p)) do
      if other == guid then return true end
    end
  end
  return false
end

local function noteFormerCharacters(self, id, had, characters)
  for guid in pairs(had) do
    if not characters[guid] and isMentioned(self, guid) then area(self, "former")[guid] = id end
  end
end

local function mapped(list, change)
  local kept = {}
  for _, key in ipairs(numberedKeys(list)) do
    local value = change(list[key])
    if value ~= nil then kept[#kept + 1] = value end
  end
  return kept
end

local function changeCredits(kept, change)
  for _, clear in pairs(tableOr(tableOr(tableOr(kept).record).clears)) do
    if type(tableOr(clear).m) == "table" then clear.m = mapped(clear.m, change) end
  end
end

local function memberLeft(self, record, time)
  local day = dayOf(time)
  if self.ledger:isYou(record) then return end
  if self.on() and day then
    local kept = { d = day, record = keptOf(record) }
    changeCredits(kept, function(id) return not self.ledger:isRemoved(id) and id or nil end)
    area(self, "left")[record.id] = kept
  else
    noteFormerCharacters(self, record.id, record.characters, {})
  end
end

local function sharesCharacter(guids, characters)
  for guid in pairs(characters) do
    if guids[guid] then return true end
  end
  return false
end

local function earlierIds(self, record)
  local former, ids = peek(self, "former"), {}
  for guid in pairs(record.characters) do
    if type(former[guid]) == "string" then ids[former[guid]] = true end
  end
  for id, kept in pairs(peek(self, "left")) do
    if sharesCharacter(record.characters, charactersLeft(kept)) then ids[id] = true end
  end
  ids[record.id] = nil
  return ids
end

local function dropCopy(self, id, record)
  local left = peek(self, "left")
  noteFormerCharacters(self, record.id, charactersLeft(left[id]), record.characters)
  left[id] = nil
end

local function takeOver(self, ids, record)
  local former = peek(self, "former")
  for guid, owner in pairs(former) do
    if ids[owner] then former[guid] = record.id end
  end
  for id in pairs(ids) do dropCopy(self, id, record) end
  for _, kept in pairs(peek(self, "left")) do
    changeCredits(kept, function(id) return ids[id] and record.id or id end)
  end
end

local function memberHere(self, before, record)
  noteFormerCharacters(self, record.id, tableOr(tableOr(before).characters), record.characters)
  dropCopy(self, record.id, record)
  local ids = earlierIds(self, record)
  if next(ids) then takeOver(self, ids, record) end
  local former = peek(self, "former")
  for guid in pairs(record.characters) do former[guid] = nil end
end

local function sameSpot(a, b)
  return a.lastPlayed == b.lastPlayed and a.mapId == b.mapId and a.x == b.x and a.y == b.y and a.instance == b.instance
end

local function latestPlayed(characters)
  local latest
  for _, character in pairs(characters) do
    if not latest or character.lastPlayed > latest.lastPlayed then latest = character end
  end
  return latest
end

local function isSinceDeleted(self, time)
  local deletedAt = self.slot.diaryDeletedAt
  return type(deletedAt) ~= "number" or time >= deletedAt
end

local function spots(self, before, record, flying)
  local inTheAir = flying and latestPlayed(record.characters)
  local had = tableOr(tableOr(before).characters)
  for guid, character in pairs(record.characters) do
    local news = not (had[guid] and sameSpot(had[guid], character))
    local worthNoting = news and isSinceDeleted(self, character.lastPlayed)
    if worthNoting and character ~= inTheAir and not character.instance then
      self:zone(guid, character.lastPlayed, character.mapId, character.level)
    end
  end
end

function Diary:recordChanged(before, record, flying)
  if record.left and not record.now then
    if before and not before.left then memberLeft(self, before, record.version) end
    return
  end
  memberHere(self, before, record)
  spots(self, before, record, flying)
end

local function isHeld(self, guid)
  for _, record in self.ledger:records() do
    if not record.left and record.characters[guid] then return true end
  end
  return false
end

local function forgetCopies(self, id, theirs)
  local left = peek(self, "left")
  for leftId, kept in pairs(left) do
    local characters = charactersLeft(kept)
    if leftId == id or sharesCharacter(theirs, characters) then
      for guid in pairs(characters) do theirs[guid] = true end
      left[leftId] = nil
    end
  end
end

local function forget(self, guids)
  for guid in pairs(guids) do
    peek(self, "zones")[guid], peek(self, "milestones")[guid], peek(self, "former")[guid] = nil, nil, nil
  end
  for _, clear in pairs(peek(self, "clears")) do
    if type(tableOr(clear).p) == "table" then
      clear.p = mapped(clear.p, function(guid) return not guids[guid] and guid or nil end)
    end
  end
end

function Diary:memberRemoved(id, record)
  local theirs = {}
  for guid in pairs(record.characters) do theirs[guid] = true end
  for guid, owner in pairs(peek(self, "former")) do
    if self.ledger:resolve(owner) == id then theirs[guid] = true end
  end
  forgetCopies(self, id, theirs)
  for _, kept in pairs(peek(self, "left")) do
    changeCredits(kept, function(memberId) return self.ledger:resolve(memberId) ~= id and memberId or nil end)
  end
  for guid in pairs(theirs) do
    if isHeld(self, guid) then theirs[guid] = nil end
  end
  forget(self, theirs)
  return theirs
end

local function mainsOf(self, members)
  local guids = {}
  for memberId in pairs(members) do
    local record = self.ledger:record((self.ledger:resolve(memberId)))
    local main = record and not record.left and ns.Ledger.mainAmong(record.characters, record.main)
    if main then guids[main.guid] = true end
  end
  local list = {}
  for guid in pairs(guids) do list[#list + 1] = guid end
  table.sort(list)
  return list
end

local function firstClears(self)
  local list = {}
  for name, clear in pairs(ns.Clears.collect({ self.ledger:own() })) do
    list[#list + 1] = { name = name, time = clear.time, members = clear.members }
  end
  table.sort(list, function(a, b)
    if a.time ~= b.time then return a.time < b.time end
    return a.name < b.name
  end)
  for _, clear in ipairs(list) do self:clear(clear.name, clear.time, mainsOf(self, clear.members)) end
end

local function noteOwners(self, feedEntries)
  for _, listed in ipairs(feedEntries) do
    local entry = tableOr(listed)
    if type(entry.guid) == "string" and type(entry.memberId) == "string" and not isHeld(self, entry.guid) then
      noteFormerCharacters(self, entry.memberId, { [entry.guid] = true }, {})
    end
  end
end

function Diary:begin(feedEntries)
  if self.slot.diaryFilled then return end
  self.slot.diaryFilled = true
  if not self.on() then return end
  for _, record in self.ledger:records() do
    if not record.left then spots(self, nil, record) end
  end
  self:entries(feedEntries)
  noteOwners(self, feedEntries)
  firstClears(self)
end

function Diary.erase(slot, now)
  slot.diary, slot.diaryFilled, slot.diaryDeletedAt = nil, true, now
end

local function eachItem(texts, visit)
  for _, text in ipairs(texts) do
    for item in text:gmatch("[^,]+") do visit(item) end
  end
end

local function joinedZones(texts)
  local order, levels = {}, {}
  eachItem(texts, function(item)
    local zone, level = item:match(ZONE)
    if not zone then return end
    if not levels[zone] then order[#order + 1] = zone end
    levels[zone] = math.min(levels[zone] or LARGEST_COUNT, tonumber(level))
  end)
  local items = {}
  for i, zone in ipairs(order) do items[i] = ("%s:%d"):format(zone, levels[zone]) end
  return table.concat(items, ",")
end

local function isMilestone(item)
  return item:match(MILESTONE_SHAPES[1]) ~= nil or item:match(MILESTONE_SHAPES[2]) ~= nil
end

local function joinedMilestones(texts)
  local items, held, deathsAt, deaths = {}, {}, nil, 0
  eachItem(texts, function(item)
    local count = item:match(DEATHS)
    if count then
      deaths = math.max(deaths, tonumber(count))
      deathsAt = deathsAt or #items + 1
      items[deathsAt] = ("death:%d"):format(deaths)
    elseif isMilestone(item) and not held[item] then
      held[item] = true
      items[#items + 1] = item
    end
  end)
  return table.concat(items, ",")
end

local function textsByDay(areas)
  local byGuid = {}
  for _, characters in ipairs(areas) do
    for guid, days in pairs(tableOr(characters)) do
      if type(guid) == "string" then
        for day, text in pairs(tableOr(days)) do
          if isCount(day) and type(text) == "string" then
            local texts = tableAt(tableAt(byGuid, guid), day)
            texts[#texts + 1] = text
          end
        end
      end
    end
  end
  return byGuid
end

local function mergedDays(areas, join)
  local merged = {}
  for guid, days in pairs(textsByDay(areas)) do
    for day, texts in pairs(days) do
      local text = join(texts)
      if text ~= "" then tableAt(merged, guid)[day] = text end
    end
  end
  return merged
end

local function clearsIn(list)
  local clears = {}
  for _, key in ipairs(numberedKeys(list)) do
    local clear = tableOr(list[key])
    if isCount(clear.d) and type(clear.n) == "string" and type(clear.p) == "table" then
      local party = {}
      for _, at in ipairs(numberedKeys(clear.p)) do
        if type(clear.p[at]) == "string" then party[#party + 1] = clear.p[at] end
      end
      clears[#clears + 1] = { d = clear.d, n = clear.n, p = party }
    end
  end
  return clears
end

local function clearKey(clear)
  local party = copied(clear.p)
  table.sort(party)
  return ("%d|%s|%s"):format(clear.d, clear.n, table.concat(party, ","))
end

local function mergedClears(a, b)
  local merged, unmatched = {}, {}
  for _, clear in ipairs(clearsIn(a)) do
    local key = clearKey(clear)
    unmatched[key] = (unmatched[key] or 0) + 1
    merged[#merged + 1] = clear
  end
  for _, clear in ipairs(clearsIn(b)) do
    local key = clearKey(clear)
    if (unmatched[key] or 0) > 0 then
      unmatched[key] = unmatched[key] - 1
    else
      merged[#merged + 1] = clear
    end
  end
  local place = {}
  for i, clear in ipairs(merged) do place[clear] = i end
  table.sort(merged, function(x, y)
    if x.d ~= y.d then return x.d < y.d end
    return place[x] < place[y]
  end)
  return merged
end

local function mergedLeft(areas)
  local merged = {}
  for _, left in ipairs(areas) do
    for id, kept in pairs(tableOr(left)) do
      local valid = type(id) == "string" and isCount(tableOr(kept).d) and type(tableOr(kept.record).characters) == "table"
      if valid and not (merged[id] and merged[id].d >= kept.d) then
        merged[id] = { d = kept.d, record = copied(kept.record) }
      end
    end
  end
  return merged
end

local function mergedFormer(areas)
  local merged = {}
  for _, former in ipairs(areas) do
    for guid, id in pairs(tableOr(former)) do
      if type(guid) == "string" and type(id) == "string" then merged[guid] = merged[guid] or id end
    end
  end
  return merged
end

function Diary.merge(a, b)
  a, b = tableOr(a), tableOr(b)
  return {
    zones = mergedDays({ a.zones or false, b.zones or false }, joinedZones),
    milestones = mergedDays({ a.milestones or false, b.milestones or false }, joinedMilestones),
    clears = mergedClears(a.clears, b.clears),
    left = mergedLeft({ a.left or false, b.left or false }),
    former = mergedFormer({ a.former or false, b.former or false }),
  }
end

function Diary:saved()
  return Diary.merge(self.slot.diary, nil)
end

local function countItems(characters)
  local count = 0
  for _, days in pairs(characters) do
    for _, text in pairs(days) do count = count + itemCount(text) end
  end
  return count
end

function Diary.counts(saved)
  local left = 0
  for _ in pairs(saved.left) do left = left + 1 end
  return { zones = countItems(saved.zones), milestones = countItems(saved.milestones), clears = #saved.clears, left = left }
end
