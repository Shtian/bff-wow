local _, ns = ...

local CampCave = {}
ns.CampCave = CampCave

local Sheet = ns.CampSheet

local CAVE = {
  pulse = { frames = { 1, 2, 3, 2 }, every = 3 },
  eyes = { every = 42, shown = 14, blink = 7, halfClosed = 0.45 },
  drip = { every = 16, spread = 11, fall = 3 },
  bat = { wings = { "caveBat1", "caveBat3", "caveBat2", "caveBat3" },
    every = 90, ticks = 13, reach = 40, rise = 18, wobble = 1.5, waves = 18 },
}
local PROP = { row = 1, bits = 8, sideApart = 37 }
local LOOKS = {
  normal = { skull = "propSkull", wick = "glint", flame = "emberWarm", wax = "bitWax", marker = "propMarker",
    banner = "propBanner", crystals = "propCrystals", mushrooms = "propShrooms", spores = { "bitSpore", "bitSporeDim" } },
  raid = { skull = "propSkullRaid", wick = "glintPale", flame = "emberWarm", wax = "bitWaxRaid", marker = "propMarkerRaid",
    banner = "propBannerRaid", crystals = "propCrystalsRaid", mushrooms = "propShroomsRaid",
    spores = { "glintPale", "emberWarm" } },
}
local CANDLES = { { column = 0, wick = 5 }, { column = 8, wick = 3 } }
local SKULL = { flicker = 4, drip = { every = 30, shown = 15, step = 3 },
  rat = { every = 66, shown = 11, peek = { 2, 8 }, socket = { 2, 2 }, out = { 1, 2 }, nose = { 0, 2 } } }
local CHEST = { every = 84, shut = { 70, 81 }, blink = 75, glintEvery = 4, glintFor = 2,
  glints = { { 2, 5 }, { 4, 5 }, { 6, 5 }, { 3, 4 }, { 5, 4 }, { 7, 4 } },
  raid = { every = 36, rattle = 3, leak = { x = 1, row = 4, every = 2 }, eye = { 4, 3 }, eyeFrom = 26, eyeTo = 33 } }
local MARKER = { glint = { every = 9, column = 4, from = 7 }, banner = { row = 4, every = 2, frames = 3 } }
local CRYSTALS = { every = 17, apart = 5 }
local MUSHROOMS = { pulse = 10, spores = 3,
  spore = { column = 6, row = 7, every = 21, apart = 4, lasts = 15, rise = 0.7, sway = 2 } }

local function round(value)
  return math.floor(value + 0.5)
end

local function propPut(prop, texture, name, column, row)
  local doorway = prop.doorway
  local width = Sheet.sprites[name][3]
  local mirrored = prop.side == 2
  local x = mirrored and doorway.x + doorway.width - column - width or doorway.x + column
  prop.canvas.paint(texture, name, x, PROP.row + row, mirrored)
end

local function propBit(prop, name, column, row)
  prop.used = prop.used + 1
  propPut(prop, prop.bits[prop.used], name, column, row)
end

local function drawSkull(prop, tick, look)
  propPut(prop, prop.art, look.skull, 0, 0)
  for i, candle in ipairs(CANDLES) do
    local flicker = (tick + i * 3 + candle.column) % SKULL.flicker
    propBit(prop, look.wick, candle.column, candle.wick + 1)
    if flicker ~= 2 then
      local lean = flicker == 1 and -1 or flicker == 3 and 1 or 0
      propBit(prop, look.flame, candle.column + lean, candle.wick + 2)
    end
  end
  local drip = SKULL.drip
  local dripping = tick % drip.every
  local candle = CANDLES[math.floor(tick / drip.every) % #CANDLES + 1]
  local row = candle.wick - 1 - math.floor(dripping / drip.step)
  if dripping < drip.shown and row >= 0 then propBit(prop, look.wax, candle.column, row) end
  local rat = SKULL.rat
  local peeking = tick % rat.every
  if peeking < rat.shown then
    propBit(prop, "bitRat", rat.socket[1], rat.socket[2])
    if peeking >= rat.peek[1] and peeking <= rat.peek[2] then
      propBit(prop, "bitRat", rat.out[1], rat.out[2])
      propBit(prop, "bitNose", rat.nose[1], rat.nose[2])
    end
  end
end

local function drawChainedChest(prop, tick, f)
  local chest = CHEST.raid
  local phase = tick % chest.every
  local rattle = phase < chest.rattle and f % 2 or 0
  propPut(prop, prop.art, "propChestChained", rattle, 0)
  local leak = math.floor(tick / chest.leak.every) % 3
  if leak > 0 then
    propPut(prop, prop.extra, leak == 1 and "propChestLeak" or "propChestLeakHot", chest.leak.x + rattle, chest.leak.row)
  end
  if phase >= chest.eyeFrom and phase <= chest.eyeTo then propBit(prop, "bitRed", chest.eye[1] + rattle, chest.eye[2]) end
end

local function drawChest(prop, tick, look, f)
  if look == LOOKS.raid then return drawChainedChest(prop, tick, f) end
  local phase = tick % CHEST.every
  if phase >= CHEST.shut[1] and phase < CHEST.shut[2] then
    propPut(prop, prop.art, phase == CHEST.blink and "propChestBlink" or "propChestShut", 0, 0)
    return
  end
  propPut(prop, prop.art, "propChest", 0, 0)
  if tick % CHEST.glintEvery < CHEST.glintFor then
    local spot = CHEST.glints[math.floor(tick / CHEST.glintEvery) % #CHEST.glints + 1]
    propBit(prop, "glint", spot[1], spot[2])
  end
end

local function drawMarker(prop, tick, look)
  propPut(prop, prop.art, look.marker, 0, 0)
  local banner = MARKER.banner
  propPut(prop, prop.extra, look.banner .. (math.floor(tick / banner.every) % banner.frames + 1), 0, banner.row)
  local glint = MARKER.glint
  local sliding = tick % glint.every
  if sliding <= glint.from - glint.column + 1 then propBit(prop, "glint", glint.column, glint.from - sliding) end
end

local function drawCrystals(prop, tick, look)
  propPut(prop, prop.art, look.crystals, 0, 0)
  for i, path in ipairs(Sheet.crystalGlints) do
    local spot = path[(tick + i * CRYSTALS.apart) % (CRYSTALS.every + i * CRYSTALS.apart) + 1]
    if spot then propBit(prop, "glint", spot[1], spot[2]) end
  end
end

local function drawMushrooms(prop, tick, look)
  propPut(prop, prop.art, look.mushrooms .. (math.floor(tick / MUSHROOMS.pulse) % 2 + 1), 0, 0)
  local spore = MUSHROOMS.spore
  for k = 1, MUSHROOMS.spores do
    local drift = (tick + k * 7) % (spore.every + k * spore.apart)
    if drift < spore.lasts and (drift + k) % 4 ~= 0 then
      propBit(prop, look.spores[drift < spore.lasts / 2 and 1 or 2],
        spore.column + round(math.sin(drift * 0.5 + k) * spore.sway), spore.row + math.floor(drift * spore.rise))
    end
  end
end

local PROP_DRAW = { skull = drawSkull, chest = drawChest, marker = drawMarker, crystals = drawCrystals,
  mushrooms = drawMushrooms }

local function drawProp(canvas, prop, doorway, side, f)
  prop.canvas, prop.doorway, prop.side, prop.used = canvas, doorway, side, 0
  prop.extra:Hide()
  local draw = PROP_DRAW[doorway.props and doorway.props[side]]
  if draw then
    draw(prop, f + doorway.seed + side * PROP.sideApart, LOOKS[doorway.raid and "raid" or "normal"], f)
  else
    prop.art:Hide()
  end
  for i = prop.used + 1, #prop.bits do prop.bits[i]:Hide() end
end

local function drawDrips(canvas, parts, art, x, f, seed)
  local drip = CAVE.drip
  for i, drop in ipairs(parts.drips) do
    local spot = art.drips[i]
    for _, texture in ipairs(drop) do texture:Hide() end
    if spot then
      local every = drip.every + (seed + i * 7) % drip.spread
      local phase = (f + seed + i * 5) % every
      local hangs = every - drip.fall - 1
      local column, roof = x + spot[1], spot[2]
      if phase < hangs then
        if phase >= hangs / 2 then canvas.paint(drop[1], "caveDrip", column, roof) end
      elseif phase < hangs + drip.fall then
        local k = (phase - hangs + 1) / drip.fall
        canvas.paint(drop[1], "caveDrop", column, roof - math.floor(k * k * (roof - canvas.floor)))
      else
        canvas.paint(drop[1], "caveDrip", column - 1, canvas.floor)
        canvas.paint(drop[2], "caveDrip", column + 1, canvas.floor)
      end
    end
  end
end

local function drawBat(canvas, parts, art, x, f, seed)
  local bat = CAVE.bat
  local phase = (f + seed * 3) % bat.every
  if phase >= bat.ticks then
    parts.bat:Hide()
    return
  end
  local k = phase / bat.ticks
  local way = seed % 2 == 0 and 1 or -1
  local name = bat.wings[phase % #bat.wings + 1]
  local row = art.bat[2] + round(k * bat.rise + math.sin(k * bat.waves) * bat.wobble)
  canvas.paint(parts.bat, name, x + art.bat[1] + way * math.floor(k * bat.reach),
    math.min(row, canvas.top - Sheet.sprites[name][4]))
end

local function drawRaid(canvas, parts, art, x, f, seed)
  local pulse = CAVE.pulse.frames[math.floor((f + seed) / CAVE.pulse.every) % #CAVE.pulse.frames + 1]
  canvas.paint(parts.glow, art.glow[pulse], x + art.glowAt[1], art.glowAt[2])
  for i, horn in ipairs(parts.horns) do canvas.paint(horn, "caveHorn", x + art.horns[i][1], art.horns[i][2], i == 2) end
  canvas.paint(parts.skull, "caveSkull", x + art.skull[1], art.skull[2])
end

function CampCave.parts(texture)
  local function prop()
    local bits = {}
    for i = 1, PROP.bits do bits[i] = texture("BORDER", 5) end
    return { art = texture("BORDER", 4), extra = texture("BORDER", 5), bits = bits, used = 0 }
  end
  local drips = {}
  for i = 1, #Sheet.caves[#Sheet.caves].drips do drips[i] = { texture("BORDER", 3), texture("BORDER", 3) } end
  return {
    hill = texture("BORDER", 1),
    glow = texture("BORDER", 2),
    horns = { texture("BORDER", 2), texture("BORDER", 2) },
    skull = texture("BORDER", 2),
    eyes = texture("BORDER", 2),
    drips = drips,
    bat = texture("ARTWORK", 6),
    props = { prop(), prop() },
  }
end

function CampCave.draw(canvas, parts, doorway, f)
  local art = Sheet.caves[math.max(1, math.min(doorway.count or 1, #Sheet.caves))]
  local x = doorway.x + math.floor((doorway.width - Sheet.sprites[art.sprite][3]) / 2)
  local seed = doorway.seed or 0
  canvas.paint(parts.hill, art.sprite, x, 0)
  if doorway.raid then
    drawRaid(canvas, parts, art, x, f, seed)
  else
    parts.glow:Hide()
    parts.skull:Hide()
    for _, horn in ipairs(parts.horns) do horn:Hide() end
  end
  local watching = (f + seed) % CAVE.eyes.every
  if watching < CAVE.eyes.shown and watching ~= CAVE.eyes.blink then
    parts.eyes:SetAlpha(math.abs(watching - CAVE.eyes.blink) == 1 and CAVE.eyes.halfClosed or 1)
    canvas.paint(parts.eyes, doorway.raid and "caveEyesRaid" or "caveEyes", x + art.eyes[1], art.eyes[2])
  else
    parts.eyes:Hide()
  end
  drawDrips(canvas, parts, art, x, f, seed)
  drawBat(canvas, parts, art, x, f, seed)
  for side, prop in ipairs(parts.props) do drawProp(canvas, prop, doorway, side, f) end
end
