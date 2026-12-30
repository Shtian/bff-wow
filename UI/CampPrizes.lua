local _, ns = ...

local CampPrizes = {}
ns.CampPrizes = CampPrizes

local Sheet = ns.CampSheet
local LAYOUT = ns.Core.CAMP_LAYOUT

CampPrizes.FLAMES = {
  feast = Sheet.flames.bonfire,
  gold = Sheet.flames.bonfire,
  greenFire = Sheet.flames.fel,
}

local GREEN = { 0.44, 0.89, 0.44 }
local GOLD = { 1, 0.82, 0.29 }
local PALE = { 1, 0.95, 0.77 }
local PINK = { 0.95, 0.72, 0.82 }
local BLUE = { 0.5, 0.77, 0.93 }
local GREY = { 0.68, 0.67, 0.72 }
local BARD_CLOTH = { 0.44, 0.72, 0.38 }

local ROW = { table = 12, fairTent = 12, whelp = 3, seat = 3, bard = 4, lute = 5, note = 18 }
local BALLOON = { drop = 13, bob = 6, string = 14, stringAt = 3 }
local HOPS = { every = 36, ticks = 4, stagger = 3 }
local NOTES = { count = 3, lasts = 24, late = 8, from = { 1, 9, 4 }, fadeFrom = 18, faded = 0.4 }
local LUTE_X = 1
local BREATH = { every = 16, ticks = 8, row = 12 }
local SPARKS = { count = 10, rises = 27, apart = 11, spread = 5 }
local SPARK_COLORS = { gold = { GOLD, PALE }, greenFire = { GREEN, GREEN } }
local ROCKET = { every = 30, burstAt = 8, endsAt = 18, reach = 7, sparks = 12, from = 14, edge = 9, top = 8, step = 3,
  fadeAt = 14, dayAlpha = 0.8 }
local ROCKET_COLORS = { GOLD, PINK, BLUE, GREEN }
local LIGHTS = { hold = 3, drift = 4, lead = 16, clear = 2, dayAlpha = 0.45 }

function CampPrizes.hops(actor, f)
  return actor.pose == "seated" and not actor.form
    and (f + math.abs(actor.x) * HOPS.stagger) % HOPS.every < HOPS.ticks
end

function CampPrizes.parts(paper)
  local function dots(count, layer, sublevel)
    local list = {}
    for i = 1, count do list[i] = paper.dot(layer, sublevel) end
    return list
  end
  local parts = {
    lights = { paper.sky(), paper.sky() },
    stands = {}, strings = dots(3, "BORDER", -2),
    whelp = paper.sprite("ARTWORK", 0), breath = paper.dot("ARTWORK", 1),
    seat = paper.sprite("ARTWORK", -1), cloth = paper.sprite("ARTWORK", 0), skin = paper.sprite("ARTWORK", 1),
    lute = paper.sprite("ARTWORK", 2), notes = {},
    sparks = dots(SPARKS.count, "ARTWORK", -4),
    rocket = dots(ROCKET.sparks, "BACKGROUND", 3),
  }
  for i = 1, 5 do parts.stands[i] = paper.sprite("BORDER", -1) end
  for i = 1, NOTES.count do parts.notes[i] = paper.sprite("OVERLAY", 0) end
  parts.cloth:SetVertexColor(BARD_CLOTH[1], BARD_CLOTH[2], BARD_CLOTH[3])
  return parts
end

function CampPrizes.hide(parts)
  for _, part in pairs(parts) do
    if part.Hide then part:Hide() else CampPrizes.hide(part) end
  end
end

local function dot(canvas, t, color, alpha, x, row, columns, rows)
  t:SetVertexColor(color[1], color[2], color[3], alpha)
  canvas.fill(t, x, row, columns or 1, rows or 1)
end

local function drawStands(canvas, parts, stands, f)
  local strings = 0
  for i, stand in ipairs(stands) do
    if stand.key == "table" then
      canvas.paint(parts.stands[i], "prizeTable", stand.x, ROW.table)
    elseif stand.key == "fairTent" then
      canvas.paint(parts.stands[i], stand.blue and "fairBlue" or "fairRed", stand.x, ROW.fairTent)
    else
      strings = strings + 1
      local row = canvas.rows - BALLOON.drop - strings % 2 * 2 + math.floor(math.sin(f / BALLOON.bob + i) + 0.5)
      canvas.paint(parts.stands[i], stand.gold and "balloonGold" or "balloonRed", stand.x, row)
      dot(canvas, parts.strings[strings], GREY, 1, stand.x + BALLOON.stringAt, BALLOON.string, 1, row - BALLOON.string)
    end
  end
end

local function drawBard(canvas, parts, x, f)
  local facesRight = x < 0
  canvas.paint(parts.seat, "seat", x - 1, ROW.seat)
  canvas.paint(parts.cloth, "seatedCloth", x, ROW.bard, facesRight)
  canvas.paint(parts.skin, "seated", x, ROW.bard, facesRight)
  local luteX = facesRight and LAYOUT.seated - LUTE_X - Sheet.sprites.lute[3] or LUTE_X
  canvas.paint(parts.lute, "lute", x + luteX, ROW.lute, facesRight)
  for i, note in ipairs(parts.notes) do
    local t = (f + i * NOTES.late) % NOTES.lasts
    canvas.paint(note, "note", x + NOTES.from[i] + math.floor(math.sin(t / 3) + 0.5),
      math.min(ROW.note + math.floor(t / 2), canvas.rows - Sheet.sprites.note[4]))
    note:SetAlpha(t > NOTES.fadeFrom and NOTES.faded or 1)
  end
end

local function drawWhelp(canvas, parts, name, x, f)
  local mirrored = x > 0
  canvas.paint(parts.whelp, name, x, ROW.whelp, mirrored)
  local t = f % BREATH.every
  if t < BREATH.ticks then
    dot(canvas, parts.breath, name == "whelpGold" and PALE or GREY, 1, mirrored and x - 2 or x + LAYOUT.whelp,
      BREATH.row + math.floor(t / 2), 2, 1)
  else
    parts.breath:Hide()
  end
end

local function drawSparks(canvas, parts, colors, f)
  for i, spark in ipairs(parts.sparks) do
    local height = (i * SPARKS.apart + f) % SPARKS.rises
    local x = math.floor(math.sin(i * 2.4 - height / SPARKS.spread) * (SPARKS.spread + i) + 0.5)
    dot(canvas, spark, colors[i % #colors + 1], 1 - height / SPARKS.rises, x, ROW.seat + height)
  end
end

local function drawFireworks(canvas, parts, f, clear, isDay)
  local at, nth = f % ROCKET.every, math.floor(f / ROCKET.every)
  local from, to = clear + ROCKET.edge, canvas.columns - ROCKET.edge
  local x = from + nth * 67 % math.max(1, to - from) - canvas.fire
  local high = canvas.rows - ROCKET.top - nth % 3 * ROCKET.step
  local color, bright = ROCKET_COLORS[nth % #ROCKET_COLORS + 1], isDay and ROCKET.dayAlpha or 1
  for i, spark in ipairs(parts.rocket) do
    if at < ROCKET.burstAt and i == 1 then
      dot(canvas, spark, PALE, bright, x, ROCKET.from + math.floor((high - ROCKET.from) * at / ROCKET.burstAt))
    elseif at >= ROCKET.burstAt and at < ROCKET.endsAt then
      local reach, turn = math.min(ROCKET.reach, at - ROCKET.burstAt + 1), i * 2 * math.pi / ROCKET.sparks
      local fall = math.max(0, at - ROCKET.fadeAt + 1) / 2
      local row = high + math.floor(math.sin(turn) * reach * 0.8 - fall + 0.5)
      dot(canvas, spark, at > ROCKET.fadeAt and i % 2 == 1 and PALE or color, row < canvas.rows and bright or 0,
        x + math.floor(math.cos(turn) * reach + 0.5), row)
    else
      spark:Hide()
    end
  end
end

local function stretch(canvas, t, from, to, f)
  local aurora = Sheet.aurora
  local top = math.floor(f / LIGHTS.hold) % aurora.frames * aurora.rows
  local drift = math.floor(f / LIGHTS.drift) % aurora.width
  t:SetTexCoord((from + drift) / aurora.width, (to + drift) / aurora.width,
    top / aurora.height, (top + aurora.rows) / aurora.height)
  canvas.fill(t, from - canvas.fire, canvas.rows - aurora.rows, to - from, aurora.rows)
end

local function drawLights(canvas, parts, f, clear, isDay)
  local lead, rest = parts.lights[1], parts.lights[2]
  local alpha = isDay and LIGHTS.dayAlpha or 1
  if parts.shade ~= alpha then
    ns.Skin.gradient(lead, "HORIZONTAL", { 1, 1, 1, 0 }, { 1, 1, 1, alpha })
    rest:SetVertexColor(1, 1, 1, alpha)
    parts.shade = alpha
  end
  stretch(canvas, lead, clear, clear + LIGHTS.lead, f)
  stretch(canvas, rest, clear + LIGHTS.lead, canvas.columns, f)
end

function CampPrizes.draw(canvas, parts, view, f)
  local prize, guest = view.prize, view.guest
  local isDay = view.phase == "day"
  if view.stands then drawStands(canvas, parts, view.stands, f) end
  if guest and guest.key == "bard" then
    drawBard(canvas, parts, guest.x, f)
  elseif guest then
    drawWhelp(canvas, parts, guest.key, guest.x, f)
  end
  if SPARK_COLORS[prize] then drawSparks(canvas, parts, SPARK_COLORS[prize], f) end
  if prize == "fireworks" then drawFireworks(canvas, parts, f, canvas.clear, isDay) end
  if prize == "lights" and canvas.hasSky then drawLights(canvas, parts, f, canvas.clear + LIGHTS.clear, isDay) end
end
