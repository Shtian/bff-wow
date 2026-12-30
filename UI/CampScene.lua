local _, ns = ...

local CampScene = {}
ns.CampScene = CampScene

local Skin = ns.Skin
local Sheet = ns.CampSheet
local LAYOUT = ns.Core.CAMP_LAYOUT
local NONE = {}

CampScene.BAND_TARGET = 3
CampScene.FIGURE_TARGET = 2
CampScene.BAND_ROWS = 40
local FPS = 6
local HOP_FOR = 0.7
local CHEER_BURST = { x = 5.5, row = 2, reach = 0.9, fade = 0.6,
  colors = { "glint", "glintPale", "ember", "emberWarm" },
  ways = { { 0, 1 }, { 0.75, 0.75 }, { -0.75, 0.75 }, { 1, 0.1 }, { -1, 0.1 }, { 0.4, 1 }, { -0.4, 1 } } }
local BLOOM = { step = 1.5, lasts = 1.6, solid = 3, fade = 0.5,
  petals = { { -1, 3 }, { 3, 3 }, { 1, 4 } } }
local ANIMATION_FOR = { ding = 10, maxLevel = 10, death = 10, rareFind = 10, goal = 10, quest = 6, arrive = 6,
  welcome = 4, shift = 1 }
local STAR_RISES_FOR = 1.2
local SMOKE_FOR = 1.6
local BURST_EVERY = 1.8
local WALK_FOR = 2.5
local WALK_STEP = 2
local BOUNCE_TICKS = 3
local ROW = {
  seat = 3, seated = 4, hop = 6, standing = 3, asleep = 3, grave = 3, flower = 2,
  logs = 3, fire = 5, tent = 5, ember = 16, crate = 1, cup = 19, pet = 3,
}
local FLAKES = { fewest = 6, most = 10, every = 2, drift = 5, seed = 11, farEvery = 3, fireReach = 6, flameRows = 12 }
local TWINKLE = { order = { 3, 1, 5, 2, 4, 6 }, every = 4, flash = 2 }
local SEASON_ART = {
  winter = { snow = true, flakes = true, lights = Sheet.winter },
  autumn = { fire = Sheet.flames.autumn, bats = true },
  lunar = { lanterns = true, fireworks = true },
  midsummer = { fire = Sheet.flames.bonfire, fireflies = true },
}
local DECOR = {
  tree = { sprites = { "treePine" }, row = 4, width = LAYOUT.tree },
  pumpkin = { sprites = { "pumpkin1", "pumpkin2" }, row = 3, width = LAYOUT.pumpkin },
  pole = { sprites = { "midsummerPole" }, row = 4, width = LAYOUT.pole },
}
local BATS = { every = { 20, 40 }, crossing = 4, below = 6, margin = 8, late = 4, drop = 3, bob = 1.2, waves = 4 }
local FIREWORK = { every = { 30, 60 }, rocket = 1, from = 18, lowest = 20, headroom = 11, edge = 3, spark = 2 }
local LANTERNS = { sag = 3, perColumns = 60, fewest = 4, most = 6, fireClear = 14, edge = 4,
  sprites = { "lanternRed", "lanternGold" }, sway = { 0, 0, 1, 1, 0, 0, -1, -1 }, swayStep = 4, swayLag = 3 }
local FIREFLIES = { count = 8, seed = 23, low = 4, high = 8, drift = 7, rise = 3, fireReach = 7, fireRows = 20,
  every = 20, spread = 5, lit = 14 }
local NAME_TAG = { tail = 2, edge = 1, textRows = 5, sidePadding = 1 }
NAME_TAG.rows = 2 * NAME_TAG.edge + NAME_TAG.textRows
local NAME_ROWS = NAME_TAG.tail + NAME_TAG.rows
local NIGHT_ONLY = { bats = true, fireworks = true, fireflies = true }
local SKY = { column = 7, row = 30, rows = 9, sunEvery = 12, stars = 4, moonClear = { 3, 2 }, moons = {},
  spots = { { 0.17, 33 }, { 0.41, 37 }, { 0.69, 32 }, { 0.94, 36 }, { 0.06, 31 }, { 0.29, 35 }, { 0.58, 34 },
    { 0.82, 38 } },
  twinkle = { shortest = 30, spread = 19, step = 11, seed = 3, dimBelow = 0.35, midBelow = 0.72 } }

for night = 1, ns.Camp.MOON_NIGHTS do SKY.moons[night] = "moon" .. night end

local DAY_ART = {}

local function seasonArt(view)
  local art = SEASON_ART[view.season]
  if not art or view.phase ~= "day" then return art or NONE end
  local byDay = DAY_ART[art]
  if byDay then return byDay end
  byDay = {}
  for key, value in pairs(art) do
    if not NIGHT_ONLY[key] then byDay[key] = value end
  end
  DAY_ART[art] = byDay
  return byDay
end
local PET_IDLE = { every = 24, spread = 25, ticks = 3, seed = 7 }
local function idleBeat(cadence, place, f)
  local seed = place * cadence.seed
  return (f + seed) % (cadence.every + seed % cadence.spread) < cadence.ticks
end
local Fireside = {
  ember = { warmAt = 5, coolAt = 10, height = 14, stagger = 5, rise = 0.7 },
  blink = { every = 24, spread = 25, seed = 7, ticks = 1 },
  bob = { every = 24, ticks = 2, stagger = 5, head = 6, torso = 6 },
  rim = { alpha = 0.55, dayAlpha = 0.30, sprite = "emberWarm" },
  eyes = { 4, 7 },
  eyeRow = 4,
}
local PET_HOP_LATE = 1
local CRATE_X = -1
local CUP_X = -6
local CUP_BOB = 4
local CUP_SPARKLE_EVERY = 18
local CUP_SPARKLE_FOR = 4
local CUP_SPARKLES = { { -9, 24 }, { 5, 21 } }
local OFFSET = { seat = -1, flower = 2, seatedSpark = 9, asleepSpark = 11 }
local WINGBEAT = { { "WingUp", 1 }, { "WingHigh", 2 }, { "WingUp", 1 }, { "Wing", 1 }, { "WingDown", 2, 1, low = true },
  { "Wing", 1, 1 } }
local function wingbeat(prefix, dx, row, lowRow)
  local beat = {}
  for _, stroke in ipairs(WINGBEAT) do
    local wing = { prefix .. stroke[1], dx, stroke.low and lowRow or row, true }
    for _ = 1, stroke[2] do table.insert(beat, { wing = wing, rise = stroke[3] or 0 }) end
  end
  return beat
end
local POSE = {
  adventuring = { standing = true, body = "hold", back = { "torchHandle", 8, 11 }, torch = true },
  fighting = { standing = true, tool = { "blade", 6, 12 } },
  crafting = { standing = true, tool = { "hammer", 5, 11 }, front = { "anvil", 5, -1, true } },
  fishing = { tool = { "rod", 7, 0, true }, pond = true },
  vendor = { standing = false },
  auction = { standing = false },
  resting = { back = { "innSign", -1, -1, true } },
  afk = { away = true },
  flying = { lift = 9, back = { "griffin", -4, -7, true }, beat = wingbeat("griffin", -6, -3, -6),
    horde = { back = { "windRider", -6, -7, true }, beat = wingbeat("windRider", -4, -4, -6) } },
}
local WORKING = { stagger = 3, slots = { "back", "node", "held", "fleck", "find", "fill", "crown" },
  overFigure = { "node", "held", "fleck", "find", "fill", "crown" },
  inHand = { held = true, fleck = true } }
local FIGHT = { pose = { standing = true }, fillAlpha = 0.6, headTop = ROW.standing + Sheet.sprites.stand[4] }
local HELD_TOP, CROWN_TOP = {}, {}
local function topOf(frames, slot)
  local top = 0
  for _, frame in ipairs(frames) do
    local part = frame[slot]
    if part then top = math.max(top, part[3] + Sheet.sprites[part[1]][4]) end
  end
  return top
end
for pose, frames in pairs(Sheet.working) do
  POSE[pose] = POSE[pose] or { standing = true }
  HELD_TOP[frames] = topOf(frames, "held")
end
for _, frames in pairs(Sheet.fighting) do
  HELD_TOP[frames] = topOf(frames, "held")
  CROWN_TOP[frames] = topOf(frames, "crown")
end
local TORCH = { x = 7, row = 16, column = 9, frames = { 1, 2, 5, 3, 4, 1, 2, 5, 6, 3, 4, 1 }, stagger = 3,
  embers = { { every = 8, rises = 5 }, { every = 11, rises = 4 } }, emberTones = { "ember", "emberWarm", "emberCool" },
  wisp = { every = 13, rises = 7, above = 2 },
  glow = { reach = 9, alpha = 0.3, flicker = { 0.9, 1, 0.84, 0.97, 0.88, 1, 0.86, 0.95 } } }
local STAR = { x = 3, rise = 3 }
local QUEST = { x = 3 }
local HI = { x = 1, row = 1 }
local FISH = { x = 2 }
local FISHING = {
  pondTicks = 5, rippleTicks = 4, bobTicks = 9,
  leap = { every = 84, seed = 7, splashTicks = 3, splash = { 2, 2 },
    sprites = { "leapRise", "leapFish", "leapDive" },
    path = { { 13, 1 }, { 12, 4 }, { 11, 6 }, { 9, 7 }, { 8, 7 }, { 7, 7 }, { 6, 6 }, { 4, 4 }, { 3, 1 } } },
}
local SMOKE = { x = 2, row = -4, rise = 6 }
local BURST = { x = 4, row = 5, reach = 9,
  ways = { { -1, 1 }, { 1, 1 }, { -1, 0 }, { 1, 0 }, { 0, 1 }, { -1, -1 }, { 1, -1 } } }
local SLEEP = { { x = 4, row = 0 }, { x = 9, row = 3 }, { x = 3, row = 5 } }
local SLEEP_STEP = 4
local BREATH = { ticks = 6, stagger = 7, frames = { "", "2" } }
local AWAY = { x = -1, row = 1, every = 6 }
local ALT = { x = -1, row = 1 }
local SPARK_ROW = { seated = 13, asleep = 4 }
local FORM = {
  wolf = { puff = "spirit", hat = { x = 9, top = 0 }, trot = {
    { sprite = "wolfRun1", glow = "wolfGlow1" },
    { sprite = "wolfPass1", glow = "wolfPassGlow1" },
    { sprite = "wolfRun2", glow = "wolfGlow2" },
    { sprite = "wolfPass2", glow = "wolfPassGlow2" },
  } },
  bear = { hat = { x = 10, top = 0 }, rearingHat = { x = 5, top = 0 }, idle = { "bearStand1", "bearStand2" },
    breathe = true, swipe = true },
  cat = { hat = { x = 8, top = 2 }, idle = { "catElf1", "catElf2" }, horde = { "catLion1", "catLion2" } },
  travel = { hat = { x = 10, top = 0 }, trot = {
    { sprite = "travelRun1" }, { sprite = "travelPass1" },
    { sprite = "travelRun2" }, { sprite = "travelPass2" },
  } },
  seal = { hat = { x = 9, top = 0 }, idle = { "seal1", "seal2" } },
  moonkin = { hat = { x = 3, top = 2 }, idle = { "moonkin1", "moonkin2" } },
}
local BREATHE_TICKS = 9
local BLINK = { every = 24, ticks = 3 }
local TROT = { step = 2, span = 4 }
local SWIPE = { every = 60, rear = 3, swipe = 2, after = 2 }
local CLAWS = { x = 16, row = 4 }
local GHOST = { alpha = 0.6, glow = 0.15, pulseAlpha = 0.7, pulseGlow = 0.25 }
local PULSE = { every = 9, ticks = 2 }
local PUFF = { row = 2, solid = 4, fade = 0.5 }
local LABEL_GAP = 1
local LANTERN_SEAT = { rightLog = -1, leftLog = 5, rightPost = 9, leftPost = 2, pet = 1,
  glow = { reach = 12, alpha = 0.35, row = 10, column = 4, mirroredColumn = 2 } }
local SMOKE_SEAT = { after = WALK_FOR, every = 0.5, puff = 3, row = 4 }
local PET_CUE_FOR = { hop = HOP_FOR, fish = 4, star = 4 }
local PET_MARK = { x = 3, row = 1 }

-- WoW: a size that isn't a whole number of screen pixels draws some art
-- pixels a screen pixel wider than others.
function CampScene.artUnit(frame, target)
  local onePixel = Skin.screenPixel(frame)
  local pixels = math.max(1, math.floor(target / onePixel + 0.5))
  return pixels * onePixel
end

-- WoW: the "NEAREST" filter keeps texels square; the default one blurs them.
local function texture(parent, layer, sublevel)
  local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sublevel or 0)
  t:SetTexture(Sheet.file, "CLAMP", "CLAMP", "NEAREST")
  return t
end

local function setSprite(t, name, unit, mirrored)
  local s = Sheet.sprites[name]
  local key = mirrored and name .. " mirrored" or name
  if t.sprite ~= key then
    local left, right = s[1] / Sheet.width, (s[1] + s[3]) / Sheet.width
    if mirrored then left, right = right, left end
    t:SetTexCoord(left, right, s[2] / Sheet.height, (s[2] + s[4]) / Sheet.height)
    t.sprite = key
  end
  t:SetSize(s[3] * unit, s[4] * unit)
  t:Show()
end

function Fireside.rows(t, name, unit, from, count, mirrored)
  local s = Sheet.sprites[name]
  local key = ("%s rows %d %d%s"):format(name, from, count, mirrored and " mirrored" or "")
  if t.sprite ~= key then
    local left, right = s[1] / Sheet.width, (s[1] + s[3]) / Sheet.width
    if mirrored then left, right = right, left end
    t:SetTexCoord(left, right, (s[2] + from) / Sheet.height, (s[2] + from + count) / Sheet.height)
    t.sprite = key
  end
  t:SetSize(s[3] * unit, count * unit)
  t:Show()
end

CampScene.sprite = setSprite

local function setSlice(t, name, unit, from, count, width, mirrored)
  local s = Sheet.sprites[name]
  local key = ("%s %d %d%s"):format(name, from, count, mirrored and " mirrored" or "")
  if t.sprite ~= key then
    local left, right = (s[1] + from) / Sheet.width, (s[1] + from + count) / Sheet.width
    if mirrored then left, right = right, left end
    t:SetTexCoord(left, right, s[2] / Sheet.height, (s[2] + s[4]) / Sheet.height)
    t.sprite = key
  end
  t:SetSize(math.max(width, 1) * unit, s[4] * unit)
  t:SetShown(width > 0)
end

local function lightTexture(parent, layer, sublevel, flipped)
  local t = parent:CreateTexture(nil, layer, nil, sublevel)
  t:SetTexture(Sheet.light.file, "CLAMP", "CLAMP")
  t:SetBlendMode("ADD")
  if flipped then t:SetTexCoord(0, 1, 1, 0) end
  t:Hide()
  return t
end

local function tint(t, classFilename)
  t:SetVertexColor(Skin.classColor(classFilename))
end

local HAT = { foreheadRow = 2, browToForehead = 2, markLift = 1 }
local Prize = { hat = { x = 3, mirroredX = 2, sunk = 2, overHat = 1, asleep = { x = 1, row = 8 } } }

local function hatPlace(name, row)
  local hat = name and Sheet.hats[name]
  if not hat then return nil end
  local s = Sheet.sprites[hat.sprite]
  local top = row + Sheet.sprites.seated[4] - HAT.foreheadRow + hat.brow + HAT.browToForehead
  return hat.sprite, math.floor((LAYOUT.seated - s[3]) / 2), top - s[4], top
end

local function raceArt(race)
  return race and Sheet.races[race]
end

local function skinOf(body, race)
  local art = raceArt(race)
  return art and body .. art.skin or body
end

local function headPlace(race, sex, body, row, mirrored)
  local art = raceArt(race)
  local heads = art and (art[sex] or art.m or art)
  local head = heads and (heads[body] or heads.seated)
  if not head then return nil end
  local s = Sheet.sprites[head.sprite]
  local bottom = row + head.bottom
  return head.sprite, mirrored and LAYOUT.seated - head.x - s[3] or head.x, bottom, bottom + s[4]
end

local WAVE_CLOTH = { wave1 = "waveCloth1", wave2 = "waveCloth2" }

function CampScene.figure(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame.target = CampScene.FIGURE_TARGET
  frame.cloth = texture(frame, "ARTWORK", 0)
  frame.cloth:SetPoint("BOTTOMLEFT")
  frame.skin = texture(frame, "ARTWORK", 1)
  frame.skin:SetPoint("BOTTOMLEFT")
  frame.head = texture(frame, "ARTWORK", 2)
  frame.hat = texture(frame, "ARTWORK", 3)
  frame.pet = texture(frame, "ARTWORK", 0)
  function frame:Layout()
    local unit = CampScene.artUnit(self, self.target)
    local body = self.body or "seated"
    local s = Sheet.sprites[body]
    local figure = self.figure or {}
    local hat, hatX, hatBottom, hatTop = hatPlace(figure.hat, 0)
    local head, headX, headBottom, headTop = headPlace(figure.race, figure.sex, body, 0)
    local pet = figure.pet and Sheet.pets[figure.pet]
    local left = pet and LAYOUT.pet + LAYOUT.petGap or 0
    self:SetSize((left + s[3]) * unit, math.max(s[4], hatTop or 0, headTop or 0) * unit)
    setSprite(self.cloth, WAVE_CLOTH[body] or body .. "Cloth", unit)
    setSprite(self.skin, skinOf(body, figure.race), unit)
    self.cloth:SetPoint("BOTTOMLEFT", left * unit, 0)
    self.skin:SetPoint("BOTTOMLEFT", left * unit, 0)
    if head then
      setSprite(self.head, head, unit)
      self.head:ClearAllPoints()
      self.head:SetPoint("BOTTOMLEFT", (left + headX) * unit, headBottom * unit)
    else
      self.head:Hide()
    end
    if hat then
      setSprite(self.hat, hat, unit)
      self.hat:ClearAllPoints()
      self.hat:SetPoint("BOTTOMLEFT", (left + hatX) * unit, hatBottom * unit)
    else
      self.hat:Hide()
    end
    if pet then
      setSprite(self.pet, pet.awake, unit)
      self.pet:ClearAllPoints()
      self.pet:SetPoint("BOTTOMLEFT", (LAYOUT.pet - Sheet.sprites[pet.awake][3]) * unit, 0)
    else
      self.pet:Hide()
    end
  end
  function frame:SetTarget(target)
    self.target = target
  end
  function frame:SetClass(classFilename, figure, body)
    self.body = body
    self.figure = figure
    self:Layout()
    tint(self.cloth, classFilename)
    self:Show()
  end
  return frame
end

CampScene.HEAD_ROWS = Sheet.sprites.dungeonHead[4]

local function setSpriteBottom(t, name, unit, rows)
  local s = Sheet.sprites[name]
  t:SetTexCoord(s[1] / Sheet.width, (s[1] + s[3]) / Sheet.width, (s[2] + s[4] - rows) / Sheet.height,
    (s[2] + s[4]) / Sheet.height)
  t.sprite = name .. " bottom"
  t:SetSize(s[3] * unit, rows * unit)
  t:Show()
end

function CampScene.fitUnit(frame, limit)
  local pixel = Skin.screenPixel(frame)
  return math.max(1, math.floor(limit / pixel)) * pixel
end

local function setChoiceSprite(frame, name)
  local sprite = Sheet.sprites[name]
  local limit = frame:GetParent():GetWidth() / math.max(sprite[3], sprite[4], LAYOUT.seated)
  setSprite(frame.art, name, CampScene.fitUnit(frame, limit))
end

function CampScene.hat(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame.art = texture(frame, "ARTWORK", 0)
  frame.art:SetPoint("CENTER")
  function frame:SetHat(name)
    local hat = Sheet.hats[name]
    if not hat then return self.art:Hide() end
    setChoiceSprite(self, hat.sprite)
  end
  return frame
end

function CampScene.pet(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame.art = texture(frame, "ARTWORK", 0)
  frame.art:SetPoint("CENTER")
  function frame:SetPet(name)
    local pet = Sheet.pets[name]
    if not pet then return self.art:Hide() end
    setChoiceSprite(self, pet.awake)
  end
  return frame
end

function CampScene.head(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame.cloth = texture(frame, "ARTWORK", 0)
  frame.cloth:SetPoint("BOTTOMLEFT")
  frame.skin = texture(frame, "ARTWORK", 1)
  frame.skin:SetPoint("BOTTOMLEFT")
  function frame:SetClass(classFilename)
    local unit = CampScene.artUnit(self, CampScene.FIGURE_TARGET)
    self:SetSize(Sheet.sprites.dungeonHead[3] * unit, CampScene.HEAD_ROWS * unit)
    setSprite(self.cloth, "dungeonHeadCloth", unit)
    setSprite(self.skin, "dungeonHead", unit)
    tint(self.cloth, classFilename)
    self:Show()
  end
  return frame
end

local function nameLabel(parent)
  local label = Skin.label(parent, "campName", nil, "OVERLAY")
  label:SetWordWrap(false)
  return label
end

local function colorTexture(parent, sublevel, color)
  local t = parent:CreateTexture(nil, "OVERLAY", nil, sublevel)
  t:SetColorTexture(color[1], color[2], color[3], 1)
  return t
end

function Fireside.solid(parent, sublevel)
  local t = parent:CreateTexture(nil, "ARTWORK", nil, sublevel)
  t:Hide()
  return t
end

local function nameTag(parent)
  local tag = { lip = colorTexture(parent, -1, Sheet.nameTag.lip) }
  for _, part in ipairs({ "wide", "tall", "tailWide", "tailTip" }) do
    tag[part] = colorTexture(parent, -2, Sheet.nameTag.fill)
  end
  return tag
end

local function pool(make)
  return { make = make, used = 0 }
end

local function take(list)
  list.used = list.used + 1
  local item = list[list.used]
  if not item then
    item = list.make()
    list[list.used] = item
  end
  return item
end

local function hideParts(parts)
  for _, part in pairs(parts) do
    if type(part) == "table" then
      if part.Hide then part:Hide() else hideParts(part) end
    end
  end
end

local function hideRest(list)
  for i = list.used + 1, #list do hideParts(list[i]) end
end

local function rowsOf(scene)
  return scene.view and scene.view.rows or scene.rows
end

local function put(scene, t, x, row)
  t:ClearAllPoints()
  t:SetPoint("BOTTOMLEFT", scene.art, "BOTTOMLEFT", (scene.fire + x) * scene.unit, row * scene.unit)
end

local function placeGlow(scene, low, high, centre, row, reach, alpha)
  local left = (scene.fire + centre - reach) * scene.unit
  for _, half in ipairs({ low, high }) do
    half:SetSize(2 * reach * scene.unit, reach * scene.unit)
    half:SetAlpha(alpha)
    half:ClearAllPoints()
    half:Show()
  end
  low:SetPoint("TOPLEFT", scene.art, "BOTTOMLEFT", left, row * scene.unit)
  high:SetPoint("BOTTOMLEFT", scene.art, "BOTTOMLEFT", left, row * scene.unit)
end

local function fillRect(scene, t, x, row, columns, rows)
  put(scene, t, x, row)
  t:SetSize(columns * scene.unit, rows * scene.unit)
  t:Show()
end

local function drawNameTag(scene, tag, centre, row, columns)
  local left = math.floor(centre - columns / 2 + 0.5)
  local tail = math.floor(centre + 0.5)
  local bottom = row + NAME_TAG.tail
  local rows = NAME_TAG.rows
  fillRect(scene, tag.tailTip, tail, row, 1, 1)
  fillRect(scene, tag.tailWide, tail - 1, row + 1, 3, 1)
  fillRect(scene, tag.wide, left + 1, bottom, columns - 2, rows)
  fillRect(scene, tag.tall, left, bottom + 1, columns, rows - 2)
  fillRect(scene, tag.lip, left + 1, bottom + rows - 2, columns - 2, 1)
  return left + NAME_TAG.edge, bottom + NAME_TAG.edge
end

local function fontPixel(scene)
  local onePixel = Skin.screenPixel(scene.band)
  local perArtPixel = math.floor(scene.unit / onePixel + 0.5)
  return math.max(1, math.floor(perArtPixel / 2 + 0.5)) * onePixel, onePixel
end

local function sizeNameFont(scene, label)
  local grid = Skin.CAMP_NAME_GRID
  local size = grid and grid.line * fontPixel(scene) or select(2, Skin.fonts.campName:GetFont())
  if label.fontSize ~= size then
    local path, _, flags = Skin.fonts.campName:GetFont()
    label:SetFont(path, size, flags)
    label.fontSize = size
  end
end

local function snapDown(v, onePixel)
  return math.floor(v / onePixel) * onePixel
end

local function placeName(scene, label, column, row, columns)
  local unit, grid = scene.unit, Skin.CAMP_NAME_GRID
  local x, y = (scene.fire + column) * unit, row * unit
  local width, height = columns * unit, NAME_TAG.textRows * unit
  label:ClearAllPoints()
  if not grid then
    label:SetJustifyH("CENTER")
    label:SetPoint("BOTTOMLEFT", scene.art, "BOTTOMLEFT", x, y)
    label:SetSize(width, height)
    label:Show()
    return
  end
  local pixel, onePixel = fontPixel(scene)
  local dx = math.max(0, snapDown((width - label:GetUnboundedStringWidth()) / 2, onePixel))
  local dy = snapDown((height - grid.cap * pixel) / 2, onePixel) - grid.descent * pixel
  label:SetJustifyH("LEFT")
  label:SetJustifyV("BOTTOM")
  label:SetPoint("BOTTOMLEFT", scene.art, "BOTTOMLEFT", x + dx, y + dy)
  label:SetSize(width - dx, grid.line * pixel)
  label:Show()
end

local function hopping(scene, actor, late)
  local start = actor.pose ~= "asleep" and scene.hops[actor.memberId]
  local played = start and GetTime() - start - (late or 0) / FPS
  return played and played >= 0 and played < HOP_FOR and played or nil
end

local function playing(scene, kind, memberId, late)
  local now = GetTime() - (late or 0) / FPS
  for i = #scene.animations, 1, -1 do
    local animation = scene.animations[i]
    if animation.kind == kind and animation.memberId == memberId and animation.start <= now and now < animation.ends then
      return now - animation.start, animation
    end
  end
  return nil
end

local function bounced(f)
  return math.floor(f / BOUNCE_TICKS) % 2 == 0
end

local function celebrating(scene, actor, f, late)
  late = late or 0
  if hopping(scene, actor, late) then return true end
  if scene.view.prize == "feast" and ns.CampPrizes.hops(actor, f - late) then return true end
  local ding = playing(scene, "ding", actor.memberId, late)
  if ding and ding < STAR_RISES_FOR then return true end
  return (ding or playing(scene, "maxLevel", actor.memberId, late)) ~= nil and bounced(f - late)
end

local function markRow(scene, name, row)
  local rows = rowsOf(scene)
  if not rows then return row end
  return math.min(row, rows - Sheet.sprites[name][4])
end

local function drawAnimations(scene, parts, actor, f, row, top, away)
  local unit, x, id = scene.unit, actor.x, actor.memberId
  local ding, fish, death = playing(scene, "ding", id), playing(scene, "rareFind", id), playing(scene, "death", id)
  local quest = playing(scene, "quest", id)
  local smoke = death and death < SMOKE_FOR and death / SMOKE_FOR
  if fish then
    setSprite(parts.mark, "fish", unit)
    put(scene, parts.mark, x + FISH.x, markRow(scene, "fish", top + 1 + (bounced(f) and 1 or 0)))
  elseif ding then
    setSprite(parts.mark, "star", unit)
    put(scene, parts.mark, x + STAR.x,
      markRow(scene, "star", top + 1 + math.floor(math.min(1, ding / STAR_RISES_FOR) * STAR.rise)))
  elseif quest then
    setSprite(parts.mark, "quest", unit)
    put(scene, parts.mark, x + QUEST.x, markRow(scene, "quest", top + 1 + (bounced(f) and 1 or 0)))
  elseif smoke then
    setSprite(parts.mark, smoke < 0.5 and "smoke1" or "smoke2", unit)
    put(scene, parts.mark, x + SMOKE.x, top + SMOKE.row + math.floor(smoke * SMOKE.rise))
  elseif away then
    setSprite(parts.mark, "afk", unit)
    put(scene, parts.mark, x + AWAY.x, markRow(scene, "afk", top + AWAY.row + math.floor(f / AWAY.every) % 2))
  else
    parts.mark:Hide()
  end
  local marked = (fish or ding or quest or smoke or away) and true or false
  local alpha = smoke and f % 2 == 0 and 0.3 or 1
  parts.cloth:SetAlpha(alpha)
  parts.clothHead:SetAlpha(alpha)
  parts.skin:SetAlpha(alpha)
  parts.skinHead:SetAlpha(alpha)
  parts.head:SetAlpha(alpha)

  local burst = playing(scene, "maxLevel", id)
  if burst then
    burst = burst % BURST_EVERY / BURST_EVERY
    parts.burst = parts.burst or {}
    local reach = math.floor(burst * BURST.reach)
    for i, way in ipairs(BURST.ways) do
      local spark = parts.burst[i] or scene.texture("OVERLAY", 1)
      parts.burst[i] = spark
      setSprite(spark, burst < 0.6 and "spark" or "ember", unit)
      put(scene, spark, x + BURST.x + way[1] * reach, row + BURST.row + way[2] * reach)
    end
  elseif parts.burst then
    for _, spark in ipairs(parts.burst) do spark:Hide() end
  end
  return marked
end

local function drawAlt(scene, parts, actor, top)
  setSprite(parts.alt, "alt", scene.unit)
  put(scene, parts.alt, actor.x + ALT.x, markRow(scene, "alt", top + ALT.row))
end

local function partTop(part, row)
  return part and row + part[3] + Sheet.sprites[part[1]][4] or 0
end

local function placeBeside(scene, t, actor, name, x, row, mirrored)
  setSprite(t, name, scene.unit, mirrored)
  if mirrored then x = LAYOUT.seated - x - Sheet.sprites[name][3] end
  put(scene, t, actor.x + x, row)
end

local function posePart(scene, t, actor, part, row, name)
  placeBeside(scene, t, actor, name or part[1], part[2], row + part[3], part[4] and actor.x > 0 or false)
end

local function hideFishing(parts)
  parts.pond:Hide()
  parts.pondJoin:Hide()
  parts.ripple:Hide()
  parts.line:Hide()
  parts.leap:Hide()
end

local function pondCore(actor)
  local core = Sheet.fishing.core
  if actor.x > 0 then
    return actor.x + LAYOUT.seated - 1 - core[2], actor.x + LAYOUT.seated - 1 - core[1]
  end
  return actor.x + core[1], actor.x + core[2]
end

local function drawFishing(scene, parts, actor, f, row)
  local mirrored = actor.x > 0
  local fishing, leap = Sheet.fishing, FISHING.leap
  local ripple = math.floor(f / FISHING.rippleTicks) % (fishing.ripples + 1) + 1
  if ripple <= fishing.ripples then
    placeBeside(scene, parts.ripple, actor, "ripple" .. ripple, fishing.ripple.x, fishing.ripple.row, mirrored)
  else
    parts.ripple:Hide()
  end
  local dipped = math.floor(f / FISHING.bobTicks) % 2 + 1
  placeBeside(scene, parts.line, actor, "fishLine" .. dipped, fishing.line, row - ROW.seated, mirrored)
  local leapTick = (f + actor.x * leap.seed) % leap.every
  local at = leap.path[leapTick + 1]
  if at then
    local sprite = leap.sprites[math.floor(leapTick * #leap.sprites / #leap.path) + 1]
    placeBeside(scene, parts.leap, actor, sprite, at[1], at[2], mirrored)
  elseif leapTick < #leap.path + leap.splashTicks then
    placeBeside(scene, parts.leap, actor, "splash", leap.splash[1], leap.splash[2], mirrored)
  else
    parts.leap:Hide()
  end
  local from, to = pondCore(actor)
  local pond = take(scene.pondParts)
  pond.parts, pond.mirrored, pond.from, pond.to = parts, mirrored, from, to
  scene.ponds[#scene.ponds + 1] = pond
end

local function westFirst(a, b)
  return a.from < b.from
end

local function drawPonds(scene, f)
  local reach, unit = Sheet.fishing.reach, scene.unit
  local frame = "pond" .. (math.floor(f / FISHING.pondTicks) % Sheet.fishing.ponds + 1)
  table.sort(scene.ponds, westFirst)
  for i, pond in ipairs(scene.ponds) do
    local before, after = scene.ponds[i - 1], scene.ponds[i + 1]
    local joinsBefore = before ~= nil and before.to + 2 * reach >= pond.from
    local joinsAfter = after ~= nil and pond.to + 2 * reach >= after.from
    local left, right = pond.from - (joinsBefore and 0 or reach), pond.to + (joinsAfter and 0 or reach)
    local first = pond.mirrored and pond.to + reach - right or left - (pond.from - reach)
    setSlice(pond.parts.pond, frame, unit, first, right - left + 1, right - left + 1, pond.mirrored)
    put(scene, pond.parts.pond, left, 0)
    local gap = joinsAfter and after.from - pond.to - 1 or 0
    if gap > 0 then
      setSlice(pond.parts.pondJoin, "pondWater", unit, 0, 1, gap)
      put(scene, pond.parts.pondJoin, pond.to + 1, 0)
    else
      pond.parts.pondJoin:Hide()
    end
  end
end

local function hideWork(parts)
  for _, slot in ipairs(WORKING.overFigure) do parts[slot]:Hide() end
end

local function framesOf(actor)
  return actor.fight and Sheet.fighting[actor.fight] or Sheet.working[actor.pose]
end

local function poseOf(actor)
  if actor.fight and Sheet.fighting[actor.fight] then return FIGHT.pose end
  return POSE[actor.pose] or NONE
end

local function staggeredFrame(frames, actor, f)
  return frames[(f + math.floor(math.abs(actor.x) / WORKING.stagger)) % #frames + 1]
end

local function workFrame(actor, f)
  return staggeredFrame(framesOf(actor), actor, f)
end

local function drawWork(scene, parts, actor, frame, hop, crownLift)
  for _, slot in ipairs(WORKING.slots) do
    local part = frame[slot]
    if part and not (hop and WORKING.inHand[slot]) then
      local row = part[3]
      if slot == "crown" then row = markRow(scene, part[1], row + crownLift) end
      placeBeside(scene, parts[slot], actor, part[1], part[2], row, actor.x > 0)
    else
      parts[slot]:Hide()
    end
  end
  parts.fill:SetAlpha(FIGHT.fillAlpha)
end

local function turnedToFire(actor, holdingTool, seatedOrHopping, dead)
  if dead then return false end
  if holdingTool then return actor.x > 0 end
  return seatedOrHopping and actor.x < 0
end

local function bodyFor(work, hop, standing, held)
  if work and not hop then return work.body end
  if hop then return "hop" end
  return standing and (held or "hop") or "seated"
end

local function hideTorch(parts)
  parts.flame:Hide()
  parts.wisp:Hide()
  parts.torchGlowLow:Hide()
  parts.torchGlowHigh:Hide()
  for _, ember in ipairs(parts.torchEmbers) do ember:Hide() end
end

local function drawTorch(scene, parts, actor, f, row)
  local seat = math.floor(math.abs(actor.x) / TORCH.stagger)
  local name = "torchFlame" .. TORCH.frames[(f + seat) % #TORCH.frames + 1]
  placeBeside(scene, parts.flame, actor, name, TORCH.x, row + TORCH.row, false)
  local top = row + TORCH.row + Sheet.sprites[name][4]
  for i, ember in ipairs(parts.torchEmbers) do
    local rising = TORCH.embers[i]
    local phase = (f + seat * 3 + i * 5) % rising.every
    if phase < rising.rises then
      local sway = math.floor(math.sin(phase * 1.1 + i * 2 + seat) * 1.5 + 0.5)
      setSprite(ember, TORCH.emberTones[math.floor(phase * #TORCH.emberTones / rising.rises) + 1], scene.unit)
      put(scene, ember, actor.x + TORCH.column + sway, top + phase)
    else
      ember:Hide()
    end
  end
  local wisp = TORCH.wisp
  local phase = (f + seat * 2) % wisp.every
  if phase < wisp.rises then
    setSprite(parts.wisp, phase < wisp.rises / 2 and "wisp" or "wispFar", scene.unit)
    put(scene, parts.wisp, actor.x + TORCH.column + math.floor(math.sin(phase * 0.65 + seat) * (0.5 + phase * 0.25) + 0.5),
      top + wisp.above + phase)
  else
    parts.wisp:Hide()
  end
  local glow = TORCH.glow
  placeGlow(scene, parts.torchGlowLow, parts.torchGlowHigh, actor.x + TORCH.column + 0.5, row + TORCH.row, glow.reach,
    glow.alpha * glow.flicker[(f + seat) % #glow.flicker + 1])
  return top
end

local function restingBody(actor)
  local frames = framesOf(actor)
  return frames and frames[1].body or "seated"
end

local function headRow(row, body)
  return row + Sheet.sprites[body][4] - Sheet.sprites.seated[4]
end

local function hideExtras(parts)
  parts.tool:Hide()
  hideTorch(parts)
  hideWork(parts)
  hideFishing(parts)
  parts.back:Hide()
  parts.front:Hide()
  parts.mark:Hide()
  parts.alt:Hide()
  for _, z in ipairs(parts.sleep) do z:Hide() end
  if parts.burst then
    for _, spark in ipairs(parts.burst) do spark:Hide() end
  end
  for _, glint in ipairs(parts.cheer) do glint:Hide() end
  parts.cloth:SetAlpha(1)
  parts.clothHead:SetAlpha(1)
  parts.skin:SetAlpha(1)
  parts.skinHead:SetAlpha(1)
  parts.head:SetAlpha(1)
  parts.back:SetAlpha(1)
end

local function drawHat(scene, parts, actor, x, row, mirrored)
  local hat, hatX, hatBottom, hatTop = hatPlace(actor.hat, row)
  if not hat then
    parts.hat:Hide()
    return nil
  end
  if mirrored then hatX = LAYOUT.seated - hatX - Sheet.sprites[hat][3] end
  setSprite(parts.hat, hat, scene.unit, mirrored)
  put(scene, parts.hat, x + hatX, hatBottom)
  return hatTop
end

function Fireside.blinks(actor, f)
  return idleBeat(Fireside.blink, actor.x, f)
end

function Fireside.bobs(actor, f)
  return (f + actor.x * Fireside.bob.stagger) % Fireside.bob.every < Fireside.bob.ticks and 1 or 0
end

function Fireside.variant(actor)
  local art = actor.race and Sheet.races[actor.race]
  if not art then return "default" end
  if art.m or art.f then return actor.race .. "_" .. (actor.sex == "f" and "f" or "m") end
  return actor.race
end

function Fireside.lid(actor)
  if not actor.race then return Sheet.lidDefault end
  local art = Sheet.races[actor.race]
  return art and art.lid
end

function Fireside.fromTop(row, body, y)
  return row + Sheet.sprites[body][4] - 1 - y
end

function Fireside.hide(parts)
  parts.clothHead:Hide()
  parts.skinHead:Hide()
  for _, lid in ipairs(parts.lids) do lid:Hide() end
  for _, dot in ipairs(parts.rim) do dot:Hide() end
end

function Fireside.rimDraw(scene, parts, actor, x, row, body, bob, mirrored)
  local tables = Sheet.rim[body]
  local variant = tables and tables[Fireside.variant(actor)]
  local pixels = variant and variant[bob == 1 and "bob" or "rest"]
  if not pixels then return end
  local alpha = scene.view.phase == "day" and Fireside.rim.dayAlpha or Fireside.rim.alpha
  for i, pixel in ipairs(pixels) do
    local dot = parts.rim[i]
    if not dot then
      dot = scene.texture("ARTWORK", 3)
      parts.rim[i] = dot
    end
    setSprite(dot, Fireside.rim.sprite, scene.unit)
    local col = pixel[1]
    if mirrored then col = LAYOUT.seated - 1 - col end
    put(scene, dot, x + col, Fireside.fromTop(row, body, pixel[2]))
    dot:SetAlpha(alpha)
  end
end

function Fireside.lids(scene, parts, actor, x, row, bob)
  local lid = Fireside.lid(actor)
  if not lid then return end
  if parts.lidColor ~= lid then
    for _, t in ipairs(parts.lids) do t:SetColorTexture(lid[1], lid[2], lid[3], 1) end
    parts.lidColor = lid
  end
  local y = Fireside.fromTop(row, "seated", Fireside.eyeRow + bob)
  for i, t in ipairs(parts.lids) do
    t:SetSize(scene.unit, scene.unit)
    put(scene, t, x + Fireside.eyes[i], y)
    t:Show()
  end
end

function Prize.drawHat(scene, parts, x, row)
  if scene.view.prize ~= "hats" then
    parts.party:Hide()
    return nil
  end
  setSprite(parts.party, "partyHat", scene.unit)
  put(scene, parts.party, x, row)
  return row + Sheet.sprites.partyHat[4]
end

function Prize.hatRow(actor, row)
  return row + Sheet.sprites.seated[4] - Prize.hat.sunk + (actor.hat and Prize.hat.overHat or 0)
end

local function drawHeadAndHat(scene, parts, actor, x, row, body, mirrored)
  local head, headX, headBottom, headTop = headPlace(actor.race, actor.sex, body, row, mirrored)
  if head then
    setSprite(parts.head, head, scene.unit, mirrored)
    put(scene, parts.head, x + headX, headBottom)
  else
    parts.head:Hide()
  end
  local hatTop = drawHat(scene, parts, actor, x, row, mirrored)
  local partyTop = Prize.drawHat(scene, parts, x + (mirrored and Prize.hat.mirroredX or Prize.hat.x), Prize.hatRow(actor, row))
  hatTop = partyTop and math.max(hatTop or 0, partyTop) or hatTop
  local raised = head and headTop > row + Sheet.sprites.seated[4] and headTop
  if not raised then return hatTop end
  return math.max(hatTop or raised, raised)
end

local function hideHeadAndHat(parts)
  parts.head:Hide()
  parts.hat:Hide()
  parts.party:Hide()
end

local function drawArrival(scene, parts, actor, f, played)
  local unit, x = scene.unit, actor.x
  local pose = POSE[actor.pose] or NONE
  if pose.standing or pose.lift or actor.pose == "asleep" then
    parts.seat:Hide()
  else
    setSprite(parts.seat, "seat", unit)
    put(scene, parts.seat, x + OFFSET.seat, ROW.seat)
  end
  hideExtras(parts)
  local fromRight = actor.x > 0
  local frame = math.floor(f / WALK_STEP) % 2 + 1
  local walking = played ~= nil and played < WALK_FOR
  if walking then
    local edge = fromRight and scene.view.columns - scene.fire or -scene.fire - actor.width
    x = math.floor(edge + (actor.x - edge) * played / WALK_FOR + 0.5)
  end
  local sprite = walking and "walk" or "wave"
  local body = sprite .. frame
  setSprite(parts.cloth, sprite .. "Cloth" .. frame, unit, fromRight)
  setSprite(parts.skin, skinOf(body, actor.race), unit, fromRight)
  put(scene, parts.cloth, x, ROW.standing)
  put(scene, parts.skin, x, ROW.standing)
  local headTop = drawHeadAndHat(scene, parts, actor, x, ROW.standing, body, fromRight)
  local top = ROW.standing + Sheet.sprites.seated[4]
  if not walking then
    setSprite(parts.mark, "hi", unit)
    put(scene, parts.mark, x + HI.x, markRow(scene, "hi", top + HI.row + (headTop and HAT.markLift or 0)))
  end
  return x, top, headTop
end

function Prize.drawFormHat(scene, parts, hat, left, body, mirrored)
  local width = Sheet.sprites.partyHat[3]
  return Prize.drawHat(scene, parts, left + (mirrored and body[3] - hat.x - width or hat.x),
    ROW.standing + body[4] - hat.top - 1)
end

local function drawForm(scene, parts, actor, f)
  local form, unit = FORM[actor.form], scene.unit
  local seed = math.abs(actor.x)
  local right = actor.x > 0
  local x, mirrored = actor.x, right
  local name, glow
  local clawing, hat = false, form.hat
  if form.trot then
    local step = math.floor(f / TROT.step)
    local p = (step + seed) % (TROT.span * 2)
    local outward = p < TROT.span
    local off = outward and p or TROT.span * 2 - p
    x = right and x + off or x - off
    mirrored = right ~= outward
    local stride = form.trot[(f + seed * TROT.step) % #form.trot + 1]
    name, glow = stride.sprite, stride.glow
  else
    local phase = (f + seed * 9) % SWIPE.every
    if form.swipe and phase < SWIPE.rear + SWIPE.swipe + SWIPE.after then
      clawing = phase >= SWIPE.rear and phase < SWIPE.rear + SWIPE.swipe
      name, hat = clawing and "bearSwipe" or "bearRear", form.rearingHat
    else
      local frames = form.horde and scene.horde and form.horde or form.idle
      local beat
      if form.breathe then
        beat = math.floor((f + seed) / BREATHE_TICKS) % 2
      else
        beat = (f + seed) % BLINK.every < BLINK.ticks and 1 or 0
      end
      name = frames[beat + 1]
    end
  end
  local s = Sheet.sprites[name]
  local left = x + math.floor(LAYOUT.seated / 2) - math.floor(s[3] / 2)
  left = math.max(-scene.fire, math.min(scene.view.columns - scene.fire - s[3], left))
  setSprite(parts.skin, name, unit, mirrored)
  put(scene, parts.skin, left, ROW.standing)
  if glow then
    local pulse = f % PULSE.every < PULSE.ticks
    setSprite(parts.back, glow, unit, mirrored)
    put(scene, parts.back, left - 1, ROW.standing - 1)
    parts.back:SetAlpha(pulse and GHOST.pulseGlow or GHOST.glow)
    parts.skin:SetAlpha(pulse and GHOST.pulseAlpha or GHOST.alpha)
  end
  if clawing then
    local claws = Sheet.sprites.bearClaws
    setSprite(parts.front, "bearClaws", unit, mirrored)
    put(scene, parts.front, mirrored and left + s[3] - CLAWS.x - claws[3] or left + CLAWS.x,
      ROW.standing + s[4] - CLAWS.row - claws[4])
  end
  return math.max(ROW.standing + s[4], Prize.drawFormHat(scene, parts, hat, left, s, mirrored) or 0)
end

local function drawPuff(scene, parts, actor)
  local played, animation = playing(scene, "shift", actor.memberId)
  if not played then
    parts.puff:Hide()
    return
  end
  local age = math.floor(played * FPS)
  local name = animation.puff .. (age % 2 + 1)
  setSprite(parts.puff, name, scene.unit)
  put(scene, parts.puff, actor.x + math.floor(LAYOUT.seated / 2) - math.floor(Sheet.sprites[name][3] / 2),
    ROW.standing + PUFF.row)
  parts.puff:SetAlpha(age >= PUFF.solid and PUFF.fade or 1)
end

local function drawCheer(scene, parts, actor, top, played)
  local step = played and math.floor(played * FPS) + 1
  local color = step and CHEER_BURST.colors[step]
  local furthest = math.floor(1 + (#CHEER_BURST.colors - 1) * CHEER_BURST.reach + 0.5)
  local centre = top + CHEER_BURST.row
  local rows = rowsOf(scene)
  if rows then centre = math.min(centre, rows - 1 - furthest) end
  for i, way in ipairs(CHEER_BURST.ways) do
    local glint = parts.cheer[i]
    if color then
      glint = glint or scene.texture("OVERLAY", 1)
      parts.cheer[i] = glint
      local reach = 1 + (step - 1) * CHEER_BURST.reach
      setSprite(glint, color, scene.unit)
      glint:SetAlpha(step == #CHEER_BURST.colors and CHEER_BURST.fade or 1)
      put(scene, glint, actor.x + math.floor(CHEER_BURST.x + way[1] * reach + 0.5),
        centre + math.floor(way[2] * reach + 0.5))
    elseif glint then
      glint:Hide()
    end
  end
end

local function petComingBack(scene, actor)
  local back = actor.you and scene.petBack and GetTime() - scene.petBack
  if not back or back >= HOP_FOR then return nil end
  return back < 0 and "napping" or "hopping"
end

local function drawPet(scene, parts, actor, f, hidden)
  local pet = actor.pet and Sheet.pets[actor.pet.key]
  local back = petComingBack(scene, actor)
  if not pet or hidden or back == "napping" then
    parts.pet:Hide()
    return
  end
  local asleep = actor.pose == "asleep"
  local name = asleep and pet.asleep or idleBeat(PET_IDLE, actor.pet.x, f) and pet.idle or pet.awake
  local mirrored = actor.pet.x > actor.x
  local width = Sheet.sprites[name][3]
  local x = mirrored and actor.pet.x or actor.pet.x + LAYOUT.pet - width
  local hops = back == "hopping" or not asleep and celebrating(scene, actor, f, PET_HOP_LATE)
  local lift = hops and ROW.hop - ROW.seated or 0
  setSprite(parts.pet, name, scene.unit, mirrored)
  put(scene, parts.pet, x, ROW.pet + lift)
end

local function labelName(scene, label, actor)
  if scene.gains then
    if not actor.gained then return false end
    label:SetText(actor.gained)
    Skin.color(label, actor.highlight and Skin.GOLD or Skin.ONLINE)
  else
    if not (scene.names and actor.label) then return false end
    label:SetText(actor.label)
    label:SetTextColor(Skin.classColor(actor.classFilename))
  end
  return true
end

local function drawName(scene, parts, actor, centre, row)
  local label = parts.label
  if not labelName(scene, label, actor) then
    label:Hide()
    hideParts(parts.tag)
    return nil
  end
  sizeNameFont(scene, label)
  local wanted = math.ceil(label:GetUnboundedStringWidth() / scene.unit) + 2 * (NAME_TAG.sidePadding + NAME_TAG.edge)
  local columns = math.max(2 * NAME_TAG.edge + 1, math.min(wanted, actor.labelWidth or actor.width))
  local textColumn, textRow = drawNameTag(scene, parts.tag, centre, row, columns)
  placeName(scene, label, textColumn, textRow, columns - 2 * NAME_TAG.edge)
  return columns
end

local function nameRow(scene, top)
  return math.min(top + LABEL_GAP, rowsOf(scene) - NAME_ROWS)
end

local function restingTop(actor)
  if actor.pose == "asleep" then return ROW.asleep + Sheet.sprites.asleep[4] + SLEEP[3].row + Sheet.sprites.sleep3[4] end
  local pose = poseOf(actor)
  local row = (pose.standing and ROW.standing or ROW.seated) + (pose.lift or 0)
  local body = restingBody(actor)
  local _, _, _, hatTop = hatPlace(actor.hat, headRow(row, body))
  local _, _, _, headTop = headPlace(actor.race, actor.sex, body, headRow(row, body))
  return math.max(row + Sheet.sprites[body][4], hatTop or 0, headTop or 0)
end

local function drawActor(scene, parts, actor, f)
  local x = actor.x
  local top, headTop
  local belowSeated = 0
  local walkedIn = playing(scene, "arrive", actor.memberId)
  if actor.pose == "asleep" and walkedIn and walkedIn >= WALK_FOR then walkedIn = nil end
  local welcomed = not walkedIn and actor.pose ~= "asleep" and playing(scene, "welcome", actor.memberId) ~= nil
  local dead = actor.pose ~= "asleep" and playing(scene, "death", actor.memberId) ~= nil
  parts.snow:Hide()
  Fireside.hide(parts)
  parts.hat:SetAlpha(1)
  parts.party:SetAlpha(1)
  parts.head:SetAlpha(1)
  parts.pet:SetAlpha(1)
  parts.alt:SetAlpha(1)
  drawPet(scene, parts, actor, f, dead or actor.form ~= nil or (walkedIn and walkedIn < WALK_FOR))
  if walkedIn or welcomed then
    x, top, headTop = drawArrival(scene, parts, actor, f, walkedIn)
  elseif actor.form and not playing(scene, "death", actor.memberId) then
    parts.seat:Hide()
    parts.cloth:Hide()
    hideHeadAndHat(parts)
    hideExtras(parts)
    top = drawForm(scene, parts, actor, f)
    local alpha = parts.skin:GetAlpha()
    if drawAnimations(scene, parts, actor, f, ROW.standing, top) or not actor.onAlt then
      parts.alt:Hide()
    else
      drawAlt(scene, parts, actor, top)
    end
    parts.skin:SetAlpha(alpha)
  elseif actor.pose ~= "asleep" then
    local pose = not dead and poseOf(actor) or NONE
    local mount = scene.horde and pose.horde or pose
    local standing = pose.standing == true
    local hop = not dead and celebrating(scene, actor, f)
    local frames = not dead and framesOf(actor)
    local work = frames and workFrame(actor, f)
    local moved = work and not hop and work.dx or 0
    x = x + (x > 0 and -moved or moved)
    local beat = mount.beat and staggeredFrame(mount.beat, actor, f)
    local row = (standing and ROW.standing or ROW.seated) + (pose.lift or 0) + (hop and ROW.hop - ROW.seated or 0)
      + (work and not hop and work.lift or 0) + (beat and beat.rise or 0)
    if standing or pose.lift then
      parts.seat:Hide()
    else
      setSprite(parts.seat, "seat", scene.unit)
      put(scene, parts.seat, x + OFFSET.seat, ROW.seat)
    end
    parts.back:SetAlpha(1)
    local body = bodyFor(work, hop, standing, pose.body)
    if dead then body = "skeleton" end
    local mirrored = turnedToFire(actor, work and standing and not hop, hop or not standing, dead)
    local cheering = playing(scene, "ding", actor.memberId) or playing(scene, "maxLevel", actor.memberId)
    local idle = not dead and not standing and not hop and not cheering and body == "seated"
    local bob = idle and Fireside.bobs(actor, f) or 0
    if dead then
      parts.cloth:Hide()
      setSprite(parts.skin, body, scene.unit)
      put(scene, parts.skin, x, row)
    elseif bob == 1 then
      local clothName, skinName = body .. "Cloth", skinOf(body, actor.race)
      Fireside.rows(parts.cloth, clothName, scene.unit, Fireside.bob.head + 1, Fireside.bob.torso, mirrored)
      Fireside.rows(parts.skin, skinName, scene.unit, Fireside.bob.head + 1, Fireside.bob.torso, mirrored)
      put(scene, parts.cloth, x, row)
      put(scene, parts.skin, x, row)
      Fireside.rows(parts.clothHead, clothName, scene.unit, 0, Fireside.bob.head, mirrored)
      Fireside.rows(parts.skinHead, skinName, scene.unit, 0, Fireside.bob.head, mirrored)
      put(scene, parts.clothHead, x, row + Fireside.bob.head)
      put(scene, parts.skinHead, x, row + Fireside.bob.head)
    else
      setSprite(parts.cloth, body .. "Cloth", scene.unit, mirrored)
      setSprite(parts.skin, skinOf(body, actor.race), scene.unit, mirrored)
      put(scene, parts.cloth, x, row)
      put(scene, parts.skin, x, row)
    end
    belowSeated = Sheet.sprites.seated[4] - Sheet.sprites[body][4]
    if dead then
      hideHeadAndHat(parts)
    else
      headTop = drawHeadAndHat(scene, parts, actor, x, headRow(row, body) - bob, body, mirrored)
      if headTop then headTop = headTop + bob end
      if not standing then Fireside.rimDraw(scene, parts, actor, x, row, body, bob, mirrored) end
      if idle and Fireside.blinks(actor, f) then Fireside.lids(scene, parts, actor, x, row, bob) end
    end
    for _, z in ipairs(parts.sleep) do z:Hide() end
    top = row + Sheet.sprites[body][4]
    local markTop = top + (headTop and HAT.markLift or 0)
    if pose.tool then posePart(scene, parts.tool, actor, pose.tool, row) else parts.tool:Hide() end
    local torchTop = 0
    if pose.torch then torchTop = drawTorch(scene, parts, actor, f, row) else hideTorch(parts) end
    if pose.pond then drawFishing(scene, parts, actor, f, row) else hideFishing(parts) end
    if mount.back then
      posePart(scene, parts.back, actor, mount.back, row)
    else
      parts.back:Hide()
    end
    local front = beat and beat.wing or mount.front
    if front then
      posePart(scene, parts.front, actor, front, row)
    else
      parts.front:Hide()
    end
    local crownLift = (headTop or top) - FIGHT.headTop
    if work then drawWork(scene, parts, actor, work, hop, crownLift) else hideWork(parts) end
    drawCheer(scene, parts, actor, top, not dead and hopping(scene, actor))
    local marked = drawAnimations(scene, parts, actor, f, row, markTop, pose.away)
    if actor.onAlt and not dead and not marked then
      drawAlt(scene, parts, actor, math.max(markTop, partTop(pose.tool, row) - ALT.row, partTop(mount.back, row) - ALT.row,
        torchTop - ALT.row,
        (work and HELD_TOP[frames] or 0) - ALT.row, (work and CROWN_TOP[frames] or 0) + crownLift - ALT.row))
    else
      parts.alt:Hide()
    end
    local fade = work and not hop and work.alpha
    if fade then
      for _, part in ipairs({ parts.cloth, parts.clothHead, parts.skin, parts.skinHead, parts.head, parts.hat, parts.party,
        parts.pet, parts.alt }) do
        part:SetAlpha(part:GetAlpha() * fade)
      end
    end
  else
    parts.seat:Hide()
    hideHeadAndHat(parts)
    hideExtras(parts)
    local breath = BREATH.frames[math.floor((f + actor.x * BREATH.stagger) / BREATH.ticks) % #BREATH.frames + 1]
    setSprite(parts.cloth, "asleepCloth" .. breath, scene.unit)
    setSprite(parts.skin, skinOf("asleep" .. breath, actor.race), scene.unit)
    put(scene, parts.cloth, x, ROW.asleep)
    put(scene, parts.skin, x, ROW.asleep)
    Prize.drawHat(scene, parts, x + Prize.hat.asleep.x, Prize.hat.asleep.row)
    local bed = ROW.asleep + Sheet.sprites.asleep[4]
    if seasonArt(scene.view).snow then
      setSprite(parts.snow, "bedSnow" .. breath, scene.unit)
      put(scene, parts.snow, x + Sheet.winter.bedSnow, bed - 1)
    end
    local shown = math.floor(f / SLEEP_STEP) % 5
    shown = shown == 4 and 0 or math.min(shown + 1, 3)
    for i, z in ipairs(parts.sleep) do
      if i <= shown then
        setSprite(z, "sleep" .. i, scene.unit)
        put(scene, z, x + SLEEP[i].x, bed + SLEEP[i].row)
      else
        z:Hide()
      end
    end
    top = bed + SLEEP[3].row + Sheet.sprites.sleep3[4]
    if actor.onAlt then drawAlt(scene, parts, actor, top) end
  end
  tint(parts.cloth, actor.classFilename)
  tint(parts.clothHead, actor.classFilename)
  drawPuff(scene, parts, actor)

  local centre = x + actor.width / 2
  local drawnTop = math.max(top, headTop or top)
  local labelRow = nameRow(scene, drawnTop)
  local columns = drawName(scene, parts, actor, centre, labelRow)
  local halfName = (columns or actor.width) / 2
  local span = take(scene.nameSpans)
  span.left = math.min(x - 1, centre - halfName)
  span.right = math.max(x + actor.width, centre + halfName)
  span.top = labelRow + NAME_ROWS
  if columns then
    local settledTop = actor.form and drawnTop or restingTop(actor)
    scene.namesReach = math.max(scene.namesReach, nameRow(scene, settledTop) + NAME_ROWS)
  end

  if actor.spark then
    setSprite(parts.spark, "spark", scene.unit)
    local upright = actor.pose ~= "asleep"
    local lift = upright and not (walkedIn or welcomed) and celebrating(scene, actor, f) and ROW.hop - ROW.seated or 0
    put(scene, parts.spark, x + (upright and OFFSET.seatedSpark or OFFSET.asleepSpark),
      (upright and SPARK_ROW.seated - belowSeated or SPARK_ROW.asleep) + lift)
  else
    parts.spark:Hide()
  end
end

local function lanternLog(x)
  return x > 0 and x + LANTERN_SEAT.rightLog or x + LANTERN_SEAT.leftLog
end

local function drawGlow(scene, parts, x, mirrored, lit)
  if not lit then
    parts.glowLow:Hide()
    parts.glowHigh:Hide()
    return
  end
  local glow = LANTERN_SEAT.glow
  placeGlow(scene, parts.glowLow, parts.glowHigh, x + (mirrored and glow.mirroredColumn or glow.column) + 0.5, glow.row,
    glow.reach, glow.alpha)
end

local function hidePetMarks(parts)
  parts.mark:Hide()
  for _, glint in ipairs(parts.cheer) do glint:Hide() end
end

local function drawLanternSeat(scene, parts, seat, alpha)
  local unit, right = scene.unit, seat.x > 0
  hidePetMarks(parts)
  local log = lanternLog(seat.x)
  setSprite(parts.seat, "seat", unit)
  put(scene, parts.seat, log, ROW.seat)
  local post = seat.x + (right and LANTERN_SEAT.rightPost or LANTERN_SEAT.leftPost)
  setSprite(parts.post, "lanternPost", unit, right)
  put(scene, parts.post, post, ROW.seat)
  parts.seat:SetAlpha(alpha)
  parts.post:SetAlpha(alpha)
  drawGlow(scene, parts, post, right, alpha == 1 and scene.view.phase ~= "day")
  local pet = seat.pet and Sheet.pets[seat.pet]
  if pet then
    setSprite(parts.pet, pet.asleep, unit, not right)
    put(scene, parts.pet, log + LANTERN_SEAT.pet, ROW.seat + Sheet.sprites.seat[4])
  else
    parts.pet:Hide()
  end
end

local function seatPetSpot(seat)
  return lanternLog(seat.x) + LANTERN_SEAT.pet, ROW.seat + Sheet.sprites.seat[4]
end

local function strayWalk(scene)
  local played = scene.strayWalk and GetTime() - scene.strayWalk
  return played and played < WALK_FOR and played or nil
end

local function playingCue(scene)
  local cue = scene.petCue
  local played = cue and GetTime() - cue.start
  if not played or played >= PET_CUE_FOR[cue.kind] then return nil end
  return cue.kind, played
end

local function drawStrayWalk(scene, parts, seat, pet, f, played)
  local fromRight = seat.x > 0
  local x = seatPetSpot(seat)
  local edge = fromRight and scene.view.columns - scene.fire or -scene.fire - LAYOUT.pet
  local name = math.floor(f / WALK_STEP) % 2 == 0 and pet.awake or pet.idle
  setSprite(parts.pet, name, scene.unit, fromRight)
  put(scene, parts.pet, math.floor(edge + (x - edge) * played / WALK_FOR + 0.5), ROW.pet)
end

local function drawPetMark(scene, parts, kind, x, top, f)
  local sprite = kind == "fish" and "fish" or "star"
  setSprite(parts.mark, sprite, scene.unit)
  put(scene, parts.mark, x + PET_MARK.x, markRow(scene, sprite, top + PET_MARK.row + (bounced(f) and 1 or 0)))
end

local function drawSeatPet(scene, parts, seat, f)
  local pet = seat.pet and Sheet.pets[seat.pet]
  if not pet then return end
  local walking = seat.stray and strayWalk(scene)
  if walking then
    drawStrayWalk(scene, parts, seat, pet, f, walking)
    return
  end
  local kind, played = playingCue(scene)
  if not (kind or seat.watching) then return end
  local x, row = seatPetSpot(seat)
  local faces = seat.faces or (seat.x > 0 and -1 or 1)
  local name = not seat.watching and idleBeat(PET_IDLE, seat.x, f) and pet.idle or pet.awake
  local lift = 0
  if kind == "hop" then
    lift = ROW.hop - ROW.seated
  elseif kind then
    lift = bounced(f) and 1 or 0
  end
  setSprite(parts.pet, name, scene.unit, faces < 0)
  put(scene, parts.pet, x, row + lift)
  local top = row + lift + Sheet.sprites[name][4]
  if kind == "hop" then
    local spot = scene.cheerSpot
    spot.x = x
    drawCheer(scene, parts, spot, top, played)
  elseif kind then
    drawPetMark(scene, parts, kind, x, top, f)
  end
end

local function strayHit(scene)
  local hit = CreateFrame("Button", nil, scene.art)
  hit:SetFrameLevel(scene.art:GetFrameLevel() + 5)
  hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  hit:SetScript("OnEnter", function(self)
    local stray = scene.view and scene.view.stray
    if not stray then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    ns.StrayPet.addTooltip(stray)
    GameTooltip:Show()
  end)
  hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
  hit:SetScript("OnClick", function(_, button)
    if not (scene.view and scene.view.stray) then return end
    GameTooltip:Hide()
    ns.StrayPet.click(button)
  end)
  return hit
end

local function straySpot(scene)
  local view = scene.view
  if not (view and view.stray) or strayWalk(scene) then return nil end
  for _, seat in ipairs(view.lanternSeats or NONE) do
    if seat.stray then
      local x, row = seatPetSpot(seat)
      return x, row
    end
  end
  return nil
end

local function placeStrayHit(scene)
  if not scene.lanternHits then return end
  local x, row = straySpot(scene)
  if not x then
    if scene.strayHit then scene.strayHit:Hide() end
    return
  end
  scene.strayHit = scene.strayHit or strayHit(scene)
  local hit = scene.strayHit
  hit:SetSize(LAYOUT.pet * scene.unit, Sheet.sprites.lanternPost[4] * scene.unit)
  hit:ClearAllPoints()
  hit:SetPoint("BOTTOMLEFT", scene.art, "BOTTOMLEFT", (scene.fire + x) * scene.unit, row * scene.unit)
  hit:Show()
end

local function drawMourner(scene)
  local mourner = scene.view.mourner
  local pet = mourner and Sheet.pets[mourner.key]
  if not pet then
    scene.mourner:Hide()
    return
  end
  local width = Sheet.sprites[pet.asleep][3]
  local right = mourner.x > 0
  setSprite(scene.mourner, pet.asleep, scene.unit, not right)
  put(scene, scene.mourner, right and mourner.x or mourner.x + LAYOUT.pet - width, ROW.pet)
end

local function lanternHit(scene)
  local hit = CreateFrame("Button", nil, scene.art)
  hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  hit:SetScript("OnEnter", function(self)
    local saved = scene.view and scene.view.saved
    if not saved then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    ns.LanternSeats.addTooltip(saved)
    GameTooltip:Show()
  end)
  hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
  hit:SetScript("OnClick", function(_, button)
    local saved = scene.view and scene.view.saved
    if not saved then return end
    GameTooltip:Hide()
    ns.LanternSeats.click(saved, button)
  end)
  return hit
end

local function placeHit(scene, parts, seat)
  if not scene.lanternHits then return end
  parts.hit = parts.hit or lanternHit(scene)
  parts.hit:SetSize(LAYOUT.lantern * scene.unit, Sheet.sprites.lanternPost[4] * scene.unit)
  parts.hit:ClearAllPoints()
  parts.hit:SetPoint("BOTTOMLEFT", scene.art, "BOTTOMLEFT", (scene.fire + seat.x) * scene.unit, ROW.seat * scene.unit)
  parts.hit:Show()
end

local function drawLanternSeats(scene, f)
  scene.lanternSeatParts.used = 0
  for _, seat in ipairs(scene.view.lanternSeats or NONE) do
    local parts = take(scene.lanternSeatParts)
    parts.puff:Hide()
    drawLanternSeat(scene, parts, seat, 1)
    drawSeatPet(scene, parts, seat, f)
    placeHit(scene, parts, seat)
  end
  placeStrayHit(scene)
  drawMourner(scene)
  local now = GetTime()
  for i = #scene.smokes, 1, -1 do
    local smoke = scene.smokes[i]
    local played = now - smoke.start
    if played >= (smoke.puff and SMOKE_FOR or 0) then
      table.remove(scene.smokes, i)
    else
      local parts = take(scene.lanternSeatParts)
      if parts.hit then parts.hit:Hide() end
      local rising = played >= 0 and played / SMOKE_FOR
      local spot = smoke
      if rising then
        spot = scene.smokeSpot
        spot.x = smoke.x
      end
      drawLanternSeat(scene, parts, spot, rising and 1 - rising or 1)
      if rising then
        setSprite(parts.puff, rising < 0.5 and "smoke1" or "smoke2", scene.unit)
        put(scene, parts.puff, lanternLog(smoke.x) + SMOKE_SEAT.puff,
          ROW.seat + SMOKE_SEAT.row + math.floor(rising * SMOKE.rise))
      else
        parts.puff:Hide()
      end
    end
  end
  hideRest(scene.lanternSeatParts)
end

local function drawBloom(scene, parts, grave, played)
  local unit, tick = scene.unit, math.floor(played * FPS)
  local x = grave.x + OFFSET.flower
  local rows = Sheet.sprites.flower[4]
  setSpriteBottom(parts.flower, "flower", unit, math.min(rows, 1 + math.floor(tick / BLOOM.step)))
  put(scene, parts.flower, x, ROW.flower)
  local after = tick - math.ceil((rows - 1) * BLOOM.step) - 1
  for i, petal in ipairs(parts.petals) do
    local at, t = BLOOM.petals[i], after - (i - 1)
    if t >= 0 then
      local sway = (t + i - 1) % 2 == 0 and 0 or (i == 1 and -1 or 1)
      setSprite(petal, "petal", unit)
      petal:SetAlpha(t < BLOOM.solid and 1 or BLOOM.fade)
      put(scene, petal, x + at[1] + sway, ROW.flower + at[2] + t)
    else
      petal:Hide()
    end
  end
end

local function noise(seed)
  local x = math.sin(seed * 127.1) * 43758.5453
  return x - math.floor(x)
end

local function flakeCount(columns)
  local wider = (FLAKES.most - FLAKES.fewest) * (columns - LAYOUT.minColumns) / (LAYOUT.maxColumns - LAYOUT.minColumns)
  return math.max(FLAKES.fewest, math.min(FLAKES.most, FLAKES.fewest + math.floor(wider)))
end

local function drawFlakes(scene, f, falling)
  local columns, rows = scene.view.columns, rowsOf(scene)
  local count = falling and flakeCount(columns) or 0
  local step = math.floor(f / FLAKES.every)
  for i, flake in ipairs(scene.flakes) do
    local column = math.floor(noise(FLAKES.seed + i * 7.3) * columns) + math.floor((step + i * 3) / FLAKES.drift)
    local x = column % columns - scene.fire
    local row = rows - 1 - (math.floor(noise(FLAKES.seed + i * 3.1 + 40) * rows) + step) % rows
    local onFire = math.abs(x) <= FLAKES.fireReach and row >= ROW.logs and row <= ROW.fire + FLAKES.flameRows
    if i <= count and not onFire then
      setSprite(flake, i % FLAKES.farEvery == 0 and "snowflakeFar" or "snowflake", scene.unit)
      put(scene, flake, x, row)
    else
      flake:Hide()
    end
  end
end

local function drawTentSeason(scene, f, art)
  local tent = scene.view.tent
  local s = Sheet.sprites.tent
  local mirrored = tent and tent.x > 0
  local x = tent and tent.x + math.floor((LAYOUT.tent - s[3]) / 2)
  if tent and art.snow then
    setSprite(scene.tentSnow, "tentSnow", scene.unit, mirrored)
    put(scene, scene.tentSnow, x, ROW.tent)
  else
    scene.tentSnow:Hide()
  end
  local lights = tent and art.lights and art.lights.tentLights or NONE
  local flashing = #lights > 0 and TWINKLE.order[math.floor(f / TWINKLE.every) % #lights + 1]
  for i, light in ipairs(scene.tentLights) do
    local at = lights[i]
    if at then
      local lit = i == flashing and f % TWINKLE.every < TWINKLE.flash
      setSprite(light, lit and "glint" or "light" .. ((i - 1) % art.lights.lights + 1), scene.unit)
      put(scene, light, x + (mirrored and s[3] - 1 - at[1] or at[1]), ROW.tent + at[2])
    else
      light:Hide()
    end
  end
end

local function randomIn(range)
  return range[1] + math.random() * (range[2] - range[1])
end

local function comesRound(scene, key, every, lasts, on)
  if not on then return false end
  local now = GetTime()
  scene.nextAt[key] = scene.nextAt[key] or now + randomIn(every)
  if now < scene.nextAt[key] then return false end
  scene.nextAt[key] = now + lasts + randomIn(every)
  return true
end

local function drawBats(scene, f, flying)
  local now = GetTime()
  if comesRound(scene, "bats", BATS.every, BATS.crossing, flying) then
    scene.batPass = { start = now, two = math.random() < 0.5, rightward = math.random() < 0.5 }
  end
  local pass = flying and scene.batPass
  local columns, rows = scene.view.columns, rowsOf(scene)
  for i, bat in ipairs(scene.bats) do
    local crossed = pass and (i == 1 or pass.two) and (now - pass.start - (i - 1) * BATS.late / FPS) / BATS.crossing
    if crossed and crossed >= 0 and crossed <= 1 then
      local span = columns + 2 * BATS.margin
      local column = pass.rightward and crossed * span - BATS.margin or columns + BATS.margin - crossed * span
      local bob = math.floor(math.sin(crossed * math.pi * BATS.waves) * BATS.bob + 0.5)
      local name = "bat" .. (f % 2 + 1)
      setSprite(bat, name, scene.unit, not pass.rightward)
      put(scene, bat, math.floor(column) - scene.fire - math.floor(Sheet.sprites[name][3] / 2),
        rows - BATS.below - (i - 1) * BATS.drop + bob)
    else
      bat:Hide()
    end
  end
end

local function drawFirework(scene, launching)
  local now = GetTime()
  if comesRound(scene, "firework", FIREWORK.every, FIREWORK.rocket + BURST_EVERY, launching) then
    scene.fireworkStart = now
  end
  local played = launching and scene.fireworkStart and now - scene.fireworkStart
  local rows = rowsOf(scene)
  local high = math.max(FIREWORK.lowest, rows - FIREWORK.headroom)
  local rising = played and played < FIREWORK.rocket
  if rising then
    local row = FIREWORK.from + math.floor((high - FIREWORK.from) * played / FIREWORK.rocket)
    setSprite(scene.rocket[1], "glint", scene.unit)
    put(scene, scene.rocket[1], 0, row)
    setSprite(scene.rocket[2], "emberWarm", scene.unit)
    put(scene, scene.rocket[2], 0, row - 1)
  else
    for _, t in ipairs(scene.rocket) do t:Hide() end
  end
  local burst = played and not rising and (played - FIREWORK.rocket) / BURST_EVERY
  if not burst or burst >= 1 then
    for _, spark in ipairs(scene.fireworkSparks) do spark:Hide() end
    return
  end
  local reach = math.floor(burst * math.min(BURST.reach, rows - FIREWORK.edge - high))
  for i, way in ipairs(BURST.ways) do
    local spark = scene.fireworkSparks[i]
    local red = i % 2 == 1
    local lit = burst < 0.6
    local name = lit and (red and "sparkRed" or "spark") or (red and "emberCool" or "ember")
    local centre = lit and FIREWORK.spark or 0
    setSprite(spark, name, scene.unit)
    put(scene, spark, way[1] * reach - centre, high + way[2] * reach - centre)
  end
end

local function stringRow(scene, column)
  local columns = scene.view.columns
  local u = (column - columns / 2) / (columns / 2)
  return rowsOf(scene) - 1 - math.floor(LANTERNS.sag * (1 - u * u) + 0.5)
end

local function lanternsFit(scene)
  local lowest = rowsOf(scene) - 1 - LANTERNS.sag - Sheet.sprites.lanternRed[4]
  return lowest > scene.namesReach
end

local function spread(list, from, to, count)
  local step = (to - from) / count
  for i = 1, count do list[#list + 1] = math.floor(from + (i - 0.5) * step + 0.5) end
end

local function stringLayout(scene)
  local layout = scene.stringLayout
  local columns, rows = scene.view.columns, rowsOf(scene)
  if layout and layout.columns == columns and layout.rows == rows and layout.fire == scene.fire then return layout end
  local count = math.max(LANTERNS.fewest, math.min(LANTERNS.most, math.floor(columns / LANTERNS.perColumns + 0.5)))
  local list = {}
  local left = math.ceil(count / 2)
  spread(list, LANTERNS.edge, scene.fire - LANTERNS.fireClear, left)
  spread(list, scene.fire + LANTERNS.fireClear, columns - LANTERNS.edge, count - left)
  layout = { columns = columns, rows = rows, fire = scene.fire, lanterns = list }
  scene.stringLayout = layout
  return layout
end

local function lanternColumns(scene)
  return stringLayout(scene).lanterns
end

local function drawLanterns(scene, f, hung)
  scene.stringParts.used = 0
  scene.lanternParts.used = 0
  if hung and lanternsFit(scene) then
    local columns = scene.view.columns
    local from = 0
    for column = 1, columns do
      if column == columns or stringRow(scene, column) ~= stringRow(scene, from) then
        local t = take(scene.stringParts)
        setSprite(t.art, "lanternString", scene.unit)
        t.art:SetWidth((column - from) * scene.unit)
        put(scene, t.art, from - scene.fire, stringRow(scene, from))
        from = column
      end
    end
    for i, column in ipairs(lanternColumns(scene)) do
      local name = LANTERNS.sprites[(i - 1) % #LANTERNS.sprites + 1]
      local s = Sheet.sprites[name]
      local sway = LANTERNS.sway[math.floor((f + i * LANTERNS.swayLag) / LANTERNS.swayStep) % #LANTERNS.sway + 1]
      local t = take(scene.lanternParts)
      setSprite(t.art, name, scene.unit)
      put(scene, t.art, column - scene.fire - math.floor(s[3] / 2) + sway, stringRow(scene, column) - s[4])
    end
  end
  hideRest(scene.stringParts)
  hideRest(scene.lanternParts)
end

local function clearOfNames(scene, x, row)
  local spans = scene.nameSpans
  for i = 1, spans.used do
    local span = spans[i]
    if x >= span.left and x <= span.right and row <= span.top then return false end
  end
  return true
end

local function drawFireflies(scene, f, glowing)
  local columns, rows = scene.view.columns, rowsOf(scene)
  for i, fly in ipairs(scene.fireflies) do
    local column = noise(FIREFLIES.seed + i * 5.1) * columns + math.sin(f * 0.045 + i * 1.9) * FIREFLIES.drift
    local high = FIREFLIES.low + noise(FIREFLIES.seed + i * 2.7) * (rows - FIREFLIES.low - FIREFLIES.high)
    local x = math.floor(column + 0.5) - scene.fire
    local row = math.floor(high + math.sin(f * 0.06 + i * 2.3) * FIREFLIES.rise + 0.5)
    local every = FIREFLIES.every + (i % 4) * FIREFLIES.spread
    local phase = (f + math.floor(noise(FIREFLIES.seed + i) * every)) % every
    local nearFire = math.abs(x) <= FIREFLIES.fireReach and row <= ROW.fire + FIREFLIES.fireRows
    local inside = x > -scene.fire and x < columns - scene.fire - 1 and row > 0 and row < rows - 1
    if glowing and phase < FIREFLIES.lit and inside and not nearFire and clearOfNames(scene, x, row) then
      setSprite(fly, (phase == 0 or phase == FIREFLIES.lit - 1) and "fireflyDim" or "firefly", scene.unit)
      put(scene, fly, x, row)
    else
      fly:Hide()
    end
  end
end

local SKY_BOXES = {}

local function skyBox(name)
  local box = SKY_BOXES[name]
  if box then return box end
  local s = Sheet.sprites[name]
  local left = SKY.column - math.floor(s[3] / 2)
  local bottom = SKY.row + math.floor((SKY.rows - s[4]) / 2)
  box = { left = left, right = left + s[3] - 1, bottom = bottom, top = bottom + s[4] - 1 }
  SKY_BOXES[name] = box
  return box
end

local function inBox(box, column, row)
  return column >= box.left and column <= box.right and row >= box.bottom and row <= box.top
end

local function lanternBoxes(scene)
  if not (seasonArt(scene.view).lanterns and lanternsFit(scene)) then return NONE end
  local layout = stringLayout(scene)
  if layout.boxes then return layout.boxes end
  local boxes = {}
  local reach = Sheet.sprites.lanternRed[3] - 1
  for _, column in ipairs(layout.lanterns) do
    local row = stringRow(scene, column)
    boxes[#boxes + 1] = { left = column - reach, right = column + reach, bottom = row - Sheet.sprites.lanternRed[4],
      top = row }
  end
  layout.boxes = boxes
  return boxes
end

local function starTone(i, f)
  local t = SKY.twinkle
  local period = t.shortest + (i * t.step) % t.spread
  local p = (f + math.floor(noise(i + t.seed) * period)) % period
  local level = 1 - math.abs(2 * p / period - 1)
  if level < t.dimBelow then return "starDim" end
  if level < t.midBelow then return "starMid" end
  return "glint"
end

local function hideStars(scene, from)
  for i = from, #scene.stars do scene.stars[i]:Hide() end
end

local function drawStars(scene, f, moon)
  local columns, rows = scene.view.columns, rowsOf(scene)
  local clear = SKY.moonClear
  local near = scene.nearMoon
  near.left, near.right = moon.left - clear[1], moon.right + clear[1]
  near.bottom, near.top = moon.bottom - clear[2], moon.top + clear[2]
  local lanterns = lanternBoxes(scene)
  local drawn = 0
  for i, spot in ipairs(SKY.spots) do
    local column, row = math.floor(spot[1] * (columns - 1) + 0.5), spot[2]
    local open = drawn < SKY.stars and row <= rows - 2 and not inBox(near, column, row)
    for _, box in ipairs(lanterns) do
      if open and inBox(box, column, row) then open = false end
    end
    if open then
      drawn = drawn + 1
      local star = scene.stars[drawn]
      setSprite(star, starTone(i - 1, f), scene.unit)
      put(scene, star, column - scene.fire, row)
    end
  end
  hideStars(scene, drawn + 1)
end

local function drawSky(scene, f)
  local phase = scene.skyLights and scene.view.phase
  local name = phase == "day" and "sun" .. (math.floor(f / SKY.sunEvery) % 2 + 1)
    or phase == "night" and SKY.moons[scene.view.moon]
  local box = name and skyBox(name)
  if not box or box.top > rowsOf(scene) - 1 then
    scene.skyLight:Hide()
    hideStars(scene, 1)
    return
  end
  setSprite(scene.skyLight, name, scene.unit)
  put(scene, scene.skyLight, box.left - scene.fire, box.bottom)
  if phase == "night" then
    drawStars(scene, f, box)
  else
    hideStars(scene, 1)
  end
end

local function drawSeason(scene, f)
  local art = seasonArt(scene.view)
  drawFlakes(scene, f, art.flakes)
  drawTentSeason(scene, f, art)
  drawBats(scene, f, art.bats)
  drawFirework(scene, art.fireworks)
  drawLanterns(scene, f, art.lanterns)
  drawFireflies(scene, f, art.fireflies)
  drawSky(scene, f)
  scene.decorParts.used = 0
  for _, piece in ipairs(scene.view.decor or NONE) do
    local decor = DECOR[piece.key]
    local name = decor.sprites[f % #decor.sprites + 1]
    local t = take(scene.decorParts)
    setSprite(t.art, name, scene.unit, piece.x > 0)
    put(scene, t.art, piece.x + math.floor((decor.width - Sheet.sprites[name][3]) / 2), decor.row)
  end
  hideRest(scene.decorParts)
end

function Prize.skyClear(scene)
  local moon = scene.skyLights and scene.view.phase == "night" and SKY.moons[scene.view.moon]
  local name = moon or scene.skyLights and scene.view.phase == "day" and "sun1"
  return name and skyBox(name).right + 1 or 0
end

function Prize.draw(scene, f)
  if scene.prizeView ~= scene.view then
    scene.prizeView = scene.view
    if scene.prizeParts then ns.CampPrizes.hide(scene.prizeParts) end
  end
  if not scene.view.prize then return end
  scene.prizeParts = scene.prizeParts or ns.CampPrizes.parts(scene.paper)
  local canvas = scene.prizeCanvas
  canvas.fire, canvas.columns, canvas.rows = scene.fire, scene.view.columns, rowsOf(scene)
  canvas.clear, canvas.hasSky = Prize.skyClear(scene), scene.skyLights
  ns.CampPrizes.draw(canvas, scene.prizeParts, scene.view, f)
end

local function drawFrame(scene, f)
  local view = scene.view
  local unit = scene.unit
  setSprite(scene.logs, "logs", unit)
  put(scene, scene.logs, -7, ROW.logs)
  local flames = playing(scene, "goal", nil) and Sheet.flames.goal or ns.CampPrizes.FLAMES[view.prize]
    or seasonArt(view).fire or Sheet.flames.normal
  local flame = flames[f % #flames + 1]
  setSprite(scene.flame, flame, unit)
  put(scene, scene.flame, -math.floor(Sheet.sprites[flame][3] / 2), ROW.fire)
  if view.spares then
    setSprite(scene.crate, "crate", unit)
    put(scene, scene.crate, CRATE_X, ROW.crate)
  else
    scene.crate:Hide()
  end
  local drift = Fireside.ember
  for i, ember in ipairs(scene.embers) do
    local life = math.floor((f * drift.rise + (i - 1) * drift.stagger) % drift.height)
    local ex = math.floor(math.sin((i - 1) * 2 + f * 0.35) * 3 + (i - 2) * 2 + 0.5)
    setSprite(ember, life < drift.warmAt and "ember" or life < drift.coolAt and "emberWarm" or "emberCool", unit)
    put(scene, ember, ex, ROW.ember + life)
  end
  local twinkle = view.trophies and f % CUP_SPARKLE_EVERY < CUP_SPARKLE_FOR
  if view.trophies then
    setSprite(scene.cup, "trophyCup", unit)
    put(scene, scene.cup, CUP_X, ROW.cup + math.floor(f / CUP_BOB) % 2)
  else
    scene.cup:Hide()
  end
  for i, sparkle in ipairs(scene.cupSparkles) do
    if twinkle then
      setSprite(sparkle, "cupSparkle" .. ((f + i) % 2 + 1), unit)
      put(scene, sparkle, CUP_SPARKLES[i][1], CUP_SPARKLES[i][2])
    else
      sparkle:Hide()
    end
  end

  scene.doorParts.used = 0
  scene.caveCanvas.top = rowsOf(scene)
  for _, doorway in ipairs(view.doorways or NONE) do ns.CampCave.draw(scene.caveCanvas, take(scene.doorParts), doorway, f) end
  hideRest(scene.doorParts)

  drawLanternSeats(scene, f)

  scene.actorParts.used = 0
  scene.nameSpans.used = 0
  scene.pondParts.used = 0
  local ponds = scene.ponds
  for i = #ponds, 1, -1 do ponds[i] = nil end
  scene.namesReach = 0
  for _, actor in ipairs(view.actors) do drawActor(scene, take(scene.actorParts), actor, f) end
  drawPonds(scene, f)
  hideRest(scene.actorParts)

  scene.graveParts.used = 0
  for _, grave in ipairs(view.graves or NONE) do
    local parts = take(scene.graveParts)
    setSprite(parts.grave, "grave", unit)
    put(scene, parts.grave, grave.x, ROW.grave)
    local started = grave.key and scene.blooms[grave.key]
    local bloomed = started and GetTime() - started
    if bloomed and bloomed < BLOOM.lasts then
      drawBloom(scene, parts, grave, bloomed)
    else
      for _, petal in ipairs(parts.petals) do petal:Hide() end
      if grave.flower then
        setSprite(parts.flower, "flower", unit)
        put(scene, parts.flower, grave.x + OFFSET.flower, ROW.flower)
      else
        parts.flower:Hide()
      end
    end
  end
  hideRest(scene.graveParts)

  if view.tent then
    setSprite(scene.tent, "tent", unit, view.tent.x > 0)
    local s = Sheet.sprites.tent
    put(scene, scene.tent, view.tent.x + math.floor((LAYOUT.tent - s[3]) / 2), ROW.tent)
  else
    scene.tent:Hide()
  end
  drawSeason(scene, f)
  Prize.draw(scene, f)
end

local function onUpdate(band)
  local scene = band.scene
  if not scene.view then return end
  local now = GetTime()
  local f = math.floor(now * FPS)
  if f == scene.frame then return end
  scene.frame = f
  for i = #scene.animations, 1, -1 do
    if scene.animations[i].ends + PET_HOP_LATE / FPS <= now then table.remove(scene.animations, i) end
  end
  for key, start in pairs(scene.blooms) do
    if now - start >= BLOOM.lasts then scene.blooms[key] = nil end
  end
  drawFrame(scene, f)
end

local function puffShifts(scene, view)
  local now, forms = GetTime(), {}
  for _, actor in ipairs(view.actors) do
    local id = actor.memberId
    local form = actor.pose ~= "asleep" and actor.form or false
    local was = scene.forms[id]
    if was ~= nil and was ~= form then
      local puff = FORM[form] and FORM[form].puff or FORM[was] and FORM[was].puff or "leaves"
      scene.animations[#scene.animations + 1] = { kind = "shift", memberId = id, start = now,
        ends = now + ANIMATION_FOR.shift, puff = puff }
    end
    forms[id] = form
  end
  scene.forms = forms
end

local function bandCoords(art, columns)
  local first = math.floor((columns - art.columns) / art.step) * art.band
  return first / art.height, (first + art.band) / art.height
end

function CampScene.new(parent, options)
  options = options or {}
  local band = CreateFrame("Frame", nil, parent)
  band:SetClipsChildren(true)
  local function shadowed(label)
    if options.shadow then
      label:SetShadowColor(0, 0, 0, 1)
      label:SetShadowOffset(1, -1)
    end
    return label
  end
  local scene = {
    band = band,
    gains = options.gains,
    names = options.names ~= false,
    backdropArt = options.backdrop or Sheet.backdrop,
    lanternHits = options.lanternHits,
    skyLights = not options.backdrop,
    target = options.target or CampScene.BAND_TARGET,
    crisp = options.crisp ~= false,
    hops = {},
    blooms = {},
    forms = {},
    animations = {},
    texture = function(layer, sublevel) return texture(band.art, layer, sublevel) end,
    actorParts = pool(function()
      return {
        back = texture(band.art, "ARTWORK", -2),
        pet = texture(band.art, "ARTWORK", -1),
        seat = texture(band.art, "ARTWORK", -1),
        cloth = texture(band.art, "ARTWORK", 0),
        clothHead = texture(band.art, "ARTWORK", 0),
        skin = texture(band.art, "ARTWORK", 1),
        skinHead = texture(band.art, "ARTWORK", 1),
        head = texture(band.art, "ARTWORK", 2),
        lids = { Fireside.solid(band.art, 3), Fireside.solid(band.art, 3) },
        hat = texture(band.art, "ARTWORK", 4),
        party = texture(band.art, "ARTWORK", 5),
        snow = texture(band.art, "ARTWORK", 4),
        sleep = {
          texture(band.art, "ARTWORK", 1),
          texture(band.art, "ARTWORK", 1),
          texture(band.art, "ARTWORK", 1),
        },
        tool = texture(band.art, "ARTWORK", 4),
        flame = texture(band.art, "ARTWORK", 5),
        wisp = texture(band.art, "ARTWORK", 5),
        torchEmbers = { texture(band.art, "ARTWORK", 5), texture(band.art, "ARTWORK", 5) },
        torchGlowLow = lightTexture(band.art, "BORDER", 6),
        torchGlowHigh = lightTexture(band.art, "BORDER", 6, true),
        front = texture(band.art, "ARTWORK", 5),
        node = texture(band.art, "ARTWORK", 4),
        held = texture(band.art, "ARTWORK", 5),
        fleck = texture(band.art, "ARTWORK", 6),
        find = texture(band.art, "ARTWORK", 7),
        fill = texture(band.art, "ARTWORK", 5),
        crown = texture(band.art, "ARTWORK", 6),
        pond = texture(band.art, "ARTWORK", -3),
        pondJoin = texture(band.art, "ARTWORK", -3),
        ripple = texture(band.art, "ARTWORK", -2),
        line = texture(band.art, "ARTWORK", 5),
        leap = texture(band.art, "ARTWORK", 5),
        spark = texture(band.art, "OVERLAY", 0),
        mark = texture(band.art, "OVERLAY", 1),
        alt = texture(band.art, "OVERLAY", 1),
        puff = texture(band.art, "OVERLAY", 2),
        cheer = {},
        rim = {},
        label = nameLabel(band.art),
        tag = nameTag(band.art),
      }
    end),
    doorParts = pool(function() return ns.CampCave.parts(function(layer, sublevel) return texture(band.art, layer, sublevel) end) end),
    decorParts = pool(function()
      return { art = texture(band.art, "BORDER", 0) }
    end),
    stringParts = pool(function()
      return { art = texture(band.art, "BORDER", 3) }
    end),
    lanternParts = pool(function()
      return { art = texture(band.art, "BORDER", 3) }
    end),
    lanternSeatParts = pool(function()
      return {
        glowLow = lightTexture(band.art, "BORDER", 2),
        glowHigh = lightTexture(band.art, "BORDER", 2, true),
        post = texture(band.art, "ARTWORK", -1),
        seat = texture(band.art, "ARTWORK", 0),
        pet = texture(band.art, "ARTWORK", 1),
        puff = texture(band.art, "OVERLAY", 2),
        mark = texture(band.art, "OVERLAY", 1),
        cheer = {},
      }
    end),
    smokes = {},
    cheerSpot = {},
    smokeSpot = {},
    nearMoon = {},
    nameSpans = pool(function() return {} end),
    pondParts = pool(function() return {} end),
    ponds = {},
    namesReach = 0,
    nextAt = {},
    graveParts = pool(function()
      return {
        grave = texture(band.art, "ARTWORK", 0),
        flower = texture(band.art, "ARTWORK", 1),
        petals = {
          texture(band.art, "ARTWORK", 2),
          texture(band.art, "ARTWORK", 2),
          texture(band.art, "ARTWORK", 2),
        },
      }
    end),
  }
  band.scene = scene
  scene.caveCanvas = {
    floor = ROW.standing,
    paint = function(t, name, x, row, mirrored)
      setSprite(t, name, scene.unit, mirrored)
      put(scene, t, x, row)
    end,
  }
  scene.prizeCanvas = {
    paint = scene.caveCanvas.paint,
    fill = function(t, x, row, columns, rows) fillRect(scene, t, x, row, columns, rows) end,
  }
  scene.paper = {
    sprite = scene.texture,
    dot = function(layer, sublevel)
      local t = band.art:CreateTexture(nil, layer, nil, sublevel)
      t:SetColorTexture(1, 1, 1, 1)
      return t
    end,
    sky = function()
      local t = band.art:CreateTexture(nil, "BACKGROUND", nil, 3)
      t:SetTexture(Sheet.aurora.file, "REPEAT", "CLAMP", "NEAREST")
      return t
    end,
  }
  local sky = band:CreateTexture(nil, "BACKGROUND", nil, 0)
  sky:SetAllPoints()
  sky:SetShown(scene.skyLights)
  scene.sky = sky

  scene.art = CreateFrame("Frame", nil, band)
  scene.art:SetPoint("BOTTOMLEFT")
  scene.art:SetPoint("TOPRIGHT")
  Skin.snapToPixels(scene.art)
  band.art = scene.art
  scene.backdrop = scene.art:CreateTexture(nil, "BACKGROUND", nil, 1)
  scene.tent = texture(scene.art, "BORDER", 0)
  scene.tentSnow = texture(scene.art, "BORDER", 1)
  scene.tentLights = {}
  for i = 1, #Sheet.winter.tentLights do scene.tentLights[i] = texture(scene.art, "BORDER", 2) end
  scene.skyLight = texture(scene.art, "BACKGROUND", 2)
  scene.stars = {}
  for i = 1, SKY.stars do scene.stars[i] = texture(scene.art, "BACKGROUND", 2) end
  scene.flakes = {}
  for i = 1, FLAKES.most do scene.flakes[i] = texture(scene.art, "BACKGROUND", 3) end
  scene.bats = { texture(scene.art, "BACKGROUND", 3), texture(scene.art, "BACKGROUND", 3) }
  scene.rocket = { texture(scene.art, "BORDER", 3), texture(scene.art, "BORDER", 3) }
  scene.fireworkSparks = {}
  for i = 1, #BURST.ways do scene.fireworkSparks[i] = texture(scene.art, "BORDER", 3) end
  scene.fireflies = {}
  for i = 1, FIREFLIES.count do scene.fireflies[i] = texture(scene.art, "ARTWORK", 5) end
  scene.logs = texture(scene.art, "ARTWORK", -7)
  scene.mourner = texture(scene.art, "ARTWORK", -1)
  scene.flame = texture(scene.art, "ARTWORK", -6)
  scene.crate = texture(scene.art, "ARTWORK", -5)
  scene.crate:Hide()
  scene.embers = { texture(scene.art, "ARTWORK", -5), texture(scene.art, "ARTWORK", -5), texture(scene.art, "ARTWORK", -5) }
  scene.cup = texture(scene.art, "ARTWORK", -4)
  scene.cup:Hide()
  scene.cupSparkles = { texture(scene.art, "ARTWORK", -4), texture(scene.art, "ARTWORK", -4) }
  for _, sparkle in ipairs(scene.cupSparkles) do sparkle:Hide() end
  scene.more = shadowed(Skin.label(band, "small", Skin.MUTED, "OVERLAY"))
  scene.more:SetPoint("BOTTOMRIGHT", -6, 4)
  band:SetScript("OnUpdate", onUpdate)
  band:Hide()

  local function walkIn(view)
    local arrival = view.walkIn
    if not arrival or scene.walkedIn == arrival.memberId then return end
    scene.walkedIn = arrival.memberId
    band:Animate("arrive", arrival.memberId)
    local landed = GetTime() + SMOKE_SEAT.after
    scene.petBack = landed
    for i, seat in ipairs(arrival.seats) do
      scene.smokes[#scene.smokes + 1] = { x = seat.x, pet = seat.pet, puff = i > 1,
        start = landed + math.max(0, i - 2) * SMOKE_SEAT.every }
    end
  end

  local function strayCame(view)
    local stray = view.stray
    if not stray or scene.strayCame == stray.since then return end
    scene.strayCame = stray.since
    scene.strayWalk = GetTime()
  end

  function band:Draw(view)
    scene.view = view
    if not view then
      band:Hide()
      return
    end
    scene.frame = nil
    walkIn(view)
    strayCame(view)
    scene.horde = UnitFactionGroup ~= nil and UnitFactionGroup("player") == "Horde"
    puffShifts(scene, view)
    local art = scene.backdropArt
    local look = view.phase == "day" and art.day or art
    local file = look.seasons and look.seasons[view.season] or look.file
    local top = Sheet.sky[view.phase == "day" and "day" or "night"]
    scene.sky:SetColorTexture(top[1], top[2], top[3], 1)
    if scene.backdropFile ~= file then
      scene.backdrop:SetTexture(file, "CLAMP", "CLAMP", "NEAREST")
      scene.backdropFile = file
    end
    if art.band then
      scene.backdrop:SetTexCoord(0, 1, bandCoords(art, view.columns))
      scene.backdrop:SetSize(art.width * scene.unit, art.band * scene.unit)
    else
      scene.backdrop:SetSize(art.width * scene.unit, art.height * scene.unit)
    end
    put(scene, scene.backdrop, -art.fire, 0)
    scene.more:SetText(view.moreText or "")
    band:Show()
    onUpdate(band)
  end

  function band:Measure(width, rows)
    scene.unit = CampScene.artUnit(band, scene.target)
    local columns = math.floor(width / scene.unit)
    scene.fire = math.floor(columns / 2)
    scene.rows = rows
    return columns, rows * scene.unit
  end

  function band:Unit()
    return scene.unit
  end

  function band:FireX()
    return (scene.fire + 0.5) * scene.unit
  end

  function band:SetTarget(target)
    scene.target = target
  end

  function band:Fit(columns, rows)
    scene.unit = scene.crisp and CampScene.artUnit(band, scene.target) or scene.target
    scene.fire = math.floor(columns / 2)
    scene.rows = rows
    return columns * scene.unit, rows * scene.unit
  end

  function band:SetBackdropAlpha(alpha)
    scene.sky:SetAlpha(alpha)
    scene.backdrop:SetAlpha(alpha)
  end

  function band:ActorAt(x)
    if not scene.view or not scene.unit then return nil end
    local at = x / scene.unit - scene.fire
    local reach = LAYOUT.gap / 2
    for _, actor in ipairs(scene.view.actors) do
      if at >= actor.x - reach and at < actor.x + actor.width + reach then return actor end
    end
    return nil
  end

  function band:LanternAt(x)
    if not scene.view or not scene.unit then return nil end
    local at = x / scene.unit - scene.fire
    for _, seat in ipairs(scene.view.lanternSeats or NONE) do
      if at >= seat.x and at < seat.x + LAYOUT.lantern then return seat end
    end
    return nil
  end

  function band:StrayAt(x, y)
    local left, row = straySpot(scene)
    if not (left and scene.unit) then return false end
    local at, up = x / scene.unit - scene.fire - left, y / scene.unit - row
    return at >= 0 and at < LAYOUT.pet and up >= -1 and up < Sheet.sprites.lanternPost[4]
  end

  function band:PetCue(kind)
    if not (scene.view and PET_CUE_FOR[kind]) then return end
    scene.petCue = { kind = kind, start = GetTime() }
    scene.frame = nil
  end

  function band:CrateAt(x, y)
    if not (scene.view and scene.view.spares and scene.unit) then return false end
    local s = Sheet.sprites.crate
    local at, row = x / scene.unit - scene.fire, y / scene.unit
    return at >= CRATE_X and at < CRATE_X + s[3] and row >= ROW.crate and row < ROW.crate + s[4]
  end

  function band:CupAt(x, y)
    if not (scene.view and scene.view.trophies and scene.unit) then return false end
    local s = Sheet.sprites.trophyCup
    local at, row = x / scene.unit - scene.fire - CUP_X, y / scene.unit - ROW.cup
    return at >= 0 and at < s[3] and row >= 0 and row < s[4] + 1
  end

  function band:Animate(kind, memberId)
    local lasts = ANIMATION_FOR[kind]
    if not lasts then return end
    local now = GetTime()
    scene.animations[#scene.animations + 1] = { kind = kind, memberId = memberId, start = now, ends = now + lasts }
    scene.frame = nil
  end

  local function upByFire(memberId)
    for _, actor in ipairs(scene.view and scene.view.actors or {}) do
      if actor.memberId == memberId and actor.pose ~= "asleep" then return true end
    end
    return false
  end

  function band:Hop(memberId)
    if upByFire(memberId) then
      scene.hops[memberId] = GetTime()
      scene.frame = nil
    end
  end

  function band:React(reaction)
    if not scene.view then return end
    if reaction.kind == "cheer" then
      self:Hop(reaction.memberId)
    elseif reaction.kind == "welcome" then
      if upByFire(reaction.memberId) then self:Animate("welcome", reaction.memberId) end
    elseif reaction.kind == "respects" and reaction.grave then
      for _, grave in ipairs(scene.view.graves or {}) do
        if grave.key == reaction.grave then
          scene.blooms[grave.key] = GetTime()
          scene.frame = nil
        end
      end
    end
  end

  return band
end
