local _, ns = ...

local Outbox = {}
Outbox.__index = Outbox
ns.Outbox = Outbox

Outbox.NO_CALLBACK_AFTER = 30

function Outbox.new(now)
  return setmetatable({ now = now, line = {}, flying = nil, current = nil, lastStart = nil }, Outbox)
end

local function isShort(delivery)
  return #delivery.message.chunks == 1
end

local function unsent(delivery)
  return #delivery.message.chunks - delivery.next + 1
end

local function byKey(a, b)
  return a.key < b.key
end

local function startingAfter(peers, key)
  local sorted = {}
  for i, peer in ipairs(peers) do sorted[i] = peer end
  table.sort(sorted, byKey)
  local first = 1
  for i, peer in ipairs(sorted) do
    if key and peer.key > key then
      first = i
      break
    end
  end
  local turned = {}
  for i = 0, #sorted - 1 do turned[#turned + 1] = sorted[(first - 1 + i) % #sorted + 1] end
  return turned
end

local function waitingOfKind(self, key, kind)
  if not kind then return nil end
  for i, delivery in ipairs(self.line) do
    if delivery.key == key and delivery.message.kind == kind and delivery.next == 1 then return i end
  end
  return nil
end

function Outbox:add(peers, message)
  local order = peers
  if #message.chunks > 1 and #peers > 1 then
    order = startingAfter(peers, self.lastStart)
    self.lastStart = order[1].key
  end
  local replaced = {}
  for _, peer in ipairs(order) do
    local delivery = { key = peer.key, name = peer.name, message = message, next = 1 }
    local at = waitingOfKind(self, peer.key, message.kind)
    if at then
      replaced[#replaced + 1] = self.line[at]
      self.line[at] = delivery
    else
      self.line[#self.line + 1] = delivery
    end
  end
  return replaced
end

local function firstShort(self)
  for _, delivery in ipairs(self.line) do
    if isShort(delivery) then return delivery end
  end
  return nil
end

local function remove(self, delivery)
  if self.current == delivery then self.current = nil end
  for i, waiting in ipairs(self.line) do
    if waiting == delivery then
      table.remove(self.line, i)
      return true
    end
  end
  return false
end

local function nextDelivery(self)
  local short = firstShort(self)
  if short then return short end
  self.current = self.current or self.line[1]
  return self.current
end

function Outbox:take()
  if self.flying then return nil end
  local delivery = nextDelivery(self)
  if not delivery then return nil end
  local now = self.now()
  delivery.firstHandedOver = delivery.firstHandedOver or now
  local index = delivery.next
  delivery.next = index + 1
  if unsent(delivery) == 0 then remove(self, delivery) end
  local message = delivery.message
  self.flying = {
    delivery = delivery, key = delivery.key, name = delivery.name, index = index, total = #message.chunks,
    short = isShort(delivery), chunk = message.chunks[index], progress = message.progress, handedOver = now,
  }
  return self.flying
end

function Outbox:has(key)
  for _, delivery in ipairs(self.line) do
    if delivery.key == key then return true end
  end
  return false
end

function Outbox:isHandedOver(key)
  return self.flying ~= nil and self.flying.key == key
end

function Outbox:sent(flight, refused)
  local late = flight ~= self.flying
  if not late then self.flying = nil end
  local delivery = flight.delivery
  local dropped = 0
  if refused and remove(self, delivery) then dropped = unsent(delivery) end
  return {
    whole = not late and not refused and flight.index == flight.total,
    dropped = dropped,
    queued = self:has(flight.key),
    late = late,
  }
end

function Outbox:overdue()
  local flight = self.flying
  if flight and self.now() - flight.handedOver >= Outbox.NO_CALLBACK_AFTER then return flight end
  return nil
end

function Outbox:drop(key)
  local name, count = nil, 0
  for i = #self.line, 1, -1 do
    local delivery = self.line[i]
    if delivery.key == key then
      name, count = delivery.name, count + unsent(delivery)
      remove(self, delivery)
    end
  end
  return name, count
end

function Outbox:dropAll()
  local counts, names = {}, {}
  for _, delivery in ipairs(self.line) do
    if not counts[delivery.key] then names[#names + 1] = delivery end
    counts[delivery.key] = (counts[delivery.key] or 0) + unsent(delivery)
  end
  self.line, self.current = {}, nil
  local dropped = {}
  for i, delivery in ipairs(names) do dropped[i] = { name = delivery.name, count = counts[delivery.key] } end
  return dropped
end
