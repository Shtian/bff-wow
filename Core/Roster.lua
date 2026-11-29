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
  for _, character in ipairs(characters) do
    if character.guid == record.main then return character end
  end
  return characters[1]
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
  row.hat = ns.Look.hat(record.look)
  row.pet = ns.Look.pet(record.look)
  row.online = online
  row.onAlt = shown ~= main
  row.mainSet = record.main ~= nil and record.main == main.guid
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

function Roster.online(ledger, now)
  local online = {}
  for id, record in ledger:records() do
    local heard = ledger:lastHeard(id)
    if heard and not record.left then
      if now - heard < ONLINE_FOR then
        online[id] = "heard"
      elseif ledger:inChannel(id) then
        online[id] = "quiet"
      end
    end
  end
  return online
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

local function ownFirstThenLatest(own)
  return function(a, b)
    if (a == own) ~= (b == own) then return a == own end
    local aPlayed, bPlayed = newestPlayed(a), newestPlayed(b)
    if aPlayed ~= bPlayed then return aPlayed > bPlayed end
    return a.id < b.id
  end
end

local function sharingGroups(records, own)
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
  local groups, groupOf = {}, {}
  for _, record in ipairs(records) do
    local root = find(record)
    local group = groupOf[root]
    if not group then
      group = {}
      groupOf[root] = group
      groups[#groups + 1] = group
    end
    group[#group + 1] = record
  end
  local order = ownFirstThenLatest(own)
  for _, group in ipairs(groups) do table.sort(group, order) end
  return groups
end

local function folded(group)
  local chosen = group[1]
  if #group == 1 then return chosen end
  local characters = {}
  for _, record in ipairs(group) do
    for guid, character in pairs(record.characters) do
      local held = characters[guid]
      if not held or character.lastPlayed > held.lastPlayed then characters[guid] = character end
    end
  end
  return {
    id = chosen.id,
    displayName = chosen.displayName,
    look = chosen.look,
    main = chosen.main,
    characters = characters,
  }
end

local function presenceOf(group, online)
  local presence
  for _, record in ipairs(group) do
    local heard = online[record.id]
    if heard == "heard" then return heard end
    presence = presence or heard
  end
  return presence
end

local function shownRecords(ledger, own)
  local records = { own }
  for _, record in ledger:records() do
    if record ~= own and not record.left then records[#records + 1] = record end
  end
  return records
end

local function buildRows(ledger, now)
  local own = ledger:own()
  local online = Roster.online(ledger, now)
  local hiddenTotal = 0
  local ownRow
  local others = {}
  for _, group in ipairs(sharingGroups(shownRecords(ledger, own), own)) do
    local record = folded(group)
    local characters, hidden = visibleCharacters(record, now)
    hiddenTotal = hiddenTotal + hidden
    if #characters > 0 then
      if group[1] == own then
        ownRow = rowFor(record, characters, "heard", nil, now)
        ownRow.own = true
        ownRow.lastSeenText = nil
      else
        local row = rowFor(record, characters, presenceOf(group, online), ownRow and ownRow.level, now)
        local via = ledger:via(record.id)
        local relay = via and ledger:record(via)
        row.via = relay and relay.displayName or nil
        others[#others + 1] = row
      end
    end
  end
  return ownRow, others, hiddenTotal
end

function Roster.rows(ledger, now, order)
  local ownRow, others = buildRows(ledger, now)
  table.sort(others, sorter(order))
  local rows = { ownRow }
  for _, row in ipairs(others) do rows[#rows + 1] = row end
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
