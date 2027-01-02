local _, ns = ...

local Core = {}
ns.Core = Core

local SEEN_THROUGH_SESSION = { db = "slot", ledger = "ledger", gossip = "gossip" }

function Core.__index(self, key)
  local found = Core[key]
  if found ~= nil or not SEEN_THROUGH_SESSION[key] then return found end
  return rawget(self, "session")[SEEN_THROUGH_SESSION[key]]
end

local required = {
  db = "table",
  now = "function",
  random = "function",
  link = "table",
  listener = "function",
  maxLevel = "number",
}

Core.CAN_PLAY_LEVELS = ns.Roster.CAN_PLAY
Core.reactionText = ns.Reactions.text
Core.HIDE_AFTER_DAYS = ns.Roster.HIDE_AFTER / (24 * 60 * 60)
Core.DUNGEONS = ns.Dungeons.DUNGEONS
Core.DUNGEONS_LAYOUT = ns.Dungeons.LAYOUT
Core.CAMP_LAYOUT = ns.Camp.LAYOUT
Core.SEASONS = ns.Camp.SEASONS
Core.DOORWAY_PROPS = ns.Camp.DOORWAY_PROPS
Core.HATS = ns.Look.HATS
Core.PETS = ns.Look.PETS
Core.FINAL_BOSSES = ns.Clears.FINAL_BOSSES
Core.CREW_CHAT_MAX_NAME = ns.CrewChat.MAX_NAME
Core.CREW_CHAT_MAX_PASSWORD = ns.CrewChat.MAX_PASSWORD

Core.grouped = ns.Text.grouped

function Core.goldText(money)
  if type(money) ~= "number" then return nil end
  return "Gold: " .. ns.Text.grouped(math.floor(money / 10000))
end

local REPAIRED_BY = { serverId = "server ID", name = "name" }

local function repairText(repaired)
  if not repaired then return nil end
  local how = repaired.swapped and "%s and %s swapped (by %s)" or "%s moved to %s (by %s)"
  return how:format(repaired.from, repaired.to, REPAIRED_BY[repaired.by])
end

local function traceRuleset(self, what)
  if self.trace then self.trace(("ruleset %s %s"):format(self.slots.key, what)) end
end

local function traceOpening(self)
  if not self.trace then return end
  for _, line in ipairs(self.openingLines) do self.trace(line) end
  self.openingLines = {}
end

function Core:setTrace(trace)
  self.trace = type(trace) == "function" and trace or nil
  traceOpening(self)
end

local function traceName(self, id, displayName)
  if id == self.session.ledger:memberId() then return self:displayName() or id end
  local record = self.session.ledger:record(id)
  return displayName or (record and record.displayName) or tostring(id)
end

local function traceRecord(self, record)
  if type(record) ~= "table" then return "?" end
  return ("%s (%s) v%s"):format(traceName(self, record.id, record.displayName),
    tostring(record.id), tostring(record.version))
end

local function traceVersions(self, versions)
  local items = {}
  for id, version in pairs(versions) do
    items[#items + 1] = ("%s v%s"):format(traceName(self, id), tostring(version))
  end
  table.sort(items)
  return table.concat(items, ", ")
end

local function sentLine(self, message, size, to)
  if message.type == "DIGEST" and type(message.versions) == "table" then
    local count = 0
    for _ in pairs(message.versions) do count = count + 1 end
    return ("send DIGEST%s · %d versions%s · %d B · %s"):format(to and (" to " .. to) or "", count,
      message.partial and " (more in turn)" or "", size, traceVersions(self, message.versions))
  end
  if message.type == "WHERE" then return ("send WHERE · %d B"):format(size) end
  if message.type == "DOING" then
    return ("send DOING · %s%s · %d B"):format(message.doing or "nothing",
      message.form and (" · " .. message.form) or "", size)
  end
  local records = {}
  for i, record in ipairs(type(message.records) == "table" and message.records or {}) do
    records[i] = traceRecord(self, record)
  end
  return ("send %s · %d B · %s"):format(tostring(message.type), size, table.concat(records, ", "))
end

local function traceReceived(self, record, kept)
  local line = traceRecord(self, record) .. (kept and " · merged" or " · not merged")
  if type(record) == "table" and type(record.version) == "number" then
    line = line .. (" · late %ds"):format(math.max(0, self.now() - record.version))
  end
  return line
end

local function encodeToSend(self, message, to)
  message.from = self.session.ledger:memberId()
  local encoded = ns.Codec.encode(message)
  if self.trace then self.trace(sentLine(self, message, #encoded, to)) end
  return encoded
end

local function sendMessage(self, message, to, progress, kind, full)
  message.from = self.session.ledger:memberId()
  local compact = self.session.compact
  local shorter = compact and not full and compact:outgoing(message, to, kind)
  if shorter then
    if self.trace then self.trace(sentLine(self, message, #shorter.text, to)) end
    return self.link.sendCompact(shorter, function() return ns.Codec.encode(message) end, progress, kind)
  end
  self.link.send(encodeToSend(self, message, to), to, progress, kind)
end

local function whisperTo(self, message, names)
  self.link.whisper(encodeToSend(self, message, table.concat(names, ", ")), names)
end

local function knownMembers(ledger)
  local known = {}
  for id in ledger:records() do known[id] = true end
  return known
end

local function refreshMembers(self)
  self.online = ns.Roster.online(self.session.ledger, self.now())
  self.known = knownMembers(self.session.ledger)
end

local function shownSpot(self, row)
  local record = self.session.ledger:record(row.memberId)
  local live = record and self.where:spot(row.memberId, row.guid, record.version)
  if live then return { mapId = live.mapId, x = live.x, y = live.y } end
  if row.mapId and row.x and row.y then
    return { mapId = row.mapId, x = row.x, y = row.y, instance = row.instance }
  end
  return nil
end

local LANTERNS = 2
local SAVED_TITLE = "Saved for your Crew"
local SAVED_WAITING = "They sit here once you hear from one of them."
local SAVED_HINT = "Click to invite in chat. Right-click for the code."
local INVITE = "Join my Crew in BFF: /bff join %s"

local function savedSeats(self)
  local crew = self.session.slot.crew
  if not crew or crew.leaving or self.session.ledger:knowsOthers() then return nil end
  if crew.joined then return { tooltip = { title = SAVED_TITLE, lines = { SAVED_WAITING } } } end
  return {
    code = crew.code,
    invite = INVITE:format(crew.code),
    tooltip = {
      title = SAVED_TITLE,
      lines = { "Friends join with /bff join " .. crew.code },
      hint = SAVED_HINT,
    },
  }
end

local function ownRowOf(rows)
  for _, row in ipairs(rows) do
    if row.own then return { row } end
  end
  return {}
end

local function shownRows(self, now, order)
  local rows = ns.Roster.rows(self.session.ledger, now, order, self.maxLevel)
  if self:setting("raceHeads") then return rows end
  for _, row in ipairs(rows) do row.race, row.sex = nil, nil end
  return rows
end

local function sceneOf(self)
  local saved = savedSeats(self)
  local visit = self.session:strayWanted() and self.session.stray:visiting()
  return {
    season = self:season(),
    prize = self:prize(),
    phase = self:phase(),
    moon = self:moon(),
    saved = saved,
    mourn = self.session:mourns(),
    walkIn = self.session.slot.crew and self.session.slot.crew.walkIn or nil,
    stray = visit and ns.Stray.describe(visit) or nil,
  }
end

local function sendBeforeOwn(self)
  if not self.locate then return nil end
  return function()
    local location = self.where:read()
    local changed = self.session.ledger:locate(location)
    local own = self.session.ledger:own()
    if not changed and own and self.where:sentSince(own.version) then self.session.ledger:touch() end
    self.where:dataSent(location)
  end
end

local function stoodOn(self, mapId)
  if self.doings:state() == "flying" then return end
  local ledger = self.session.ledger
  local own, guid = ledger:own(), ledger:playing()
  local character = own and guid and own.characters[guid]
  if character then self.session.diary:zone(guid, self.now(), mapId, character.level) end
end

local announce, missionDone, shareWhere, shareDoing, greet, awaySummary, tellNewerBff, settingIn, changedSettings, labelOf

local function becameOneMember(self, folded)
  for _, id in ipairs({ folded.stays, folded.goes }) do
    self.where:forget(id)
    self.doings:forget(id)
  end
  refreshMembers(self)
  if folded.tookOver and not self.account.welcomedBack then
    self.account.welcomedBack = true
    self.listener("notice", "welcomeBack", { name = self.session.ledger:displayName() })
  end
  self.listener("changed")
end

local function crewHost(self)
  return {
    now = self.now,
    random = self.random,
    listener = self.listener,
    maxLevel = self.maxLevel,
    inChannel = self.inChannel,
    itemLink = self.itemLink,
    itemLook = self.itemLook,
    findItem = self.findItem,
    zoneOf = self.zoneOf,
    statistics = self.statistics,
    cardWeek = self.cardWeek,
    hardcore = function() return self.slots:isHardcore() end,
    doings = self.doings,
    Gossip = self.Gossip,
    compact = self.link.sendCompact ~= nil,
    sessionStart = self.sessionStart,
    beforeOwn = sendBeforeOwn(self),
    send = function(...) sendMessage(self, ...) end,
    whisper = type(self.link.whisper) == "function"
      and function(message, names) whisperTo(self, message, names) end or nil,
    lockdown = self.lockdown,
    setting = function(key) return self:setting(key) end,
    paused = function(slot) return settingIn(slot, "paused") end,
    rows = function(now) return shownRows(self, now) end,
    spot = function(row) return shownSpot(self, row) end,
    scene = function() return sceneOf(self) end,
    announce = function(entries, reactions, notices) announce(self, entries, reactions, notices) end,
    missionDone = function(mission) missionDone(self, mission) end,
    catches = function() return self:catches() end,
    shareLive = function()
      shareWhere(self)
      shareDoing(self)
    end,
    settled = function()
      if not greet(self) then awaySummary(self) end
      tellNewerBff(self)
    end,
    newerBff = function() tellNewerBff(self) end,
    becameOneMember = function(folded) becameOneMember(self, folded) end,
    trace = function(line)
      if self.trace then self.trace(line) end
    end,
    traceData = function(from, record, kept)
      if self.trace then
        self.trace(("receive DATA from %s · ok · %s"):format(traceName(self, from), traceReceived(self, record, kept)))
      end
    end,
  }
end

local function openSession(self, id, initialLogin, reloaded)
  self.session = ns.CrewSession.new(self.host, id, self.slots:slot(id), initialLogin, reloaded)
  if self.party then self.session.pocket:group(self.party) end
  refreshMembers(self)
end

function Core.new(deps)
  for name, kind in pairs(required) do
    if type(deps[name]) ~= kind then
      error(("Core.new: %s must be a %s"):format(name, kind), 2)
    end
  end
  if type(deps.link.send) ~= "function" then
    error("Core.new: link.send must be a function", 2)
  end

  local fresh = next(deps.db) == nil
  local self = setmetatable({
    account = deps.db,
    now = deps.now,
    random = deps.random,
    link = deps.link,
    inChannel = type(deps.link.inChannel) == "function" and deps.link.inChannel or nil,
    listener = deps.listener,
    initialLogin = deps.initialLogin == true,
    maxLevel = deps.maxLevel,
    version = ns.Changelog.version(deps.version),
    utcOffset = type(deps.utcOffset) == "number" and deps.utcOffset or 0,
    daylight = type(deps.daylight) == "function" and deps.daylight or function() end,
    finalBosses = type(deps.finalBosses) == "table" and deps.finalBosses or ns.Clears.FINAL_BOSSES,
    itemLink = type(deps.itemLink) == "function" and deps.itemLink or nil,
    itemLook = type(deps.itemLook) == "function" and deps.itemLook or nil,
    questTitle = type(deps.questTitle) == "function" and deps.questTitle or nil,
    questTag = type(deps.questTag) == "function" and deps.questTag or nil,
    questDone = type(deps.questDone) == "function" and deps.questDone or nil,
    findItem = type(deps.findItem) == "function" and deps.findItem or nil,
    locate = type(deps.locate) == "function" and deps.locate or nil,
    zoneOf = type(deps.zoneOf) == "function" and deps.zoneOf or nil,
    statistics = type(deps.statistics) == "function" and deps.statistics or function() return nil end,
    cardWeek = ns.CardWeek.new(deps.region),
    lockdown = type(deps.lockdown) == "function" and deps.lockdown or function() return false end,
    Gossip = type(deps.gossip) == "table" and deps.gossip or ns.Gossip,
    linkUp = false,
    upSince = nil,
    downSince = nil,
    doings = ns.Doing.new(deps.now),
  }, Core)
  self.sessionStart = deps.now()
  self.where = ns.Where.new(deps.now, self.locate, function(mapId) stoodOn(self, mapId) end)
  self.facts = ns.Slots.facts(deps.ruleset)
  self.slots = ns.Slots.open(deps.db, self.facts, deps.random, deps.now)
  self.rulesetRepair = repairText(self.slots.repaired)
  self.openingLines = {}
  if self.rulesetRepair then self.openingLines[1] = "ruleset " .. self.rulesetRepair end
  if self.slots.placed then
    self.openingLines[#self.openingLines + 1] = ("ruleset %s placed the Crew saved before Rulesets here%s"):format(
      self.slots.key, self.slots:slot(self.slots.openedId).provisional and " (provisional)" or "")
  end
  self.host = crewHost(self)
  openSession(self, self.slots.openedId, self.initialLogin, not self.initialLogin)
  self.whatsNewState = ns.WhatsNew.new(self.account, deps.version, deps.changelog, fresh)
  self.greeting = ns.Greeting.new(self.account, fresh)
  self.storyNews = ns.StoryNews.new(self.account, fresh)
  self.cardBadge = ns.NewBadge.new(self.account, "weeklyMissions", fresh)
  self:raiseGeneration()
  self.bffVersionOf = function(id)
    local record = self.session.ledger:record(id)
    return record and record.bff
  end
  return self
end

local HEAR_ALL_WITHIN = 2 * 60
local DEAF_AFTER = ns.Roster.ONLINE_FOR - HEAR_ALL_WITHIN

local function deaf(self, now)
  return self.upSince == nil or (self.downSince ~= nil and now - self.downSince >= DEAF_AFTER)
end

local function hearsEveryone(self, now)
  return self.upSince ~= nil and self.downSince == nil and now - self.upSince >= HEAR_ALL_WITHIN
end

local function updateLink(self)
  local up = self.linkUp and self.session.slot.crew ~= nil
  local now = self.now()
  if up then
    if not self.upSince or deaf(self, now) then self.upSince = now end
    self.downSince = nil
  elseif self.upSince then
    self.downSince = self.downSince or now
  end
  self.session:setLink(up)
end

local function outlets(self)
  return { chat = self:isChatLinesOn(), toast = self:isToastsOn() }
end

local function liveEntry(self, entry)
  local described = self.session.feed:describe(entry)
  if described.memberId and described.kind ~= "rareFind" and self:setting("camp") then
    for _, row in ipairs(shownRows(self, self.now())) do
      if row.memberId == described.memberId then
        described.figure, described.hat, described.race, described.sex = row.classFilename, row.hat, row.race, row.sex
      end
    end
  end
  if described.kind == "card" or described.kind == "epic" then described.opens = "card" end
  return described
end

function missionDone(self, mission)
  local to = outlets(self)
  if not (to.chat or to.toast) then return end
  self.listener("missionDone",
    { kind = "mission", text = "Mission done: " .. mission.words, glyph = mission.glyph, opens = "card" }, to)
end

function announce(self, entries, reactions, notices)
  if not self.session.feed:isSettled() then return end
  self.session.pocket:animate(entries, sceneOf(self))
  local to = outlets(self)
  if not (to.chat or to.toast) then return end
  for _, entry in ipairs(entries) do
    if not entry.seen then
      self.session.feed:markSeen(entry)
      self.listener("feedEntry", liveEntry(self, entry), to)
    end
  end
  for _, item in ipairs(reactions or {}) do
    self.session.feed:markSeen(item.reaction)
    self.listener("reaction", self.session.feed:news(item), to)
  end
  for _, news in ipairs(notices or {}) do
    self.session.spares:markSeen(news)
    self.listener("spare", self.session.spares:describe(news), to)
  end
end

function Core:deaths(guid)
  local own = self.session.ledger:own()
  local character = own and own.characters[guid]
  return character and character.deaths or 0
end

local function keepDeathsElsewhere(self, character)
  if type(character) ~= "table" or type(character.deaths) ~= "number" then return end
  character.deaths = math.max(character.deaths, self:deaths(character.guid))
end

local function isSameCharacter(last, character)
  return type(last) == "table" and type(character) == "table" and last.guid == character.guid
end

local function deathsSince(self, last, character)
  return math.max(0, (character.deaths or 0) - math.max(last.deaths or 0, self:deaths(character.guid)))
end

function Core:updateOwn(character)
  keepDeathsElsewhere(self, character)
  local last = self.character
  local stillPlaying = isSameCharacter(last, character)
  local newDeaths = stillPlaying and deathsSince(self, last, character)
  self.character = character
  if type(character) == "table" then self.slots:leaveOtherSlots(character.guid) end
  local versionChanged = self.whatsNewState.version ~= nil and self.session.ledger:writeOwn({ bff = self.whatsNewState.version })
  local changed, before = self.session.ledger:updateOwn(character)
  local timesChanged = self.session:writePlayTimes()
  if changed then
    self.session:ownChanged("character", ns.Gossip.urgency(before, character), { before = before, guid = character.guid })
  elseif timesChanged or versionChanged then
    self.session:ownChanged(timesChanged and "playTimes" or "bffVersion", "later")
  end
  if stillPlaying then
    self.session:cardProgress("characterChanged", last, character, newDeaths)
  end
end

function Core:criteriaUpdated(moment)
  self.session:cardProgress("momentPassed", moment)
end

function Core:statisticsChanged()
  self.session:cardProgress("readStatistics")
end

function Core:diary()
  local saved = self.session.diary:saved()
  return saved, ns.Diary.counts(saved)
end

function Core:deleteDiary()
  local now = self.now()
  self.slots:eachSaved(function(slot)
    ns.Diary.erase(slot, now)
    ns.StoryNews.forget(slot)
  end)
  self.storyNews:diaryDeleted(now)
  self.listener("changed")
end

function Core:storyFacts()
  if not self.session.slot.crew then return nil end
  local facts = ns.Story.facts(self.session.diary:saved(), self.session.ledger)
  local title, text = ns.Story.words(facts)
  return {
    title = title, text = text, fire = facts.fire,
    alone = facts.friends == 0, keepsDiary = self:setting("diary"),
  }
end

local function saysStoryRows(self)
  return self:isAwayPopupOn() and self:setting("diary")
end

function Core:storyShown()
  local now = self.now()
  self.slots:eachSaved(function(slot) ns.StoryNews.caughtUp(slot, now) end)
  self.storyNews:opened(now)
end

function Core:storyMark()
  if not self.session.slot.crew then return nil end
  return self.storyNews:mark(self.now(), saysStoryRows(self))
end

function Core:story()
  if not self.session.slot.crew then return nil end
  local made = ns.Story.link(self.account, {
    playing = self.session.id, now = self.now(), version = self.version, settings = changedSettings(self), weeks = self.cardWeek,
  })
  local dropped = {}
  for i, id in ipairs(made.dropped) do dropped[i] = labelOf(self.slots:slot(id), self.slots:ledger(id)) end
  return {
    text = made.text,
    crews = made.crews, left = made.left, dropped = dropped,
    crewsText = made.text and ns.Story.crewsText(made.crews, made.left) or nil,
    droppedText = made.text and ns.Story.droppedText(dropped) or nil,
  }
end

function Core:legacyPoints(points)
  local last = self.ownLegacyPoints
  self.ownLegacyPoints = points
  if last and points > last then self.session:cardProgress("count", "legacyPoints", points - last) end
  local ledger = self.session.ledger
  local own = ledger:own()
  local before = own and own.legacyPoints
  if ledger:writeOwn({ legacyPoints = points }) then
    self.session:ownChanged("legacyPoints", "later", { before = before })
  end
end

local function partyMembers(self, party)
  local you = self.session.ledger:memberId()
  local found = { [you] = true }
  local list = { you }
  local function owner(guid, name)
    for id, record in self.session.ledger:records() do
      if not record.left then
        for _, character in pairs(record.characters) do
          if guid and character.guid == guid then return id end
          if not guid and name and character.name:lower() == name:lower() then return id end
        end
      end
    end
  end
  for _, unit in ipairs(party) do
    if type(unit) == "table" then
      local guid = type(unit.guid) == "string" and unit.guid or nil
      local name = type(unit.name) == "string" and unit.name or nil
      local id = owner(guid, name) or (guid and name and owner(nil, name))
      if id and not found[id] then
        found[id] = true
        list[#list + 1] = id
      end
    end
  end
  table.sort(list)
  return list
end

local function isUnit(character, unit)
  if type(unit.guid) == "string" then return character.guid == unit.guid end
  if type(unit.name) ~= "string" or character.name:lower() ~= unit.name:lower() then return false end
  return type(unit.lastName) ~= "string" or character.lastName == nil or character.lastName == unit.lastName
end

local function crewCharacter(self, unit)
  local found
  for _, record in self.session.ledger:records() do
    for guid, character in pairs(record.left and {} or record.characters) do
      if isUnit(character, unit) then
        if found and found ~= guid then return nil end
        found = guid
      end
    end
  end
  return found
end

local function crewCharacters(self, party)
  local there, guids = { [self.session.ledger:playing() or ""] = true }, {}
  for _, unit in ipairs(party) do
    there[type(unit) == "table" and crewCharacter(self, unit) or ""] = true
  end
  there[""] = nil
  for guid in pairs(there) do guids[#guids + 1] = guid end
  table.sort(guids)
  return guids
end

function Core:encounterEnded(encounter)
  local name, reason = ns.Clears.cleared(encounter, self.finalBosses)
  if type(encounter) == "table" and encounter.success == true then
    self.session:cardProgress("encounterWon", encounter.instanceType, name)
  end
  if not name then return nil, reason end
  if not self.session.slot.crew then return nil, "noCrew" end
  local members = partyMembers(self, encounter.party)
  local now = self.now()
  if self:setting("diary") then ns.StoryNews.aboutToClear(self.session, name, now) end
  self.session.diary:clear(name, now, crewCharacters(self, encounter.party))
  if self.session.ledger:changeOwn(function(record) return ns.Clears.add(record, name, now, members) end) then
    self.session:ownChanged("clear", "now")
  end
  return name
end

function Core:doing(facts)
  facts = type(facts) == "table" and facts or {}
  self.doings:set(facts)
  self.session.gossip:setFlying(facts.flying == true)
  if self.doings:noteState() and self.session.pocket:on() then self.listener("changed") end
end

function Core:gathered(spellId)
  if not self.doings:gathered(spellId) then return end
  self.session:cardProgress("count", "gathered")
  if self.doings:noteState() and self.session.pocket:on() then self.listener("changed") end
end

function Core:group(party)
  self.party = party
  self.session.pocket:group(party)
end

function Core:questHandedIn()
  if not self.session.slot.crew then return end
  self.doings:questHandedIn()
  self.session.pocket:animateMember("quest", self.session.ledger:memberId(), sceneOf(self))
end

function Core:caught(loot)
  if not self.session.ledger:own() then return false end
  local now, character = self.now(), self.session.ledger:playing()
  local rareHeld = ns.Catches.rareHeld(self.session.ledger:own())
  local changed = self.session.ledger:changeOwn(function(record) return ns.Catches.add(record, loot, now, character) end)
  if changed then self.session:ownChanged("catch", "later", { rareHeld = rareHeld }) end
  self.session:cardProgress("caught", loot)
  return changed
end

function Core:eliteKilled()
  self.session:cardProgress("count", "elites")
end

function Core:rareKilled(kill)
  if not self.session.ledger:own() then return false, "noRecord" end
  self.session:cardProgress("rareSlain", kill)
  local now, character = self.now(), self.session.ledger:playing()
  local changed, reason
  self.session.ledger:changeOwn(function(record)
    changed, reason = ns.Rares.add(record, kill, now, character)
    return changed
  end)
  if not changed then return false, reason end
  if ns.Rares.byId(kill.npcId) then
    self.session:ownChanged("rareKill", "now")
  else
    self.session:ownChanged("unlistedRareKill", "later")
  end
  return true
end

function Core:catches()
  local records = {}
  for _, record in self.session.ledger:records() do
    if not record.left then records[#records + 1] = record end
  end
  return ns.Catches.collect(records, self.session.ledger:memberId(), self.now())
end

function Core:catchesTab(group, show)
  local own = self.session.ledger:own()
  local playing = own and own.characters and own.characters[self.session.ledger:playing() or ""]
  return ns.Catches.tab(self:catches(), {
    group = group,
    show = show,
    names = self:setting("catchesNames"),
    now = self.now(),
    level = playing and playing.level,
  })
end

local function questLogs(self, rows)
  local logs = {}
  for _, row in ipairs(rows) do
    local record = self.session.ledger:record(row.memberId)
    logs[row.memberId] = record and record.quests
  end
  return logs
end

local function wordSharedQuests(self, rows)
  local logs = questLogs(self, rows)
  local own = rows[1] and rows[1].own and rows[1]
  for _, row in ipairs(rows) do
    if not row.own then ns.Quests.wordShared(own, own and logs[own.memberId], row, logs[row.memberId]) end
  end
  return rows
end

function Core:rows(order)
  local rows = shownRows(self, self.now(), order)
  return ns.Camp.wordRows(wordSharedQuests(self, rows), self:setting("camp"), order)
end

local function writeQuests(self, stored)
  return self.session.ledger:changeOwn(function(record)
    if ns.Quests.same(record.quests, stored) then return false end
    record.quests = stored
    return true
  end)
end

function Core:questLog(log)
  self.questCounts = ns.Quests.objectiveCounts(log)
  local guid = self.session.ledger:playing()
  if not guid or not self.session.ledger:own() then return false end
  local marks = self.session:questMarks(guid)
  for questId in pairs(marks) do
    if self.questDone and self.questDone(questId) then marks[questId] = nil end
  end
  local stored = ns.Quests.store(log, guid, marks)
  if not stored then return false end
  local changed = writeQuests(self, stored)
  if changed then self.session:ownChanged("quests", "later") end
  return changed
end

function Core:questRemoved(questId)
  local guid = self.session.ledger:playing()
  if not guid then return end
  self.session:questMarks(guid)[questId] = nil
end

function Core:setQuestTogether(questId, on)
  local own = self.session.ledger:own()
  local guid = self.session.ledger:playing()
  local log = own and own.quests
  if not guid or not ns.Quests.holds(log, questId) or log.c ~= guid then return false, "notInLog" end
  local marks = self.session:questMarks(guid)
  local newlyMarked = on and not marks[questId]
  marks[questId] = on and true or nil
  if writeQuests(self, ns.Quests.marked(log, questId, on == true)) then self.session:ownChanged("quests", "now") end
  if newlyMarked then self.session:cardProgress("count", "togetherMarks") end
  return true
end

function Core:quests(tab)
  local rows = shownRows(self, self.now())
  return ns.Quests.tab(rows, questLogs(self, rows), {
    tab = tab, title = self.questTitle, tag = self.questTag, done = self.questDone, counts = self.questCounts,
  })
end

local function prizeScene(self)
  if not self:setting("camp") then return nil end
  local now = self.now()
  local own = ownRowOf(shownRows(self, now))
  return function(prize)
    return ns.Camp.view(own, {}, now, ns.Camp.LAYOUT.prizeColumns,
      { tent = false, prize = prize, phase = self:phase(), moon = self:moon() })
  end
end

function Core:crewCard()
  local session = self.session
  if not session.slot.crew then return nil end
  return ns.CardView.of({
    code = session.slot.crew.code, quilt = session.quilt, card = session.card, ledger = session.ledger,
    now = self.now(), weeks = self.cardWeek, utcOffset = self.utcOffset, scene = prizeScene(self),
  })
end

function Core:crewCardSeen()
  if not self.session.slot.crew then return end
  self.session.quilt:seen()
  self.cardBadge:opened()
end

function Core:crewCardMark()
  return self.session.slot.crew and self.cardBadge:isShown(self.now()) and "new" or nil
end

function Core:professions(order, sortBy)
  return ns.Professions.tab(shownRows(self, self.now(), order), sortBy)
end

function Core:dungeons(measure, selected)
  local rows = shownRows(self, self.now())
  return ns.Dungeons.view(rows, measure, {
    selected = selected,
    questsByHeader = ns.Quests.byHeader(rows, questLogs(self, rows), self.questTitle),
    filters = {
      offline = self:setting("dungeonsOffline"),
      alts = self:setting("dungeonsAlts"),
      near = self:setting("dungeonsNear"),
      attunements = self:setting("dungeonsAttunements"),
      raids = self:setting("dungeonsRaids"),
    },
  })
end

Core.selectDungeons = ns.Dungeons.select

function Core:mapPins()
  local pins = {}
  if not self:setting("mapPins") then return pins end
  local campOn = self:setting("camp")
  local size = self:setting("mapPinSize")
  for _, row in ipairs(shownRows(self, self.now())) do
    local spot = not row.own and shownSpot(self, row)
    if spot then
      pins[#pins + 1] = {
        memberId = row.memberId,
        displayName = row.displayName,
        name = row.name,
        fullName = row.fullName,
        classFilename = row.classFilename,
        level = row.level,
        mapId = spot.mapId,
        x = spot.x,
        y = spot.y,
        zone = row.zone,
        instance = spot.instance,
        figure = campOn and row.classFilename or nil,
        race = row.race,
        sex = row.sex,
        size = size,
        online = row.online,
        sinceSeen = row.sinceSeen,
        lastSeenText = row.lastSeenText,
      }
    end
  end
  return pins
end

function Core:season()
  if not (self:setting("camp") and self:setting("seasons")) then return nil end
  if self.forcedSeason ~= nil then return self.forcedSeason or nil end
  return ns.Camp.season(self.now(), self.utcOffset)
end

function Core:forceSeason(key)
  if not (key == "off" or key == "auto" or ns.Camp.isSeason(key)) then return false end
  if key == "off" then
    self.forcedSeason = false
  elseif key == "auto" then
    self.forcedSeason = nil
  else
    self.forcedSeason = key
  end
  self.listener("changed")
  return true
end

function Core:prize()
  if not self:setting("camp") then return nil end
  if self.forcedPrize ~= nil then return self.forcedPrize or nil end
  return (self.session.quilt:prize())
end

function Core:forcePrize(key)
  if not (key == "off" or key == "auto" or ns.CrewCard.PRIZE_WORDS[key]) then return false end
  self.forcedPrize = key
  if key == "off" then self.forcedPrize = false elseif key == "auto" then self.forcedPrize = nil end
  self.listener("changed")
  return true
end

local PHASES = { day = true, night = true }

function Core:phase()
  if not (self:setting("camp") and self:setting("dayNight")) then return nil end
  if self.forcedPhase then return self.forcedPhase end
  return ns.Camp.phase(self.daylight())
end

function Core:forcePhase(key)
  if not (key == "auto" or PHASES[key]) then return false end
  self.forcedPhase = PHASES[key] and key or nil
  self.listener("changed")
  return true
end

function Core:moon()
  if not self:phase() then return nil end
  return self.forcedMoon or ns.Camp.moon(self.now())
end

function Core:forceMoon(night)
  if night and not (night >= 1 and night <= ns.Camp.MOON_NIGHTS and night % 1 == 0) then return false end
  self.forcedMoon = night
  self.listener("changed")
  return true
end

function Core:daylightChanged()
  self.listener("changed")
end

function Core:camp(columns)
  if not self:setting("camp") then return nil end
  local now = self.now()
  local scene = sceneOf(self)
  local rows = shownRows(self, now)
  ns.Camp.seatStray(rows, scene)
  local view = ns.Camp.view(rows, self.session.feed:since(now - ns.Camp.RECENT), now, columns,
    ns.Camp.shown(scene, LANTERNS))
  return ns.Camp.dress(view, scene, function()
    return ns.Camp.view(ownRowOf(rows), {}, now, columns, ns.Camp.lanterned(scene, LANTERNS))
  end)
end

function Core:keepStray()
  local key, line = self.session.stray:keep()
  if not key then return nil end
  self:setLook({ pet = key })
  return line
end

function Core:strayNotNow()
  if self.session.stray:notNow() then self.listener("changed") end
end

function Core:panelClosed()
  if self.session.stray:wanderOff() then self.listener("changed") end
end

function Core:walkedIn()
  if self.session.slot.crew then self.session.slot.crew.walkIn = nil end
end

function Core:pocketCamp()
  return self.session.pocket:view(sceneOf(self))
end

function Core:rosterCounts()
  local counts = ns.Roster.counts(self.session.ledger, self.now())
  counts.spares = self.session.spares:usableCount()
  counts.header = ns.Camp.header(counts, self:setting("camp"))
  return counts
end

function Core:presenceReport(peerKeys)
  return ns.Roster.presenceReport(self.session.ledger, self.now(), peerKeys)
end

local function onlineChanged(self)
  local now = self.now()
  local online = ns.Roster.online(self.session.ledger, now)
  local differs = false
  local arrived = {}
  for id, presence in pairs(online) do
    if self.online[id] and self.online[id] ~= presence then differs = true end
    if not self.online[id] then
      differs = true
      if id ~= self.session.ledger:memberId() then self.doings:newcomer() end
      self.session.pocket:cameOnline(id)
      if self.known[id] then arrived[#arrived + 1] = id end
    end
  end
  for id in pairs(self.online) do
    if not online[id] then
      differs = true
      self.doings:forget(id)
      local record = self.session.ledger:record(id)
      if not deaf(self, now) and record and not record.left then
        self.session.pocket:wentOffline(id)
      end
    end
  end
  self.online = online
  self.known = knownMembers(self.session.ledger)
  if self.session.feed:isSettled() and hearsEveryone(self, now) then
    local scene = arrived[1] and sceneOf(self)
    for _, id in ipairs(arrived) do self.session.pocket:animateMember("arrive", id, scene) end
  end
  return differs
end

local function checkOnline(self)
  if onlineChanged(self) then self.listener("changed") end
end

function tellNewerBff(self)
  if not (self.session.slot.crew and self.session.feed:isSettled()) then return end
  local line = self.whatsNewState:takeNewerBffLine(shownRows(self, self.now()), self.bffVersionOf)
  if line then self.listener("newerBff", line) end
end

local function emptySummary(self)
  return { members = {}, goals = {}, spares = {}, professions = {}, catches = {}, noticed = {}, count = 0,
    maxLevel = self.maxLevel }
end

local function withFire(self, headline)
  local facts = headline and self:storyFacts()
  if facts then headline.fire = facts.fire end
end

local function sendAway(self, summary)
  local now, roster = self.now()
  if summary.update then withFire(self, summary.update.headline) end
  if self:setting("camp") then
    roster = shownRows(self, now)
    summary.camp = ns.Camp.away(roster,
      self.session.feed:since(now - ns.Camp.RECENT), now, summary, ns.Camp.shown(sceneOf(self), LANTERNS))
  end
  local slot = self.session.slot
  slot.awayArt = type(slot.awayArt) == "table" and slot.awayArt or {}
  summary.stories = ns.AwayStories.build(summary, roster, self.session.goals, slot.awayArt)
  summary.date = ns.Text.dateRange(summary.earliest or now, now, self.utcOffset)
  self.listener("awaySummary", summary)
  self.listener("changed")
end

local function sendGreeting(self, greeting, faction)
  local sent = { place = ns.Greeting.place(faction), members = self:setting("camp") and ns.Greeting.gathering(shownRows(self, self.now())) or {} }
  for key, value in pairs(greeting) do sent[key] = value end
  self.listener("greeting", sent)
end

function greet(self)
  local greeting = self.greeting:due(self.now())
  if not greeting then return false end
  if not self:isAwayPopupOn() then
    self.greeting:said()
    return false
  end
  self.newsWaits = true
  sendGreeting(self, greeting, self.facts.faction)
  return true
end

function Core:greetingShown()
  if self.newsWaits then self.greeting:said() end
end

function Core:greetingClosed()
  if not self.newsWaits then return end
  self.newsWaits = nil
  awaySummary(self)
end

function Core:previewGreeting(faction)
  sendGreeting(self, ns.Greeting.NEW_YEAR, faction or self.facts.faction)
end

function awaySummary(self)
  local update = self.whatsNewState:takeAwayLine()
  if update and update.headline then self.storyNews:headlineSaid(self.now()) end
  local newSquaresLine = self.session.slot.crew and self.session.quilt:takeNewSquares()
  if not self:isAwayPopupOn() then return end
  local view, told = self:catches(), self.session.slot.catchTypesTold
  local newTypesLine = told and ns.Catches.newTypesLine(view, told)
  self.session.slot.catchTypesTold = ns.Catches.markTold(told or {}, view)
  local summary = self.session.feed:takeSummary(self.session.spares:takeNews(), newTypesLine, newSquaresLine)
  if summary and saysStoryRows(self) then summary.story = self.storyNews:takeRow(self.session, self.now()) end
  if not summary and update then summary = emptySummary(self) end
  if not summary then return end
  summary.update = update
  sendAway(self, summary)
end

function Core:previewAwayUpdate(update)
  local summary = emptySummary(self)
  summary.update = update
  sendAway(self, summary)
end

local function audience(self)
  local talking = self.session.gossip.open == true and not self.session:leaving()
  local others = 0
  for id in pairs(self.online) do
    if id ~= self.session.ledger:memberId() then others = others + 1 end
  end
  return talking, others
end

function shareWhere(self)
  local talking, others = audience(self)
  local own = self.session.ledger:own()
  local message = self.where:tick(talking, others, self.session.ledger:playing(), own and own.version)
  if message then sendMessage(self, message, nil, nil, "WHERE") end
end

function shareDoing(self)
  local message = self.doings:tick(audience(self))
  if message then sendMessage(self, message, nil, nil, "DOING") end
end

local CREW_CHAT_REFUSED = ns.CrewSession.CREW_CHAT_REFUSED

local function memberCount(self)
  local count = 0
  for _, record in self.session.ledger:records() do
    if not record.left then count = count + 1 end
  end
  return count
end

local function crewChatConfirm(members)
  if members > 1 then return ("This changes the Crew chat for all %d Members."):format(members) end
  return "This changes the Crew chat for everyone in your Crew."
end

function Core:crewChat()
  local crew = self.session.slot.crew
  if not crew or crew.leaving then return nil end
  local members = memberCount(self)
  local value = self.session:crewChatValue() or {}
  local refused = value.name ~= nil and self.session.refusedCrewChat == value.name
  local setText
  if value.by then
    local who = value.by == self.session.ledger:memberId() and "you" or traceName(self, value.by)
    setText = ("%s by %s, %s"):format(value.name and "set" or "cleared", who, ns.Text.since(self.now() - value.setAt))
  end
  return {
    name = value.name,
    password = value.password,
    setText = setText,
    members = members,
    confirm = crewChatConfirm(members),
    problem = refused and CREW_CHAT_REFUSED:format(value.name) or nil,
  }
end

function Core:crewChatJoin()
  local crew = self.session.slot.crew
  if not crew or crew.leaving or not self:setting("crewChat") then return nil end
  local value = self.session:crewChatValue()
  if not (value and value.name) then return nil end
  return { name = value.name, password = value.password }
end

local function writeCrewChat(self, write, current)
  write.setAt = math.max(self.now(), current and current.setAt + 1 or 0)
  self.session.ledger:writeOwn({ crewChat = write })
  self.session:ownChanged("crewChat", "now")
  return true
end

function Core:checkCrewChat(name, password)
  if not self.session.slot.crew then return nil, "noCrew" end
  local current = self.session:crewChatValue()
  return ns.CrewChat.check(name, password, current and current.name)
end

function Core:setCrewChat(name, password)
  local write, reason = self:checkCrewChat(name, password)
  if not write then return nil, reason end
  return writeCrewChat(self, write, self.session:crewChatValue())
end

function Core:clearCrewChat()
  if not self.session.slot.crew then return nil, "noCrew" end
  local current = self.session:crewChatValue()
  if not (current and current.name) then return true end
  return writeCrewChat(self, {}, current)
end

function Core:crewChatRefused(name)
  self.session:crewChatRefused(name)
end

local function searchWhileUnheard(self)
  if self.link.search and self.session:unheardSearchDue(self.linkUp) then
    self.session:unheardSearch(self:searchAhead(true))
  end
end

local followLeave

function Core:tick()
  self.session:tick()
  followLeave(self)
  checkOnline(self)
  searchWhileUnheard(self)
end

function Core:goals()
  local rows = self.session.goals:rows()
  for _, row in ipairs(rows) do
    if row.last then row.last.date = ns.Text.shortDate(row.last.time, self.utcOffset) end
  end
  return rows
end

function Core:trophies()
  local trophies = self.session.goals:trophies()
  for _, trophy in ipairs(trophies.shelf) do trophy.date = ns.Text.shortDate(trophy.time, self.utcOffset) end
  return trophies
end

function Core:openTrophies()
  self.session.goals:open()
end

function Core:leaveTrophies()
  self.session.goals:leave()
end

function Core:feed()
  return self.session.feed:view(self.utcOffset)
end

function Core:playTimes(memberId)
  local now = self.now()
  local PlayTimes = ns.PlayTimes
  local rows = shownRows(self, now)
  local function view(values, max)
    return {
      grid = PlayTimes.grid(values, self.utcOffset),
      max = max,
      empty = PlayTimes.isEmpty(values),
      weeks = PlayTimes.WEEKS,
      usually = PlayTimes.USUALLY,
      minutes = PlayTimes.PLAYED_MINUTES,
    }
  end

  if memberId == nil then
    local summaries = {}
    for _, row in ipairs(rows) do
      summaries[#summaries + 1] = self.session.ledger:record(row.memberId).playTimes
    end
    local result = view(PlayTimes.usuallyPlaying(summaries, now), #rows)
    result.title = "The Crew"
    result.intro = ("Each cell counts Members who played that hour in at least %d of the last %d weeks.")
      :format(result.usually, result.weeks)
    if result.empty then
      result.note = ("After %d weeks of play, the hours the Crew usually plays show up here."):format(result.usually)
    end
    return result
  end

  for _, row in ipairs(rows) do
    if row.memberId == memberId then
      local summary = self.session.ledger:record(memberId).playTimes
      local since = summary and summary.since
      local result = view(PlayTimes.weeksPlayed(summary, now), PlayTimes.WEEKS)
      result.memberId = memberId
      result.displayName = row.displayName
      result.own = row.own == true
      result.noData = summary == nil
      result.collectingSince = since and now - since < PlayTimes.WEEK and since or nil
      local name = result.own and "You" or row.displayName or "?"
      result.title = name
      result.intro = ("Brighter hours show when %s played most often in the last %d weeks.")
        :format(result.own and "you" or name, result.weeks)
      if result.noData then
        result.note = ("%s's BFF doesn't share Play times yet."):format(name)
      elseif result.collectingSince then
        result.note = ("Collecting since %s: less than a week of data so far.")
          :format(ns.Text.shortDate(result.collectingSince, self.utcOffset))
      elseif result.empty then
        result.note = ("No hour played for %d minutes or more in the last %d weeks.")
          :format(result.minutes, result.weeks)
      end
      return result
    end
  end
  return nil
end

function Core:unseen()
  return self.session.feed:unseen()
end

function Core:react(key)
  local reason, attached
  key, reason, attached = self.session.feed:react(key)
  if not key then return false, reason end
  self.session.ledger:addReaction(key)
  self.session:ownChanged("reaction", "now")
  if ns.Reactions.forKind(key.kind) ~= "cheer" then self.session:playReaction(attached) end
  return true
end

function Core:spares()
  local view = self.session.spares:view()
  local claimFor = {}
  local own = shownRows(self, self.now())[1]
  if own and own.own then
    local characters = { own }
    for _, alt in ipairs(own.alts) do characters[#characters + 1] = alt end
    for _, character in ipairs(characters) do
      local entry = { guid = character.guid, label = ("%s (%d)"):format(character.name, character.level) }
      if character.main then table.insert(claimFor, 1, entry) else claimFor[#claimFor + 1] = entry end
    end
  end
  view.claimFor = claimFor
  return view
end

-- WoW: bindType is the 14th return of C_Item.GetItemInfo.
function Core:postSpare(link, level, inBags)
  local id, reason = self.session.spares:post(link, level, inBags)
  if id then
    self.session:ownChanged("spare", "now")
    self.session:cardProgress("count", "spares")
  end
  return id, reason
end

function Core:spareItems()
  return self.session.spares:items()
end

function Core:withdrawSpare(id)
  local ok, reason = self.session.spares:withdraw(id)
  if ok then self.session:ownChanged("spare", "now") end
  return ok, reason
end

function Core:giveSpare(id, expected)
  local ok, reason = self.session.spares:give(id, expected)
  if ok then self.session:ownChanged("spare", "now") end
  return ok, reason
end

-- WoW: the bags read as empty until the first BAG_UPDATE_DELAYED of a session.
function Core:bagsUpdated()
  if self.session.spares:bagsUpdated(function() self.session:ownChanged("spare", "now") end) then self.listener("changed") end
end

function Core:claimSpare(owner, id, guid)
  local ok, reason = self.session.spares:claim(owner, id, guid)
  if ok then self.session:ownChanged("spare", "now") end
  return ok, reason
end

function Core:withdrawClaim(owner, id)
  local ok, reason = self.session.spares:withdrawClaim(owner, id)
  if ok then self.session:ownChanged("spare", "now") end
  return ok, reason
end

function Core:unseenSpares()
  return self.session.spares:unseen()
end

function Core:sparesSeen()
  if self.session.spares:markAllSeen() then self.listener("changed") end
end

function Core:openFeed()
  if self.session.feed:open() then self.listener("changed") end
end

function Core:leaveFeed()
  self.session.feed:leave()
end

function Core:hasNewChanges()
  return self.whatsNewState:hasNew()
end

function Core:openWhatsNew()
  if self.whatsNewState:open() then self.listener("changed") end
end

function Core:leaveWhatsNew()
  self.whatsNewState:leave()
end

function Core:whatsNew()
  local view = self.whatsNewState:view(shownRows(self, self.now()), self.bffVersionOf)
  if view then withFire(self, view.headline) end
  return view
end

local function savedIn(db, parent)
  if not parent then return db end
  db[parent] = db[parent] or {}
  return db[parent]
end

local function offFlag(field, parent)
  return {
    read = function(db) return not savedIn(db, parent)[field] end,
    write = function(db, on) savedIn(db, parent)[field] = not on or nil end,
  }
end

local function onFlag(field, parent)
  return {
    read = function(db) return savedIn(db, parent)[field] == true end,
    write = function(db, on) savedIn(db, parent)[field] = on and true or nil end,
  }
end

local function oneOf(field, choices, default)
  local known = {}
  for _, choice in ipairs(choices) do known[choice.key] = true end
  local function valid(value)
    if known[value] then return value end
    return default
  end
  return {
    read = function(db) return valid(db[field]) end,
    write = function(db, value)
      value = valid(value)
      db[field] = value ~= default and value or nil
    end,
  }
end

local function combatChoice(hideField, fadeField)
  return {
    read = function(db)
      if db[hideField] == true then return "hide" end
      if db[fadeField] == true then return "fade" end
      return "stay"
    end,
    write = function(db, value)
      db[hideField] = value == "hide" or nil
      db[fadeField] = value == "fade" or nil
    end,
  }
end

local function nilAsDefault(field, default)
  return {
    read = function(db)
      local value = db[field]
      if value == nil then return default end
      return value
    end,
    write = function(db, value)
      if value == default then value = nil end
      db[field] = value
    end,
  }
end

local function screenPosition(field)
  return {
    read = function(db)
      local saved = db[field]
      return saved and { x = saved.x, y = saved.y } or nil
    end,
    write = function(db, value)
      db[field] = value and value.x and { x = value.x, y = value.y } or nil
    end,
    same = function(a, b)
      if a == nil or b == nil then return a == b end
      return a.x == b.x and a.y == b.y
    end,
  }
end

local function percent(field, default, low, high)
  low, high = low or 0, high or 100
  return {
    read = function(db)
      local value = db[field]
      if type(value) ~= "number" then return default end
      return math.max(low, math.min(high, value))
    end,
    write = function(db, value)
      if type(value) ~= "number" then value = default end
      value = math.max(low, math.min(high, math.floor(value + 0.5)))
      if value == default then value = nil end
      db[field] = value
    end,
  }
end

Core.PANEL_MIN_WIDTH, Core.PANEL_MIN_HEIGHT = 460, 460
Core.PANEL_WIDTH, Core.PANEL_HEIGHT = 770, 700
Core.PANEL_MAX_WIDTH, Core.PANEL_MAX_HEIGHT = 900, 800

local function round(value)
  return math.floor(value + 0.5)
end

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

local function windowPlace(field)
  return {
    read = function(db)
      local saved = db[field]
      return saved and { width = saved.width, height = saved.height, left = saved.left, top = saved.top } or nil
    end,
    write = function(db, value)
      if not (value and value.width) then
        db[field] = nil
        return
      end
      db[field] = {
        width = clamp(round(value.width), Core.PANEL_MIN_WIDTH, Core.PANEL_MAX_WIDTH),
        height = clamp(round(value.height), Core.PANEL_MIN_HEIGHT, Core.PANEL_MAX_HEIGHT),
        left = round(value.left),
        top = round(value.top),
      }
    end,
    same = function(a, b)
      if a == nil or b == nil then return a == b end
      return a.width == b.width and a.height == b.height and a.left == b.left and a.top == b.top
    end,
  }
end

Core.DEFAULT_TOAST_SOUND = "UI_BNET_TOAST"
Core.MAP_PIN_SIZES = {
  { key = "small", label = "Small" },
  { key = "medium", label = "Medium" },
  { key = "large", label = "Large" },
}

Core.POCKET_CAMP_COMBAT = {
  { key = "stay", label = "Stay" },
  { key = "fade", label = "Fade" },
  { key = "hide", label = "Hide" },
}

Core.POCKET_CAMP_MIN_SCALE, Core.POCKET_CAMP_MAX_SCALE = 50, 300

Core.pocketCampWidth = ns.Camp.pocketWidth
Core.pocketCampSeats = ns.Camp.pocketSeats

local function pocketWidth(field)
  return {
    read = function(db) return ns.Camp.pocketWidth(db[field]) end,
    write = function(db, value)
      value = ns.Camp.pocketWidth(value)
      if value == ns.Camp.LAYOUT.pocketColumns then value = nil end
      db[field] = value
    end,
  }
end

local SHARING = "Sharing"
local CREW_CHAT = "Crew chat"
local NOTIFICATIONS = "Notifications and display"
local TOASTS = "Toasts"
local POCKET_CAMP = "Pocket Camp"
local POCKET_CAMP_SHOWN = "Shown in the Pocket Camp"

local SETTINGS = {
  {
    key = "paused", section = SHARING, kind = "toggle",
    label = "Appear offline: send nothing, so your Crew sees you as offline",
    saved = onFlag("paused"), inSlot = true, stays = true,
  },
  {
    key = "diary", section = SHARING, kind = "toggle",
    label = "Keep a Diary: where you and your Crew went and what you did, day by day. It stays on this computer until you open Our story",
    saved = offFlag("diaryOff"),
  },
  {
    key = "crewChat", section = CREW_CHAT, kind = "toggle",
    label = "Join the Crew chat",
    saved = offFlag("crewChatOff"),
  },
  {
    key = "chatLines", section = NOTIFICATIONS, kind = "toggle",
    label = "Chat message for live events",
    saved = offFlag("chatLinesOff"),
  },
  {
    key = "awayPopup", section = NOTIFICATIONS, kind = "toggle",
    label = "Show While you were away on login",
    saved = offFlag("awayPopupOff"),
  },
  {
    key = "minimap", section = NOTIFICATIONS, kind = "toggle",
    label = "Show minimap button",
    -- WoW: LibDBIcon keeps the button's position and its hide flag in this table.
    saved = offFlag("hide", "minimap"),
  },
  {
    key = "camp", section = NOTIFICATIONS, kind = "toggle",
    label = "Show the Camp",
    saved = offFlag("campOff"),
  },
  {
    key = "seasons", section = NOTIFICATIONS, kind = "toggle", needs = "camp",
    label = "Seasonal decorations",
    saved = offFlag("seasonsOff"),
  },
  {
    key = "dayNight", section = NOTIFICATIONS, kind = "toggle", needs = "camp",
    label = "Day and night",
    saved = offFlag("dayNightOff"),
  },
  {
    key = "raceHeads", section = NOTIFICATIONS, kind = "toggle", needs = "camp",
    label = "Race-specific heads",
    saved = offFlag("raceHeadsOff"),
  },
  {
    key = "mapPins", section = NOTIFICATIONS, kind = "toggle",
    label = "Show your Crew on the world map",
    saved = offFlag("mapPinsOff"),
  },
  {
    key = "mapPinSize", section = NOTIFICATIONS, kind = "choice",
    label = "Map pin size", needs = "mapPins",
    choices = Core.MAP_PIN_SIZES,
    saved = oneOf("mapPinSize", Core.MAP_PIN_SIZES, "medium"),
  },
  {
    key = "panelPlace", section = NOTIFICATIONS, kind = "panelPlace",
    label = "BFF window size and position", button = "Reset",
    saved = windowPlace("panelPlace"), stays = true,
  },
  {
    key = "toasts", section = TOASTS, kind = "toggle",
    label = "Show toasts for live events",
    saved = offFlag("toastsOff"),
  },
  {
    key = "toastSound", section = TOASTS, kind = "sound",
    label = "Sound",
    saved = nilAsDefault("toastSound", Core.DEFAULT_TOAST_SOUND),
  },
  {
    key = "toastPosition", section = TOASTS, kind = "position",
    label = "Where toasts appear", button = "Move",
    saved = screenPosition("toastPosition"), stays = true,
  },
  {
    key = "pocketCamp", section = POCKET_CAMP, kind = "toggle",
    label = "Show the Pocket Camp",
    saved = offFlag("pocketCampOff"),
  },
  {
    key = "pocketCampOpacity", section = POCKET_CAMP, kind = "percent",
    label = "Backdrop opacity",
    saved = percent("pocketCampOpacity", 60),
  },
  {
    key = "pocketCampLocked", section = POCKET_CAMP, kind = "toggle",
    label = "Lock its position and size",
    saved = onFlag("pocketCampLocked"),
  },
  {
    key = "pocketCampCombat", section = POCKET_CAMP, kind = "choice",
    label = "In combat",
    choices = Core.POCKET_CAMP_COMBAT,
    saved = combatChoice("pocketCampCombatHide", "pocketCampCombatFades"),
  },
  {
    key = "pocketCampCombatFade", section = POCKET_CAMP, kind = "percent",
    label = "Fade to", shownWhen = { key = "pocketCampCombat", value = "fade" },
    saved = percent("pocketCampCombatFadeTo", 25),
  },
  {
    key = "pocketCampAlts", section = POCKET_CAMP_SHOWN, kind = "toggle", needs = "pocketCamp",
    label = "ALT over a Member playing an alt",
    saved = offFlag("pocketCampAltsOff"),
  },
  {
    key = "pocketCampSpares", section = POCKET_CAMP_SHOWN, kind = "toggle", needs = "pocketCamp",
    label = "A crate by the fire for unseen Spare notices",
    saved = offFlag("pocketCampSparesOff"),
  },
  { key = "pocketCampPosition", kind = "position", saved = screenPosition("pocketCampPosition"), stays = true },
  {
    key = "pocketCampScale", kind = "percent",
    saved = percent("pocketCampScale", 100, Core.POCKET_CAMP_MIN_SCALE, Core.POCKET_CAMP_MAX_SCALE),
  },
  { key = "pocketCampColumns", kind = "columns", saved = pocketWidth("pocketCampColumns") },
  { key = "dungeonsOffline", kind = "toggle", saved = offFlag("offlineOff", "together") },
  { key = "dungeonsAlts", kind = "toggle", saved = onFlag("alts", "together") },
  { key = "dungeonsNear", kind = "toggle", saved = onFlag("near", "together") },
  { key = "dungeonsAttunements", kind = "toggle", saved = offFlag("attunementsOff", "together") },
  { key = "dungeonsRaids", kind = "toggle", saved = onFlag("raids", "together") },
  { key = "catchesNames", kind = "toggle", saved = onFlag("names", "catches") },
}

local SETTING = {}
for _, setting in ipairs(SETTINGS) do SETTING[setting.key] = setting end

local function settingFor(key)
  local setting = SETTING[key]
  if not setting then error(("Core: no setting %q"):format(tostring(key)), 3) end
  return setting
end

local ON_CHANGE = {
  paused = function(self, paused)
    self.session.gossip:setPaused(paused)
    if self.session.slot.crew then self.listener("crewChanged") end
  end,
}

local function savedFor(self, setting)
  if setting.inSlot then return self.session.slot end
  return self.account
end

function settingIn(saved, key)
  return settingFor(key).saved.read(saved)
end

function changedSettings(self)
  local changed, defaults = {}, {}
  for _, setting in ipairs(SETTINGS) do
    local value = settingIn(self.account, setting.key)
    if not setting.stays and value ~= settingIn(defaults, setting.key) then changed[setting.key] = value end
  end
  return changed
end

function Core:setting(key)
  local setting = settingFor(key)
  return settingIn(savedFor(self, setting), key)
end

function Core:setSetting(key, value)
  local setting = settingFor(key)
  local saved, db = setting.saved, savedFor(self, setting)
  local before = saved.read(db)
  saved.write(db, value)
  local after = saved.read(db)
  if (saved.same or rawequal)(before, after) then return end
  local onChange = ON_CHANGE[key]
  if onChange then onChange(self, after) end
  self.listener("settingChanged", key, after)
end

function Core:settings()
  local sections, byTitle = {}, {}
  for _, setting in ipairs(SETTINGS) do
    local section = setting.section and byTitle[setting.section]
    if setting.section and not section then
      section = { title = setting.section, settings = {} }
      byTitle[setting.section] = section
      sections[#sections + 1] = section
    end
    if section then
      section.settings[#section.settings + 1] = {
        key = setting.key,
        kind = setting.kind,
        label = setting.label,
        value = self:setting(setting.key),
        choices = setting.choices,
        needs = setting.needs,
        button = setting.button,
        hidden = setting.shownWhen and self:setting(setting.shownWhen.key) ~= setting.shownWhen.value or nil,
      }
    end
  end
  return sections
end

function Core:setChatLines(on) self:setSetting("chatLines", on) end
function Core:isChatLinesOn() return self:setting("chatLines") end

function Core:setAwayPopup(on) self:setSetting("awayPopup", on) end
function Core:isAwayPopupOn() return self:setting("awayPopup") end

function Core:setToasts(on) self:setSetting("toasts", on) end
function Core:isToastsOn() return self:setting("toasts") end

function Core:setToastSound(name) self:setSetting("toastSound", name) end
function Core:toastSound() return self:setting("toastSound") end

Core.UNVEIL_SOUND = "UI_LEGENDARY_LOOT_TOAST"
function Core:unveilSound()
  if self:toastSound() == "none" then return nil end
  return Core.UNVEIL_SOUND
end

function Core:setToastPosition(x, y)
  self:setSetting("toastPosition", x and { x = x, y = y } or nil)
end

function Core:toastPosition()
  local position = self:setting("toastPosition")
  if not position then return nil end
  return position.x, position.y
end

function Core:setPocketCampPosition(x, y)
  self:setSetting("pocketCampPosition", x and { x = x, y = y } or nil)
end

function Core:setPocketCampScale(scale)
  self:setSetting("pocketCampScale", scale and scale * 100 or nil)
end

function Core:setPocketCampColumns(columns)
  self:setSetting("pocketCampColumns", columns)
end

function Core:setPanelPlace(width, height, left, top)
  self:setSetting("panelPlace", { width = width, height = height, left = left, top = top })
end

function Core:resetPanelPlace()
  self:setSetting("panelPlace", nil)
end

function Core:panelPlace(screenWidth, screenHeight)
  local saved = self:setting("panelPlace")
  if not saved then
    return { width = math.min(Core.PANEL_WIDTH, screenWidth), height = math.min(Core.PANEL_HEIGHT, screenHeight) }
  end
  local width = math.min(saved.width, screenWidth)
  local height = math.min(saved.height, screenHeight)
  return {
    width = width,
    height = height,
    left = clamp(saved.left, 0, screenWidth - width),
    top = clamp(saved.top, height, screenHeight),
  }
end

function Core:setPaused(paused) self:setSetting("paused", paused) end
function Core:isPaused() return self:setting("paused") end

function Core:setMinimapShown(shown) self:setSetting("minimap", shown) end
function Core:isMinimapShown() return self:setting("minimap") end

function Core:minimapIcon()
  return savedIn(self.account, "minimap")
end

function Core:ruleset()
  local entry = self.slots.entry
  local serverIds = {}
  for i, id in ipairs(entry.serverIds) do serverIds[i] = id end
  return {
    key = self.slots.key,
    realmName = self.facts.realmName,
    recordId = entry.recordId,
    faction = entry.faction,
    serverId = self.facts.serverId,
    serverIds = serverIds,
    name = entry.name,
    unplacedCrew = self.slots:waiting(),
    provisional = self.session.slot.provisional == true,
    repair = self.rulesetRepair,
  }
end

local SEPARATE = "BFF keeps a separate Crew for each %s and faction."
local ASK = SEPARATE .. " It can't tell which one your Crew from before belongs to. Is this where your Crew is?"
local OFFER = "Your Crew on %s hasn't heard from anyone yet. If your friends play this faction, bring it here."

local function worldWord(self)
  return self.facts.realmName and "realm" or "Ruleset"
end

local function placeOf(crew, world)
  local where = crew.name or (crew.character and ("%s's %s"):format(crew.character, world)) or "another " .. world
  return crew.faction and ("%s (%s)"):format(where, crew.faction) or where
end

local function hintFor(crews, world)
  if #crews == 0 then return nil end
  local places = {}
  for i, crew in ipairs(crews) do places[i] = placeOf(crew, world) end
  local where = #crews == 1 and "Your Crew is on %s, so log in a Character there to see it."
    or "Your Crews are on %s, so log in a Character there to see them."
  return ("%s %s You can also start or join another Crew here."):format(
    SEPARATE:format(world), where:format(ns.Text.list(places)))
end

function Core:importOffer()
  local crews = self:crews()
  local isFirstTime = #crews.list == 0 and #crews.left == 0 and #self.slots:elsewhere().crews == 0 and not self.slots:waiting()
  return isFirstTime and "section" or "link"
end

function Core:elsewhere()
  local found = self.slots:elsewhere()
  local world = worldWord(self)
  return {
    hint = hintFor(found.crews, world),
    ask = found.ask and ASK:format(world) or nil,
    offer = found.offer and OFFER:format(placeOf(found.offer, world)) or nil,
  }
end

local function confirmRuleset(self)
  self.session.slot.syncedAt = self.now()
  if not self.session.slot.provisional then return end
  self.session.slot.provisional = nil
  traceRuleset(self, "confirmed by a Member")
end

function Core:rulesetNamed(name)
  name = ns.Slots.facts({ name = name }).name
  if not self.slots:rename(name) then return end
  traceRuleset(self, "named " .. name)
  self.listener("changed")
end

local LEAVING = "Leaving the Crew. It finishes once BFF's channel is reachable."
local PAUSED = "You appear offline: the others don't see you. Change it in Settings."
local WAITING = "Waiting for your Crew. Members show up when they or someone who has seen them is online."

local CAPPED = "The game won't let BFF into any channel for your Crew. Try again later."

function Core:channel()
  local crew = self:crew()
  if crew and (crew.leaving or not self:isPaused()) then return crew end
  return nil
end


function Core:crew()
  local saved = self.session.slot.crew
  if not saved then return nil end
  local generation = saved.generation or 0
  local channel, password = ns.CrewCode.channel(saved.code, generation)
  local alone = not self.session.ledger:knowsOthers()
  local status, waiting
  if saved.leaving then
    status = LEAVING
  elseif self.session.channelCapped then
    status, waiting = CAPPED, alone or nil
  elseif self:isPaused() then
    status = PAUSED
  elseif alone then
    status, waiting = WAITING, true
  end
  return {
    code = saved.code,
    channel = channel,
    password = password,
    leaving = saved.leaving,
    alone = alone,
    joined = saved.joined == true,
    status = status,
    waiting = waiting,
    capped = self.session.channelCapped == true,
    generation = generation,
    generationFrom = self.session.generationFrom,
    moves = self.session:moveCount(),
  }
end

local MIN_NAME, MAX_NAME = 2, 16

local function utf8Chars(s)
  local chars = {}
  for char in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = char end
  return chars
end

local function utf8Length(s)
  return #s:gsub("[\128-\191]", "")
end

local function validName(name)
  if type(name) ~= "string" then return nil end
  name = name:match("^%s*(.-)%s*$")
  local length = utf8Length(name)
  if length < MIN_NAME or length > MAX_NAME then return nil end
  return name
end

local function nameInEarlierCrew(self, code)
  code = code and ns.CrewCode.normalise(code)
  if not code then return nil end
  local id, wasLeft = self.slots:withCode(code)
  if not wasLeft then id = self.slots:waitingWithCode(code) end
  return id and validName(self.slots:ledger(id):displayName()) or nil
end

function Core:displayName(code)
  return nameInEarlierCrew(self, code) or self.session.ledger:displayName()
end

local function nameOrCurrent(self, displayName)
  if displayName == nil then return self.session.ledger:displayName() end
  return validName(displayName)
end

local function switchSlot(self, id, carryFrom)
  openSession(self, id, false)
  local ledger = self.session.ledger
  if carryFrom then ledger:carryOwn(carryFrom) end
  if self.whatsNewState.version then ledger:writeOwn({ bff = self.whatsNewState.version }) end
  if self.ownLegacyPoints then ledger:writeOwn({ legacyPoints = self.ownLegacyPoints }) end
  if self.character then ledger:updateOwn(self.character) end
  self.linkUp = false
  updateLink(self)
end

local bindCrew

local function guidOf(self)
  return type(self.character) == "table" and self.character.guid or self.facts.guid
end

local function enter(self, code, displayName, joining)
  local id, wasLeft = self.slots:withCode(code)
  local left = wasLeft and self.slots:slot(id).crew or nil
  if left then
    switchSlot(self, id)
    self.slots:rejoin(id, guidOf(self))
  else
    local adopted, playing = self.session.id, self.session.ledger:playing()
    self.slots:adopt(adopted, guidOf(self))
    openSession(self, adopted, self.session.initialLogin)
    self.session.ledger:keepPlaying(playing)
    self.session.goals:clear()
  end
  self.session.slot.catchTypesTold = nil
  local generation = left and left.generation or nil
  self.session.ledger:writeOwn({ displayName = displayName, left = false, joinedAt = self.now(), generation = generation or false })
  self.session:sendOwnNow()
  local unheard = joining and (not left or left.unheard) or nil
  self.session.slot.crew = { code = code, joined = joining or nil, generation = generation, unheard = unheard }
  if joining and not left then self.session:holdNewId() end
  if left then self:raiseGeneration() end
  if joining then self.session.feed:ownJoined() end
  self.listener("crewChanged")
  updateLink(self)
  return self:crew()
end

local function cardAnswer(self, answer)
  if self.session.slot.crew then return nil, "inCrew" end
  local result = answer()
  if not result then return nil, "notWaiting" end
  return result
end

local function takeSlot(self, id, how, displayName)
  switchSlot(self, id)
  if displayName and displayName ~= self.session.ledger:displayName() then self.session.ledger:writeOwn({ displayName = displayName }) end
  self:raiseGeneration()
  self.session:sendOwnNow()
  traceRuleset(self, how)
  self.listener("crewChanged")
  return self:crew()
end

function Core:placeCrewHere()
  return cardAnswer(self, function()
    local slot, id = self.slots:placeHere(guidOf(self))
    return slot and takeSlot(self, id, "placed the Crew saved before Rulesets here (asked)")
  end)
end

function Core:bringCrewHere()
  return cardAnswer(self, function()
    local slot, id = self.slots:bringHere(guidOf(self))
    return slot and takeSlot(self, id, "brought the Crew over from the other faction")
  end)
end

function Core:startFresh()
  return cardAnswer(self, function()
    if not self.slots:decline() then return false end
    traceRuleset(self, "started fresh, leaving the Crew saved before Rulesets")
    self.listener("crewChanged")
    return true
  end)
end

local stepOut, switchBlocked, characterNameOf

local function takeSettings(self, saved)
  local defaults = {}
  for _, setting in ipairs(SETTINGS) do
    local value, default = saved[setting.key], settingIn(defaults, setting.key)
    local isYours = setting.stays or settingIn(self.account, setting.key) ~= default
    if not isYours and type(value) == type(default) then self:setSetting(setting.key, value) end
  end
end

local IMPORT_BLOCKED = { lockdown = "importLockdown", leaving = "importLeaving" }

function Core:readBackup(pasted)
  local content, reason = ns.Backup.read(pasted)
  if not content then return nil, reason end
  local isYours = not guidOf(self) or ns.Backup.holds(content, guidOf(self))
  return {
    content = content,
    title = ("Your backup from %s has:"):format(ns.Text.longDate(content.at, self.utcOffset)),
    lines = ns.Backup.summary(content),
    question = not isYours
      and ("%s isn't in this backup. Don't import it if this is another WoW account."):format(characterNameOf(self)) or nil,
  }
end

function Core:importBackup(backup)
  local blocked = switchBlocked(self)
  if blocked then return nil, IMPORT_BLOCKED[blocked] end
  local restoredIds, reason = ns.Backup.into(self.account, backup.content, self.random)
  if not restoredIds then return nil, reason end
  self.slots = ns.Slots.open(self.account, self.facts, self.random, self.now)
  local id = self.slots.openedId
  if self.slots:slot(id).crew then self.slots:moveIntoCrew(id) end
  switchSlot(self, id)
  self.session:imported()
  for _, restored in ipairs(restoredIds) do ns.StoryNews.caughtUp(self.account.crews[restored], self.now()) end
  self:raiseGeneration()
  self.doings:clear()
  traceRuleset(self, "imported a backup")
  takeSettings(self, type(backup.content.settings) == "table" and backup.content.settings or {})
  self.listener("crewChanged")
  return { inCrew = self.session.slot.crew ~= nil }
end

local function joinWaiting(self, id, name)
  local blocked = self.session.slot.crew and switchBlocked(self)
  if blocked then return nil, blocked end
  local _, replaced = self.slots:placeWaiting(id, guidOf(self))
  local how = "placed the Crew saved before Rulesets here (joined its code%s)"
  return takeSlot(self, id, how:format(replaced and ", replacing the Crew joined under a new Member id" or ""), name)
end

function Core:startCrew(displayName)
  local name = nameOrCurrent(self, displayName)
  if not name then return nil, "invalidName" end
  local ok, blocked = stepOut(self)
  if not ok then return nil, blocked end
  return enter(self, ns.CrewCode.generate(self.random), name)
end

function Core:joinCrew(code, displayName)
  code = ns.CrewCode.normalise(code)
  if not code then return nil, "invalidCode" end
  local current = self.session.slot.crew
  local name = nameOrCurrent(self, displayName)
  if not name then return nil, "invalidName" end
  local waiting = self.slots:waitingWithCode(code)
  if waiting then return joinWaiting(self, waiting, name) end
  if not current or current.code ~= code then
    local id, wasLeft = self.slots:withCode(code)
    if id and not wasLeft then return self:switchCrew(id) end
    local ok, blocked = stepOut(self)
    if not ok then return nil, blocked end
    return enter(self, code, name, true)
  end

  if current.leaving then
    current.leaving = nil
    self.session.ledger:writeOwn({ displayName = name, left = false })
    self.session:sendOwnNow()
  end
  return self:crew()
end

local LOCKED = "Can't switch Crew right now. The game blocks addon messages in combat and instances."
local STILL_LEAVING = "Can't switch Crew until your leave finishes."
local SHORT_LABEL = 18
local MAX_LABEL = 32
Core.MAX_CREW_LABEL = MAX_LABEL
local NAMES_SHOWN = 2

local function shortened(label)
  local chars = utf8Chars(label)
  if #chars <= SHORT_LABEL then return label end
  return table.concat(chars, "", 1, SHORT_LABEL - 1) .. "…"
end

local function defaultLabel(slot, ledger)
  local names = ledger:otherNames()
  if #names == 0 then
    local crew = type(slot.crew) == "table" and slot.crew
    return crew and ("Crew " .. crew.code) or "A Crew"
  end
  local shown = table.concat(names, ", ", 1, math.min(#names, NAMES_SHOWN))
  if #names > NAMES_SHOWN then shown = ("%s +%d"):format(shown, #names - NAMES_SHOWN) end
  return shown
end

function labelOf(slot, ledger)
  return type(slot.label) == "string" and slot.label or defaultLabel(slot, ledger)
end

local function sinceText(self, time, prefix, never)
  if type(time) ~= "number" then return never end
  return prefix .. ns.Text.since(self.now() - time)
end

local function withDetail(label, detail)
  return detail and ("%s · %s"):format(label, detail) or label
end

local function crewRow(self, id, locked)
  local slot, ledger = self.slots:slot(id), self.slots:ledger(id)
  local label = labelOf(slot, ledger)
  local current = id == self.session.id
  local latest = ledger:latestCharacter()
  local lastPlayed = sinceText(self, latest and latest.lastPlayed, "last played ", nil)
  return {
    id = id,
    label = label,
    headerLabel = shortened(label),
    pickText = withDetail(label, lastPlayed),
    renamed = type(slot.label) == "string",
    current = current,
    locked = locked and not current or nil,
    lastPlayed = lastPlayed,
    synced = sinceText(self, slot.syncedAt, "last synced ", "not synced yet"),
  }
end

function characterNameOf(self)
  local name = type(self.character) == "table" and self.character.name
  return type(name) == "string" and name or "this Character"
end

local function alsoInLine(rows)
  local others = {}
  for _, row in ipairs(rows) do
    if not row.current then others[#others + 1] = withDetail(row.label, row.synced) end
  end
  return #others > 0 and "Also in: " .. table.concat(others, "; ") or nil
end

function switchBlocked(self)
  if self.session:leaving() then return "leaving", STILL_LEAVING end
  if self.lockdown() then return "lockdown", LOCKED end
  return nil
end

function Core:crewFooter()
  local crew = self:crew()
  if not crew then return nil end
  local status = not crew.waiting and crew.status or nil
  local alsoIn = self:crews().alsoIn
  if status and alsoIn then return status .. "\n" .. alsoIn end
  return status or alsoIn
end

function Core:crews()
  local ids, leftIds = self.slots:ids()
  local _, lockedText = switchBlocked(self)
  local locked = lockedText ~= nil
  local inCrew = self.session.slot.crew ~= nil
  local list, left = {}, {}
  for _, id in ipairs(ids) do list[#list + 1] = crewRow(self, id, locked) end
  for _, id in ipairs(leftIds) do
    local row = crewRow(self, id, locked and inCrew)
    row.leftText = sinceText(self, self.slots:slot(id).leftAt, "left ", nil)
    row.leftLine = withDetail(row.label, row.leftText)
    left[#left + 1] = row
  end
  return {
    list = list,
    left = left,
    leftButton = #left > 0 and ("Left Crews (%d)"):format(#left) or nil,
    current = inCrew and crewRow(self, self.session.id) or nil,
    header = inCrew or nil,
    menu = (inCrew or #list > 0) or nil,
    alsoIn = inCrew and alsoInLine(list) or nil,
    picker = not inCrew and #list > 0 and ("Who is %s playing with?"):format(characterNameOf(self)) or nil,
    locked = locked or nil,
    lockedText = lockedText,
  }
end

local function listed(list, id)
  for _, other in ipairs(list) do
    if other == id then return true end
  end
  return false
end

function Core:switchCrew(id)
  if id == self.session.id and self.session.slot.crew then return self:crew() end
  if not listed((self.slots:ids()), id) then return nil, "unknownCrew" end
  local blocked = switchBlocked(self)
  if blocked then return nil, blocked end
  return bindCrew(self, id)
end

function bindCrew(self, id)
  switchSlot(self, id)
  self.slots:use(id, guidOf(self))
  self:raiseGeneration()
  traceRuleset(self, "switched Crew")
  self.listener("crewChanged")
  return self:crew()
end

function stepOut(self)
  if not self.session.slot.crew then return true end
  local blocked = switchBlocked(self)
  if blocked then return nil, blocked end
  local name = self.session.ledger:displayName()
  switchSlot(self, (self.slots:blank()))
  if name then self.session.ledger:writeOwn({ displayName = name }) end
  traceRuleset(self, "stepped out to start or join another Crew")
  return true
end

function Core:startAnother()
  if not self.session.slot.crew then return true end
  local ok, blocked = stepOut(self)
  if not ok then return nil, blocked end
  self.listener("crewChanged")
  return true
end

function Core:renameCrew(label)
  if not self.session.slot.crew then return nil, "noCrew" end
  if label ~= nil and type(label) ~= "string" then return nil, "invalidLabel" end
  label = label and label:match("^%s*(.-)%s*$") or ""
  if #utf8Chars(label) > MAX_LABEL then return nil, "invalidLabel" end
  self.session.slot.label = label ~= "" and label or nil
  self.listener("changed")
  return true
end

function Core:rejoinCrew(id)
  local _, leftIds = self.slots:ids()
  if not listed(leftIds, id) then return nil, "unknownCrew" end
  local blocked = self.session.slot.crew and switchBlocked(self)
  if blocked then return nil, blocked end
  local slot = self.slots:slot(id)
  local name = validName(self.slots:ledger(id):displayName()) or nameOrCurrent(self, nil)
  return enter(self, slot.crew.code, name, true)
end

function Core:deleteLeftCrew(id)
  if not self.slots:delete(id) then return nil, "unknownCrew" end
  self.listener("changed")
  return true
end

function Core:setDisplayName(displayName)
  local name = validName(displayName)
  if not name then return nil, "invalidName" end
  if name ~= self.session.ledger:displayName() then
    self.session.ledger:writeOwn({ displayName = name })
    self.session:ownChanged("displayName", "now")
  end
  return true
end

local function ownLook(self)
  local own = self.session.ledger:own()
  local look = own and own.look
  return ns.Look.hat(look), ns.Look.pet(look)
end

function Core:look()
  local hat, pet = ownLook(self)
  return { hat = hat, hatLabel = ns.Look.hatLabel(hat), pet = pet, petLabel = ns.Look.petLabel(pet) }
end

local function chosenKey(key)
  return key ~= "none" and key or nil
end

function Core:setLook(look)
  if type(look) ~= "table" then return nil, "unknownHat" end
  if look.hat ~= nil and not ns.Look.knownHat(look.hat) then return nil, "unknownHat" end
  if look.pet ~= nil and not ns.Look.knownPet(look.pet) then return nil, "unknownPet" end
  local oldHat, oldPet = ownLook(self)
  local hat, pet = oldHat, oldPet
  if look.hat ~= nil then hat = chosenKey(look.hat) end
  if look.pet ~= nil then pet = chosenKey(look.pet) end
  if hat ~= oldHat or pet ~= oldPet then
    self.session.ledger:writeOwn({ look = (hat or pet) and { hat = hat, pet = pet } or false })
    self.session:ownChanged("look", "now")
    self.session:cardProgress("count", "looks")
  end
  return true
end

function Core:setMain(guid)
  local own = self.session.ledger:own()
  if not (own and type(guid) == "string" and own.characters[guid]) then
    return nil, "unknownCharacter"
  end
  if self.session.ledger:writeOwn({ main = guid }) then self.session:ownChanged("main", "now") end
  return true
end

function Core:canRemoveAlt(memberId, guid)
  local ledger = self.session.ledger
  if memberId ~= ledger:memberId() then return nil, "unknownMember" end
  local own = ledger:own()
  for id, record in ledger:records() do
    if id ~= memberId and not record.left and record.characters[guid] then return nil, "otherInstall" end
  end
  if not (own and own.characters[guid]) then return nil, "unknownCharacter" end
  if guid == ledger:playing() then return nil, "playingCharacter" end
  if guid == own.main then return nil, "mainCharacter" end
  if self.session.spares:hasOpenClaim(guid) then return nil, "altClaim" end
  return true
end

function Core:removeAlt(memberId, guid)
  local ok, reason = self:canRemoveAlt(memberId, guid)
  if not ok then return nil, reason end
  self.session.ledger:keepCharacters(function(other) return other ~= guid end)
  self.session:ownChanged("altRemoved", "now", { guid = guid })
  return true
end

function Core:removeMember(id)
  if not self.session:removeMember(id) then return nil, "unknownMember" end
  self.where:forget(id)
  self.online[id] = nil
  self.doings:forget(id)
  self.listener("changed")
  return true
end

function Core:readdMember(id)
  if not self.session:readdMember(id) then return nil, "unknownMember" end
  self.listener("changed")
  return true
end

function Core:removed()
  local removed = {}
  for id, member in self.session.ledger:removed() do
    removed[#removed + 1] = { memberId = id, displayName = member.displayName }
  end
  table.sort(removed, function(a, b)
    local x, y = (a.displayName or ""):lower(), (b.displayName or ""):lower()
    if x ~= y then return x < y end
    return a.memberId < b.memberId
  end)
  return removed
end

local function finishLeaving(self, leftElsewhere)
  local crew = self.session.slot.crew
  if self.linkUp and not leftElsewhere then self.session:sendTombstone() end
  self.session.spares:clear()
  local label = labelOf(self.session.slot, self.session.ledger)
  crew.leaving, crew.left = nil, true
  self.session.slot.leftAt = self.now()
  local joinFailure = self.session.slot.joinFailure
  switchSlot(self, self.slots:leave(self.session.id), self.session.ledger)
  self.session.slot.joinFailure = joinFailure
  self.doings:clear()
  self.listener("crewChanged")
  self.listener("notice", leftElsewhere and "leftCrewElsewhere" or "leftCrew", { crew = label })
end

function followLeave(self)
  if not self.session.leftElsewhere then return end
  self.session.ledger:writeOwn({ left = true })
  finishLeaving(self, true)
end

function Core:leaveCrew()
  local crew = self.session.slot.crew
  if not crew then return nil, "noCrew" end
  if crew.leaving then return true end
  crew.leaving = true
  self.session.ledger:writeOwn({ left = true })
  if self.linkUp or self.session.linkFailed or self.session.channelCapped then
    finishLeaving(self)
  else
    self.listener(self:isPaused() and "crewChanged" or "changed")
  end
  return true
end

function Core:raiseGeneration()
  return self.session:raiseGeneration()
end

Core.MAX_MOVES = ns.CrewSession.MAX_MOVES

function Core:channelBroken()
  if not self.session.slot.crew then return end
  if self.session:channelBroken() == "leave" then finishLeaving(self) end
end

Core.SEARCH_AHEAD = 5

local SEARCH_REFUSED = { searching = "alreadySearching", settling = "searchSettling", lockdown = "searchLockdown" }
local SEARCH_FAILED = {
  empty = "crewNotFound",
  strangers = "searchStrangers",
  broken = "searchBroken",
  noAnswer = "searchNoAnswer",
  lockdown = "searchLockdown",
}

local function searchFailure(session, why, asked)
  if why ~= "empty" then return SEARCH_FAILED[why] end
  if session:everyoneHere() then return "everyoneHere" end
  if asked then return "crewAsked" end
  return (session.slot.crew.generation or 0) > 0 and "crewMayBeBehind" or SEARCH_FAILED.empty
end

local function searchStillWanted(self, crew, quiet)
  return self.session.slot.crew == crew and not crew.leaving and (not quiet or crew.unheard)
end

function Core:searched(crew, found, why, quiet, asked)
  if not searchStillWanted(self, crew, quiet) then return end
  local ledger = self.session.ledger
  if found and ledger:needsKnownName() and not ledger:anyMemberNamed(found.names) then found, why = nil, "strangers" end
  if quiet and (why == "cancelled" or why == "lockdown") then self.session:unheardSearch(false) end
  if not found then
    local notice = searchFailure(self.session, why, asked)
    if notice and not quiet then self.listener("notice", notice) end
    return
  end
  if not self.session:moveUpTo(found.generation, "found the Crew there") then return end
  self.listener("crewChanged")
  self.listener("notice", "crewFound")
end

function Core:searchAhead(quiet)
  local crew = self:channel()
  if not crew or crew.leaving then return false, "noCrew" end
  if self.lockdown() then return false, "searchLockdown" end
  local channels = {}
  for i = 1, Core.SEARCH_AHEAD do
    local generation = crew.generation + i
    local channel, password = ns.CrewCode.channel(crew.code, generation)
    channels[i] = { generation = generation, channel = channel, password = password }
  end
  local saved = self.session.slot.crew
  local function keepSearching()
    return searchStillWanted(self, saved, quiet) and (not quiet or self.linkUp)
  end
  local asked = not quiet and self.session:askMissing()
  local function done(found, why)
    self:searched(saved, found, why, quiet, asked)
  end
  local started, refused = self.link.search(channels, done, keepSearching)
  if not started then return false, SEARCH_REFUSED[refused] end
  return true
end

local JOIN_FAILURES = { wrongPassword = true, tooManyChannels = true, stuckChannel = true }

function Core:joinFailed(kind)
  local crew = self.session.slot.crew
  if not crew or not JOIN_FAILURES[kind] then return end
  self.session.linkFailed = true
  self.session.slot.joinFailure = { kind = kind, at = self.now() }
  if crew.leaving then
    finishLeaving(self)
  else
    self.listener("notice", kind)
  end
end

function Core:joinFailure()
  local saved = self.session.slot.joinFailure
  if type(saved) ~= "table" or not JOIN_FAILURES[saved.kind] or type(saved.at) ~= "number" then return nil end
  return { kind = saved.kind, at = saved.at }
end

function Core:up()
  self.linkUp = true
  self.session.linkFailed = nil
  self.session.slot.joinFailure = nil
  if self.session:leaving() then
    finishLeaving(self)
  else
    updateLink(self)
  end
end

function Core:down()
  if self.session.compact then self.session.compact:reset() end
  self.linkUp = false
  updateLink(self)
end

-- WoW: a Character leaving the channel has logged out.
function Core:gone(name)
  if type(name) ~= "string" then return end
  if self.session.compact then self.session.compact:forget(name) end
  self.session.gossip:peerGone(name)
  if self.session.ledger:wentAway(name) then checkOnline(self) end
end

-- WoW: some clients get no channel member list, so a whisper can come from a
-- Character not seen in the channel.
function Core:fromKnownMember(message)
  if type(message) ~= "string" or not self.session.slot.crew then return false end
  local decoded = ns.Codec.decode(message)
  local id = type(decoded) == "table" and decoded.from
  return type(id) == "string" and id ~= self.session.ledger:memberId()
    and self.session.ledger:record(id) ~= nil and not self.session.ledger:isRemoved(id)
end

function Core:heldFrom(name, message)
  if type(message) ~= "string" or type(name) ~= "string" or not self.session.slot.crew then return end
  if not self.session.compact or not ns.Compact.kind(message) or type(self.link.whisper) ~= "function" then return end
  if not self.session.ledger:isKnownMembersCharacter(name) then return end
  local introduction = self.session.gossip:introduction(name)
  if introduction then whisperTo(self, introduction, { name }) end
end

function Core:sendFailed(name)
  if type(name) == "string" then self.session.gossip:sendFailed(name) end
end

-- WoW: the channel echoes your own messages back to you.
function Core:received(message, from)
  if type(message) ~= "string" or not self.session.slot.crew then return end
  local decoded, reason
  if self.session.compact then
    decoded, reason = self.session.compact:incoming(message, from)
  else
    decoded, reason = ns.Codec.decode(message)
  end
  if self.trace and reason then
    self.trace(("receive · %s · %d B"):format(reason, #message))
  end
  if reason == "newer" then
    if not self.session.toldOutOfDate then
      self.session.toldOutOfDate = true
      self.listener("notice", "outOfDate")
    end
    return
  end
  if type(decoded) ~= "table" or type(decoded.from) ~= "string" then
    if self.trace and not reason then self.trace(("receive · invalid (no sender) · %d B"):format(#message)) end
    return
  end
  if decoded.from == self.session.ledger:memberId() then
    if self.trace then self.trace(("receive %s from you · ignored"):format(tostring(decoded.type))) end
    return
  end

  self.session.ledger:heard(decoded.from)
  self.session:heardFriend()
  local changed = false
  if decoded.type == "WHERE" then
    local kept = not self.session.ledger:isRemoved(decoded.from) and self.where:heard(decoded.from, decoded)
    if self.trace then
      self.trace(("receive WHERE from %s · %s"):format(traceName(self, decoded.from), kept and "ok" or "ignored"))
    end
    if kept then self.listener("moved") end
  elseif decoded.type == "DOING" then
    local kept, quest = false, false
    if not self.session.ledger:isRemoved(decoded.from) then kept, quest = self.doings:heard(decoded.from, decoded) end
    if self.trace then
      self.trace(("receive DOING from %s · %s"):format(traceName(self, decoded.from), kept and "ok" or "ignored"))
    end
    if kept and self.session.pocket:on() then
      changed = true
      if quest and self.session.feed:isSettled() then self.session.pocket:animateMember("quest", decoded.from, sceneOf(self)) end
    end
  elseif decoded.type == "DIGEST" and type(decoded.versions) == "table" then
    confirmRuleset(self)
    local partial = decoded.partial == true
    if self.trace then
      self.trace(("receive DIGEST from %s · ok%s · %s"):format(traceName(self, decoded.from),
        partial and " (more in turn)" or "", traceVersions(self, decoded.versions)))
    end
    self.session.gossip:digestReceived(decoded.versions, partial, decoded.turns == true, from)
  elseif decoded.type == "DATA" and type(decoded.records) == "table" then
    confirmRuleset(self)
    changed = self.session:dataReceived(decoded.records, decoded.from, type(from) == "string")
    followLeave(self)
  elseif self.trace then
    self.trace(("receive %s from %s · ignored (unknown)"):format(tostring(decoded.type), traceName(self, decoded.from)))
  end
  if onlineChanged(self) or changed then self.listener("changed") end
end
