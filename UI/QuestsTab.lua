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
local TOOLBAR_PAD = 5
local DIVIDER_GAP = 8
local FRIENDS_ROOM = 160
local DIVIDER_ALPHA = 0.35
local CHIP_HEIGHT = 20
local CHIP_PAD = 7
local CHIP_GAP = 4
local ONLINE_DOT = 6
local HEAD_PAD = 7
local ACTION_HEIGHT = 20
local ACTION_GAP = 4
local ZONE = 28
local ROW = 25
local LEVEL_WIDTH = 22
local TITLE_GAP = 7
local DETAIL_GAP = 2
local INLINE_MIN = 300
local NOTE = 24
local FLAG = 10
local FADED = 0.6
local STEPS = 4
local STEP_WIDTH = 6
local STEP_GAP = 2
local BAR_WIDTH = STEPS * (STEP_WIDTH + STEP_GAP) - STEP_GAP
local BAR_HEIGHT = 5
local STEP_ON = Skin.warm(0.64)
local STEP_OFF = Skin.warm(0.14)
local BAR_GAP = 8

local core
local page
local view
local tab
local zoneOpen = {}

local function redraw()
  if page then QuestsTab.draw(page) end
end

local function showLines(owner, title, lines, hints)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:AddLine(title, TEXT[1], TEXT[2], TEXT[3])
  for _, line in ipairs(lines or {}) do GameTooltip:AddLine(line, MUTED[1], MUTED[2], MUTED[3], true) end
  for _, line in ipairs(hints or {}) do GameTooltip:AddLine(line, DIM[1], DIM[2], DIM[3], true) end
  GameTooltip:Show()
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function zoneKey(name)
  return tostring(tab) .. "\n" .. name
end

local function isOpen(zone)
  local chosen = zoneOpen[zoneKey(zone.name)]
  if chosen == nil then return zone.open end
  return chosen
end

local function chip(index)
  local button = view.chips[index]
  if button then return button end
  button = CreateFrame("Button", nil, view.toolbar)
  button:SetHeight(CHIP_HEIGHT)
  button.on = Skin.fill(button, Skin.warm(0.13), "BACKGROUND")
  button.lines = Skin.border(button, Skin.warm(0.18))
  Skin.fill(button, Skin.CHIP_HOVER, "HIGHLIGHT")
  button.dot = Skin.fill(button, ONLINE, "ARTWORK")
  button.dot:ClearAllPoints()
  button.dot:SetSize(ONLINE_DOT, ONLINE_DOT)
  button.dot:SetPoint("LEFT", CHIP_PAD, 0)
  Skin.round(button, button.dot)
  button.label = Skin.label(button, "text")
  button:SetScript("OnClick", function(self)
    if tab == self.key then return end
    tab = self.key
    redraw()
  end)
  button:SetScript("OnEnter", function(self)
    if self.tip then showLines(self, self.title, self.tip) end
  end)
  button:SetScript("OnLeave", hideTooltip)
  view.chips[index] = button
  return button
end

local function drawChip(button, entry)
  button.key = entry.key
  button.tip = entry.tip
  button.title = entry.text
  local text = entry.text
  if entry.count and entry.count > 0 then text = text .. " " .. Skin.hex(MUTED) .. entry.count .. "|r" end
  button.label:SetText(text)
  if entry.classFilename then
    button.label:SetTextColor(Skin.classColor(entry.classFilename))
  else
    Skin.color(button.label, entry.on and Skin.WARM or TEXT)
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

local function drawToolbar(tabs)
  local x, y = INSET, 0
  local lineStart = INSET
  local room = page.width - INSET
  local chipTop = TOOLBAR_PAD + (TOOLBAR_LINE - CHIP_HEIGHT) / 2
  view.divider:Hide()
  for i, entry in ipairs(tabs) do
    local button = chip(i)
    drawChip(button, entry)
    local previous = tabs[i - 1]
    if previous and previous.fixed and not entry.fixed then
      x = x - CHIP_GAP + DIVIDER_GAP
      view.divider:ClearAllPoints()
      view.divider:SetPoint("TOPLEFT", view.toolbar, "TOPLEFT", x, -chipTop)
      view.divider:Show()
      x = x + 1 + DIVIDER_GAP
      if room - x >= FRIENDS_ROOM then lineStart = x end
    end
    if x + button:GetWidth() > room and x > lineStart then
      x = lineStart
      y = y + TOOLBAR_LINE
    end
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", view.toolbar, "TOPLEFT", x, -y - chipTop)
    x = x + button:GetWidth() + CHIP_GAP
  end
  Skin.hideFrom(view.chips, #tabs + 1)
  local height = y + TOOLBAR_LINE + TOOLBAR_PAD * 2
  view.toolbar:SetHeight(height)
  return height
end

local function actionButton(text, onClick)
  local button = Skin.button(view.head, text, onClick)
  button:SetHeight(ACTION_HEIGHT)
  button.label:SetFontObject(Skin.fonts.small)
  return button
end

local function placeAction(button, action, right)
  button:SetShown(action ~= nil)
  if not action then return right end
  button.fullName = action.fullName
  button:SetText(action.text)
  button:SetWidth(button.label:GetStringWidth() + 16)
  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", view.head, "TOPRIGHT", -right, -HEAD_PAD)
  return right + button:GetWidth() + ACTION_GAP
end

local function drawHead(data, top)
  if not data.header then
    view.head:Hide()
    return 0
  end
  local right = INSET
  right = placeAction(view.invite, data.invite, right)
  right = placeAction(view.whisper, data.whisper, right)
  view.headText:SetWidth(page.width - INSET - right - 6)
  view.headText:SetText(data.header)
  local height = math.max(view.headText:GetStringHeight(), ACTION_HEIGHT) + HEAD_PAD * 2
  view.headText:ClearAllPoints()
  view.headText:SetPoint("LEFT", view.head, "TOPLEFT", INSET, -height / 2)
  view.head:ClearAllPoints()
  view.head:SetPoint("TOPLEFT", view, "TOPLEFT", 0, -top)
  view.head:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, -top)
  view.head:SetHeight(height)
  view.head:Show()
  return height
end

local function segmentsText(segments)
  local parts = {}
  for _, segment in ipairs(segments) do
    local color
    if segment.gold then
      color = Skin.hex(GOLD)
    elseif segment.dim then
      color = Skin.hex(DIM)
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

local function zoneLine()
  local line = CreateFrame("Button", nil, view.list.content)
  line:SetHeight(ZONE)
  Skin.fill(line, Skin.HOVER, "HIGHLIGHT")
  line.mark = Skin.label(line, "small", MUTED)
  line.mark:SetWidth(FLAG + 4)
  line.mark:SetJustifyH("LEFT")
  line.mark:SetPoint("LEFT", INSET, -3)
  line.name = Skin.label(line, "section", MUTED)
  line.name:SetWordWrap(false)
  line.name:SetPoint("LEFT", line.mark, "RIGHT", 0, 0)
  line.count = Skin.label(line, "small", DIM)
  line.count:SetPoint("LEFT", line.name, "RIGHT", 6, 0)
  line.summary = Skin.label(line, "small")
  line.summary:SetJustifyH("RIGHT")
  line.summary:SetWordWrap(false)
  line.summary:SetPoint("RIGHT", -INSET, -3)
  line.rule = Skin.rule(line)
  line:SetScript("OnEnter", function(self)
    if self.name:IsTruncated() or self.summary:IsTruncated() then
      showLines(self, self.zoneName, { self.summary:GetText() })
    end
  end)
  line:SetScript("OnLeave", hideTooltip)
  line:SetScript("OnClick", function(self)
    zoneOpen[zoneKey(self.zoneName)] = not self.open
    redraw()
  end)
  return line
end

local function noteLine()
  local line = CreateFrame("Frame", nil, view.list.content)
  line:SetHeight(NOTE)
  line.text = Skin.label(line, "small", MUTED)
  line.text:SetPoint("LEFT", INSET, 0)
  line.text:SetPoint("RIGHT", -INSET, 0)
  line.text:SetJustifyH("LEFT")
  return line
end

local function toggleFlag(flag)
  if not flag.questId then return end
  core:setQuestTogether(flag.questId, not flag.together)
  redraw()
  if GameTooltip:IsOwned(flag) then hideTooltip() end
end

-- WoW: QuestMapFrame_OpenToQuestDetails opens the world map's quest log at a
-- quest in your log.
local function openInQuestLog(questId)
  if QuestMapFrame_OpenToQuestDetails then QuestMapFrame_OpenToQuestDetails(questId) end
end

-- WoW: a quest link is |Hquest:id:level|h; the game names and colours it when
-- clicked, so a fallback with the shown name works where GetQuestLink can't.
local function linkInChat(quest)
  local link = GetQuestLink and GetQuestLink(quest.id)
  if not link and not quest.loading then
    link = ("|cffffff00|Hquest:%d:%d|h[%s]|h|r"):format(quest.id, quest.level, quest.title)
  end
  if not link then return end
  local insertLink = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
  if insertLink and insertLink(link) then return end
  local openChat = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
  if openChat then openChat(link) end
end

local function questHints(quest)
  local hints = {}
  if quest.inLog and QuestMapFrame_OpenToQuestDetails then hints[#hints + 1] = "Click to open it in your quest log" end
  hints[#hints + 1] = "Shift-click to link it in chat"
  return hints
end

local function questLine()
  local line = CreateFrame("Button", nil, view.list.content)
  line:SetHeight(ROW)
  line.hover = Skin.fill(line, Skin.HOVER, "BORDER")
  line.hover:Hide()
  line.flag = CreateFrame("Button", nil, line)
  line.flag:SetSize(FLAG + 6, FLAG + 6)
  line.flag.mark = line.flag:CreateTexture(nil, "ARTWORK")
  line.flag.mark:SetSize(FLAG, FLAG)
  line.flag.mark:SetPoint("CENTER")
  line.flag.edge = CreateFrame("Frame", nil, line.flag)
  line.flag.edge:SetSize(FLAG, FLAG)
  line.flag.edge:SetPoint("CENTER")
  Skin.border(line.flag.edge, MUTED)
  line.flag:SetScript("OnClick", toggleFlag)
  line.flag:SetScript("OnEnter", function(self)
    line.hover:Show()
    showLines(self, self.tip)
  end)
  line.flag:SetScript("OnLeave", function()
    line.hover:Hide()
    hideTooltip()
  end)
  line.bar = CreateFrame("Frame", nil, line)
  line.bar:SetSize(BAR_WIDTH, BAR_HEIGHT)
  line.bar.steps = {}
  for i = 1, STEPS do
    local step = line.bar:CreateTexture(nil, "ARTWORK")
    step:SetSize(STEP_WIDTH, BAR_HEIGHT)
    step:SetPoint("LEFT", (i - 1) * (STEP_WIDTH + STEP_GAP), 0)
    line.bar.steps[i] = step
  end
  Skin.snapToPixels(line.bar)
  line.who = Skin.label(line, "small")
  line.who:SetWordWrap(true)
  line.level = Skin.badge(line, "small")
  line.level:SetHeight(16)
  line.level:SetWidth(LEVEL_WIDTH)
  line.title = Skin.label(line, "body", TEXT)
  line.title:SetWordWrap(true)
  line:SetScript("OnClick", function(self)
    local quest = self.quest
    if not quest then return end
    if IsModifiedClick("CHATLINK") then
      linkInChat(quest)
    elseif quest.inLog then
      openInQuestLog(quest.id)
    end
  end)
  line:SetScript("OnEnter", function(self)
    self.hover:Show()
    showLines(self, self.quest.title, self.quest.tip, questHints(self.quest))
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

local function drawBar(bar, progress)
  bar:SetShown(progress ~= nil)
  if not progress then return end
  for i, step in ipairs(bar.steps) do
    step:SetColorTexture(unpack(i <= progress.step and STEP_ON or STEP_OFF))
  end
end

local function layoutQuest(line, left, barSlot)
  local titleX = left + LEVEL_WIDTH + TITLE_GAP
  local slot = barSlot and BAR_WIDTH + BAR_GAP or 0
  local room = page.listWidth - titleX - INSET
  local whoWidth = line.who:GetUnboundedStringWidth()
  local detail = whoWidth > 0 and whoWidth + BAR_GAP or 0
  local stacked = whoWidth > 0 and (room < INLINE_MIN or line.title:GetUnboundedStringWidth() + detail + slot > room)
  line.title:SetWidth(stacked and room or room - detail - slot)
  line.who:SetWidth(math.max(1, math.min(whoWidth, room - slot)))
  line.who:SetJustifyH(stacked and "LEFT" or "RIGHT")
  local titleHeight = math.max(16, line.title:GetStringHeight())
  local height = ROW - 16 + titleHeight
  local center = height / 2
  line.title:ClearAllPoints()
  line.title:SetPoint("LEFT", line, "TOPLEFT", titleX, -center)
  line.level:ClearAllPoints()
  line.level:SetPoint("LEFT", line, "TOPLEFT", left, -ROW / 2)
  line.flag:ClearAllPoints()
  line.flag:SetPoint("LEFT", line, "TOPLEFT", INSET - 3, -ROW / 2)
  line.who:ClearAllPoints()
  if stacked then
    local h = line.who:GetStringHeight()
    center = center + titleHeight / 2 + DETAIL_GAP + h / 2
    height = height + DETAIL_GAP + h
    line.who:SetPoint("LEFT", line, "TOPLEFT", titleX, -center)
  else
    line.who:SetPoint("RIGHT", line, "TOPRIGHT", -INSET - slot, -center)
  end
  line.bar:ClearAllPoints()
  line.bar:SetPoint("RIGHT", line, "TOPRIGHT", -INSET, -center)
  line:SetHeight(height)
end

local function drawQuest(quest, y, barSlot)
  local line = pooled("quest", questLine)
  line.quest = quest
  local flagged = quest.flaggable == true
  line.flag:SetShown(flagged)
  line.flag.questId = flagged and quest.id or nil
  line.flag.together = quest.together == true
  line.flag.tip = quest.flagTip
  if quest.together then
    line.flag.mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  else
    line.flag.mark:SetColorTexture(0, 0, 0, 0)
  end
  line.flag.edge:SetShown(not quest.together)
  line.level:SetShown(quest.levelText ~= "")
  line.level.label:SetText(quest.levelText)
  Skin.color(line.level.label, levelColor(quest.level))
  local tag = quest.tag and (" %s(%s)|r"):format(Skin.hex(DIM), quest.tag) or ""
  line.title:SetText(quest.title .. tag)
  Skin.color(line.title, quest.loading and MUTED or TEXT)
  drawBar(line.bar, quest.progress)
  line.who:SetText(segmentsText(quest.who))
  layoutQuest(line, flagged and INSET + FLAG + 6 or INSET, barSlot)
  line:SetAlpha(quest.faded and FADED or 1)
  return place(line, y)
end

local function drawNote(text, y)
  local line = pooled("note", noteLine)
  line.text:SetText(text)
  return place(line, y)
end

local function drawZone(zone, y, barSlot)
  local heading = pooled("zone", zoneLine)
  local open = isOpen(zone)
  heading.zoneName = zone.name
  heading.open = open
  heading.mark:SetText(open and "-" or "+")
  heading.name:SetText(zone.name:upper())
  heading.count:SetText(zone.count)
  heading.summary:SetText(open and "" or segmentsText(zone.summary))
  local room = page.listWidth - 2 * INSET - FLAG - 4 - heading.count:GetStringWidth() - 6 - 20
  local nameWidth = math.min(heading.name:GetUnboundedStringWidth(), room)
  heading.name:SetWidth(nameWidth)
  local summaryWidth = math.min(heading.summary:GetUnboundedStringWidth(), room - nameWidth)
  heading.summary:SetWidth(math.max(1, summaryWidth))
  heading.summary:SetShown(summaryWidth > 0)
  heading.rule:ClearAllPoints()
  heading.rule:SetPoint("LEFT", heading.count, "RIGHT", 8, 0)
  if summaryWidth <= 0 then
    heading.rule:SetPoint("RIGHT", heading, "RIGHT", -INSET, 0)
  else
    heading.rule:SetPoint("RIGHT", heading.summary, "LEFT", -8, 0)
  end
  y = place(heading, y)
  if not open then return y end
  for _, quest in ipairs(zone.quests) do y = drawQuest(quest, y, barSlot) end
  return y
end

local function drawEmpty(empty, top)
  if not empty then
    view.empty:Hide()
    return
  end
  view.empty:Set(ns.EmptyState.view({ art = "flagged", title = empty.title, text = empty.text },
    not core:setting("camp")))
  view.empty:Place(view, page.width, page.height - top, top)
end

local function createView()
  view = CreateFrame("Frame", nil, page.frame)
  view:SetAllPoints()
  view.toolbar = CreateFrame("Frame", nil, view)
  view.toolbar:SetPoint("TOPLEFT")
  view.toolbar:SetPoint("TOPRIGHT")
  Skin.edge(view.toolbar, "BOTTOM", Skin.LINE)
  view.chips = {}
  view.divider = view.toolbar:CreateTexture(nil, "ARTWORK")
  view.divider:SetColorTexture(MUTED[1], MUTED[2], MUTED[3], DIVIDER_ALPHA)
  view.divider:SetSize(1, CHIP_HEIGHT)

  view.head = CreateFrame("Frame", nil, view)
  Skin.edge(view.head, "BOTTOM", Skin.LINE)
  view.headText = Skin.label(view.head, "text", TEXT)
  view.headText:SetJustifyH("LEFT")
  view.headText:SetWordWrap(true)
  view.whisper = actionButton("", function(self) ns.Actions.whisper(self.fullName) end)
  view.invite = actionButton("", function(self) ns.Actions.invite(self.fullName) end)

  view.list = page:scrollView()
  view.empty = ns.EmptyState.new(view)
  view.pools = { zone = { used = 0 }, quest = { used = 0 }, note = { used = 0 } }
end

local function anyProgress(zones)
  for _, zone in ipairs(zones) do
    for _, quest in ipairs(zone.quests) do
      if quest.progress then return true end
    end
  end
  return false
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
  local data = core:quests(tab)
  if not data then
    view:Hide()
    return
  end
  view:Show()
  tab = data.tab
  local top = drawToolbar(data.tabs)
  top = top + drawHead(data, top)
  view.list:Between(top, 0)
  startPools()
  local y = 0
  if data.note then y = drawNote(data.note, y) end
  local barSlot = anyProgress(data.zones)
  for _, zone in ipairs(data.zones) do y = drawZone(zone, y, barSlot) end
  endPools()
  view.list:Fit(y + 6)
  drawEmpty(data.empty, top)
end
