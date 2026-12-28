local _, ns = ...

local LibSerialize = LibStub("LibSerialize")
local LibDeflate = LibStub("LibDeflate")

local Payload = {}
ns.Payload = Payload

local MAX_DICTIONARY = 32768
local ZLIB_DICTIONARY_HEADER = string.char(0x78, 0xBB)

-- WoW: Lua 5.1 numbers are doubles, exact only up to 2^53.
function Payload.hash(text)
  local hash = 2166136261
  for i = 1, #text do
    hash = bit.bxor(hash, text:byte(i)) % 2 ^ 32
    hash = (hash * 403 + (hash % 256) * 2 ^ 24) % 2 ^ 32
  end
  return hash
end

local STABLE = { stable = true }

function Payload.serialize(value)
  return LibSerialize:SerializeEx(STABLE, value)
end

local function deserialize(text)
  if text then
    local ok, value = LibSerialize:Deserialize(text)
    if ok then return value end
  end
  return nil, "invalid"
end

function Payload.encode(value)
  return LibDeflate:EncodeForWoWAddonChannel(LibDeflate:CompressDeflate(Payload.serialize(value)))
end

function Payload.decode(text)
  local stream = LibDeflate:DecodeForWoWAddonChannel(text)
  return deserialize(stream and LibDeflate:DecompressDeflate(stream))
end

function Payload.packet(tag, body)
  if not body then return end
  local text = tag .. LibDeflate:EncodeForWoWAddonChannel(body)
  if #text <= ns.Framing.MAX_BYTES then return text end
end

function Payload.body(text)
  if #text <= ns.Framing.MAX_BYTES then return LibDeflate:DecodeForWoWAddonChannel(text:sub(2)) end
end

local ADDRESS_LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

local function lettersFor(first, second, third)
  local bits = first * 65536 + (second or 0) * 256 + (third or 0)
  local letters = {}
  for i = 1, third and 4 or second and 3 or 2 do
    local at = math.floor(bits / 64 ^ (4 - i)) % 64 + 1
    letters[i] = ADDRESS_LETTERS:sub(at, at)
  end
  return table.concat(letters)
end

function Payload.forAddress(text)
  local packed, letters = LibDeflate:CompressDeflate(text), {}
  for i = 1, #packed, 3 do letters[#letters + 1] = lettersFor(packed:byte(i, i + 2)) end
  return table.concat(letters)
end

local BACKUP_FORMAT = 1
local DIGITS = {}
for i = 1, 64 do DIGITS[ADDRESS_LETTERS:byte(i)] = i - 1 end
DIGITS[("+"):byte()], DIGITS[("/"):byte()] = DIGITS[("-"):byte()], DIGITS[("_"):byte()]

local function fromLetters(letters)
  local bytes, held, bits = {}, 0, 0
  for i = 1, #letters do
    held, bits = held * 64 + DIGITS[letters:byte(i)], bits + 6
    if bits >= 8 then
      bits = bits - 8
      bytes[#bytes + 1] = string.char(math.floor(held / 2 ^ bits))
      held = held % 2 ^ bits
    end
  end
  return table.concat(bytes)
end

function Payload.fromBackup(pasted)
  local text = pasted:gsub("%s+", ""):gsub("^%a+://[^#]*#", "")
  local format, letters = text:match("^BFF(%d+):([%w%+/%-_]*)=*$")
  if not format then return nil, text:find("^BFF%d+:") and "damaged" or "notABackup" end
  if tonumber(format) > BACKUP_FORMAT then return nil, "tooNew" end
  local ok, json, unread = pcall(function() return LibDeflate:DecompressDeflate(fromLetters(letters)) end)
  if not ok or not json or unread > 0 then return nil, "damaged" end
  return json
end

local function dictionary(previous)
  local text = previous:sub(-MAX_DICTIONARY)
  return LibDeflate:CreateDictionary(text, #text, LibDeflate:Adler32(text))
end

function Payload.delta(previous, current)
  local stream = LibDeflate:CompressZlibWithDict(current, dictionary(previous))
  if stream:sub(1, 2) == ZLIB_DICTIONARY_HEADER then return stream:sub(3) end
end

function Payload.restore(previous, body)
  local text = LibDeflate:DecompressZlibWithDict(ZLIB_DICTIONARY_HEADER .. body, dictionary(previous))
  if not text then return nil, "mismatch" end
  return deserialize(text)
end

function Payload.uint32(n)
  return string.char(math.floor(n / 16777216), math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
end

function Payload.fingerprint(value, salt)
  return salt .. Payload.uint32(Payload.hash(salt .. Payload.serialize(value)))
end
