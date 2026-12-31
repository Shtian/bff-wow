local _, ns = ...

local Ledger = {}
Ledger.__index = Ledger
ns.Ledger = Ledger

local NEVER_HELD = 0
local ID_LENGTH = 8
local ID_ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789"

local CHARACTER_FIELDS = {
  "name", "lastName", "classFilename", "raceFile", "sex", "level", "xp", "maxXp", "zone", "deaths", "money", "professions",
}
local LOCATION_FIELDS = { "mapId", "x", "y", "instance" }

local STORED_AS = {
  professions = { store = ns.Professions.store, same = ns.Professions.same, keep = true },
  lastName = { store = function(value) return value end, same = function(a, b) return a == b end, keep = true },
}

local function stored(character, field, saved)
  local as = STORED_AS[field]
  if not as then return character[field] end
  local value = as.store(character[field])
  if value == nil and as.keep and saved then return saved[field] end
  return value
end

local function same(field, a, b)
  local as = STORED_AS[field]
  if as then return as.same(a, b) end
  return a == b
end

function Ledger.newMemberId(random)
  local chars = {}
  for i = 1, ID_LENGTH do
    local n = math.floor(random() * #ID_ALPHABET) + 1
    chars[i] = ID_ALPHABET:sub(n, n)
  end
  return table.concat(chars)
end

local function ranksAboveAsMain(a, b)
  if a.level ~= b.level then return a.level > b.level end
  if a.lastPlayed ~= b.lastPlayed then return a.lastPlayed > b.lastPlayed end
  return a.guid < b.guid
end

function Ledger.mainAmong(characters, chosen)
  local best
  for _, character in pairs(characters) do
    if character.guid == chosen then return character end
    if not best or ranksAboveAsMain(character, best) then best = character end
  end
  return best
end

local function settleMain(record)
  local main = Ledger.mainAmong(record.characters, record.main)
  record.main = main and main.guid
end

local function nobody() return false end

local function tableOr(value)
  return type(value) == "table" and value or {}
end

function Ledger.new(db, now, random, initialLogin, inChannel)
  db.memberId = db.memberId or Ledger.newMemberId(random)
  db.records = db.records or {}
  db.via = db.via or {}
  db.removed = db.removed or {}
  if initialLogin or not db.heard then db.heard = {} end
  return setmetatable({ db = db, now = now, channelHas = inChannel or nobody }, Ledger)
end

function Ledger.of(slot, now)
  local db = {
    memberId = slot.memberId,
    records = tableOr(slot.records),
    via = tableOr(slot.via),
    removed = tableOr(slot.removed),
    heard = tableOr(slot.heard),
  }
  return setmetatable({ db = db, now = now, channelHas = nobody }, Ledger)
end

function Ledger:memberId()
  return self.db.memberId
end

function Ledger:own()
  return self.db.records[self.db.memberId]
end

local function ownRecord(self)
  local record = self:own()
  if not record then
    record = { id = self.db.memberId, version = 0, characters = {} }
    self.db.records[record.id] = record
  end
  return record
end

local function bump(self, record)
  local now = self.now()
  record.version = math.max(now, record.version + 1)
  if record.reactions then ns.Reactions.prune(record.reactions, now) end
  if self.prune then self.prune(record, now) end
end

function Ledger:pruneWith(prune)
  self.prune = prune
end

function Ledger:changeOwn(change)
  local record = ownRecord(self)
  local changed = change(record)
  if changed then bump(self, record) end
  return changed
end

function Ledger:keepCharacters(keeps)
  if not self:own() then return false end
  return self:changeOwn(function(record)
    local dropped = false
    for guid in pairs(record.characters) do
      if not keeps(guid) then
        record.characters[guid] = nil
        dropped = true
      end
    end
    if dropped then settleMain(record) end
    return dropped
  end)
end

local function sameFullNameOnServer(a, b)
  local serverId = ns.Slots.serverIdOf(a.guid)
  return a.lastName ~= nil and serverId ~= nil
    and a.name == b.name and a.lastName == b.lastName and serverId == ns.Slots.serverIdOf(b.guid)
end

local function dropTakenName(record, character)
  for guid, other in pairs(record.characters) do
    if guid ~= character.guid and sameFullNameOnServer(character, other) then
      record.characters[guid] = nil
    end
  end
end

function Ledger:updateOwn(character)
  if type(character) ~= "table" or type(character.guid) ~= "string" then
    error("updateOwn: character.guid must be a string", 2)
  end

  local record = ownRecord(self)
  local saved = record.characters[character.guid]
  if self.playingGuid ~= character.guid then dropTakenName(record, character) end
  local changed = saved == nil or self.playingGuid ~= character.guid
  local fields = {}
  for _, field in ipairs(CHARACTER_FIELDS) do
    fields[field] = stored(character, field, saved)
    if saved and not same(field, saved[field], fields[field]) then changed = true end
  end
  self.playingGuid = character.guid
  if not changed then return false end

  local before = saved
  saved = { guid = character.guid }
  for _, field in ipairs(CHARACTER_FIELDS) do saved[field] = fields[field] end
  for _, field in ipairs(LOCATION_FIELDS) do saved[field] = before and before[field] end
  saved.lastPlayed = self.now()
  record.characters[character.guid] = saved
  settleMain(record)
  bump(self, record)
  return true, before
end

function Ledger:touch()
  local record = self:own()
  local saved = record and self.playingGuid and record.characters[self.playingGuid]
  if not saved then return false end
  saved.lastPlayed = self.now()
  bump(self, record)
  return true
end

local function round(value)
  return math.min(1, math.max(0, math.floor(value * 1000 + 0.5) / 1000))
end

function Ledger:locate(location)
  local record = self:own()
  local saved = record and self.playingGuid and record.characters[self.playingGuid]
  if not saved or type(location) ~= "table" then return false end

  local mapId, x, y, instance = location.mapId, location.x, location.y, location.instance
  local spot
  local hasSpot = type(mapId) == "number" and type(x) == "number" and type(y) == "number"
  if type(instance) == "string" and instance ~= "" then
    if hasSpot then
      spot = { mapId = mapId, x = round(x), y = round(y), instance = instance }
    else
      spot = { mapId = saved.mapId, x = saved.x, y = saved.y, instance = instance }
    end
  elseif hasSpot then
    spot = { mapId = mapId, x = round(x), y = round(y) }
  else
    return false
  end

  local changed = false
  for _, field in ipairs(LOCATION_FIELDS) do
    if saved[field] ~= spot[field] then
      saved[field] = spot[field]
      changed = true
    end
  end
  if changed then bump(self, record) end
  return changed
end

function Ledger:playing()
  return self.playingGuid
end

function Ledger:keepPlaying(guid)
  self.playingGuid = guid
end

local function ownCharacters(self)
  local record = self:own()
  return type(record) == "table" and tableOr(record.characters) or {}
end

function Ledger:characterGuids()
  local guids = {}
  for guid in pairs(ownCharacters(self)) do guids[#guids + 1] = guid end
  table.sort(guids)
  return guids
end

function Ledger:latestCharacter(serverIds)
  local latest
  for guid, character in pairs(ownCharacters(self)) do
    local onServer = serverIds == nil or serverIds[ns.Slots.serverIdOf(guid)] == true
    if onServer and type(character.lastPlayed) == "number"
      and (not latest or character.lastPlayed > latest.lastPlayed) then
      latest = character
    end
  end
  return latest
end

function Ledger:otherNames()
  local names = {}
  for id, record in pairs(self.db.records) do
    if id ~= self.db.memberId and type(record) == "table" and not record.left and not self.db.removed[id]
      and type(record.displayName) == "string" then
      names[#names + 1] = record.displayName
    end
  end
  table.sort(names, function(a, b)
    if a:lower() ~= b:lower() then return a:lower() < b:lower() end
    return a < b
  end)
  return names
end

local function othersServerIds(self)
  local ids = {}
  for id, record in pairs(self.db.records) do
    if id ~= self.db.memberId and type(record) == "table" then
      for guid in pairs(tableOr(record.characters)) do
        local serverId = ns.Slots.serverIdOf(guid)
        if serverId then ids[serverId] = true end
      end
    end
  end
  return ids
end

function Ledger:crewServerIds(now)
  local others = othersServerIds(self)
  if next(others) then return others end
  local own = self:own()
  local main = type(own) == "table" and type(own.characters) == "table" and ns.Roster.main(own, now)
  local serverId = main and ns.Slots.serverIdOf(main.guid)
  return serverId and { [serverId] = true } or {}
end

function Ledger:displayName()
  local record = self:own()
  return record and record.displayName
end

local function noteMembership(self, field, version)
  self.db[field] = math.max(self.db[field] or 0, version)
end

function Ledger:writeOwn(fields)
  if fields.left == false then noteMembership(self, "inCrewAt", self.now()) end
  local record = ownRecord(self)
  local changed = false
  for _, field in ipairs({ "displayName", "left", "main", "joinedAt", "bff", "look", "generation", "crewChat", "legacyPoints" }) do
    local value = fields[field]
    if value ~= nil and (value or nil) ~= record[field] then
      record[field] = value or nil
      changed = true
    end
  end
  if changed then bump(self, record) end
  return changed
end

function Ledger:setPlayTimes(summary)
  local record = self:own()
  if not record or ns.PlayTimes.same(record.playTimes, summary) then return false end
  record.playTimes = summary
  bump(self, record)
  return true
end

function Ledger:addReaction(key)
  local record = ownRecord(self)
  record.reactions = record.reactions or {}
  record.reactions[#record.reactions + 1] = ns.Reactions.item(key, self.now())
  bump(self, record)
end

function Ledger:tombstone()
  local record = ownRecord(self)
  return { id = record.id, version = record.version, displayName = record.displayName, left = true }
end

function Ledger:knowsOthers()
  for id in pairs(self.db.records) do
    if id ~= self.db.memberId then return true end
  end
  return false
end

function Ledger:needsKnownName()
  if next(self.db.removed) then return true end
  for id, record in pairs(self.db.records) do
    if id ~= self.db.memberId and not record.left then return true end
  end
  return false
end

function Ledger.copied(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for k, v in pairs(value) do result[k] = Ledger.copied(v) end
  return result
end

function Ledger:carryOwn(from)
  local source = from:own()
  if not source then return end
  self:changeOwn(function(record)
    for _, field in ipairs({ "displayName", "main", "look", "characters" }) do
      record[field] = Ledger.copied(source[field])
    end
    record.characters = record.characters or {}
    return true
  end)
end

function Ledger:highestGeneration()
  local highest, from = 0, nil
  for id, record in pairs(self.db.records) do
    local generation = record.generation or 0
    if id ~= self.db.memberId and not record.left and generation > highest then
      highest, from = generation, id
    end
  end
  return highest, from
end

function Ledger:remove(id)
  local record = self.db.records[id]
  if not record or id == self.db.memberId then return false end
  local someoneElse = not self:isYou(record) or nil
  self.db.removed[id] = { displayName = record.displayName, version = record.version, someoneElse = someoneElse }
  self.db.records[id] = nil
  self.db.heard[id] = nil
  self.db.via[id] = nil
  return true
end

function Ledger:noteRemovedCharacters(id, guids)
  self.db.removed[id].guids = guids
end

function Ledger:readd(id)
  if not self.db.removed[id] then return false end
  self.db.removed[id] = nil
  return true
end

function Ledger:isRemoved(id)
  return self.db.removed[id] ~= nil
end

function Ledger:removed()
  return pairs(self.db.removed)
end

function Ledger:via(id)
  return self.db.via[id]
end

function Ledger:record(id)
  return self.db.records[id]
end

function Ledger:version(id)
  local record = self.db.records[id] or self.db.removed[id]
  return record and record.version or 0
end

function Ledger:records()
  return pairs(self.db.records)
end

function Ledger:crewRecords()
  local records = {}
  for _, record in self:records() do
    if not record.left and not self:isYou(record) then records[#records + 1] = record end
  end
  return records
end

function Ledger:digest(limit, after, ask)
  local own = self:own()
  local versions, count = {}, 0
  local function add(id, version)
    if count < limit and versions[id] == nil then
      versions[id] = version
      count = count + 1
    end
  end
  if own then add(own.id, own.version) end
  local asked = {}
  for id in pairs(ask or {}) do asked[#asked + 1] = id end
  table.sort(asked)
  for _, id in ipairs(asked) do add(id, self:version(id)) end
  for id, removed in pairs(self.db.removed) do
    if self.db.catchingUp and not removed.someoneElse then versions[id] = NEVER_HELD end
  end

  local ids = {}
  for id, record in pairs(self.db.records) do
    if record ~= own then ids[#ids + 1] = id end
  end
  for id in pairs(self.db.removed) do ids[#ids + 1] = id end
  table.sort(ids)
  local start = 1
  if after then
    while start <= #ids and ids[start] <= after do start = start + 1 end
  end
  local last, partial = after, false
  for i = 0, #ids - 1 do
    local id = ids[(start - 1 + i) % #ids + 1]
    if versions[id] == nil then
      if count >= limit then
        partial = true
        break
      end
      add(id, self:version(id))
      last = id
    end
  end
  return versions, partial, last
end

local function isText(value) return type(value) == "string" end
local function isNumber(value) return type(value) == "number" end
local function isFraction(value) return isNumber(value) and value >= 0 and value <= 1 end
local function isCount(value) return isNumber(value) and value >= 0 and value == math.floor(value) end
local function isOptional(check)
  return function(value) return value == nil or check(value) end
end

local RECORD_SHAPE = {
  id = isText,
  version = isNumber,
  displayName = isOptional(isText),
  main = isOptional(isText),
  left = isOptional(function(value) return value == true end),
  joinedAt = isOptional(isNumber),
  bff = isOptional(isText),
  playTimes = isOptional(ns.PlayTimes.valid),
  card = isOptional(ns.CrewCard.valid),
  generation = isOptional(isCount),
  crewChat = isOptional(ns.CrewChat.valid),
  legacyPoints = isOptional(isCount),
  after = isOptional(isNumber),
  now = isOptional(isText),
  moved = isOptional(function(value) return type(value) == "table" end),
}
local CHARACTER_SHAPE = {
  guid = isText,
  name = isText,
  lastName = isOptional(isText),
  classFilename = isOptional(isText),
  level = isNumber,
  xp = isOptional(isNumber),
  maxXp = isOptional(isNumber),
  zone = isOptional(isText),
  deaths = isOptional(isNumber),
  money = isOptional(function(value) return isNumber(value) and value >= 0 end),
  mapId = isOptional(function(value) return isNumber(value) and value > 0 end),
  x = isOptional(isFraction),
  y = isOptional(isFraction),
  instance = isOptional(isText),
  lastPlayed = isNumber,
}

local function fits(value, shape)
  if type(value) ~= "table" then return false end
  for field, check in pairs(shape) do
    if not check(value[field]) then return false end
  end
  return true
end

local function wellFormed(record)
  if not fits(record, RECORD_SHAPE) then return false end
  if record.characters == nil then return true end
  if type(record.characters) ~= "table" then return false end
  for guid, character in pairs(record.characters) do
    if not fits(character, CHARACTER_SHAPE) or character.guid ~= guid then return false end
  end
  return true
end

function Ledger:merge(record, from)
  if not wellFormed(record) or record.id == self.db.memberId then return false end
  if record.now == self.db.memberId then self.db.removed[record.id] = nil end
  local removed = self.db.removed[record.id]
  if removed then
    removed.someoneElse = true
    if record.version > self:version(record.id) then removed.version = record.version end
    return false
  end
  if record.version <= self:version(record.id) then return false end
  if not record.characters then record.characters = {} end
  local before = self.db.records[record.id]
  self.db.records[record.id] = record
  self.db.via[record.id] = from ~= record.id and from or nil
  return true, before
end

function Ledger:loadedFromDisk()
  local own, now = self:own(), self.now()
  if not own or own.version >= now then return nil end
  self.db.gaps = ns.OwnCopies.noteGap(self.db.gaps or {}, own.version, now, self.db.sentVersion)
  self.loaded = Ledger.copied(own)
  return own.version
end

function Ledger:catchingUpFrom()
  return self.db.catchingUp
end

function Ledger:catchUpFrom(version)
  self.db.catchingUp = version
end

function Ledger:caughtUp()
  self.db.catchingUp = nil
end

function Ledger:sent(version)
  self.db.unsent = nil
  self.db.sentVersion = version
end

function Ledger:writtenElsewhere(version)
  local gap, isLatest = ns.OwnCopies.gapAt(self.db.gaps or {}, version)
  return gap, isLatest
end

function Ledger:takeIn(copy)
  if not wellFormed(copy) or copy.id ~= self.db.memberId then return nil end
  local gap, isLatest = self:writtenElsewhere(copy.version)
  local own = self:own()
  if not gap or not own then return nil end
  gap.after = copy.version
  self.db.unsent = nil
  if copy.left and copy.now then
    self.db.movedTo = copy.now
    return "moved"
  end
  if copy.left then
    noteMembership(self, "leftElsewhereAt", copy.version)
    return "left"
  end
  noteMembership(self, "inCrewAt", copy.version)
  copy.characters = copy.characters or {}
  local continues = type(copy.after) == "number" and copy.after >= gap.sent
  local base = isLatest and self.loaded or nil
  local merged, renumbered = ns.OwnCopies.merge(own, copy, base, continues)
  if self.loaded then self.loaded = ns.OwnCopies.merge(self.loaded, copy, base, continues) end
  merged.version = math.max(own.version, copy.version)
  self.db.records[own.id] = merged
  settleMain(merged)
  bump(self, merged)
  return "merged", own, renumbered
end

function Ledger:holdNewId()
  self.db.unsent = true
end

function Ledger:isNewId()
  return self.db.unsent == true
end

function Ledger:isYou(record)
  if type(record) ~= "table" or record.id == self.db.memberId or record.left then return false end
  if record.id == self.db.movedTo then return true end
  local own = ownCharacters(self)
  for guid in pairs(tableOr(record.characters)) do
    if own[guid] then return true end
  end
  return false
end

function Ledger:mergeYours(record, from)
  if not wellFormed(record) then return false end
  self.db.removed[record.id] = nil
  return (self:merge(record, from))
end

function Ledger:otherYou()
  local first
  for _, record in pairs(self.db.records) do
    if self:isYou(record) and (not first or ns.OwnCopies.joinedFirst(record, first)) then first = record end
  end
  return first
end

local function isNewestDecision(self, leftAt)
  return leftAt > (self.db.inCrewAt or 0)
end

local function leftWhereYouMoved(self)
  local seen = {}
  while self.db.movedTo and not seen[self.db.movedTo] do
    seen[self.db.movedTo] = true
    local record = self.db.records[self.db.movedTo]
    if not (record and record.left) then return false end
    if not record.now then
      self.db.movedTo = nil
      return isNewestDecision(self, record.version)
    end
    self.db.movedTo = record.now
  end
  return false
end

function Ledger:mayHaveLeft()
  return self.db.leftElsewhereAt ~= nil
end

function Ledger:leftElsewhere()
  local leftAt = self.db.leftElsewhereAt
  self.db.leftElsewhereAt = nil
  if leftAt and isNewestDecision(self, leftAt) then return true end
  return leftWhereYouMoved(self)
end

function Ledger:foldIn(other)
  local own, now = self:own(), self.now()
  local takesOver = other.id == self.db.movedTo or ns.OwnCopies.joinedFirst(other, own)
  local stays, goes = own, other
  if takesOver then stays, goes = other, own end
  local merged, renumbered = ns.OwnCopies.fold(stays, goes, own)
  local neverSent = takesOver and self.db.unsent
  self.db.records[stays.id] = merged
  self.db.records[goes.id] = not neverSent and {
    id = goes.id, version = math.max(now, goes.version + 1), displayName = goes.displayName,
    left = true, now = stays.id, moved = next(renumbered) and renumbered or nil, characters = {},
  } or nil
  self.db.via[stays.id], self.db.via[goes.id] = nil, nil
  self.db.heard[stays.id], self.db.heard[goes.id] = nil, nil
  self.db.movedTo, self.db.unsent = nil, nil
  if takesOver then
    self.db.memberId = stays.id
    self.db.sentVersion = stays.version
    self.db.gaps = ns.OwnCopies.noteGap({}, stays.version, now, stays.version)
    self.loaded = nil
  end
  settleMain(merged)
  bump(self, merged)
  return {
    before = own, copy = other, renumbered = takesOver and renumbered or {}, tookOver = takesOver,
    stays = stays.id, goes = goes.id, tombstone = self.db.records[goes.id],
  }
end

local function tombstoneOf(self, id)
  local record = self.db.records[id]
  return record and record.left and record.now and record or nil
end

function Ledger:resolve(id, spareId)
  local seen = {}
  local gone = tombstoneOf(self, id)
  while gone and not seen[id] do
    seen[id] = true
    local renumbered = spareId and gone.moved and gone.moved[spareId]
    if type(renumbered) == "number" then spareId = renumbered end
    id = gone.now
    gone = tombstoneOf(self, id)
  end
  return id, spareId
end

function Ledger:awaitsMerged(id)
  local gone = tombstoneOf(self, id)
  return gone ~= nil and self:version(self:resolve(id)) < gone.version
end

function Ledger:heard(id)
  if self:isRemoved(id) then return end
  self.db.heard[id] = self.now()
end

function Ledger:forgetHeardOutsideChannel()
  for id in pairs(self.db.heard) do
    if not self:inChannel(id) then self.db.heard[id] = nil end
  end
end

function Ledger:lastHeard(id)
  return self.db.heard[id]
end

-- WoW: on Forever the channel names a Character "First Last", while
-- UnitName's first value is the first name alone.
local function channelNames(character)
  local last = character.lastName
  if type(last) == "string" and last ~= "" then return character.name, character.name .. " " .. last end
  return character.name
end

local function matchesChannelName(character, channelName)
  local lower = channelName:lower()
  local own = character.name:lower()
  return own == lower or own == (lower:match("^(%S+)%s") or lower)
end

function Ledger:anyMemberNamed(listed)
  for id, record in pairs(self.db.records) do
    if id ~= self.db.memberId and not record.left then
      for _, character in pairs(record.characters) do
        for _, name in ipairs(listed) do
          if matchesChannelName(character, name) then return true end
        end
      end
    end
  end
  return false
end

local function isNamed(character, sender)
  local first, full = channelNames(character)
  return (full or first):lower() == sender
end

function Ledger:isKnownMembersCharacter(sender)
  local lower = sender:lower()
  for id, record in pairs(self.db.records) do
    if id ~= self.db.memberId and not self:isRemoved(id) then
      for _, character in pairs(record.characters) do
        if isNamed(character, lower) then return true end
      end
    end
  end
  return false
end

function Ledger:inChannel(id)
  local record = self.db.records[id]
  if not record then return false end
  for _, character in pairs(record.characters) do
    for _, name in ipairs({ channelNames(character) }) do
      if self.channelHas(name) then return true end
    end
  end
  return false
end

function Ledger.channelNamesOf(record)
  local seen, names = {}, {}
  for _, character in pairs(record.characters) do
    for _, name in ipairs({ channelNames(character) }) do
      local lower = name:lower()
      if not seen[lower] then
        seen[lower] = true
        names[#names + 1] = lower
      end
    end
  end
  table.sort(names)
  return names
end

function Ledger:wentAway(name)
  local any = false
  for id, record in pairs(self.db.records) do
    for _, character in pairs(record.characters) do
      if matchesChannelName(character, name) and self.db.heard[id] then
        self.db.heard[id] = nil
        any = true
      end
    end
  end
  return any
end
