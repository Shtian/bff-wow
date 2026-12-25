local _, ns = ...

local Whispers = {}
Whispers.__index = Whispers
ns.Whispers = Whispers

Whispers.SHORTEST_SHOWN_WAIT = 1

local function readable(value)
  return type(value) == "string" and not (issecretvalue and issecretvalue(value))
end

function Whispers.new(prefix, handlers)
  local self = setmetatable({
    prefix = prefix,
    handlers = handlers,
    outbox = ns.Outbox.new(GetTimePreciseSec),
    framing = ns.Framing.new({ now = GetTime, random = math.random, lost = handlers.lost }),
    slowest = 0,
  }, Whispers)
  self.onSent = function(flight, sent, result)
    if sent == false then
      self:settle(flight, ("failed (result %s)"):format(tostring(result)), true)
    else
      self:settle(flight, "sent")
    end
  end
  return self
end

function Whispers:listen(accept)
  C_ChatInfo.RegisterAddonMessagePrefix(self.prefix)
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("CHAT_MSG_ADDON")
  frame:SetScript("OnEvent", function(_, _, prefix, text, distribution, sender)
    if not readable(prefix) or prefix ~= self.prefix then return end
    if not readable(distribution) or distribution ~= "WHISPER" then return end
    if not readable(text) or not readable(sender) or #text > ns.Framing.MAX_BYTES then return end
    if self.trace then self.trace(("WHISPER from %s · %d B"):format(sender, #text)) end
    if accept then accept(text, sender) else self:receive(text, sender) end
  end)
end

function Whispers:receive(text, sender)
  if ns.Framing.isChunk(text) then
    local message, chunks = self.framing:receive(self.handlers.key(sender), text)
    if not message then return end
    if self.trace and chunks > 1 then
      self.trace(("  message from %s whole · %d B · %d chunks"):format(sender, #message, chunks))
    end
    text = message
  end
  self.handlers.received(text, self.handlers.name(sender))
end

local function traceDropped(self, name, count, why)
  if self.trace and count > 0 then self.trace(("  dropped %d unsent chunks to %s (%s)"):format(count, name, why)) end
end

-- WoW: a chunk already handed to ChatThrottleLib can't be taken back.
local function noteDropped(self, name, count, why)
  traceDropped(self, name, count, why)
  if self.handlers.dropped and not self.outbox:isHandedOver(self.handlers.key(name)) then self.handlers.dropped(name) end
end

function Whispers:forget(key)
  local name, count = self.outbox:drop(key)
  if name then noteDropped(self, name, count, "gone") end
  self.framing:forget(key)
end

function Whispers:clear()
  for _, dropped in ipairs(self.outbox:dropAll()) do noteDropped(self, dropped.name, dropped.count, "link down") end
  self.framing:clear()
end

local function traceChunk(self, flight, outcome)
  local waited = GetTimePreciseSec() - flight.handedOver
  if waited >= Whispers.SHORTEST_SHOWN_WAIT then outcome = outcome .. (" · waited %.1f s"):format(waited) end
  self.trace(("  chunk %d/%d to %s · %d B · %s"):format(flight.index, flight.total, flight.name, #flight.chunk, outcome))
end

local function wholeMessageSent(self, flight)
  local took = GetTimePreciseSec() - flight.delivery.firstHandedOver
  self.slowest = math.max(self.slowest, took)
  if self.trace and took >= Whispers.SHORTEST_SHOWN_WAIT then
    self.trace(("  to %s · all %d chunks sent after %.1f s"):format(flight.name, flight.total, took))
  end
end

-- WoW: ChatThrottleLib can call back inside SendAddonMessage. A throttled
-- chunk is queued again without a callback.
local function pump(self)
  if self.pumping then return end
  self.pumping = true
  while true do
    local flight = self.outbox:take()
    if not flight then break end
    local priority = flight.short and "ALERT" or "NORMAL"
    ChatThrottleLib:SendAddonMessage(priority, self.prefix, flight.chunk, "WHISPER", flight.name, self.prefix, self.onSent, flight)
  end
  self.pumping = false
end

function Whispers:settle(flight, outcome, refused, stillHeld)
  local name = flight.name
  local result = self.outbox:sent(flight, refused)
  local message = flight.delivery.message
  if not refused and not stillHeld and self.onTraffic and message.onTraffic == self.onTraffic then
    self.onTraffic(name, flight.chunk, message.fullSize)
  end
  if self.trace then traceChunk(self, flight, result.late and (outcome .. " (late)") or outcome) end
  traceDropped(self, name, result.dropped, "a chunk failed")
  if result.whole and not stillHeld then
    if not flight.short then wholeMessageSent(self, flight) end
    if flight.progress then flight.progress(self.handlers.name(name), true) end
  end
  if not stillHeld and self.handlers.chunk then self.handlers.chunk(name, result.queued, refused == true) end
  if refused and self.handlers.failed then C_Timer.After(0, function() self.handlers.failed(name) end) end
  pump(self)
end

function Whispers:tick()
  local flight = self.outbox:overdue()
  if flight then
    self:settle(flight, ("no callback after %d s, counted as gone"):format(ns.Outbox.NO_CALLBACK_AFTER), false, true)
  end
  self.framing:tick()
end

function Whispers:send(names, encode, shorter, progress, kind)
  local onTraffic, fullSize = self.onTraffic
  if onTraffic and shorter then
    local full = encode()
    fullSize = #full
    encode = function() return full end
  end
  self.framing:eachBatch(names, self.handlers.name, encode, shorter, function(group, chunks, size, compact)
    local peers = {}
    for i, name in ipairs(group) do
      if self.trace then self.trace(("  to %s · %d B · %d chunks"):format(name, size, #chunks)) end
      if self.handlers.queued then self.handlers.queued(name) end
      if progress then progress(self.handlers.name(name), false) end
      peers[i] = { key = self.handlers.key(name), name = name }
    end
    local replaced = self.outbox:add(peers, {
      chunks = chunks, kind = kind, progress = progress, onTraffic = onTraffic, fullSize = compact and fullSize,
    })
    if self.trace then
      for _, delivery in ipairs(replaced) do
        self.trace(("  to %s · replaced a waiting %s"):format(delivery.name, delivery.message.kind))
      end
    end
    pump(self)
  end)
end
