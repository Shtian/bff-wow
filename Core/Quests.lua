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
Quests.OPEN_ALL_UP_TO = 12
local FLAGGED, SHARED, PICKUP, REST = 1, 2, 3, 4
local FLAGGED_TAB, YOURS_TAB = "flagged", "yours"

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
  local verb = (#list > 1 or list[1].you) and "want" or "wants"
  return ("%s %s to do %s together"):format(names(list), verb, what)
end

local function characterText(member)
  return ("%s%s · level %d"):format(member.character.name, member.alt and " (alt)" or "", member.level)
end

local function membersOf(rows, logs)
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

local function nameSegment(member)
  return { text = member.name, classFilename = member.classFilename }
end

local function joinSegments(list)
  local segments = {}
  for i, member in ipairs(list) do
    if i > NAMES_SHOWN then
      segments[#segments + 1] = { text = (" +%d"):format(#list - NAMES_SHOWN) }
      break
    end
    if i > 1 then segments[#segments + 1] = { text = ", " } end
    segments[#segments + 1] = nameSegment(member)
  end
  return segments
end

local function holderLines(holders)
  local lines = {}
  for _, member in ipairs(holders) do
    lines[#lines + 1] = ("%s: %s"):format(member.name, characterText(member))
  end
  return lines
end

local function title(id, lookUp)
  local name = lookUp and lookUp(id)
  if type(name) == "string" and name ~= "" then return name, false end
  if name == false then return ("Quest %d"):format(id), false end
  return LOADING, true
end

local function without(list, left)
  local rest = {}
  for _, member in ipairs(list) do
    if member ~= left then rest[#rest + 1] = member end
  end
  return rest
end

local function sideOf(id, level, context)
  if context.yours[id] then return "yours" end
  if context.done and context.done(id) then return "done" end
  if level > 0 and fitsLevel(level, context.yourLevel) then return "pickup" end
  return nil
end

local SIDE_TEXT = { yours = "in your log", done = "done", pickup = "you could pick it up" }
local SIDE_TIP = {
  yours = "In your log",
  done = "You've done this one",
  pickup = "Not in your log, not done yet, and around your level",
}
local SIDE_RANK = { yours = SHARED, pickup = PICKUP }

local function row(id, quest, context)
  local name, loading = title(id, context.title)
  return {
    id = id,
    level = quest.level,
    levelText = quest.level > 0 and tostring(quest.level) or "",
    title = name,
    loading = loading or nil,
    zone = quest.zone,
    inLog = context.yours[id] or nil,
    position = quest.position,
  }
end

local function yourRow(quest, context)
  local holders = holdersOf(quest.id, context.others)
  local markers = markersOf(quest.id, holders)
  local line = row(quest.id, quest, context)
  if #markers > 0 then
    line.who = { { text = wantText(markers, "it"), gold = true } }
  elseif #holders == 0 then
    line.who = { { text = "only you", dim = true } }
  else
    line.who = joinSegments(holders)
  end
  line.tip = {}
  if #markers > 0 then line.tip[#line.tip + 1] = wantText(markers, "this") end
  for _, text in ipairs(holderLines(holders)) do line.tip[#line.tip + 1] = text end
  if #holders == 0 then line.tip[#line.tip + 1] = "Only in your log" end
  if quest.shareable then line.tip[#line.tip + 1] = "You can share this in a party" end
  line.together = quest.together
  line.flagTip = quest.together and "You want to do this together. Click to stop."
    or "Do this together: tell the Crew you'd like company on this one"
  line.holders = holders
  line.rank = (#markers > 0 or quest.together) and FLAGGED or #holders > 0 and SHARED or REST
  return line
end

local function sideSegments(side, sharer)
  if not side then return {} end
  local segments = { { text = SIDE_TEXT[side], dim = side == "done" or nil } }
  if side == "pickup" and sharer then
    segments[#segments + 1] = { text = (" · %s can share it"):format(sharer.name), dim = true }
  end
  return segments
end

local function appendSide(who, side, sharer)
  for i, segment in ipairs(sideSegments(side, sharer)) do
    if i == 1 and #who > 0 then segment = { text = " · " .. segment.text, dim = segment.dim } end
    who[#who + 1] = segment
  end
  return who
end

local function sideTips(tip, side, sharer)
  if side then tip[#tip + 1] = SIDE_TIP[side] end
  if side == "pickup" and sharer then
    tip[#tip + 1] = ("%s can share it in a party, if you've done the quests before it"):format(sharer.name)
  end
end

local function friendRow(quest, member, context)
  local side = sideOf(quest.id, quest.level, context)
  local sharer = quest.shareable and member or nil
  local line = row(quest.id, quest, context)
  local who = {}
  if quest.together then who[1] = { text = ("%s wants to do it together"):format(member.name), gold = true } end
  line.who = appendSide(who, side, sharer)
  line.tip = {}
  sideTips(line.tip, side, sharer)
  local also = without(holdersOf(quest.id, context.others), member)
  if #also > 0 then line.tip[#line.tip + 1] = ("Also in %s's %s"):format(names(also), plural(#also, "log", "logs")) end
  line.faded = side == "done" or nil
  line.side = side
  line.rank = quest.together and FLAGGED or SIDE_RANK[side] or REST
  return line
end

local function flaggedRows(context)
  local byId, list = {}, {}
  local function add(id, quest, marker)
    local entry = byId[id]
    if not entry then
      entry = { id = id, quest = quest, markers = {} }
      byId[id] = entry
      list[#list + 1] = entry
    end
    if marker then entry.markers[#entry.markers + 1] = marker end
  end
  for _, quest in ipairs(context.ownLog and context.ownLog.list or {}) do
    if quest.together then add(quest.id, quest, context.you) end
  end
  for _, member in ipairs(context.others) do
    for _, quest in ipairs(member.log and member.log.list or {}) do
      if quest.together then add(quest.id, quest, member) end
    end
  end
  local rows = {}
  for _, entry in ipairs(list) do
    local id = entry.id
    local quest = context.ownLog and context.ownLog.byId[id] or entry.quest
    local side = sideOf(id, quest.level, context)
    local holders = holdersOf(id, context.others)
    local sharer
    for _, member in ipairs(holders) do
      if not sharer and member.log.byId[id].shareable then sharer = member end
    end
    local line = row(id, quest, context)
    line.who = appendSide({ { text = wantText(entry.markers, "it"), gold = true } }, side, sharer)
    line.tip = { quest.zone }
    sideTips(line.tip, side, sharer)
    for _, text in ipairs(holderLines(holders)) do line.tip[#line.tip + 1] = text end
    line.faded = side == "done" or nil
    line.rank = side == "yours" and SHARED or side == "pickup" and PICKUP or REST
    line.markers = #entry.markers
    rows[#rows + 1] = line
  end
  return rows
end

local function rowBefore(a, b)
  if a.rank ~= b.rank then return a.rank < b.rank end
  if (a.markers or 0) ~= (b.markers or 0) then return (a.markers or 0) > (b.markers or 0) end
  if a.level ~= b.level then return a.level < b.level end
  return a.id < b.id
end

local function zoneSummary(zone, kind)
  local segments = {}
  local function add(segment)
    if #segments > 0 then segments[#segments + 1] = { text = " · ", dim = true } end
    segments[#segments + 1] = segment
  end
  if zone.flagged > 0 then add({ text = ("%d flagged"):format(zone.flagged), gold = true }) end
  if kind == "yours" then
    local seen, holders = {}, {}
    for _, quest in ipairs(zone.quests) do
      for _, member in ipairs(quest.holders or {}) do
        if not seen[member] then
          seen[member] = true
          holders[#holders + 1] = member
        end
      end
    end
    if #holders > 0 then
      if #segments > 0 then segments[#segments + 1] = { text = " · ", dim = true } end
      for _, segment in ipairs(joinSegments(holders)) do segments[#segments + 1] = segment end
    end
  elseif kind == "friend" then
    local counts = { yours = 0, pickup = 0 }
    for _, quest in ipairs(zone.quests) do
      if counts[quest.side] then counts[quest.side] = counts[quest.side] + 1 end
    end
    if counts.yours > 0 then add({ text = ("%d in your log"):format(counts.yours) }) end
    if counts.pickup > 0 then add({ text = ("%d to pick up"):format(counts.pickup) }) end
  end
  return segments
end

local function zonesOf(rows, kind, openZones)
  local byName, zones = {}, {}
  for _, line in ipairs(rows) do
    local zone = byName[line.zone]
    if not zone then
      zone = { name = line.zone, quests = {}, best = line.rank, first = line.position or 0, flagged = 0 }
      byName[line.zone] = zone
      zones[#zones + 1] = zone
    end
    zone.best = math.min(zone.best, line.rank)
    zone.first = math.min(zone.first, line.position or 0)
    if line.rank == FLAGGED or (kind == "flagged") then zone.flagged = zone.flagged + 1 end
    zone.quests[#zone.quests + 1] = line
  end
  table.sort(zones, function(a, b)
    if a.best ~= b.best then return a.best < b.best end
    if a.first ~= b.first then return a.first < b.first end
    return a.name < b.name
  end)
  local openAll = #rows <= Quests.OPEN_ALL_UP_TO or kind == "flagged"
  for _, zone in ipairs(zones) do
    table.sort(zone.quests, rowBefore)
    zone.count = #zone.quests
    zone.open = openAll or zone.flagged > 0 or openZones[zone.name] == true
    zone.summary = zoneSummary(zone, kind)
    for _, line in ipairs(zone.quests) do
      line.rank, line.position, line.holders, line.side, line.markers = nil, nil, nil, nil, nil
    end
    zone.best, zone.first, zone.flagged = nil, nil, nil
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

local function bestZone(member, context)
  local zones, byName = {}, {}
  local function count(quest, wantsCompany)
    local zone = byName[quest.zone]
    if not zone then
      zone = { name = quest.zone, shared = 0, wantCompany = 0, quests = {}, first = quest.position }
      byName[quest.zone] = zone
      zones[#zones + 1] = zone
    end
    zone.shared = zone.shared + 1
    zone.quests[#zone.quests + 1] = quest
    if wantsCompany then zone.wantCompany = zone.wantCompany + 1 end
  end
  for _, quest in ipairs(member.log.list) do
    local side = sideOf(quest.id, quest.level, context)
    if side == "yours" then
      count(quest, quest.together or context.ownLog.byId[quest.id].together)
    elseif side == "pickup" then
      count(quest, quest.together)
    end
  end
  for _, zone in ipairs(zones) do
    zone.outlooks = { outlook(zone.name, zone.quests, "you", context.yourLevel) }
    zone.outlooks[#zone.outlooks + 1] = outlook(zone.name, zone.quests, member.name, member.level)
  end
  table.sort(zones, function(a, b)
    if a.wantCompany ~= b.wantCompany then return a.wantCompany > b.wantCompany end
    if (#a.outlooks == 0) ~= (#b.outlooks == 0) then return #a.outlooks == 0 end
    if a.shared ~= b.shared then return a.shared > b.shared end
    return a.first < b.first
  end)
  return zones[1]
end

local function planOf(member, context)
  local zone = bestZone(member, context)
  local tip = {}
  local text
  if zone then
    local company = zone.wantCompany > 0
      and (", %d %s company"):format(zone.wantCompany, plural(zone.wantCompany, "wants", "want")) or ""
    text = ("Meet in %s: %d %s to do together%s."):format(zone.name, zone.shared,
      plural(zone.shared, "quest", "quests"), company)
    for _, line in ipairs(zone.outlooks) do tip[#tip + 1] = line end
  else
    text = ("No quests to do with %s yet."):format(member.name)
  end
  if context.playTimes then
    local summaries = { context.playTimes[context.ownId], context.playTimes[member.memberId] }
    local hours = summaries[1] and summaries[2]
      and ns.PlayTimes.togetherText(summaries, context.now, context.utcOffset)
    if hours then table.insert(tip, 1, ("You both usually play %s"):format(hours)) end
  end
  if zone then tip[#tip + 1] = ("Click to go to %s in the list"):format(zone.name) end
  local plan = { text = text, tip = tip, zone = zone and zone.name or nil }
  if member.online and member.row.fullName then
    plan.whisper = { fullName = member.row.fullName, text = ("Whisper %s"):format(member.name) }
    plan.invite = { fullName = member.row.fullName, text = "Invite" }
  end
  return plan
end

local function headerOf(member)
  local parts = { member.log and characterText(member) or member.name }
  if member.row.zone then
    parts[#parts + 1] = ("%s %s"):format(member.online and "in" or "last in", member.row.zone)
  end
  if not member.online then parts[#parts + 1] = ("seen %s"):format(member.row.lastSeenText or "a while ago") end
  return table.concat(parts, " · ")
end

local function tabsOf(others, flaggedCount, ownLog)
  local tabs = {
    { key = FLAGGED_TAB, text = "Flagged", count = flaggedCount,
      tip = { "Quests someone in the Crew wants to do together" } },
    { key = YOURS_TAB, text = "Yours", count = ownLog and #ownLog.list or 0,
      tip = { "Your quest log, with the friends who have each quest" } },
  }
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
    tabs[#tabs + 1] = {
      key = member.memberId,
      text = member.name,
      classFilename = member.classFilename,
      online = member.online or nil,
      unknown = member.log == nil or nil,
      tip = tip,
    }
  end
  return tabs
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

local function friendTab(view, member, context)
  view.header = headerOf(member)
  if not member.log then
    view.note = member.problem == "unreadable" and ("Couldn't read %s's quest log."):format(member.name)
      or ("%s hasn't shared a quest log yet."):format(member.name)
    view.zones = {}
    return
  end
  view.plan = planOf(member, context)
  local rows = {}
  for _, quest in ipairs(member.log.list) do rows[#rows + 1] = friendRow(quest, member, context) end
  local open = { [context.here or ""] = true }
  if view.plan.zone then open[view.plan.zone] = true end
  view.zones = zonesOf(rows, "friend", open)
  if #rows == 0 then view.note = ("%s's quest log is empty."):format(member.name) end
end

local function yoursTab(view, context)
  local ownLog = context.ownLog
  local rows = {}
  for _, quest in ipairs(ownLog and ownLog.list or {}) do rows[#rows + 1] = yourRow(quest, context) end
  view.zones = zonesOf(rows, "yours", { [context.here or ""] = true })
  if not ownLog then
    view.note = "BFF hasn't read your quest log yet."
  elseif #rows == 0 then
    view.note = "Your quest log is empty."
  end
end

function Quests.tab(rows, logs, options)
  local own = rows[1]
  if not own or not own.own then return nil end
  options = options or {}
  local ownLog = logOf(own, logs[own.memberId])
  local yourLevel = ownLog and ownLog.character.level or own.level
  local others = membersOf(rows, logs)
  local view = { empty = emptyOf(others, ownLog) }

  local yours = {}
  for _, quest in ipairs(ownLog and ownLog.list or {}) do yours[quest.id] = true end
  local context = {
    others = others,
    ownLog = ownLog,
    yours = yours,
    you = { name = "You", you = true },
    yourLevel = yourLevel,
    here = own.zone,
    title = options.title,
    done = options.done,
    playTimes = options.playTimes,
    ownId = own.memberId,
    now = options.now,
    utcOffset = options.utcOffset,
  }
  local flagged = flaggedRows(context)
  view.tabs = tabsOf(others, #flagged, ownLog)
  if view.empty then return view end

  local byId = {}
  for _, member in ipairs(others) do byId[member.memberId] = member end
  local tab = options.tab
  if tab ~= FLAGGED_TAB and tab ~= YOURS_TAB and not byId[tab] then
    tab = #flagged > 0 and FLAGGED_TAB or YOURS_TAB
  end
  view.tab = tab
  for _, entry in ipairs(view.tabs) do entry.on = entry.key == tab or nil end

  if tab == FLAGGED_TAB then
    view.zones = zonesOf(flagged, "flagged", {})
    if #flagged == 0 then
      view.note = "No flagged quests yet. Flag one of yours on the Yours tab to tell the Crew you'd like company."
    end
  elseif tab == YOURS_TAB then
    yoursTab(view, context)
  else
    friendTab(view, byId[tab], context)
  end
  return view
end
