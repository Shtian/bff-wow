local _, ns = ...

local Gossip = {}
Gossip.__index = Gossip
ns.Gossip = Gossip

local REPLY_MIN, REPLY_MAX = 1, 4
local ZONE_DELAY = 10
local LATER_DELAY = 60
local HEARTBEAT = 5 * 60
local CONFIRM_MIN, CONFIRM_MAX = 20, 30
local EVERY_MIN, EVERY_MAX = 55, 65
Gossip.EVERY_MAX = EVERY_MAX
local RESYNC_DELAY = 5
local RESYNC_GAP = 60
local IN_FLIGHT = 2
local UNCONFIRMED_LIMIT = 30
local OLDER_MEMORY = 15 * 60
local DIGEST_SIZE = 10
local EVERYONE = 0
local OWN_COPY_ASKS = 2

function Gossip.new(ledger, now, random, send, beforeOwnSend)
  return setmetatable({
    ledger = ledger,
    now = now,
    random = random,
    send = send,
    beforeOwnSend = beforeOwnSend,
    linkUp = false,
    paused = false,
    open = false,
    dirty = false,
    dataDue = nil,
    flying = false,
    zoneHeld = false,
    lastOwnSent = 0,
    ownSent = nil,
    onWire = {},
    transfers = {},
    asks = {},
    owed = {},
    confirmDue = nil,
    everyDue = nil,
    turn = nil,
    olderHeard = nil,
    resync = {},
    resynced = {},
    introduced = {},
    listening = nil,
    ownCopyAsks = {},
    gone = {},
  }, Gossip)
end

local function between(self, min, max)
  return min + math.floor(self.random() * (max - min + 1))
end

local function replyDelay(self)
  return between(self, REPLY_MIN, REPLY_MAX)
end

local function isEmpty(set)
  return next(set) == nil
end

local function strike(pending, to, field, id)
  local entry = pending[to]
  if not entry then return end
  entry[field][id] = nil
  if isEmpty(entry[field]) then pending[to] = nil end
end

local function cancelAsk(self, id)
  for to in pairs(self.asks) do strike(self.asks, to, "wanted", id) end
end

local function cancelOwed(self, id)
  for to in pairs(self.owed) do strike(self.owed, to, "ids", id) end
end

function Gossip:published(wanted, limit)
  local versions, partial, turn = self.ledger:digest(limit or DIGEST_SIZE, self.turn, wanted)
  local own = self.ledger:memberId()
  if wanted and wanted[own] then
    local gap = self.ledger:writtenElsewhere(wanted[own])
    if gap then versions[own] = gap.after end
  elseif self.ledger:isNewId() then
    versions[own] = nil
  elseif (self.dirty or self.listening) and self.ownSent and versions[own] then
    versions[own] = self.ownSent
  end
  return versions, partial, turn
end

local function digest(self, wanted)
  local versions, partial, turn = self:published(wanted)
  self.turn = turn
  return { type = "DIGEST", versions = versions, partial = partial or nil, turns = true }
end

local function sendDigest(self, full)
  local ask = self.asks[EVERYONE]
  local message = digest(self, ask and ask.wanted)
  self.asks[EVERYONE] = nil
  self.confirmDue = nil
  self.everyDue = self.now() + between(self, EVERY_MIN, EVERY_MAX)
  self.send(message, nil, nil, "DIGEST", full)
end

local function progressFor(self, records)
  local handOver = {}
  return function(name, whole)
    if type(name) ~= "string" then return end
    local toThem = self.transfers[name] or {}
    self.transfers[name] = toThem
    for _, record in ipairs(records) do
      local transfer = toThem[record.id]
      if not whole then
        toThem[record.id] = { handOver = handOver, version = record.version, handedOver = self.now() }
      elseif transfer and transfer.handOver == handOver then
        transfer.gone = self.now()
      end
    end
  end
end

local function stillGoing(self, to, id, held)
  local transfer = self.transfers[to] and self.transfers[to][id]
  if not transfer or transfer.version < held then return false end
  local now = self.now()
  if transfer.gone then return now - transfer.gone < IN_FLIGHT end
  return now - transfer.handedOver < UNCONFIRMED_LIMIT
end

local function inFlight(self, to, id, held)
  local sent = self.onWire[id]
  return (sent ~= nil and self.now() - sent < IN_FLIGHT) or stillGoing(self, to, id, held)
end

local function sendOwn(self)
  if self.beforeOwnSend then self.beforeOwnSend() end
  local own = self.ledger:own()
  self.dirty, self.dataDue, self.zoneHeld = false, nil, false
  self.lastOwnSent = self.now()
  if own then
    self.ownSent = own.version
    self.ledger:sent(own.version)
    self.onWire[own.id] = self.now()
    self.confirmDue = self.now() + between(self, CONFIRM_MIN, CONFIRM_MAX)
    self.send({ type = "DATA", records = { own } }, nil, progressFor(self, { own }), "own")
  end
  for _, tombstone in ipairs(self.gone) do self.send({ type = "DATA", records = { tombstone } }) end
  self.gone = {}
end

local function sendOwed(self, to)
  local records = {}
  local ownId = self.ledger:memberId()
  for id in pairs(self.owed[to].ids) do
    local record = self.ledger:record(id)
    if id == ownId and (self.dirty or self.listening) then
      self.dirty, self.dataDue = true, self.now()
    elseif record then
      records[#records + 1] = record
      if to == EVERYONE then self.onWire[id] = self.now() end
    end
  end
  self.owed[to] = nil
  if #records > 0 then
    self.send({ type = "DATA", records = records }, to ~= EVERYONE and to or nil, progressFor(self, records))
  end
end

local function update(self)
  local open = self.linkUp and not self.paused
  if open == self.open then return end
  self.open = open
  self.owed, self.asks = {}, {}
  self.confirmDue, self.everyDue, self.resync, self.transfers = nil, nil, {}, {}
  if self.listening then
    if not open then
      self.listening:down()
    elseif not self.ledger:isNewId() then
      self.listening:up()
    end
  end
  if not open then return end
  sendDigest(self, true)
  if self.listening then
    self.lastOwnSent = self.now()
  elseif self.dirty then
    sendOwn(self)
  else
    self.lastOwnSent = self.now()
    local own = self.ledger:own()
    self.ownSent = own and own.version
  end
end

function Gossip:listenFirst(loadedVersion)
  self.ownSent = loadedVersion
  self.ledger:catchUpFrom(loadedVersion)
  self.listening = ns.Settle.new(self.now)
end

local function listenAgain(self)
  if self.listening then return end
  self.ledger:catchUpFrom(self.ownSent)
  self.listening = ns.Settle.new(self.now)
  self.listening:up()
end

function Gossip:holdNewId()
  self.ownSent = nil
  self.listening = ns.Settle.new(self.now)
end

function Gossip:heardFriend()
  if self.open and self.listening then self.listening:up() end
end

function Gossip:becameOneMember(folded, caughtUp)
  self:forget(folded.stays)
  self:forget(folded.goes)
  if folded.tombstone then self.gone[#self.gone + 1] = folded.tombstone end
  if folded.tookOver then
    self.ownSent = folded.copy.version
    if not caughtUp then listenAgain(self) end
  end
  self:ownChanged("now")
end

function Gossip:listenAgain()
  listenAgain(self)
end

local function askForOwnCopy(self, to, version)
  local gap = type(version) == "number" and self.ledger:writtenElsewhere(version)
  if not gap then return end
  local asked = self.ownCopyAsks[version] or 0
  if asked >= OWN_COPY_ASKS then return end
  self.ownCopyAsks[version] = asked + 1
  listenAgain(self)
  self.asks[to] = self.asks[to] or { wanted = {}, due = self.now() + replyDelay(self) }
  self.asks[to].wanted[self.ledger:memberId()] = version
end

function Gossip:setLink(up)
  self.linkUp = up
  update(self)
end

function Gossip:setPaused(paused)
  self.paused = paused
  update(self)
end

function Gossip:sendOwnNow(record)
  self.send({ type = "DATA", records = { record } }, nil, nil, "own")
end

function Gossip:ownChanged(urgency)
  self.dirty = true
  if urgency == "zone" and self.flying then
    self.zoneHeld = true
    return
  end
  local due
  if urgency == "now" then
    due = self.now()
  elseif urgency == "zone" then
    due = self.now() + ZONE_DELAY
  else
    due = self.now() + LATER_DELAY
  end
  if due and (self.dataDue == nil or due < self.dataDue) then self.dataDue = due end
end

function Gossip:setFlying(flying)
  self.flying = flying
  if not flying and self.zoneHeld then
    self.zoneHeld = false
    self:ownChanged("zone")
  end
end

function Gossip.urgency(before, after)
  if before == nil or before.level ~= after.level or before.deaths ~= after.deaths then
    return "now"
  elseif before.zone ~= after.zone then
    return "zone"
  end
  return "later"
end

function Gossip:digestReceived(versions, partial, turns, from)
  local ledger = self.ledger
  local to = type(from) == "string" and from or EVERYONE
  if not turns then self.olderHeard = self.now() end
  local now = self.now()
  local everyone = self.asks[EVERYONE]
  if everyone and to == EVERYONE then
    local covered = true
    for id in pairs(everyone.wanted) do
      local theirs = versions[id]
      if (theirs == nil and partial) or (theirs or 0) > ledger:version(id) then covered = false end
    end
    if covered then self.asks[EVERYONE] = nil end
  end
  if not self.open then return end
  askForOwnCopy(self, to, versions[ledger:memberId()])

  for id, version in pairs(versions) do
    if type(id) == "string" and type(version) == "number" and id ~= ledger:memberId()
        and not ledger:isRemoved(id) and version > ledger:version(id) then
      local ask = self.asks[to]
      if not ask then
        ask = { wanted = {}, due = now + replyDelay(self) }
        self.asks[to] = ask
      end
      ask.wanted[id] = version
    end
  end

  for id, record in ledger:records() do
    local theirs = versions[id]
    local isOwn = id == ledger:memberId()
    local unsent = isOwn and self.dirty
    local held = unsent and self.ownSent or record.version
    local behind = (type(theirs) ~= "number" and not partial) or (type(theirs) == "number" and theirs < held)
    local onItsWay = inFlight(self, to, id, held)
    if isOwn and self.listening then
      self.dirty = self.dirty or behind
    elseif behind and not onItsWay and unsent then
      self.dataDue = math.min(self.dataDue or math.huge, now + replyDelay(self))
    elseif behind and not onItsWay then
      local reply = self.owed[to]
      if not reply then
        reply = { ids = {}, due = now + replyDelay(self) }
        self.owed[to] = reply
      end
      reply.ids[id] = true
    end
  end
end

function Gossip:recordSeen(id, version, toEveryone)
  if self.listening then self.listening:data() end
  local held = self.ledger:version(id)
  if toEveryone then
    if version == held then self.onWire[id] = self.now() end
    if version >= held then cancelOwed(self, id) end
  elseif version >= held then
    strike(self.owed, EVERYONE, "ids", id)
  end
  for to, ask in pairs(self.asks) do
    if ask.wanted[id] and held >= ask.wanted[id] then strike(self.asks, to, "wanted", id) end
  end
end

function Gossip:forget(id)
  cancelOwed(self, id)
  cancelAsk(self, id)
end

function Gossip:askAround()
  if self.open then sendDigest(self, true) end
end

function Gossip:pending(name)
  local own = self.ledger:memberId()
  local transfer = self.transfers[name] and self.transfers[name][own]
  return transfer and not transfer.gone and stillGoing(self, name, own, transfer.version)
end

function Gossip:introduction(name)
  local own = self.ledger:own()
  if not self.open or not own then return end
  local last = self.introduced[name]
  if last and self.now() - last < RESYNC_GAP then return end
  self.introduced[name] = self.now()
  local versions = self:published()
  return { type = "DIGEST", versions = { [own.id] = versions[own.id] }, partial = true, turns = true }
end

function Gossip:compare(name)
  if not self.open or self.resync[name] then return end
  local last = self.resynced[name]
  if last and self.now() - last < RESYNC_GAP then return end
  for id, transfer in pairs(self.transfers[name] or {}) do
    if stillGoing(self, name, id, transfer.version) then return end
  end
  self.resync[name] = self.now() + RESYNC_DELAY
end

function Gossip:digest()
  return digest(self)
end

function Gossip:sendFailed(name)
  if type(name) ~= "string" then return end
  self.transfers[name] = nil
  if not self.open or self.resync[name] then return end
  local due = self.now() + RESYNC_DELAY
  local last = self.resynced[name]
  if last and last + RESYNC_GAP > due then due = last + RESYNC_GAP end
  self.resync[name] = due
end

function Gossip:peerGone(name)
  if type(name) ~= "string" then return end
  self.resync[name], self.owed[name], self.asks[name], self.transfers[name] = nil, nil, nil, nil
end

local function olderWouldFlood(self)
  if not self.olderHeard or self.now() - self.olderHeard >= OLDER_MEMORY then return false end
  local count = 0
  for _ in self.ledger:records() do count = count + 1 end
  return count > DIGEST_SIZE
end

function Gossip:tick()
  if not self.open then return end
  local now = self.now()
  for name, due in pairs(self.resync) do
    if now >= due then
      self.resync[name] = nil
      self.resynced[name] = now
      local ask = self.asks[name]
      self.asks[name] = nil
      self.send(digest(self, ask and ask.wanted), name, nil, "DIGEST", true)
    end
  end
  if self.everyDue and now >= self.everyDue and olderWouldFlood(self) then
    self.everyDue = now + between(self, EVERY_MIN, EVERY_MAX)
  end
  local everyone = self.asks[EVERYONE]
  if (everyone and now >= everyone.due) or (self.confirmDue and now >= self.confirmDue)
      or (self.everyDue and now >= self.everyDue) then
    sendDigest(self)
  end
  for to, ask in pairs(self.asks) do
    if now >= ask.due then
      self.asks[to] = nil
      if self.resync[to] then self.resync[to], self.resynced[to] = nil, now end
      self.send(digest(self, ask.wanted), to)
    end
  end
  for to, reply in pairs(self.owed) do
    if now >= reply.due then sendOwed(self, to) end
  end
  if self.listening then
    if not self.listening:tick() then return end
    self.listening = nil
    self.ledger:caughtUp()
    if self.caughtUp and self.caughtUp() == "left" then return end
    local own = self.ledger:own()
    if self.dirty or (own and own.version ~= self.ownSent) then self.dirty, self.dataDue = true, now end
  end
  if self.dataDue and now >= self.dataDue then
    sendOwn(self)
  elseif now - self.lastOwnSent >= HEARTBEAT then
    self.ledger:touch()
    sendOwn(self)
  end
end
