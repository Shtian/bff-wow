local _, ns = ...

local StoryGlobe = {}
ns.StoryGlobe = StoryGlobe

local FILE = "Interface\\AddOns\\BFF\\Media\\StoryGlobe"
local SHEET = 1024
local SIDE = 146
local RADIUS = 64
local ACROSS, FRAMES = 7, 48
local TURN_FOR = 2.4
local LIGHT_FOR = 0.5
local POOL = { x = 62, y = 59, side = 28, corner = 6 * SIDE, across = 5, frames = 24, takes = 4.5 }
local GLOW = { 1, 0.5, 0.1, 0.16 }
local GLOW_REACH = { 13, 9, 5 }
local FIRE_SINKS = 3

StoryGlobe.SIDE = SIDE

local function sheetTexture(parent, layer, sublevel)
  local texture = parent:CreateTexture(nil, layer, nil, sublevel)
  -- WoW: the "NEAREST" filter keeps texels square; the default one blurs them.
  texture:SetTexture(FILE, "CLAMP", "CLAMP", "NEAREST")
  return texture
end

local function showCell(texture, left, top, side)
  texture:SetTexCoord(left / SHEET, (left + side) / SHEET, top / SHEET, (top + side) / SHEET)
end

local function showFrame(globe, frame)
  if globe.frameShown == frame then return end
  globe.frameShown = frame
  showCell(globe.texture, (frame % ACROSS) * SIDE, math.floor(frame / ACROSS) * SIDE, SIDE)
end

local function showPool(globe, frame)
  if globe.poolShown == frame then return end
  globe.poolShown = frame
  local column, row = frame % POOL.across, math.floor(frame / POOL.across)
  showCell(globe.pool, POOL.corner + column * POOL.side, POOL.corner + row * POOL.side, POOL.side)
  globe.pool:Show()
end

local function createFire(globe)
  local fire = CreateFrame("Frame", nil, globe)
  fire:SetAllPoints()
  fire.glow = {}
  for _, reach in ipairs(GLOW_REACH) do
    for row = -reach, reach - 1 do
      local light = fire:CreateTexture(nil, "ARTWORK")
      light:SetColorTexture(unpack(GLOW))
      light.row, light.half = row, math.floor(math.sqrt(reach * reach - (row + 0.5) ^ 2) + 0.5)
      fire.glow[#fire.glow + 1] = light
    end
  end
  local sheet = ns.CampSheet
  local at = sheet.sprites.fire1
  fire.flame = fire:CreateTexture(nil, "OVERLAY")
  fire.flame:SetTexture(sheet.file, "CLAMP", "CLAMP", "NEAREST")
  fire.flame:SetTexCoord(at[1] / sheet.width, (at[1] + at[3]) / sheet.width, at[2] / sheet.height, (at[2] + at[4]) / sheet.height)
  fire.flame.width, fire.flame.height = at[3], at[4]
  return fire
end

local function placeFire(globe, spot, unit)
  globe.fire:SetShown(spot ~= nil)
  if not spot then return end
  local x, y = SIDE / 2 + spot.x * RADIUS, SIDE / 2 + spot.y * RADIUS
  for _, light in ipairs(globe.fire.glow) do
    light:SetSize(light.half * 2 * unit, unit)
    light:SetPoint("TOPLEFT", (math.floor(x) - light.half) * unit, -(math.floor(y) + light.row) * unit)
  end
  local flame = globe.fire.flame
  flame:SetSize(flame.width * unit, flame.height * unit)
  flame:SetPoint("BOTTOM", globe, "TOPLEFT", x * unit, -(y + FIRE_SINKS) * unit)
end

local function turnPool(globe, elapsed)
  globe.poolFor = (globe.poolFor + elapsed) % POOL.takes
  showPool(globe, math.floor(globe.poolFor / POOL.takes * POOL.frames))
end

local function onUpdate(globe, elapsed)
  if not globe.turnedFor then return turnPool(globe, elapsed) end
  globe.turnedFor = globe.turnedFor + elapsed
  showFrame(globe, math.min(FRAMES - 1, math.floor(globe.turnedFor / TURN_FOR * FRAMES)))
  local lit = (globe.turnedFor - TURN_FOR) / LIGHT_FOR
  globe.fire:SetAlpha(math.max(0, math.min(1, lit)))
  if lit >= 0 then turnPool(globe, elapsed) end
  if lit >= 1 then globe.turnedFor = nil end
end

local function place(globe, unit, spot)
  globe:SetSize(SIDE * unit, SIDE * unit)
  globe.pool:SetPoint("TOPLEFT", POOL.x * unit, -POOL.y * unit)
  globe.pool:SetSize(POOL.side * unit, POOL.side * unit)
  placeFire(globe, spot, unit)
end

local function turnIntoPlace(globe)
  globe.turnedFor, globe.poolShown = 0, nil
  globe.pool:Hide()
  globe.fire:SetAlpha(0)
  showFrame(globe, 0)
end

function StoryGlobe.new(parent)
  local globe = CreateFrame("Frame", nil, parent)
  globe.poolFor = 0
  globe.texture = sheetTexture(globe, "ARTWORK", 0)
  globe.texture:SetAllPoints()
  globe.pool = sheetTexture(globe, "ARTWORK", 1)
  globe.fire = createFire(globe)
  globe.Place, globe.TurnIntoPlace = place, turnIntoPlace
  showFrame(globe, FRAMES - 1)
  globe:SetScript("OnUpdate", onUpdate)
  return globe
end
