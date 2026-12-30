local _, ns = ...

local Roster = {}
ns.Roster = Roster

local ONLINE_FOR = 12 * 60
Roster.ONLINE_FOR = ONLINE_FOR
local HIDE_AFTER = 30 * 24 * 60 * 60
Roster.HIDE_AFTER = HIDE_AFTER
local CAN_PLAY = 3
Roster.CAN_PLAY = CAN_PLAY

local function mostRecentFirst(a, b)
  if a.lastPlayed ~= b.lastPlayed then return a.lastPlayed > b.lastPlayed end
  return a.guid < b.guid
end
Roster.mostRecentFirst = mostRecentFirst

local function visibleCharacters(record, now)
  local characters, hidden = {}, 0
  for _, character in pairs(record.characters) do
    if now - character.lastPlayed < HIDE_AFTER then
      characters[#characters + 1] = character
    else
      hidden = hidden + 1
    end
  end
  table.sort(characters, mostRecentFirst)
  return characters, hidden
end

local function mainOf(record, characters)
  return ns.Ledger.mainAmong(characters, record.main)
end

function Roster.main(record, now)
  return mainOf(record, (visibleCharacters(record, now)))
end

function Roster.memberName(record, now)
  if record and record.displayName then return record.displayName end
  local main = record and Roster.main(record, now)
  return main and main.name or "Someone"
end

local function canPlay(character, yourLevel)
  return yourLevel ~= nil and math.abs(character.level - yourLevel) <= CAN_PLAY
end

local function describeCharacter(character, main, yourLevel, now)
  return {
    guid = character.guid,
    name = character.name,
    fullName = character.lastName and character.name .. " " .. character.lastName or character.name,
    classFilename = character.classFilename,
    race = ns.Look.race(character),
    sex = ns.Look.sex(character),
    level = character.level,
    xp = character.xp,
    maxXp = character.maxXp,
    zone = character.zone,
    deaths = character.deaths,
    money = character.money,
    professions = ns.Professions.describe(character.professions),
    mapId = character.mapId,
    x = character.x,
    y = character.y,
    instance = character.instance,
    lastPlayed = character.lastPlayed,
    sinceSeen = now - character.lastPlayed,
    lastSeenText = ns.Text.since(now - character.lastPlayed),
    playing = false,
    main = character == main,
    canPlay = canPlay(character, yourLevel),
  }
end

local function rowFor(record, characters, presence, yourLevel, now)
  local online = presence ~= nil
  local main = mainOf(record, characters)
  local shown = online and characters[1] or main
  local row = describeCharacter(shown, main, yourLevel, now)
  row.playing = online
  row.memberId = record.id
  row.displayName = record.displayName
  row.legacyPoints = record.legacyPoints
  row.hat = ns.Look.hat(record.look)
  row.pet = ns.Look.pet(record.look)
  row.online = online
  row.onAlt = shown ~= main
  row.lastSeen = characters[1].lastPlayed
  row.sinceSeen = now - row.lastSeen
  row.quiet = presence == "quiet"
  row.lastSeenText = row.quiet and "online · quiet" or online and "online" or ns.Text.since(row.sinceSeen)
  row.altsCanPlay = false
  row.alts = {}
  for _, character in ipairs(characters) do
    if character ~= shown then
      local alt = describeCharacter(character, main, yourLevel, now)
      row.alts[#row.alts + 1] = alt
      if alt.canPlay then row.altsCanPlay = true end
    end
  end
  return row
end

local function presence(ledger, id, record, now)
  local heard = ledger:lastHeard(id)
  if not heard or record.left then return nil end
  if now - heard < ONLINE_FOR then return "heard" end
  if ledger:inChannel(id) then return "quiet" end
  return nil
end

function Roster.online(ledger, now)
  local online = {}
  for id, record in ledger:records() do online[id] = presence(ledger, id, record, now) end
  return online
end

function Roster.changeWatch()
  return { version = {}, presence = {}, count = 0 }
end

local function forgetGone(ledger, watch)
  for id in pairs(watch.version) do
    if not ledger:record(id) then watch.version[id], watch.presence[id] = nil, nil end
  end
  watch.count = 0
  for _ in pairs(watch.version) do watch.count = watch.count + 1 end
end

function Roster.changed(ledger, now, watch)
  local changed, count = false, 0
  for id, record in ledger:records() do
    count = count + 1
    local online = presence(ledger, id, record, now)
    if watch.version[id] ~= record.version or watch.presence[id] ~= online then
      watch.version[id], watch.presence[id] = record.version, online
      changed = true
    end
  end
  if changed or count ~= watch.count then
    forgetGone(ledger, watch)
    changed = true
  end
  return changed
end

local function lower(text)
  return (text or ""):lower()
end

local function nameKey(row)
  return lower(row.displayName or row.name)
end

local function anyCanPlay(row)
  return row.canPlay or row.altsCanPlay
end

local ORDERS = {
  online = function(a, b)
    if a.online ~= b.online then return a.online end
    if anyCanPlay(a) ~= anyCanPlay(b) then return anyCanPlay(a) end
    if a.lastSeen ~= b.lastSeen then return a.lastSeen > b.lastSeen end
  end,
  level = function(a, b)
    if a.level ~= b.level then return a.level > b.level end
  end,
}

local function sorter(order)
  local first = ORDERS[order]
  if order ~= "name" then first = first or ORDERS.online end
  return function(a, b)
    local result = first and first(a, b)
    if result ~= nil then return result end
    if nameKey(a) ~= nameKey(b) then return nameKey(a) < nameKey(b) end
    return a.memberId < b.memberId
  end
end

local function newestPlayed(record)
  local newest = -math.huge
  for _, character in pairs(record.characters) do
    if character.lastPlayed > newest then newest = character.lastPlayed end
  end
  return newest
end

local function ownFirstThenLatest(own, records)
  local newest = {}
  for _, record in ipairs(records) do newest[record] = newestPlayed(record) end
  return function(a, b)
    if (a == own) ~= (b == own) then return a == own end
    if newest[a] ~= newest[b] then return newest[a] > newest[b] end
    return a.id < b.id
  end
end

local function linkedBySharedCharacters(records)
  local leader, owner = {}, {}
  local function find(record)
    while leader[record] ~= record do record = leader[record] end
    return record
  end
  for _, record in ipairs(records) do
    leader[record] = record
    for guid in pairs(record.characters) do
      local other = owner[guid]
      if other then
        leader[find(other)] = find(record)
      else
        owner[guid] = record
      end
    end
  end
  return find
end

local function membersOf(records, own)
  local find = linkedBySharedCharacters(records)
  local members, recordsOf = {}, {}
  for _, record in ipairs(records) do
    local leader = find(record)
    local memberRecords = recordsOf[leader]
    if not memberRecords then
      memberRecords = {}
      recordsOf[leader] = memberRecords
      members[#members + 1] = memberRecords
    end
    memberRecords[#memberRecords + 1] = record
  end
  local ownRecords, others = nil, {}
  for _, memberRecords in ipairs(members) do
    table.sort(memberRecords, ownFirstThenLatest(own, memberRecords))
    if memberRecords[1] == own then
      ownRecords = memberRecords
    else
      others[#others + 1] = memberRecords
    end
  end
  return ownRecords, others
end

local function foldedRecord(memberRecords)
  local chosen = memberRecords[1]
  if #memberRecords == 1 then return chosen end
  local characters = {}
  for _, record in ipairs(memberRecords) do
    for guid, character in pairs(record.characters) do
      local held = characters[guid]
      if not held or character.lastPlayed > held.lastPlayed then characters[guid] = character end
    end
  end
  return setmetatable({ characters = characters }, { __index = chosen })
end

local function presenceOf(memberRecords, online)
  local found
  for _, record in ipairs(memberRecords) do
    local heard = online[record.id]
    if heard == "heard" then return heard end
    found = found or heard
  end
  return found
end

local function shownRecords(ledger, own)
  local records = { own }
  for _, record in ledger:records() do
    if record ~= own and not record.left then records[#records + 1] = record end
  end
  return records
end

local function anyInChannel(ledger, memberRecords)
  for _, record in ipairs(memberRecords) do
    if ledger:inChannel(record.id) then return true end
  end
  return false
end

function Roster.missing(ledger, now)
  local own = ledger:own()
  if not own then return {}, 0 end
  local online, missing = Roster.online(ledger, now), {}
  local _, others = membersOf(shownRecords(ledger, own), own)
  for _, memberRecords in ipairs(others) do
    if not presenceOf(memberRecords, online) and not anyInChannel(ledger, memberRecords) then
      missing[#missing + 1] = foldedRecord(memberRecords)
    end
  end
  return missing, #others
end

local function buildRows(ledger, now)
  local own = ledger:own()
  local online = Roster.online(ledger, now)
  local ownRecords, otherMembers = membersOf(shownRecords(ledger, own), own)
  local hiddenTotal = 0
  local function visible(record)
    local characters, hidden = visibleCharacters(record, now)
    hiddenTotal = hiddenTotal + hidden
    return characters
  end

  local ownRow
  if ownRecords then
    local record = foldedRecord(ownRecords)
    local characters = visible(record)
    if #characters > 0 then
      ownRow = rowFor(record, characters, "heard", nil, now)
      ownRow.own = true
      ownRow.lastSeenText = nil
    end
  end
  local yourLevel = ownRow and ownRow.level

  local others = {}
  for _, memberRecords in ipairs(otherMembers) do
    local record = foldedRecord(memberRecords)
    local characters = visible(record)
    if #characters > 0 then
      local row = rowFor(record, characters, presenceOf(memberRecords, online), yourLevel, now)
      local via = ledger:via(record.id)
      local relay = via and ledger:record(via)
      row.via = relay and relay.displayName or nil
      others[#others + 1] = row
    end
  end
  return ownRow, others, hiddenTotal
end

local STATE_OF = { heard = "online", quiet = "quiet" }

local function memberNameOf(ledger, id, now)
  local record = id and ledger:record(id)
  if not record then return id end
  return Roster.memberName(record, now)
end

local function byNameThenId(a, b)
  if a.name ~= b.name then return a.name < b.name end
  return a.id < b.id
end

local function answering(members, key)
  local matches = {}
  for _, member in ipairs(members) do
    for _, name in ipairs(member.channelNames) do
      if name == key then matches[#matches + 1] = { id = member.id, name = member.name } end
    end
  end
  return matches
end

local function stateOf(heard)
  return STATE_OF[heard] or "offline"
end

local function rosterVerdicts(ledger, now, online)
  local own = ledger:own()
  local ownRecords, others = membersOf(shownRecords(ledger, own), own)
  local verdicts = {}
  local function fold(memberRecords, state)
    if #memberRecords < 2 or #visibleCharacters(foldedRecord(memberRecords), now) == 0 then return end
    for _, record in ipairs(memberRecords) do verdicts[record.id] = { id = memberRecords[1].id, state = state } end
  end
  if ownRecords then fold(ownRecords, "you") end
  for _, memberRecords in ipairs(others) do fold(memberRecords, stateOf(presenceOf(memberRecords, online))) end
  return verdicts
end

function Roster.presenceReport(ledger, now, peerKeys)
  local members, own = {}, ledger:memberId()
  local online = Roster.online(ledger, now)
  local verdicts = rosterVerdicts(ledger, now, online)
  for id, record in ledger:records() do
    if id ~= own then
      local heard = ledger:lastHeard(id)
      members[#members + 1] = {
        id = id,
        name = Roster.memberName(record, now),
        state = record.left and "left" or stateOf(online[id]),
        shownAs = verdicts[id],
        heardAgo = heard and now - heard,
        inChannel = ledger:inChannel(id),
        channelNames = ns.Ledger.channelNamesOf(record),
        recordAge = math.max(0, now - record.version),
        via = memberNameOf(ledger, ledger:via(id), now),
      }
    end
  end
  table.sort(members, byNameThenId)
  local matches = {}
  for _, key in ipairs(peerKeys) do matches[key] = answering(members, key) end
  return { members = members, matches = matches }
end

function Roster.xpPercent(character, maxLevel)
  if maxLevel and character.level >= maxLevel then return nil end
  if not character.maxXp or character.maxXp <= 0 then return nil end
  return math.floor(100 * (character.xp or 0) / character.maxXp)
end

local function addXpPercents(row, maxLevel)
  row.xpPercent = Roster.xpPercent(row, maxLevel)
  for _, alt in ipairs(row.alts) do alt.xpPercent = Roster.xpPercent(alt, maxLevel) end
end

function Roster.rows(ledger, now, order, maxLevel)
  local ownRow, others = buildRows(ledger, now)
  table.sort(others, sorter(order))
  local rows = { ownRow }
  for _, row in ipairs(others) do rows[#rows + 1] = row end
  for _, row in ipairs(rows) do addXpPercents(row, maxLevel) end
  return rows
end

function Roster.counts(ledger, now)
  local _, others, hidden = buildRows(ledger, now)
  local summary = { online = 0, members = #others, canPlay = 0, hidden = hidden }
  for _, row in ipairs(others) do
    if row.online then
      summary.online = summary.online + 1
      if row.canPlay then summary.canPlay = summary.canPlay + 1 end
    end
  end
  return summary
end
