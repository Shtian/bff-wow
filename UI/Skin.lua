local _, ns = ...

local Skin = {}
ns.Skin = Skin

Skin.GOLD = { 1, 0.82, 0.29 }
Skin.TEXT = { 0.91, 0.9, 0.89 }
Skin.MUTED = { 0.68, 0.67, 0.72 }
Skin.DIM = { 0.55, 0.54, 0.6 }
Skin.ONLINE = { 0.44, 0.89, 0.44 }
Skin.OFFLINE = { 0.33, 0.32, 0.37 }
Skin.WINDOW = { 0.055, 0.051, 0.078, 0.97 }
Skin.HEADER = { 0.1, 0.095, 0.13, 1 }
Skin.WARM = { 1, 0.925, 0.784 }
function Skin.hideFrom(list, from)
  for i = from, #list do list[i]:Hide() end
end

function Skin.alpha(color, alpha)
  return { color[1], color[2], color[3], alpha }
end

function Skin.mix(from, to, share)
  return {
    from[1] + (to[1] - from[1]) * share,
    from[2] + (to[2] - from[2]) * share,
    from[3] + (to[3] - from[3]) * share,
  }
end
-- WoW: ElvUI turns the default pixel snapping off.
function Skin.snapToPixels(frame)
  if frame.SetRoundLayoutToNearestPixel then frame:SetRoundLayoutToNearestPixel(true) end
end
function Skin.warm(alpha)
  return Skin.alpha(Skin.WARM, alpha)
end
Skin.SIDEBAR = { 0.03, 0.02, 0.024, 0.3 }
Skin.RAISED = { 0.106, 0.102, 0.137, 1 }
Skin.LINE = Skin.warm(0.075)
Skin.BORDER = Skin.warm(0.1)
Skin.HOVER = Skin.warm(0.05)
Skin.CHIP = Skin.warm(0.13)
Skin.CHIP_HOVER = Skin.warm(0.04)
Skin.RULE = Skin.warm(0.16)
Skin.TIMELINE_NEW = Skin.warm(0.16)
Skin.TIMELINE_OLD = Skin.warm(0.03)
Skin.TRACK = Skin.warm(0.08)
Skin.BAR = { 1, 1, 1, 0.3 }
Skin.XP = { 0.58, 0, 0.55 }
Skin.XP_TRACK = Skin.alpha(Skin.XP, 0.18)
Skin.SECONDARY = Skin.warm(0.06)
Skin.EMBER_DEEP = { 0.94, 0.635, 0.11 }
Skin.SETTLE = { 0.016, 0.012, 0.031, 0.55 }
Skin.LIT_FROM = Skin.alpha(Skin.GOLD, 0.1)
Skin.LIT_TO = Skin.alpha(Skin.GOLD, 0.02)
Skin.LIT_PLATE_FROM = Skin.alpha(Skin.GOLD, 0.15)
Skin.LIT_PLATE_TO = Skin.alpha(Skin.GOLD, 0.03)
Skin.LIT_PLATE_EDGE = Skin.alpha(Skin.GOLD, 0.3)
Skin.LIT_PLATE_TOP = Skin.alpha(Skin.GOLD, 0.55)
Skin.RANK_SHADES = {
  Apprentice = { 57 / 255, 39 / 255, 37 / 255, 1 },
  Journeyman = { 85 / 255, 53 / 255, 42 / 255, 1 },
  Expert = { 119 / 255, 65 / 255, 46 / 255, 1 },
  Artisan = { 153 / 255, 81 / 255, 42 / 255, 1 },
}
Skin.TILE_CAPPED = { 1, 202 / 255, 104 / 255, 1 }
Skin.TILE_NONE = { 1, 1, 1, 0.035 }
Skin.FAINT_MARK = { 1, 1, 1, 0.35 }

Skin.HEADER_HEIGHT = 30

Skin.FEED_ICON_COLOR = { 0.82, 0.8, 0.86 }
Skin.FEED_ICONS = {
  maxLevel = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
  death = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
  newCharacter = "Interface\\FriendsFrame\\UI-Toast-FriendRequestIcon",
  joined = "Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon",
  left = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
  gave = "Interface\\GossipFrame\\VendorGossipIcon",
  claimed = "Interface\\GossipFrame\\VendorGossipIcon",
  given = "Interface\\MINIMAP\\TRACKING\\Mailbox",
}

Skin.FEED_PICTURES = {
  ding = "Interface\\Icons\\Spell_ChargePositive",
  maxLevel = "Interface\\Icons\\Achievement_Level_80",
  death = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
  newCharacter = "Interface\\Icons\\INV_Misc_GroupNeedMore",
  joined = "Interface\\Icons\\INV_Misc_GroupLooking",
  left = "Interface\\Icons\\Ability_Vanish",
  goal = "Interface\\Icons\\Achievement_General",
  gave = "Interface\\Icons\\INV_Misc_Bag_08",
  claimed = "Interface\\Icons\\INV_Misc_Bag_08",
  given = "Interface\\Icons\\INV_Letter_15",
  rareFind = "Interface\\Icons\\INV_Misc_Fish_18",
  catches = "Interface\\Icons\\INV_Misc_Fish_18",
  newProfession = "Interface\\Icons\\INV_Misc_Book_11",
  professionSkill = "Interface\\Icons\\INV_Misc_Book_11",
  professionMaxed = "Interface\\Icons\\INV_Misc_Book_11",
}
local SPARE = { 0.78, 0.6, 1 }
local CREW = { 0.4, 0.75, 1 }
local DEATH = { 0.95, 0.4, 0.36 }
local LEFT = { 0.6, 0.6, 0.66 }
local EDGE_ALPHA = 0.55
Skin.FEED_HUES = {
  level = Skin.ONLINE,
  death = DEATH,
  spare = SPARE,
  crew = CREW,
  left = LEFT,
}

Skin.CHANGE_PICTURES = {
  major = "Interface\\Icons\\Ability_Warrior_BattleShout",
  minor = "Interface\\Icons\\INV_Misc_Gift_01",
  patch = "Interface\\Icons\\INV_Misc_Wrench_01",
}
Skin.CHANGE_EDGES = {
  major = Skin.GOLD,
  minor = Skin.ONLINE,
  patch = LEFT,
}

Skin.TROPHY_HUES = {
  crewLevels = Skin.ONLINE,
  everyone = Skin.ONLINE,
  deaths = DEATH,
  professions = SPARE,
  crewSkill = SPARE,
  everyoneRank = SPARE,
  catches = CREW,
  rares = DEATH,
  cards = CREW,
  epics = Skin.GOLD,
}
Skin.TROPHY_QUALITIES = {
  uncommon = { 0.12, 1, 0 },
  rare = { 0.23, 0.61, 1 },
  epic = { 0.71, 0.36, 0.96 },
  legendary = { 1, 0.5, 0 },
}
Skin.ITEM_QUALITIES = {
  [0] = { 0.62, 0.62, 0.62 },
  [2] = { 0.12, 1, 0 },
  [3] = { 0.23, 0.61, 1 },
  [4] = { 0.71, 0.36, 0.96 },
  [5] = { 1, 0.5, 0 },
}
Skin.ITEM_EDGE_ALPHA = EDGE_ALPHA

local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local getItemIcon = C_Item and C_Item.GetItemIconByID or GetItemIcon

-- WoW: item info is nil until the item is cached; asking starts the load,
-- and GET_ITEM_INFO_RECEIVED fires once it's in.
function Skin.item(itemId)
  local name, _, quality = getItemInfo(itemId)
  return name, getItemIcon(itemId), quality and Skin.ITEM_QUALITIES[quality]
end

function Skin.itemLook(itemId)
  local name, icon, quality = Skin.item(itemId)
  local text = name
  if name and quality then text = Skin.hex(quality) .. name .. "|r" end
  return { text = text, icon = icon, edge = quality }
end
Skin.GOAL_ICONS = {
  crewLevels = "Interface\\Icons\\Achievement_Level_20",
  everyone = "Interface\\Icons\\Achievement_Level_30",
  deaths = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
  professions = "Interface\\Icons\\INV_Misc_Book_11",
  crewSkill = "Interface\\Icons\\INV_Pick_02",
  everyoneRank = "Interface\\Icons\\INV_Misc_Note_06",
  catches = "Interface\\Icons\\INV_Misc_Fish_18",
  rares = "Interface\\Icons\\Ability_Hunter_SniperShot",
  cards = "Interface\\Icons\\INV_Fabric_Linen_02",
  epics = "Interface\\Icons\\INV_Misc_Gem_Topaz_02",
}

Skin.CLEAR_ICONS = {
  dungeon = "Interface\\Icons\\INV_Misc_Head_Human_01",
  raid = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
}

Skin.RARE_ICON = "Interface\\Icons\\INV_Misc_MonsterClaw_04"

Skin.FEED_GLYPHS = {
  ding = "ding",
  maxLevel = "maxLevel",
  death = "death",
  newCharacter = "newCharacter",
  joined = "joined",
  left = "left",
  goal = "goal",
  gave = "spare",
  claimed = "spare",
  given = "given",
  newProfession = "profession",
  professionSkill = "profession",
  professionMaxed = "professionMaxed",
  legacyPoints = "goal",
  card = "patch",
  epic = "patch",
  squares = "patch",
}
local GLYPH_UNIT = 2

function Skin.screenPixel(frame)
  local factor = PixelUtil and PixelUtil.GetPixelToUIUnitFactor and PixelUtil.GetPixelToUIUnitFactor() or 1
  return factor / frame:GetEffectiveScale()
end

function Skin.artUnit(frame, units)
  local pixel = Skin.screenPixel(frame)
  return math.max(1, math.floor(units / pixel + 0.5)) * pixel
end
local artUnit = Skin.artUnit

local function insetPicture(frame)
  local inset = artUnit(frame, 1)
  if frame.inset == inset then return end
  frame.inset = inset
  frame.picture:ClearAllPoints()
  frame.picture:SetPoint("TOPLEFT", inset, -inset)
  frame.picture:SetPoint("BOTTOMRIGHT", -inset, inset)
end

function Skin.feedPicture(parent, size, glyphUnit)
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetSize(size, size)
  Skin.snapToPixels(frame)
  frame.back = frame:CreateTexture(nil, "ARTWORK", nil, 1)
  frame.back:SetAllPoints()
  frame.back:SetColorTexture(Skin.WINDOW[1], Skin.WINDOW[2], Skin.WINDOW[3], 1)
  frame.edge = frame:CreateTexture(nil, "ARTWORK", nil, 2)
  frame.edge:SetAllPoints()
  frame.picture = frame:CreateTexture(nil, "ARTWORK", nil, 3)
  frame.picture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  for _, region in ipairs({ frame.back, frame.edge, frame.picture }) do Skin.snapToPixels(region) end
  insetPicture(frame)
  frame.FitPicture = insetPicture
  function frame:SetPicture(texture, edgeColor)
    local color = edgeColor or Skin.FEED_ICON_COLOR
    self.edge:SetColorTexture(color[1], color[2], color[3], EDGE_ALPHA)
    self.edge:SetShown(edgeColor ~= false)
    self.picture:SetTexture(texture)
    insetPicture(self)
    self.picture:Show()
    if self.glyph then self.glyph:Hide() end
  end
  function frame:SetGlyph(name)
    if not self.glyph then
      self.glyph = Skin.glyph(self, glyphUnit or GLYPH_UNIT)
      self.glyph:SetPoint("CENTER")
    end
    self.glyph:SetGlyph(name)
    self.glyph:Show()
    self.edge:Hide()
    self.picture:Hide()
  end
  function frame:SetKind(kind, icon, edge, ownGlyph)
    local glyph = ownGlyph or Skin.FEED_GLYPHS[kind]
    local picture = icon or Skin.FEED_PICTURES[kind]
    if glyph or not picture then
      self:SetGlyph(glyph or Skin.FEED_GLYPHS.ding)
    else
      self:SetPicture(picture, edge or false)
    end
  end
  return frame
end

Skin.REACTION_ICONS = {
  cheer = "Interface\\Icons\\INV_Misc_MissileSmall_Red",
  respects = "Interface\\Icons\\INV_Misc_Flower_04",
  welcome = "Interface\\Icons\\Achievement_Reputation_01",
}
Skin.REACTION_NAMES = { cheer = "Cheer", respects = "Pay respects", welcome = "Welcome" }

function Skin.reactionGlyph(reaction, size)
  local icon = Skin.REACTION_ICONS[reaction]
  if not icon then return "" end
  return Skin.iconGlyph(icon, size)
end

local function reactionHover(button, over)
  if not button.done then button.glyph:SetAlpha(over and 1 or button.restAlpha) end
  if over and button.reaction then
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(button.done and "You reacted" or Skin.REACTION_NAMES[button.reaction])
    GameTooltip:Show()
  elseif not over then
    GameTooltip:Hide()
  end
end

local PRESS_WINDOW = 1

local function justPressed(button)
  return button.pressedAt ~= nil and GetTime() - button.pressedAt < PRESS_WINDOW
end

function Skin.reactionButton(parent, size, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(size, size)
  button.glyph = Skin.glyph(button, GLYPH_UNIT)
  button.glyph:SetPoint("CENTER")
  button.restAlpha = 0.85
  button:SetScript("OnClick", function(self, ...)
    self.pressedAt = GetTime()
    onClick(self, ...)
  end)
  button:SetScript("OnEnter", function(self) reactionHover(self, true) end)
  button:SetScript("OnLeave", function(self) reactionHover(self, false) end)
  function button:SetReaction(reaction, done)
    local given = done == true and not self.done and reaction == self.reaction and justPressed(self)
    if reaction ~= self.reaction or done ~= true then ns.ReactionMotion.stop(self) end
    self.reaction, self.done = reaction, done == true
    if given then
      self.pressedAt = nil
      ns.ReactionMotion.play(self, artUnit(self.glyph, GLYPH_UNIT))
    end
    if not ns.ReactionMotion.isPlaying(self) then self.glyph:SetGlyph(reaction) end
    self.glyph:SetDesaturated(not self.done)
    self.glyph:SetAlpha(self.done and 1 or self.restAlpha)
  end
  return button
end

local NARROW = "Fonts\\ARIALN.TTF"
local FRIZ = "Fonts\\FRIZQT__.TTF"
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local TINY5 = "Interface\\AddOns\\BFF\\Media\\Tiny5.ttf"
local TINY5_SHOWN = not ({ koKR = true, zhCN = true, zhTW = true })[GetLocale()]

local function font(name, path, size, flags)
  local object = CreateFont(name)
  object:SetFont(path, size, flags or "")
  object:SetTextColor(Skin.TEXT[1], Skin.TEXT[2], Skin.TEXT[3])
  return object
end

Skin.fonts = {
  story = font("BFFFontStory", FRIZ, 22),
  prize = font("BFFFontPrize", FRIZ, 17),
  title = font("BFFFontTitle", FRIZ, 13),
  heading = font("BFFFontHeading", FRIZ, 12),
  label = font("BFFFontLabel", FRIZ, 10),
  section = font("BFFFontSection", FRIZ, 11),
  body = font("BFFFontBody", NARROW, 15),
  text = font("BFFFontText", NARROW, 14),
  small = font("BFFFontSmall", NARROW, 12),
  tiny = font("BFFFontTiny", NARROW, 11),
  iconCount = font("BFFFontIconCount", NARROW, 12, "OUTLINE"),
  figure = font("BFFFontFigure", NARROW, 18),
  campName = font("BFFFontCampName", TINY5_SHOWN and TINY5 or NARROW, 12),
}

Skin.CAMP_NAME_GRID = TINY5_SHOWN and { line = 9, cap = 5, descent = 2 } or nil

function Skin.classColor(classFilename)
  local color = classFilename and RAID_CLASS_COLORS[classFilename]
  if color then return color.r, color.g, color.b end
  return 1, 1, 1
end

function Skin.iconGlyph(texture, size)
  return ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t"):format(texture, size, size)
end

function Skin.hex(color)
  return ("|cff%02x%02x%02x"):format(color[1] * 255, color[2] * 255, color[3] * 255)
end

function Skin.color(target, color)
  if target.SetTextColor then
    target:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  else
    target:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
  end
end

function Skin.fill(frame, color, layer, sublevel)
  local texture = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel)
  texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
  texture:SetAllPoints()
  return texture
end

-- WoW: textures have no corner radius, so the corners are stepped in.
function Skin.chip(frame, color, x, y, radius, layer)
  local chip = { parts = {} }
  local function part()
    local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
    texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    chip.parts[#chip.parts + 1] = texture
    return texture
  end
  local middle = part()
  middle:SetPoint("TOPLEFT", x, -(y + radius))
  middle:SetPoint("BOTTOMRIGHT", -x, y + radius)
  for row = 0, radius - 1 do
    local inset = x + radius - row
    local top = part()
    top:SetPoint("TOPLEFT", inset, -(y + row))
    top:SetPoint("TOPRIGHT", -inset, -(y + row))
    top:SetHeight(1)
    local bottom = part()
    bottom:SetPoint("BOTTOMLEFT", inset, y + row)
    bottom:SetPoint("BOTTOMRIGHT", -inset, y + row)
    bottom:SetHeight(1)
  end
  function chip:SetShown(shown)
    for _, texture in ipairs(self.parts) do texture:SetShown(shown) end
  end
  return chip
end

function Skin.gradient(texture, orientation, from, to)
  texture:SetGradient(orientation, CreateColor(from[1], from[2], from[3], from[4] or 1),
    CreateColor(to[1], to[2], to[3], to[4] or 1))
end

function Skin.litWash(frame, from, to)
  local texture = Skin.fill(frame, { 1, 1, 1, 1 })
  Skin.gradient(texture, "HORIZONTAL", from or Skin.LIT_FROM, to or Skin.LIT_TO)
  return texture
end

function Skin.rule(parent)
  local line = parent:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(1, 1, 1, 1)
  Skin.gradient(line, "HORIZONTAL", Skin.RULE, Skin.alpha(Skin.RULE, 0))
  line:SetHeight(1)
  return line
end

function Skin.edge(frame, side, color, layer)
  local line = frame:CreateTexture(nil, layer or "BORDER")
  line:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
  if side == "TOP" or side == "BOTTOM" then
    line:SetPoint(side .. "LEFT")
    line:SetPoint(side .. "RIGHT")
    line:SetHeight(1)
  else
    line:SetPoint("TOP" .. side)
    line:SetPoint("BOTTOM" .. side)
    line:SetWidth(1)
  end
  return line
end

function Skin.border(frame, color)
  local lines = {}
  for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
    lines[#lines + 1] = Skin.edge(frame, side, color or Skin.BORDER)
  end
  return lines
end

function Skin.label(parent, fontName, color, layer)
  local label = parent:CreateFontString(nil, layer or "OVERLAY")
  label:SetFontObject(Skin.fonts[fontName or "text"])
  label:SetJustifyH("LEFT")
  if color then Skin.color(label, color) end
  return label
end

function Skin.round(parent, texture)
  local mask = parent:CreateMaskTexture()
  mask:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(texture)
  texture:AddMaskTexture(mask)
  return texture
end

-- WoW: the game's Arial Narrow has no glyphs for these icons.
local ICONS = {
  group = { width = 10, height = 9, rects = { { 0, 0, 4, 4 }, { 6, 0, 4, 4 }, { 0, 5, 4, 4 }, { 6, 5, 4, 4 } } },
  filter = { width = 10, height = 8, rects = { { 0, 0, 10, 2 }, { 2, 3, 6, 2 }, { 4, 6, 2, 2 } } },
  chevron = { width = 7, height = 4, rects = { { 0, 0, 7, 1 }, { 1, 1, 5, 1 }, { 2, 2, 3, 1 }, { 3, 3, 1, 1 } } },
  help = { width = 6, height = 10, rects = {
    { 1, 0, 4, 1 }, { 0, 1, 2, 2 }, { 4, 1, 2, 2 }, { 3, 3, 2, 1 }, { 2, 4, 2, 2 }, { 2, 8, 2, 2 },
  } },
  sort = { width = 11, height = 9, rects = {
    { 2, 0, 1, 1 }, { 1, 1, 3, 1 }, { 0, 2, 5, 1 }, { 2, 3, 1, 6 },
    { 8, 0, 1, 6 }, { 6, 6, 5, 1 }, { 7, 7, 3, 1 }, { 8, 8, 1, 1 },
  } },
  bug = { width = 13, height = 13, rects = {
    { 3, 0, 1, 1 }, { 9, 0, 1, 1 }, { 4, 1, 1, 1 }, { 8, 1, 1, 1 },
    { 5, 2, 3, 1 }, { 4, 3, 5, 1 },
    { 1, 4, 1, 1 }, { 11, 4, 1, 1 }, { 2, 5, 9, 1 },
    { 3, 6, 3, 5 }, { 7, 6, 3, 5 }, { 4, 11, 2, 1 }, { 7, 11, 2, 1 }, { 5, 12, 3, 1 },
    { 0, 7, 3, 1 }, { 10, 7, 3, 1 },
    { 2, 9, 1, 1 }, { 10, 9, 1, 1 }, { 1, 10, 1, 1 }, { 11, 10, 1, 1 },
  } },
  message = { width = 12, height = 11, rects = {
    { 2, 0, 8, 1 }, { 1, 1, 1, 1 }, { 10, 1, 1, 1 },
    { 0, 2, 1, 5 }, { 11, 2, 1, 5 }, { 1, 7, 1, 1 }, { 10, 7, 1, 1 },
    { 2, 8, 2, 1 }, { 6, 8, 4, 1 }, { 3, 9, 1, 2 }, { 5, 9, 1, 1 }, { 4, 10, 1, 1 },
    { 2, 4, 2, 2 }, { 5, 4, 2, 2 }, { 8, 4, 2, 2 },
  } },
}

local function layOutIcon(icon)
  local unit = artUnit(icon, 1)
  icon:SetSize(icon.spec.width * unit, icon.spec.height * unit)
  for i, rect in ipairs(icon.spec.rects) do
    local part = icon.parts[i]
    part:ClearAllPoints()
    part:SetPoint("TOPLEFT", rect[1] * unit, -rect[2] * unit)
    part:SetSize(rect[3] * unit, rect[4] * unit)
  end
end

local SPARK = { width = 5, height = 5, rects = { { 2, 0, 1, 5 }, { 0, 2, 5, 1 }, { 2, 2, 1, 1 } } }
local SPARK_ARMS = 0.75
local SPARK_GAP = 6

local function spark(parent)
  local icon = CreateFrame("Frame", nil, parent)
  icon.spec = SPARK
  icon.parts = {}
  for i = 1, #SPARK.rects do
    local part = icon:CreateTexture(nil, "ARTWORK", nil, i == #SPARK.rects and 1 or 0)
    part:SetColorTexture(1, 1, 1, 1)
    icon.parts[i] = part
  end
  local arms = Skin.alpha(Skin.EMBER_DEEP, SPARK_ARMS)
  Skin.color(icon.parts[1], arms)
  Skin.color(icon.parts[2], arms)
  Skin.color(icon.parts[3], Skin.GOLD)
  layOutIcon(icon)
  icon:SetScript("OnShow", layOutIcon)
  return icon
end

function Skin.sectionLabel(parent, x, y, point)
  local label = Skin.label(parent, "section", Skin.MUTED)
  local lead = spark(parent)
  lead:SetPoint(point or "LEFT", x, y)
  label:SetPoint("LEFT", lead, "RIGHT", SPARK_GAP, 0)
  label.spark = lead
  return label
end

function Skin.icon(parent, kind, color)
  local icon = CreateFrame("Frame", nil, parent)
  icon.spec = ICONS[kind]
  icon.parts = {}
  for i = 1, #icon.spec.rects do
    local part = icon:CreateTexture(nil, "ARTWORK")
    part:SetColorTexture(1, 1, 1, 1)
    icon.parts[i] = part
  end
  layOutIcon(icon)
  -- WoW: the UI scale can change while the icon is hidden.
  icon:SetScript("OnShow", layOutIcon)
  function icon:SetColor(value)
    for _, part in ipairs(self.parts) do part:SetVertexColor(value[1], value[2], value[3], value[4] or 1) end
  end
  icon:SetColor(color or Skin.TEXT)
  return icon
end

function Skin.leadIcon(button, kind, color)
  local icon = Skin.icon(button, kind, color)
  local room = icon:GetWidth() + 4
  button.label:ClearAllPoints()
  button.label:SetPoint("CENTER", room / 2, 0)
  icon:SetPoint("RIGHT", button.label, "LEFT", -4, 0)
  button.icon = icon
  return room
end

local function layOutGlyph(glyph)
  local art = glyph.name and ns.CampSheet.glyphs.art[glyph.name]
  if not art then return end
  local unit = artUnit(glyph, glyph.unit)
  glyph:SetSize(art[3] * unit, art[4] * unit)
end

function Skin.glyph(parent, unit)
  local glyph = CreateFrame("Frame", nil, parent)
  glyph.unit = unit
  Skin.snapToPixels(glyph)
  glyph.texture = glyph:CreateTexture(nil, "ARTWORK", nil, 4)
  glyph.texture:SetAllPoints()
  local sheet = ns.CampSheet.glyphs
  -- WoW: the "NEAREST" filter keeps texels square; the default one blurs them.
  glyph.texture:SetTexture(sheet.file, "CLAMP", "CLAMP", "NEAREST")
  glyph:SetScript("OnShow", layOutGlyph)
  function glyph:SetGlyph(name)
    local art = sheet.art[name]
    self.name = name
    self.texture:SetTexCoord(art[1] / sheet.width, (art[1] + art[3]) / sheet.width,
      art[2] / sheet.height, (art[2] + art[4]) / sheet.height)
    layOutGlyph(self)
  end
  function glyph:SetDesaturated(on) self.texture:SetDesaturated(on) end
  return glyph
end

function Skin.badge(parent, fontName, textColor, plateColor)
  local plate = CreateFrame("Frame", nil, parent)
  plate:SetHeight(14)
  Skin.fill(plate, plateColor or Skin.warm(0.08))
  plate.label = Skin.label(plate, fontName or "small", textColor or Skin.TEXT)
  plate.label:SetPoint("CENTER", 0, 0)
  function plate:SetText(text)
    self.label:SetText(text)
    self:SetWidth(math.max(self.label:GetStringWidth() + 8, self:GetHeight()))
  end
  return plate
end

Skin.UNREAD_DOT = 6

function Skin.unreadDot(parent)
  local dot = Skin.fill(parent, Skin.GOLD, "ARTWORK")
  dot:ClearAllPoints()
  dot:SetSize(Skin.UNREAD_DOT, Skin.UNREAD_DOT)
  Skin.round(parent, dot)
  return dot
end

local PILL = { 0.16, 0.15, 0.17 }
local PILL_HEIGHT = 16
local PILL_PADDING = 22
local PILL_DOT_LEFT = 7
local PILL_LABEL_SHIFT = 5

local function roundEnds(frame, height, layer)
  local parts = {}
  local function part()
    local texture = frame:CreateTexture(nil, layer)
    texture:SetColorTexture(1, 1, 1, 1)
    parts[#parts + 1] = texture
    return texture
  end
  -- WoW: textures have no corner radius.
  for _, side in ipairs({ "LEFT", "RIGHT" }) do
    local cap = part()
    cap:SetSize(height, height)
    cap:SetPoint(side)
    Skin.round(frame, cap)
  end
  local middle = part()
  middle:SetPoint("TOPLEFT", height / 2, 0)
  middle:SetPoint("BOTTOMRIGHT", -height / 2, 0)
  return parts
end

function Skin.newsPill(parent)
  local pill = CreateFrame("Frame", nil, parent)
  pill:SetHeight(PILL_HEIGHT)
  local parts = roundEnds(pill, PILL_HEIGHT, "BACKGROUND")
  for _, texture in ipairs(parts) do Skin.color(texture, PILL) end
  local dot = Skin.unreadDot(pill)
  local label = Skin.label(pill, "tiny", Skin.WARM)
  label:SetPoint("CENTER", PILL_LABEL_SHIFT, 0)
  function pill:SetNews(text)
    self:SetShown(text ~= nil)
    if not text then return end
    local isDotAlone = text == ""
    label:SetText(text)
    for _, texture in ipairs(parts) do texture:SetShown(not isDotAlone) end
    dot:ClearAllPoints()
    dot:SetPoint("LEFT", isDotAlone and (PILL_HEIGHT - Skin.UNREAD_DOT) / 2 or PILL_DOT_LEFT, 0)
    self:SetWidth(isDotAlone and PILL_HEIGHT or label:GetStringWidth() + PILL_PADDING)
  end
  return pill
end

local function drawPixelRow(art, y, row, colors, unit)
  local from = 1
  while from <= #row do
    local key, to = row:sub(from, from), from
    while row:sub(to + 1, to + 1) == key do to = to + 1 end
    if colors[key] then
      local bit = art:CreateTexture(nil, "ARTWORK")
      bit:SetColorTexture(unpack(colors[key]))
      bit:SetPoint("TOPLEFT", (from - 1) * unit, -y * unit)
      bit:SetSize((to - from + 1) * unit, unit)
    end
    from = to + 1
  end
end

function Skin.pixelArt(parent, rows, colors, unit)
  local art = CreateFrame("Frame", nil, parent)
  art:SetSize(#rows[1] * unit, #rows * unit)
  for i, row in ipairs(rows) do drawPixelRow(art, i - 1, row, colors, unit) end
  return art
end

local FOREVER_MARK = "Interface\\AddOns\\BFF\\Media\\Forever"
local FOREVER_MARK_WIDTH = 18
local FOREVER_MARK_HEIGHT = 9

function Skin.foreverMark(parent, color)
  local mark = parent:CreateTexture(nil, "ARTWORK")
  mark:SetTexture(FOREVER_MARK)
  mark:SetSize(FOREVER_MARK_WIDTH, FOREVER_MARK_HEIGHT)
  Skin.color(mark, color or Skin.MUTED)
  return mark
end

function Skin.foreverGlyph(color)
  return ("|T%s:%d:%d:0:0:64:32:0:64:0:32:%d:%d:%d|t"):format(FOREVER_MARK, FOREVER_MARK_HEIGHT,
    FOREVER_MARK_WIDTH, color[1] * 255, color[2] * 255, color[3] * 255)
end

local GOLD_EDGE = Skin.alpha(Skin.GOLD, 0.8)
local PRIMARY = Skin.mix(Skin.RAISED, Skin.TEXT, 0.05)

local function look(button)
  local enabled = button:IsEnabled()
  local gold = button.primary and enabled
  local over = enabled and button:IsMouseOver()
  local fill = gold and PRIMARY or Skin.SECONDARY
  button.background:SetColorTexture(unpack(fill))
  local edge = gold and (over and Skin.GOLD or GOLD_EDGE) or Skin.BORDER
  for _, line in ipairs(button.lines) do line:SetColorTexture(unpack(edge)) end
  button.hover:SetShown(over)
  Skin.color(button.label, gold and Skin.WARM or enabled and Skin.TEXT or Skin.DIM)
end

local BUTTON_WIDTH, BUTTON_PAD = 96, 12

function Skin.button(parent, text, onClick, primary)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(BUTTON_WIDTH, 24)
  button.primary = primary == true
  button.background = Skin.fill(button, Skin.SECONDARY)
  button.lines = Skin.border(button, Skin.BORDER)
  button.hover = Skin.fill(button, Skin.warm(0.06), "HIGHLIGHT")
  button.hover:SetBlendMode("ADD")
  local pushed = Skin.fill(button, Skin.alpha(Skin.WINDOW, 0.45), "ARTWORK")
  button:SetPushedTexture(pushed)
  button.label = Skin.label(button, "text")
  button.label:SetPoint("CENTER")
  button.label:SetText(text)
  button:SetFontString(button.label)
  button:SetPushedTextOffset(0, -1)
  look(button)
  button:SetScript("OnClick", onClick)
  for _, event in ipairs({ "OnEnter", "OnLeave", "OnEnable", "OnDisable" }) do
    button:SetScript(event, look)
  end
  function button:SetPrimary(on)
    self.primary = on
    look(self)
  end
  function button:SetFittedText(words)
    self:SetText(words)
    self:SetWidth(math.max(BUTTON_WIDTH, self.label:GetStringWidth() + 2 * BUTTON_PAD))
  end
  return button
end

function Skin.checkbox(parent, text, onClick)
  local check = CreateFrame("CheckButton", nil, parent)
  check:SetSize(14, 14)
  local box = Skin.fill(check, { 1, 1, 1, 0.04 })
  Skin.border(check, { 1, 1, 1, 0.25 })
  local tick = Skin.fill(check, Skin.GOLD, "ARTWORK")
  tick:ClearAllPoints()
  tick:SetPoint("TOPLEFT", 3, -3)
  tick:SetPoint("BOTTOMRIGHT", -3, 3)
  check:SetCheckedTexture(tick)
  local hoverTexture = Skin.fill(check, { 1, 1, 1, 0.1 }, "HIGHLIGHT")
  hoverTexture:SetAllPoints(box)
  check.label = Skin.label(check, "small", Skin.MUTED)
  check.label:SetPoint("LEFT", check, "RIGHT", 6, 0)
  check.label:SetText(text)
  check:SetHitRectInsets(0, -(check.label:GetStringWidth() + 6), 0, 0)
  check:SetScript("OnClick", onClick)
  return check
end

Skin.SWITCH_ON = Skin.EMBER_DEEP
Skin.SWITCH_OFF = Skin.OFFLINE
Skin.SWITCH_KNOB_ON = Skin.HEADER
Skin.SWITCH_KNOB_OFF = Skin.MUTED
local SWITCH_WIDTH, SWITCH_HEIGHT = 28, 16
local KNOB, KNOB_INSET = 14, 1
local SWITCH_SLIDE = 0.12

function Skin.switch(parent)
  local switch = CreateFrame("Frame", nil, parent)
  switch:SetSize(SWITCH_WIDTH, SWITCH_HEIGHT)
  local track = roundEnds(switch, SWITCH_HEIGHT, "ARTWORK")
  local knob = switch:CreateTexture(nil, "OVERLAY")
  knob:SetColorTexture(1, 1, 1, 1)
  knob:SetSize(KNOB, KNOB)
  Skin.round(switch, knob)

  local travel = SWITCH_WIDTH - KNOB - 2 * KNOB_INSET
  local function place(share)
    knob:ClearAllPoints()
    knob:SetPoint("LEFT", KNOB_INSET + travel * share, 0)
  end
  local function slide(self, elapsed)
    self.share = self.on and math.min(1, self.share + elapsed / SWITCH_SLIDE)
      or math.max(0, self.share - elapsed / SWITCH_SLIDE)
    place(self.share)
    if self.share == (self.on and 1 or 0) then self:SetScript("OnUpdate", nil) end
  end

  function switch:SetOn(on, animate)
    on = on and true or false
    if self.on == on then return end
    self.on = on
    local color = on and Skin.SWITCH_ON or Skin.SWITCH_OFF
    for _, texture in ipairs(track) do Skin.color(texture, color) end
    Skin.color(knob, on and Skin.SWITCH_KNOB_ON or Skin.SWITCH_KNOB_OFF)
    if animate and self:IsVisible() then
      self:SetScript("OnUpdate", slide)
    else
      self:SetScript("OnUpdate", nil)
      self.share = on and 1 or 0
      place(self.share)
    end
  end

  function switch:SetEnabled(enabled)
    self:SetAlpha(enabled and 1 or 0.4)
  end

  switch.share = 0
  switch:SetOn(false)
  return switch
end

function Skin.editBox(parent, width)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetSize(width, 24)
  box:SetFontObject(Skin.fonts.text)
  box:SetTextInsets(8, 8, 0, 0)
  box:SetAutoFocus(false)
  Skin.fill(box, { 0, 0, 0, 0.35 })
  Skin.border(box, Skin.BORDER)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  return box
end

-- WoW: the click that focuses an EditBox places its cursor after OnEditFocusGained,
-- undoing a selection made there.
function Skin.linkBox(window, width, url)
  local box = Skin.editBox(window, width)
  box:SetFontObject(Skin.fonts.small)
  box:SetText(url)
  box:SetCursorPosition(0)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(url)
      self:HighlightText()
    end
  end)
  -- WoW: script handlers pass their own arguments, which HighlightText reads as start and stop.
  local function selectAll(self) self:HighlightText() end
  box:SetScript("OnEditFocusGained", selectAll)
  box:SetScript("OnMouseUp", selectAll)
  box:SetScript("OnEditFocusLost", function(self)
    self:HighlightText(0, 0)
    self:SetCursorPosition(0)
  end)
  box:SetScript("OnEscapePressed", function() window:Hide() end)
  return box
end

function Skin.copyWindow(name, width, height, titleText, introText)
  local inset = 14
  local window = Skin.window(name, width, titleText)
  window:SetHeight(height)
  window:SetPoint("CENTER")

  local intro = Skin.label(window, "small", Skin.MUTED)
  intro:SetPoint("TOPLEFT", inset, -Skin.HEADER_HEIGHT - 10)
  intro:SetPoint("RIGHT", -inset, 0)
  intro:SetJustifyH("LEFT")
  intro:SetText(introText)

  local close = Skin.button(window, CLOSE, function() window:Hide() end, true)
  close:SetPoint("BOTTOMRIGHT", -inset, inset)

  local plate = CreateFrame("Frame", nil, window)
  plate:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -10)
  plate:SetPoint("RIGHT", -inset, 0)
  plate:SetPoint("BOTTOM", close, "TOP", 0, 10)
  Skin.fill(plate, { 0, 0, 0, 0.35 })
  Skin.border(plate, Skin.BORDER)

  local scroller = CreateFrame("ScrollFrame", nil, plate)
  scroller:SetPoint("TOPLEFT", 8, -6)
  scroller:SetPoint("BOTTOMRIGHT", -8, 6)
  scroller:EnableMouseWheel(true)
  scroller:SetScript("OnMouseWheel", function(self, delta)
    local scroll = self:GetVerticalScroll() - delta * 40
    self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), scroll)))
  end)

  local box = CreateFrame("EditBox", nil, scroller)
  box:SetMultiLine(true)
  box:SetMaxLetters(0)
  box:SetAutoFocus(false)
  box:SetFontObject(Skin.fonts.small)
  box:SetWidth(width - 2 * inset - 16)
  scroller:SetScrollChild(box)
  scroller:SetScript("OnSizeChanged", function(_, scrollWidth) box:SetWidth(scrollWidth) end)
  box:SetScript("OnCursorChanged", function(_, _, y, _, lineHeight)
    local top = -y
    local offset = scroller:GetVerticalScroll()
    local visible = scroller:GetHeight()
    if top < offset then
      scroller:SetVerticalScroll(top)
    elseif top + lineHeight > offset + visible then
      scroller:SetVerticalScroll(top + lineHeight - visible)
    end
  end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(window.text)
      self:HighlightText()
    end
  end)
  box:SetScript("OnEscapePressed", function() window:Hide() end)
  window:SetScript("OnHide", function() box:ClearFocus() end)

  function window.ShowText(_, text)
    window.text = text
    window:Show()
    box:SetText(text)
    box:SetCursorPosition(0)
    scroller:SetVerticalScroll(0)
    box:SetFocus()
    box:HighlightText()
  end
  return window
end

function Skin.closeButton(parent, target)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(22, 22)
  local hoverTexture = Skin.fill(button, Skin.HOVER, "HIGHLIGHT")
  hoverTexture:SetBlendMode("ADD")
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture("Interface\\Buttons\\UI-StopButton")
  icon:SetSize(12, 12)
  icon:SetPoint("CENTER")
  icon:SetDesaturated(true)
  Skin.color(icon, Skin.MUTED)
  button:SetScript("OnClick", function() target:Hide() end)
  return button
end

function Skin.headerButton(parent, kind, tooltip, onClick)
  local button = CreateFrame("Button", nil, parent)
  button:SetSize(22, 22)
  local hoverTexture = Skin.fill(button, Skin.HOVER, "HIGHLIGHT")
  hoverTexture:SetBlendMode("ADD")
  button.icon = Skin.icon(button, kind, Skin.MUTED)
  button.icon:SetPoint("CENTER")
  button:SetScript("OnClick", onClick)
  button:SetScript("OnEnter", function(self)
    self.icon:SetColor(Skin.TEXT)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(tooltip)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function(self)
    self.icon:SetColor(Skin.MUTED)
    GameTooltip:Hide()
  end)
  return button
end

function Skin.helpIcon(parent, title, lines)
  local help = CreateFrame("Button", nil, parent)
  help:SetSize(16, 16)
  help.icon = Skin.icon(help, "help", Skin.MUTED)
  help.icon:SetPoint("CENTER")
  function help.show(owner)
    help.icon:SetColor(Skin.TEXT)
    GameTooltip:SetOwner(owner or help, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title, 1, 1, 1)
    for _, line in ipairs(lines) do
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(line, nil, nil, nil, true)
    end
    GameTooltip:Show()
  end
  function help.hide()
    help.icon:SetColor(Skin.MUTED)
    GameTooltip:Hide()
  end
  help:SetScript("OnEnter", function(self) self.show() end)
  help:SetScript("OnLeave", function(self) self.hide() end)
  return help
end

function Skin.window(name, width, titleText)
  local frame = CreateFrame("Frame", name, UIParent)
  frame:SetWidth(width)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:Hide()
  table.insert(UISpecialFrames, name)

  Skin.fill(frame, Skin.WINDOW)
  Skin.border(frame, Skin.BORDER)

  local header = CreateFrame("Frame", nil, frame)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(Skin.HEADER_HEIGHT - 1)
  Skin.fill(header, Skin.HEADER)
  Skin.edge(header, "BOTTOM", Skin.LINE)
  frame.header = header

  frame.title = header:CreateFontString(nil, "OVERLAY")
  frame.title:SetFontObject(Skin.fonts.title)
  Skin.color(frame.title, Skin.GOLD)
  frame.title:SetPoint("LEFT", 12, 0)
  frame.title:SetText(titleText)

  frame.close = Skin.closeButton(header, frame)
  frame.close:SetPoint("RIGHT", -4, 0)
  frame.headerRight = Skin.label(header, "small", Skin.MUTED)
  frame.headerRight:SetJustifyH("RIGHT")
  frame.headerRight:SetPoint("RIGHT", frame.close, "LEFT", -6, 0)
  return frame
end

local Animation = {}
Animation.__index = Animation

function Animation:Play(delay)
  self.group:Stop()
  if self.prepare then self.prepare() end
  for _, animation in ipairs(self.delayed) do animation:SetStartDelay(delay or 0) end
  self.group:Play()
end

function Animation:Stop()
  self.group:Stop()
end

local function animation(group, delayed, prepare)
  return setmetatable({ group = group, delayed = delayed, prepare = prepare }, Animation)
end

function Skin.stamp(frame, scale, duration)
  local group = frame:CreateAnimationGroup()
  local grow = group:CreateAnimation("Scale")
  grow:SetScaleFrom(scale, scale)
  grow:SetScaleTo(1, 1)
  grow:SetOrigin("CENTER", 0, 0)
  grow:SetDuration(duration)
  grow:SetSmoothing("OUT")
  local fade = group:CreateAnimation("Alpha")
  fade:SetFromAlpha(0)
  fade:SetToAlpha(1)
  fade:SetDuration(duration * 0.6)
  fade:SetSmoothing("OUT")
  return animation(group, { grow, fade })
end

function Skin.sweep(frame, width, color, duration)
  local clip = CreateFrame("Frame", nil, frame)
  clip:SetAllPoints()
  clip:SetClipsChildren(true)
  clip:SetFrameLevel(frame:GetFrameLevel() + 5)
  local band = CreateFrame("Frame", nil, clip)
  band:SetPoint("TOPRIGHT", clip, "TOPLEFT")
  band:SetPoint("BOTTOMRIGHT", clip, "BOTTOMLEFT")
  band:SetWidth(width)
  local clear = Skin.alpha(color, 0)
  for i, side in ipairs({ "LEFT", "RIGHT" }) do
    local half = band:CreateTexture(nil, "OVERLAY")
    half:SetColorTexture(1, 1, 1, 1)
    half:SetBlendMode("ADD")
    half:SetPoint("TOP" .. side)
    half:SetPoint("BOTTOM" .. side)
    half:SetWidth(width / 2)
    Skin.gradient(half, "HORIZONTAL", i == 1 and clear or color, i == 1 and color or clear)
  end
  local group = band:CreateAnimationGroup()
  local move = group:CreateAnimation("Translation")
  move:SetDuration(duration)
  move:SetSmoothing("IN_OUT")
  -- WoW: a frame's set width is there at once; a region sized by anchors
  -- reads 0 until layout runs.
  return animation(group, { move }, function() move:SetOffset(frame:GetWidth() + width, 0) end)
end

local function ring(frame, outset, thickness, color)
  local function line()
    local texture = frame:CreateTexture(nil, "OVERLAY")
    texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    texture:SetBlendMode("ADD")
    return texture
  end
  local top, bottom, left, right = line(), line(), line(), line()
  top:SetPoint("TOPLEFT", -outset, outset)
  top:SetPoint("TOPRIGHT", outset, outset)
  top:SetHeight(thickness)
  bottom:SetPoint("BOTTOMLEFT", -outset, -outset)
  bottom:SetPoint("BOTTOMRIGHT", outset, -outset)
  bottom:SetHeight(thickness)
  left:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
  left:SetPoint("BOTTOMLEFT", bottom, "TOPLEFT")
  left:SetWidth(thickness)
  right:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT")
  right:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
  right:SetWidth(thickness)
end

function Skin.shine(frame, color, duration)
  local glow = CreateFrame("Frame", nil, frame)
  glow:SetAllPoints()
  glow:SetFrameLevel(frame:GetFrameLevel() + 5)
  glow:SetAlpha(0)
  ring(glow, 1, 2, color)
  ring(glow, 3, 2, Skin.alpha(color, 0.35))
  local group = glow:CreateAnimationGroup()
  local rise = group:CreateAnimation("Alpha")
  rise:SetFromAlpha(0)
  rise:SetToAlpha(1)
  rise:SetDuration(duration / 3)
  rise:SetSmoothing("OUT")
  rise:SetOrder(1)
  local fall = group:CreateAnimation("Alpha")
  fall:SetFromAlpha(1)
  fall:SetToAlpha(0)
  fall:SetDuration(duration * 2 / 3)
  fall:SetSmoothing("IN")
  fall:SetOrder(2)
  return animation(group, { rise })
end
