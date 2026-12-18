local _, ns = ...

local LibSerialize = LibStub("LibSerialize")
local LibDeflate = LibStub("LibDeflate")

local Codec = {}
ns.Codec = Codec

Codec.PROTOCOL = 3
Codec.FULL = 2
Codec.OLDEST = 1

-- WoW: Lua 5.1 numbers are doubles, exact only up to 2^53.
function Codec.hash(text)
  local hash = 2166136261
  for i = 1, #text do
    hash = bit.bxor(hash, text:byte(i)) % 2 ^ 32
    hash = (hash * 403 + (hash % 256) * 2 ^ 24) % 2 ^ 32
  end
  return hash
end

local STABLE = { stable = true }

function Codec.serialize(value)
  return LibSerialize:SerializeEx(STABLE, value)
end

function Codec.encode(value)
  local compressed = LibDeflate:CompressDeflate(Codec.serialize(value))
  return Codec.FULL .. "|" .. LibDeflate:EncodeForWoWAddonChannel(compressed)
end

function Codec.decode(message)
  local protocol, payload = message:match("^(%d+)|(.*)$")
  protocol = tonumber(protocol)
  if not protocol then return nil, "invalid" end
  if protocol > Codec.PROTOCOL then return nil, "newer" end
  if protocol > Codec.FULL or protocol < Codec.OLDEST then return nil, "invalid" end

  local compressed = LibDeflate:DecodeForWoWAddonChannel(payload)
  local serialized = compressed and LibDeflate:DecompressDeflate(compressed)
  if not serialized then return nil, "invalid" end
  local ok, value = LibSerialize:Deserialize(serialized)
  if not ok then return nil, "invalid" end
  return value
end
