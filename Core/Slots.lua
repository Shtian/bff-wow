local _, ns = ...

local Slots = {}
ns.Slots = Slots

local DEFAULT = "default"

local function nonEmpty(value)
  if type(value) == "string" and value ~= "" then return value end
  return nil
end

function Slots.facts(raw)
  if type(raw) ~= "table" then raw = {} end
  return {
    realmName = nonEmpty(raw.realmName),
    recordId = type(raw.recordId) == "number" and raw.recordId or nil,
    faction = nonEmpty(raw.faction),
    serverId = nonEmpty(raw.serverId),
    name = nonEmpty(raw.name),
    guid = nonEmpty(raw.guid),
    hardcore = raw.hardcore == true or nil,
  }
end

function Slots.serverIdOf(guid)
  return type(guid) == "string" and guid:match("^Player%-([^%-]+)%-") or nil
end

local function withFaction(base, faction)
  if not faction then return base end
  return base .. ":" .. faction
end

local function keyOf(facts)
  if facts.realmName then return withFaction("realm:" .. facts.realmName, facts.faction) end
  if facts.recordId then return withFaction("mode:" .. facts.recordId, facts.faction) end
  return DEFAULT
end

local function newSlotId(crews, random)
  while true do
    local id = ns.Ledger.newMemberId(random)
    if crews[id] == nil then return id end
  end
end

local function newSlot(db, key, random)
  local id = newSlotId(db.crews, random)
  db.crews[id] = { ruleset = key, memberId = id }
  return id, db.crews[id]
end

local function indexOf(list, value)
  for i, item in ipairs(type(list) == "table" and list or {}) do
    if item == value then return i end
  end
  return nil
end

local function holds(list, value)
  return indexOf(list, value) ~= nil
end

local function remove(list, value)
  local i = indexOf(list, value)
  if i then table.remove(list, i) end
  return i ~= nil
end

local function append(list, value)
  if not holds(list, value) then list[#list + 1] = value end
end

local function sortedKeys(map)
  local keys = {}
  for key in pairs(map) do keys[#keys + 1] = key end
  table.sort(keys)
  return keys
end

local function hasCrew(slot)
  return type(slot) == "table" and slot.crew ~= nil
end

local function tableOr(value)
  return type(value) == "table" and value or {}
end

local function otherEntry(rulesets, key, faction, matches)
  for _, other in ipairs(sortedKeys(rulesets)) do
    local entry = rulesets[other]
    if other ~= key and type(entry) == "table" and entry.faction == faction and matches(entry) then return other end
  end
  return nil
end

local function slotIdsOf(entry)
  local ids = {}
  for _, id in ipairs(tableOr(entry.crews)) do ids[#ids + 1] = id end
  for _, id in ipairs(tableOr(entry.left)) do ids[#ids + 1] = id end
  if entry.blank ~= nil then ids[#ids + 1] = entry.blank end
  return ids
end

local function retag(db, key)
  local entry = db.rulesets[key]
  if type(entry) ~= "table" then return end
  for _, id in ipairs(slotIdsOf(entry)) do
    local slot = db.crews[id]
    if type(slot) == "table" then slot.ruleset = key end
  end
end

local function swapEntries(db, from, to)
  db.rulesets[from], db.rulesets[to] = db.rulesets[to], db.rulesets[from]
  retag(db, from)
  retag(db, to)
end

local function repair(db, key, facts)
  local found = db.rulesets[key]
  if type(found) ~= "table" then found = nil end
  if found and holds(found.serverIds, facts.serverId) then return nil end
  local function byServerId(entry) return holds(entry.serverIds, facts.serverId) end
  local function byName(entry) return facts.name ~= nil and entry.name == facts.name end
  local from, by = otherEntry(db.rulesets, key, facts.faction, byServerId), "serverId"
  if not from and not found then from, by = otherEntry(db.rulesets, key, facts.faction, byName), "name" end
  if not from then
    if not found then db.rulesets[key] = {} end
    return nil
  end
  swapEntries(db, from, key)
  return { from = from, to = key, by = by, swapped = found ~= nil }
end

local function recordFacts(entry, facts)
  entry.recordId = facts.recordId or entry.recordId
  entry.name = facts.name or entry.name
  entry.realmName = facts.realmName or entry.realmName
  entry.faction = facts.faction
  if type(entry.serverIds) ~= "table" then entry.serverIds = {} end
  if facts.serverId and not holds(entry.serverIds, facts.serverId) then
    entry.serverIds[#entry.serverIds + 1] = facts.serverId
  end
end

local SLOT_KEYS = {
  "crew", "channelMoves", "joinFailure",
  "memberId", "records", "via", "removed", "heard",
  "feed", "feedJoins", "goals",
  "spareItems", "nextSpare", "spareNews", "spareWinners", "catchTypesTold",
  "paused", "playTimes", "stray",
}

local function migrate(db, random)
  if db.migrated then return end
  db.migrated = 1
  if type(db.crew) ~= "table" then return end
  local slot = {}
  for _, key in ipairs(SLOT_KEYS) do slot[key] = ns.Ledger.copied(db[key]) end
  local id = slot.memberId
  if type(id) ~= "string" or db.crews[id] ~= nil then id = newSlotId(db.crews, random) end
  db.crews[id] = slot
end

local function migrateEntry(db, entry)
  if type(entry.crews) == "table" then return end
  local active, left = entry.active, entry.left
  entry.active, entry.crews, entry.left, entry.lastUsed = nil, {}, {}, {}
  local slot = db.crews[active]
  if hasCrew(slot) then
    entry.crews[1] = active
    for _, guid in ipairs(ns.Ledger.of(slot):characterGuids()) do entry.lastUsed[guid] = active end
  elseif type(slot) == "table" then
    entry.blank = active
  end
  if type(db.crews[left]) == "table" then entry.left[1] = left end
end

local function shaped(db, entry)
  migrateEntry(db, entry)
  if type(entry.left) ~= "table" then entry.left = {} end
  if type(entry.lastUsed) ~= "table" then entry.lastUsed = {} end
  for _, list in ipairs({ entry.crews, entry.left }) do
    for i = #list, 1, -1 do
      if type(db.crews[list[i]]) ~= "table" then table.remove(list, i) end
    end
  end
  if entry.blank ~= nil and type(db.crews[entry.blank]) ~= "table" then entry.blank = nil end
  for guid, id in pairs(entry.lastUsed) do
    if id ~= false and not holds(entry.crews, id) then entry.lastUsed[guid] = false end
  end
  return entry
end

local function sharesServerId(entry, serverIds)
  for _, serverId in ipairs(serverIds) do
    if holds(entry.serverIds, serverId) then return true end
  end
  return false
end

function Slots.entryFor(db, raw, serverIds)
  local facts = Slots.facts(raw)
  if not (facts.realmName or facts.recordId) then return nil end
  local key = otherEntry(db.rulesets, nil, facts.faction, function(entry) return sharesServerId(entry, serverIds) end)
    or keyOf(facts)
  local entry = tableOr(db.rulesets[key])
  db.rulesets[key] = entry
  for _, field in ipairs({ "name", "realmName", "recordId", "faction" }) do
    if entry[field] == nil then entry[field] = facts[field] end
  end
  if type(entry.crews) ~= "table" and entry.active == nil then entry.crews = {} end
  entry.serverIds = tableOr(entry.serverIds)
  for _, serverId in ipairs(serverIds) do append(entry.serverIds, serverId) end
  return shaped(db, entry), key
end

function Slots.newId(crews, random)
  return newSlotId(crews, random)
end

function Slots.placeIn(db, entry, key, id)
  append(db.crews[id].crew.left and entry.left or entry.crews, id)
  db.crews[id].ruleset = key
end

local function shapeAll(db)
  for _, entry in pairs(db.rulesets) do
    if type(entry) == "table" then shaped(db, entry) end
  end
end

local function unplacedIds(db)
  local ids = {}
  for _, id in ipairs(sortedKeys(db.crews)) do
    local slot = db.crews[id]
    if type(slot) == "table" and slot.ruleset == nil then ids[#ids + 1] = id end
  end
  return ids
end

local function placeable(slot, key, facts, now)
  if facts.serverId then return ns.Ledger.of(slot):crewServerIds(now)[facts.serverId] == true, true end
  return key == DEFAULT, false
end

local function keepDiary(slot, from)
  if type(from) == "table" and type(from.diary) == "table" then
    slot.diary = ns.Diary.merge(slot.diary, from.diary)
  end
end

local function dropBlank(db, entry)
  local blank = db.crews[entry.blank]
  if entry.blank ~= nil then db.crews[entry.blank] = nil end
  entry.blank = nil
  return blank
end

local function forget(entry, id)
  for guid, used in pairs(entry.lastUsed) do
    if used == id then entry.lastUsed[guid] = false end
  end
end

local function place(db, key, id)
  local entry = db.rulesets[key]
  local slot = db.crews[id]
  keepDiary(slot, dropBlank(db, entry))
  append(entry.crews, id)
  slot.ruleset, slot.provisional = key, nil
  return slot
end

local function placeByServerId(db, key, facts, now)
  if #db.rulesets[key].crews > 0 then return false end
  for _, id in ipairs(unplacedIds(db)) do
    local places, provisional = placeable(db.crews[id], key, facts, now)
    if places then
      place(db, key, id).provisional = provisional or nil
      return true
    end
  end
  return false
end

local function chosen(entry, guid)
  local used = guid and entry.lastUsed[guid]
  if used then return used end
  if used == nil and #entry.crews == 1 then return entry.crews[1] end
  return nil
end

function Slots.find(db, facts)
  facts = Slots.facts(facts)
  local entry = tableOr(db.rulesets)[keyOf(facts)]
  if type(entry) ~= "table" then return nil end
  local id = chosen(entry, facts.guid) or entry.blank
  return tableOr(db.crews)[id]
end

local function baseOf(key, entry)
  local faction = entry.faction
  if not faction then return key end
  local suffix = ":" .. faction
  return key:sub(-#suffix) == suffix and key:sub(1, -#suffix - 1) or key
end

local function latestName(slot, serverIds)
  local latest = ns.Ledger.of(slot):latestCharacter(serverIds)
  return latest and latest.name
end

local function otherCrews(db, key)
  local list = {}
  for _, other in ipairs(sortedKeys(db.rulesets)) do
    local entry = db.rulesets[other]
    for _, id in ipairs(other ~= key and type(entry) == "table" and tableOr(entry.crews) or {}) do
      local slot = db.crews[id]
      if hasCrew(slot) then list[#list + 1] = { key = other, entry = entry, id = id, slot = slot } end
    end
  end
  return list
end

local function firstPerRuleset(list)
  local seen, firsts = {}, {}
  for _, other in ipairs(list) do
    if not seen[other.key] then
      seen[other.key] = true
      firsts[#firsts + 1] = other
    end
  end
  return firsts
end

local function offered(db, key)
  local current = db.rulesets[key]
  local base = baseOf(key, current)
  for _, other in ipairs(otherCrews(db, key)) do
    if other.slot.provisional and other.entry.faction ~= current.faction and baseOf(other.key, other.entry) == base then
      return other
    end
  end
  return nil
end

local function serverIdsElsewhere(db, key)
  local ids = {}
  for other, entry in pairs(db.rulesets) do
    if other ~= key and type(entry) == "table" then
      for _, id in ipairs(tableOr(entry.serverIds)) do ids[id] = true end
    end
  end
  for _, id in ipairs(tableOr(db.rulesets[key].serverIds)) do ids[id] = nil end
  return ids
end

local function reachableServerIds(db, key, slot, now)
  local ledger = ns.Ledger.of(slot)
  local elsewhere = serverIdsElsewhere(db, key)
  local reachable = {}
  for serverId in pairs(ledger:crewServerIds(now)) do
    for _, guid in ipairs(ledger:characterGuids()) do
      if elsewhere[serverId] and Slots.serverIdOf(guid) == serverId then reachable[serverId] = true end
    end
  end
  return reachable
end

local function waitingId(db, code)
  for _, id in ipairs(unplacedIds(db)) do
    local slot = db.crews[id]
    if hasCrew(slot) and (code == nil or slot.crew.code == code) then return id end
  end
  return nil
end

local function waitingCrew(db, key, now)
  local id = waitingId(db)
  if not id then return nil end
  local slot = db.crews[id]
  return id, slot, reachableServerIds(db, key, slot, now)
end

local function dropSameCode(db, entry, code, into)
  local dropped = false
  for _, list in ipairs({ entry.crews, entry.left }) do
    for i = #list, 1, -1 do
      local crew = db.crews[list[i]].crew
      if type(crew) == "table" and crew.code == code then
        forget(entry, list[i])
        keepDiary(into, db.crews[list[i]])
        db.crews[list[i]] = nil
        table.remove(list, i)
        dropped = true
      end
    end
  end
  return dropped
end

local function askedAbout(db, key, now)
  local id, _, serverIds = waitingCrew(db, key, now)
  if not id or next(serverIds) or db.rulesets[key].declined then return nil end
  return id
end

local function crewAt(entry, slot)
  return { name = entry.name or entry.realmName, faction = entry.faction, character = latestName(slot) }
end

local Entry = {}
Entry.__index = Entry

function Entry:slot(id)
  return self.db.crews[id]
end

function Entry:ledger(id)
  return ns.Ledger.of(self.db.crews[id], self.now)
end

function Entry:rename(name)
  if not name or self.entry.name == name then return false end
  self.entry.name = name
  return true
end

function Entry:isHardcore()
  local name = self.entry.name
  return self.hardcore or (name ~= nil and name:lower():find("hardcore", 1, true) ~= nil)
end

function Entry:blank()
  local entry = self.entry
  if entry.blank == nil then entry.blank = newSlot(self.db, self.key, self.random) end
  return entry.blank, self.db.crews[entry.blank]
end

function Entry:use(id, guid)
  if guid and holds(self.entry.crews, id) then self.entry.lastUsed[guid] = id end
  return self.db.crews[id]
end

function Slots.open(db, facts, random, now)
  if type(db.crews) ~= "table" then db.crews = {} end
  if type(db.rulesets) ~= "table" then db.rulesets = {} end
  migrate(db, random)
  shapeAll(db)
  local key = keyOf(facts)
  local repaired = repair(db, key, facts)
  local entry = shaped(db, db.rulesets[key])
  recordFacts(entry, facts)
  local opened = setmetatable({ db = db, key = key, entry = entry, random = random, now = now }, Entry)
  opened.repaired = repaired
  opened.hardcore = facts.hardcore == true
  opened.placed = placeByServerId(db, key, facts, now())
  local id = chosen(entry, facts.guid)
  if id then
    opened:use(id, facts.guid)
  else
    id = opened:blank()
  end
  opened.openedId = id
  return opened
end

function Entry:adopt(id, guid)
  if self.entry.blank == id then self.entry.blank = nil end
  append(self.entry.crews, id)
  return self:use(id, guid)
end

function Entry:withCode(code)
  local entry = self.entry
  for _, list in ipairs({ entry.crews, entry.left }) do
    for _, id in ipairs(list) do
      local crew = self.db.crews[id].crew
      if type(crew) == "table" and crew.code == code then return id, list == entry.left end
    end
  end
  return nil
end

function Entry:leave(id)
  local entry = self.entry
  remove(entry.crews, id)
  remove(entry.left, id)
  table.insert(entry.left, 1, id)
  forget(entry, id)
  local dropped = dropBlank(self.db, entry)
  local blankId, blank = self:blank()
  keepDiary(blank, dropped)
  return blankId, blank
end

function Entry:moveIntoCrew(id)
  keepDiary(self.db.crews[id], dropBlank(self.db, self.entry))
end

function Entry:rejoin(id, guid)
  if not remove(self.entry.left, id) then return nil end
  self:moveIntoCrew(id)
  append(self.entry.crews, id)
  return self:use(id, guid)
end

function Entry:delete(id)
  if not remove(self.entry.left, id) then return false end
  self.db.crews[id] = nil
  return true
end

function Entry:eachSaved(visit)
  for _, slot in pairs(self.db.crews) do
    if type(slot) == "table" then visit(slot) end
  end
end

function Entry:ids()
  local crews, left = {}, {}
  for i, id in ipairs(self.entry.crews) do crews[i] = id end
  for i, id in ipairs(self.entry.left) do left[i] = id end
  return crews, left
end

function Entry:leaveOtherSlots(guid)
  if self.leftOtherSlotsAs == guid then return end
  self.leftOtherSlotsAs = guid
  for _, id in ipairs(sortedKeys(self.db.crews)) do
    local slot = self.db.crews[id]
    if type(slot) == "table" and slot.ruleset ~= self.key then
      ns.Ledger.of(slot, self.now):keepCharacters(function(other) return other ~= guid end)
    end
  end
end

function Entry:waiting()
  return waitingId(self.db) ~= nil
end

function Entry:waitingWithCode(code)
  return waitingId(self.db, code)
end

function Entry:placeWaiting(id, guid)
  local slot = self.db.crews[id]
  local replaced = dropSameCode(self.db, self.entry, slot.crew.code, slot)
  place(self.db, self.key, id)
  return self:use(id, guid), replaced
end

function Entry:elsewhere()
  local db, key, now = self.db, self.key, self.now()
  local crews = {}
  local offer = offered(db, key)
  for _, other in ipairs(firstPerRuleset(otherCrews(db, key))) do
    crews[#crews + 1] = crewAt(other.entry, other.slot)
  end
  local id, slot, serverIds = waitingCrew(db, key, now)
  if id and next(serverIds) then crews[#crews + 1] = { character = latestName(slot, serverIds) } end
  return {
    crews = crews,
    ask = askedAbout(db, key, now) ~= nil or nil,
    offer = offer and crewAt(offer.entry, offer.slot) or nil,
  }
end

function Entry:placeHere(guid)
  local id = askedAbout(self.db, self.key, self.now())
  if not id then return nil end
  return (self:placeWaiting(id, guid)), id
end

function Entry:decline()
  if not askedAbout(self.db, self.key, self.now()) then return false end
  self.entry.declined = true
  return true
end

function Entry:bringHere(guid)
  local from = offered(self.db, self.key)
  if not from then return nil end
  remove(from.entry.crews, from.id)
  forget(from.entry, from.id)
  place(self.db, self.key, from.id)
  return self:use(from.id, guid), from.id
end
