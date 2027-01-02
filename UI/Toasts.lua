local _, ns = ...

local Toasts = {}
ns.Toasts = Toasts

local Skin = ns.Skin

local WIDTH = 330
local HEIGHT = 46
local GAP = 6
local ICON = 22
local PICTURE = 30
local ART_UNIT = 2.5
local PLATE = HEIGHT
local INSET = 10
local REACT = 20
local FADE = 0.6
local TIMER = 3
local TIMER_ALPHA = 0.94
local PLATE_TINT = 0.14
local DIVIDER_ALPHA = 0.28
local DEFAULT_FROM_TOP = 160
local MORE_ICON = "Interface\\FriendsFrame\\UI-Toast-ChatInviteIcon"

local HUES = Skin.FEED_HUES
local KINDS = {
  ding = { label = "Level up", hue = HUES.level },
  maxLevel = { label = "Max level" },
  death = { label = "Died", hue = HUES.death },
  newCharacter = { label = "New Character" },
  joined = { label = "Joined" },
  left = { label = "Left", hue = HUES.left },
  goal = { label = "Crew goal" },
  card = { label = "Weekly missions" },
  epic = { label = "Weekly missions" },
  mission = { label = "Weekly missions" },
  gave = { label = "Spare", hue = HUES.spare },
  claimed = { label = "Spare", hue = HUES.spare },
  given = { label = "Spare sent", hue = HUES.spare },
  newProfession = { label = "Profession", hue = HUES.crew },
  professionSkill = { label = "Profession", hue = HUES.crew },
  professionMaxed = { label = "Maxed", hue = HUES.crew },
  legacyPoints = { label = "Legacy" },
  rareFind = { label = "Rare find" },
}
local REACTION = { label = "Reaction" }
local NO_KIND = {}

local SOUNDS = {
  { "UI_BNET_TOAST", "Friend online" },
  { "TELL_MESSAGE", "Whisper" },
  { "IG_PLAYER_INVITE", "Invite" },
  { "IG_QUEST_LIST_COMPLETE", "Quest complete" },
  { "READY_CHECK", "Ready check" },
  { "RAID_WARNING", "Raid warning" },
  { "MAP_PING", "Map ping" },
  { "ALARM_CLOCK_WARNING_3", "Alarm" },
}

local core
local queue
local driver
local toastFrames = {}
local mover

function Toasts.sounds()
  local list = { { key = "none", label = "None" } }
  for _, sound in ipairs(SOUNDS) do
    if SOUNDKIT and SOUNDKIT[sound[1]] then
      list[#list + 1] = { key = sound[1], label = sound[2] }
    end
  end
  return list
end

function Toasts.soundLabel(key)
  for _, sound in ipairs(Toasts.sounds()) do
    if sound.key == key then return sound.label end
  end
  return "None"
end

-- WoW: PlaySound on the "Master" channel is heard with game sounds off.
function Toasts.play(key)
  local id = SOUNDKIT and SOUNDKIT[key]
  if id then PlaySound(id, "Master") end
end

local function position()
  local x, y = core:toastPosition()
  local height = UIParent:GetHeight()
  if not x then
    x, y = UIParent:GetWidth() / 2, height - DEFAULT_FROM_TOP
  end
  return x, y, y > height / 2
end

local function openFeed(toast)
  queue:dismiss(toast)
  ns.Panel.show(toast.entry and toast.entry.opens or "feed")
end

local function hideFullText(self)
  if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function showFullText(self)
  local entry = self.toast and self.toast.entry
  if not (entry and self.text:IsTruncated()) then return hideFullText(self) end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(entry.text, 1, 1, 1, 1, true)
  GameTooltip:Show()
end

local function onClick(self, button)
  hideFullText(self)
  if button == "LeftButton" then openFeed(self.toast) else queue:dismiss(self.toast) end
  Toasts.draw()
end

local function kindStyle(entry)
  if not entry then return NO_KIND, Skin.DIM end
  local look = entry.entryKey and REACTION or KINDS[entry.kind] or NO_KIND
  if entry.highlight then return look, Skin.GOLD end
  return look, look.hue or entry.edge or Skin.WARM
end

local function onReact(self)
  local entry = self:GetParent().toast.entry
  if not (entry and entry.key) or entry.reacted then return end
  local ok, reason = core:react(entry.key)
  entry.reacted = ok or reason == "reacted"
  self:SetReaction(entry.reaction, entry.reacted)
  if ok and entry.reaction == "cheer" then ns.Panel.cheered(entry.memberId) end
end

local function createToast()
  local toast = CreateFrame("Button", nil, UIParent)
  toast:SetSize(WIDTH, HEIGHT)
  toast:SetFrameStrata("HIGH")
  toast:SetClampedToScreen(true)
  Skin.fill(toast, { Skin.WINDOW[1], Skin.WINDOW[2], Skin.WINDOW[3], 0.88 })
  toast.plate = toast:CreateTexture(nil, "BORDER")
  toast.plate:SetPoint("TOPLEFT")
  toast.plate:SetSize(PLATE, HEIGHT)
  toast.divider = toast:CreateTexture(nil, "BORDER", nil, 1)
  toast.divider:SetPoint("TOPRIGHT", toast.plate)
  toast.divider:SetPoint("BOTTOMRIGHT", toast.plate)
  toast.divider:SetWidth(1)
  Skin.snapToPixels(toast.divider)
  toast.track = toast:CreateTexture(nil, "BORDER")
  toast.track:SetColorTexture(Skin.TRACK[1], Skin.TRACK[2], Skin.TRACK[3], Skin.TRACK[4])
  toast.track:SetPoint("BOTTOMLEFT", PLATE, 0)
  toast.track:SetPoint("BOTTOMRIGHT")
  toast.track:SetHeight(TIMER)
  toast.timer = toast:CreateTexture(nil, "ARTWORK")
  toast.timer:SetPoint("BOTTOMLEFT", toast.track)
  toast.timer:SetHeight(TIMER)
  Skin.fill(toast, Skin.HOVER, "HIGHLIGHT")

  toast.picture = Skin.feedPicture(toast, PICTURE, ART_UNIT)
  toast.picture:SetPoint("CENTER", toast.plate)
  toast.picture.back:Hide()
  toast.figure = ns.CampScene.figure(toast)
  toast.figure:SetTarget(ART_UNIT)
  toast.figure:SetPoint("CENTER", toast.picture)
  toast.icon = toast:CreateTexture(nil, "ARTWORK")
  toast.icon:SetSize(ICON, ICON)
  toast.icon:SetPoint("CENTER", toast.plate)
  toast.icon:SetTexture(MORE_ICON)
  toast.icon:SetDesaturated(true)
  Skin.color(toast.icon, Skin.FEED_ICON_COLOR)
  toast.label = Skin.label(toast, "section")
  toast.label:SetPoint("TOPLEFT", PLATE + INSET, -6)
  toast.label:SetWordWrap(false)
  toast.text = Skin.label(toast, "body")
  toast.text:SetWordWrap(false)
  toast.react = Skin.reactionButton(toast, REACT, onReact)
  toast.react:SetPoint("RIGHT", -INSET, 0)

  toast:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  toast:SetScript("OnClick", onClick)
  toast:SetScript("OnEnter", showFullText)
  toast:SetScript("OnLeave", hideFullText)
  toast:Hide()
  return toast
end

local function drawPicture(frame, entry)
  if entry.entryKey then
    frame.picture:SetGlyph(entry.reaction)
  else
    frame.picture:SetKind(entry.kind, entry.icon, entry.edge, entry.glyph)
  end
end

local function drawToast(frame, toast)
  local entry = toast.entry
  local canReact = entry ~= nil and not entry.entryKey and entry.canReact == true
  frame.react:SetShown(canReact)
  if canReact then frame.react:SetReaction(entry.reaction, entry.reacted) end
  local width = WIDTH - PLATE - INSET - (canReact and REACT + 16 or INSET)
  local look, hue = kindStyle(entry)
  local plate = Skin.mix(Skin.WINDOW, hue, PLATE_TINT)
  frame.plate:SetColorTexture(plate[1], plate[2], plate[3], 1)
  frame.divider:SetColorTexture(hue[1], hue[2], hue[3], DIVIDER_ALPHA)
  frame.timer:SetColorTexture(hue[1], hue[2], hue[3], TIMER_ALPHA)
  frame.label:SetShown(look.label ~= nil)
  frame.label:SetWidth(width)
  frame.text:ClearAllPoints()
  if look.label then
    frame.label:SetText(look.label:upper())
    Skin.color(frame.label, hue)
    frame.text:SetPoint("TOPLEFT", frame.label, "BOTTOMLEFT", 0, -3)
  else
    frame.text:SetPoint("LEFT", PLATE + INSET, 1)
  end
  frame.text:SetWidth(width)
  local figure = entry ~= nil and entry.figure
  frame.picture:SetShown(entry ~= nil)
  frame.picture:SetAlpha(figure and 0 or 1)
  frame.icon:SetShown(entry == nil)
  if figure then frame.figure:SetClass(figure, { hat = entry.hat, race = entry.race, sex = entry.sex }) else frame.figure:Hide() end
  if entry then
    drawPicture(frame, entry)
    frame.text:SetText(entry.text)
    Skin.color(frame.text, Skin.TEXT)
  else
    frame.text:SetText(("+%d more in the Feed"):format(toast.more))
    Skin.color(frame.text, Skin.MUTED)
  end
  if GameTooltip:IsOwned(frame) then showFullText(frame) end
end

function Toasts.draw()
  local visible = queue:visible()
  local x, y, down = position()
  local step = (HEIGHT + GAP) * (down and -1 or 1)
  local count = #visible
  for i = 1, count do
    local toast = visible[count - i + 1]
    local frame = toastFrames[i] or createToast()
    toastFrames[i] = frame
    frame.toast = toast
    drawToast(frame, toast)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y + (i - 1) * step)
    frame:Show()
  end
  for i = count + 1, #toastFrames do toastFrames[i]:Hide() end
end

local function hover(now)
  for _, frame in ipairs(toastFrames) do
    if frame:IsShown() then queue:hover(frame.toast, frame:IsMouseOver(), now) end
  end
end

local function fade(now)
  for _, frame in ipairs(toastFrames) do
    if frame:IsShown() then
      local left = frame.toast.hovered and FADE or queue:remaining(frame.toast, now)
      frame:SetAlpha(math.max(0, math.min(1, left / FADE)))
      frame.timer:SetWidth(math.max(1, (WIDTH - PLATE) * queue:share(frame.toast, now)))
    end
  end
end

local function onUpdate()
  local now = GetTime()
  hover(now)
  local changed, sound = queue:update(now, InCombatLockdown())
  if sound then Toasts.play(core:toastSound()) end
  if changed then Toasts.draw() end
  fade(now)
  if queue:isIdle() then driver:Hide() end
end

function Toasts.settingChanged(key, on)
  if key ~= "toasts" or on or not queue then return end
  queue:clear()
  Toasts.draw()
end

function Toasts.show(entry)
  queue:push(entry)
  driver:Show()
end

local function placeMover()
  local x, y, down = position()
  mover:ClearAllPoints()
  mover:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
  mover.hint:SetText(down and "Toasts stack downward from here." or "Toasts stack upward from here.")
  mover.hint:ClearAllPoints()
  mover.done:ClearAllPoints()
  mover.reset:ClearAllPoints()
  if down then
    mover.hint:SetPoint("TOP", mover, "BOTTOM", 0, -6)
    mover.done:SetPoint("TOPRIGHT", mover, "BOTTOM", -4, -24)
    mover.reset:SetPoint("TOPLEFT", mover, "BOTTOM", 4, -24)
  else
    mover.hint:SetPoint("BOTTOM", mover, "TOP", 0, 6)
    mover.done:SetPoint("BOTTOMRIGHT", mover, "TOP", -4, 24)
    mover.reset:SetPoint("BOTTOMLEFT", mover, "TOP", 4, 24)
  end
end

local function moverDropped(self)
  self:StopMovingOrSizing()
  local x, y = self:GetCenter()
  core:setToastPosition(x, y)
  placeMover()
end

local function createMover()
  mover = CreateFrame("Frame", "BFFToastMover", UIParent)
  mover:SetSize(WIDTH, HEIGHT)
  mover:SetFrameStrata("DIALOG")
  mover:SetClampedToScreen(true)
  mover:SetMovable(true)
  mover:EnableMouse(true)
  mover:RegisterForDrag("LeftButton")
  mover:SetScript("OnDragStart", mover.StartMoving)
  mover:SetScript("OnDragStop", moverDropped)
  mover:Hide()
  mover:SetScript("OnHide", function(self)
    local onDone = self.onDone
    self.onDone = nil
    if onDone then onDone() end
  end)
  table.insert(UISpecialFrames, "BFFToastMover")
  Skin.fill(mover, Skin.WINDOW)
  Skin.border(mover, Skin.GOLD)
  local text = Skin.label(mover, "body", Skin.GOLD)
  text:SetPoint("CENTER")
  text:SetText("BFF toasts appear here. Drag to move.")

  mover.hint = Skin.label(mover, "small", Skin.MUTED)
  mover.done = Skin.button(mover, "Done", function() mover:Hide() end, true)
  mover.reset = Skin.button(mover, "Reset", function()
    core:setToastPosition(nil)
    placeMover()
  end)
end

function Toasts.move(onDone)
  if not mover then createMover() end
  mover.onDone = onDone
  placeMover()
  mover:Show()
end

function Toasts.start(theCore)
  core = theCore
  queue = ns.ToastQueue.new(ns.Core.reactionText)
  driver = CreateFrame("Frame")
  driver:Hide()
  driver:SetScript("OnUpdate", onUpdate)
end
