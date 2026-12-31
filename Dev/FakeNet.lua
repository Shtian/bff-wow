local _, ns = ...

local FakeNet = {}
FakeNet.__index = FakeNet
ns.FakeNet = FakeNet

local Client = {}
Client.__index = Client

local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for k, v in pairs(value) do result[k] = copy(v) end
  return result
end

local function seeded(seed)
  local state = seed
  return function()
    state = (state * 1103515245 + 12345) % 2147483648
    return state / 2147483648
  end
end

local function seedFor(name)
  local seed = 7
  for i = 1, #name do seed = (seed * 31 + name:byte(i)) % 2147483647 end
  return seed
end

function FakeNet.new(options)
  options = options or {}
  return setmetatable({
    clock = options.clock or 1000,
    maxLevel = options.maxLevel or 60,
    items = options.items or {},
    looks = options.looks or {},
    questTitles = options.questTitles or {},
    questTags = options.questTags or {},
    finalBosses = options.finalBosses,
    region = options.region,
    zones = options.zones,
    clients = {},
    queue = {},
    wire = {},
    went = {},
    drop = nil,
    fail = nil,
    chunked = nil,
    channels = options.channels == true,
    sees = nil,
    broken = {},
    searches = {},
    throttle = options.throttle,
    fullOnly = options.fullOnly,
  }, FakeNet)
end

function FakeNet:now()
  return self.clock
end

function FakeNet:sent(mark, name, kind)
  local messages = {}
  for i = mark + 1, #self.wire do
    local item = self.wire[i]
    local decoded = ns.Codec.decode(item.message)
    if type(decoded) == "table" and (name == nil or item.from == name) and (kind == nil or decoded.type == kind) then
      decoded.sender, decoded.to, decoded.size = item.from, item.to, #item.message
      decoded.direct = item.direct
      messages[#messages + 1] = decoded
    end
  end
  return messages
end

local function isListening(client)
  return client.core ~= nil and client.linkUp
end

local function characterName(client)
  return client.character and client.character.name or client.name
end

local function fullName(client)
  local character = client.character
  if not character or not character.lastName then return nil end
  return character.name .. " " .. character.lastName
end

local function sendingOf(net, client)
  local limit = net.throttle.messages
  client.sending = client.sending or {
    outbox = ns.Outbox.new(function() return net.clock end),
    bytes = net.throttle.burst,
    messages = limit and limit.burst,
  }
  return client.sending
end

local function wantedChannel(client)
  local crew = client.core and client.core:channel()
  return crew and crew.channel
end

local function channelOf(client)
  if not client.net.channels or client.attached then return wantedChannel(client) end
  return client.core and client.joinedChannel
end

local function targetsOf(self, from, to)
  local names = {}
  for _, client in ipairs(self.clients) do
    local name = characterName(client)
    if client ~= from and isListening(client) and (to == nil or name == to) then names[#names + 1] = name end
  end
  return names
end

local function queueThrottled(self, from, message, names, progress, kind, chunks)
  local peers = {}
  for _, name in ipairs(names) do
    if progress then progress(name, false) end
    peers[#peers + 1] = { key = name, name = name }
  end
  sendingOf(self, from).outbox:add(peers, { chunks = chunks, kind = kind, progress = progress, text = message })
end

local function bare(name) return name end

local function chunksFor(item, name)
  if item.shorter and item.shorter.peers[name] then return { item.shorter.text }, #item.message end
  return item.chunks
end

function FakeNet:broadcast(from, message, to, progress, kind, shorter)
  self.wire[#self.wire + 1] = { from = from.name, message = message, time = self.clock, to = to }
  if self.throttle then
    return from.framing:eachBatch(targetsOf(self, from, to), bare, function() return message end, shorter, function(names, chunks)
      queueThrottled(self, from, message, names, progress, kind, chunks)
    end)
  end
  local item = {
    from = from, message = message, to = to, chunks = from.framing:split(message), sentIn = channelOf(from),
    shorter = shorter,
  }
  if progress or from.onTraffic then
    for _, name in ipairs(targetsOf(self, from, to)) do
      if progress then progress(name, false) end
      if from.onTraffic then
        local chunks, fullSize = chunksFor(item, name)
        for _, chunk in ipairs(chunks) do from.onTraffic(name, chunk, fullSize) end
      end
      if progress then progress(name, true) end
    end
  end
  self.queue[#self.queue + 1] = item
end

function FakeNet:whisper(from, message, names)
  local chunks = from.framing:split(message)
  local peers = {}
  for i, name in ipairs(names) do
    peers[i] = { key = name, name = name }
    self.wire[#self.wire + 1] = { from = from.name, message = message, time = self.clock, to = name, direct = true }
    if not self.throttle then
      self.queue[#self.queue + 1] = { from = from, message = message, to = name, direct = true, chunks = chunks }
    end
  end
  if self.throttle then
    sendingOf(self, from).outbox:add(peers, { chunks = chunks, kind = "DIGEST", text = message, direct = true })
  end
end

local function refill(self, sending, elapsed)
  local throttle = self.throttle
  sending.bytes = math.min(throttle.burst, sending.bytes + throttle.rate * elapsed)
  local limit = throttle.messages
  if limit then sending.messages = math.min(limit.burst, sending.messages + limit.rate * elapsed) end
end

local function canSend(self, client, sending)
  if client.stalled or sending.bytes <= 0 then return false end
  return not self.throttle.messages or sending.messages >= 1
end

local function giveUpWaiting(sending)
  local flight = sending.outbox:overdue()
  if not flight then return end
  sending.outbox:sent(flight, false)
  if sending.held == flight then sending.held = nil end
end

local function pumpThrottled(self, client, elapsed)
  local sending = client.sending
  local outbox = sending.outbox
  if not isListening(client) then outbox:dropAll() end
  refill(self, sending, elapsed)
  giveUpWaiting(sending)
  while true do
    local flight = sending.held or outbox:take()
    if not flight then return end
    sending.held = flight
    if not canSend(self, client, sending) then return end
    sending.held = nil
    sending.bytes = sending.bytes - #flight.chunk - self.throttle.overhead
    if sending.messages then sending.messages = sending.messages - 1 end
    local message = flight.delivery.message
    local result = outbox:sent(flight, false)
    self.went[#self.went + 1] = { from = client.name, to = flight.name, time = self.clock, message = message.text, chunk = flight.chunk }
    self.queue[#self.queue + 1] = {
      from = client, message = message.text, to = flight.name, chunks = { flight.chunk },
      progress = flight.progress, whole = result.whole, direct = message.direct,
    }
  end
end

local function newFraming(client)
  local net = client.net
  return ns.Framing.new({
    now = function() return net.clock end,
    lost = function(sender)
      if client.core then client.core:sendFailed(sender) end
    end,
  })
end

local function receive(self, item, client)
  local chunks = chunksFor(item, characterName(client))
  if self.chunked then chunks = self.chunked(chunks, item.from.name, client.name) end
  for _, chunk in ipairs(chunks) do
    local sender = characterName(item.from)
    local message = chunk
    if ns.Framing.isChunk(chunk) then message = client.framing:receive(sender, chunk) end
    if message then client.core:received(message, sender) end
  end
end

local function inChannel(self, client, name)
  for _, other in ipairs(self.clients) do
    if other ~= client and characterName(other) == name then
      if other.stillListed then return true end
      if channelOf(other) and (not self.channels or channelOf(other) == channelOf(client)) then return true end
    end
  end
  return false
end

local function bounce(self, item)
  for _, client in ipairs(self.clients) do
    if client.stillListed and (item.to == nil or item.to == characterName(client)) then
      client.stillListed = nil
      if item.from.core then item.from.core:gone(characterName(client)) end
    end
  end
end

local function hasPeer(self, client, other)
  if channelOf(client) ~= nil and channelOf(client) == channelOf(other) then return true end
  return client.vouched[other.name] == true or (self.sees ~= nil and self.sees(client.name, other.name))
end

local function reaches(self, item, client)
  if not self.channels or item.gone then return true end
  local from = item.from
  if from.core and item.sentIn ~= nil and item.sentIn == channelOf(client) then return true end
  if not item.direct and not hasPeer(self, from, client) then return false end
  if hasPeer(self, client, from) then return true end
  local sent = chunksFor(item, characterName(client))[1]
  local message = ns.Compact.kind(sent) and sent or item.message
  if not client.core:fromKnownMember(message) then
    client.core:heldFrom(fullName(from) or characterName(from), message)
    return false
  end
  client.vouched[from.name] = true
  return true
end

local function isAddressed(item, client)
  if item.direct then return item.to == fullName(client) end
  return item.to == nil or characterName(client) == item.to
end

local function deliver(self, item)
  if not item.gone then bounce(self, item) end
  for _, client in ipairs(self.clients) do
    if isListening(client) and (item.gone or isAddressed(item, client)) and reaches(self, item, client) then
      if item.gone then
        if client ~= item.from and (item.channel == nil or channelOf(client) == item.channel) then
          client.vouched[item.from.name] = nil
          client.core:gone(item.gone)
        end
      else
        local progress = client ~= item.from and item.progress
        if client ~= item.from and self.fail and self.fail(item.message, item.from.name, client.name) then
          if item.from.core then item.from.core:sendFailed(characterName(client)) end
        else
          if not (self.drop and self.drop(item.message, item.from.name, client.name)) then receive(self, item, client) end
          if progress and item.whole then progress(characterName(client), true) end
        end
      end
    end
  end
end

local relinkMoved, followChannel

local function namesIn(self, client, channel)
  local names = {}
  for _, other in ipairs(self.clients) do
    if other ~= client and isListening(other) and channelOf(other) == channel then
      names[#names + 1] = characterName(other)
    end
  end
  return names
end

local function answerSearch(self, search)
  if search.client.locked then return search.done(nil, "lockdown") end
  local sawEmpty = false
  for i, at in ipairs(search.channels) do
    if not self.broken[at.channel] then
      local names = namesIn(self, search.client, at.channel)
      if #names > 0 then return search.done({ generation = at.generation, names = names }) end
      sawEmpty = true
      if i == #search.channels then break end
    end
    if not search.keepSearching() then return search.done(nil, "cancelled") end
  end
  search.done(nil, sawEmpty and "empty" or "broken")
end

local function answerSearches(self)
  local searches = self.searches
  self.searches = {}
  for _, search in ipairs(searches) do answerSearch(self, search) end
end

function FakeNet:step(time)
  local before = self.clock
  self.clock = time or self.clock + 1
  answerSearches(self)
  for _, client in ipairs(self.clients) do
    relinkMoved(client)
    followChannel(client)
    client.lastChannel = channelOf(client)
  end
  if self.throttle then
    for _, client in ipairs(self.clients) do
      if client.sending then pumpThrottled(self, client, self.clock - before) end
    end
  end
  local queue = self.queue
  self.queue = {}
  for _, item in ipairs(queue) do deliver(self, item) end
  for _, client in ipairs(self.clients) do
    if client.core then client.framing:tick() end
    if client.core and client.ticks then client.core:tick() end
  end
end

function FakeNet:run(seconds)
  for _ = 1, seconds do self:step() end
end

function FakeNet:add(name, options)
  options = options or {}
  local client = setmetatable({
    net = self,
    name = name,
    db = options.db or {},
    random = options.random or seeded(seedFor(name)),
    utcOffset = options.utcOffset,
    daylight = copy(options.daylight),
    location = copy(options.location),
    bags = copy(options.bags) or {},
    gossip = options.gossip,
    fullOnly = options.fullOnly or self.fullOnly,
    whispersMissing = options.gossip == nil and options.whispersMissing ~= false,
    version = options.version,
    changelog = options.changelog,
    ruleset = copy(options.ruleset),
    bagReads = 0,
    character = copy(options.character) or {
      guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
      level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
    },
    events = {},
    vouched = {},
    linkUp = false,
    ticks = true,
  }, Client)
  client.saved = copy(client.db)
  self.clients[#self.clients + 1] = client
  return client
end

function FakeNet:attach(core, name)
  local client = setmetatable({
    net = self, name = name or "you", core = core, linkUp = true, vouched = {}, attached = true,
  }, Client)
  client.framing = newFraming(client)
  self.clients[#self.clients + 1] = client
  return client
end

function Client:count(event, kind)
  local n = 0
  for _, e in ipairs(self.events) do
    if e[1] == event and (kind == nil or e[2] == kind) then n = n + 1 end
  end
  return n
end

local function factsOf(client)
  local facts = copy(client.ruleset) or {}
  facts.guid = client.character and client.character.guid
  return facts
end

local function newCore(client, initialLogin)
  local net = client.net
  client.framing = newFraming(client)
  client.core = ns.Core.new({
    db = client.db,
    now = function() return net.clock end,
    random = client.random,
    link = {
      sendCompact = not client.fullOnly and function(shorter, encode, progress, kind)
        if client.core and client.linkUp then net:broadcast(client, encode(), nil, progress, kind, shorter) end
      end or nil,
      send = function(message, to, progress, kind)
        if client.core and client.linkUp then net:broadcast(client, message, to, progress, kind) end
      end,
      whisper = client.whispersMissing and function(message, names)
        if client.core and client.linkUp then net:whisper(client, message, names) end
      end,
      inChannel = function(name) return inChannel(net, client, name) end,
      search = function(channels, done, keepSearching)
        net.searches[#net.searches + 1] = {
          client = client, channels = channels, done = done, keepSearching = keepSearching,
        }
        return true
      end,
    },
    gossip = client.gossip,
    ruleset = factsOf(client),
    lockdown = function() return client.locked == true end,
    listener = function(event, ...)
      client.events[#client.events + 1] = { event, ... }
      if event == "crewChanged" and net.channels then
        client.moved = true
        client.joinedChannel = wantedChannel(client)
      end
    end,
    initialLogin = initialLogin,
    maxLevel = net.maxLevel,
    utcOffset = client.utcOffset,
    daylight = function()
      local daylight = client.daylight or {}
      return daylight.isDay, daylight.hour, daylight.minute
    end,
    locate = function() return copy(client.location) end,
    zoneOf = function(mapId) return net.zones and net.zones[mapId] end,
    statistics = function(ids)
      if not client.statistics then return nil end
      local values = {}
      for _, id in ipairs(ids) do
        local value = client.statistics[id] or 0
        if value ~= "secret" then values[id] = value end
      end
      return values
    end,
    itemLink = function(itemString) return net.items[itemString] end,
    itemLook = function(itemId) return net.looks[itemId] end,
    questTitle = function(questId) return net.questTitles[questId] end,
    questTag = function(questId) return net.questTags[questId] end,
    questDone = function(questId) return client.questsDone ~= nil and client.questsDone[questId] == true end,
    finalBosses = net.finalBosses,
    region = net.region,
    version = client.version,
    changelog = client.changelog,
    findItem = function(itemGuid)
      client.bagReads = client.bagReads + 1
      local where = client.bags[itemGuid]
      return where ~= nil, where == "equipped"
    end,
  })
  client.core:updateOwn(copy(client.character))
  if client.questLog then client.core:questLog(copy(client.questLog)) end
  client:noteMemberId()
end

function Client:noteMemberId()
  for _, row in ipairs(self.core:rows()) do
    if row.own then self.memberId = row.memberId end
  end
end

local function bringUp(client)
  client.joinedChannel = wantedChannel(client)
  if client.locked or not client.core or not client.core:channel() then return end
  client.linkUp = true
  client.core:up()
end

function relinkMoved(client)
  if not client.moved then return end
  client.moved = nil
  client.vouched = {}
  if not client.core then return end
  if client.lastChannel and client.lastChannel ~= channelOf(client) then
    client.net.queue[#client.net.queue + 1] = {
      from = client, gone = characterName(client), channel = client.lastChannel,
    }
  end
  if client.linkUp then
    client.linkUp = false
    client.core:down()
  end
  bringUp(client)
end

function followChannel(client)
  if client.attached then return end
  if not client.core then
    client.inCrewChannel = nil
    return
  end
  local wanted = client.core:channel() ~= nil
  local was = client.inCrewChannel
  client.inCrewChannel = wanted
  if was == nil or was == wanted then return end
  if wanted then
    bringUp(client)
  else
    if client.linkUp then
      client.linkUp = false
      client.core:down()
    end
    client.net.queue[#client.net.queue + 1] = { from = client, gone = characterName(client) }
  end
end

function Client:login()
  assert(not self.core, self.name .. " is already online")
  newCore(self, true)
  bringUp(self)
  return self
end

function Client:logout(skipGone)
  assert(self.core, self.name .. " is not online")
  self.saved = copy(self.db)
  self.core = nil
  self.linkUp = false
  if not skipGone then
    self.net.queue[#self.net.queue + 1] = { from = self, gone = self.character.name }
  end
  return self
end

function Client:logoutStillListed()
  self:logout(true)
  self.stillListed = true
  return self
end

function Client:reload()
  assert(self.core, self.name .. " is not online")
  self.saved = copy(self.db)
  self.linkUp = false
  newCore(self, false)
  bringUp(self)
  return self
end

-- WoW: a client crash writes no saved variables.
function Client:crash()
  self.core = nil
  self.linkUp = false
  self.db = copy(self.saved)
  return self
end

function Client:lockdown(on)
  self.locked = on
  if not self.core then return self end
  if on and self.linkUp then
    self.linkUp = false
    self.core:down()
  elseif not on then
    bringUp(self)
  end
  return self
end

function Client:stall()
  self.stalled = true
  return self
end

function Client:relink()
  self.linkUp = false
  self.core:down()
  bringUp(self)
  return self
end

local function noteGone(self, before)
  local after = self.core:channel()
  if before and not (after and after.channel == before.channel) then
    self.net.queue[#self.net.queue + 1] = { from = self, gone = characterName(self), channel = before.channel }
  end
end

function Client:join(code, alreadyKnown)
  local before = self.core:channel()
  if code then
    assert(self.core:joinCrew(code, self.name))
  else
    code = assert(self.core:startCrew(self.name)).code
  end
  if alreadyKnown then
    self:slot().unsent = nil
    newCore(self, false)
  end
  noteGone(self, before)
  self:noteMemberId()
  self.moved = nil
  bringUp(self)
  return code
end

function Client:switchCrew(id)
  local before = self.core:channel()
  local crew, reason = self.core:switchCrew(id)
  noteGone(self, before)
  return crew, reason
end

function Client:play(changes)
  for k, v in pairs(changes or {}) do self.character[k] = v end
  if self.core then self.core:updateOwn(copy(self.character)) end
  return self
end

function Client:statistic(id, value, moment)
  self.statistics = self.statistics or {}
  self.statistics[id] = value
  if not self.core then return self end
  self.core:criteriaUpdated(moment or {})
  self.core:statisticsChanged()
  return self
end

function Client:questRemoved(questId)
  if self.core then self.core:questRemoved(questId) end
  return self
end

function Client:quests(log)
  self.questLog = copy(log)
  if self.core then self.core:questLog(copy(log)) end
  return self
end

function Client:putItem(itemGuid, where)
  self.bags[itemGuid] = where
  return self
end

function Client:bagsUpdated()
  self.core:bagsUpdated()
  return self
end

function Client:move(location)
  self.location = copy(location)
  return self
end

function Client:slot()
  return ns.Slots.find(self.db, factsOf(self))
end

function Client:rowFor(other)
  local id = other.memberId
  for _, row in ipairs(self.core:rows()) do
    if row.memberId == id then return row end
  end
  return nil
end
