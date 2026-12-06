local _, ns = ...

local CampCave = {}
ns.CampCave = CampCave

local Sheet = ns.CampSheet

local CAVE = {
  pulse = { frames = { 1, 2, 3, 2 }, every = 3 },
  eyes = { every = 42, shown = 14, blink = 7 },
  drip = { every = 16, spread = 11, fall = 3 },
  bat = { every = 90, ticks = 13, reach = 40, rise = 18, wobble = 1.5, waves = 18 },
}
local PROP = { row = 1, bits = 8, sideApart = 37 }
local CANDLES = { { column = 0, wick = 5 }, { column = 8, wick = 3 } }
local SKULL = { flicker = 4, drip = { every = 30, shown = 15, step = 3 },
  rat = { every = 66, shown = 11, peek = { 2, 8 }, socket = { 2, 2 }, out = { 1, 2 }, nose = { 0, 2 } } }
local CHEST = { every = 84, shut = { 70, 81 }, blink = 75, glintEvery = 4, glintFor = 2,
  glints = { { 2, 5 }, { 4, 5 }, { 6, 5 }, { 3, 4 }, { 5, 4 }, { 7, 4 } },
  raid = { every = 36, rattle = 3, leak = { x = 1, row = 4, every = 2 }, eye = { 4, 3 }, eyeFrom = 26, eyeTo = 33 } }
local MARKER = { glint = { every = 9, column = 4, from = 7 }, banner = { row = 4, every = 2, frames = 3 } }
local CRYSTALS = { every = 17, apart = 5 }
local SHROOMS = { pulse = 10, spores = 3,
  spore = { column = 6, row = 7, every = 21, apart = 4, lasts = 15, rise = 0.7, sway = 2 },
  tones = { normal = { "bitSpore", "bitSporeDim" }, raid = { "glintPale", "emberWarm" } } }

local function round(value)
  return math.floor(value + 0.5)
end

local function propPut(canvas, t, name, doorway, side, column, row)
  local width = Sheet.sprites[name][3]
  local x = side == 2 and doorway.x + doorway.width - column - width or doorway.x + column
  canvas.paint(t, name, x, PROP.row + row, side == 2)
end

local function propBit(canvas, prop, name, doorway, side, column, row)
  prop.used = prop.used + 1
  propPut(canvas, prop.bits[prop.used], name, doorway, side, column, row)
end

local function drawSkull(canvas, prop, doorway, side, t, raid)
  propPut(canvas, prop.art, raid and "propSkullRaid" or "propSkull", doorway, side, 0, 0)
  for i, candle in ipairs(CANDLES) do
    local flicker = (t + i * 3 + candle.column) % SKULL.flicker
    propBit(canvas, prop, raid and "glintPale" or "glint", doorway, side, candle.column, candle.wick + 1)
    if flicker ~= 2 then
      local lean = flicker == 1 and -1 or flicker == 3 and 1 or 0
      propBit(canvas, prop, raid and "emberCool" or "emberWarm", doorway, side, candle.column + lean, candle.wick + 2)
    end
  end
  local drip = SKULL.drip
  local dripping = t % drip.every
  local candle = CANDLES[math.floor(t / drip.every) % #CANDLES + 1]
  local row = candle.wick - 1 - math.floor(dripping / drip.step)
  if dripping < drip.shown and row >= 0 then
    propBit(canvas, prop, raid and "bitWaxRaid" or "bitWax", doorway, side, candle.column, row)
  end
  local rat = SKULL.rat
  local peeking = t % rat.every
  if peeking < rat.shown then
    propBit(canvas, prop, "bitRat", doorway, side, rat.socket[1], rat.socket[2])
    if peeking >= rat.peek[1] and peeking <= rat.peek[2] then
      propBit(canvas, prop, "bitRat", doorway, side, rat.out[1], rat.out[2])
      propBit(canvas, prop, "bitNose", doorway, side, rat.nose[1], rat.nose[2])
    end
  end
end

local function drawChainedChest(canvas, prop, doorway, side, t, f)
  local chest = CHEST.raid
  local phase = t % chest.every
  local rattle = phase < chest.rattle and f % 2 or 0
  propPut(canvas, prop.art, "propChestChained", doorway, side, rattle, 0)
  local leak = math.floor(t / chest.leak.every) % 3
  if leak > 0 then
    propPut(canvas, prop.extra, leak == 1 and "propChestLeak" or "propChestLeakHot", doorway, side,
      chest.leak.x + rattle, chest.leak.row)
  end
  if phase >= chest.eyeFrom and phase <= chest.eyeTo then
    propBit(canvas, prop, "bitRed", doorway, side, chest.eye[1] + rattle, chest.eye[2])
  end
end

local function drawChest(canvas, prop, doorway, side, t, raid, f)
  if raid then return drawChainedChest(canvas, prop, doorway, side, t, f) end
  local phase = t % CHEST.every
  if phase >= CHEST.shut[1] and phase < CHEST.shut[2] then
    propPut(canvas, prop.art, phase == CHEST.blink and "propChestBlink" or "propChestShut", doorway, side, 0, 0)
    return
  end
  propPut(canvas, prop.art, "propChest", doorway, side, 0, 0)
  if t % CHEST.glintEvery < CHEST.glintFor then
    local spot = CHEST.glints[math.floor(t / CHEST.glintEvery) % #CHEST.glints + 1]
    propBit(canvas, prop, "glint", doorway, side, spot[1], spot[2])
  end
end

local function drawMarker(canvas, prop, doorway, side, t, raid)
  propPut(canvas, prop.art, raid and "propMarkerRaid" or "propMarker", doorway, side, 0, 0)
  local banner = MARKER.banner
  local frame = math.floor(t / banner.every) % banner.frames + 1
  propPut(canvas, prop.extra, (raid and "propBannerRaid" or "propBanner") .. frame, doorway, side, 0, banner.row)
  local glint = MARKER.glint
  local sliding = t % glint.every
  if sliding <= glint.from - glint.column + 1 then
    propBit(canvas, prop, "glint", doorway, side, glint.column, glint.from - sliding)
  end
end

local function drawCrystals(canvas, prop, doorway, side, t, raid)
  propPut(canvas, prop.art, raid and "propCrystalsRaid" or "propCrystals", doorway, side, 0, 0)
  for i, path in ipairs(Sheet.crystalGlints) do
    local spot = path[(t + i * CRYSTALS.apart) % (CRYSTALS.every + i * CRYSTALS.apart) + 1]
    if spot then propBit(canvas, prop, "glint", doorway, side, spot[1], spot[2]) end
  end
end

local function drawShrooms(canvas, prop, doorway, side, t, raid)
  local pulse = math.floor(t / SHROOMS.pulse) % 2 + 1
  propPut(canvas, prop.art, (raid and "propShroomsRaid" or "propShrooms") .. pulse, doorway, side, 0, 0)
  local spore, tones = SHROOMS.spore, SHROOMS.tones[raid and "raid" or "normal"]
  for k = 1, SHROOMS.spores do
    local drift = (t + k * 7) % (spore.every + k * spore.apart)
    if drift < spore.lasts and (drift + k) % 4 ~= 0 then
      propBit(canvas, prop, tones[drift < spore.lasts / 2 and 1 or 2], doorway, side,
        spore.column + round(math.sin(drift * 0.5 + k) * spore.sway), spore.row + math.floor(drift * spore.rise))
    end
  end
end

local PROP_DRAW = { skull = drawSkull, chest = drawChest, marker = drawMarker, crystals = drawCrystals,
  mushrooms = drawShrooms }

local function drawProp(canvas, prop, doorway, side, f)
  prop.used = 0
  prop.extra:Hide()
  local draw = PROP_DRAW[doorway.props and doorway.props[side]]
  if draw then
    draw(canvas, prop, doorway, side, f + doorway.seed + side * PROP.sideApart, doorway.raid, f)
  else
    prop.art:Hide()
  end
  for i = prop.used + 1, #prop.bits do prop.bits[i]:Hide() end
end

local function drawDrips(canvas, parts, art, x, f, seed)
  local drip = CAVE.drip
  for i, drop in ipairs(parts.drips) do
    local spot = art.drips[i]
    for _, t in ipairs(drop) do t:Hide() end
    if spot then
      local every = drip.every + (seed + i * 7) % drip.spread
      local phase = (f + seed + i * 5) % every
      local hangs = every - drip.fall - 1
      local column, roof = x + spot[1], spot[2]
      if phase < hangs then
        if phase >= hangs / 2 then canvas.paint(drop[1], "caveDrip", column, roof) end
      elseif phase < hangs + drip.fall then
        local k = (phase - hangs + 1) / drip.fall
        canvas.paint(drop[1], "caveDrip", column, roof - math.floor(k * k * (roof - canvas.floor)))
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
  local name = "caveBat" .. (f % 2 + 1)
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
    canvas.paint(parts.eyes, doorway.raid and "caveEyesRaid" or "caveEyes", x + art.eyes[1], art.eyes[2])
  else
    parts.eyes:Hide()
  end
  drawDrips(canvas, parts, art, x, f, seed)
  drawBat(canvas, parts, art, x, f, seed)
  for side, prop in ipairs(parts.props) do drawProp(canvas, prop, doorway, side, f) end
end
