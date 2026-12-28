local Fonts = require("fonts")

local Wow = { now = 1000, serverTime = 0, regions = {}, frames = {}, timers = {}, version = 0, missing = {} }

local SCREEN_W, SCREEN_H = 1600, 900
Wow.SCREEN_W, Wow.SCREEN_H = SCREEN_W, SCREEN_H

local function noop() end
local function changed() Wow.version = Wow.version + 1 end

local STRATA = {
  WORLD = 0, BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
  FULLSCREEN_DIALOG = 7, TOOLTIP = 8,
}
local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }

local Region = {}
local regionMeta = {}

local function lookup(class, key)
  local v = class[key]
  if v ~= nil then return v end
  if class.__base then return lookup(class.__base, key) end
  return nil
end

local function classMeta(class)
  local meta = regionMeta[class]
  if meta then return meta end
  meta = {
    __index = function(_, key)
      local v = lookup(class, key)
      if v ~= nil then return v end
      if type(key) == "string" and key:match("^[A-Z]") then
        Wow.missing[class.__type .. ":" .. key] = true
      end
      return nil
    end,
  }
  regionMeta[class] = meta
  return meta
end

local function new(class, fields)
  local region = setmetatable(fields or {}, classMeta(class))
  region.__points = {}
  region.__shown = true
  region.__alpha = 1
  region.__scale = 1
  region.__order = #Wow.regions + 1
  Wow.regions[#Wow.regions + 1] = region
  changed()
  return region
end

Region.__type = "Region"

function Region:GetObjectType() return self.__objectType end
function Region:IsObjectType(kind)
  if kind == "Region" or kind == "ScriptRegion" or kind == "Object" then return true end
  return self.__objectType == kind or (kind == "Frame" and self.__isFrame)
end
function Region:GetName() return self.__name end
function Region:GetDebugName() return self.__name or tostring(self) end
function Region:GetParent() return self.__parent end
function Region:SetParent(parent)
  if self.__parent and self.__parent.__children and self.__isFrame then
    for i, child in ipairs(self.__parent.__children) do
      if child == self then table.remove(self.__parent.__children, i) break end
    end
  end
  if type(parent) == "string" then parent = _G[parent] end
  self.__parent = parent
  if parent and self.__isFrame then
    parent.__children = parent.__children or {}
    parent.__children[#parent.__children + 1] = self
  end
  changed()
end

function Region:Show()
  if self.__shown then return end
  local was = self:IsVisible()
  self.__shown = true
  changed()
  if not was and self:IsVisible() and self.__isFrame then Wow.fireShow(self, "OnShow") end
end
function Region:Hide()
  if not self.__shown then return end
  local was = self:IsVisible()
  self.__shown = false
  changed()
  if was and self.__isFrame then Wow.fireShow(self, "OnHide") end
end
function Region:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Region:IsShown() return self.__shown end
function Region:IsVisible()
  local region = self
  while region do
    if not region.__shown then return false end
    region = region.__parent
  end
  return true
end

function Region:SetAlpha(a) self.__alpha = math.max(0, math.min(1, a or 1)); changed() end
function Region:GetAlpha() return self.__alpha end
function Region:GetEffectiveAlpha()
  local a, region = 1, self
  while region do
    a = a * (region.__alpha or 1)
    region = region.__parent
  end
  return a
end

function Region:SetScale(s) self.__scale = s; changed() end
function Region:GetScale() return self.__scale end
function Region:GetEffectiveScale()
  local s = self.__isFrame and self.__scale or 1
  local parent = self.__parent
  while parent do
    s = s * (parent.__scale or 1)
    parent = parent.__parent
  end
  return s
end

function Region:SetWidth(w) self.__w = w; changed() end
function Region:SetHeight(h) self.__h = h; changed() end
function Region:SetSize(w, h) self.__w, self.__h = w, h; changed() end

local POINTS = {
  TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
  RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}

local setPointCalls = 0
function Region:SetPoint(point, a, b, c, d)
  point = point:upper()
  local rel, relPoint, x, y
  if type(a) == "number" then
    x, y = a, b
  elseif type(b) == "number" then
    rel, x, y = a, b, c
  else
    rel, relPoint, x, y = a, b, c, d
  end
  if type(rel) == "string" then rel = _G[rel] end
  if rel == nil and a == nil and b == nil then rel = self.__parent end
  if rel == nil then rel = self.__parent end
  local previous = self.__points[point]
  setPointCalls = setPointCalls + 1
  self.__points[point] = { rel = rel, relPoint = (relPoint or point):upper(), x = x or 0, y = y or 0,
    order = previous and previous.order or setPointCalls }
  changed()
end
function Region:ClearAllPoints() self.__points = {}; changed() end
function Region:ClearPoint(point) self.__points[point] = nil; changed() end
function Region:SetAllPoints(rel)
  if type(rel) == "string" then rel = _G[rel] end
  rel = rel or self.__parent
  self.__points = {}
  self:SetPoint("TOPLEFT", rel, "TOPLEFT", 0, 0)
  self:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0)
end
function Region:GetNumPoints()
  local n = 0
  for _ in pairs(self.__points) do n = n + 1 end
  return n
end
function Region:GetPoint(index)
  local i = 0
  for name, p in pairs(self.__points) do
    i = i + 1
    if i == (index or 1) then return name, p.rel, p.relPoint, p.x, p.y end
  end
end

local layoutCache, layoutVersion = {}, -1
local resolving = {}

local function naturalWidth(region) return region.natural and region:natural("w") or nil end

local function rectOf(region)
  if region == nil then return nil end
  if layoutVersion ~= Wow.version then
    layoutCache, layoutVersion = {}, Wow.version
  end
  local cached = layoutCache[region]
  if cached ~= nil then return cached or nil end
  if region.__isRoot then
    local r = { l = 0, r = SCREEN_W, b = 0, t = SCREEN_H }
    layoutCache[region] = r
    return r
  end
  if resolving[region] then return nil end
  resolving[region] = true
  local scale = region:GetEffectiveScale()
  local l, r, cx, t, b, cy
  local names = {}
  for name in pairs(region.__points) do names[#names + 1] = name end
  table.sort(names, function(x, y) return region.__points[x].order < region.__points[y].order end)
  for _, name in ipairs(names) do
    local p = region.__points[name]
    local relRect = rectOf(p.rel)
    if relRect then
      local rp = POINTS[p.relPoint] or POINTS.CENTER
      local px = relRect.l + (relRect.r - relRect.l) * rp[1] + p.x * scale
      local py = relRect.b + (relRect.t - relRect.b) * rp[2] + p.y * scale
      local own = POINTS[name]
      if own[1] == 0 then l = l or px elseif own[1] == 1 then r = r or px else cx = cx or px end
      if own[2] == 0 then b = b or py elseif own[2] == 1 then t = t or py else cy = cy or py end
    end
  end
  local result
  if (l or r or cx) and (t or b or cy) then
    if not (l and r) then
      local w = (region.__w or naturalWidth(region) or 0) * scale
      if l then r = l + w elseif r then l = r - w else l, r = cx - w / 2, cx + w / 2 end
    end
    region.__layoutWidth = (r - l) / scale
    if not (t and b) then
      local h = (region.__h or (region.natural and region:natural("h")) or 0) * scale
      if t then b = t - h elseif b then t = b + h else t, b = cy + h / 2, cy - h / 2 end
    end
    result = { l = l, r = r, t = t, b = b }
  end
  resolving[region] = nil
  layoutCache[region] = result or false
  return result
end
Wow.rectOf = rectOf

function Region:GetWidth()
  local rect = rectOf(self)
  if rect then return (rect.r - rect.l) / self:GetEffectiveScale() end
  return self.__w or naturalWidth(self) or 0
end
function Region:GetHeight()
  local rect = rectOf(self)
  if rect then return (rect.t - rect.b) / self:GetEffectiveScale() end
  return self.__h or (self.natural and self:natural("h")) or 0
end
function Region:GetSize() return self:GetWidth(), self:GetHeight() end
local function edge(key)
  return function(self)
    local rect = rectOf(self)
    if not rect then return nil end
    return rect[key] / self:GetEffectiveScale()
  end
end
Region.GetLeft, Region.GetRight, Region.GetTop, Region.GetBottom = edge("l"), edge("r"), edge("t"), edge("b")
function Region:GetCenter()
  local rect = rectOf(self)
  if not rect then return nil end
  local s = self:GetEffectiveScale()
  return (rect.l + rect.r) / 2 / s, (rect.t + rect.b) / 2 / s
end
function Region:GetRect()
  local rect = rectOf(self)
  if not rect then return nil end
  local s = self:GetEffectiveScale()
  return rect.l / s, rect.b / s, (rect.r - rect.l) / s, (rect.t - rect.b) / s
end
function Region:GetScaledRect()
  local rect = rectOf(self)
  if not rect then return nil end
  return rect.l, rect.b, rect.r - rect.l, rect.t - rect.b
end
function Region:IsRectValid() return rectOf(self) ~= nil end
function Region:IsMouseOver() return false end
function Region:IsAnchoringRestricted() return false end
function Region:IsForbidden() return false end

for _, name in ipairs({ "SetClampedToScreen", "SetHitRectInsets", "RegisterForDrag", "SetResizeBounds",
  "SetRoundLayoutToNearestPixel", "EnableMouseWheel", "EnableKeyboard", "SetPropagateKeyboardInput", "SetMinResize",
  "SetMaxResize", "SetUserPlaced", "SetDontSavePosition", "SetIgnoreParentAlpha", "SetIgnoreParentScale",
  "SetMouseClickEnabled", "SetMouseMotionEnabled", "SetPassThroughButtons", "SetClampRectInsets",
  "EnableMouseMotion" }) do
  Region[name] = noop
end

-- WoW: a Texture has no SetTextColor, so Skin.color falls back to SetVertexColor for it.
local Texture = { __base = Region, __type = "Texture", SetTextColor = false }

function Texture:SetDrawLayer(layer, sublevel)
  self.__layer = layer or self.__layer
  self.__sublevel = sublevel or self.__sublevel
  changed()
end
function Texture:GetDrawLayer() return self.__layer, self.__sublevel end
function Texture:SetTexture(file, wrapH, wrapV, filter)
  self.__file, self.__color, self.__atlas, self.__gradient = file, nil, nil, nil
  self.__filter = filter
  self.__tiled = (wrapH == "REPEAT" or wrapV == "REPEAT") or nil
  changed()
  return true
end
function Texture:GetTexture() return self.__file end
function Texture:GetTextureFileID() return type(self.__file) == "number" and self.__file or nil end
function Texture:SetColorTexture(r, g, b, a)
  self.__color, self.__file, self.__atlas, self.__gradient = { r, g, b, a or 1 }, nil, nil, nil
  changed()
end
function Texture:SetAtlas(atlas, useSize)
  self.__atlas, self.__file, self.__color = atlas, nil, nil
  if useSize then self.__w, self.__h = self.__w or 32, self.__h or 32 end
  changed()
end
function Texture:GetAtlas() return self.__atlas end
function Texture:SetTexCoord(...)
  local n = select("#", ...)
  if n == 4 then
    self.__tc = { ... }
  elseif n == 8 then
    local ulx, uly, _, lly, urx = ...
    self.__tc = { ulx, urx, uly, lly }
  end
  changed()
end
function Texture:GetTexCoord()
  local tc = self.__tc or { 0, 1, 0, 1 }
  return tc[1], tc[3], tc[1], tc[4], tc[2], tc[3], tc[2], tc[4]
end
function Texture:SetVertexColor(r, g, b, a)
  self.__vc = { r or 1, g or 1, b or 1 }
  if a then self.__vcAlpha = a end
  changed()
end
function Texture:GetVertexColor() local vc = self.__vc or { 1, 1, 1 } return vc[1], vc[2], vc[3], self.__vcAlpha or 1 end
function Texture:SetDesaturated(on) self.__desaturated = on and true or nil; changed() end
function Texture:IsDesaturated() return self.__desaturated end
function Texture:SetBlendMode(mode) self.__blend = mode; changed() end
function Texture:SetRotation(angle) self.__rotation = angle; changed() end
function Texture:GetRotation() return self.__rotation or 0 end
function Texture:SetGradient(orientation, from, to)
  local function rgba(c) return { c.r, c.g, c.b, c.a or 1 } end
  self.__gradient = { orientation = orientation, from = rgba(from), to = rgba(to) }
  changed()
end
function Texture:AddMaskTexture(mask) self.__mask = mask; changed() end
function Texture:RemoveMaskTexture() self.__mask = nil; changed() end
function Texture:SetMask(file) self.__mask = file and { __file = file, __isMask = true } or nil; changed() end
function Texture:SetSnapToPixelGrid() end
function Texture:SetTexelSnappingBias() end
function Texture:SetHorizTile() end
function Texture:SetVertTile() end

local FontString = { __base = Region, __type = "FontString" }

local function fontOf(fs)
  local object = fs.__fontObject
  local path, size, flags = fs.__fontPath, fs.__fontSize, fs.__fontFlags
  if not path and object then path, size, flags = object.path, object.size, object.flags end
  return path, size or 12, flags or ""
end

local function textColorOf(fs)
  if fs.__textColor then return fs.__textColor end
  if fs.__fontObject and fs.__fontObject.__textColor then return fs.__fontObject.__textColor end
  return { 1, 0.82, 0, 1 }
end

local function shadowOf(fs)
  if fs.__shadow then return fs.__shadow end
  if fs.__fontObject and fs.__fontObject.__shadow then return fs.__fontObject.__shadow end
  return nil
end

local function parseRuns(text, baseColor)
  local runs = {}
  local lines = { runs }
  local color = baseColor
  local stack = {}
  local i, n = 1, #text
  local buffer = {}
  local function flush()
    if #buffer > 0 then
      runs[#runs + 1] = { text = table.concat(buffer), color = color }
      buffer = {}
    end
  end
  while i <= n do
    local ch = text:sub(i, i)
    if ch == "\n" then
      flush()
      runs = {}
      lines[#lines + 1] = runs
      i = i + 1
    elseif ch == "|" and i < n then
      local nxt = text:sub(i + 1, i + 1)
      if nxt == "|" then
        buffer[#buffer + 1] = "|"
        i = i + 2
      elseif nxt == "n" then
        flush()
        runs = {}
        lines[#lines + 1] = runs
        i = i + 2
      elseif nxt == "c" then
        local hex = text:sub(i + 2, i + 9)
        flush()
        stack[#stack + 1] = color
        if hex:match("^%x%x%x%x%x%x%x%x$") then
          color = { tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255,
            tonumber(hex:sub(7, 8), 16) / 255, tonumber(hex:sub(1, 2), 16) / 255 }
          i = i + 10
        else
          i = i + 2
        end
      elseif nxt == "r" then
        flush()
        color = table.remove(stack) or baseColor
        i = i + 2
      elseif nxt == "T" then
        local stop = text:find("|t", i + 2, true)
        local spec = text:sub(i + 2, (stop or n + 1) - 1)
        flush()
        local parts = {}
        for part in (spec .. ":"):gmatch("([^:]*):") do parts[#parts + 1] = part end
        runs[#runs + 1] = {
          icon = parts[1], h = tonumber(parts[2]) or 0, w = tonumber(parts[3]),
          ox = tonumber(parts[4]) or 0, oy = tonumber(parts[5]) or 0,
          tw = tonumber(parts[6]), th = tonumber(parts[7]),
          tc = parts[8] and { tonumber(parts[8]), tonumber(parts[9]), tonumber(parts[10]), tonumber(parts[11]) },
        }
        i = (stop or n) + 2
      elseif nxt == "A" then
        local stop = text:find("|a", i + 2, true)
        local spec = text:sub(i + 2, (stop or n + 1) - 1)
        flush()
        local parts = {}
        for part in (spec .. ":"):gmatch("([^:]*):") do parts[#parts + 1] = part end
        runs[#runs + 1] = { atlas = parts[1], h = tonumber(parts[2]) or 0, w = tonumber(parts[3]) }
        i = (stop or n) + 2
      elseif nxt == "H" then
        local stop = text:find("|h", i + 2, true)
        i = (stop or n) + 2
      elseif nxt == "h" then
        i = i + 2
      else
        buffer[#buffer + 1] = ch
        i = i + 1
      end
    else
      buffer[#buffer + 1] = ch
      i = i + 1
    end
  end
  flush()
  return lines
end
Wow.parseRuns = parseRuns

local function runWidth(run, path, size)
  if run.text then return Fonts.width(path, size, run.text) end
  local h = run.h
  if h == 0 then h = size end
  local w = run.w
  if not w or w == 0 then w = h end
  return w
end

local function lineWidth(runs, path, size)
  local w = 0
  for _, run in ipairs(runs) do w = w + runWidth(run, path, size) end
  return w
end

local function splitWords(runs)
  local tokens = {}
  for _, run in ipairs(runs) do
    if run.text then
      for space, word in run.text:gmatch("(%s*)(%S*)") do
        if space ~= "" then tokens[#tokens + 1] = { text = space, color = run.color, space = true } end
        if word ~= "" then tokens[#tokens + 1] = { text = word, color = run.color } end
      end
    else
      tokens[#tokens + 1] = run
    end
  end
  return tokens
end

local function merge(runs)
  local out = {}
  for _, run in ipairs(runs) do
    local last = out[#out]
    if last and last.text and run.text and last.color == run.color then
      last.text = last.text .. run.text
    else
      local copy = {}
      for k, v in pairs(run) do copy[k] = v end
      out[#out + 1] = copy
    end
  end
  return out
end

local function trimEnd(runs)
  while #runs > 0 and runs[#runs].space do table.remove(runs) end
  return runs
end

local function wrapLine(runs, width, path, size)
  if not width or lineWidth(runs, path, size) <= width + 0.5 then return { runs } end
  local lines, current, used = {}, {}, 0
  for _, token in ipairs(splitWords(runs)) do
    local w = runWidth(token, path, size)
    if token.space then
      if #current > 0 then
        current[#current + 1] = token
        used = used + w
      end
    elseif used + w <= width + 0.5 or #current == 0 then
      current[#current + 1] = token
      used = used + w
    else
      lines[#lines + 1] = merge(trimEnd(current))
      current, used = { token }, w
    end
  end
  if #current > 0 then lines[#lines + 1] = merge(trimEnd(current)) end
  return lines
end

local ELLIPSIS = "..."

local function truncate(runs, width, path, size)
  if lineWidth(runs, path, size) <= width + 0.5 then return runs end
  local room = width - Fonts.width(path, size, ELLIPSIS)
  local out, used = {}, 0
  for _, run in ipairs(runs) do
    local w = runWidth(run, path, size)
    if used + w <= room then
      out[#out + 1] = run
      used = used + w
    else
      if run.text then
        local chars = {}
        for ch in run.text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
        local kept = ""
        for _, ch in ipairs(chars) do
          local nextKept = kept .. ch
          if used + Fonts.width(path, size, nextKept) > room then break end
          kept = nextKept
        end
        kept = kept:gsub("%s+$", "")
        out[#out + 1] = { text = kept .. ELLIPSIS, color = run.color }
      else
        out[#out + 1] = { text = ELLIPSIS, color = (out[#out] or {}).color }
      end
      return out
    end
  end
  return out
end

function FontString:layoutLines(width)
  local path, size = fontOf(self)
  local text = self.__text or ""
  local key = table.concat({ text, tostring(width), tostring(path), size, tostring(self.__wrap),
    tostring(self.__maxLines), tostring(self.__nonSpaceWrap) }, "\0")
  if self.__linesKey == key then return self.__lines end
  local paragraphs = parseRuns(text, nil)
  local lines = {}
  for _, runs in ipairs(paragraphs) do
    if self.__wrap == false or not width then
      local line = runs
      if width and self.__wrap == false then line = truncate(runs, width, path, size) end
      lines[#lines + 1] = line
    else
      for _, line in ipairs(wrapLine(runs, width, path, size)) do lines[#lines + 1] = line end
    end
  end
  if self.__maxLines and self.__maxLines > 0 and #lines > self.__maxLines then
    local kept = {}
    for i = 1, self.__maxLines do kept[i] = lines[i] end
    local last = {}
    for _, run in ipairs(kept[#kept]) do last[#last + 1] = run end
    last[#last + 1] = { text = " " .. ELLIPSIS }
    kept[#kept] = width and truncate(last, width, path, size) or last
    lines = kept
  end
  self.__lines, self.__linesKey = lines, key
  return lines
end

local function lineHeight(size) return size end

function FontString:constrainedWidth()
  if self.__w and self.__w > 0 then return self.__w end
  local p = self.__points
  local left = p.TOPLEFT or p.LEFT or p.BOTTOMLEFT
  local right = p.TOPRIGHT or p.RIGHT or p.BOTTOMRIGHT
  if left and right then
    local rect = rectOf(self)
    if rect then return (rect.r - rect.l) / self:GetEffectiveScale() end
  end
  return nil
end

function FontString:unboundedWidth()
  local path, size = fontOf(self)
  local widest = 0
  for _, runs in ipairs(parseRuns(self.__text or "", nil)) do
    widest = math.max(widest, lineWidth(runs, path, size))
  end
  return widest
end

function FontString:natural(axis)
  if axis == "w" then return self:unboundedWidth() end
  local _, size = fontOf(self)
  local lines = self:layoutLines(self:constrainedWidth())
  local n = math.max(1, #lines)
  if (self.__text or "") == "" then n = 1 end
  return n * lineHeight(size) + (n - 1) * (self.__spacing or 0)
end

function FontString:SetText(text)
  if text ~= nil then text = tostring(text) end
  if self.__text == text then return end
  self.__text = text
  changed()
end
function FontString:SetFormattedText(fmt, ...) self:SetText(fmt:format(...)) end
function FontString:GetText() return self.__text end
function FontString:SetFontObject(object)
  if type(object) == "string" then object = _G[object] end
  self.__fontObject = object
  self.__fontPath, self.__fontSize, self.__fontFlags = nil, nil, nil
  changed()
end
function FontString:GetFontObject() return self.__fontObject end
function FontString:SetFont(path, size, flags)
  self.__fontPath, self.__fontSize, self.__fontFlags = path, size, flags
  changed()
  return true
end
function FontString:GetFont() return fontOf(self) end
function FontString:SetTextColor(r, g, b, a) self.__textColor = { r, g, b, a or 1 }; changed() end
function FontString:GetTextColor() local c = textColorOf(self) return c[1], c[2], c[3], c[4] end
function FontString:SetShadowColor(r, g, b, a)
  self.__shadow = self.__shadow or { offset = { 1, -1 } }
  self.__shadow.color = { r, g, b, a or 1 }
  changed()
end
function FontString:SetShadowOffset(x, y)
  self.__shadow = self.__shadow or { color = { 0, 0, 0, 1 } }
  self.__shadow.offset = { x, y }
  changed()
end
function FontString:SetJustifyH(j) self.__justifyH = j; changed() end
function FontString:GetJustifyH() return self.__justifyH or "CENTER" end
function FontString:SetJustifyV(j) self.__justifyV = j; changed() end
function FontString:GetJustifyV() return self.__justifyV or "MIDDLE" end
function FontString:SetWordWrap(on) self.__wrap = on and true or false; changed() end
function FontString:CanWordWrap() return self.__wrap ~= false end
function FontString:SetNonSpaceWrap(on) self.__nonSpaceWrap = on; changed() end
function FontString:SetMaxLines(n) self.__maxLines = n; changed() end
function FontString:GetMaxLines() return self.__maxLines or 0 end
function FontString:SetSpacing(s) self.__spacing = s; changed() end
function FontString:GetSpacing() return self.__spacing or 0 end
function FontString:SetIndentedWordWrap() end
function FontString:SetDrawLayer(layer, sublevel)
  self.__layer = layer or self.__layer
  self.__sublevel = sublevel or self.__sublevel
  changed()
end
function FontString:GetStringWidth()
  local width = self:constrainedWidth()
  local path, size = fontOf(self)
  if not width then return self:unboundedWidth() end
  local widest = 0
  for _, line in ipairs(self:layoutLines(width)) do widest = math.max(widest, lineWidth(line, path, size)) end
  return widest
end
function FontString:GetUnboundedStringWidth() return self:unboundedWidth() end
function FontString:GetStringHeight()
  local _, size = fontOf(self)
  local n = #self:layoutLines(self:constrainedWidth())
  if n == 0 then return 0 end
  return n * lineHeight(size) + (n - 1) * (self.__spacing or 0)
end
function FontString:GetNumLines() return #self:layoutLines(self:constrainedWidth()) end
function FontString:IsTruncated()
  local width = self:constrainedWidth()
  return width ~= nil and self:unboundedWidth() > width + 0.5 and self.__wrap == false
end
function FontString:SetTextScale() end
function FontString:SetAlphaGradient() end

local Frame = { __base = Region, __type = "Frame" }

function Frame:SetFrameLevel(level) self.__level = level; changed() end
function Frame:GetFrameLevel()
  if self.__level then return self.__level end
  return self.__parent and self.__parent.GetFrameLevel and self.__parent:GetFrameLevel() + 1 or 0
end
function Frame:SetFrameStrata(strata) self.__strata = strata; changed() end
function Frame:GetFrameStrata()
  if self.__strata then return self.__strata end
  return self.__parent and self.__parent.GetFrameStrata and self.__parent:GetFrameStrata() or "MEDIUM"
end
function Frame:SetToplevel() end
function Frame:Raise() end
function Frame:Lower() end
function Frame:SetID(id) self.__id = id end
function Frame:GetID() return self.__id or 0 end

function Frame:CreateTexture(name, layer, _, sublevel)
  local t = new(Texture, { __parent = self, __layer = layer or "ARTWORK", __sublevel = sublevel or 0, __name = name,
    __objectType = "Texture" })
  self.__regions[#self.__regions + 1] = t
  if name then _G[name] = t end
  return t
end
function Frame:CreateMaskTexture(name, layer)
  local t = self:CreateTexture(name, layer)
  t.__objectType = "MaskTexture"
  t.__isMask = true
  return t
end
function Frame:CreateLine(name, layer)
  local t = self:CreateTexture(name, layer)
  t.__objectType = "Line"
  return t
end
function Frame:CreateFontString(name, layer, template)
  local fs = new(FontString, { __parent = self, __layer = layer or "ARTWORK", __sublevel = 0, __name = name,
    __objectType = "FontString" })
  if template then fs:SetFontObject(template) end
  self.__regions[#self.__regions + 1] = fs
  if name then _G[name] = fs end
  return fs
end
function Frame:GetRegions() return unpack(self.__regions) end
function Frame:GetChildren() return unpack(self.__children or {}) end
function Frame:GetNumChildren() return #(self.__children or {}) end

function Frame:SetScript(event, fn)
  self.__scripts[event] = fn
  self.__hooks[event] = nil
end
function Frame:GetScript(event) return self.__scripts[event] end
function Frame:HookScript(event, fn)
  local hooks = self.__hooks[event] or {}
  hooks[#hooks + 1] = fn
  self.__hooks[event] = hooks
end
function Frame:HasScript() return true end
function Frame:RegisterEvent(event) self.__events[event] = true end
function Frame:RegisterUnitEvent(event) self.__events[event] = true end
function Frame:UnregisterEvent(event) self.__events[event] = nil end
function Frame:UnregisterAllEvents() self.__events = {} end
function Frame:IsEventRegistered(event) return self.__events[event] == true end
function Frame:SetClipsChildren(on) self.__clips = on and true or nil; changed() end
function Frame:DoesClipChildren() return self.__clips end
function Frame:IsMouseEnabled() return self.__mouse end
function Frame:EnableMouse(on) self.__mouse = on end
function Frame:IsMovable() return self.__movable end
function Frame:SetMovable(on) self.__movable = on end
function Frame:IsResizable() return self.__resizable end
function Frame:SetResizable(on) self.__resizable = on end
function Frame:IsUserPlaced() return false end
function Frame:StartMoving() end
function Frame:StopMovingOrSizing() end
function Frame:StartSizing() end
function Frame:IsDragging() return false end
function Frame:IsMouseMotionFocus() return false end
function Frame:SetFixedFrameStrata() end
function Frame:SetFixedFrameLevel() end

function Frame:CreateAnimationGroup()
  local group = { animations = {}, playing = false, __scripts = {} }
  function group:CreateAnimation(kind)
    local anim = { kind = kind }
    setmetatable(anim, { __index = function(_, key)
      if key == "GetDuration" then return function(a) return a.duration or 0 end end
      if key == "SetDuration" then return function(a, d) a.duration = d end end
      if key == "GetTarget" then return function(a) return a.target end end
      if key == "SetTarget" then return function(a, t) a.target = t end end
      return noop
    end })
    self.animations[#self.animations + 1] = anim
    return anim
  end
  function group:Play() self.playing = true end
  function group:Stop() self.playing = false end
  function group:Finish() self.playing = false end
  function group:Restart() self.playing = true end
  function group:Pause() self.playing = false end
  function group:IsPlaying() return self.playing end
  function group:SetScript(event, fn) self.__scripts[event] = fn end
  function group:GetScript(event) return self.__scripts[event] end
  function group:HookScript() end
  function group:SetLooping() end
  function group:SetToFinalAlpha() end
  function group:GetAnimations() return unpack(self.animations) end
  return group
end

Texture.CreateAnimationGroup = Frame.CreateAnimationGroup

function Frame:GetPropagateKeyboardInput() return false end
function Frame:SetHyperlinksEnabled() end

local function runScript(frame, event, ...)
  local fn = frame.__scripts and frame.__scripts[event]
  if fn then fn(frame, ...) end
  for _, hook in ipairs(frame.__hooks and frame.__hooks[event] or {}) do hook(frame, ...) end
end
Wow.runScript = runScript

function Wow.fireShow(frame, event)
  local function walk(f)
    if event == "OnShow" and not f:IsVisible() then return end
    runScript(f, event)
    for _, child in ipairs(f.__children or {}) do
      if child.__shown then walk(child) end
    end
  end
  walk(frame)
end

local Button = { __base = Frame, __type = "Button" }

local function buttonTexture(self, key, value, layer)
  if value == nil then
    if self[key] then self[key]:Hide() end
    return
  end
  local tex = value
  if type(value) ~= "table" then
    tex = self[key] or self:CreateTexture(nil, layer)
    tex:SetTexture(value)
  else
    tex:SetParent(self)
    tex.__layer = layer
  end
  tex:SetAllPoints(self)
  self[key] = tex
  if key == "highlight" then tex.__isHighlight = true end
  if key == "pushed" then tex.__isPushed = true end
end

function Button:SetNormalTexture(v) buttonTexture(self, "normal", v, "ARTWORK") end
function Button:SetPushedTexture(v) buttonTexture(self, "pushed", v, "ARTWORK") end
function Button:SetHighlightTexture(v) buttonTexture(self, "highlight", v, "HIGHLIGHT") end
function Button:SetDisabledTexture(v) buttonTexture(self, "disabled", v, "ARTWORK") end
function Button:SetCheckedTexture(v) buttonTexture(self, "checkedTexture", v, "OVERLAY") end
function Button:GetNormalTexture() return self.__normal end
function Button:GetPushedTexture() return self.__pushed end
function Button:GetHighlightTexture() return self.__highlight end
function Button:GetDisabledTexture() return self.__disabled end
function Button:GetFontString()
  if not self.__fontString then
    self.__fontString = self:CreateFontString(nil, "OVERLAY")
    self.__fontString:SetPoint("CENTER")
    if self.__normalFont then self.__fontString:SetFontObject(self.__normalFont) end
  end
  return self.__fontString
end
function Button:SetFontString(fs) self.__fontString = fs end
function Button:SetText(text) self:GetFontString():SetText(text) end
function Button:SetFormattedText(fmt, ...) self:SetText(fmt:format(...)) end
function Button:GetText() return self.__fontString and self.__fontString:GetText() end
function Button:SetNormalFontObject(object)
  self.__normalFont = object
  if self.__fontString then self.__fontString:SetFontObject(object) end
end
function Button:SetHighlightFontObject() end
function Button:SetDisabledFontObject() end
function Button:GetTextWidth() return self.__fontString and self.__fontString:GetStringWidth() or 0 end
function Button:GetTextHeight() return self.__fontString and self.__fontString:GetStringHeight() or 0 end
function Button:Enable() self.__disabledState = nil end
function Button:Disable() self.__disabledState = true end
function Button:SetEnabled(on) self.__disabledState = not on or nil end
function Button:IsEnabled() return not self.__disabledState end
function Button:Click(button) runScript(self, "OnClick", button or "LeftButton", false) end
function Button:RegisterForClicks() end
function Button:RegisterForDrag() end
function Button:SetButtonState() end
function Button:SetPushedTextOffset() end
function Button:GetButtonState() return "NORMAL" end
function Button:LockHighlight() end
function Button:UnlockHighlight() end
function Button:SetMotionScriptsWhileDisabled() end

local CheckButton = { __base = Button, __type = "CheckButton" }
function CheckButton:SetChecked(on)
  self.__checked = on and true or false
  if self.__checkedTexture then self.__checkedTexture:SetShown(self.__checked) end
  changed()
end
function CheckButton:GetChecked() return self.__checked end
function CheckButton:SetCheckedTexture(v)
  buttonTexture(self, "checkedTexture", v, "OVERLAY")
  if self.__checkedTexture then self.__checkedTexture:SetShown(self.__checked == true) end
end

local EditBox = { __base = Frame, __type = "EditBox" }
function EditBox:ensureText()
  if not self.__fontString then
    self.__fontString = self:CreateFontString(nil, "OVERLAY")
    self.__fontString:SetPoint("LEFT", 0, 0)
    self.__fontString:SetPoint("RIGHT", 0, 0)
    self.__fontString:SetJustifyH("LEFT")
    self.__fontString:SetWordWrap(false)
  end
  return self.__fontString
end
function EditBox:SetText(text) self.__value = text or ""; self:ensureText():SetText(self.__value) end
function EditBox:GetText() return self.__value or "" end
function EditBox:SetFontObject(object) self:ensureText():SetFontObject(object) end
function EditBox:SetFont(...) self:ensureText():SetFont(...) end
function EditBox:SetTextColor(...) self:ensureText():SetTextColor(...) end
function EditBox:SetJustifyH(j) self:ensureText():SetJustifyH(j) end
function EditBox:SetTextInsets(l, r)
  local fs = self:ensureText()
  fs:ClearAllPoints()
  fs:SetPoint("LEFT", l or 0, 0)
  fs:SetPoint("RIGHT", -(r or 0), 0)
end
function EditBox:HasFocus() return false end
for _, name in ipairs({ "ClearFocus", "SetFocus", "HighlightText", "SetAutoFocus", "SetHighlightColor", "SetMultiLine",
  "SetMaxLetters", "SetMaxBytes", "SetCursorPosition", "SetNumeric", "SetBlinkSpeed", "Insert", "SetCountInvisibleLetters",
  "SetHistoryLines", "AddHistoryLine", "SetSpacing" }) do
  EditBox[name] = noop
end
function EditBox:GetNumLetters() return #(self.__value or "") end
function EditBox:GetCursorPosition() return 0 end

local ScrollFrame = { __base = Frame, __type = "ScrollFrame" }
function ScrollFrame:SetScrollChild(child)
  self.__scrollChild = child
  child:SetParent(self)
  child:ClearAllPoints()
  child:SetPoint("TOPLEFT", self, "TOPLEFT", -(self.__hScroll or 0), self.__vScroll or 0)
  self.__clips = true
  changed()
end
function ScrollFrame:GetScrollChild() return self.__scrollChild end
local function placeChild(self)
  if self.__scrollChild then
    self.__scrollChild:ClearAllPoints()
    self.__scrollChild:SetPoint("TOPLEFT", self, "TOPLEFT", -(self.__hScroll or 0), self.__vScroll or 0)
  end
end
function ScrollFrame:SetVerticalScroll(v) self.__vScroll = v; placeChild(self); runScript(self, "OnVerticalScroll", v) end
function ScrollFrame:GetVerticalScroll() return self.__vScroll or 0 end
function ScrollFrame:SetHorizontalScroll(v) self.__hScroll = v; placeChild(self) end
function ScrollFrame:GetHorizontalScroll() return self.__hScroll or 0 end
function ScrollFrame:GetVerticalScrollRange()
  if not self.__scrollChild then return 0 end
  return math.max(0, self.__scrollChild:GetHeight() - self:GetHeight())
end
function ScrollFrame:GetHorizontalScrollRange()
  if not self.__scrollChild then return 0 end
  return math.max(0, self.__scrollChild:GetWidth() - self:GetWidth())
end
function ScrollFrame:UpdateScrollChildRect() end

local Slider = { __base = Frame, __type = "Slider" }
function Slider:SetMinMaxValues(lo, hi) self.__min, self.__max = lo, hi; changed() end
function Slider:GetMinMaxValues() return self.__min or 0, self.__max or 1 end
function Slider:SetValue(v)
  self.__value = v
  changed()
  runScript(self, "OnValueChanged", v, false)
end
function Slider:GetValue() return self.__value or 0 end
function Slider:SetValueStep(s) self.__step = s end
function Slider:GetValueStep() return self.__step or 1 end
function Slider:SetThumbTexture(v)
  local tex = v
  if type(v) ~= "table" then
    tex = self.__thumb or self:CreateTexture(nil, "OVERLAY")
    tex:SetTexture(v)
  end
  self.__thumb = tex
end
function Slider:GetThumbTexture() return self.__thumb end
function Slider:SetOrientation(o) self.__orientation = o end
function Slider:Enable() end
function Slider:Disable() end
function Slider:SetEnabled() end
function Slider:IsEnabled() return true end

local StatusBar = { __base = Frame, __type = "StatusBar" }
function StatusBar:ensureBar()
  if not self.__bar then
    self.__bar = self:CreateTexture(nil, "ARTWORK")
    self.__bar.__statusBarOf = self
  end
  return self.__bar
end
function StatusBar:SetStatusBarTexture(v)
  local bar = self:ensureBar()
  if type(v) == "table" then
    self.__bar = v
    v.__statusBarOf = self
  else
    bar:SetTexture(v)
  end
end
function StatusBar:GetStatusBarTexture() return self:ensureBar() end
function StatusBar:SetStatusBarColor(r, g, b, a) self:ensureBar():SetVertexColor(r, g, b, a) end
function StatusBar:SetMinMaxValues(lo, hi) self.__min, self.__max = lo, hi; changed() end
function StatusBar:GetMinMaxValues() return self.__min or 0, self.__max or 1 end
function StatusBar:SetValue(v) self.__value = v; changed() end
function StatusBar:GetValue() return self.__value or 0 end
function StatusBar:SetOrientation() end
function StatusBar:SetReverseFill() end

local MessageFrame = { __base = Frame, __type = "ScrollingMessageFrame" }
function MessageFrame:AddMessage(text) self.__messages = self.__messages or {}; self.__messages[#self.__messages + 1] = text end
function MessageFrame:Clear() self.__messages = {} end
function MessageFrame:GetNumMessages() return #(self.__messages or {}) end
for _, name in ipairs({ "SetFading", "SetFontObject", "SetJustifyH", "SetMaxLines", "SetInsertMode", "ScrollToBottom",
  "SetTimeVisible", "SetIndentedWordWrap" }) do
  MessageFrame[name] = noop
end

local CLASSES = {
  Frame = Frame, Button = Button, CheckButton = CheckButton, EditBox = EditBox, ScrollFrame = ScrollFrame,
  Slider = Slider, StatusBar = StatusBar, ScrollingMessageFrame = MessageFrame, GameTooltip = Frame,
  Cooldown = Frame, Model = Frame, PlayerModel = Frame,
}

function Wow.CreateFrame(kind, name, parent, template)
  local class = CLASSES[kind]
  if not class then
    Wow.missing["CreateFrame:" .. tostring(kind)] = true
    class = Frame
  end
  if type(parent) == "string" then parent = _G[parent] end
  local frame = new(class, {
    __objectType = kind, __isFrame = true, __name = name, __regions = {}, __children = {}, __scripts = {}, __hooks = {},
    __events = {}, __template = template,
  })
  if parent == nil and Wow.UIParent and kind ~= "GameTooltip" then parent = nil end
  if parent then frame:SetParent(parent) end
  Wow.frames[#Wow.frames + 1] = frame
  if name then _G[name] = frame end
  return frame
end

local FontObject = {}
FontObject.__index = FontObject
function FontObject:SetFont(path, size, flags) self.path, self.size, self.flags = path, size, flags; changed() end
function FontObject:GetFont() return self.path, self.size, self.flags end
function FontObject:SetTextColor(r, g, b, a) self.__textColor = { r, g, b, a or 1 } end
function FontObject:GetTextColor() local c = self.__textColor or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function FontObject:SetShadowColor(r, g, b, a)
  self.__shadow = self.__shadow or { offset = { 1, -1 } }
  self.__shadow.color = { r, g, b, a or 1 }
end
function FontObject:SetShadowOffset(x, y)
  self.__shadow = self.__shadow or { color = { 0, 0, 0, 1 } }
  self.__shadow.offset = { x, y }
end
function FontObject:SetJustifyH() end
function FontObject:SetJustifyV() end
function FontObject:SetSpacing() end
function FontObject:CopyFontObject(other)
  if type(other) == "string" then other = _G[other] end
  self.path, self.size, self.flags, self.__textColor = other.path, other.size, other.flags, other.__textColor
end
function FontObject:GetName() return self.__name end

function Wow.CreateFont(name)
  local object = setmetatable({ __name = name, path = "Fonts\\FRIZQT__.TTF", size = 12, flags = "" }, FontObject)
  if name then _G[name] = object end
  return object
end

function Wow.schedule(delay, fn, interval)
  local timer = { due = Wow.now + math.max(0, delay or 0), fn = fn, interval = interval, seq = #Wow.timers + 1 }
  function timer.Cancel() timer.cancelled = true end
  function timer.IsCancelled() return timer.cancelled == true end
  Wow.timers[#Wow.timers + 1] = timer
  return timer
end

function Wow.fire(event, ...)
  for _, frame in ipairs(Wow.frames) do
    if frame.__events[event] then runScript(frame, "OnEvent", event, ...) end
  end
end

local function runTimers(stop)
  while true do
    local nextTimer
    for _, timer in ipairs(Wow.timers) do
      if not timer.cancelled and timer.due <= stop
        and (nextTimer == nil or timer.due < nextTimer.due or (timer.due == nextTimer.due and timer.seq < nextTimer.seq)) then
        nextTimer = timer
      end
    end
    if not nextTimer then return end
    local dt = math.max(0, nextTimer.due - Wow.now)
    Wow.now = nextTimer.due
    Wow.serverTime = Wow.serverTime + dt
    if nextTimer.interval then
      nextTimer.due = nextTimer.due + nextTimer.interval
    else
      nextTimer.cancelled = true
    end
    nextTimer.fn(nextTimer)
  end
end

local FRAME_STEP = 1 / 30

function Wow.advance(seconds)
  local stop = Wow.now + seconds
  while Wow.now < stop - 1e-9 do
    local step = math.min(FRAME_STEP, stop - Wow.now)
    local target = Wow.now + step
    runTimers(target)
    local dt = target - Wow.now
    Wow.serverTime = Wow.serverTime + dt
    Wow.now = target
    for _, frame in ipairs(Wow.frames) do
      if frame.__scripts.OnUpdate and frame:IsVisible() then runScript(frame, "OnUpdate", step) end
    end
    Wow.sizeChanges()
  end
  local live = {}
  for _, timer in ipairs(Wow.timers) do
    if not timer.cancelled then live[#live + 1] = timer end
  end
  Wow.timers = live
end

function Wow.sizeChanges()
  for _ = 1, 5 do
    local any = false
    for _, frame in ipairs(Wow.frames) do
      if frame.__scripts.OnSizeChanged or (frame.__hooks.OnSizeChanged and #frame.__hooks.OnSizeChanged > 0) then
        local rect = rectOf(frame)
        if rect then
          local w, h = frame:GetWidth(), frame:GetHeight()
          if not frame.__lastSize or math.abs(frame.__lastSize[1] - w) > 0.01 or math.abs(frame.__lastSize[2] - h) > 0.01 then
            frame.__lastSize = { w, h }
            runScript(frame, "OnSizeChanged", w, h)
            any = true
          end
        end
      end
    end
    if not any then return end
  end
end

local function strataOf(region)
  local frame = region.__isFrame and region or region.__parent
  return STRATA[frame:GetFrameStrata()] or 3, frame:GetFrameLevel()
end

local function clipOf(region)
  local clip
  local frame = region.__parent
  while frame do
    if frame.__clips then
      local rect = rectOf(frame)
      if rect then
        if clip then
          clip = { l = math.max(clip.l, rect.l), r = math.min(clip.r, rect.r),
            t = math.min(clip.t, rect.t), b = math.max(clip.b, rect.b) }
        else
          clip = { l = rect.l, r = rect.r, t = rect.t, b = rect.b }
        end
      end
    end
    frame = frame.__parent
  end
  return clip
end

local function box(rect)
  return { x = rect.l, y = SCREEN_H - rect.t, w = rect.r - rect.l, h = rect.t - rect.b }
end

local function colorOf(c) return c and { c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1 } end

local function textOp(fs, rect)
  local path, size, flags = fontOf(fs)
  local width = fs:constrainedWidth()
  local lines = fs:layoutLines(width)
  local base = textColorOf(fs)
  local outLines = {}
  for i, runs in ipairs(lines) do
    local outRuns = {}
    for _, run in ipairs(runs) do
      local copy = {}
      for k, v in pairs(run) do copy[k] = v end
      if run.text then copy.color = colorOf(run.color or base) end
      copy.width = runWidth(run, path, size)
      outRuns[#outRuns + 1] = copy
    end
    outLines[i] = outRuns
  end
  local shadow = shadowOf(fs)
  return {
    kind = "text", font = Fonts.family(path), size = size, flags = flags, lines = outLines,
    lineHeight = lineHeight(size), spacing = fs.__spacing or 0,
    justifyH = fs.__justifyH or "CENTER", justifyV = fs.__justifyV or "MIDDLE",
    shadow = shadow and { color = colorOf(shadow.color), offset = shadow.offset } or nil,
    box = box(rect),
  }
end

local function statusBarRect(tex, rect)
  local bar = tex.__statusBarOf
  if not bar or bar.__bar ~= tex then return rect end
  local lo, hi = bar:GetMinMaxValues()
  local p = hi > lo and math.max(0, math.min(1, ((bar.__value or 0) - lo) / (hi - lo))) or 0
  local parentRect = rectOf(bar)
  if not parentRect then return nil end
  return { l = parentRect.l, r = parentRect.l + (parentRect.r - parentRect.l) * p, t = parentRect.t, b = parentRect.b }
end

function Wow.drawList()
  local items = {}
  for _, region in ipairs(Wow.regions) do
    if not region.__isFrame and not region.__isMask and region.__layer ~= "HIGHLIGHT" and not region.__isHighlight
      and not region.__isPushed and region.__parent and region:IsVisible() then
      local rect = rectOf(region)
      if region.__statusBarOf then
        if not region.__points.TOPLEFT and not region.__points.LEFT and not region.__points.CENTER then
          rect = statusBarRect(region, rect or rectOf(region.__statusBarOf))
        end
      end
      local alpha = region:GetEffectiveAlpha()
      if rect and alpha > 0.001 and rect.r - rect.l > 0.01 and rect.t - rect.b > 0.01 then
        local strata, level = strataOf(region)
        local op
        if region.__objectType == "FontString" then
          if (region.__text or "") ~= "" then op = textOp(region, rect) end
        elseif region.__file or region.__color or region.__atlas or region.__gradient then
          op = {
            kind = "tex", file = region.__file, atlas = region.__atlas, color = region.__color, gradient = region.__gradient,
            tc = region.__tc, vc = region.__vc, desaturated = region.__desaturated, blend = region.__blend,
            rotation = region.__rotation, filter = region.__filter, tiled = region.__tiled, box = box(rect),
            mask = region.__mask and (region.__mask.__file) or nil,
          }
          if region.__mask and region.__mask.__isMask then op.mask = region.__mask.__file end
          if region.__vcAlpha then alpha = alpha * region.__vcAlpha end
        end
        if op then
          op.alpha = alpha
          local clip = clipOf(region)
          if clip then op.clip = box(clip) end
          op.sort = { strata, level, LAYERS[region.__layer] or 3, region.__sublevel or 0, region.__order }
          items[#items + 1] = op
        end
      end
    end
  end
  table.sort(items, function(a, b)
    for i = 1, 5 do
      if a.sort[i] ~= b.sort[i] then return a.sort[i] < b.sort[i] end
    end
    return false
  end)
  for _, item in ipairs(items) do item.sort = nil end
  return items
end

function Wow.boxOf(region)
  local rect = rectOf(region)
  return rect and box(rect)
end

return Wow
