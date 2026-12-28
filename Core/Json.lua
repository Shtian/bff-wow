local _, ns = ...

local Json = {}
ns.Json = Json

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\" }
local LARGEST = 2 ^ 53

local List = {}

function Json.list(values)
  return setmetatable({ values = values }, List)
end

local function escaped(char)
  return ESCAPES[char] or ("\\u%04x"):format(char:byte())
end

local function quoted(text)
  return '"' .. text:gsub('[%c"\\]', escaped) .. '"'
end

local written

local function listText(values)
  local items = {}
  for i = 1, #values do items[#items + 1] = written(values[i]) end
  return #items > 0 and "[" .. table.concat(items, ",") .. "]" or nil
end

local function namesOf(fields)
  local names, keys = {}, {}
  for key in pairs(fields) do
    if type(key) == "string" or type(key) == "number" then
      local name = type(key) == "number" and ("%.14g"):format(key) or key
      if keys[name] == nil then names[#names + 1] = name end
      keys[name] = key
    end
  end
  table.sort(names)
  return names, keys
end

local function objectText(fields)
  local items = {}
  local names, keys = namesOf(fields)
  for _, name in ipairs(names) do
    local text = written(fields[keys[name]])
    if text then items[#items + 1] = quoted(name) .. ":" .. text end
  end
  return #items > 0 and "{" .. table.concat(items, ",") .. "}" or nil
end

function written(value)
  local kind = type(value)
  if kind == "string" then return quoted(value) end
  if kind == "boolean" then return tostring(value) end
  if kind == "number" then
    return value > -LARGEST and value < LARGEST and ("%.14g"):format(value) or nil
  end
  if kind ~= "table" then return nil end
  if getmetatable(value) == List then return listText(value.values) end
  return objectText(value)
end

function Json.write(value)
  return written(value) or "{}"
end

local MAX_DEPTH = 30
local UNESCAPED = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }

local function fail() error("not JSON", 0) end

local function continued(code, places)
  return string.char(0x80 + math.floor(code / 0x40 ^ places) % 0x40)
end

local function utf8(code)
  if code < 0x80 then return string.char(code) end
  if code < 0x800 then return string.char(0xC0 + math.floor(code / 0x40)) .. continued(code, 0) end
  if code < 0x10000 then
    return string.char(0xE0 + math.floor(code / 0x1000)) .. continued(code, 1) .. continued(code, 0)
  end
  return string.char(0xF0 + math.floor(code / 0x40000)) .. continued(code, 2) .. continued(code, 1) .. continued(code, 0)
end

local function codeAt(text, at)
  return tonumber(text:match("^\\u(%x%x%x%x)", at) or fail(), 16)
end

local function readEscape(text, at)
  local kind = text:sub(at + 1, at + 1)
  if kind ~= "u" then return UNESCAPED[kind] or fail(), at + 2 end
  local code = codeAt(text, at)
  if code < 0xD800 or code > 0xDFFF then return utf8(code), at + 6 end
  local low = codeAt(text, at + 6)
  if code > 0xDBFF or low < 0xDC00 or low > 0xDFFF then fail() end
  return utf8(0x10000 + (code - 0xD800) * 0x400 + low - 0xDC00), at + 12
end

local function readString(text, at)
  local parts = {}
  at = at + 1
  while true do
    local plain = text:match('^[^"\\]+', at) or ""
    parts[#parts + 1], at = plain, at + #plain
    local char = text:sub(at, at)
    if char == '"' then return table.concat(parts), at + 1 end
    if char ~= "\\" then fail() end
    parts[#parts + 1], at = readEscape(text, at)
  end
end

local function skip(text, at) return text:find("[^ \t\r\n]", at) or fail() end

local readValue

local function readItems(text, at, close, readItem)
  at = skip(text, at + 1)
  if text:sub(at, at) == close then return at + 1 end
  while true do
    at = skip(text, readItem(at))
    local char = text:sub(at, at)
    if char == close then return at + 1 end
    if char ~= "," then fail() end
    at = skip(text, at + 1)
  end
end

local function readObject(text, at, depth)
  local fields = {}
  return fields, readItems(text, at, "}", function(from)
    if text:sub(from, from) ~= '"' then fail() end
    local name, after = readString(text, from)
    after = skip(text, after)
    if text:sub(after, after) ~= ":" then fail() end
    fields[name], after = readValue(text, skip(text, after + 1), depth)
    return after
  end)
end

local function readList(text, at, depth)
  local values = {}
  return values, readItems(text, at, "]", function(from)
    local value, after = readValue(text, from, depth)
    values[#values + 1] = value ~= nil and value
    return after
  end)
end

local function readNumber(text, at)
  local digits = text:match("^%-?%d+%.?%d*[eE]?[+-]?%d*", at) or fail()
  local number = tonumber(digits)
  if not number or number <= -LARGEST or number >= LARGEST then fail() end
  return number, at + #digits
end

function readValue(text, at, depth)
  if depth > MAX_DEPTH then fail() end
  local char = text:sub(at, at)
  if char == '"' then return readString(text, at) end
  if char == "{" then return readObject(text, at, depth + 1) end
  if char == "[" then return readList(text, at, depth + 1) end
  if text:find("^true", at) then return true, at + 4 end
  if text:find("^false", at) then return false, at + 5 end
  if text:find("^null", at) then return nil, at + 4 end
  return readNumber(text, at)
end

function Json.read(text)
  local ok, value, after = pcall(function() return readValue(text, skip(text, 1), 0) end)
  if ok and not text:find("[^ \t\r\n]", after) then return value end
  return nil
end
