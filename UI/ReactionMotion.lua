local _, ns = ...

local ReactionMotion = {}
ns.ReactionMotion = ReactionMotion

local CONFETTI_COLORS = {
  { 0.949, 0.722, 0.816 },
  { 0.498, 0.769, 0.933 },
  { 1, 0.914, 0.627 },
  { 0.941, 0.635, 0.11 },
}
local POPPER_MOUTH = { x = 2, y = 1 }
local POPPER_AIM = 45
local CONFETTI = {
  { turn = -36, reach = 5, drop = 5 },
  { turn = -24, reach = 7, drop = 6 },
  { turn = -12, reach = 6, drop = 7 },
  { turn = 0, reach = 8, drop = 5 },
  { turn = 12, reach = 6, drop = 6 },
  { turn = 24, reach = 7, drop = 7 },
  { turn = 36, reach = 5, drop = 5 },
  { turn = 6, reach = 4, drop = 6 },
}
local CONFETTI_STAGGER = 0.015
local SHOOT = 0.2
local FALL = 0.4
local FADE_AFTER = 0.15
local RECOIL = 1
local RECOIL_OUT = 0.07
local RECOIL_BACK = 0.12

local PETAL_COLORS = { { 0.949, 0.722, 0.816 }, { 0.914, 0.561, 0.502 } }
local BOW = 11
local BOW_DOWN = 0.29
local BOW_UP = 0.3
local PETALS = {
  { x = 3, y = 2, side = 1, delay = 0.09 },
  { x = -3, y = 2, side = -1, delay = 0.23 },
}
local PETAL_DRIFT = { { 1.5, -3 }, { -0.5, -3 }, { 1.5, -4 } }
local PETAL_STEP = 0.217
local PETAL_FADE = 0.16

local WAVE = { { 25.6, 0.095 }, { -47.4, 0.19 }, { 39.8, 0.19 }, { -32.3, 0.19 }, { 14.3, 0.095 } }
local MARK_FLASHES = {
  welcomeMarksRight = { { 0.035, 0.06, 0.1 }, { 0.22, 0.06, 0.1 } },
  welcomeMarksLeft = { { 0.225, 0.06, 0.1 }, { 0.22, 0.06, 0.095 } },
}

local function step(group, kind, order, duration, smoothing, delay)
  local animation = group:CreateAnimation(kind)
  animation:SetOrder(order)
  animation:SetDuration(duration)
  if smoothing then animation:SetSmoothing(smoothing) end
  if delay then animation:SetStartDelay(delay) end
  return animation
end

local function fadeIn(group, order, delay)
  local animation = step(group, "Alpha", order, 0.01, nil, delay)
  animation:SetFromAlpha(0)
  animation:SetToAlpha(1)
  return animation
end

local function fadeOut(group, order, duration, delay)
  local animation = step(group, "Alpha", order, duration, "IN", delay)
  animation:SetFromAlpha(1)
  animation:SetToAlpha(0)
  return animation
end

local function particle(button, color)
  local texture = button:CreateTexture(nil, "OVERLAY", nil, 7)
  texture:SetColorTexture(color[1], color[2], color[3], 1)
  texture:Hide()
  local group = texture:CreateAnimationGroup()
  group:SetScript("OnFinished", function() texture:Hide() end)
  group:SetScript("OnStop", function() texture:Hide() end)
  return texture, group
end

local function place(texture, button, unit, x, y)
  texture:SetSize(unit, unit)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", button.glyph, "CENTER", x * unit, y * unit)
  texture:SetAlpha(0)
  texture:Show()
end

local function cheer(button)
  local recoil = button.glyph.texture:CreateAnimationGroup()
  local back = step(recoil, "Translation", 1, RECOIL_OUT, "OUT")
  local forth = step(recoil, "Translation", 2, RECOIL_BACK, "IN_OUT")
  local bits = {}
  for i = 1, #CONFETTI do
    local texture, group = particle(button, CONFETTI_COLORS[(i - 1) % #CONFETTI_COLORS + 1])
    local delay = (i - 1) * CONFETTI_STAGGER
    bits[i] = {
      texture = texture,
      group = group,
      shoot = step(group, "Translation", 1, SHOOT, "OUT", delay),
      fall = step(group, "Translation", 2, FALL, "IN"),
    }
    fadeIn(group, 1, delay)
    fadeOut(group, 2, FALL - FADE_AFTER, FADE_AFTER)
  end
  local motion = { main = recoil, groups = { recoil } }
  for _, bit in ipairs(bits) do motion.groups[#motion.groups + 1] = bit.group end
  function motion.start(unit)
    local aim = math.rad(POPPER_AIM)
    back:SetOffset(-RECOIL * unit, -RECOIL * unit)
    forth:SetOffset(RECOIL * unit, RECOIL * unit)
    for i, bit in ipairs(bits) do
      local spec = CONFETTI[i]
      local angle = aim + math.rad(spec.turn)
      local dx, dy = math.cos(angle), math.sin(angle)
      place(bit.texture, button, unit, POPPER_MOUTH.x, POPPER_MOUTH.y)
      bit.shoot:SetOffset(dx * spec.reach * unit, dy * spec.reach * unit)
      bit.fall:SetOffset(dx * unit, -spec.drop * unit)
    end
  end
  return motion
end

local function respects(button)
  local bow = button.glyph.texture:CreateAnimationGroup()
  local down = step(bow, "Rotation", 1, BOW_DOWN, "IN_OUT")
  down:SetOrigin("BOTTOM", 0, 0)
  down:SetDegrees(-BOW)
  local up = step(bow, "Rotation", 2, BOW_UP, "IN_OUT")
  up:SetOrigin("BOTTOM", 0, 0)
  up:SetDegrees(BOW)
  local petals = {}
  for i, spec in ipairs(PETALS) do
    local texture, group = particle(button, PETAL_COLORS[i])
    local drifts = {}
    for order, drift in ipairs(PETAL_DRIFT) do
      drifts[order] = step(group, "Translation", order, PETAL_STEP, "IN_OUT", order == 1 and spec.delay or nil)
      drifts[order].drift = drift
    end
    fadeIn(group, 1, spec.delay)
    fadeOut(group, #PETAL_DRIFT, PETAL_FADE, PETAL_STEP - PETAL_FADE)
    petals[i] = { texture = texture, group = group, drifts = drifts, spec = spec }
  end
  local motion = { main = bow, groups = { bow } }
  for _, petal in ipairs(petals) do motion.groups[#motion.groups + 1] = petal.group end
  function motion.start(unit)
    for _, petal in ipairs(petals) do
      place(petal.texture, button, unit, petal.spec.x, petal.spec.y)
      for _, drift in ipairs(petal.drifts) do
        drift:SetOffset(drift.drift[1] * petal.spec.side * unit, drift.drift[2] * unit)
      end
    end
  end
  return motion
end

local function marks(button, name)
  local glyph = ns.Skin.glyph(button, button.glyph.unit)
  glyph:SetPoint("CENTER", button.glyph)
  glyph:SetGlyph(name)
  glyph:Hide()
  local group = glyph:CreateAnimationGroup()
  for i, flash in ipairs(MARK_FLASHES[name]) do
    local delay, rise, fall = flash[1], flash[2], flash[3]
    local show = step(group, "Alpha", i * 2 - 1, rise, "OUT", delay)
    show:SetFromAlpha(0)
    show:SetToAlpha(1)
    fadeOut(group, i * 2, fall)
  end
  return glyph, group
end

local function welcome(button)
  local wave = button.glyph.texture:CreateAnimationGroup()
  for order, swing in ipairs(WAVE) do
    local turn = step(wave, "Rotation", order, swing[2], "IN_OUT")
    turn:SetOrigin("BOTTOM", 0, 0)
    turn:SetDegrees(swing[1])
  end
  local left, leftFlash = marks(button, "welcomeMarksLeft")
  local right, rightFlash = marks(button, "welcomeMarksRight")
  local function settle()
    left:Hide()
    right:Hide()
    if button.reaction then button.glyph:SetGlyph(button.reaction) end
  end
  wave:SetScript("OnFinished", settle)
  wave:SetScript("OnStop", settle)
  local motion = { main = wave, groups = { wave, leftFlash, rightFlash } }
  function motion.start()
    button.glyph:SetGlyph("welcomeHand")
    for _, mark in ipairs({ left, right }) do
      mark:SetDesaturated(false)
      mark:SetAlpha(0)
      mark:Show()
    end
  end
  return motion
end

local BUILDERS = { cheer = cheer, respects = respects, welcome = welcome }

function ReactionMotion.play(button, unit)
  local build = BUILDERS[button.reaction]
  if not build then return end
  ReactionMotion.stop(button)
  button.motions = button.motions or {}
  local motion = button.motions[button.reaction] or build(button)
  button.motions[button.reaction] = motion
  motion.start(unit)
  for _, group in ipairs(motion.groups) do group:Play() end
  button.playing = motion
end

function ReactionMotion.isPlaying(button)
  return button.playing ~= nil and button.playing.main:IsPlaying()
end

function ReactionMotion.stop(button)
  local motion = button.playing
  if not motion then return end
  button.playing = nil
  for _, group in ipairs(motion.groups) do group:Stop() end
end
