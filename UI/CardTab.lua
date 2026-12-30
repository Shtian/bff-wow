local _, ns = ...

local CardTab = {}
ns.CardTab = CardTab

local Skin = ns.Skin
local Sheet = ns.CampSheet.cloth

local GOLD, TEXT, MUTED, DIM = Skin.GOLD, Skin.TEXT, Skin.MUTED, Skin.DIM

local INSET = 12
local HEADING = 30
local GAP = 5
local ACROSS = 3
local MIDDLE = ns.CrewCard.MIDDLE
local WEAVE = 8
local WIDE = {
  height = 70, pad = 8, unit = 3, icon = 33, cloth = 8.5, words = "text", lines = 2,
}
local NARROW = {
  height = 78, pad = 6, unit = 2, icon = 22, cloth = 7, words = "small", lines = 3,
}
local NARROW_BELOW = 130
local FOOT = 26
local STAKE = 20
local PATCH_ART = 28
local PATCH_SIZE = 50
local PATCH_STEP = 9
local OPEN_GREY, OPEN_SHADE = 0.55, 0.85
local CLOTH_ALPHA = 0.7
local LIGHTER, DARKER = 0.6, 0.5
local PULSE = 1.4
local EPIC_OPEN = Skin.alpha(GOLD, 0.45)
local DONE_EDGE = Skin.warm(0.16)
local OWN_COLOURS = { fire = true, epic = true }

local view, core
local headings, tiles, patches = {}, {}, {}

local function threadColor(thread)
  local r, g, b = Skin.classColor(thread.class)
  local color = { r, g, b }
  if thread.shade == 2 then return Skin.mix(color, { 1, 1, 1 }, LIGHTER) end
  if thread.shade == 3 then return Skin.mix(color, Skin.WINDOW, DARKER) end
  return color
end

local function sheetTexture(parent, layer, sublevel)
  local texture = parent:CreateTexture(nil, layer, nil, sublevel)
  -- WoW: the "NEAREST" filter keeps texels square; the default one blurs them.
  texture:SetTexture(Sheet.file, "CLAMP", "CLAMP", "NEAREST")
  return texture
end

local function cut(texture, name, from, columns)
  local art = Sheet.art[name]
  local left = art[1] + (from or 0)
  texture:SetTexCoord(left / Sheet.width, (left + (columns or art[3])) / Sheet.width,
    art[2] / Sheet.height, (art[2] + art[4]) / Sheet.height)
end

local function colourOf(square, column)
  if OWN_COLOURS[square.group] or #square.cloth == 0 then return { 1, 1, 1 } end
  return threadColor(square.cloth[math.floor(column * #square.cloth / WEAVE) + 1])
end

local function fadeAt(column)
  local across = (column + 0.5) / WEAVE
  if across < 0.45 then return math.max(0, (across - 0.1) / 0.35 * 0.4) end
  return 0.4 + (across - 0.45) / 0.55 * 0.6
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

local function setGlow(texture, on)
  texture:SetShown(on)
  if on and not texture.pulse:IsPlaying() then texture.pulse:Play() elseif not on then texture.pulse:Stop() end
end

local function glow(parent, layer, sublevel, alpha)
  local texture = parent:CreateTexture(nil, layer, nil, sublevel)
  texture:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], alpha)
  texture:SetBlendMode("ADD")
  texture.pulse = pulse(texture)
  return texture
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function line(text, color)
  GameTooltip:AddLine(text, color[1], color[2], color[3], true)
end

local function tileTooltip(tile)
  local square = tile.square
  GameTooltip:SetOwner(tile, "ANCHOR_RIGHT")
  line(square.words, TEXT)
  for _, doer in ipairs(square.glyph and square.by or {}) do
    local r, g, b = Skin.classColor(doer.classFilename)
    if doer.you then r, g, b = TEXT[1], TEXT[2], TEXT[3] end
    GameTooltip:AddDoubleLine(doer.name, doer.date, r, g, b, MUTED[1], MUTED[2], MUTED[3])
  end
  if square.progress then line(square.progress .. " (only you see this)", MUTED) end
  if square.note then line(square.note, DIM) end
  GameTooltip:Show()
end

local function patchTooltip(frame)
  GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
  line(frame.patch.title, TEXT)
  line(frame.patch.text, MUTED)
  GameTooltip:Show()
end

local function hoverable(frame, onEnter)
  frame:EnableMouse(true)
  frame:SetScript("OnEnter", onEnter)
  frame:SetScript("OnLeave", hideTooltip)
  return frame
end

local function createTile()
  local tile = hoverable(CreateFrame("Frame", nil, view.content), tileTooltip)
  Skin.fill(tile, Skin.HOVER, "HIGHLIGHT")
  tile.cloth = {}
  for i = 1, WEAVE do tile.cloth[i] = sheetTexture(tile, "BORDER", -1) end
  tile.glow = glow(tile, "BORDER", 0, 0.12)
  tile.glow:SetAllPoints()
  tile.edges = Skin.border(tile, Skin.LINE)
  tile.glyph = Skin.glyph(tile, WIDE.unit)
  tile.fire = sheetTexture(tile, "ARTWORK")
  cut(tile.fire, "fire")
  tile.words = Skin.label(tile, "text")
  tile.words:SetWordWrap(true)
  tile.status = Skin.label(tile, "small", MUTED)
  tile.status:SetWordWrap(false)
  return tile
end

local function drawCloth(tile, square, look)
  local unit = Skin.artUnit(tile, look.cloth)
  for i, texture in ipairs(tile.cloth) do
    texture:SetShown(square.isDone)
    if square.isDone then
      cut(texture, square.group, i - 1, 1)
      local color = colourOf(square, i - 1)
      texture:SetVertexColor(color[1], color[2], color[3], CLOTH_ALPHA * fadeAt(i - 1))
      texture:ClearAllPoints()
      texture:SetPoint("RIGHT", -1 - (WEAVE - i) * unit, 0)
      texture:SetSize(unit, look.height - 2)
    end
  end
end

local function drawIcon(tile, square, look)
  tile.glyph:SetShown(square.glyph ~= nil)
  tile.fire:SetShown(square.glyph == nil)
  local shade = square.isDone and 1 or OPEN_SHADE
  local grey = square.isDone and 0 or OPEN_GREY
  if square.glyph then
    tile.glyph.unit = look.unit
    tile.glyph:SetGlyph(square.glyph)
    tile.glyph:ClearAllPoints()
    tile.glyph:SetPoint("CENTER", tile, "LEFT", look.pad + look.icon / 2, 0)
    tile.glyph.texture:SetDesaturation(grey)
    tile.glyph.texture:SetVertexColor(shade, shade, shade)
  else
    local size = Skin.artUnit(tile, look.icon / WEAVE) * WEAVE
    tile.fire:SetSize(size, size)
    tile.fire:ClearAllPoints()
    tile.fire:SetPoint("CENTER", tile, "LEFT", look.pad + look.icon / 2, 0)
    tile.fire:SetDesaturation(grey)
    tile.fire:SetVertexColor(shade, shade, shade)
  end
end

local function statusText(square)
  if not square.names then return square.status end
  local names = {}
  for i, doer in ipairs(square.names) do
    local r, g, b = Skin.classColor(doer.classFilename)
    names[i] = Skin.hex(doer.you and TEXT or { r, g, b }) .. doer.name .. "|r"
  end
  return table.concat(names, ", ") .. (square.more and " +" .. square.more or "")
end

local function drawWords(tile, square, look, width)
  local left = 2 * look.pad + look.icon
  local room = math.max(1, width - left - look.pad)
  tile.words:SetFontObject(Skin.fonts[look.words])
  tile.words:SetMaxLines(look.lines)
  tile.words:SetWidth(room)
  tile.words:SetText(square.words)
  tile.status:SetWidth(room)
  tile.status:SetText(statusText(square))
  local height = tile.words:GetStringHeight() + 3 + tile.status:GetStringHeight()
  tile.words:ClearAllPoints()
  tile.words:SetPoint("TOPLEFT", left, -(look.height - height) / 2)
  tile.status:ClearAllPoints()
  tile.status:SetPoint("TOPLEFT", tile.words, "BOTTOMLEFT", 0, -3)
end

local function edgeOf(square)
  if square.isEpic then return square.isDone and GOLD or EPIC_OPEN end
  return square.isDone and DONE_EDGE or Skin.LINE
end

local function drawTile(i, square, look, width, y)
  local tile = tiles[i] or createTile()
  tiles[i] = tile
  tile.square = square
  tile:SetSize(width, look.height)
  tile:ClearAllPoints()
  tile:SetPoint("TOPLEFT", INSET + (i - 1) % ACROSS * (width + GAP),
    y - math.floor((i - 1) / ACROSS) * (look.height + GAP))
  local edge = edgeOf(square)
  for _, side in ipairs(tile.edges) do side:SetColorTexture(edge[1], edge[2], edge[3], edge[4] or 1) end
  setGlow(tile.glow, square.isEpic and square.isDone)
  drawCloth(tile, square, look)
  drawIcon(tile, square, look)
  drawWords(tile, square, look, width)
  tile:Show()
end

local function drawCard(card, width, y)
  local tileWidth = math.floor((width - (ACROSS - 1) * GAP) / ACROSS)
  local look = tileWidth < NARROW_BELOW and NARROW or WIDE
  for i, square in ipairs(card.squares) do drawTile(i, square, look, tileWidth, y) end
  return y - math.ceil(#card.squares / ACROSS) * (look.height + GAP)
end

local function drawHeading(i, title, count, y)
  local heading = headings[i]
  if not heading then
    heading = CreateFrame("Frame", nil, view.content)
    heading:SetHeight(HEADING)
    heading.label = Skin.sectionLabel(heading, INSET, 0)
    heading.count = Skin.label(heading, "small", MUTED)
    heading.count:SetPoint("RIGHT", -INSET, 0)
    heading.rule = Skin.rule(heading)
    heading.rule:SetPoint("LEFT", heading.label, "RIGHT", 8, 0)
    heading.rule:SetPoint("RIGHT", heading.count, "LEFT", -8, 0)
    headings[i] = heading
  end
  heading:ClearAllPoints()
  heading:SetPoint("TOPLEFT", 0, y)
  heading:SetPoint("TOPRIGHT", 0, y)
  heading.label:SetText(title)
  heading.count:SetText(count)
  return y - HEADING
end

local function drawFoot(card, width, y)
  if not view.foot then
    view.foot = Skin.label(view.content, "small", MUTED)
    view.joined = Skin.label(view.content, "small", MUTED)
  end
  view.joined:SetText(card.joined or "")
  view.joined:SetPoint("TOPRIGHT", -INSET, y - 4)
  view.foot:SetPoint("TOPLEFT", INSET, y - 4)
  view.foot:SetWordWrap(false)
  view.foot:SetWidth(width - view.joined:GetStringWidth() - GAP)
  view.foot:SetText(card.foot)
  return y - FOOT
end

local function drawStake(card, y)
  if not view.stake then
    view.stake = Skin.label(view.content, "small", MUTED)
    view.stake:SetWordWrap(false)
  end
  view.stake:SetShown(card.stake ~= nil)
  if not card.stake then return y end
  view.stake:SetText(card.stake)
  view.stake:SetPoint("TOPLEFT", INSET, y)
  return y - STAKE
end

local function createPatch()
  local patch = hoverable(CreateFrame("Frame", nil, view.content), patchTooltip)
  Skin.snapToPixels(patch)
  patch.back = Skin.fill(patch, { Skin.WINDOW[1], Skin.WINDOW[2], Skin.WINDOW[3], 1 })
  patch.edge = sheetTexture(patch, "ARTWORK", 2)
  patch.edge:SetAllPoints()
  patch.pieces = {}
  patch.glow = glow(patch, "ARTWORK", 3, 0.4)
  return patch
end

local function drawPieces(patch, squares, unit)
  local used = 0
  for i, square in ipairs(squares) do
    local x, y = 1 + (i - 1) % ACROSS * PATCH_STEP, 1 + math.floor((i - 1) / ACROSS) * PATCH_STEP
    local weave = square.isDone and square.group or "linen"
    local colours = square.isDone and not OWN_COLOURS[square.group] and #square.cloth or 1
    for n = 1, colours do
      used = used + 1
      local piece = patch.pieces[used] or sheetTexture(patch, "ARTWORK", 1)
      patch.pieces[used] = piece
      local from, to = math.ceil((n - 1) * WEAVE / colours), math.ceil(n * WEAVE / colours)
      cut(piece, weave, from, to - from)
      local color = square.isDone and colourOf(square, from) or { 1, 1, 1 }
      piece:SetVertexColor(color[1], color[2], color[3])
      piece:SetPoint("TOPLEFT", (x + from) * unit, -y * unit)
      piece:SetSize((to - from) * unit, WEAVE * unit)
      piece:Show()
    end
  end
  Skin.hideFrom(patch.pieces, used + 1)
end

local function drawQuilt(quilt, width, y)
  local unit = Skin.artUnit(view, PATCH_SIZE / PATCH_ART)
  local size = PATCH_ART * unit
  local columns = math.max(1, math.floor(width / size))
  for i, sewn in ipairs(quilt) do
    local patch = patches[i] or createPatch()
    patches[i] = patch
    patch.patch = sewn
    patch:SetSize(size, size)
    patch:ClearAllPoints()
    patch:SetPoint("TOPLEFT", INSET + (i - 1) % columns * size, y - math.floor((i - 1) / columns) * size)
    cut(patch.edge, sewn.isFinished and "edgeFinished" or "edge")
    drawPieces(patch, sewn.squares, unit)
    local middle = 1 + PATCH_STEP
    patch.glow:SetPoint("TOPLEFT", middle * unit, -middle * unit)
    patch.glow:SetSize(WEAVE * unit, WEAVE * unit)
    setGlow(patch.glow, sewn.hasEpic and sewn.squares[MIDDLE].isDone)
    patch:Show()
  end
  Skin.hideFrom(patches, #quilt + 1)
  return y - math.ceil(#quilt / columns) * size
end

local function progressText(card)
  local count = card.isFinished and Skin.hex(GOLD) .. "Finished|r" or ("%d of %d"):format(card.count, card.toFinish)
  return count .. " · " .. card.left
end

function CardTab.draw(page)
  view, core = page:scrollView(), page.core
  local card = core:crewCard()
  if not card then return end
  local inner = page.listWidth - 2 * INSET
  local y = drawHeading(1, "THIS WEEK'S CARD", progressText(card), 0)
  y = drawStake(card, y)
  y = drawCard(card, inner, y)
  y = drawFoot(card, inner, y)
  y = drawHeading(2, "THE QUILT", #card.quilt > 0 and card.weeks or "Each week's card is sewn on here", y)
  y = drawQuilt(card.quilt, inner, y)
  view:Fit(-y + INSET)
end
