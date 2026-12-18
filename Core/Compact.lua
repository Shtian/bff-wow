local _, ns = ...

local LibSerialize = LibStub("LibSerialize")
local LibDeflate = LibStub("LibDeflate")
local Compact = {}
ns.Compact = Compact
Compact.__index = Compact

local MAX_DICTIONARY = 32768
local ZLIB_DICTIONARY_HEADER = string.char(0x78, 0xBB)

local serialize = ns.Codec.serialize

local function dictionary(previous)
  local text = previous:sub(-MAX_DICTIONARY)
  return LibDeflate:CreateDictionary(text, #text, LibDeflate:Adler32(text))
end

local function bytes(n)
  return string.char(math.floor(n / 16777216), math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
end

local function fingerprint(versions, salt)
  return salt .. bytes(ns.Codec.hash(salt .. serialize(versions)))
end

local function packet(kind, body)
  return kind .. LibDeflate:EncodeForWoWAddonChannel(body)
end

local function word(n)
  return string.char(math.floor(n / 256), n % 256)
end

local function number(body, first, last)
  local n = 0
  for pos = first, last do n = n * 256 + body:byte(pos) end
  return n
end

local function coordinate(n)
  return word(math.floor(n * 10000 + 0.5))
end

local ACTIVITIES = { "fighting", "vendor", "auction", "flying", "resting", "afk", "crafting", "alchemy",
  "blacksmithing", "enchanting", "engineering", "herbalism", "leatherworking", "mining", "skinning",
  "tailoring", "cooking", "firstAid" }
local FORMS = { "wolf", "bear", "cat", "moonkin", "travel", "seal" }

local function index(list, value)
  if value == nil then return 0 end
  for i, entry in ipairs(list) do
    if value == entry then return i end
  end
end

local function live(message)
  if message.at < 0 or message.at >= 2 ^ 32 or message.at ~= math.floor(message.at) then return end
  local at = bytes(message.at)
  if message.type == "WHERE" then
    if message.mapId > 65535 or message.mapId ~= math.floor(message.mapId) then return end
    return packet("W", at .. word(message.mapId) .. coordinate(message.x) .. coordinate(message.y)
      .. bytes(ns.Codec.hash(message.character)))
  end
  local activity, form = index(ACTIVITIES, message.doing), index(FORMS, message.form)
  if activity and form then
    return packet("A", at .. string.char(32 + activity, 32 + form + (message.quest and 8 or 0)))
  end
end

local function readWhere(body, id, ledger)
  local record = ledger:record(id)
  if not record then return nil, "mismatch" end
  local guid
  local hash = number(body, 11, 14)
  for key in pairs(record.characters or {}) do
    if ns.Codec.hash(key) == hash then
      if guid then return nil, "invalid" end
      guid = key
    end
  end
  if not guid then return nil, "mismatch" end
  return { type = "WHERE", from = id, character = guid, at = number(body, 1, 4), mapId = number(body, 5, 6),
    x = number(body, 7, 8) / 10000, y = number(body, 9, 10) / 10000 }
end

local function encode(state, message, kind, eligible)
  if kind == "own" and not message.records[1].left then
    local previous = state.previous
    state.previous = serialize(message.records[1])
    if previous and eligible then
      local stream = LibDeflate:CompressZlibWithDict(state.previous, dictionary(previous))
      if stream:sub(1, 2) == ZLIB_DICTIONARY_HEADER then return packet("D", stream:sub(3)) end
    end
  elseif not eligible then
    return nil
  elseif kind == "WHERE" or kind == "DOING" then
    return live(message)
  elseif kind == "DIGEST" then
    state.turn = (state.turn or 0) % 255 + 1
    local versions = message.partial and state.gossip:published(nil, math.huge) or message.versions
    return packet("G", fingerprint(versions, string.char(state.turn)))
  end
end

local function decode(text, id, ledger, gossip)
  local kind = text:sub(1, 1)
  local body = LibDeflate:DecodeForWoWAddonChannel(text:sub(2))
  if not body then return nil, "invalid" end
  if kind == "G" and #body == 5 then
    local versions = gossip:published(nil, math.huge)
    if fingerprint(versions, body:sub(1, 1)) ~= body then return nil, "mismatch" end
    return { type = "DIGEST", from = id, versions = versions, turns = true }
  elseif kind == "W" and #body == 14 then
    return readWhere(body, id, ledger)
  elseif kind == "A" and #body == 6 then
    local activity, flags = body:byte(5) - 32, body:byte(6) - 32
    if activity >= 0 and activity <= #ACTIVITIES and flags >= 0 and flags < 16 and flags % 8 <= #FORMS then
      return { type = "DOING", from = id, at = number(body, 1, 4), quest = flags >= 8 or nil,
        doing = ACTIVITIES[activity], form = FORMS[flags % 8] }
    end
  elseif kind == "D" then
    local base = ledger:record(id)
    if not base then return nil, "mismatch" end
    local serialized = LibDeflate:DecompressZlibWithDict(ZLIB_DICTIONARY_HEADER .. body, dictionary(serialize(base)))
    if not serialized then return nil, "mismatch" end
    local ok, record = LibSerialize:Deserialize(serialized)
    if ok and type(record) == "table" and record.id == id then
      return { type = "DATA", from = id, records = { record } }
    end
  end
  return nil, "invalid"
end

function Compact.new(ledger, gossip)
  return setmetatable({ ledger = ledger, gossip = gossip, peers = {} }, Compact)
end

function Compact:reset()
  self.previous = nil
  for _, peer in pairs(self.peers) do
    peer.introduced, peer.ready = nil, nil
  end
end

function Compact:forget(name)
  self.peers[name] = nil
end

function Compact:outgoing(message, to, kind)
  if self.character ~= self.ledger:playing() then
    self:reset()
    self.character = self.ledger:playing()
  end
  if kind == "DIGEST" then message.v = ns.Codec.PROTOCOL end
  if to then
    if self.peers[to] then self.peers[to].introduced = true end
    return
  end
  local eligible = {}
  for name, peer in pairs(self.peers) do
    if peer.ready and peer.introduced and ((kind ~= "own" and kind ~= "DIGEST") or not self.gossip:pending(name)) then
      eligible[name] = true
    end
    peer.introduced = true
  end
  local text = encode(self, message, kind, next(eligible) ~= nil)
  if text and #text <= 255 then return { text = text, peers = eligible } end
end

local TYPES = { D = "DATA", G = "DIGEST", W = "WHERE", A = "DOING" }

function Compact.kind(text)
  return TYPES[text:sub(1, 1)]
end

function Compact:incoming(text, name)
  if Compact.kind(text) then
    if type(name) ~= "string" or #text > 255 then return nil, "invalid" end
    local peer = self.peers[name]
    if not peer then
      self.gossip:compare(name)
      return nil, "unknown sender"
    end
    local value, reason = decode(text, peer.id, self.ledger, self.gossip)
    if value and value.type == "DIGEST" then peer.ready, peer.introduced = true, true end
    if reason == "mismatch" then self.gossip:compare(name) end
    return value, reason
  end

  local value, reason = ns.Codec.decode(text)
  if type(name) == "string" and type(value) == "table" and type(value.from) == "string"
      and value.from ~= self.ledger:memberId() then
    local peer = self.peers[name]
    if not peer or peer.id ~= value.from then
      peer = { id = value.from }
      self.peers[name] = peer
    end
    if value.type == "DIGEST" and type(value.versions) == "table" then
      local held = value.versions[self.ledger:memberId()]
      if value.v ~= ns.Codec.PROTOCOL then peer.introduced = nil end
      local current = type(held) == "number" and held == self.gossip.ownSent
      peer.ready = value.v == ns.Codec.PROTOCOL and (current or (value.partial and held == nil))
    end
  end
  return value, reason
end
