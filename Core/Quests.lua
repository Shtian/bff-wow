local _, ns = ...

local Quests = {}
ns.Quests = Quests

-- WoW: Forever's quest log holds 40 quests.
Quests.MAX = 40
Quests.PICK_BELOW = 6
Quests.PICK_ABOVE = 4
local NAMES_SHOWN = 3
local OTHER = "Other"
local LOADING = "Loading…"
local MARKED, DOABLE, SHARED, ONLY_YOURS = 1, 2, 3, 4
local SHAREABLE, OTHERS = 2, 3

local function isCount(value)
  return type(value) == "number" and value >= 0 and value == math.floor(value)
end

local function isId(value)
  return isCount(value) and value > 0
end

local function isFlag(value)
  return value == nil or type(value) == "boolean"
end

local function readAll(api)
  local isSecret = api.isSecret or function() return false end
  local count = api.getNumEntries()
  if isSecret(count) or not isCount(count) then return nil end
  local headers, quests, headerOf = {}, {}, {}
  local header
  for index = 1, count do
    local info = api.getInfo(index)
    if isSecret(info) then return nil end
    if type(info) == "table" then
      local values = { info.isHeader, info.title, info.questID, info.level, info.isHidden, info.isTask }
      for i = 1, 6 do
        if isSecret(values[i]) then return nil end
      end
      if info.isHeader then
        header = type(info.title) == "string" and info.title ~= "" and info.title or nil
      elseif isId(info.questID) and not info.isHidden and not info.isTask and #quests < Quests.MAX then
        local shareable = api.isPushable(info.questID)
        if isSecret(shareable) then return nil end
        if header and not headerOf[header] then
          headers[#headers + 1] = header
          headerOf[header] = #headers
        end
        quests[#quests + 1] = {
          id = info.questID,
          level = isCount(info.level) and info.level or 0,
          header = header and headerOf[header] or 0,
          shareable = shareable == true,
        }
      end
    end
  end
  return { headers = headers, quests = quests }
end

function Quests.read(api, last)
  local ok, log = pcall(readAll, api)
  if ok and log then return log end
  return last
end

local function validQuest(quest, headers)
  return type(quest) == "table" and isId(quest[1]) and isCount(quest[2])
    and isCount(quest[3]) and quest[3] <= headers and isFlag(quest[4]) and isFlag(quest[5])
end

function Quests.valid(stored)
  if type(stored) ~= "table" or type(stored.c) ~= "string" then return false end
  if type(stored.h) ~= "table" or type(stored.q) ~= "table" then return false end
  if #stored.h > Quests.MAX or #stored.q > Quests.MAX then return false end
  for _, header in ipairs(stored.h) do
    if type(header) ~= "string" then return false end
  end
  for _, quest in ipairs(stored.q) do
    if not validQuest(quest, #stored.h) then return false end
  end
  return true
end

function Quests.store(log, guid, marks)
  if type(log) ~= "table" or type(log.headers) ~= "table" or type(log.quests) ~= "table" then return nil end
  local stored = { c = guid, h = {}, q = {} }
  for i, header in ipairs(log.headers) do stored.h[i] = header end
  for i, quest in ipairs(log.quests) do
    if i > Quests.MAX then break end
    stored.q[i] = { quest.id, quest.level, quest.header, quest.shareable == true,
      (marks and marks[quest.id]) == true }
  end
  if not Quests.valid(stored) then return nil end
  return stored
end

function Quests.same(a, b)
  if a == nil or b == nil then return a == b end
  if a.c ~= b.c or #a.h ~= #b.h or #a.q ~= #b.q then return false end
  for i, header in ipairs(a.h) do
    if b.h[i] ~= header then return false end
  end
  for i, quest in ipairs(a.q) do
    local other = b.q[i]
    for field = 1, 5 do
      if quest[field] ~= other[field] then return false end
    end
  end
  return true
end

function Quests.holds(stored, questId)
  if not Quests.valid(stored) then return false end
  for _, quest in ipairs(stored.q) do
    if quest[1] == questId then return true end
  end
  return false
end

function Quests.marked(stored, questId, on)
  local copy = { c = stored.c, h = stored.h, q = {} }
  for i, quest in ipairs(stored.q) do
    local together = quest[5]
    if quest[1] == questId then together = on end
    copy.q[i] = { quest[1], quest[2], quest[3], quest[4], together }
  end
  return copy
end

function Quests.keptMarks(stored, marks)
  local kept = {}
  for _, quest in ipairs(stored.q) do
    if marks and marks[quest[1]] then kept[quest[1]] = true end
  end
  return kept
end

local function entries(stored)
  local list, byId = {}, {}
  for i, quest in ipairs(stored.q) do
    local entry = {
      id = quest[1],
      level = quest[2],
      zone = stored.h[quest[3]] or OTHER,
      shareable = quest[4] == true,
      together = quest[5] == true,
      position = i,
    }
    list[#list + 1] = entry
    byId[entry.id] = entry
  end
  return list, byId
end

local function characterOf(row, guid)
  if row.guid == guid then return row end
  for _, alt in ipairs(row.alts or {}) do
    if alt.guid == guid then return alt end
  end
  return nil
end

local function logOf(row, stored)
  if stored == nil then return nil, "none" end
  if not Quests.valid(stored) then return nil, "unreadable" end
  local character = characterOf(row, stored.c)
  if not character then return nil, "none" end
  local list, byId = entries(stored)
  return { character = character, list = list, byId = byId }
end

local function plural(count, one, many)
  return count == 1 and one or many
end

function Quests.wordShared(ownRow, ownLog, row, log)
  local own = ownRow and logOf(ownRow, ownLog)
  local theirs = logOf(row, log)
  if not own or not theirs then return end
  local count = 0
  for id in pairs(own.byId) do
    if theirs.byId[id] then count = count + 1 end
  end
  if count > 0 then
    theirs.character.sharedQuestsText = ("%d %s in common"):format(count, plural(count, "quest", "quests"))
  end
end

local function names(list)
  if #list > 2 then return ("%d friends"):format(#list) end
  local words = {}
  for i, member in ipairs(list) do words[i] = member.name end
  return ns.Text.list(words)
end

local function wantText(list, what)
  return ("%s %s to do %s together"):format(names(list), #list > 1 and "want" or "wants", what)
end

local function characterText(member)
  return ("%s%s · level %d"):format(member.character.name, member.alt and " (alt)" or "", member.level)
end

local function membersOf(rows, logs, yourLevel)
  local others, notes = {}, {}
  for _, row in ipairs(rows) do
    if not row.own then
      local log, problem = logOf(row, logs[row.memberId])
      local name = row.displayName or row.name
      local member = {
        memberId = row.memberId,
        name = name,
        row = row,
        log = log,
        problem = problem,
        online = row.online == true,
      }
      if log then
        member.character = log.character
        member.alt = not log.character.main
        member.level = log.character.level
        member.classFilename = log.character.classFilename
        member.gap = math.abs(member.level - yourLevel)
        member.far = member.gap > ns.Roster.CAN_PLAY
      else
        member.classFilename = row.classFilename
      end
      if problem == "unreadable" then
        notes[#notes + 1] = ("Couldn't read %s's quest log."):format(name)
      end
      others[#others + 1] = member
    end
  end
  return others, notes
end

local function fitsLevel(questLevel, level)
  return questLevel >= level - Quests.PICK_BELOW and questLevel <= level + Quests.PICK_ABOVE
end

local function holdersOf(id, them)
  local list = {}
  for _, member in ipairs(them) do
    if member.log and member.log.byId[id] then list[#list + 1] = member end
  end
  return list
end

local function markersOf(id, holders)
  local list = {}
  for _, member in ipairs(holders) do
    if member.log.byId[id].together then list[#list + 1] = member end
  end
  return list
end

local function nameSegment(member, far)
  return { text = member.name, classFilename = member.classFilename, far = far or nil }
end

local function farSegments(member)
  return { nameSegment(member, true), { text = (" · %d levels apart"):format(member.gap), dim = true } }
end

local function joinSegments(list)
  local segments = {}
  for i, member in ipairs(list) do
    if i > NAMES_SHOWN then
      segments[#segments + 1] = { text = (" +%d"):format(#list - NAMES_SHOWN) }
      break
    end
    if i > 1 then segments[#segments + 1] = { text = ", " } end
    segments[#segments + 1] = nameSegment(member, member.far)
  end
  return segments
end

local function holderLines(holders)
  local lines = {}
  for _, member in ipairs(holders) do
    local line = ("%s: %s"):format(member.name, characterText(member))
    if member.far then line = line .. (" · %d levels apart"):format(member.gap) end
    lines[#lines + 1] = line
  end
  return lines
end

local function missingText(missing, everyone)
  if #missing == 0 then return nil end
  if #missing == #everyone and #missing > 1 then return "Only in your log" end
  if #missing > 2 then return ("Not in %d friends' logs"):format(#missing) end
  return ("Not in %s's %s"):format(names(missing), plural(#missing, "log", "logs"))
end

local function title(id, lookUp)
  local name = lookUp and lookUp(id)
  if type(name) == "string" and name ~= "" then return name, false end
  if name == false then return ("Quest %d"):format(id), false end
  return LOADING, true
end

local function yourRow(quest, context)
  local them, picked = context.them, context.picked
  local holders = holdersOf(quest.id, them)
  local markers = markersOf(quest.id, holders)
  local doable = false
  for _, member in ipairs(holders) do
    if not member.far then doable = true end
  end

  local who
  if #markers > 0 then
    who = { { text = wantText(markers, "it"), gold = true } }
  elseif #picked == 1 then
    local member = picked[1]
    if #holders == 0 then
      who = { { text = ("not in %s's log"):format(member.name), dim = true } }
    elseif member.far then
      who = farSegments(member)
    else
      who = { nameSegment(member) }
    end
  elseif #holders == 0 then
    who = { { text = #picked > 0 and "not in their logs" or "only you", dim = true } }
  elseif #holders == 1 and holders[1].far then
    who = farSegments(holders[1])
  else
    who = joinSegments(holders)
  end

  local tip = {}
  if #markers > 0 then tip[#tip + 1] = wantText(markers, "this") end
  for _, line in ipairs(holderLines(holders)) do tip[#tip + 1] = line end
  local missing = {}
  for _, member in ipairs(them) do
    if member.log and not member.log.byId[quest.id] then missing[#missing + 1] = member end
  end
  tip[#tip + 1] = missingText(missing, them)
  if quest.shareable and #missing > 0 then tip[#tip + 1] = "You can share this in a party" end

  local name, loading = title(quest.id, context.title)
  return {
    id = quest.id,
    level = quest.level,
    levelText = quest.level > 0 and tostring(quest.level) or "",
    title = name,
    loading = loading or nil,
    zone = quest.zone,
    together = quest.together,
    flagTip = quest.together and "You want to do this together. Click to stop."
      or "Do this together: tell the Crew you'd like company on this one",
    who = who,
    tip = tip,
    far = #holders > 0 and not doable or nil,
    faded = #picked > 0 and #holders == 0 or nil,
    rank = (#markers > 0 or (doable and quest.together)) and MARKED or doable and DOABLE
      or #holders > 0 and SHARED or ONLY_YOURS,
    position = quest.position,
  }
end

local function pickupRow(id, holders, context)
  local markers = markersOf(id, holders)
  local first = holders[1].log.byId[id]
  local sharer
  for _, member in ipairs(holders) do
    if not sharer and member.log.byId[id].shareable then sharer = member end
  end
  local who
  if #markers > 0 then
    who = { { text = wantText(markers, "this"), gold = true } }
  else
    who = joinSegments(holders)
    if sharer then who[#who + 1] = { text = (" · %s can share it"):format(sharer.name), dim = true } end
  end
  local tip = { "Not in your log, not done yet, and around your level" }
  if #markers > 0 then tip[#tip + 1] = wantText(markers, "this") end
  for _, line in ipairs(holderLines(holders)) do tip[#tip + 1] = line end
  if sharer then
    tip[#tip + 1] = ("%s can share it in a party, if you've done the quests before it"):format(sharer.name)
  end
  local name, loading = title(id, context.title)
  return {
    id = id,
    level = first.level,
    levelText = tostring(first.level),
    title = name,
    loading = loading or nil,
    zone = first.zone,
    who = who,
    tip = tip,
    rank = #markers > 0 and MARKED or sharer and SHAREABLE or OTHERS,
    fromFriends = true,
    position = first.position,
  }
end

local function rowBefore(a, b)
  if a.rank ~= b.rank then return a.rank < b.rank end
  if a.level ~= b.level then return a.level < b.level end
  return a.id < b.id
end

local function pickups(yours, context)
  local found, list = {}, {}
  for _, member in ipairs(context.them) do
    for _, quest in ipairs(member.log and member.log.list or {}) do
      local id = quest.id
      if not found[id] and not yours[id] and quest.level > 0 and fitsLevel(quest.level, context.yourLevel)
        and not (context.done and context.done(id)) then
        found[id] = true
        list[#list + 1] = pickupRow(id, holdersOf(id, context.them), context)
      end
    end
  end
  return list
end

local function zoneOrder(yourRows, pickupRows)
  local zones, byName = {}, {}
  local function add(row, position)
    local zone = byName[row.zone]
    if not zone then
      zone = { name = row.zone, marks = 0, doable = 0, count = 0, first = position, fromFriends = row.fromFriends }
      byName[row.zone] = zone
      zones[#zones + 1] = zone
    end
    zone.count = zone.count + 1
    if row.rank == MARKED then zone.marks = zone.marks + 1 end
    if row.rank <= DOABLE and not row.fromFriends then zone.doable = zone.doable + 1 end
  end
  for _, row in ipairs(yourRows) do add(row, row.position) end
  for _, row in ipairs(pickupRows) do add(row, row.position) end
  table.sort(zones, function(a, b)
    if a.marks ~= b.marks then return a.marks > b.marks end
    if a.doable ~= b.doable then return a.doable > b.doable end
    if a.fromFriends ~= b.fromFriends then return not a.fromFriends end
    if a.first ~= b.first then return a.first < b.first end
    return a.name < b.name
  end)
  local order = {}
  for i, zone in ipairs(zones) do order[zone.name] = i end
  return order
end

local function grouped(list, order)
  table.sort(list, function(a, b)
    if a.zone ~= b.zone then return order[a.zone] < order[b.zone] end
    return rowBefore(a, b)
  end)
  local zones = {}
  for _, row in ipairs(list) do
    local zone = zones[#zones]
    if not zone or zone.name ~= row.zone then
      zone = { name = row.zone, quests = {} }
      zones[#zones + 1] = zone
    end
    row.rank, row.position, row.fromFriends = nil, nil, nil
    zone.quests[#zone.quests + 1] = row
  end
  return zones
end

local function outlook(zone, zoneQuests, name, level)
  local lowest = math.huge
  for _, quest in ipairs(zoneQuests) do
    if quest.level > 0 then
      if fitsLevel(quest.level, level) then return nil end
      lowest = math.min(lowest, quest.level)
    end
  end
  if lowest == math.huge then return nil end
  local short = lowest - Quests.PICK_ABOVE - level
  if short > 0 then
    return ("%s's quests fit %s in %d %s"):format(zone, name, short, plural(short, "level", "levels"))
  end
  return name == "you" and ("You're past %s's quests"):format(zone) or ("%s is past %s's quests"):format(name, zone)
end

local function bestZone(picked, yourRows, pickupRows, order, yourLevel)
  local zones, byName = {}, {}
  local function count(row, wantsCompany)
    local holders = holdersOf(row.id, picked)
    if #holders == 0 then return end
    local zone = byName[row.zone]
    if not zone then
      zone = { name = row.zone, shared = 0, doable = 0, wantCompany = 0, quests = {} }
      byName[row.zone] = zone
      zones[#zones + 1] = zone
    end
    zone.shared = zone.shared + 1
    zone.quests[#zone.quests + 1] = row
    local doable = false
    for _, member in ipairs(holders) do
      if not member.far then doable = true end
    end
    if doable then zone.doable = zone.doable + 1 end
    if wantsCompany or #markersOf(row.id, holders) > 0 then zone.wantCompany = zone.wantCompany + 1 end
  end
  for _, row in ipairs(yourRows) do count(row, row.together) end
  for _, row in ipairs(pickupRows) do count(row, false) end
  for _, zone in ipairs(zones) do
    zone.outlooks = { outlook(zone.name, zone.quests, "you", yourLevel) }
    for _, member in ipairs(picked) do
      if member.log then
        zone.outlooks[#zone.outlooks + 1] = outlook(zone.name, zone.quests, member.name, member.level)
      end
    end
  end
  table.sort(zones, function(a, b)
    if a.wantCompany ~= b.wantCompany then return a.wantCompany > b.wantCompany end
    if (#a.outlooks == 0) ~= (#b.outlooks == 0) then return #a.outlooks == 0 end
    if a.doable ~= b.doable then return a.doable > b.doable end
    if a.shared ~= b.shared then return a.shared > b.shared end
    return order[a.name] < order[b.name]
  end)
  return zones[1]
end

local function planOf(picked, yourRows, pickupRows, order, context)
  local zone = bestZone(picked, yourRows, pickupRows, order, context.yourLevel)
  local parts, tip = {}, {}
  if zone then
    local what = zone.doable > 0
      and ("%d %s to do together"):format(zone.doable, plural(zone.doable, "quest", "quests"))
      or ("%d shared %s"):format(zone.shared, plural(zone.shared, "quest", "quests"))
    local company = zone.wantCompany > 0
      and (", %d %s company"):format(zone.wantCompany, plural(zone.wantCompany, "wants", "want")) or ""
    parts[#parts + 1] = ("Meet in %s: %s%s."):format(zone.name, what, company)
    for _, line in ipairs(zone.outlooks) do tip[#tip + 1] = line end
  else
    parts[#parts + 1] = "No quests in common yet."
  end
  local where = {}
  for _, member in ipairs(picked) do
    if member.row.zone then
      where[#where + 1] = ("%s %s %s"):format(member.name, member.online and "is in" or "was last in", member.row.zone)
    end
  end
  if #where > 0 then parts[#parts + 1] = table.concat(where, ", ") .. "." end
  if context.playTimes then
    local summaries = { context.playTimes[context.ownId] }
    local all = summaries[1] ~= nil
    for _, member in ipairs(picked) do
      local summary = context.playTimes[member.memberId]
      if summary == nil then all = false end
      summaries[#summaries + 1] = summary
    end
    local hours = all and ns.PlayTimes.togetherText(summaries, context.now, context.utcOffset)
    if hours then
      table.insert(tip, 1, ("%s usually play %s"):format(#picked == 1 and "You both" or "You all", hours))
    end
  end
  for _, member in ipairs(picked) do
    if member.far then
      tip[#tip + 1] = ("%s is %d levels from you, so quests with %s are greyed"):format(member.name, member.gap,
        member.name)
    end
  end
  if zone then tip[#tip + 1] = ("Click to go to %s in the list"):format(zone.name) end
  local plan = { text = table.concat(parts, " "), tip = tip, zone = zone and zone.name or nil }
  local online = {}
  for _, member in ipairs(picked) do
    if member.online and member.row.fullName then online[#online + 1] = member end
  end
  if #online == 1 then
    local member = online[1]
    plan.whisper = { fullName = member.row.fullName, text = ("Whisper %s"):format(member.name) }
    plan.invite = { fullName = member.row.fullName, text = "Invite" }
  end
  return plan
end

local function pickerOf(others, picked)
  local on = {}
  for _, member in ipairs(picked) do on[member.memberId] = true end
  local members = {}
  for _, member in ipairs(others) do
    local tip = {}
    if member.log then
      tip[#tip + 1] = characterText(member)
    elseif member.problem == "unreadable" then
      tip[#tip + 1] = "Couldn't read their quest log"
    else
      tip[#tip + 1] = "No quest log shared yet"
    end
    tip[#tip + 1] = member.online and "Online" or ("Seen %s"):format(member.row.lastSeenText or "a while ago")
    tip[#tip + 1] = "Shift-click to add more"
    members[#members + 1] = {
      memberId = member.memberId,
      text = member.name,
      classFilename = member.classFilename,
      online = member.online or nil,
      on = on[member.memberId] or nil,
      unknown = member.log == nil or nil,
      tip = tip,
    }
  end
  return { label = "With", everyone = { text = "Everyone", on = #picked == 0 }, members = members }
end

local function emptyOf(others, ownLog)
  if #others == 0 then
    return { title = "No one to quest with yet", text = "Quests you share with your Crew show up here once someone else joins." }
  end
  for _, member in ipairs(others) do
    if member.log then return nil end
  end
  local empty = { title = "No quests shared yet",
    text = "Your friends' quest logs show up here once they update BFF and log in." }
  if ownLog then
    local count = #ownLog.list
    empty.note = ("Your own quests: %d in %s's log."):format(count, ownLog.character.name)
  end
  return empty
end

function Quests.tab(rows, logs, options)
  local own = rows[1]
  if not own or not own.own then return nil end
  options = options or {}
  local ownLog = logOf(own, logs[own.memberId])
  local yourLevel = ownLog and ownLog.character.level or own.level
  local others, notes = membersOf(rows, logs, yourLevel)
  local byId = {}
  for _, member in ipairs(others) do byId[member.memberId] = member end

  local picked, selected = {}, {}
  for _, id in ipairs(options.selected or {}) do
    local member = byId[id]
    if member and not picked[id] then
      picked[id] = true
      picked[#picked + 1] = member
      selected[#selected + 1] = id
    end
  end
  local them = #picked > 0 and picked or others
  local view = {
    as = ownLog and { name = ownLog.character.name, classFilename = ownLog.character.classFilename,
      level = yourLevel } or nil,
    selected = selected,
    with = pickerOf(others, picked),
    notes = notes,
    empty = emptyOf(others, ownLog),
  }
  if view.empty then return view end

  local context = {
    them = them,
    picked = picked,
    yourLevel = yourLevel,
    title = options.title,
    done = options.done,
    playTimes = options.playTimes,
    ownId = own.memberId,
    now = options.now,
    utcOffset = options.utcOffset,
  }
  local yourRows, yours = {}, {}
  for _, quest in ipairs(ownLog and ownLog.list or {}) do
    yours[quest.id] = true
    yourRows[#yourRows + 1] = yourRow(quest, context)
  end
  local pickupRows = pickups(yours, context)
  local order = zoneOrder(yourRows, pickupRows)
  if #picked > 0 then view.plan = planOf(picked, yourRows, pickupRows, order, context) end

  local shownRows, restRows = {}, {}
  for _, row in ipairs(yourRows) do
    local list = (row.rank == ONLY_YOURS and not row.together) and restRows or shownRows
    list[#list + 1] = row
  end
  local rest
  if #restRows > 0 then
    local where = "only in your log"
    if #picked == 1 then
      where = ("not in %s's log"):format(picked[1].name)
    elseif #picked > 1 then
      where = "not in their logs"
    end
    rest = { text = ("%d %s"):format(#restRows, where), count = #restRows, zones = grouped(restRows, order) }
  end

  local nothing = "Nothing to pick up around your level."
  if #picked == 1 then
    nothing = ("Nothing of %s's to pick up around your level."):format(picked[1].name)
  elseif #picked > 1 then
    nothing = "Nothing of theirs to pick up around your level."
  end
  view.sections = {
    {
      key = "yours",
      title = "YOUR QUESTS",
      count = #yourRows,
      zones = grouped(shownRows, order),
      rest = rest,
      empty = not ownLog and "BFF hasn't read your quest log yet." or #yourRows == 0 and "Your quest log is empty." or nil,
    },
    {
      key = "pickup",
      title = "CREW'S QUESTS",
      count = #pickupRows,
      zones = grouped(pickupRows, order),
      empty = #pickupRows == 0 and nothing or nil,
    },
  }
  return view
end

