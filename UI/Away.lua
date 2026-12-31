local _, ns = ...

local Away = {}
ns.Away = Away

local Skin = ns.Skin
local WIDTH = 482
local INSET = 14
local SECTION_TOP = 12
local NOTICED_TITLE = 16
local CHANGE_TOP = 2
local SUBTEXT_TOP = 4
local SUBTEXT_GAP = 1
local SMALL_BUTTON = 20
local MORE_ROW_TOP = 8
local BAND_BOTTOM = 12
local CARD_INSET = 12
local CARD_GAP = 10
local CARD_SPAN = WIDTH - 2 * CARD_INSET
local CARD_WIDTH = (CARD_SPAN - CARD_GAP) / 2
local ART_HEIGHT = 104
local HERO_HEIGHT = 164
local HERO_TEXT_WIDTH = 232
local REACT = 28
local REPLY_SPACE = REACT + 8
local STORY_ROW = 40
local BOOK = {
  "..ppppp...ppppp..",
  ".pppppppsppppppp.",
  ".piiiippspiigipp.",
  ".pppppppsppggppp.",
  ".piiipppspiigiip.",
  ".pppppppsppppppp.",
  ".wwwwwwwswwwwwww.",
  ".bbbbbbbbbbbbbbb.",
}
local BOOK_COLORS = {
  w = { 0.84, 0.72, 0.5 }, p = { 1, 0.95, 0.82 }, i = { 0.66, 0.5, 0.33 }, g = { 0.94, 0.55, 0.11 },
  s = { 0.72, 0.55, 0.36 }, b = { 0.5, 0.31, 0.18 },
}
local BOOK_UNIT = 1.4
local frame
local updateLines = {}
local rows, cards = {}, {}
local drawPage

local function react(button)
  if button.done then return end
  local ok, reason = ns.core:react(button.action.key)
  if not ok and reason ~= "reacted" then return end
  button.action.reacted = true
  button:SetReaction(button.reaction, true)
  if button.scene then button.scene:Respond(button.reaction) end
  if ok and button.reaction == "cheer" then
    local id = button.action.key.memberId
    if frame.camp:IsShown() then frame.camp:Hop(id) end
    ns.Panel.cheered(id)
  end
end

local function drawReply(button, action, scene)
  button:SetShown(action ~= nil)
  button.scene, button.action = scene, action
  if not action then return 0 end
  local kind = ns.Reactions.forKind(action.key.kind)
  button:SetReaction(kind, action.reacted)
  return REPLY_SPACE
end

local function newHero()
  local hero = ns.AwayScene.new(frame)
  hero:SetSize(WIDTH - 2, HERO_HEIGHT)
  hero:SetPoint("TOPLEFT", 1, -Skin.HEADER_HEIGHT)
  hero.wash = Skin.fill(hero, { 1, 1, 1 }, "BORDER")
  hero.wash:ClearAllPoints()
  hero.wash:SetPoint("TOPLEFT")
  hero.wash:SetSize(314, HERO_HEIGHT)
  Skin.gradient(hero.wash, "HORIZONTAL", Skin.WINDOW, Skin.alpha(Skin.WINDOW, 0))
  hero.release = Skin.label(hero, "section", Skin.GOLD)
  hero.release:SetPoint("TOPLEFT", 18, 0)
  hero.notes = Skin.label(hero, "body", Skin.WARM)
  hero.notes:SetPoint("TOPLEFT", hero.release, "BOTTOMLEFT", 0, -8)
  hero.notes:SetWidth(198)
  hero.notes:SetWordWrap(true)
  hero.icon = Skin.feedPicture(hero, 22, 1.5)
  hero.label = Skin.label(hero, "section", Skin.GOLD)
  hero.label:SetPoint("LEFT", hero.icon, "RIGHT", 7, 0)
  hero.title = Skin.label(hero, "story", Skin.WARM)
  hero.title:SetPoint("TOPLEFT", hero.icon, "BOTTOMLEFT", 0, -6)
  hero.title:SetWidth(HERO_TEXT_WIDTH)
  hero.title:SetWordWrap(true)
  hero.title:SetMaxLines(3)
  hero.detail = Skin.label(hero, "body")
  hero.detail:SetPoint("TOPLEFT", hero.title, "BOTTOMLEFT", 0, -6)
  hero.detail:SetWidth(HERO_TEXT_WIDTH)
  hero.detail:SetWordWrap(true)
  hero.reply = Skin.reactionButton(hero, REACT, react)
  hero.reply:SetPoint("LEFT", hero.label, "RIGHT", 8, 0)
  return hero
end

local function openPage(key)
  frame:Hide()
  ns.Panel.show(key)
end

local function smallButton(text, key)
  local button = Skin.button(frame, text, function() openPage(key or frame.headline.page) end)
  button.label:SetFontObject(Skin.fonts.small)
  button:SetHeight(SMALL_BUTTON)
  return button
end

local function createStoryRow()
  local row = CreateFrame("Button", nil, frame)
  row:SetHeight(STORY_ROW)
  row:SetPoint("BOTTOMLEFT", INSET, 50)
  row:SetPoint("BOTTOMRIGHT", -INSET, 50)
  Skin.fill(row, Skin.HOVER, "HIGHLIGHT")
  Skin.edge(row, "TOP", Skin.LINE)
  Skin.pixelArt(row, BOOK, BOOK_COLORS, BOOK_UNIT):SetPoint("LEFT")
  row.text = Skin.label(row, "body")
  row.text:SetPoint("LEFT", 32, 0)
  local action = Skin.label(row, "text", Skin.WARM)
  action:SetPoint("RIGHT", -4, 0)
  action:SetText("Read it")
  row:SetScript("OnClick", function() openPage(row.page) end)
  return row
end

local function create()
  frame = Skin.window("BFFAway", WIDTH, "While you were away")
  frame:SetPoint("CENTER", 0, 48)
  frame.camp = ns.CampScene.new(frame, { gains = true })
  frame.camp:SetPoint("TOPLEFT", 1, -Skin.HEADER_HEIGHT)
  frame.camp:SetPoint("TOPRIGHT", -1, -Skin.HEADER_HEIGHT)
  Skin.edge(frame.camp, "BOTTOM", Skin.LINE, "OVERLAY")
  frame.hero = newHero()
  frame.updateBand = Skin.fill(frame, Skin.RAISED, "BACKGROUND", 2)
  frame.updateBand.edge = frame:CreateTexture(nil, "BORDER")
  frame.updateBand.edge:SetColorTexture(unpack(Skin.LINE))
  frame.updateBand.edge:SetHeight(1)
  frame.updateBand.edge:SetPoint("TOPLEFT", frame.updateBand, "BOTTOMLEFT")
  frame.updateBand.edge:SetPoint("TOPRIGHT", frame.updateBand, "BOTTOMRIGHT")
  frame.update = Skin.label(frame, "label", Skin.DIM)
  frame.more = Skin.label(frame, "small", Skin.MUTED)
  frame.whatsNew = smallButton("What's new", "whatsnew")
  frame.whatsNew:SetWidth(frame.whatsNew.label:GetStringWidth() + 16)
  frame.openHeadline = smallButton("")
  frame.openHeadline:SetPoint("RIGHT", frame.whatsNew, "LEFT", -8, 0)
  frame.headlineHero = ns.Headline.new(frame, { left = 18, right = 16 })
  frame.headlineHero:SetPoint("TOPLEFT", 1, -Skin.HEADER_HEIGHT)
  frame.story = createStoryRow()

  frame.open = Skin.button(frame, "Open Feed", function() openPage(frame.opens) end, true)
  frame.open:SetPoint("BOTTOMRIGHT", -INSET, INSET)
  frame.changes = Skin.button(frame, "What's new", function() openPage("whatsnew") end)
  frame.changes:SetPoint("RIGHT", frame.open, "LEFT", -8, 0)
  frame.dismiss = Skin.button(frame, "Dismiss", function() frame:Hide() end)
  frame.count = Skin.label(frame, "small", Skin.MUTED)
  frame.count:SetPoint("LEFT", frame, "BOTTOMLEFT", INSET, INSET + 12)
  frame.back = Skin.button(frame, "Previous", function() drawPage(frame.first - frame.stories.pageSize) end)
  frame.back:SetSize(64, 22)
  frame.back:SetPoint("LEFT", frame.count, "RIGHT", 10, 0)
  frame.next = Skin.button(frame, "Next", function() drawPage(frame.first + frame.stories.pageSize) end)
  frame.next:SetSize(48, 22)
  frame.next:SetPoint("LEFT", frame.back, "RIGHT", 6, 0)
end

local function drawRelease(hero, update)
  hero.release:SetText(update.title)
  hero.notes:SetText(table.concat(update.lines, "\n\n"))
  local height = hero.release:GetStringHeight() + 8 + hero.notes:GetStringHeight()
  if height > HERO_HEIGHT - 48 or hero.release:GetStringWidth() > hero.notes:GetWidth() then return false end
  hero.release:ClearAllPoints()
  hero.release:SetPoint("TOPLEFT", 18, -(HERO_HEIGHT - height) / 2)
  return true
end

local function drawHeadline(update)
  frame.hero:Hide()
  frame.camp:Draw(nil)
  frame.headlineHero:Draw(update.headline, WIDTH - 2, HERO_HEIGHT, update.lines[2])
  return HERO_HEIGHT, true
end

local function drawHero(summary)
  local stories, hero = summary.stories, frame.hero
  local lead = stories.lead
  local release = stories.updateScene
  local name = release and release.scene or lead and lead.scene or stories.backdrop
  if name then
    frame.camp:Draw(nil)
    hero:Draw(name, release or lead or stories.rows[1])
    local fits = release and drawRelease(hero, summary.update) or false
    hero.release:SetShown(fits)
    hero.notes:SetShown(fits)
    hero.wash:SetShown(fits or lead ~= nil)
    hero.icon:SetShown(lead ~= nil)
    hero.title:SetText(lead and lead.title or "")
    hero.detail:SetText(lead and lead.detail or "")
    hero.label:SetText(lead and lead.label or "")
    drawReply(hero.reply, lead and lead.action, hero)
    if lead then
      hero.icon:SetKind(lead.kind)
      local height = 28 + hero.title:GetStringHeight() + (lead.detail and 6 + hero.detail:GetStringHeight() or 0)
      hero.icon:ClearAllPoints()
      hero.icon:SetPoint("TOPLEFT", 18, -(HERO_HEIGHT - height) / 2)
    end
    return HERO_HEIGHT, fits
  end
  hero:Hide()
  local height = 0
  local camp = summary.camp
  if camp then
    local _, measured = frame.camp:Measure(WIDTH - 2, ns.CampScene.BAND_ROWS)
    frame.camp:SetHeight(measured)
    height = measured
  end
  frame.camp:Draw(camp)
  return height
end

local function card(index)
  if cards[index] then return cards[index] end
  local tile = CreateFrame("Frame", nil, frame)
  Skin.fill(tile, Skin.RAISED)
  Skin.border(tile, Skin.BORDER)
  tile.scene = ns.AwayScene.new(tile)
  tile.scene:SetSize(CARD_WIDTH - 2, ART_HEIGHT)
  tile.scene:SetPoint("TOPLEFT", 1, -1)
  tile.reply = Skin.reactionButton(tile, REACT, react)
  tile.text = Skin.label(tile, "body")
  tile.text:SetWordWrap(true)
  cards[index] = tile
  return tile
end

local function drawCards(items, y)
  Skin.hideFrom(cards, #items + 1)
  if #items == 0 then return y end
  local wide = #items == 1
  local width = wide and CARD_SPAN or CARD_WIDTH
  local height = wide and ART_HEIGHT + 2 or 150
  for i, item in ipairs(items) do
    local tile = card(i)
    tile:ClearAllPoints()
    tile:SetWidth(width)
    local x = CARD_INSET + (i - 1) * (CARD_WIDTH + CARD_GAP)
    tile:SetPoint("TOPLEFT", x, y - 10)
    tile.scene:Draw(item.scene, item)
    local used = drawReply(tile.reply, item.action, tile.scene)
    tile.text:ClearAllPoints()
    tile.reply:ClearAllPoints()
    if wide then
      tile.text:SetPoint("LEFT", CARD_WIDTH + 12, 0)
      tile.text:SetWidth(width - CARD_WIDTH - 20 - used)
      tile.reply:SetPoint("RIGHT", -7, 0)
    else
      tile.text:SetPoint("TOPLEFT", 8, -ART_HEIGHT - 8)
      tile.text:SetWidth(width - 16 - used)
      tile.reply:SetPoint("TOPRIGHT", -7, -ART_HEIGHT - 9)
    end
    local text = item.text
    if item.name then
      local color = { Skin.classColor(item.figure and item.figure.classFilename) }
      text = Skin.hex(color) .. item.name .. "|r\n" .. Skin.hex(Skin.MUTED) .. item.detail .. "|r"
    end
    tile.text:SetText(text)
    height = math.max(height, (wide and 0 or ART_HEIGHT) + 16 + tile.text:GetStringHeight())
    tile:Show()
  end
  for i = 1, #items do cards[i]:SetHeight(height) end
  return y - height - 20
end

local function row(index)
  if rows[index] then return rows[index] end
  local line = CreateFrame("Frame", nil, frame)
  line:SetWidth(WIDTH - 2 * INSET)
  Skin.edge(line, "TOP", Skin.LINE)
  line.icon = Skin.feedPicture(line, 24, 1.5)
  line.icon:SetPoint("LEFT")
  line.text = Skin.label(line, "body")
  line.text:SetPoint("LEFT", 32, 0)
  line.text:SetWordWrap(true)
  line.reply = Skin.reactionButton(line, REACT, react)
  line.reply:SetPoint("RIGHT")
  rows[index] = line
  return line
end

local function rowText(label, item)
  local used = item.action and REPLY_SPACE or 0
  label:SetWidth(WIDTH - 2 * INSET - 32 - used)
  label:SetText(item.text)
  return math.max(40, label:GetStringHeight() + 12)
end

local function tallestPage(stories)
  local label = row(1).text
  local tallest, height = 0, 0
  for i, item in ipairs(stories.rows) do
    if (i - 1) % stories.pageSize == 0 then height = 0 end
    height = height + rowText(label, item)
    tallest = math.max(tallest, height)
  end
  return tallest
end

function drawPage(first)
  local stories = frame.stories
  local list, y = stories.rows, frame.top
  frame.first = first
  local last = math.min(#list, first + stories.pageSize - 1)
  for i = first, last do
    local item, line = list[i], row(i - first + 1)
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", INSET, y)
    drawReply(line.reply, item.action, stories.backdrop and frame.hero or nil)
    local height = rowText(line.text, item)
    if item.reaction then line.icon:SetGlyph(item.reaction) else line.icon:SetKind(item.kind, item.icon, nil, item.glyph) end
    line:SetHeight(height)
    line:Show()
    y = y - height
  end
  Skin.hideFrom(rows, last - first + 2)
  frame.count:SetText(stories.more or (stories.total > 1 and stories.total .. " updates" or ""))
  frame.back:SetShown(stories.paged == true)
  frame.next:SetShown(stories.paged == true)
  frame.back:SetEnabled(first > 1)
  frame.next:SetEnabled(last < #list)
  return frame.top - y
end

local function sizeWindow(rowsHeight)
  local height = rowsHeight - frame.top + 52 + (frame.story:IsShown() and STORY_ROW or 0)
  frame:SetHeight(height)
  frame:SetScale(math.min(1, (UIParent:GetHeight() - 24) / height, (UIParent:GetWidth() - 24) / WIDTH))
end

local function updateLine(index)
  local item = updateLines[index]
  if item then return item end
  item = Skin.label(frame, "text", Skin.TEXT)
  item:SetWordWrap(true)
  updateLines[index] = item
  return item
end

local function drawBand(top, bottom)
  local band = frame.updateBand
  band:SetShown(top ~= nil)
  band.edge:SetShown(top ~= nil)
  if not top then return end
  band:ClearAllPoints()
  band:SetPoint("TOPLEFT", 1, top)
  band:SetPoint("TOPRIGHT", -1, top)
  band:SetHeight(top - bottom)
end

local function drawChanges(changes, y)
  for i = #changes + 1, #updateLines do updateLines[i]:Hide() end
  for i, text in ipairs(changes) do
    if i == 2 then y = y - SUBTEXT_TOP end
    local item = updateLine(i)
    item:SetFontObject(Skin.fonts[i == 1 and "text" or "small"])
    item:SetWidth(frame:GetWidth() - 2 * INSET)
    item:SetText(text)
    item:ClearAllPoints()
    item:SetPoint("TOPLEFT", INSET, y)
    item:Show()
    y = y - item:GetStringHeight() - SUBTEXT_GAP
  end
  return y
end

local function drawMore(more, y, withButton)
  frame.more:SetShown(more ~= nil)
  frame.more:SetText(more and "and " .. more or "")
  frame.more:ClearAllPoints()
  frame.whatsNew:ClearAllPoints()
  if not withButton then
    if not more then return y end
    frame.more:SetPoint("TOPLEFT", INSET, y - SUBTEXT_TOP)
    return y - SUBTEXT_TOP - frame.more:GetStringHeight() - SUBTEXT_GAP
  end
  y = y - MORE_ROW_TOP
  frame.whatsNew:SetPoint("TOPRIGHT", -INSET, y)
  frame.more:SetPoint("LEFT", frame, "TOPLEFT", INSET, y - SMALL_BUTTON / 2)
  return y - SMALL_BUTTON
end

local function drawUpdate(update, y, updateOnly)
  local banded = update ~= nil and not updateOnly
  frame.update:SetShown(update ~= nil)
  frame.whatsNew:SetShown(banded)
  frame.openHeadline:SetShown(banded and frame.headline ~= nil)
  if frame.headline then
    frame.openHeadline:SetText(frame.headline.button)
    frame.openHeadline:SetWidth(frame.openHeadline.label:GetStringWidth() + 16)
  end
  if not update then
    drawChanges({}, y)
    drawMore(nil, y, false)
    drawBand(nil)
    return y
  end

  local top = y
  y = y - SECTION_TOP
  Skin.color(frame.update, banded and Skin.MUTED or Skin.DIM)
  frame.update:SetText(update.title)
  frame.update:ClearAllPoints()
  frame.update:SetPoint("TOPLEFT", INSET, y)
  y = drawChanges(update.lines, y - NOTICED_TITLE - CHANGE_TOP)
  y = drawMore(update.more, y, banded)
  if not banded then
    drawBand(nil)
    return y
  end
  y = y - BAND_BOTTOM
  drawBand(top, y)
  return y
end

function Away.campReaction(reaction)
  if not frame or not frame:IsShown() then return end
  if frame.camp:IsShown() then frame.camp:React(reaction) end
  local hero = frame.hero
  if hero:IsShown() and hero.sheet.flower and hero.item.action
    and reaction.grave == ns.Reactions.id(hero.item.action.key) then
    hero:Respond("respects")
  end
end

function Away.petCue(kind)
  if frame and frame:IsShown() and frame.camp:IsShown() then frame.camp:PetCue(kind) end
end

local function drawButtons(updateOnly, headlineOnly)
  frame.opens = headlineOnly and frame.headline.page or updateOnly and "whatsnew" or "feed"
  frame.open:SetText(headlineOnly and frame.headline.button or updateOnly and "What's new" or "Open Feed")
  frame.changes:SetShown(headlineOnly)
  frame.dismiss:ClearAllPoints()
  frame.dismiss:SetPoint("RIGHT", headlineOnly and frame.changes or frame.open, "LEFT", -8, 0)
end

local function drawStoryRow(story)
  frame.story:SetShown(story ~= nil)
  if not story then return end
  frame.story.page = story.page
  frame.story.text:SetText(story.text)
end

function Away.show(summary)
  if not frame then create() end
  frame:SetScale(1)
  frame.stories = summary.stories
  frame.headerRight:SetText(summary.date)
  local update = summary.update
  frame.headline = update and update.headline
  local updateOnly = update ~= nil and summary.stories.total == 0
  local headlineOnly = updateOnly and frame.headline ~= nil
  frame.headlineHero:SetShown(headlineOnly)
  local height, illustratedUpdate
  if headlineOnly then height, illustratedUpdate = drawHeadline(update) else height, illustratedUpdate = drawHero(summary) end
  if illustratedUpdate then update = nil end
  local y = drawUpdate(update, -Skin.HEADER_HEIGHT - height, updateOnly)
  drawButtons(updateOnly, headlineOnly)
  drawStoryRow(summary.story)
  frame.top = drawCards(summary.stories.cards, y)
  local pageHeight = frame.stories.paged and tallestPage(frame.stories)
  local firstHeight = drawPage(1)
  if illustratedUpdate then frame.count:SetText(summary.update.more or "") end
  sizeWindow(pageHeight or firstHeight)
  frame:Show()
end
