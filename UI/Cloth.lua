local _, ns = ...

local Cloth = {}
ns.Cloth = Cloth

local Skin = ns.Skin
local Sheet = ns.CampSheet.cloth

local WEAVE = 8
local ACROSS = 3
local PATCH_ART = 28
local PATCH_STEP = 9
local PIECES_LATE = 0.22
local GAPS = { 0.165, 0.125, 0.141, 1 }
local LIGHTER, DARKER = 0.6, 0.5
local PULSE = 1.4
local STITCH = "Interface\\AddOns\\BFF\\Media\\Stitch"
local QUILT_CLOTH = "Interface\\AddOns\\BFF\\Media\\QuiltCloth"
local TASSEL = "Interface\\AddOns\\BFF\\Media\\Tassel"
local TILE_ART = 8
local STITCH_WIDE = 2
local OWN_COLOURS = { fire = true, epic = true }

Cloth.WEAVE = WEAVE
Cloth.moves = true
Cloth.PATCH_ART = PATCH_ART
Cloth.TASSEL_ART = TILE_ART
Cloth.TASSEL_LONG = 7

local function threadColor(thread)
  local r, g, b = Skin.classColor(thread.class)
  local color = { r, g, b }
  if thread.shade == 2 then return Skin.mix(color, { 1, 1, 1 }, LIGHTER) end
  if thread.shade == 3 then return Skin.mix(color, Skin.WINDOW, DARKER) end
  return color
end

function Cloth.colour(square, column)
  if OWN_COLOURS[square.group] or #square.cloth == 0 then return { 1, 1, 1 } end
  return threadColor(square.cloth[math.floor(column * #square.cloth / WEAVE) + 1])
end

function Cloth.texture(parent, layer, sublevel)
  local texture = parent:CreateTexture(nil, layer, nil, sublevel)
  -- WoW: the "NEAREST" filter keeps texels square; the default one blurs them.
  texture:SetTexture(Sheet.file, "CLAMP", "CLAMP", "NEAREST")
  return texture
end

function Cloth.cut(texture, name, from, columns, rows, fromFoot)
  local art = Sheet.art[name]
  local left, top = art[1] + (from or 0), art[2]
  rows = rows or art[4]
  if fromFoot then top = top + art[4] - rows end
  texture:SetTexCoord(left / Sheet.width, (left + (columns or art[3])) / Sheet.width,
    top / Sheet.height, (top + rows) / Sheet.height)
end

function Cloth.rowsWoven(share)
  return math.floor(WEAVE * math.max(0, math.min(1, share)) + 0.5)
end

local function pulse(texture)
  local group = texture:CreateAnimationGroup()
  local fade = group:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(0.35)
  fade:SetDuration(PULSE)
  fade:SetSmoothing("IN_OUT")
  group:SetLooping("BOUNCE")
  return group
end

function Cloth.glow(parent, layer, sublevel, alpha)
  local texture = parent:CreateTexture(nil, layer, nil, sublevel)
  texture:SetColorTexture(Skin.GOLD[1], Skin.GOLD[2], Skin.GOLD[3], alpha)
  texture:SetBlendMode("ADD")
  local group = pulse(texture)
  function texture:SetGlowing(on)
    self:SetShown(on)
    local pulses = on and Cloth.moves
    if pulses and not group:IsPlaying() then group:Play() elseif not pulses then group:Stop() end
  end
  return texture
end

local SIDES = {
  { point = "TOPLEFT", x = 1, y = -1, across = true },
  { point = "TOPRIGHT", x = -1, y = -1 },
  { point = "BOTTOMRIGHT", x = -1, y = 1, across = true },
  { point = "BOTTOMLEFT", x = 1, y = 1 },
}

function Cloth.stitches(parent, inset)
  local lines = {}
  for i, side in ipairs(SIDES) do
    lines[i] = parent:CreateTexture(nil, "ARTWORK", nil, 3)
    -- WoW: "REPEAT" tiles a texture whose coordinates go past 1.
    lines[i]:SetTexture(STITCH, "REPEAT", "REPEAT", "NEAREST")
    lines[i]:SetPoint(side.point, side.x * inset, side.y * inset)
  end
  function lines:Draw(width, height, share, color)
    local across, down = width - 2 * inset, height - 2 * inset
    local left = share * 2 * (across + down)
    for i, side in ipairs(SIDES) do
      local line, whole = self[i], side.across and across or down
      local long = math.max(0, math.min(whole, left))
      left = left - whole
      line:SetShown(long > 0)
      if long > 0 then
        local turns = long / TILE_ART
        if side.across then
          line:SetSize(long, STITCH_WIDE)
          line:SetTexCoord(0, turns, 0, 1)
        else
          line:SetSize(STITCH_WIDE, long)
          line:SetTexCoord(0, 0, turns, 0, 0, 1, turns, 1)
        end
        line:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
      end
    end
  end
  return lines
end

local function tiled(parent, file, layer, sublevel)
  local texture = parent:CreateTexture(nil, layer, nil, sublevel)
  -- WoW: "REPEAT" tiles a texture whose coordinates go past 1.
  texture:SetTexture(file, "REPEAT", "REPEAT", "NEAREST")
  return texture
end

local function layTiles(texture, columns, rows, unit, mirrored)
  local across = columns / TILE_ART
  texture:SetSize(columns * unit, rows * unit)
  texture:SetTexCoord(mirrored and across or 0, mirrored and 0 or across, 0, rows / TILE_ART)
end

function Cloth.blanket(parent)
  local blanket = CreateFrame("Frame", nil, parent)
  Skin.snapToPixels(blanket)
  blanket.cloth = tiled(blanket, QUILT_CLOTH, "BACKGROUND", 1)
  blanket.left = tiled(blanket, TASSEL, "BACKGROUND", 1)
  blanket.right = tiled(blanket, TASSEL, "BACKGROUND", 1)
  function blanket:Lay(columns, rows, unit)
    self:SetSize((columns + 2 * TILE_ART) * unit, rows * unit)
    layTiles(self.cloth, columns, rows, unit)
    self.cloth:SetPoint("TOPLEFT", TILE_ART * unit, 0)
    local tassels = math.floor(rows / TILE_ART) * TILE_ART
    local top = -math.floor((rows - tassels + 1) / 2) * unit
    layTiles(self.left, TILE_ART, tassels, unit, true)
    self.left:SetPoint("TOPLEFT", 0, top)
    layTiles(self.right, TILE_ART, tassels, unit)
    self.right:SetPoint("TOPRIGHT", 0, top)
  end
  return blanket
end

local function pieceOf(patch, n)
  local piece = patch.pieces[n] or Cloth.texture(patch, "ARTWORK", 1)
  patch.pieces[n] = piece
  piece:ClearAllPoints()
  piece:Show()
  return piece
end

local function drawBare(patch, i, x, y, unit, isWhole)
  local bare = patch.bare[i] or Cloth.texture(patch, "ARTWORK", 0)
  patch.bare[i] = bare
  bare:SetShown(not isWhole)
  if isWhole then return end
  Cloth.cut(bare, "linen")
  bare:SetPoint("TOPLEFT", x * unit, -y * unit)
  bare:SetSize(WEAVE * unit, WEAVE * unit)
end

local function drawPieces(patch, squares, unit, woven)
  local used = 0
  for i, square in ipairs(squares) do
    local x, y = 1 + (i - 1) % ACROSS * PATCH_STEP, 1 + math.floor((i - 1) / ACROSS) * PATCH_STEP
    local share = square.isDone and (woven and woven(i) or 1) or 0
    drawBare(patch, i, x, y, unit, share >= 1)
    local colours = not OWN_COLOURS[square.group] and math.max(1, #square.cloth) or 1
    for n = 1, share > 0 and colours or 0 do
      local from, to = math.ceil((n - 1) * WEAVE / colours), math.ceil(n * WEAVE / colours)
      local rows, fromFoot = Cloth.rowsWoven(share), (i + n) % 2 == 0
      if rows > 0 and to > from then
        used = used + 1
        local piece, color = pieceOf(patch, used), Cloth.colour(square, from)
        Cloth.cut(piece, square.group, from, to - from, rows, fromFoot)
        piece:SetVertexColor(color[1], color[2], color[3])
        piece:SetPoint("TOPLEFT", (x + from) * unit, -(y + (fromFoot and WEAVE - rows or 0)) * unit)
        piece:SetSize((to - from) * unit, rows * unit)
      end
    end
  end
  Skin.hideFrom(patch.pieces, used + 1)
end

function Cloth.piecesWoven(share)
  return function(i) return share * (1 + PIECES_LATE * ACROSS * ACROSS) - (i - 1) * PIECES_LATE end
end

function Cloth.patch(parent)
  local patch = CreateFrame("Frame", nil, parent)
  Skin.snapToPixels(patch)
  Skin.fill(patch, GAPS)
  patch.puff = Cloth.texture(patch, "ARTWORK", 2)
  patch.puff:SetAllPoints()
  Cloth.cut(patch.puff, "puff")
  patch.pieces, patch.bare = {}, {}
  patch.glow = Cloth.glow(patch, "ARTWORK", 3, 0.4)
  function patch:Draw(view, unit, woven)
    self:SetSize(PATCH_ART * unit, PATCH_ART * unit)
    drawPieces(self, view.squares, unit, woven)
    local middle = 1 + PATCH_STEP
    self.glow:SetPoint("TOPLEFT", middle * unit, -middle * unit)
    self.glow:SetSize(WEAVE * unit, WEAVE * unit)
    self.glow:SetGlowing(view.hasEpic and view.squares[ns.CrewCard.MIDDLE].isDone)
  end
  return patch
end
