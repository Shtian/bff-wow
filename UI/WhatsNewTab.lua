local _, ns = ...

local WhatsNewTab = {}
ns.WhatsNewTab = WhatsNewTab

local Skin = ns.Skin

local TEXT = Skin.TEXT
local MUTED = Skin.MUTED
local DIM = Skin.DIM

local INSET = 12
local TOP_GAP = 8
local HEADER_GAP = 12
local MARK_ROOM = 16
local PLATE_PAD_X = 12
local PLATE_PAD_Y = 10
local PLATE_GAP = 8
local HEADLINE_HEIGHT = 158
local HEADLINE_GAP = 14
local SECTION = 26
local RELEASE_GAP = 10
local ENTRY_PAD = 5
local PICTURE = 18
local PICTURE_GAP = 8
local TITLE_INSET = 1
local DETAIL_GAP = 4
local DETAIL_LINES = 2

local core
local view
local redraw
local head, plate, headlinePlate, older
local sections, entries = {}, {}
local expanded = {}

local function createHead()
  head = CreateFrame("Frame", nil, view.content)
  head.title = Skin.label(head, "title", Skin.WARM)
  head.title:SetPoint("TOPLEFT")
  head.line = Skin.label(head, "small", MUTED)
  head.line:SetWordWrap(true)
end

local function light(frame)
  Skin.litWash(frame, Skin.LIT_PLATE_FROM, Skin.LIT_PLATE_TO)
  for _, side in ipairs({ "BOTTOM", "LEFT", "RIGHT" }) do Skin.edge(frame, side, Skin.LIT_PLATE_EDGE) end
  Skin.edge(frame, "TOP", Skin.LIT_PLATE_TOP)
end

local function drawHeadline(headline, y, width)
  if not headlinePlate then
    headlinePlate = ns.Headline.new(view.content, { left = 14, right = 10, hasButton = true })
    light(headlinePlate)
  end
  local height = headlinePlate:Draw(headline, width, HEADLINE_HEIGHT)
  headlinePlate:ClearAllPoints()
  headlinePlate:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET, y)
  headlinePlate:Show()
  return y - height - HEADLINE_GAP
end

local function createPlate()
  plate = CreateFrame("Frame", nil, view.content)
  light(plate)
  plate.title = Skin.label(plate, "heading", TEXT)
  plate.title:SetPoint("TOPLEFT", PLATE_PAD_X, -PLATE_PAD_Y)
  plate.title:SetText("Make sure the whole Crew updates too")
  plate.text = Skin.label(plate, "small", MUTED)
  plate.text:SetPoint("TOPLEFT", plate.title, "BOTTOMLEFT", 0, -4)
  plate.who = Skin.label(plate, "small", MUTED)
  plate.who:SetPoint("TOPLEFT", plate.text, "BOTTOMLEFT", 0, -6)
end

local function section(index)
  if sections[index] then return sections[index] end
  local item = CreateFrame("Frame", nil, view.content)
  item:SetHeight(SECTION)
  item.label = Skin.sectionLabel(item, 0, 0)
  item.dot = Skin.unreadDot(item)
  item.dot:SetPoint("CENTER", item.label.spark, "CENTER")
  item.date = Skin.label(item, "small", MUTED)
  item.date:SetPoint("RIGHT")
  local rule = Skin.rule(item)
  rule:SetPoint("LEFT", item.label, "RIGHT", 8, 0)
  rule:SetPoint("RIGHT", item.date, "LEFT", -8, 0)
  sections[index] = item
  return item
end

local function entry(index)
  if entries[index] then return entries[index] end
  local item = CreateFrame("Button", nil, view.content)
  item.hover = Skin.fill(item, Skin.HOVER, "HIGHLIGHT")
  item.mark = Skin.label(item, "body", Skin.WARM)
  item.picture = Skin.feedPicture(item, PICTURE)
  item.picture:SetPoint("TOPLEFT", INSET, -ENTRY_PAD)
  item.mark:SetPoint("RIGHT", item, "TOPRIGHT", -2, -ENTRY_PAD - PICTURE / 2)
  item.title = Skin.label(item, "text", TEXT)
  item.title:SetSpacing(2)
  item.title:SetPoint("TOPLEFT", item.picture, "TOPRIGHT", PICTURE_GAP, -TITLE_INSET)
  item.detail = Skin.label(item, "small", MUTED)
  item.detail:SetSpacing(2)
  item.detail:SetPoint("TOPLEFT", item.title, "BOTTOMLEFT", 0, -DETAIL_GAP)
  item:SetScript("OnClick", function(self)
    if not self.key then return end
    expanded[self.key] = not expanded[self.key] or nil
    redraw()
  end)
  item:SetScript("OnEnter", function(self)
    if not self.kindName then return end
    GameTooltip:SetOwner(self.picture, "ANCHOR_LEFT")
    GameTooltip:SetText(self.kindName)
    GameTooltip:Show()
  end)
  item:SetScript("OnLeave", function() GameTooltip:Hide() end)
  entries[index] = item
  return item
end

local function classHex(classFilename)
  local color = classFilename and RAID_CLASS_COLORS[classFilename]
  if color then return Skin.hex({ color.r, color.g, color.b }) end
  return Skin.hex(TEXT)
end

local function drawPlate(notice, y, width)
  if not plate then createPlate() end
  plate:ClearAllPoints()
  plate:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET, y)
  plate:SetWidth(width)
  local inner = width - 2 * PLATE_PAD_X
  plate.title:SetWidth(inner)
  plate.text:SetWidth(inner)
  plate.text:SetText(notice.text)
  local who = notice.who
  if #notice.behind > 0 then
    local names = {}
    for i, member in ipairs(notice.behind) do
      names[i] = ("%s%s|r (%s)"):format(classHex(member.classFilename), member.name, member.version)
    end
    who = "Still on an older BFF: " .. table.concat(names, ", ")
  end
  plate.who:SetWidth(inner)
  plate.who:SetText(who or "")
  plate.who:SetShown(who ~= nil)
  local height = PLATE_PAD_Y + plate.title:GetStringHeight() + 4 + plate.text:GetStringHeight()
    + (who and 6 + plate.who:GetStringHeight() or 0) + PLATE_PAD_Y
  plate:SetHeight(height)
  plate:Show()
  return y - height - PLATE_GAP
end

local function drawEntry(item, change, key, new, y, width)
  item.kindName = change.kindName
  item.picture:SetPicture(Skin.CHANGE_PICTURES[change.kind] or Skin.CHANGE_PICTURES.patch,
    Skin.CHANGE_EDGES[change.kind] or Skin.CHANGE_EDGES.patch)
  item:ClearAllPoints()
  item:SetPoint("TOPLEFT", view.content, "TOPLEFT", 0, y)
  item:SetPoint("RIGHT", view.content, "RIGHT", -INSET, 0)
  local open = expanded[key] == true
  local showDetail = change.detail ~= nil and (new or open)
  local expandable = change.detail ~= nil and not new
  item.detail:SetShown(showDetail)
  if showDetail then
    item.detail:SetWidth(width)
    item.detail:SetText(change.detail)
    item.detail:SetMaxLines(0)
    if new then
      local fullHeight = item.detail:GetStringHeight()
      item.detail:SetMaxLines(DETAIL_LINES)
      expandable = fullHeight > item.detail:GetStringHeight()
      if open then item.detail:SetMaxLines(0) end
    end
  end
  item.key = expandable and key or nil
  item.hover:SetShown(expandable)
  item.mark:SetShown(expandable)
  item.mark:SetText(open and "-" or "+")
  item.title:SetWidth(width - (expandable and MARK_ROOM or 0))
  item.title:SetText(change.title)
  Skin.color(item.title, (new or open) and TEXT or MUTED)
  local textHeight = item.title:GetStringHeight()
  if showDetail then textHeight = textHeight + DETAIL_GAP + item.detail:GetStringHeight() end
  local height = 2 * ENTRY_PAD + math.max(PICTURE, textHeight + TITLE_INSET)
  item:SetHeight(height)
  item:Show()
  return y - height
end

function WhatsNewTab.draw(page)
  core, view, redraw = page.core, page:scrollView(), page.redraw
  core:openWhatsNew()
  local width = page.listWidth
  local data = core:whatsNew()
  if not head then createHead() end
  if not older then older = Skin.label(view.content, "small", DIM) end
  head:SetShown(data ~= nil)
  local inner = width - 2 * INSET
  local y = -INSET

  if headlinePlate then headlinePlate:Hide() end
  if data and data.headline then y = drawHeadline(data.headline, y, inner) end

  head:ClearAllPoints()
  head:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET, y)
  if data then
    head.title:SetText(data.title)
    head.line:SetText(data.line)
    head.line:ClearAllPoints()
    local height = head.title:GetStringHeight()
    local room = inner - head.title:GetStringWidth() - HEADER_GAP
    if head.line:GetUnboundedStringWidth() <= room then
      head.line:SetWidth(room)
      head.line:SetJustifyH("RIGHT")
      head.line:SetPoint("RIGHT")
    else
      head.line:SetWidth(inner)
      head.line:SetJustifyH("LEFT")
      head.line:SetPoint("TOPLEFT", head.title, "BOTTOMLEFT", 0, -4)
      height = height + 4 + head.line:GetStringHeight()
    end
    head:SetSize(inner, height)
    y = y - height - TOP_GAP
  end

  if plate then plate:Hide() end
  if data and data.updateNotice then y = drawPlate(data.updateNotice, y, inner) end

  local sectionCount, entryCount = 0, 0
  for _, release in ipairs(data and data.releases or {}) do
    sectionCount = sectionCount + 1
    if sectionCount > 1 then y = y - RELEASE_GAP end
    local label = section(sectionCount)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET, y)
    label:SetPoint("RIGHT", view.content, "RIGHT", -INSET, 0)
    label.dot:SetShown(release.new)
    label.label.spark:SetShown(not release.new)
    label.label:SetText(release.version)
    Skin.color(label.label, release.new and Skin.WARM or MUTED)
    label.date:SetText(release.date)
    label:Show()
    y = y - SECTION
    for i, change in ipairs(release.entries) do
      entryCount = entryCount + 1
      y = drawEntry(entry(entryCount), change, release.version .. ":" .. i, release.new, y,
        inner - PICTURE - PICTURE_GAP)
    end
  end
  for i = sectionCount + 1, #sections do sections[i]:Hide() end
  for i = entryCount + 1, #entries do entries[i]:Hide() end

  older:SetShown(data ~= nil and data.older ~= nil)
  if data and data.older then
    older:ClearAllPoints()
    older:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET, y - TOP_GAP)
    older:SetWidth(inner)
    older:SetText(data.older)
    y = y - TOP_GAP - older:GetStringHeight()
  end
  view:Fit(-y + INSET)
end

function WhatsNewTab.leave()
  core:leaveWhatsNew()
  expanded = {}
end
