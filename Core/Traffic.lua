local _, ns = ...

local Traffic = { INTERVAL = 4, BARS = 30 }
Traffic.__index = Traffic
ns.Traffic = Traffic

function Traffic.new()
  return setmetatable({ bins = {}, full = 0, sent = 0, fullChunks = 0, chunks = 0, compact = 0 }, Traffic)
end

local function binAt(self, tick)
  local slot = tick % Traffic.BARS + 1
  local bin = self.bins[slot]
  if not bin or bin.tick ~= tick then
    bin = { tick = tick, full = 0, sent = 0 }
    self.bins[slot] = bin
  end
  return bin
end

function Traffic:record(now, name, chunk, fullSize)
  local full, count = #chunk, 1
  if fullSize then
    count = ns.Framing.count(fullSize)
    full = fullSize + count * (ns.Framing.MAX_BYTES - ns.Framing.ROOM)
    self.compact = self.compact + 1
    self.last = { name = name, kind = ns.Compact.kind(chunk), full = full, sent = #chunk }
  end
  self.full, self.sent = self.full + full, self.sent + #chunk
  self.fullChunks, self.chunks = self.fullChunks + count, self.chunks + 1
  local bin = binAt(self, math.floor(now / Traffic.INTERVAL))
  bin.full, bin.sent = bin.full + full, bin.sent + #chunk
end

function Traffic:history(now)
  local tick = math.floor(now / Traffic.INTERVAL)
  local bins, peak = {}, 0
  for i = 1, Traffic.BARS do
    local bin = binAt(self, tick - Traffic.BARS + i)
    bins[i] = bin
    peak = math.max(peak, bin.full, bin.sent)
  end
  return bins, peak
end
