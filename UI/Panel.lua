local _, ns = ...

local Panel = {}
ns.Panel = Panel

local Skin = ns.Skin

local SIDEBAR = 124
local GRIP = 12
local HEADER = Skin.HEADER_HEIGHT
local NAV_HEIGHT = 30
local NAV_TOP = 8
local NAV_BOTTOM = 24
local NAV_GAP = 10
local NAV_CHIP_X = 6
local NAV_CHIP_Y = 2
local NAV_CHIP_RADIUS = 2
local VERSION_HEIGHT = 18
local NEW_DOT = Skin.UNREAD_DOT
local REDRAW_EVERY = 30
local RESIZE_EVERY = 0.05

local TITLE = "Best Friends in Forever"
local SETUP_WIDTH = 320
local SETUP_COLUMN = 150
local SETUP_COLUMNS_Y = -72
local SETUP_Y = 10
local IMPORT_LIFT = 38
local CARD_GAP = 24
local CARD_LINE_GAP = 8
local CARD_BUTTON_GAP = 10
local CARD_BLOCK_GAP = 16
local BUTTON_HEIGHT = 24

local GOLD = Skin.GOLD
local MUTED = Skin.MUTED
local DIM = Skin.DIM
local TEXT = Skin.TEXT
local ONLINE = Skin.ONLINE
local ERROR = { 1, 0.42, 0.42 }

local function countOf(count)
  return count > 0 and tostring(count) or nil
end

local PAGE_NEWS = { new = "New", unread = "" }

local TABS = {
  { key = "roster", label = "Roster", module = ns.RosterTab },
  { key = "feed", label = "Feed", module = ns.FeedTab, news = function(core) return countOf(core:unseen()) end },
  { key = "playtimes", label = "Play Times", module = ns.PlayTimesTab },
  { key = "story", label = "Our story", module = ns.StoryTab, news = function(core) return PAGE_NEWS[core:storyMark()] end },
  {
    key = "card", startsGroup = true, label = "Weekly missions", labelBesideNews = "Missions", module = ns.CardTab,
    news = function(core) return PAGE_NEWS[core:crewCardMark()] end,
  },
  { key = "trophies", label = "Trophies", module = ns.TrophiesTab },
  { key = "spares", label = "Spares", module = ns.SparesTab, news = function(core) return countOf(core:unseenSpares()) end },
  { key = "professions", label = "Professions", module = ns.ProfessionsTab },
  { key = "dungeons", label = "Dungeons", module = ns.DungeonsTab },
  { key = "quests", label = "Quests", module = ns.QuestsTab },
  { key = "catches", label = "Catches", module = ns.CatchesTab },
  { key = "settings", label = "Settings", module = ns.SettingsTab, nav = "foot", withoutCrew = true },
  { key = "whatsnew", module = ns.WhatsNewTab, nav = "version" },
}

local core
local frame
local camp
local campHeight = 0
local firelight
local setup
local card
local nav
local pages = {}
local tab = "roster"
local shown

local function tabNamed(key)
  for _, entry in ipairs(TABS) do
    if entry.key == key then return entry end
  end
end

local function navDivider(button, y)
  local line = button:CreateTexture(nil, "BORDER")
  line:SetColorTexture(unpack(Skin.RULE))
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", 16, y)
  line:SetPoint("TOPRIGHT", -16, y)
end

local function navButton(label, onClick)
  local button = CreateFrame("Button", nil, frame.sidebar)
  button:SetHeight(NAV_HEIGHT)
  button.selected = Skin.chip(button, Skin.CHIP, NAV_CHIP_X, NAV_CHIP_Y, NAV_CHIP_RADIUS)
  Skin.chip(button, Skin.CHIP_HOVER, NAV_CHIP_X, NAV_CHIP_Y, NAV_CHIP_RADIUS, "HIGHLIGHT")
  button.label = Skin.label(button, "body", MUTED)
  button.label:SetPoint("LEFT", NAV_CHIP_X + 10, 0)
  button.label:SetText(label)
  button:SetScript("OnClick", onClick)
  return button
end

local function createVersion(onClick)
  local version = CreateFrame("Button", nil, frame.sidebar)
  version:SetHeight(VERSION_HEIGHT)
  version:SetPoint("BOTTOMLEFT", 0, NAV_BOTTOM - VERSION_HEIGHT)
  version:SetPoint("BOTTOMRIGHT", 0, NAV_BOTTOM - VERSION_HEIGHT)
  version.selected = Skin.chip(version, Skin.CHIP, NAV_CHIP_X, 1, NAV_CHIP_RADIUS)
  Skin.chip(version, Skin.CHIP_HOVER, NAV_CHIP_X, 1, NAV_CHIP_RADIUS, "HIGHLIGHT")
  version.label = Skin.label(version, "tiny", DIM)
  version.label:SetPoint("LEFT", NAV_CHIP_X + 10, 0)
  version.label:SetText(ns.VERSION)
  version.dot = Skin.unreadDot(version)
  version.dot:SetPoint("CENTER", version.label, "LEFT", -(NEW_DOT / 2 + 3), 0)
  version:SetScript("OnClick", onClick)
  version:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("What's new in BFF")
    GameTooltip:Show()
  end)
  version:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return version
end

local function createNav()
  nav = { buttons = {} }
  local above
  for _, entry in ipairs(TABS) do
    local open = function() Panel.show(entry.key) end
    local button
    if entry.nav == "version" then
      button = createVersion(open)
      nav.version = button
    else
      button = navButton(entry.label, open)
      nav.buttons[#nav.buttons + 1] = button
      if entry.nav == "foot" then
        navDivider(button, NAV_GAP / 2)
        button:SetPoint("BOTTOMLEFT", 0, NAV_BOTTOM)
        button:SetPoint("BOTTOMRIGHT", 0, NAV_BOTTOM)
      elseif above then
        local gap = entry.startsGroup and NAV_GAP or 0
        if entry.startsGroup then navDivider(button, gap / 2) end
        button:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
        button:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -gap)
        above = button
      else
        button:SetPoint("TOPLEFT", 0, -NAV_TOP)
        button:SetPoint("TOPRIGHT", 0, -NAV_TOP)
        above = button
      end
      if entry.news then
        button.news = Skin.newsPill(button)
        button.news:SetPoint("RIGHT", -10, 0)
      end
    end
    nav[entry.key] = button
  end
end

local function drawNav()
  if not nav then createNav() end
  local sidebarHeight = frame:GetHeight() - HEADER - campHeight - 1
  local height = math.min(NAV_HEIGHT, math.floor((sidebarHeight - NAV_TOP - NAV_BOTTOM - 2 * NAV_GAP) / #nav.buttons))
  for _, entry in ipairs(TABS) do
    local button = nav[entry.key]
    local selected = tab == entry.key
    button.selected:SetShown(selected)
    Skin.color(button.label, selected and Skin.WARM or entry.nav == "version" and DIM or MUTED)
    if entry.nav ~= "version" then button:SetHeight(height) end
    if entry.news then
      local news = not selected and entry.news(core) or nil
      button.news:SetNews(news)
      button.label:SetText(news and entry.labelBesideNews or entry.label)
    end
  end
  nav.version.dot:SetShown(core:hasNewChanges())
  nav.version:EnableMouse(core:whatsNew() ~= nil)
end

local function scrollView(page)
  if not page.view then
    page.view = ns.ScrollView.new(page.frame, page.listWidth)
  end
  return page.view
end

local function pageFor(entry)
  local page = pages[entry.key]
  if page then return page end
  page = {
    frame = CreateFrame("Frame", nil, frame.content),
    window = frame,
    core = core,
    redraw = Panel.refresh,
    scrollView = scrollView,
  }
  page.frame:SetAllPoints()
  page.frame:Hide()
  pages[entry.key] = page
  return page
end

local function leave(entry, closed)
  if entry.module.leave then entry.module.leave(closed) end
end

local function switchTo(entry)
  if shown == entry then return end
  if shown then
    leave(shown, false)
    pages[shown.key].frame:Hide()
  end
  shown = entry
end

local function drawTab(entry, inCrew)
  local page = pageFor(entry)
  page.width = frame:GetWidth() - (inCrew and SIDEBAR + 1 or 2)
  page.listWidth = page.width - ns.ScrollView.GUTTER
  page.height = frame:GetHeight() - HEADER - campHeight - 1
  page.campShown = camp:IsShown()
  page.frame:Show()
  entry.module.draw(page)
end

local function applyPlace()
  local saved = core:panelPlace(UIParent:GetWidth(), UIParent:GetHeight())
  frame:SetSize(saved.width, saved.height)
  frame:ClearAllPoints()
  if saved.left then
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", saved.left, saved.top)
  else
    frame:SetPoint("CENTER")
  end
end

-- WoW: the game's layout cache (SetUserPlaced) is applied before the panel
-- exists.
local function savePlace()
  frame.sizing, frame.moving, frame.resizePending = nil, nil, nil
  frame:StopMovingOrSizing()
  frame:SetUserPlaced(false)
  core:setPanelPlace(frame:GetWidth(), frame:GetHeight(), frame:GetLeft(), frame:GetTop())
end

local function createGrip()
  frame:SetResizable(true)
  local limits = ns.Core
  -- WoW: SetResizeBounds is Midnight's; older clients have SetMinResize and
  -- SetMaxResize.
  if frame.SetResizeBounds then
    frame:SetResizeBounds(limits.PANEL_MIN_WIDTH, limits.PANEL_MIN_HEIGHT,
      limits.PANEL_MAX_WIDTH, limits.PANEL_MAX_HEIGHT)
  else
    frame:SetMinResize(limits.PANEL_MIN_WIDTH, limits.PANEL_MIN_HEIGHT)
    frame:SetMaxResize(limits.PANEL_MAX_WIDTH, limits.PANEL_MAX_HEIGHT)
  end
  local grip = CreateFrame("Button", nil, frame)
  grip:SetSize(GRIP, GRIP)
  grip:SetPoint("BOTTOMRIGHT", -1, 1)
  grip:SetFrameLevel(frame:GetFrameLevel() + 10)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then
      frame.sizing = true
      frame:StartSizing("BOTTOMRIGHT")
    end
  end)
  grip:SetScript("OnMouseUp", function()
    if frame.sizing then savePlace() end
  end)
  grip:SetScript("OnDoubleClick", function() core:resetPanelPlace() end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Drag to resize")
    GameTooltip:AddLine("Double-click: default size, centred", MUTED[1], MUTED[2], MUTED[3])
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame.grip = grip
end

local CREW_BUTTON_HEIGHT = 20

local function createCrewButton()
  local button = CreateFrame("Button", nil, frame.header)
  button:SetHeight(CREW_BUTTON_HEIGHT)
  button:SetPoint("LEFT", frame.title, "RIGHT", 10, 0)
  Skin.fill(button, Skin.SECONDARY)
  Skin.border(button, Skin.BORDER)
  Skin.fill(button, Skin.HOVER, "HIGHLIGHT")
  button.label = Skin.label(button, "small", TEXT)
  button.label:SetPoint("LEFT", 8, 0)
  button.chevron = Skin.icon(button, "chevron", MUTED)
  button.chevron:SetPoint("LEFT", button.label, "RIGHT", 6, 0)
  button:SetScript("OnClick", function(self) ns.CrewMenu.show(self) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine(self.full)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  button:Hide()
  frame.crewButton = button
end

local function drawCrewButton(crews)
  local button = frame.crewButton
  button:SetShown(crews.header == true)
  if not crews.header then return end
  button.full = crews.current.label
  button.label:SetText(crews.current.headerLabel)
  button:SetWidth(button.label:GetStringWidth() + button.chevron:GetWidth() + 22)
end

local function create()
  frame = Skin.window("BFFPanel", ns.Core.PANEL_WIDTH, TITLE)
  local mark = Skin.foreverMark(frame.header, GOLD)
  mark:SetPoint("LEFT", 12, 0)
  frame.title:ClearAllPoints()
  frame.title:SetPoint("LEFT", mark, "RIGHT", 7, 0)
  applyPlace()
  frame:SetScript("OnDragStart", function()
    frame.moving = true
    frame:StartMoving()
  end)
  frame:SetScript("OnDragStop", savePlace)
  createGrip()
  frame:SetScript("OnShow", Panel.refresh)
  -- WoW: a frame hidden mid-move or mid-resize may get no OnDragStop or
  -- OnMouseUp.
  frame:SetScript("OnHide", function()
    if frame.sizing or frame.moving then savePlace() end
    if shown then leave(shown, true) end
    if shown and shown.withoutCrew and not core:crew() then tab = TABS[1].key end
    core:panelClosed()
  end)
  frame:SetScript("OnSizeChanged", function(self)
    if self.sizing then self.resizePending = true end
  end)
  local sinceRedraw = 0
  frame:SetScript("OnUpdate", function(_, elapsed)
    sinceRedraw = sinceRedraw + elapsed
    if sinceRedraw >= REDRAW_EVERY or (frame.resizePending and sinceRedraw >= RESIZE_EVERY) then
      frame.resizePending = nil
      sinceRedraw = 0
      Panel.refresh()
    end
  end)

  frame.contact = Skin.headerButton(frame.header, "message", "Get in touch", function() ns.Contact.show() end)
  frame.contact:SetPoint("RIGHT", frame.close, "LEFT", -2, 0)
  frame.report = Skin.headerButton(frame.header, "bug", "Report a bug", function() ns.Report.show() end)
  frame.report:SetPoint("RIGHT", frame.contact, "LEFT", -2, 0)

  frame.headerRight:ClearAllPoints()
  frame.headerRight:SetPoint("RIGHT", frame.report, "LEFT", -18, 0)
  local dividerLine = frame.header:CreateTexture(nil, "ARTWORK")
  dividerLine:SetSize(1, 14)
  dividerLine:SetPoint("RIGHT", frame.report, "LEFT", -9, 0)
  dividerLine:SetColorTexture(unpack(Skin.BORDER))
  frame.statusDivider = dividerLine
  createCrewButton()
  frame.onlineDot = frame.header:CreateTexture(nil, "OVERLAY")
  frame.onlineDot:SetSize(6, 6)
  frame.onlineDot:SetColorTexture(1, 1, 1, 1)
  Skin.color(frame.onlineDot, ONLINE)
  Skin.round(frame.header, frame.onlineDot)
  frame.onlineDot:SetPoint("RIGHT", frame.headerRight, "LEFT", -5, 0)

  camp = ns.CampScene.new(frame, { lanternHits = true })
  camp:SetPoint("TOPLEFT", 1, -HEADER)
  camp:SetPoint("TOPRIGHT", -1, -HEADER)
  Skin.edge(camp, "BOTTOM", Skin.LINE, "OVERLAY")
  firelight = ns.Firelight.new(frame)

  frame.sidebar = CreateFrame("Frame", nil, frame)
  frame.sidebar:SetPoint("BOTTOMLEFT", 1, 1)
  frame.sidebar:SetWidth(SIDEBAR - 1)
  Skin.fill(frame.sidebar, Skin.SIDEBAR)
  Skin.edge(frame.sidebar, "RIGHT", Skin.LINE)

  frame.content = CreateFrame("Frame", nil, frame)
end

local function drawCamp(inCrew)
  local view
  if inCrew then
    local width = frame:GetWidth() - 2
    local columns, height = camp:Measure(width, ns.CampScene.BAND_ROWS)
    view = core:camp(columns)
    campHeight = view and height or 0
  else
    campHeight = 0
  end
  camp:SetHeight(math.max(campHeight, 1))
  camp:Draw(view)
  if view and view.walkIn then core:walkedIn() end
  firelight:Place(camp, campHeight > 0 and frame:GetHeight() - HEADER - campHeight or nil)
end

local function layout(inCrew)
  drawCamp(inCrew)
  local top = -HEADER - campHeight
  frame.sidebar:SetShown(inCrew)
  frame.sidebar:ClearAllPoints()
  frame.sidebar:SetPoint("TOPLEFT", 1, top)
  frame.sidebar:SetPoint("BOTTOMLEFT", 1, 1)
  frame.content:ClearAllPoints()
  frame.content:SetPoint("TOPLEFT", inCrew and SIDEBAR or 1, top)
  frame.content:SetPoint("BOTTOMRIGHT", -1, 1)
  frame.onlineDot:SetShown(inCrew)
  frame.statusDivider:SetShown(inCrew)
  frame.headerRight:SetText(inCrew and core:rosterCounts().header or "")
  drawCrewButton(core:crews())
  frame.title:SetText(TITLE)
  local last = frame.crewButton:IsShown() and frame.crewButton or frame.title
  if inCrew then
    local right, left = last:GetRight(), frame.onlineDot:GetLeft()
    if not right or not left or right + 12 > left then frame.title:SetText("BFF") end
  end
end

local function createSetup()
  setup = CreateFrame("Frame", nil, frame.content)
  setup:SetSize(SETUP_WIDTH, -SETUP_COLUMNS_Y + 90)

  local nameLabel = Skin.label(setup, "label", DIM)
  nameLabel:SetPoint("TOPLEFT")
  nameLabel:SetText("DISPLAY NAME")
  setup.name = Skin.editBox(setup, SETUP_WIDTH)
  setup.name:SetMaxLetters(16)
  setup.name:SetPoint("TOPLEFT", nameLabel, "BOTTOMLEFT", 0, -6)
  setup.nameError = Skin.label(setup, "small", ERROR)
  setup.nameError:SetPoint("TOPLEFT", setup.name, "BOTTOMLEFT", 0, -4)
  setup.nameError:SetWidth(SETUP_WIDTH)

  local startLabel = Skin.label(setup, "label", DIM)
  startLabel:SetPoint("TOPLEFT", 0, SETUP_COLUMNS_Y)
  startLabel:SetText("START A CREW")
  setup.start = Skin.button(setup, "Start", function()
    local _, reason = core:startCrew(setup.name:GetText())
    setup.nameError:SetText(reason and ns.MESSAGES[reason] or "")
  end, true)
  setup.start:SetWidth(SETUP_COLUMN)
  setup.start:SetPoint("TOPLEFT", startLabel, "BOTTOMLEFT", 0, -6)

  local divider = setup:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(Skin.LINE[1], Skin.LINE[2], Skin.LINE[3], Skin.LINE[4])
  divider:SetWidth(1)
  divider:SetHeight(70)
  divider:SetPoint("TOP", setup, "TOPLEFT", SETUP_WIDTH / 2, SETUP_COLUMNS_Y)

  local joinLabel = Skin.label(setup, "label", DIM)
  joinLabel:SetPoint("TOPLEFT", SETUP_WIDTH - SETUP_COLUMN, SETUP_COLUMNS_Y)
  joinLabel:SetText("JOIN A CREW")
  setup.code = Skin.editBox(setup, SETUP_COLUMN)
  setup.code:SetMaxLetters(12)
  setup.code:SetPoint("TOPLEFT", joinLabel, "BOTTOMLEFT", 0, -6)
  local function join()
    local _, reason = core:joinCrew(setup.code:GetText(), setup.name:GetText())
    setup.nameError:SetText(reason == "invalidName" and ns.MESSAGES.invalidName or "")
    setup.codeError:SetText(reason and reason ~= "invalidName" and ns.MESSAGES[reason] or "")
  end
  setup.code:SetScript("OnEnterPressed", join)
  setup.join = Skin.button(setup, "Join", join)
  setup.join:SetWidth(SETUP_COLUMN)
  setup.join:SetPoint("TOPLEFT", setup.code, "BOTTOMLEFT", 0, -6)
  setup.codeError = Skin.label(setup, "small", ERROR)
  setup.codeError:SetPoint("TOPLEFT", setup.join, "BOTTOMLEFT", 0, -4)
  setup.codeError:SetWidth(SETUP_COLUMN)

  local section = CreateFrame("Frame", nil, setup)
  section:SetPoint("TOPLEFT", setup, "BOTTOMLEFT", 0, -2)
  section:SetSize(SETUP_WIDTH, 84)
  Skin.edge(section, "TOP", Skin.LINE)
  local importLabel = Skin.label(section, "label", DIM)
  importLabel:SetPoint("TOPLEFT", 0, -14)
  importLabel:SetText("HAD BFF BEFORE?")
  local import = Skin.button(section, "Import a backup", ns.ImportBackup.show)
  import:SetWidth(SETUP_WIDTH)
  import:SetPoint("TOPLEFT", importLabel, "BOTTOMLEFT", 0, -6)
  local importText = Skin.label(section, "small", MUTED)
  importText:SetPoint("TOPLEFT", import, "BOTTOMLEFT", 0, -6)
  importText:SetText("Brings back your Crews, Diary and settings from bffcamp.com.")
  setup.importSection = section

  local link = CreateFrame("Button", nil, setup)
  link:SetPoint("TOP", setup, "BOTTOM", 0, -6)
  link.label = Skin.label(link, "text", MUTED)
  link.label:SetPoint("CENTER")
  link.label:SetText("Had BFF before? " .. Skin.hex(Skin.WARM) .. "Import a backup|r")
  link:SetSize(link.label:GetStringWidth() + 16, 22)
  link:SetScript("OnClick", ns.ImportBackup.show)
  link:SetScript("OnEnter", function(self) Skin.color(self.label, Skin.WARM) end)
  link:SetScript("OnLeave", function(self) Skin.color(self.label, MUTED) end)
  setup.importLink = link
end

local function answer(command)
  return function()
    local _, reason = command()
    card.error:SetText(reason and ns.MESSAGES[reason] or "")
  end
end

local function cardText()
  local text = Skin.label(card, "text", MUTED)
  text:SetWidth(SETUP_WIDTH)
  text:SetSpacing(2)
  return text
end

local function createCard()
  card = CreateFrame("Frame", nil, frame.content)
  card:SetWidth(SETUP_WIDTH)
  card.hint = cardText()
  card.ask = cardText()
  card.place = Skin.button(card, "It's here", answer(function() return core:placeCrewHere() end), true)
  card.place:SetWidth(SETUP_COLUMN)
  card.fresh = Skin.button(card, "Start fresh", answer(function() return core:startFresh() end))
  card.fresh:SetWidth(SETUP_COLUMN)
  card.offer = cardText()
  card.bring = Skin.button(card, "Bring your Crew here", answer(function() return core:bringCrewHere() end), true)
  card.bring:SetWidth(SETUP_COLUMN)
  card.picker = cardText()
  card.picks = {}
  card.leftCrews = Skin.button(card, "", function(self) ns.CrewMenu.showLeft(self) end)
  card.leftCrews:SetWidth(SETUP_WIDTH)
  card.error = Skin.label(card, "small", ERROR)
  card.error:SetWidth(SETUP_WIDTH)
end

local function pickButton(i)
  local button = card.picks[i]
  if button then return button end
  button = Skin.button(card, "", function(self)
    local _, reason = core:switchCrew(self.crewId)
    card.error:SetText(reason and ns.MESSAGES[reason] or "")
  end)
  button:SetWidth(SETUP_WIDTH)
  button:HookScript("OnEnter", function(self)
    if not self.lockedText then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.lockedText, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  button:HookScript("OnLeave", function() GameTooltip:Hide() end)
  card.picks[i] = button
  return button
end

local function pickerButtons(crews)
  local buttons = {}
  for i, row in ipairs(crews.list) do
    local button = pickButton(i)
    button.crewId = row.id
    button:SetText(row.pickText)
    button:SetEnabled(not row.locked)
    button.lockedText = row.locked and crews.lockedText or nil
    buttons[#buttons + 1] = button
  end
  for i = #crews.list + 1, #card.picks do card.picks[i]:Hide() end
  if crews.leftButton then
    card.leftCrews:SetText(crews.leftButton)
    buttons[#buttons + 1] = card.leftCrews
  end
  return buttons
end

local function stackCard(blocks)
  local y = 0
  for i, block in ipairs(blocks) do
    if i > 1 then y = y + CARD_BLOCK_GAP end
    block.text:ClearAllPoints()
    block.text:SetPoint("TOPLEFT", 0, -y)
    y = y + block.text:GetStringHeight()
    if block.stacked then
      for _, button in ipairs(block.buttons) do
        y = y + CARD_LINE_GAP
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", 0, -y)
        y = y + BUTTON_HEIGHT
      end
    elseif block.buttons then
      y = y + CARD_BUTTON_GAP
      for j, button in ipairs(block.buttons) do
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", (j - 1) * (SETUP_WIDTH - SETUP_COLUMN), -y)
      end
      y = y + BUTTON_HEIGHT
    end
  end
  card.error:ClearAllPoints()
  card.error:SetPoint("TOPLEFT", 0, -(y + CARD_LINE_GAP))
  return y
end

local function drawCard()
  local lines = core:elsewhere()
  local crews = core:crews()
  local blocks = {}
  for _, part in ipairs({
    { line = crews.picker, text = card.picker, buttons = crews.picker and pickerButtons(crews), stacked = true },
    { line = lines.hint, text = card.hint },
    { line = lines.ask, text = card.ask, buttons = { card.place, card.fresh } },
    { line = lines.offer, text = card.offer, buttons = { card.bring } },
  }) do
    if part.line then
      part.text:SetText(part.line)
      blocks[#blocks + 1] = part
    end
  end
  local inUse = {}
  for _, block in ipairs(blocks) do
    inUse[block.text] = true
    for _, button in ipairs(block.buttons or {}) do inUse[button] = true end
  end
  for _, part in ipairs({ card.picker, card.leftCrews, card.hint, card.ask, card.place, card.fresh, card.offer,
    card.bring, unpack(card.picks) }) do
    part:SetShown(inUse[part] == true)
  end
  if #blocks == 0 then
    card:Hide()
    return 0
  end
  local height = stackCard(blocks)
  card:SetHeight(height)
  card:Show()
  return height + CARD_GAP
end

local function showSetup()
  if not setup then createSetup() end
  if not card then createCard() end
  if not setup:IsShown() then
    setup.name:SetText(ns.defaultDisplayName())
    setup.code:SetText("")
    setup.nameError:SetText("")
    setup.codeError:SetText("")
    card.error:SetText("")
  end
  local cardHeight = drawCard()
  setup:ClearAllPoints()
  local isSection = core:importOffer() == "section"
  setup.importSection:SetShown(isSection)
  setup.importLink:SetShown(not isSection)
  setup:SetPoint("CENTER", 0, SETUP_Y - cardHeight / 2 + (isSection and IMPORT_LIFT or 0))
  card:ClearAllPoints()
  card:SetPoint("BOTTOM", setup, "TOP", 0, CARD_GAP)
  setup:Show()
end

local function hideSetup()
  if setup then setup:Hide() end
  if card then card:Hide() end
end

function Panel.refresh()
  if not frame or not frame:IsShown() then return end
  local crew = core:crew()
  layout(crew ~= nil)
  local entry = tabNamed(tab) or TABS[1]
  if not crew and not entry.withoutCrew then entry = nil end
  switchTo(entry)
  if not entry then return showSetup() end
  hideSetup()
  drawTab(entry, crew ~= nil)
  if crew then drawNav() end
end

function Panel.settingChanged(key)
  if key == "panelPlace" and frame then applyPlace() end
  if key == "paused" or key == "panelPlace" or key == "camp" or key == "seasons" or key == "dayNight" or key == "raceHeads"
    or tab == "settings" then
    Panel.refresh()
  end
end

function Panel.cheered(memberId)
  if not memberId then return end
  if camp then camp:Hop(memberId) end
  ns.PocketCamp.cheered(memberId)
end

function Panel.campReaction(reaction)
  if camp and frame:IsShown() then camp:React(reaction) end
end

function Panel.petCue(kind)
  if camp and frame:IsShown() then camp:PetCue(kind) end
end

function Panel.toggle()
  if not frame then create() end
  frame:SetShown(not frame:IsShown())
end

function Panel.show(name)
  if not frame then create() end
  tab = name
  if frame:IsShown() then Panel.refresh() else frame:Show() end
end

function Panel.hide()
  if frame then frame:Hide() end
end

function Panel.showPlayTimes(memberId)
  ns.PlayTimesTab.pick(memberId)
  Panel.show("playtimes")
end

function Panel.start(theCore)
  core = theCore
  ns.ProfessionsTab.sortLike(ns.RosterTab.order)
end
