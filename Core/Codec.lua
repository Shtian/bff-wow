local _, ns = ...

local Codec = {}
ns.Codec = Codec

Codec.PROTOCOL = 3
Codec.FULL = 2

function Codec.encode(value)
  return Codec.FULL .. "|" .. ns.Payload.encode(value)
end

function Codec.decode(message)
  local protocol, payload = message:match("^(%d+)|(.*)$")
  protocol = tonumber(protocol)
  if not protocol then return nil, "invalid" end
  if protocol > Codec.PROTOCOL then return nil, "newer" end
  if protocol ~= Codec.FULL then return nil, "invalid" end
  return ns.Payload.decode(payload)
end
