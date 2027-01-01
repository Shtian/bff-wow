local _, ns = ...

local GatheringScene = {}
ns.GatheringScene = GatheringScene

local Skin, Sheet = ns.Skin, ns.CampSheet

local FILE = "Interface\\AddOns\\BFF\\Media\\NewYear"
local ART = { width = 240, height = 100, sheetWidth = 256, sheetHeight = 256 }
local TOPS = { ironforge = 0, orgrimmar = ART.height }
local TICK = 0.18
local FIRE = { "fire1", "fire2", "fire3", "fire4", "fire5", "fire6" }
local FIRE_ON_LOGS = 2
local CHEER = { every = 42, apart = 11, waves = 6, hops = 2 }

local function sprite(parent, sublevel)
  local texture = parent:CreateTexture(nil, "ARTWORK", nil, sublevel)
  -- WoW: the "NEAREST" filter keeps texels square; the default one blurs them.
  texture:SetTexture(Sheet.file, "CLAMP", "CLAMP", "NEAREST")
  return texture
end

local function poseOf(index, tick)
  local beat = (tick + index * CHEER.apart) % CHEER.every
  if beat < CHEER.waves then return beat % 2 == 0 and "wave1" or "wave2" end
  if beat < CHEER.waves + CHEER.hops then return "hop" end
  return "seated"
end

local function animate(scene)
  ns.CampScene.sprite(scene.fire.flame, FIRE[scene.tick % #FIRE + 1], scene.fire.unit)
  for i, member in ipairs(scene.members) do
    local figure, pose = scene.figures[i], poseOf(i, scene.tick)
    if figure.body ~= pose then figure:SetClass(member.classFilename, member, pose) end
  end
end

local function update(scene, elapsed)
  scene.elapsed = scene.elapsed + elapsed
  if scene.elapsed < TICK then return end
  scene.elapsed, scene.tick = 0, scene.tick + 1
  animate(scene)
end

local function seat(scene, index, member)
  local figure = scene.figures[index] or ns.CampScene.figure(scene)
  scene.figures[index] = figure
  local at = member.seat
  figure:SetFrameLevel(scene:GetFrameLevel() + (at.isBehind and 1 or 3))
  figure:ClearAllPoints()
  local unit = ns.CampScene.fitUnit(figure, at.size)
  figure:SetTarget(unit)
  figure:SetPoint("BOTTOMRIGHT", scene, "TOPLEFT", at.x + Sheet.sprites.seated[3] / 2 * unit, -at.y)
  figure.body = nil
end

local function draw(scene, place, members)
  local top = TOPS[place]
  scene.backdrop:SetTexCoord(0, ART.width / ART.sheetWidth, top / ART.sheetHeight, (top + ART.height) / ART.sheetHeight)
  scene.members, scene.tick, scene.elapsed = members, 0, 0
  for i, member in ipairs(members) do seat(scene, i, member) end
  Skin.hideFrom(scene.figures, #members + 1)
  local fire, at = scene.fire, ns.Greeting.SCENE.fire
  fire.unit = ns.CampScene.fitUnit(fire, at.size)
  fire:SetFrameLevel(scene:GetFrameLevel() + 2)
  ns.CampScene.sprite(fire.logs, "logs", fire.unit)
  fire.logs:SetPoint("BOTTOM", scene, "TOPLEFT", at.x, -at.y)
  fire.flame:SetPoint("BOTTOM", fire.logs, 0, FIRE_ON_LOGS * fire.unit)
  animate(scene)
end

function GatheringScene.new(parent)
  local scene = CreateFrame("Frame", nil, parent)
  scene:SetSize(ns.Greeting.SCENE.width, ns.Greeting.SCENE.height)
  scene.backdrop = scene:CreateTexture(nil, "BACKGROUND")
  scene.backdrop:SetAllPoints()
  scene.backdrop:SetTexture(FILE, "CLAMP", "CLAMP", "NEAREST")
  scene.figures = {}
  scene.fire = CreateFrame("Frame", nil, scene)
  scene.fire:SetAllPoints()
  scene.fire.logs, scene.fire.flame = sprite(scene.fire, 0), sprite(scene.fire, 1)
  scene.Draw = draw
  scene:SetScript("OnUpdate", update)
  return scene
end
