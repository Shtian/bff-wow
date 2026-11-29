local Fonts = {}

local metrics = require("metrics")

local FAMILIES = {
  { pattern = "FRIZQT", family = "friz" },
  { pattern = "ARIALN", family = "narrow" },
  { pattern = "Tiny5", family = "tiny5" },
}

function Fonts.family(path)
  path = tostring(path or "")
  for _, f in ipairs(FAMILIES) do
    if path:find(f.pattern, 1, true) then return f.family end
  end
  return "narrow"
end

local function codepoints(text)
  local i, n = 1, #text
  return function()
    if i > n then return nil end
    local c = text:byte(i)
    local len = c < 0x80 and 1 or c < 0xE0 and 2 or c < 0xF0 and 3 or 4
    local cp
    if len == 1 then
      cp = c
    elseif len == 2 then
      cp = (c % 0x20) * 0x40 + (text:byte(i + 1) or 0) % 0x40
    elseif len == 3 then
      cp = (c % 0x10) * 0x1000 + ((text:byte(i + 1) or 0) % 0x40) * 0x40 + (text:byte(i + 2) or 0) % 0x40
    else
      cp = (c % 0x08) * 0x40000 + ((text:byte(i + 1) or 0) % 0x40) * 0x1000
        + ((text:byte(i + 2) or 0) % 0x40) * 0x40 + (text:byte(i + 3) or 0) % 0x40
    end
    i = i + len
    return cp
  end
end

local cache = {}

function Fonts.width(path, size, text)
  local family = Fonts.family(path)
  local key = family .. "\0" .. text
  local unit = cache[key]
  if not unit then
    local table_ = metrics[family]
    unit = 0
    for cp in codepoints(text) do
      unit = unit + (table_[cp] or table_.fallback)
    end
    cache[key] = unit
  end
  return unit * size
end

return Fonts
