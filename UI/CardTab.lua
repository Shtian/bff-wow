local _, ns = ...

local CardTab = {}
ns.CardTab = CardTab

local Skin = ns.Skin
local Cloth = ns.Cloth

local GOLD, TEXT, MUTED, DIM = Skin.GOLD, Skin.TEXT, Skin.MUTED, Skin.DIM

local INSET = 12
local HEADING = 30
local GAP = 6
local ACROSS = 3
local MIDDLE = ns.CrewCard.MIDDLE
local WEAVE = Cloth.WEAVE
local WIDE = {
  height = 70, pad = 9, unit = 3, icon = 33, cloth = 8.5, words = "text", lines = 2, tickRoom = 20, tickUnit = 2,
}
local NARROW = {
  height = 80, pad = 7, unit = 2, icon = 22, cloth = 7, words = "small", lines = 3, tickRoom = 0, tickUnit = 1,
}
local NARROW_BELOW = 130
local FOOT = 26
local STITCH_INSET = 3
local QUILT_EDGE = { side = 4, top = 5 }
local QUILT_PITCH = Cloth.PATCH_ART + 1
local HEM_INSET = 4
local NEEDLE = { x = 19, y = 5, width = 14, height = 13 }
local QUILT_ROWS = 2
local QUILT_UNIT = 2
local OPEN_GREY, OPEN_SHADE = 0.55, 0.85
local CLOTH_ALPHA = 0.7
local EPIC_OPEN = Skin.alpha(GOLD, 0.45)
local STITCHES = Skin.alpha(Skin.WARM, 0.9)
local QUILT_STITCHES = { 0.65, 0.32, 0.24, 1 }

local REVEAL = { wait = 0.35, every = 0.42, cloth = 0.65, stitchAt = 0.45, stitch = 0.55, tickAt = 0.95, tick = 0.25, ends = 1.25 }
local SETTLED = 1e6

local view, core
local headings, tiles, patches, calicos = {}, {}, {}, {}

local function fadeAt(column)
  local across = (column + 0.5) / WEAVE
  if across < 0.45 then return math.max(0, (across - 0.1) / 0.35 * 0.4) end
  return 0.4 + (across - 0.45) / 0.55 * 0.6
end

local function share(from, lasts, t)
  return math.max(0, math.min(1, (t - from) / lasts))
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
  for i = 1, WEAVE do tile.cloth[i] = Cloth.texture(tile, "BORDER", -1) end
  tile.glow = Cloth.glow(tile, "BORDER", 0, 0.12)
  tile.glow:SetAllPoints()
  tile.edges = Skin.border(tile, Skin.LINE)
  tile.stitches = Cloth.stitches(tile, STITCH_INSET)
  tile.glyph = Skin.glyph(tile, WIDE.unit)
  tile.fire = Cloth.texture(tile, "ARTWORK")
  Cloth.cut(tile.fire, "fire")
  tile.tick = Skin.glyph(tile, 2)
  tile.tick:SetGlyph("tick")
  tile.words = Skin.label(tile, "text")
  tile.words:SetWordWrap(true)
  tile.status = Skin.label(tile, "small", MUTED)
  tile.status:SetWordWrap(false)
  return tile
end

local function age(tile)
  if not tile.square.isDone then return -1 end
  return tile.startsAt and GetTime() - tile.startsAt or SETTLED
end

local function drawCloth(tile, square, look, woven)
  local unit = Skin.artUnit(tile, look.cloth)
  local tall = look.height - 2
  for i, texture in ipairs(tile.cloth) do
    local rows = Cloth.rowsWoven(woven * 2 - (i - 1) / WEAVE)
    texture:SetShown(rows > 0)
    if rows > 0 then
      local fromFoot = i % 2 == 0
      Cloth.cut(texture, square.group, i - 1, 1, rows, fromFoot)
      local color = Cloth.colour(square, i - 1)
      texture:SetVertexColor(color[1], color[2], color[3], CLOTH_ALPHA * fadeAt(i - 1))
      texture:ClearAllPoints()
      texture:SetPoint(fromFoot and "BOTTOMRIGHT" or "TOPRIGHT", -1 - (WEAVE - i) * unit, fromFoot and 1 or -1)
      texture:SetSize(unit, tall * rows / WEAVE)
    end
  end
end

local function placeIcon(tile, square, look)
  tile.glyph:SetShown(square.glyph ~= nil)
  tile.fire:SetShown(square.glyph == nil)
  local icon = square.glyph and tile.glyph or tile.fire
  if square.glyph then
    tile.glyph.unit = look.unit
    tile.glyph:SetGlyph(square.glyph)
  else
    local size = Skin.artUnit(tile, look.icon / WEAVE) * WEAVE
    tile.fire:SetSize(size, size)
  end
  icon:ClearAllPoints()
  icon:SetPoint("CENTER", tile, "LEFT", look.pad + look.icon / 2, 0)
end

local function lightIcon(tile, isDone)
  local texture = tile.square.glyph and tile.glyph.texture or tile.fire
  local shade = isDone and 1 or OPEN_SHADE
  texture:SetDesaturation(isDone and 0 or OPEN_GREY)
  texture:SetVertexColor(shade, shade, shade)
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
  local room = math.max(1, width - left - look.pad - look.tickRoom)
  tile.words:SetFontObject(Skin.fonts[look.words])
  tile.words:SetMaxLines(look.lines)
  tile.words:SetWidth(room)
  tile.words:SetText(square.words)
  tile.status:SetWidth(width - left - look.pad)
  local height = tile.words:GetStringHeight() + 3 + tile.status:GetStringHeight()
  tile.words:ClearAllPoints()
  tile.words:SetPoint("TOPLEFT", left, -(look.height - height) / 2)
  tile.status:ClearAllPoints()
  tile.status:SetPoint("TOPLEFT", tile.words, "BOTTOMLEFT", 0, -3)
end

local function showTick(tile, isTicked, scale)
  local tick, look = tile.tick, tile.look
  if not isTicked then scale = 1 end
  if tick.unit ~= look.tickUnit then
    tick.unit = look.tickUnit
    tick:SetGlyph("tick")
  end
  tick:SetScale(scale)
  tick:SetShown(isTicked)
  tick:ClearAllPoints()
  -- WoW: a frame's own scale also scales the offsets of its anchors.
  if look.tickRoom > 0 then
    tick:SetPoint("CENTER", tile, "TOPRIGHT", -16 / scale, -15 / scale)
  else
    tick:SetPoint("CENTER", tile, "LEFT", (look.pad + look.icon) / scale, -look.icon / 2 / scale)
  end
end

local function showTile(tile)
  local square, look, t = tile.square, tile.look, age(tile)
  local isDone = t >= 0
  drawCloth(tile, square, look, isDone and share(0, REVEAL.cloth, t) or 0)
  lightIcon(tile, isDone)
  local stitched = isDone and share(REVEAL.stitchAt, REVEAL.stitch, t) or 0
  tile.stitches:Draw(tile.width, look.height, stitched, square.isEpic and GOLD or STITCHES)
  showTick(tile, isDone and t >= REVEAL.tickAt and square.glyph ~= nil, 1 + 0.6 * (1 - share(REVEAL.tickAt, REVEAL.tick, t)))
  tile.status:SetText(square.isDone and not isDone and "Open" or statusText(square))
  Skin.color(tile.words, isDone and TEXT or MUTED)
  tile.glow:SetGlowing(square.isEpic and isDone)
end

local function drawTile(i, square, look, width, y)
  local tile = tiles[i] or createTile()
  tiles[i] = tile
  tile.square, tile.look, tile.width = square, look, width
  tile:SetSize(width, look.height)
  tile:ClearAllPoints()
  tile:SetPoint("TOPLEFT", INSET + (i - 1) % ACROSS * (width + GAP),
    y - math.floor((i - 1) / ACROSS) * (look.height + GAP))
  local edge = square.isEpic and EPIC_OPEN or Skin.LINE
  for _, side in ipairs(tile.edges) do side:SetColorTexture(edge[1], edge[2], edge[3], edge[4] or 1) end
  placeIcon(tile, square, look)
  tile.status:SetText(statusText(square))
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

local function drawPrize(card, width, y)
  view.prize = view.prize or ns.PrizeBox.new(view.content)
  view.prize:SetPoint("TOPLEFT", INSET, y)
  view.prize:Draw(card.prize, width)
  return y - ns.PrizeBox.HEIGHT - GAP - 2
end

local function createPatch()
  return hoverable(Cloth.patch(view.content), patchTooltip)
end

local function createQuilt()
  local quilt = Cloth.blanket(view.content)
  quilt.hem = CreateFrame("Frame", nil, quilt)
  quilt.hem:SetAllPoints(quilt.cloth)
  quilt.stitches = Cloth.stitches(quilt.hem, HEM_INSET)
  quilt.needle = CreateFrame("Frame", nil, quilt)
  local needle = Cloth.texture(quilt.needle, "OVERLAY")
  needle:SetAllPoints()
  Cloth.cut(needle, "needle")
  return quilt
end

local function drawQuilt(card, width, y)
  view.quilt = view.quilt or createQuilt()
  local quilt = view.quilt
  local unit = Skin.artUnit(view, QUILT_UNIT)
  local size, pitch = Cloth.PATCH_ART * unit, QUILT_PITCH * unit
  local ends = 2 * (QUILT_EDGE.side + Cloth.TASSEL_ART) - 1
  local columns = math.max(1, math.floor((width / unit - ends) / QUILT_PITCH))
  local sewn = #card.quilt + 1
  local rows = math.max(QUILT_ROWS, math.ceil(sewn / columns))
  local tall = rows * QUILT_PITCH - 1 + 2 * QUILT_EDGE.top
  quilt:Lay(columns * QUILT_PITCH - 1 + 2 * QUILT_EDGE.side, tall, unit)
  quilt:SetPoint("TOPLEFT", INSET + math.floor((width - quilt:GetWidth()) / 2), y)
  quilt.stitches:Draw(quilt.cloth:GetWidth(), tall * unit, 1, QUILT_STITCHES)
  local left, top = (QUILT_EDGE.side + Cloth.TASSEL_ART) * unit, QUILT_EDGE.top * unit
  local function place(piece, column, row)
    piece:ClearAllPoints()
    piece:SetPoint("TOPLEFT", left + column * pitch, -top - row * pitch)
    piece:Show()
  end
  for i = 1, rows * columns do
    local column, row = (i - 1) % columns, math.floor((i - 1) / columns)
    if i <= sewn then
      local patch = patches[i] or createPatch()
      patches[i] = patch
      patch.patch, patch.unit = card.quilt[i] or card.current, unit
      if card.quilt[i] then patch:Draw(card.quilt[i], unit) end
      patch:SetParent(quilt)
      place(patch, column, row)
    else
      local calico = calicos[i - sewn] or Cloth.texture(quilt, "ARTWORK", 1)
      calicos[i - sewn] = calico
      Cloth.cut(calico, (column + row) % 2 == 0 and "calico" or "calicoTwo")
      calico:SetSize(size, size)
      place(calico, column, row)
    end
  end
  view.current = patches[sewn]
  quilt.needle:SetFrameLevel(view.current:GetFrameLevel() + 1)
  quilt.needle:SetSize(NEEDLE.width * unit, NEEDLE.height * unit)
  quilt.needle:SetPoint("TOPLEFT", view.current, NEEDLE.x * unit, -NEEDLE.y * unit)
  Skin.hideFrom(patches, sewn + 1)
  Skin.hideFrom(calicos, rows * columns - sewn + 1)
  return y - tall * unit
end

local function showProgress()
  local card, waiting, isMoving = view.card, 0, false
  for i, tile in ipairs(tiles) do
    showTile(tile)
    local t = age(tile)
    if tile.square.isDone and t < 0 and i ~= MIDDLE then waiting = waiting + 1 end
    if tile.square.isDone and tile.startsAt and t < REVEAL.ends then isMoving = true else tile.startsAt = nil end
  end
  view.current:Draw(card.current, view.current.unit, function(i) return share(0, REVEAL.cloth, age(tiles[i])) end)
  view.prize:Count(card.count - waiting, not isMoving)
  return isMoving
end

local function onUpdate()
  if not showProgress() then view.content:SetScript("OnUpdate", nil) end
end

local function reveal(card, after)
  local late = 0
  for i, square in ipairs(card.squares) do
    local tile = tiles[i]
    if tile.key ~= square.key or tile.week ~= card.week then tile.startsAt = nil end
    tile.key, tile.week = square.key, card.week
    if square.isNew and after then
      tile.startsAt = GetTime() + after + REVEAL.wait + late * REVEAL.every
      late = late + 1
    end
  end
  if showProgress() then view.content:SetScript("OnUpdate", onUpdate) end
end

function CardTab.leave()
  if not view then return end
  ns.Sewing.stop()
  for _, tile in ipairs(tiles) do tile.startsAt = nil end
  view.content:SetScript("OnUpdate", nil)
end

function CardTab.draw(page)
  view, core = page:scrollView(), page.core
  local card = core:crewCard()
  if not card then return end
  if view.crew ~= card.crew then
    CardTab.leave()
    view.crew = card.crew
    if view.prize then view.prize.wasWon = nil end
  end
  view.card, Cloth.moves = card, page.campShown
  local inner = page.listWidth - 2 * INSET
  local y = drawHeading(1, "WEEKLY MISSIONS", card.left, 0)
  y = drawPrize(card, inner, y)
  y = drawCard(card, inner, y)
  y = drawFoot(card, inner, y)
  y = drawHeading(2, "THE QUILT", card.weeks, y)
  y = drawQuilt(card, inner, y)
  view:Fit(-y + INSET)
  local after = page.campShown and 0 or nil
  if after and card.sewnOn then after = ns.Sewing.play(page.frame, view, card.quilt[card.sewnOn], patches[card.sewnOn]) end
  reveal(card, after)
  core:crewCardSeen()
end
