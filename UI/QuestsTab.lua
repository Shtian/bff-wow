local _, ns = ...

local QuestsTab = {}
ns.QuestsTab = QuestsTab

local Skin = ns.Skin

local GOLD = Skin.GOLD
local TEXT = Skin.TEXT
local MUTED = Skin.MUTED
local DIM = Skin.DIM
local ONLINE = Skin.ONLINE

local INSET = 12
local TOOLBAR_LINE = 26
local CHIP_HEIGHT = 20
local CHIP_PAD = 7
local CHIP_GAP = 4
local ONLINE_DOT = 5
local PLAN_PAD = 7
local ACTION_HEIGHT = 20
local ACTION_GAP = 4
local SECTION = 30
local ZONE = 22
local ROW = 22
local NOTE = 20
local FLAG = 10
local LEVEL = 20
local WHO_SHARE = 0.58
local FADED = 0.6
local PLAN_ART = "feed"

local core
local page
local view
local selected = {}
local collapsed = {}
local restOpen = false

local function redraw()
  if page then QuestsTab.draw(page) end
end

local function pick(memberId, add)
  selected = ns.Core.selectQuests(selected, { memberId }, add)
  redraw()
end

local function clearSelection()
  if #selected == 0 then return end
  selected = {}
  redraw()
end

local function showLines(owner, title, lines)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:AddLine(title, TEXT[1], TEXT[2], TEXT[3])
  for _, line in ipairs(lines or {}) do GameTooltip:AddLine(line, MUTED[1], MUTED[2], MUTED[3], true) end
  GameTooltip:Show()
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function chip(index)
  local button = view.chips[index]
  if button then return button end
  button = CreateFrame("Button", nil, view.toolbar)
  button:SetHeight(CHIP_HEIGHT)
  button.on = Skin.fill(button, Skin.CHIP, "BACKGROUND")
  button.lines = Skin.border(button, Skin.BORDER)
  Skin.fill(button, Skin.CHIP_HOVER, "HIGHLIGHT")
  button.dot = Skin.fill(button, ONLINE, "ARTWORK")
  button.dot:ClearAllPoints()
  button.dot:SetSize(ONLINE_DOT, ONLINE_DOT)
  button.dot:SetPoint("LEFT", CHIP_PAD, 0)
  button.label = Skin.label(button, "text")
  button:SetScript("OnClick", function(self)
    if self.memberId then pick(self.memberId, IsShiftKeyDown()) else clearSelection() end
  end)
  button:SetScript("OnEnter", function(self)
    if self.tip then showLines(self, self.label:GetText(), self.tip) end
  end)
  button:SetScript("OnLeave", hideTooltip)
  view.chips[index] = button
  return button
end

local function drawChip(button, entry, memberId)
  button.memberId = memberId
  button.tip = entry.tip
  button.label:SetText(entry.text)
  if entry.unknown then
    Skin.color(button.label, DIM)
  elseif entry.classFilename then
    button.label:SetTextColor(Skin.classColor(entry.classFilename))
  else
    Skin.color(button.label, TEXT)
  end
  button.on:SetShown(entry.on == true)
  for _, line in ipairs(button.lines) do line:SetShown(entry.on == true) end
  button.dot:SetShown(entry.online == true)
  local left = CHIP_PAD + (entry.online and ONLINE_DOT + 4 or 0)
  button.label:ClearAllPoints()
  button.label:SetPoint("LEFT", left, 0)
  button:SetWidth(left + button.label:GetStringWidth() + CHIP_PAD)
  button:Show()
end

local function drawToolbar(with)
  view.withLabel:SetText(with.label)
  local x = INSET + view.withLabel:GetStringWidth() + 6
  local y = 0
  local room = page.width - INSET
  local entries = { { entry = with.everyone } }
  for _, member in ipairs(with.members) do entries[#entries + 1] = { entry = member, memberId = member.memberId } end
  for i, item in ipairs(entries) do
    local button = chip(i)
    drawChip(button, item.entry, item.memberId)
    if x + button:GetWidth() > room and i > 1 then
      x = INSET
      y = y + TOOLBAR_LINE
    end
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", view.toolbar, "TOPLEFT", x, -y - (TOOLBAR_LINE - CHIP_HEIGHT) / 2)
    x = x + button:GetWidth() + CHIP_GAP
  end
  Skin.hideFrom(view.chips, #entries + 1)
  local height = y + TOOLBAR_LINE
  view.toolbar:SetHeight(height)
  return height
end

local function scrollToZone(name)
  local y = name and view.zoneTops[name]
  if not y then return end
  local list = view.list
  list:SetVerticalScroll(math.min(list:GetVerticalScrollRange(), y))
  list:Fit(view.listHeight)
end

local function actionButton(text, onClick)
  local button = Skin.button(view.plan, text, onClick)
  button:SetHeight(ACTION_HEIGHT)
  button.label:SetFontObject(Skin.fonts.small)
  return button
end

local function drawPlan(plan, top)
  if not plan then
    view.plan:Hide()
    return 0
  end
  local buttons = {}
  view.whisper:SetShown(plan.whisper ~= nil)
  view.invite:SetShown(plan.invite ~= nil)
  if plan.whisper then
    view.whisper.fullName = plan.whisper.fullName
    view.whisper:SetText(plan.whisper.text)
    view.whisper:SetWidth(view.whisper.label:GetStringWidth() + 16)
    buttons[#buttons + 1] = view.whisper
  end
  if plan.invite then
    view.invite.fullName = plan.invite.fullName
    view.invite:SetText(plan.invite.text)
    view.invite:SetWidth(view.invite.label:GetStringWidth() + 16)
    buttons[#buttons + 1] = view.invite
  end
  local right = INSET
  for i = #buttons, 1, -1 do
    local button = buttons[i]
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT", view.plan, "TOPRIGHT", -right, -PLAN_PAD)
    right = right + button:GetWidth() + ACTION_GAP
  end
  view.planText:SetWidth(page.width - INSET - right - (#buttons > 0 and 6 or 0))
  view.planText:SetText(plan.text)
  view.plan.zone = plan.zone
  view.plan.tip = plan.tip
  local height = math.max(view.planText:GetStringHeight(), #buttons > 0 and ACTION_HEIGHT or 0) + PLAN_PAD * 2
  view.plan:ClearAllPoints()
  view.plan:SetPoint("TOPLEFT", view, "TOPLEFT", 0, -top)
  view.plan:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, -top)
  view.plan:SetHeight(height)
  view.plan:Show()
  return height
end

local function whoText(who)
  local parts = {}
  for _, segment in ipairs(who) do
    local color
    if segment.gold then
      color = Skin.hex(GOLD)
    elseif segment.dim then
      color = Skin.hex(MUTED)
    elseif segment.classFilename then
      local r, g, b = Skin.classColor(segment.classFilename)
      color = Skin.hex({ r, g, b })
    else
      color = Skin.hex(MUTED)
    end
    parts[#parts + 1] = color .. segment.text .. "|r"
  end
  return table.concat(parts)
end

local function pooled(kind, make)
  local pool = view.pools[kind]
  pool.used = pool.used + 1
  local item = pool[pool.used]
  if not item then
    item = make()
    pool[pool.used] = item
  end
  item:Show()
  return item
end

local function sectionLine()
  local line = CreateFrame("Button", nil, view.list.content)
  line:SetHeight(SECTION)
  line.label = Skin.sectionLabel(line, INSET, -4)
  line.count = Skin.label(line, "small", MUTED)
  line.count:SetPoint("LEFT", line.label, "RIGHT", 6, 0)
  line.toggle = Skin.label(line, "small", MUTED)
  line.toggle:SetPoint("RIGHT", -INSET, -4)
  line.rule = Skin.rule(line)
  line.rule:ClearAllPoints()
  line.rule:SetPoint("LEFT", line.count, "RIGHT", 8, 0)
  line.rule:SetPoint("RIGHT", line.toggle, "LEFT", -8, 0)
  line:SetScript("OnClick", function(self)
    collapsed[self.key] = not collapsed[self.key]
    redraw()
  end)
  line:SetScript("OnEnter", function(self) Skin.color(self.toggle, TEXT) end)
  line:SetScript("OnLeave", function(self) Skin.color(self.toggle, MUTED) end)
  return line
end

local function restLine()
  local line = CreateFrame("Button", nil, view.list.content)
  line:SetHeight(ROW)
  line.hover = Skin.fill(line, Skin.HOVER, "HIGHLIGHT")
  line.text = Skin.label(line, "small", MUTED)
  line.text:SetPoint("LEFT", INSET, 0)
  line:SetScript("OnClick", function()
    restOpen = not restOpen
    redraw()
  end)
  return line
end

local function zoneLine()
  local line = CreateFrame("Frame", nil, view.list.content)
  line:SetHeight(ZONE)
  line.name = Skin.label(line, "heading", TEXT)
  line.name:SetPoint("BOTTOMLEFT", INSET, 3)
  return line
end

local function noteLine()
  local line = CreateFrame("Frame", nil, view.list.content)
  line:SetHeight(NOTE)
  line.text = Skin.label(line, "small", MUTED)
  line.text:SetPoint("LEFT", INSET, 0)
  return line
end

local function toggleFlag(flag)
  if not flag.questId then return end
  core:setQuestTogether(flag.questId, not flag.together)
  redraw()
  if GameTooltip:IsOwned(flag) then hideTooltip() end
end

local function questLine()
  local line = CreateFrame("Frame", nil, view.list.content)
  line:SetHeight(ROW)
  line:EnableMouse(true)
  line.hover = Skin.fill(line, Skin.HOVER, "BORDER")
  line.hover:Hide()
  line.flag = CreateFrame("Button", nil, line)
  line.flag:SetSize(FLAG + 6, FLAG + 6)
  line.flag:SetPoint("LEFT", INSET - 3, 0)
  line.flag.mark = line.flag:CreateTexture(nil, "ARTWORK")
  line.flag.mark:SetSize(FLAG, FLAG)
  line.flag.mark:SetPoint("CENTER")
  line.flag.edge = CreateFrame("Frame", nil, line.flag)
  line.flag.edge:SetSize(FLAG, FLAG)
  line.flag.edge:SetPoint("CENTER")
  Skin.border(line.flag.edge, DIM)
  line.flag:SetScript("OnClick", toggleFlag)
  line.flag:SetScript("OnEnter", function(self)
    line.hover:Show()
    showLines(self, self.tip)
  end)
  line.flag:SetScript("OnLeave", function()
    line.hover:Hide()
    hideTooltip()
  end)
  line.level = Skin.label(line, "small", MUTED)
  line.level:SetJustifyH("RIGHT")
  line.level:SetWidth(LEVEL)
  line.level:SetPoint("LEFT", INSET + FLAG + 4, 0)
  line.who = Skin.label(line, "small")
  line.who:SetJustifyH("RIGHT")
  line.who:SetWordWrap(false)
  line.who:SetPoint("RIGHT", -INSET, 0)
  line.title = Skin.label(line, "text", TEXT)
  line.title:SetWordWrap(false)
  line.title:SetJustifyH("LEFT")
  line.title:SetPoint("LEFT", line.level, "RIGHT", 6, 0)
  line.title:SetPoint("RIGHT", line.who, "LEFT", -8, 0)
  line:SetScript("OnEnter", function(self)
    self.hover:Show()
    showLines(self, self.title:GetText(), self.tip)
  end)
  line:SetScript("OnLeave", function(self)
    self.hover:Hide()
    hideTooltip()
  end)
  return line
end

local function place(item, y)
  item:ClearAllPoints()
  item:SetPoint("TOPLEFT", view.list.content, "TOPLEFT", 0, -y)
  item:SetPoint("TOPRIGHT", view.list.content, "TOPRIGHT", 0, -y)
  return y + item:GetHeight()
end

-- WoW: GetQuestDifficultyColor(level) gives the quest log's colour for a quest
-- of that level against the player's own level: grey, green, yellow, orange or red.
local function levelColor(level)
  if not level or level <= 0 or not GetQuestDifficultyColor then return MUTED end
  local color = GetQuestDifficultyColor(level)
  if type(color) ~= "table" or not color.r then return MUTED end
  return { color.r, color.g, color.b }
end

local function drawQuest(quest, own, y)
  local line = pooled("quest", questLine)
  line.tip = quest.tip
  line.flag:SetShown(own)
  line.flag.questId = own and quest.id or nil
  line.flag.together = quest.together == true
  line.flag.tip = quest.flagTip
  if quest.together then
    line.flag.mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  else
    line.flag.mark:SetColorTexture(0, 0, 0, 0)
  end
  line.flag.edge:SetShown(not quest.together)
  line.level:SetText(quest.levelText)
  Skin.color(line.level, levelColor(quest.level))
  line.title:SetText(quest.title)
  Skin.color(line.title, quest.loading and MUTED or TEXT)
  line.who:SetText(whoText(quest.who))
  line.who:SetWidth(math.min(line.who:GetUnboundedStringWidth(), math.floor(page.listWidth * WHO_SHARE)))
  line:SetAlpha(quest.faded and FADED or 1)
  return place(line, y)
end

local function drawNote(text, y)
  local line = pooled("note", noteLine)
  line.text:SetText(text)
  return place(line, y)
end

local function drawZones(zones, own, y)
  for _, zone in ipairs(zones) do
    local heading = pooled("zone", zoneLine)
    heading.name:SetText(zone.name)
    if not view.zoneTops[zone.name] then view.zoneTops[zone.name] = y end
    y = place(heading, y)
    for _, quest in ipairs(zone.quests) do y = drawQuest(quest, own, y) end
  end
  return y
end

local function drawSection(section, y)
  local line = pooled("section", sectionLine)
  line.key = section.key
  line.label:SetText(section.title)
  line.count:SetText(section.count)
  line.toggle:SetText(collapsed[section.key] and "Show" or "Hide")
  y = place(line, y)
  if collapsed[section.key] then return y end
  if section.empty then y = drawNote(section.empty, y) end
  local own = section.key == "yours"
  y = drawZones(section.zones, own, y)
  if section.rest then
    local rest = pooled("rest", restLine)
    rest.text:SetText((restOpen and "- " or "+ ") .. section.rest.text)
    y = place(rest, y)
    if restOpen then y = drawZones(section.rest.zones, own, y) end
  end
  return y
end

local function createView()
  view = CreateFrame("Frame", nil, page.frame)
  view:SetAllPoints()
  view.toolbar = CreateFrame("Frame", nil, view)
  view.toolbar:SetPoint("TOPLEFT")
  view.toolbar:SetPoint("TOPRIGHT")
  Skin.edge(view.toolbar, "BOTTOM", Skin.LINE)
  view.withLabel = Skin.label(view.toolbar, "text", MUTED)
  view.withLabel:SetPoint("TOPLEFT", INSET, -(TOOLBAR_LINE / 2) + 7)
  view.chips = {}

  view.plan = CreateFrame("Button", nil, view)
  Skin.edge(view.plan, "BOTTOM", Skin.LINE)
  view.planText = Skin.label(view.plan, "text", MUTED)
  view.planText:SetJustifyH("LEFT")
  view.planText:SetWordWrap(true)
  view.planText:SetPoint("TOPLEFT", INSET, -PLAN_PAD)
  view.plan:SetScript("OnClick", function(self) scrollToZone(self.zone) end)
  view.plan:SetScript("OnEnter", function(self)
    if self.tip and #self.tip > 0 then showLines(self, self.zone or "Questing together", self.tip) end
  end)
  view.plan:SetScript("OnLeave", hideTooltip)
  view.whisper = actionButton("", function(self) ns.Actions.whisper(self.fullName) end)
  view.invite = actionButton("", function(self) ns.Actions.invite(self.fullName) end)

  view.list = page:scrollView()
  view.pools = { section = { used = 0 }, zone = { used = 0 }, quest = { used = 0 }, note = { used = 0 },
    rest = { used = 0 } }
  view.empty = ns.EmptyState.new(view)
end

local function startPools()
  for _, pool in pairs(view.pools) do pool.used = 0 end
end

local function endPools()
  for _, pool in pairs(view.pools) do
    for i = pool.used + 1, #pool do pool[i]:Hide() end
  end
end

function QuestsTab.draw(thePage)
  page, core = thePage, thePage.core
  if not view then createView() end
  local data = core:quests(selected)
  if not data then
    view:Hide()
    return
  end
  view:Show()
  selected = data.selected
  local top = drawToolbar(data.with)
  top = top + drawPlan(data.plan, top)
  view.list:Between(top, 0)
  view.zoneTops = {}
  startPools()

  if data.empty then
    view.list:Hide()
    view.empty:Set(ns.EmptyState.view({ art = PLAN_ART, title = data.empty.title,
      text = data.empty.note and (data.empty.text .. "\n\n" .. data.empty.note) or data.empty.text },
      not core:setting("camp")))
    view.empty:Place(view, page.width, page.height - top, top)
    endPools()
    return
  end
  view.empty:Hide()
  view.list:Show()
  local y = 0
  for _, section in ipairs(data.sections) do y = drawSection(section, y) end
  for _, note in ipairs(data.notes) do y = drawNote(note, y) end
  endPools()
  view.listHeight = y + 6
  view.list:Fit(view.listHeight)
end
