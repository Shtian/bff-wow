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
