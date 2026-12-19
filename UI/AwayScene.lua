local _, ns = ...

local AwayScene = {}
ns.AwayScene = AwayScene

local MEDIA = "Interface\\AddOns\\BFF\\Media\\"
local Sheet = ns.CampSheet

local function position(scene, slot)
  return slot.x * scene:GetWidth() / scene.sheet.w, -slot.y * scene:GetHeight() / scene.sheet.h
end

local function place(scene, actor, look, slot)
  actor:Hide()
  actor.look = nil
  if not slot or not look then return end
  actor.look = { race = look.race, sex = look.sex, hat = look.hat, pet = slot.pet and look.pet }
  actor.class, actor.slot = look.classFilename, slot
  actor:SetTarget(slot.size)
  actor:ClearAllPoints()
  local unit = ns.CampScene.artUnit(actor, slot.size)
  local x, y = position(scene, slot)
  actor:SetPoint("BOTTOMRIGHT", scene, "TOPLEFT", x + 6 * unit, y)
  actor:SetClass(actor.class, actor.look, slot.pose)
end

local function animate(scene)
  local sheet = scene.sheet
  local index = scene.tick % #sheet.frames
  if sheet.sequence then index = sheet.sequence[scene.tick % #sheet.sequence + 1] end
  scene.art:SetTexCoord(unpack(sheet.frames[index + 1]))
  local actor = scene.actor
  if not actor.look then return end
  local pose = actor.slot.pose
  if sheet.secondPose and index == 1 then pose = sheet.secondPose end
  if scene.wave and scene.tick < scene.wave then pose = scene.tick % 2 == 0 and "wave1" or "wave2" end
  if scene.hop and scene.tick < scene.hop then pose = "hop" end
  if pose ~= actor.body then actor:SetClass(actor.class, actor.look, pose) end
end

local function update(scene, elapsed)
  scene.elapsed = scene.elapsed + elapsed
  if scene.elapsed < 0.18 then return end
  scene.elapsed = 0
  scene.tick = scene.tick + 1
  animate(scene)
end

function AwayScene.new(parent)
  local scene = CreateFrame("Frame", nil, parent)
  scene.art = scene:CreateTexture(nil, "BACKGROUND")
  scene.art:SetAllPoints()
  scene.actor = ns.CampScene.figure(scene)
  scene.companion = ns.CampScene.figure(scene)
  scene.flower = scene:CreateTexture(nil, "ARTWORK")
  scene.flower:SetTexture(Sheet.file, "CLAMP", "CLAMP", "NEAREST")
  local flower = Sheet.sprites.flower
  scene.flower:SetTexCoord(flower[1] / Sheet.width, (flower[1] + flower[3]) / Sheet.width,
    flower[2] / Sheet.height, (flower[2] + flower[4]) / Sheet.height)
  scene.flower:SetSize(18, 24)

  function scene:Draw(name, item)
    self.item = item
    self.sheet = ns.AwaySheet[name]
    self.art:SetTexture(MEDIA .. self.sheet.file, "CLAMP", "CLAMP", "NEAREST")
    self.elapsed, self.tick, self.hop, self.wave = 0, 0, nil, nil
    local slot = self.sheet.flower
    if slot then
      self.flower:ClearAllPoints()
      self.flower:SetPoint("BOTTOM", self, "TOPLEFT", position(self, slot))
    end
    self.flower:SetShown(slot and item.action and (item.action.reacted or item.action.flower) or false)
    place(self, self.actor, item.figure, self.sheet.actor)
    place(self, self.companion, item.companion, self.sheet.companion)
    animate(self)
    self:Show()
  end

  function scene:Respond(kind)
    if kind == "respects" and self.sheet.flower then self.flower:Show() end
    if kind == "welcome" then self.wave = self.tick + 6 end
    if kind == "cheer" then self.hop = self.tick + 2 end
    animate(self)
  end

  scene:SetScript("OnUpdate", update)
  scene:Hide()
  return scene
end
