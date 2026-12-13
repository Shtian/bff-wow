local Stub = { textures = {}, now = 0 }

local function noop() end

local Region = {}
Region.__index = function(_, k)
  return rawget(Region, k) or noop
end

function Region:Show() self.shown = true end
function Region:Hide() self.shown = false end
function Region:SetShown(v) self.shown = not not v end
function Region:IsShown() return self.shown end
function Region:SetAlpha(a) self.alpha = a end
function Region:GetAlpha() return self.alpha end
function Region:SetSize(w, h) self.w, self.h = w, h end
function Region:SetWidth(w) self.w = w end
function Region:SetHeight(h) self.h = h end
function Region:GetWidth() return self.w or 0 end
function Region:GetHeight() return self.h or 0 end
function Region:ClearAllPoints() self.point = nil end
function Region:SetPoint(point, a, b, c, d)
  local x, y
  if type(a) == "number" then x, y = a, b
  elseif type(b) == "string" then x, y = c, d
  else x, y = b, c end
  if type(x) ~= "number" then x, y = 0, 0 end
  self.point = { point = point, x = x, y = y }
end
function Region:SetAllPoints() self.point = { all = true } end
function Region:GetEffectiveScale() return 1 end

local Texture = {}
Texture.__index = function(_, k)
  return rawget(Texture, k) or rawget(Region, k) or noop
end
function Texture:SetTexture(file) self.file = file; self.color = nil end
function Texture:SetColorTexture(r, g, b, a) self.color = { r, g, b, a or 1 }; self.file = nil end
function Texture:SetTexCoord(l, r, t, b) self.tc = { l, r, t, b } end
function Texture:SetVertexColor(r, g, b) self.vc = { r, g, b } end
function Texture:SetBlendMode(m) self.blend = m end

local Frame = {}
Frame.__index = function(_, k)
  return rawget(Frame, k) or rawget(Region, k) or noop
end
function Frame:CreateTexture(_, layer, _, sublevel)
  local t = setmetatable({ shown = true, alpha = 1, layer = layer or "ARTWORK", sublevel = sublevel or 0,
    parent = self, order = #Stub.textures + 1 }, Texture)
  Stub.textures[#Stub.textures + 1] = t
  return t
end
function Frame:CreateFontString()
  return setmetatable({ shown = true, alpha = 1 }, Region)
end
function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:GetScript(name) return self.scripts[name] end

function CreateFrame(_, _, parent)
  return setmetatable({ shown = true, alpha = 1, parent = parent, scripts = {} }, Frame)
end

function GetTime() return Stub.now end

RAID_CLASS_COLORS = {
  WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 },
  HUNTER = { r = 0.67, g = 0.83, b = 0.45 }, ROGUE = { r = 1.0, g = 0.96, b = 0.41 },
  PRIEST = { r = 1.0, g = 1.0, b = 1.0 }, SHAMAN = { r = 0.0, g = 0.44, b = 0.87 },
  MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARLOCK = { r = 0.53, g = 0.53, b = 0.93 },
  DRUID = { r = 1.0, g = 0.49, b = 0.04 },
}

local function visible(region)
  while region do
    if rawget(region, "shown") == false then return false end
    region = rawget(region, "parent")
  end
  return true
end

local LAYERS = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3 }

local function placed(t)
  local p = rawget(t, "point")
  if p.all then return nil, nil, nil, nil end
  local x, y, w, h = p.x or 0, p.y or 0, rawget(t, "w") or 0, rawget(t, "h") or 0
  if p.point:find("RIGHT") then x = x - w elseif not p.point:find("LEFT") then x = x - w / 2 end
  if p.point:find("TOP") then y = y - h elseif not p.point:find("BOTTOM") then y = y - h / 2 end
  return x, y, w, h
end

function Stub.dump()
  local out = {}
  for _, t in ipairs(Stub.textures) do
    local file, color = rawget(t, "file"), rawget(t, "color")
    if visible(t) and rawget(t, "point") and (file or color) and (rawget(t, "alpha") or 1) > 0 then
      local x, y, w, h = placed(t)
      out[#out + 1] = {
        file = file and file:match("([^\\]+)$"), color = color, tc = rawget(t, "tc"),
        x = x, y = y, w = w, h = h, a = rawget(t, "alpha") or 1, vc = rawget(t, "vc"), blend = rawget(t, "blend"),
        z = LAYERS[t.layer] * 100 + (t.sublevel or 0) + 10, order = t.order,
      }
    end
  end
  table.sort(out, function(a, b)
    if a.z ~= b.z then return a.z < b.z end
    return a.order < b.order
  end)
  return out
end

local SKIPPED_KEYS = { order = true, z = true }

local function encode(v)
  local kind = type(v)
  if kind == "table" then
    local parts = {}
    if #v > 0 or next(v) == nil then
      for i, e in ipairs(v) do parts[i] = encode(e) end
      return "[" .. table.concat(parts, ",") .. "]"
    end
    for k, e in pairs(v) do
      if not SKIPPED_KEYS[k] then parts[#parts + 1] = string.format("%q", tostring(k)) .. ":" .. encode(e) end
    end
    return "{" .. table.concat(parts, ",") .. "}"
  elseif kind == "number" then
    if v ~= v then return "0" end
    if math.floor(v) == v then return tostring(v) end
    return string.format("%.4f", v)
  elseif kind == "string" then
    return string.format("%q", v)
  elseif kind == "boolean" then
    return tostring(v)
  end
  return "null"
end
Stub.encode = encode

return Stub
