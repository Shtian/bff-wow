local _, ns = ...

local DungeonsTab = {}
ns.DungeonsTab = DungeonsTab

local Skin = ns.Skin

local GOLD = Skin.GOLD
local TEXT = Skin.TEXT
local MUTED = Skin.MUTED
local DIM = Skin.DIM
local ONLINE = Skin.ONLINE
local OFFLINE = Skin.OFFLINE

local SMALL = "text"
local TINY = "small"
local FONT_FOR = { small = SMALL, tiny = TINY }

local INSET = 12
local TOOLBAR = 36
local OVERVIEW = 38
local ROW = 21
local ROWS_TOP = 20
local LABEL_HEIGHT = 20
local AXIS = 20
local LANE = 23
local BAR = 20
local ONLINE_DOT = 6
local DOT = 7
local RING = 2
local KEYLINE = 1
local WHEEL_STEP = 48
local DASH = 3
local CLICK_SLOP = 4
local FADED = 0.3
local SHARED = { 1, 1, 1, 0.6 }
local MENU_WIDTH = 300
local MENU_PAD = 10
local DECADE = Skin.warm(0.022)
local YOU_LINE = Skin.warm(0.28)
local GUIDE = Skin.warm(0.16)
local PLATE = {
  fits = { color = Skin.warm(0.2), cap = { 1, 1, 1, 0.75 } },
  other = { dither = "half", color = Skin.warm(0.13), cap = Skin.warm(0.22) },
  past = { dither = "quarter", color = Skin.warm(0.09) },
  attunement = { dither = "quarter", color = Skin.warm(0.16) },
}
local CAP_WIDTH = 2
local NAME_INSET = 6
local MIN_LABEL = 40
local PAST_ALPHA = 0.78
local RANGE_SHADE = { 1, 1, 1, 0.1 }
local RANGE_EDGE = { 1, 1, 1, 0.55 }
local HEAD_GAP = 4
local GROUND = 2
local STRIP_BASE = Skin.warm(0.24)
local STRIP_WINDOW = Skin.warm(0.1)
local STRIP_WINDOW_EDGE = Skin.warm(0.52)
local STRIP_Y = 11
local STRIP_OFFLINE = 0.65
local HOP_EVERY = 4.2
local HOP_FOR = 0.25
local GLIDE_FROM = 260
local GLIDE_TIME = 0.7

local view
local page
local core
local lit = false
local opening = true
local selected = {}
local barFrames = {}
local labelFrames, dotFrames, stemTextures = {}, {}, {}
local tickTextures, numberLabels, overviewTicks = {}, {}, {}
local headFrames, decadeTextures = {}, {}
local overviewLabels, overviewDots = {}, {}

local function classHex(classFilename)
  local r, g, b = Skin.classColor(classFilename)
  return Skin.hex({ r, g, b })
end

local function colored(text, color)
  return Skin.hex(color) .. text .. "|r"
end

local measurers = {}
local function measure(text, font)
  local label = measurers[font]
  if not label then
    label = Skin.label(view, FONT_FOR[font])
    label:Hide()
    measurers[font] = label
  end
  label:SetText(text)
  return math.ceil(label:GetStringWidth())
end

local function layout()
  return ns.Core.DUNGEONS_LAYOUT
end

local function rows()
  return view.data and view.data.rows or layout().rows
end

local function rowY(row)
  return ROWS_TOP + (rows() - row) * ROW
end

local function headHeight()
  return lit and math.ceil(ns.CampScene.HEAD_ROWS * ns.CampScene.artUnit(view, ns.CampScene.FIGURE_TARGET)) or 0
end

local function railY()
  if lit then return ROWS_TOP + rows() * ROW + HEAD_GAP + headHeight() end
  return ROWS_TOP + rows() * ROW + 6
end

local function axisY()
  return railY() + (lit and 8 or 14)
end

local function laneY(lane)
  return axisY() + AXIS + 6 + (lane - 1) * LANE
end

local function showTooltip(owner)
  if not owner.tooltip then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  owner.tooltip(owner)
  GameTooltip:Show()
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function line(text, color)
  color = color or TEXT
  GameTooltip:AddLine(text, color[1], color[2], color[3])
end

local function characterLine(character, extra)
  local parts = {
    classHex(character.classFilename) .. character.fullName .. "|r",
    colored(tostring(character.level), MUTED),
  }
  for _, part in ipairs(extra) do parts[#parts + 1] = part end
  GameTooltip:AddDoubleLine(table.concat(parts, " "), character.member, 1, 1, 1, DIM[1], DIM[2], DIM[3])
end

local function groupTooltip(owner)
  for _, character in ipairs(owner.group.characters) do
    local parts = {}
    if character.alt then parts[#parts + 1] = colored("alt", DIM) end
    if character.online and not character.own then parts[#parts + 1] = colored("online", ONLINE) end
    if character.canPlay then
      parts[#parts + 1] = colored(character.apart, GOLD)
    elseif character.apart then
      parts[#parts + 1] = colored(character.apart, DIM)
    end
    characterLine(character, parts)
  end
end

local function holderNames(holders)
  local names = {}
  for i, holder in ipairs(holders) do
    names[i] = holder.you and colored(holder.name, TEXT) or classHex(holder.classFilename) .. holder.name .. "|r"
  end
  return table.concat(names, ", ")
end

local function addQuestLines(quests)
  GameTooltip:AddLine(" ")
  line(quests.title, TEXT)
  for _, quest in ipairs(quests.list) do
    local name = colored(quest.title, quest.loading and MUTED or TEXT)
    if quest.level > 0 then name = name .. " " .. colored(tostring(quest.level), MUTED) end
    GameTooltip:AddDoubleLine(name, holderNames(quest.holders), 1, 1, 1, 1, 1, 1)
  end
end

local function dungeonTooltip(owner)
  local tooltip = owner.bar.tooltip
  GameTooltip:AddLine(tooltip.title, 1, 1, 1)
  if tooltip.detail then line(tooltip.detail, DIM) end
  if tooltip.forever then line(tooltip.forever, MUTED) end
  for _, raid in ipairs(tooltip.raids or {}) do
    line(colored(raid.name, TEXT) .. " " .. colored(raid.detail, DIM)
      .. (raid.forever and " " .. Skin.foreverGlyph(MUTED) or ""))
  end
  line(tooltip.you, tooltip.fits and TEXT or DIM)
  for _, fitter in ipairs(tooltip.fitters) do
    local parts = {}
    if fitter.online then parts[#parts + 1] = colored("online", ONLINE) end
    if fitter.far then parts[#parts + 1] = colored("· " .. fitter.far, DIM) end
    characterLine(fitter, parts)
  end
  if tooltip.none then line(tooltip.none, DIM) end
  if tooltip.almost then line(tooltip.almost, DIM) end
  if tooltip.quests then addQuestLines(tooltip.quests) end
end

local function redraw()
  if page then DungeonsTab.draw(page) end
end

local function pick(memberIds, add)
  selected = ns.Core.selectDungeons(selected, memberIds, add)
  redraw()
end

local function clearSelection()
  if #selected == 0 then return end
  selected = {}
  redraw()
end

local function scrollTo(x)
  local scroller = view.scroller
  local range = math.max(0, view.track:GetWidth() - scroller:GetWidth())
  scroller:SetHorizontalScroll(math.min(range, math.max(0, x)))
  DungeonsTab.scrolled()
end

local function cursorX()
  return GetCursorPosition() / view.scroller:GetEffectiveScale()
end

local function cursorY()
  local _, y = GetCursorPosition()
  return y / view.scroller:GetEffectiveScale()
end

local function scrollDownTo(y)
  local range = math.max(0, view.track:GetHeight() - view.scroller:GetHeight())
  view.scroller:SetVerticalScroll(math.min(range, math.max(0, y)))
end

local function startDrag()
  view.glide = nil
  view.dragFrom = cursorX()
  view.dragFromY = cursorY()
  view.pressFrom = view.dragFrom
  view.dragScroll = view.scroller:GetHorizontalScroll()
  view.dragScrollY = view.scroller:GetVerticalScroll()
end

local function stopDrag()
  view.dragFrom = nil
end

local function endPress(frame, button)
  local pressFrom = view.pressFrom
  view.pressFrom = nil
  stopDrag()
  if button ~= "LeftButton" or not pressFrom or not frame.onClick then return end
  if math.abs(cursorX() - pressFrom) < CLICK_SLOP then frame.onClick(frame) end
end

local function passDrag(frame)
  frame:SetScript("OnMouseDown", startDrag)
  frame:SetScript("OnMouseUp", endPress)
end

local function centreOnYou()
  view.glide = nil
  if not view.data then return end
  scrollTo(view.data.you - view.scroller:GetWidth() / 2)
end

local function hoverable(parent, tooltip)
  local frame = CreateFrame("Frame", nil, parent)
  frame:EnableMouse(true)
  frame.tooltip = tooltip
  frame:SetScript("OnEnter", showTooltip)
  frame:SetScript("OnLeave", hideTooltip)
  passDrag(frame)
  return frame
end

local function dashes(frame, width, height)
  frame.dashes = frame.dashes or {}
  local count = 0
  local function dash(x, y, w, h)
    count = count + 1
    local texture = frame.dashes[count]
    if not texture then
      texture = frame:CreateTexture(nil, "BORDER")
      frame.dashes[count] = texture
    end
    texture:SetColorTexture(1, 1, 1, frame.bar and frame.bar.fits and 0.5 or 0.25)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", x, -y)
    texture:SetSize(w, h)
    texture:Show()
  end
  for x = 0, width - 1, 2 * DASH do
    local w = math.min(DASH, width - x)
    dash(x, 0, w, 1)
    dash(x, height - 1, w, 1)
  end
  for y = 0, height - 1, 2 * DASH do
    local h = math.min(DASH, height - y)
    dash(0, y, 1, h)
    dash(width - 1, y, 1, h)
  end
  Skin.hideFrom(frame.dashes, count + 1)
end

local function lightOtherLabels(group)
  local ids = {}
  for _, id in ipairs(group and group.memberIds or {}) do ids[id] = true end
  for _, label in ipairs(labelFrames) do
    local kin = false
    if group and label:IsShown() and label.group ~= group then
      for _, id in ipairs(label.group.memberIds) do
        if ids[id] then kin = true end
      end
    end
    label.kin:SetShown(kin)
  end
end

local function indexSet(list)
  local set = {}
  for _, i in ipairs(list) do set[i] = true end
  return set
end

local function linkUp(groupsLit, barsLit)
  local data = view.data
  if not data then return end
  for i, group in ipairs(data.groups) do
    local alpha = (group.faded or (groupsLit and not groupsLit[i])) and FADED or 1
    local pin = (lit and headFrames or dotFrames)[i]
    if pin then pin:SetAlpha(alpha) end
    local label = labelFrames[i]
    if label then
      label:SetAlpha(alpha)
      if label.stem then label.stem:SetAlpha(alpha) end
    end
  end
  for i, bar in ipairs(data.bars) do
    local frame = barFrames[i]
    if frame then frame:SetAlpha((bar.faded or (barsLit and not barsLit[i])) and FADED or 1) end
  end
end

local function memberFrame()
  local frame = hoverable(view.track, groupTooltip)
  frame:SetScript("OnEnter", function(self)
    showTooltip(self)
    lightOtherLabels(self.group)
    linkUp(indexSet({ self.index }), indexSet(self.group.bars))
  end)
  frame:SetScript("OnLeave", function()
    hideTooltip()
    lightOtherLabels(nil)
    linkUp()
  end)
  frame.onClick = function(self) pick(self.group.memberIds, IsShiftKeyDown()) end
  return frame
end

local function keySwatch(parent, kind)
  local swatch = CreateFrame("Frame", nil, parent)
  swatch:SetSize(22, 9)
  if kind == "fits" then
    Skin.fill(swatch, { 1, 1, 1, 0.12 })
    local underline = Skin.fill(swatch, Skin.BAR, "BORDER")
    underline:ClearAllPoints()
    underline:SetPoint("BOTTOMLEFT")
    underline:SetPoint("BOTTOMRIGHT")
    underline:SetHeight(2)
  elseif kind == "attunement" then
    swatch.dashed = true
  elseif kind == "forever" then
    Skin.foreverMark(swatch):SetPoint("LEFT")
  elseif kind == "fitters" then
    for i, classFilename in ipairs({ "DRUID", "ROGUE" }) do
      local dot = swatch:CreateTexture(nil, "ARTWORK")
      dot:SetSize(6, 6)
      dot:SetColorTexture(1, 1, 1, 1)
      dot:SetVertexColor(Skin.classColor(classFilename))
      dot:SetPoint("LEFT", (i - 1) * 8, 0)
      Skin.round(swatch, dot)
    end
  end
  return swatch
end

local function createMenu(show)
  local menu = CreateFrame("Frame", nil, view)
  menu:SetWidth(MENU_WIDTH)
  menu:SetPoint("TOPRIGHT", view.showButton, "BOTTOMRIGHT", 0, -2)
  menu:SetFrameLevel(view:GetFrameLevel() + 30)
  menu:EnableMouse(true)
  Skin.fill(menu, { Skin.WINDOW[1], Skin.WINDOW[2], Skin.WINDOW[3], 1 })
  Skin.border(menu, { 1, 1, 1, 0.18 })
  menu.checks = {}
  local y = 6
  local function heading(text)
    local label = Skin.sectionLabel(menu, MENU_PAD, -(y + 9), "TOPLEFT")
    label:SetText(text)
    local rule = Skin.rule(menu)
    rule:SetPoint("LEFT", label, "RIGHT", 6, 0)
    rule:SetPoint("RIGHT", menu, "RIGHT", -MENU_PAD, 0)
    y = y + 22
  end
  for _, section in ipairs(show.sections) do
    heading(section.title)
    for _, option in ipairs(section.options) do
      local key = option.key
      local check = Skin.checkbox(menu, option.label, function(self)
        core:setSetting(key, self:GetChecked() and true or false)
        redraw()
      end)
      check.label:SetFontObject(Skin.fonts[SMALL])
      check:SetHitRectInsets(0, -(check.label:GetStringWidth() + 6), 0, 0)
      check:SetPoint("TOPLEFT", MENU_PAD, -(y + 4))
      menu.checks[key] = check
      y = y + 22
    end
  end
  heading(show.key.title)
  for i, item in ipairs(show.key.items) do
    local swatch = keySwatch(menu, item.kind)
    local column = (i - 1) % 2
    swatch:SetPoint("TOPLEFT", MENU_PAD + column * (MENU_WIDTH / 2 - MENU_PAD), -(y + 4))
    if swatch.dashed then dashes(swatch, 22, 9) end
    local label = Skin.label(menu, TINY, MUTED)
    label:SetPoint("LEFT", swatch, "RIGHT", 7, 0)
    label:SetText(item.text)
    if column == 1 or i == #show.key.items then y = y + 20 end
  end
  local help = Skin.label(menu, TINY, MUTED)
  help:SetPoint("TOPLEFT", MENU_PAD, -(y + 6))
  help:SetWidth(MENU_WIDTH - 2 * MENU_PAD)
  help:SetText(show.help)
  menu:SetHeight(y + 6 + help:GetStringHeight() + 10)

  menu:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
  menu:SetScript("OnHide", function(self)
    self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    DungeonsTab.escapeKeys()
  end)
  menu:SetScript("OnEvent", function(self)
    if not self:IsMouseOver() and not view.showButton:IsMouseOver() then self:Hide() end
  end)
  menu:Hide()
  return menu
end

local function drawMenu(show)
  if not view.menu then view.menu = createMenu(show) end
  for _, section in ipairs(show.sections) do
    for _, option in ipairs(section.options) do view.menu.checks[option.key]:SetChecked(option.value) end
  end
end

local function toggleMenu()
  if not view.menu then return end
  view.menu:SetShown(not view.menu:IsShown())
  DungeonsTab.escapeKeys()
end

-- WoW: SetPropagateKeyboardInput is protected in combat, so a frame that
-- takes the keyboard then would swallow every key.
local function createEscapeKeys()
  local keys = CreateFrame("Frame", nil, view)
  keys:SetScript("OnKeyDown", function(self, key)
    if InCombatLockdown() then return end
    if key ~= "ESCAPE" then
      self:SetPropagateKeyboardInput(true)
      return
    end
    self:SetPropagateKeyboardInput(false)
    if view.menu and view.menu:IsShown() then
      view.menu:Hide()
    else
      clearSelection()
    end
    DungeonsTab.escapeKeys()
  end)
  -- WoW: let go of the keyboard before combat locks it in.
  keys:RegisterEvent("PLAYER_REGEN_DISABLED")
  keys:RegisterEvent("PLAYER_REGEN_ENABLED")
  keys:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_DISABLED" then
      self:SetPropagateKeyboardInput(true)
      self:EnableKeyboard(false)
    else
      DungeonsTab.escapeKeys()
    end
  end)
  return keys
end

function DungeonsTab.escapeKeys()
  if not view or InCombatLockdown() then return end
  local active = view:IsVisible() and ((view.menu and view.menu:IsShown()) or #selected > 0)
  view.escapeKeys:SetPropagateKeyboardInput(true)
  view.escapeKeys:EnableKeyboard(active and true or false)
end

local function levelAt(x)
  local geometry = layout()
  local level = math.floor((x - geometry.left) / geometry.level + 0.5) + 1
  return math.max(1, math.min(geometry.levels, level))
end

local function createView(parent)
  view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints()

  view.toolbar = CreateFrame("Frame", nil, view)
  view.toolbar:SetPoint("TOPLEFT")
  view.toolbar:SetPoint("TOPRIGHT")
  view.toolbar:SetHeight(TOOLBAR)
  Skin.edge(view.toolbar, "BOTTOM", Skin.LINE)
  view.as = Skin.label(view.toolbar, "body", MUTED)
  view.as:SetPoint("LEFT", INSET, 0)
  view.as:SetWordWrap(false)
  view.level = Skin.badge(view.toolbar)
  view.level:SetPoint("LEFT", view.as, "RIGHT", 6, 0)
  view.asAlt = Skin.badge(view.toolbar, TINY, MUTED)
  view.asAlt:SetPoint("LEFT", view.level, "RIGHT", 4, 0)
  view.asAlt:SetText("alt")
  view.showButton = Skin.button(view.toolbar, "Show", toggleMenu)
  view.showButton:SetHeight(22)
  view.showButton.label:SetFontObject(Skin.fonts[SMALL])
  view.showButton.iconRoom = Skin.leadIcon(view.showButton, "filter", TEXT)
  view.showButton:SetPoint("RIGHT", -INSET, 0)
  view.clear = Skin.button(view.toolbar, "Clear", clearSelection)
  view.clear:SetHeight(22)
  view.clear.label:SetFontObject(Skin.fonts[SMALL])
  view.clear:SetPoint("RIGHT", view.showButton, "LEFT", -6, 0)
  view.hidden = Skin.label(view.toolbar, TINY, MUTED)
  view.hidden:SetWordWrap(false)
  view.hidden:SetJustifyH("RIGHT")

  view.overview = CreateFrame("Frame", nil, view)
  view.overview:SetPoint("BOTTOMLEFT")
  view.overview:SetPoint("BOTTOMRIGHT")
  view.overview:SetHeight(OVERVIEW)
  Skin.fill(view.overview, Skin.SIDEBAR)
  Skin.edge(view.overview, "TOP", Skin.LINE)
  view.strip = CreateFrame("Frame", nil, view.overview)
  view.strip:SetPoint("LEFT", INSET, 0)
  view.strip:SetPoint("RIGHT", -INSET, 0)
  view.strip:SetHeight(OVERVIEW - 4)
  view.strip:EnableMouse(true)
  view.stripBase = Skin.fill(view.strip, STRIP_BASE, "BACKGROUND")
  view.stripBase:ClearAllPoints()
  view.stripBase:SetPoint("TOPLEFT", 0, -STRIP_Y)
  view.stripBase:SetPoint("TOPRIGHT", 0, -STRIP_Y)
  view.stripBase:SetHeight(2)
  view.stripYou = Skin.fill(view.strip, GOLD, "OVERLAY")
  view.stripYou:ClearAllPoints()
  view.stripYou:SetSize(3, 14)
  local cap = Skin.fill(view.strip, GOLD, "OVERLAY")
  cap:ClearAllPoints()
  cap:SetPoint("TOP", view.stripYou)
  cap:SetSize(7, 3)
  view.stripWindow = CreateFrame("Frame", nil, view.strip)
  view.stripWindow:SetHeight(OVERVIEW - 6)
  Skin.fill(view.stripWindow, STRIP_WINDOW)
  local edges = Skin.border(view.stripWindow, STRIP_WINDOW_EDGE)
  edges[3]:SetWidth(2)
  edges[4]:SetWidth(2)
  view.stripTag = Skin.badge(view.strip, TINY, TEXT, Skin.RAISED)
  view.stripTag:SetHeight(18)
  Skin.border(view.stripTag, Skin.BORDER)
  view.stripTag:SetFrameLevel(view.strip:GetFrameLevel() + 20)
  view.stripTag:Hide()
  local function stripPosition(self)
    return (cursorX() - self:GetLeft()) * view.data.width / self:GetWidth()
  end
  view.strip:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" or not view.data then return end
    view.glide = nil
    local x = stripPosition(self)
    local left = view.scroller:GetHorizontalScroll()
    local width = view.scroller:GetWidth()
    if x < left or x > left + width then scrollTo(x - width / 2) end
    self.offset = x - view.scroller:GetHorizontalScroll()
  end)
  view.strip:SetScript("OnMouseUp", function(self) self.offset = nil end)
  view.strip:SetScript("OnHide", function(self)
    self.offset = nil
    view.stripTag:Hide()
  end)
  view.strip:SetScript("OnUpdate", function(self)
    if not view.data then return end
    if self.offset then
      if IsMouseButtonDown("LeftButton") then
        scrollTo(stripPosition(self) - self.offset)
      else
        self.offset = nil
      end
    end
    if not self:IsMouseOver() then
      view.stripTag:Hide()
      return
    end
    local level = levelAt(stripPosition(self))
    if view.stripTag.level ~= level then
      view.stripTag.level = level
      view.stripTag:SetText(view.data.levels[level])
      local half = view.stripTag:GetWidth() / 2
      local x = view.data.ticks[level].x * self:GetWidth() / view.data.width
      view.stripTag:ClearAllPoints()
      view.stripTag:SetPoint("BOTTOM", self, "TOPLEFT", math.max(half, math.min(x, self:GetWidth() - half)), 4)
    end
    view.stripTag:Show()
  end)

  view.scroller = CreateFrame("ScrollFrame", nil, view)
  view.scroller:SetPoint("TOPLEFT", 0, -TOOLBAR)
  view.scroller:SetPoint("BOTTOMRIGHT", 0, OVERVIEW)
  view.scroller:SetClipsChildren(true)
  view.scroller:EnableMouse(true)
  view.scroller:EnableMouseWheel(true)
  view.track = CreateFrame("Frame", nil, view.scroller)
  view.track:SetSize(1, 1)
  view.scroller:SetScrollChild(view.track)
  view.scroller:SetScript("OnMouseWheel", function(self, delta)
    view.glide = nil
    scrollTo(self:GetHorizontalScroll() - delta * WHEEL_STEP)
  end)
  passDrag(view.scroller)
  view.scroller.onClick = function(self)
    local now = GetTime()
    if self.lastClick and now - self.lastClick < 0.35
        and math.abs(cursorX() - self.lastX) < CLICK_SLOP and math.abs(cursorY() - self.lastY) < CLICK_SLOP then
      self.lastClick = nil
      centreOnYou()
    else
      self.lastClick, self.lastX, self.lastY = now, cursorX(), cursorY()
      clearSelection()
    end
  end
  view.scroller:SetScript("OnUpdate", function()
    DungeonsTab.glided()
    DungeonsTab.idle()
    DungeonsTab.hovered()
    if not view.dragFrom then return end
    if not IsMouseButtonDown("LeftButton") then
      stopDrag()
      return
    end
    scrollTo(view.dragScroll - (cursorX() - view.dragFrom))
    scrollDownTo(view.dragScrollY + (cursorY() - view.dragFromY))
  end)

  view.band = view.track:CreateTexture(nil, "BACKGROUND")
  view.band:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.04)
  view.bandLeft = view.track:CreateTexture(nil, "BORDER")
  view.bandLeft:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.45)
  view.bandLeft:SetWidth(1)
  view.bandRight = view.track:CreateTexture(nil, "BORDER")
  view.bandRight:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.45)
  view.bandRight:SetWidth(1)
  view.bandLabel = Skin.label(view.track, TINY, GOLD)

  view.youLine = view.track:CreateTexture(nil, "BORDER", nil, 1)
  view.youLine:SetColorTexture(unpack(YOU_LINE))
  view.youLine:SetWidth(1)

  view.guide = view.track:CreateTexture(nil, "BORDER", nil, 2)
  view.guide:SetColorTexture(unpack(GUIDE))
  view.guide:SetWidth(1)
  view.guide:Hide()
  view.guideTag = Skin.badge(view.track, TINY, TEXT, Skin.RAISED)
  view.guideTag:SetHeight(16)
  Skin.border(view.guideTag, Skin.BORDER)
  view.guideTag:SetFrameLevel(view.track:GetFrameLevel() + 20)
  view.guideTag:Hide()

  view.axis = view.track:CreateTexture(nil, "BACKGROUND", nil, 1)
  view.axis:SetColorTexture(unpack(Skin.SIDEBAR))
  view.axisTop = view.track:CreateTexture(nil, "BORDER")
  view.axisTop:SetColorTexture(Skin.BORDER[1], Skin.BORDER[2], Skin.BORDER[3], Skin.BORDER[4])
  view.axisTop:SetHeight(1)
  view.axisBottom = view.track:CreateTexture(nil, "BORDER")
  view.axisBottom:SetColorTexture(Skin.BORDER[1], Skin.BORDER[2], Skin.BORDER[3], Skin.BORDER[4])
  view.axisBottom:SetHeight(1)
  view.youFlag = Skin.badge(view.track, TINY, Skin.WINDOW, Skin.TEXT)
  view.youFlag:SetHeight(15)
  view.youFlag:SetFrameLevel(view.track:GetFrameLevel() + 15)
  view.rangeShade = CreateFrame("Frame", nil, view.track)
  view.rangeShade:SetHeight(AXIS)
  view.rangeShade:SetFrameLevel(view.track:GetFrameLevel() + 14)
  Skin.fill(view.rangeShade, RANGE_SHADE)
  for _, side in ipairs({ "LEFT", "RIGHT" }) do Skin.edge(view.rangeShade, side, RANGE_EDGE) end
  view.rangeShade:Hide()

  view.backLeft = Skin.button(view, "‹ You", centreOnYou)
  view.backLeft:SetHeight(22)
  view.backLeft.label:SetFontObject(Skin.fonts[SMALL])
  view.backLeft:SetPoint("TOPLEFT", view.scroller, "TOPLEFT", 6, -4)
  view.backLeft:SetFrameLevel(view.scroller:GetFrameLevel() + 10)
  view.backRight = Skin.button(view, "You ›", centreOnYou)
  view.backRight:SetHeight(22)
  view.backRight.label:SetFontObject(Skin.fonts[SMALL])
  view.backRight:SetPoint("TOPRIGHT", view.scroller, "TOPRIGHT", -6, -4)
  view.backRight:SetFrameLevel(view.scroller:GetFrameLevel() + 10)

  view.empty = CreateFrame("Frame", nil, view)
  view.empty:SetSize(1, 16)
  view.empty:SetFrameLevel(view.scroller:GetFrameLevel() + 10)
  view.emptyText = Skin.label(view.empty, SMALL, DIM)
  view.emptyText:SetPoint("LEFT")
  view.emptyAction = CreateFrame("Button", nil, view.empty)
  view.emptyAction:SetHeight(16)
  view.emptyAction:SetPoint("LEFT", view.emptyText, "RIGHT", 0, 0)
  view.emptyAction.label = Skin.label(view.emptyAction, SMALL, MUTED)
  view.emptyAction.label:SetPoint("LEFT")
  view.emptyAction:SetScript("OnEnter", function(self) Skin.color(self.label, TEXT) end)
  view.emptyAction:SetScript("OnLeave", function(self) Skin.color(self.label, MUTED) end)
  view.emptyAction:SetScript("OnClick", function()
    if not view.data or not view.data.empty then return end
    core:setSetting(view.data.empty.setting, false)
    redraw()
    centreOnYou()
  end)
  view.empty:Hide()

  view.escapeKeys = createEscapeKeys()
  view:SetScript("OnHide", function()
    if view.menu then view.menu:Hide() end
    DungeonsTab.escapeKeys()
  end)
end

local function at(region, x, y, width, height)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", view.track, "TOPLEFT", x, -y)
  if width then region:SetWidth(width) end
  if height then region:SetHeight(height) end
end

local function drawAxis(data)
  local trackHeight = math.max(view.scroller:GetHeight(), laneY(data.lanes) + BAR + 8)
  view.track:SetSize(data.width, trackHeight)
  scrollDownTo(view.scroller:GetVerticalScroll())

  at(view.band, data.band.left, 0, data.band.right - data.band.left, trackHeight)
  at(view.bandLeft, data.band.left, 0, nil, trackHeight)
  at(view.bandRight, data.band.right - 1, 0, nil, trackHeight)
  view.bandLabel:SetText(data.band.text)
  local bandCentre = (math.max(0, data.band.left) + math.min(data.width, data.band.right)) / 2
  view.bandCentre = bandCentre
  view.bandLabel:ClearAllPoints()
  view.bandLabel:SetPoint("TOP", view.track, "TOPLEFT", bandCentre, -4)

  for i, decade in ipairs(data.decades) do
    local texture = decadeTextures[i]
    if not texture then
      texture = view.track:CreateTexture(nil, "BACKGROUND", nil, -1)
      texture:SetColorTexture(unpack(DECADE))
      decadeTextures[i] = texture
    end
    at(texture, decade.left, 0, decade.right - decade.left, trackHeight)
    texture:Show()
  end
  Skin.hideFrom(decadeTextures, #data.decades + 1)

  local y = axisY()
  at(view.axis, 0, y, data.width, AXIS)
  at(view.axisTop, 0, y, data.width)
  at(view.axisBottom, 0, y + AXIS - 1, data.width)
  at(view.youLine, data.you, y + AXIS, 1, trackHeight - y - AXIS)
  at(view.guide, 0, 0, 1, trackHeight)
  view.youFlag:SetText(data.as.level)
  view.youFlag:ClearAllPoints()
  view.youFlag:SetPoint("TOP", view.track, "TOPLEFT", data.you, -(y + 2))

  local numbers = 0
  for i, tick in ipairs(data.ticks) do
    local texture = tickTextures[i]
    if not texture then
      texture = view.track:CreateTexture(nil, "ARTWORK")
      texture:SetWidth(1)
      tickTextures[i] = texture
    end
    texture:SetColorTexture(1, 1, 1, tick.big and 0.4 or 0.16)
    at(texture, tick.x, y, 1, tick.big and 5 or 3)
    texture:Show()
    if tick.number and not tick.you then
      numbers = numbers + 1
      local label = numberLabels[numbers]
      if not label then
        label = Skin.label(view.track, TINY)
        numberLabels[numbers] = label
      end
      label.tickX = tick.x
      label:SetText(tick.level)
      Skin.color(label, MUTED)
      label:ClearAllPoints()
      label:SetPoint("TOP", view.track, "TOPLEFT", tick.x, -(y + 4))
      label:Show()
    end
  end
  Skin.hideFrom(tickTextures, #data.ticks + 1)
  view.numbers = numbers
  Skin.hideFrom(numberLabels, numbers + 1)
end

local function createDotFrame()
  local frame = memberFrame()
  local size = DOT + 2 * (RING + KEYLINE)
  frame:SetSize(size + 4, size + 4)
  frame.outline = frame:CreateTexture(nil, "ARTWORK", nil, 0)
  frame.outline:SetSize(size + 2, size + 2)
  frame.outline:SetPoint("CENTER")
  frame.outline:SetColorTexture(1, 1, 1, 0.7)
  Skin.round(frame, frame.outline)
  frame.keyline = frame:CreateTexture(nil, "ARTWORK", nil, 1)
  frame.keyline:SetSize(size, size)
  frame.keyline:SetPoint("CENTER")
  frame.keyline:SetColorTexture(Skin.WINDOW[1], Skin.WINDOW[2], Skin.WINDOW[3], 1)
  Skin.round(frame, frame.keyline)
  frame.ring = frame:CreateTexture(nil, "ARTWORK", nil, 2)
  frame.ring:SetSize(DOT + 2 * RING, DOT + 2 * RING)
  frame.ring:SetPoint("CENTER")
  frame.ring:SetColorTexture(1, 1, 1, 1)
  Skin.round(frame, frame.ring)
  frame.dot = frame:CreateTexture(nil, "ARTWORK", nil, 3)
  frame.dot:SetSize(DOT, DOT)
  frame.dot:SetPoint("CENTER")
  frame.dot:SetColorTexture(1, 1, 1, 1)
  Skin.round(frame, frame.dot)
  frame.count = Skin.badge(frame, TINY, TEXT, Skin.RAISED)
  frame.count:SetPoint("BOTTOMLEFT", frame, "CENTER", 4, 3)
  return frame
end

local function createHeadFrame()
  local frame = memberFrame()
  frame.head = ns.CampScene.head(frame)
  frame.head:SetPoint("BOTTOM", 0, GROUND + 1)
  frame.ground = frame:CreateTexture(nil, "ARTWORK")
  frame.ground:SetHeight(GROUND)
  frame.ground:SetColorTexture(1, 1, 1, 1)
  frame.count = Skin.badge(frame, TINY, TEXT, Skin.RAISED)
  frame.count:SetPoint("BOTTOMLEFT", frame.head, "TOPRIGHT", -2, -4)
  return frame
end

local function createLabelFrame()
  local frame = memberFrame()
  frame:SetHeight(LABEL_HEIGHT)
  frame.hover = Skin.fill(frame, Skin.LINE, "HIGHLIGHT")
  frame.kin = Skin.fill(frame, Skin.LINE)
  frame.kin:Hide()
  frame.online = frame:CreateTexture(nil, "ARTWORK")
  frame.online:SetSize(ONLINE_DOT, ONLINE_DOT)
  frame.online:SetColorTexture(1, 1, 1, 1)
  Skin.color(frame.online, ONLINE)
  Skin.round(frame, frame.online)
  frame.online:SetPoint("LEFT", 4, 0)
  frame.name = Skin.label(frame, SMALL, TEXT)
  frame.name:SetWordWrap(false)
  frame.alt = Skin.badge(frame, TINY, MUTED)
  frame.alt:SetText("alt")
  frame.level = Skin.label(frame, TINY, MUTED)
  frame.more = Skin.label(frame, SMALL, MUTED)
  return frame
end

local function drawGroups(data)
  local rail = railY()
  local stems = 0
  for i, group in ipairs(data.groups) do
    local pin
    if lit then
      pin = headFrames[i] or createHeadFrame()
      headFrames[i] = pin
      pin.head:SetClass(group.classFilename)
      local width = pin.head:GetWidth()
      pin:SetSize(width, pin.head:GetHeight() + GROUND + 1)
      pin:ClearAllPoints()
      pin:SetPoint("BOTTOM", view.track, "TOPLEFT", group.x, -(rail + GROUND + 1))
      pin.ground:ClearAllPoints()
      pin.ground:SetPoint("BOTTOMLEFT", 3, 0)
      pin.ground:SetPoint("BOTTOMRIGHT", -3, 0)
      Skin.color(pin.ground, group.own and TEXT or (group.online and ONLINE or OFFLINE))
      if dotFrames[i] then dotFrames[i]:Hide() end
    else
      pin = dotFrames[i] or createDotFrame()
      dotFrames[i] = pin
      pin:ClearAllPoints()
      pin:SetPoint("CENTER", view.track, "TOPLEFT", group.x, -rail)
      pin.dot:SetVertexColor(Skin.classColor(group.classFilename))
      Skin.color(pin.ring, group.online and ONLINE or OFFLINE)
      pin.outline:SetShown(group.own)
      if headFrames[i] then headFrames[i]:Hide() end
    end
    pin.group = group
    pin.index = i
    pin.count:SetShown(group.row == nil and group.count > 1)
    pin.count:SetText(group.count)
    pin:SetAlpha(group.faded and FADED or 1)
    pin:Show()

    local label = labelFrames[i] or createLabelFrame()
    labelFrames[i] = label
    label.group = group
    label.index = i
    label.stem = nil
    if group.row then
      local y = rowY(group.row)
      at(label, group.labelX, y, group.labelWidth)
      local online = group.online and not group.own
      label.online:SetShown(online)
      label.name:ClearAllPoints()
      label.name:SetPoint("LEFT", online and layout().online + 3 or 3, 0)
      label.name:SetText(group.label)
      label.name:SetWidth(math.min(label.name:GetUnboundedStringWidth(), layout().nameWidth))
      local anchor = label.name
      label.alt:SetShown(group.alt)
      if group.alt then
        label.alt:ClearAllPoints()
        label.alt:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
        anchor = label.alt
      end
      label.level:ClearAllPoints()
      label.level:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
      label.level:SetText(group.level)
      label.more:ClearAllPoints()
      label.more:SetPoint("LEFT", label.level, "RIGHT", 3, 0)
      label.more:SetText(group.more > 0 and "+" .. group.more or "")
      label.kin:Hide()
      label:SetAlpha(group.faded and FADED or 1)
      label:Show()

      stems = stems + 1
      local stem = stemTextures[stems]
      if not stem then
        stem = view.track:CreateTexture(nil, "BORDER")
        stem:SetColorTexture(1, 1, 1, 0.14)
        stemTextures[stems] = stem
      end
      local top = lit and rail - headHeight() + 1 or rail - 3
      at(stem, group.x, y + LABEL_HEIGHT - 2, 1, math.max(1, top - y - LABEL_HEIGHT))
      stem:SetAlpha(group.faded and FADED or 1)
      stem:Show()
      label.stem = stem
    else
      label:Hide()
    end
  end
  Skin.hideFrom(dotFrames, lit and 1 or #data.groups + 1)
  Skin.hideFrom(headFrames, lit and #data.groups + 1 or 1)
  Skin.hideFrom(labelFrames, #data.groups + 1)
  Skin.hideFrom(stemTextures, stems + 1)
end

local function showRange(frame)
  local bar = frame.bar
  view.rangeShade:ClearAllPoints()
  view.rangeShade:SetPoint("TOPLEFT", view.track, "TOPLEFT", bar.x + bar.plateX, -axisY())
  view.rangeShade:SetWidth(math.max(2, bar.range))
  view.rangeShade:Show()
end

local function createBarFrame()
  local frame = hoverable(view.track, dungeonTooltip)
  frame:SetHeight(BAR)
  frame:SetScript("OnEnter", function(self)
    showTooltip(self)
    showRange(self)
    self.hover:Show()
    linkUp(indexSet(self.bar.groups), indexSet({ self.index }))
  end)
  frame:SetScript("OnLeave", function(self)
    hideTooltip()
    view.rangeShade:Hide()
    self.hover:Hide()
    linkUp()
  end)
  frame.plate = CreateFrame("Frame", nil, frame)
  frame.plate:SetPoint("TOPLEFT")
  frame.plate:SetHeight(BAR)
  frame.fill = frame.plate:CreateTexture(nil, "BACKGROUND")
  frame.caps = {}
  for i = 1, 2 do frame.caps[i] = frame.plate:CreateTexture(nil, "BORDER", nil, 1) end
  frame.hover = Skin.fill(frame.plate, Skin.HOVER, "BORDER", -1)
  frame.hover:ClearAllPoints()
  frame.hover:SetPoint("TOPLEFT", CAP_WIDTH, 0)
  frame.hover:SetPoint("BOTTOMRIGHT", -CAP_WIDTH, 0)
  frame.hover:Hide()
  frame.outline = Skin.border(frame.plate, SHARED)
  frame.inner = CreateFrame("Frame", nil, frame)
  frame.inner:SetHeight(BAR)
  frame.diamond = frame.inner:CreateTexture(nil, "ARTWORK")
  frame.diamond:SetSize(7, 7)
  frame.diamond:SetPoint("LEFT", 2, 0)
  frame.diamond:SetColorTexture(Skin.BAR[1], Skin.BAR[2], Skin.BAR[3], 1)
  frame.diamond:SetRotation(math.rad(45))
  frame.name = Skin.label(frame.inner, SMALL)
  frame.name:SetWordWrap(false)
  frame.details = CreateFrame("Frame", nil, frame.inner)
  frame.details:SetAllPoints()
  frame.forever = Skin.foreverMark(frame.details)
  frame.dots = {}
  frame.more = Skin.label(frame.details, TINY, MUTED)
  frame.quests = Skin.label(frame.details, TINY, MUTED)
  return frame
end

local function paint(texture, color, dither, left, right, top, bottom)
  texture:ClearAllPoints()
  texture:SetPoint("TOPLEFT", left, -top)
  texture:SetSize(right - left, bottom - top)
  if dither then
    local Sheet = ns.CampSheet
    local tile = Sheet.dither.size * ns.CampScene.artUnit(view, ns.CampScene.FIGURE_TARGET)
    texture:SetTexture(Sheet.dither[dither], "REPEAT", "REPEAT", "NEAREST")
    texture:SetTexCoord(left / tile, right / tile, top / tile, bottom / tile)
    texture:SetVertexColor(unpack(color))
  else
    texture:SetColorTexture(unpack(color))
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetVertexColor(1, 1, 1, 1)
  end
  texture:Show()
end

local function drawBar(frame, bar)
  frame.bar = bar
  frame.plate.bar = bar
  at(frame, bar.x, laneY(bar.lane), bar.width, BAR)
  frame.plate:ClearAllPoints()
  frame.plate:SetPoint("TOPLEFT", bar.plateX, 0)
  frame.plate:SetWidth(bar.range)
  local attunement = bar.kind == "attunement"
  local look = PLATE[attunement and "attunement" or (bar.fits and "fits" or (bar.past and "past" or "other"))]
  local range = bar.range
  if attunement then
    paint(frame.fill, look.color, look.dither, 0, range, 0, BAR)
    for _, cap in ipairs(frame.caps) do cap:Hide() end
  else
    paint(frame.fill, look.color, look.dither, CAP_WIDTH, range - CAP_WIDTH, 0, BAR)
    local color, dither = look.cap or look.color, not look.cap and look.dither or nil
    paint(frame.caps[1], color, dither, 0, CAP_WIDTH, CAP_WIDTH, BAR - CAP_WIDTH)
    paint(frame.caps[2], color, dither, range - CAP_WIDTH, range, CAP_WIDTH, BAR - CAP_WIDTH)
  end
  if attunement then
    dashes(frame.plate, bar.range, BAR)
  elseif frame.plate.dashes then
    Skin.hideFrom(frame.plate.dashes, 1)
  end
  for _, edge in ipairs(frame.outline) do edge:SetShown(bar.shared) end
  frame:SetAlpha(bar.faded and FADED or 1)
  frame.inner:SetAlpha(bar.past and not bar.shared and PAST_ALPHA or 1)
  local raids = bar.kind == "raids"
  frame.diamond:SetShown(raids)
  frame.name:ClearAllPoints()
  frame.prefix = raids and 12 or 0
  frame.name:SetPoint("LEFT", frame.prefix, 0)
  frame.name:SetText(bar.name)
  Skin.color(frame.name, (bar.fits or bar.shared) and TEXT or MUTED)
  frame.nameWidth = math.ceil(frame.name:GetUnboundedStringWidth())
  local anchor, width = frame.name, frame.prefix + frame.nameWidth
  frame.forever:SetShown(bar.forever)
  if bar.forever then
    Skin.color(frame.forever, (bar.fits or bar.shared) and TEXT or MUTED)
    frame.forever:ClearAllPoints()
    frame.forever:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
    anchor = frame.forever
    width = width + 4 + frame.forever:GetWidth()
  end
  for i, classFilename in ipairs(bar.dots) do
    local dot = frame.dots[i]
    if not dot then
      dot = frame.details:CreateTexture(nil, "ARTWORK")
      dot:SetSize(6, 6)
      dot:SetColorTexture(1, 1, 1, 1)
      Skin.round(frame.details, dot)
      frame.dots[i] = dot
    end
    dot:SetVertexColor(Skin.classColor(classFilename))
    dot:ClearAllPoints()
    dot:SetPoint("LEFT", anchor, "RIGHT", i == 1 and 6 or 2, 0)
    dot:Show()
    anchor = dot
    width = width + (i == 1 and 6 or 2) + 6
  end
  Skin.hideFrom(frame.dots, #bar.dots + 1)
  frame.more:SetShown(bar.moreDots > 0)
  if bar.moreDots > 0 then
    frame.more:ClearAllPoints()
    frame.more:SetPoint("LEFT", anchor, "RIGHT", 3, 0)
    frame.more:SetText("+" .. bar.moreDots)
    width = width + 3 + frame.more:GetStringWidth()
    anchor = frame.more
  end
  frame.detailsWidth = math.ceil(width)
  frame.quests:SetShown(bar.questsText ~= nil)
  if bar.questsText then
    frame.quests:ClearAllPoints()
    frame.quests:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
    frame.quests:SetText(bar.questsText)
    width = width + 6 + frame.quests:GetStringWidth()
  end
  frame.innerWidth = math.ceil(width)
  frame.inner:SetWidth(frame.innerWidth)
  frame:Show()
end

local function drawDungeons(data)
  for i, bar in ipairs(data.bars) do
    local frame = barFrames[i] or createBarFrame()
    barFrames[i] = frame
    frame.index = i
    drawBar(frame, bar)
  end
  Skin.hideFrom(barFrames, #data.bars + 1)
end

local function stripTexture(list, i)
  local texture = list[i]
  if not texture then
    texture = view.strip:CreateTexture(nil, "ARTWORK")
    texture:SetColorTexture(1, 1, 1, 1)
    list[i] = texture
  end
  texture:ClearAllPoints()
  texture:Show()
  return texture
end

local function drawOverview(data)
  local scale = view.strip:GetWidth() / data.width
  view.stripTag.level = nil
  local labels = 0
  for i, tick in ipairs(data.ticks) do
    local major = tick.level == 1 or tick.decade
    local mark = stripTexture(overviewTicks, i)
    mark:SetPoint("TOP", view.strip, "TOPLEFT", tick.x * scale, major and -8 or -12)
    mark:SetSize(1, major and 7 or 4)
    mark:SetColorTexture(1, 1, 1, major and 0.55 or 0.25)
    if major then
      labels = labels + 1
      local label = overviewLabels[labels] or Skin.label(view.strip, TINY, MUTED)
      overviewLabels[labels] = label
      label:SetText(tick.level)
      label:ClearAllPoints()
      label:SetPoint("TOP", view.strip, "TOPLEFT", tick.x * scale, -18)
      label:Show()
    end
  end
  Skin.hideFrom(overviewTicks, #data.ticks + 1)
  Skin.hideFrom(overviewLabels, labels + 1)
  local dots = 0
  for _, group in ipairs(data.groups) do
    if not group.own then
      dots = dots + 1
      local fresh = not overviewDots[dots]
      local dot = stripTexture(overviewDots, dots)
      dot:SetPoint("CENTER", view.strip, "TOPLEFT", group.x * scale, -STRIP_Y - 1)
      local size = math.min(DOT, math.max(4, math.floor(layout().level * scale)))
      dot:SetSize(size, size)
      if fresh then Skin.round(view.strip, dot) end
      local r, g, b = Skin.classColor(group.classFilename)
      dot:SetVertexColor(r, g, b, group.online and 1 or STRIP_OFFLINE)
    end
  end
  Skin.hideFrom(overviewDots, dots + 1)
  view.stripYou:ClearAllPoints()
  view.stripYou:SetPoint("CENTER", view.strip, "TOPLEFT", data.you * scale, -STRIP_Y)
end

function DungeonsTab.glided()
  local start = view.glide
  if not start or not view.data then return end
  local t = math.min(1, (GetTime() - start) / GLIDE_TIME)
  local target = view.data.you - view.scroller:GetWidth() / 2
  scrollTo(target - (t < 1 and GLIDE_FROM * 2 ^ (-10 * t) or 0))
  if t >= 1 then view.glide = nil end
end

function DungeonsTab.idle()
  if not lit then return end
  local now = GetTime()
  for _, pin in ipairs(headFrames) do
    local group = pin.group
    local up = pin:IsShown() and group ~= nil and (group.online or group.own)
      and (now + group.level * 0.73) % HOP_EVERY < HOP_FOR or false
    if up ~= pin.up then
      pin.up = up
      local unit = ns.CampScene.artUnit(view, ns.CampScene.FIGURE_TARGET)
      pin.head:SetPoint("BOTTOM", 0, GROUND + 1 + (up and unit or 0))
    end
  end
end

function DungeonsTab.hovered()
  local data = view.data
  local dragging = view.pressFrom and math.abs(cursorX() - view.pressFrom) >= CLICK_SLOP
  if not data or dragging or not view.scroller:IsMouseOver() then
    view.guide:Hide()
    view.guideTag:Hide()
    return
  end
  local left = view.scroller:GetLeft()
  if not left then return end
  local x = cursorX() - left + view.scroller:GetHorizontalScroll()
  local level = levelAt(x)
  local tick = data.ticks[level]
  view.guide:ClearAllPoints()
  view.guide:SetPoint("TOPLEFT", view.track, "TOPLEFT", tick.x, 0)
  view.guide:Show()
  if tick.you then
    view.guideTag:Hide()
    return
  end
  if view.guideTag.level ~= level then
    view.guideTag.level = level
    view.guideTag:SetText(data.levels[level])
  end
  view.guideTag:ClearAllPoints()
  local half = view.guideTag:GetWidth() / 2
  local start = view.scroller:GetHorizontalScroll()
  local centre = math.max(start + half, math.min(tick.x, start + view.scroller:GetWidth() - half))
  view.guideTag:SetPoint("TOP", view.track, "TOPLEFT", centre, -(axisY() + 2))
  view.guideTag:Show()
end

local function placeLabels(data, left, right)
  local function fits(x, width)
    return x - width / 2 >= left and x + width / 2 <= right
  end
  for i = 1, view.numbers do
    local label = numberLabels[i]
    label:SetShown(fits(label.tickX, label:GetStringWidth()))
  end
  view.youFlag:SetShown(fits(data.you, view.youFlag:GetWidth()))
  view.bandLabel:SetShown(fits(view.bandCentre, view.bandLabel:GetStringWidth()))
  local ends = {}
  for i, group in ipairs(data.groups) do
    if group.row then
      local label = labelFrames[i]
      local x = math.max(left, math.min(group.labelX, right - group.labelWidth))
      local visible = group.x >= left and group.x <= right and x >= (ends[group.row] or left)
      label:SetShown(visible)
      label.stem:SetShown(visible)
      if visible then
        label:SetPoint("TOPLEFT", view.track, "TOPLEFT", x, -rowY(group.row))
        ends[group.row] = x + group.labelWidth + layout().rowGap
      end
    end
  end
end

function DungeonsTab.scrolled()
  if not view or not view.data then return end
  local data = view.data
  local left = view.scroller:GetHorizontalScroll()
  local width = view.scroller:GetWidth()
  placeLabels(data, left, left + width)
  for _, frame in ipairs(barFrames) do
    if frame:IsShown() and frame.bar then
      local bar = frame.bar
      local start = math.max(bar.x, left)
      local room = math.min(bar.x + bar.labelEnd, left + width) - start - 2 * NAME_INSET
      local nameWidth = math.min(frame.nameWidth, room - frame.prefix)
      local readable = nameWidth >= math.min(MIN_LABEL, frame.nameWidth)
      frame.inner:SetShown(readable)
      if readable then
        frame.name:SetWidth(nameWidth)
        frame.details:SetShown(room >= frame.detailsWidth)
        frame.quests:SetShown(bar.questsText ~= nil and room >= frame.innerWidth)
        frame.inner:ClearAllPoints()
        frame.inner:SetPoint("LEFT", frame, "LEFT", NAME_INSET + start - bar.x, 0)
      end
    end
  end
  local scale = view.strip:GetWidth() / data.width
  view.stripWindow:ClearAllPoints()
  view.stripWindow:SetPoint("LEFT", view.strip, "LEFT", left * scale, 0)
  view.stripWindow:SetWidth(math.max(4, width * scale))
  local you = data.you - left
  local halfFlag = view.youFlag:GetWidth() / 2
  view.backLeft:SetShown(you < halfFlag)
  view.backRight:SetShown(you > width - halfFlag)
  for _, button in ipairs({ view.backLeft, view.backRight }) do
    button:SetWidth(button.label:GetStringWidth() + 16)
  end
  local empty = false
  for _, span in ipairs(data.empty and data.empty.spans or {}) do
    if left >= span.left and left + width <= span.right then empty = true end
  end
  view.empty:SetShown(empty)
end

function DungeonsTab.draw(thePage)
  page, core = thePage, thePage.core
  lit = page.campShown and true or false
  if not view then createView(page.frame) end
  local data = core:dungeons(measure, selected)
  view.data = data
  view.guideTag.level = nil
  view.rangeShade:Hide()
  if not data then
    view.scroller:Hide()
    view.as:SetText("")
    view.level:Hide()
    view.overview:Hide()
    view.backLeft:Hide()
    view.backRight:Hide()
    view.asAlt:Hide()
    view.hidden:SetText("")
    view.clear:Hide()
    view.showButton:Hide()
    view.empty:Hide()
    if view.menu then view.menu:Hide() end
    return
  end
  view.scroller:Show()
  view.overview:Show()
  view.showButton:Show()
  view.showButton:SetText(data.show.label)
  view.showButton:SetWidth(view.showButton.label:GetStringWidth() + view.showButton.iconRoom + 16)
  drawMenu(data.show)
  selected = data.selected
  view.clear:SetShown(data.clear ~= nil)
  view.hidden:ClearAllPoints()
  if data.clear then
    view.clear:SetText(data.clear)
    view.clear:SetWidth(view.clear.label:GetStringWidth() + 16)
    view.hidden:SetPoint("RIGHT", view.clear, "LEFT", -8, 0)
  else
    view.hidden:SetPoint("RIGHT", view.showButton, "LEFT", -8, 0)
  end
  if data.empty then
    view.emptyText:SetText(data.empty.text .. " · ")
    view.emptyAction.label:SetText(data.empty.action)
    view.emptyAction:SetWidth(view.emptyAction.label:GetStringWidth())
    view.empty:SetWidth(view.emptyText:GetStringWidth() + view.emptyAction:GetWidth())
    view.empty:ClearAllPoints()
    view.empty:SetPoint("TOP", view.scroller, "TOP", 0, -(laneY(1) + 30))
  end

  view.as:SetText(classHex(data.as.classFilename) .. data.as.name .. "|r")
  view.level:SetText(data.as.level)
  view.level:Show()
  view.asAlt:SetShown(data.as.alt)
  view.hidden:SetText(data.hidden or "")
  local room = page.width - 2 * INSET - view.showButton:GetWidth() - 8 - view.level:GetWidth() - 6
  if data.clear then room = room - view.clear:GetWidth() - 6 end
  if data.as.alt then room = room - view.asAlt:GetWidth() - 4 end
  local hidden = math.min(view.hidden:GetUnboundedStringWidth(), room * 0.55)
  view.hidden:SetWidth(hidden)
  view.as:SetWidth(math.min(view.as:GetUnboundedStringWidth() + 1, room - hidden - 8))

  drawAxis(data)
  drawGroups(data)
  drawDungeons(data)
  drawOverview(data)
  if opening then
    opening = false
    -- WoW: a frame's width may not be laid out until the next frame.
    scrollTo(data.you - view.scroller:GetWidth() / 2 - GLIDE_FROM)
    view.glide = GetTime()
  else
    DungeonsTab.scrolled()
  end
  DungeonsTab.escapeKeys()
end

function DungeonsTab.leave()
  opening = true
end
