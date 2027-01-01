local _, ns = ...

local CrewSession = {}
CrewSession.__index = CrewSession
ns.CrewSession = CrewSession

CrewSession.MAX_MOVES = 5
CrewSession.UNHEARD_WAIT_SECONDS = 15
CrewSession.CREW_CHAT_REFUSED = "The game won't let you into %s. Pick a new name."

function CrewSession.new(host, id, slot, initialLogin, reloaded)
  local self = setmetatable({
    host = host,
    id = id,
    slot = slot,
    initialLogin = initialLogin == true,
    listener = host.listener,
    generationFrom = "saved",
    playTimesDue = true,
  }, CrewSession)
  self.ledger = ns.Ledger.new(slot, host.now, host.random, initialLogin, host.inChannel)
  local crew = slot.crew
  if crew and crew.joined and not slot.syncedAt and not self.ledger:needsKnownName() then
    crew.unheard = true
  end
  self.feed = ns.Feed.new(slot, self.ledger, host.now, host.maxLevel, initialLogin, host.itemLink, host.itemLook)
  self.spares = ns.Spares.new({
    db = slot,
    ledger = self.ledger,
    feed = self.feed,
    now = host.now,
    listener = host.listener,
    initialLogin = initialLogin,
    itemLink = host.itemLink,
    findItem = host.findItem,
  })
  self.card = ns.CardProgress.new({
    slot = slot, ledger = self.ledger, now = host.now, weeks = host.cardWeek,
    statistics = host.statistics, hardcore = host.hardcore,
  })
  self.quilt = ns.Quilt.new({
    slot = slot, ledger = self.ledger, now = host.now, weeks = host.cardWeek, card = self.card, following = self.feed:isSettled(),
    showsPrize = function() return host.setting("camp") end,
  })
  self.goals = ns.Goals.new(slot, self.ledger, host.now, host.maxLevel, self.quilt)
  self.diary = ns.Diary.new({
    slot = slot,
    ledger = self.ledger,
    on = function() return host.setting("diary") end,
    zoneOf = host.zoneOf,
  })
  self.diary:begin(self.feed:kept())
  self.pocket = ns.Pocket.new({
    now = host.now,
    rows = host.rows,
    ledger = self.ledger,
    feed = self.feed,
    goals = self.goals,
    spares = self.spares,
    doings = host.doings,
    listener = host.listener,
    on = function() return slot.crew ~= nil and host.setting("camp") and host.setting("pocketCamp") end,
    setting = host.setting,
    spot = host.spot,
  })
  self.stray = ns.Stray.new(slot, host.now, host.random)
  self.gossip = host.Gossip.new(self.ledger, host.now, host.random, host.send, host.beforeOwn)
  if host.compact and self.gossip.published then self.compact = ns.Compact.new(self.ledger, self.gossip) end
  local loadedVersion = slot.crew and not reloaded and self.ledger:loadedFromDisk()
  local listenFrom = slot.crew and (self.ledger:catchingUpFrom() or loadedVersion)
  if slot.crew and self.ledger:isNewId() then
    self:holdNewId()
  elseif listenFrom and self.gossip.listenFirst then
    self.gossip:listenFirst(listenFrom)
  end
  self.gossip.caughtUp = function() return self:recogniseYou(true) end
  self.gossip:setPaused(host.paused(slot))
  if host.whisper then
    self.splitCrew = ns.SplitCrew.new(slot, self.ledger, host.now, function(names)
      host.whisper(self.gossip:digest(), names)
    end, host.trace)
  end
  self.playTimes = ns.PlayTimes.new(slot, host.now)
  if initialLogin or type(slot.channelMoves) ~= "table" then slot.channelMoves = { count = 0 } end
  return self
end

function CrewSession:holdNewId()
  if not self.gossip.holdNewId then return end
  self.ledger:holdNewId()
  self.gossip:holdNewId()
end

function CrewSession:heardFriend()
  if self.gossip.heardFriend then self.gossip:heardFriend() end
end

function CrewSession:leaving()
  local crew = self.slot.crew
  return crew ~= nil and crew.leaving == true
end

function CrewSession:aloneByTheFire()
  local crew = self.slot.crew
  return crew ~= nil and not crew.leaving and not self.ledger:knowsOthers() and self.host.setting("camp")
end

function CrewSession:strayWanted()
  local own = self.ledger:own()
  return self:aloneByTheFire() and own ~= nil and ns.Look.pet(own.look) == nil
end

function CrewSession:mourns()
  local own = self.ledger:own()
  return self.mourning and own ~= nil and ns.Look.pet(own.look) ~= nil
end

function CrewSession:questMarks(guid)
  local slot = self.slot
  slot.questMarks = type(slot.questMarks) == "table" and slot.questMarks or {}
  local marks = slot.questMarks[guid]
  if type(marks) ~= "table" then
    marks = {}
    slot.questMarks[guid] = marks
  end
  return marks
end

function CrewSession:moveCount()
  return self.slot.channelMoves.count
end

function CrewSession:checkGoals(quiet)
  if not self.slot.crew then return end
  local reached = self.goals:check(quiet)
  if #reached > 0 then self.host.announce(self.feed:goalsReached(reached)) end
end

function CrewSession:checkCard(quiet)
  if not self.slot.crew or self:leaving() then return {} end
  local news = self.quilt:update(quiet or not self.goals:isSettled())
  if #news > 0 then self.host.announce(self.feed:cardNews(news)) end
  return news
end

local function saysItAll(news, week, mission)
  for _, item in ipairs(news) do
    if item.week == week and (item.mission == mission.key or item.kind == "card" and mission.group ~= "epic") then return true end
  end
  return false
end

local function tellOwnMissions(self, keys, week, news)
  for _, key in ipairs(keys) do
    local mission = ns.Missions.byKey(key)
    if not saysItAll(news, week, mission) then self.host.missionDone(mission) end
  end
end

function CrewSession:crewChatValue()
  if not self.slot.crew then return nil end
  return ns.CrewChat.newest(self.ledger)
end

local function memberName(self, id)
  local record = self.ledger:record(id)
  return record and record.displayName or tostring(id)
end

local function crewChatNews(self, value, seen)
  if not value or value.by == self.ledger:memberId() then return nil end
  if seen and value.setAt <= seen.setAt then return nil end
  local who = memberName(self, value.by)
  if not value.name then return ("%s cleared the Crew chat."):format(who) end
  return ("%s set the Crew chat to %s."):format(who, value.name)
end

function CrewSession:noticeCrewChat()
  local crew = self.slot.crew
  if not crew or crew.leaving then return end
  local value, seen = self:crewChatValue(), self.slot.crewChatSeen
  if type(seen) ~= "table" then seen = nil end
  if ns.CrewChat.same(value, seen) then return end
  self.slot.crewChatSeen = value
  local before, after = seen and seen.name, value and value.name
  self.refusedCrewChat = nil
  local news = crewChatNews(self, value, seen)
  if news then self.listener("crewChatNews", news) end
  self.listener("crewChatChanged", before and not ns.CrewChat.sameName(before, after) and before or nil)
end

function CrewSession:crewChatRefused(name)
  local value = self:crewChatValue()
  if not (value and type(name) == "string" and ns.CrewChat.sameName(value.name, name)) then return end
  if self.refusedCrewChat == value.name then return end
  self.refusedCrewChat = value.name
  self.listener("crewChatNews", CrewSession.CREW_CHAT_REFUSED:format(value.name))
  self.listener("changed")
end

local function ownCharacter(self, guid)
  return self.ledger:own().characters[guid]
end

local OWN_CHANGES = {
  character = {
    movesGoals = true,
    entries = function(self, change) return self.feed:ownChanged(change.before, change.guid) end,
    pocket = function(self, change)
      if not change.before then return end
      self.pocket:practised(self.ledger:memberId(), change.before.professions, ownCharacter(self, change.guid).professions)
    end,
    quietGoals = function(self, change)
      return ns.Goals.professionsFirstKnown(change.before, ownCharacter(self, change.guid))
    end,
  },
  catch = {
    movesGoals = true,
    entries = function(self, change) return self.feed:ownCaught(change.rareHeld) end,
    pocket = function(self) self.pocket:caught(self.ledger:memberId()) end,
  },
  clear = { movesGoals = true },
  rareKill = { movesGoals = true, petCue = "star" },
  unlistedRareKill = { movesGoals = true },
  look = {},
  altRemoved = {
    entries = function(self, change) return self.feed:altRemoved(self.ledger:memberId(), change.guid) end,
  },
  main = {},
  displayName = {},
  spare = {},
  reaction = {},
  playTimes = {},
  bffVersion = {},
  legacyPoints = {
    entries = function(self, change) return self.feed:ownLegacyPoints(change.before) end,
  },
  quests = {},
  card = {},
  crewChat = { markSeen = CrewSession.noticeCrewChat },
}

local PET_NEWS = { ding = "hop", maxLevel = "hop", rareFind = "fish" }

local function petNews(self, entries, cue)
  if not (self:aloneByTheFire() and self.feed:isSettled()) then return end
  for _, entry in ipairs(entries) do
    if entry.own and entry.kind == "death" then
      self.mourning = true
    elseif entry.own and PET_NEWS[entry.kind] then
      self.listener("petCue", PET_NEWS[entry.kind])
    end
  end
  if cue then self.listener("petCue", cue) end
end

function CrewSession:ownChanged(kind, urgency, change)
  local rules = OWN_CHANGES[kind]
  change = change or {}
  local entries = self.slot.crew and rules.entries and rules.entries(self, change) or {}
  self.diary:entries(entries)
  if rules.pocket then rules.pocket(self, change) end
  self.pocket:animate(entries, self.host.scene())
  petNews(self, entries, rules.petCue)
  self.gossip:ownChanged(#entries > 0 and "now" or urgency)
  if rules.movesGoals then self:checkGoals(rules.quietGoals and rules.quietGoals(self, change)) end
  if rules.markSeen then rules.markSeen(self) end
  self.listener("changed")
end

function CrewSession:cardProgress(fact, ...)
  if not self.slot.crew or self:leaving() then return end
  self.card[fact](self.card, ...)
  local done, week = self.card:markDone()
  if done then
    tellOwnMissions(self, done, week, self:checkCard())
    self:ownChanged("card", "later")
  elseif self.quilt:isWeekOver() then
    self:checkCard()
    self.listener("changed")
  end
end

function CrewSession:writePlayTimes()
  if not (self.playTimesDue and self.ledger:own()) then return false end
  self.playTimesDue = false
  return self.ledger:setPlayTimes(self.playTimes:summary())
end

function CrewSession:sendOwnNow()
  self.gossip:ownChanged("now")
end

function CrewSession:sendTombstone()
  self.gossip:sendOwnNow(self.ledger:tombstone())
end

function CrewSession:moveTo(generation, from)
  self.slot.crew.generation = generation
  self.generationFrom = from
  self.channelCapped = nil
  self.channelMoved = true
  self.ledger:writeOwn({ generation = generation })
  self:sendOwnNow()
  self.host.trace(("channel generation %d (%s)"):format(generation, from))
end

function CrewSession:moveUpTo(generation, from)
  local crew = self.slot.crew
  if not crew or generation <= (crew.generation or 0) then return false end
  self:moveTo(generation, from)
  return true
end

function CrewSession:raiseGeneration()
  local highest, from = self.ledger:highestGeneration()
  return self:moveUpTo(highest, from and ("%s's record"):format(self.ledger:record(from).displayName or from))
end

local function generationOf(self)
  local crew = self.slot.crew
  return crew and crew.generation or 0
end

function CrewSession:unheardSearchDue(linkUp)
  local crew = self.slot.crew
  if not (crew and crew.unheard) then return false end
  if not linkUp or self.unheardSearchStarted then
    self.secondsUpUnheard = nil
    return false
  end
  self.secondsUpUnheard = (self.secondsUpUnheard or 0) + 1
  if self.secondsUpUnheard < CrewSession.UNHEARD_WAIT_SECONDS then return false end
  self.secondsUpUnheard = nil
  return true
end

function CrewSession:unheardSearch(started)
  self.unheardSearchStarted = started == true
end

function CrewSession:channelBroken()
  local crew = self.slot.crew
  local moves = self.slot.channelMoves
  if moves.count >= CrewSession.MAX_MOVES then
    self.host.trace(("channel broken, not moving: %d moves this session already"):format(moves.count))
    self.channelCapped = true
    if crew.leaving then return "leave" end
    if not moves.told then
      moves.told = true
      self.listener("notice", "noChannel")
    end
    self.listener("changed")
    return "capped"
  end
  moves.count = moves.count + 1
  self:moveTo((crew.generation or 0) + 1, "moved this session")
  self.listener("crewChanged")
  return "moved"
end

function CrewSession:setLink(up)
  if up and self.channelMoved then
    self.channelMoved = nil
    self.ledger:forgetHeardOutsideChannel()
  end
  if up then self.feed:linkUp() else self.feed:linkDown() end
  if up then self.goals:linkUp() else self.goals:linkDown() end
  self.gossip:setLink(up)
  if not up then self.secondsUpUnheard = nil end
end

local function canReachCrew(self)
  return not self:leaving() and self.gossip.open and not self.host.lockdown()
end

function CrewSession:askMissing()
  return self.splitCrew ~= nil and canReachCrew(self) and self.splitCrew:ask()
end

function CrewSession:everyoneHere()
  local missing, others = ns.Roster.missing(self.ledger, self.host.now())
  return others > 0 and #missing == 0
end

function CrewSession:tick()
  local host = self.host
  if self.playTimes:tick() then self.playTimesDue = true end
  if self:writePlayTimes() then self:ownChanged("playTimes", "later") end
  self:cardProgress("tick", host.doings:resting())
  self.gossip:tick()
  if self.splitCrew then self.splitCrew:tick(canReachCrew(self)) end
  host.shareLive()
  if self.feed:tick() then
    self.pocket:syncSettled()
    host.settled()
  end
  if self.slot.crew and self.goals:tick() then
    self:checkCard(true)
    self.slot.catchTypesTold = self.slot.catchTypesTold or ns.Catches.markTold({}, host.catches())
    self.listener("changed")
  end
  if self.slot.crew then self.spares:tick() end
  if self.stray:tick(self:strayWanted(), host.doings:fighting()) then self.listener("changed") end
  self.pocket:tick()
  self:noticeCrewChat()
end

function CrewSession:removeMember(id)
  local record = self.ledger:record(id)
  if not self.ledger:remove(id) then return false end
  self.ledger:noteRemovedCharacters(id, self.diary:memberRemoved(id, record))
  self.gossip:forget(id)
  self.feed:dropMember(id)
  self.spares:memberRemoved()
  self.quilt:memberRemoved(id)
  self.pocket:forget(id)
  self:checkGoals(true)
  self:noticeCrewChat()
  return true
end

function CrewSession:readdMember(id)
  if not self.ledger:readd(id) then return false end
  self.gossip:askAround()
  return true
end

function CrewSession:playReaction(item)
  local played = self.host.setting("camp") and self.feed:campReaction(item)
  if played then self.listener("campReaction", played) end
end

local function playReactions(self, attached)
  if not self.feed:isSettled() then return end
  for _, item in ipairs(attached) do self:playReaction(item) end
end

local function noteWalkIn(self, records)
  for _, record in ipairs(records) do
    local id = type(record) == "table" and record.id
    local known = id and id ~= self.ledger:memberId() and self.ledger:record(id)
    if known and not known.left and not self.ledger:isYou(known) then
      self.slot.crew.walkIn = id
      return
    end
  end
end

local function takeInOwnCopy(self, copy, from)
  local outcome, before, renumbered = self.ledger:takeIn(copy)
  self.host.traceData(from, copy, outcome ~= nil)
  if outcome == "left" then self.gossip:listenAgain() end
  if outcome == "moved" and not self.gossip.listening then self:recogniseYou() end
  if outcome ~= "merged" then return outcome ~= nil end
  local own = self.ledger:own()
  self.spares:ownTakenIn(renumbered)
  self.playTimes:addElsewhere(copy.playTimes)
  self.feed:ownTakenIn(before)
  self.diary:recordChanged(before, copy)
  self:moveUpTo(own.generation or 0, "your other computer")
  self:checkGoals(true)
  self:checkCard(true)
  self:sendOwnNow()
  return true
end

local function becomeOneMember(self, caughtUp)
  local other = self.ledger:otherYou()
  while other do
    local folded = self.ledger:foldIn(other)
    self.host.trace(("%s is you too, now one Member as %s"):format(other.id, folded.stays))
    self.feed:becameOneMember(folded)
    self.goals:becameOneMember(folded)
    self.quilt:becameOneMember(folded)
    self.spares:becameOneMember(folded)
    self.playTimes:addElsewhere(folded.copy.playTimes)
    self.pocket:forget(folded.copy.id)
    if self.compact then self.compact:reset() end
    self.gossip:becameOneMember(folded, caughtUp)
    self:moveUpTo(self.ledger:own().generation or 0, "your other computer")
    self:checkGoals(true)
    self:checkCard(true)
    self.host.becameOneMember(folded)
    other = self.ledger:otherYou()
  end
end

function CrewSession:recogniseYou(caughtUp)
  if self:leaving() then return end
  if self.ledger:leftElsewhere() then
    self.leftElsewhere = true
    return "left"
  end
  becomeOneMember(self, caughtUp)
end

function CrewSession:imported()
  self:checkCard(true)
  if self:leaving() or self.ledger:mayHaveLeft() then return end
  becomeOneMember(self)
end

local function mergeYourOtherRecord(self, record, from)
  local before = self.ledger:record(record.id)
  local kept = self.ledger:mergeYours(record, from)
  self.host.traceData(from, record, kept)
  if not kept then return false end
  self.slot.crew.unheard = nil
  self.diary:recordChanged(before, record)
  self.feed:dataMerged()
  self.goals:dataMerged()
  if not self.gossip.listening then self:recogniseYou() end
  return true
end

local function mergeRecord(self, record, from)
  if type(record) == "table" and record.id == self.ledger:memberId() then return takeInOwnCopy(self, record, from) end
  if self.slot.crew and self.gossip.becameOneMember and self.ledger:isYou(record) then
    return mergeYourOtherRecord(self, record, from)
  end
  local kept, before = self.ledger:merge(record, from)
  self.host.traceData(from, record, kept)
  if not kept then return false end
  if not record.left and self.slot.crew then self.slot.crew.unheard = nil end
  self.feed:dataMerged()
  self.goals:dataMerged()
  if before and not record.left and self.feed:isSettled() then self.pocket:merged(before, record) end
  local entries, reactions, attached = self.feed:recordChanged(before, record)
  self.diary:recordChanged(before, record, self.host.doings:of(record.id) == "flying")
  self.diary:entries(entries)
  self.host.announce(entries, reactions, self.spares:recordChanged(before, record))
  playReactions(self, attached)
  if ns.Goals.countedChanged(before, record) then self:checkGoals(true) end
  if not ns.CrewCard.same(before and before.card, record.card) then self:checkCard(before == nil) end
  return true
end

function CrewSession:dataReceived(records, from, whispered)
  local changed = false
  local generation = generationOf(self)
  local alone = self.slot.crew ~= nil and not self.ledger:knowsOthers()
  for _, record in ipairs(records) do
    if mergeRecord(self, record, from) then changed = true end
    if type(record) == "table" and type(record.id) == "string" and type(record.version) == "number" then
      self.gossip:recordSeen(record.id, record.version, record.id == from or not whispered)
    end
  end
  if changed then
    self:raiseGeneration()
    if generationOf(self) ~= generation then self.listener("crewChanged") end
    self:noticeCrewChat()
    if alone then noteWalkIn(self, records) end
    self:checkGoals()
    self.host.newerBff()
    local told = self.slot.catchTypesTold
    if told then ns.Catches.markTold(told, self.host.catches(), self.host.sessionStart) end
  end
  return changed
end
