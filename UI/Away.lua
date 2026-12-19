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
local CARD_WIDTH = 224
local HERO_HEIGHT = 164
local frame
local updateLines = {}
local rows, cards = {}, {}
local drawPage

local REPLY = {
  cheer = { "Cheer", "Cheered" },
  welcome = { "Welcome", "Welcomed" },
  respects = { "Pay Respects", "Respects paid" },
}

local function caption(button)
  button.label:SetText(REPLY[button.reaction][button.done and 2 or 1])
  Skin.color(button.label, button.done and Skin.MUTED or Skin.GOLD)
end

local function react(button)
  if button.done then return end
  local ok, reason = ns.core:react(button.action.key)
  if not ok and reason ~= "reacted" then return end
  button.action.reacted = true
  button:SetReaction(button.reaction, true)
  caption(button)
  if button.scene then button.scene:Respond(button.reaction) end
  if ok and button.reaction == "cheer" then
    local id = button.action.key.memberId
    if frame.camp:IsShown() then frame.camp:Hop(id) end
    ns.Panel.cheered(id)
  end
end

local function reply(parent)
  local button = Skin.reactionButton(parent, 26, react)
  Skin.fill(button, Skin.LIT_PLATE_FROM)
  Skin.border(button, Skin.LIT_PLATE_EDGE)
  button.glyph:ClearAllPoints()
  button.glyph:SetPoint("LEFT", 4, 0)
  button.label = Skin.label(button, "text")
  button.label:SetPoint("LEFT", 34, 0)
  return button
end

local function drawReply(button, action, scene)
  button:SetShown(action ~= nil)
  button.scene, button.action = scene, action
  if not action then return 0 end
  local kind = ns.Reactions.forKind(action.key.kind)
  button:SetReaction(kind, action.reacted)
  caption(button)
  button:SetWidth(kind == "cheer" and 84 or 114)
  return button:GetWidth() + 8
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
  hero.icon = Skin.feedPicture(hero, 22, 1.5)
  hero.label = Skin.label(hero, "section", Skin.GOLD)
  hero.label:SetPoint("LEFT", hero.icon, "RIGHT", 7, 0)
  hero.title = Skin.label(hero, "story", Skin.WARM)
  hero.title:SetPoint("TOPLEFT", hero.icon, "BOTTOMLEFT", 0, -6)
  hero.title:SetWidth(232)
  hero.title:SetWordWrap(true)
  hero.title:SetMaxLines(3)
  hero.detail = Skin.label(hero, "body")
  hero.detail:SetPoint("TOPLEFT", hero.title, "BOTTOMLEFT", 0, -6)
  hero.reply = reply(hero)
  hero.reply:SetPoint("TOPLEFT", hero.title, "BOTTOMLEFT", 0, -12)
  return hero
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
  frame.whatsNew = Skin.button(frame, "What's new", function()
    frame:Hide()
    ns.Panel.show("whatsnew")
  end)
  frame.whatsNew.label:SetFontObject(Skin.fonts.small)
  frame.whatsNew:SetSize(frame.whatsNew.label:GetStringWidth() + 16, SMALL_BUTTON)

  frame.open = Skin.button(frame, "Open Feed", function()
    frame:Hide()
    ns.Panel.show(frame.opens)
  end, true)
  frame.open:SetPoint("BOTTOMRIGHT", -INSET, INSET)
  local dismiss = Skin.button(frame, "Dismiss", function() frame:Hide() end)
  dismiss:SetPoint("RIGHT", frame.open, "LEFT", -8, 0)
  frame.count = Skin.label(frame, "small", Skin.MUTED)
  frame.count:SetPoint("LEFT", frame, "BOTTOMLEFT", INSET, INSET + 12)
  frame.back = Skin.button(frame, "Previous", function() drawPage(frame.first - frame.stories.pageSize) end)
  frame.back:SetSize(64, 22)
  frame.back:SetPoint("LEFT", frame.count, "RIGHT", 10, 0)
  frame.next = Skin.button(frame, "Next", function() drawPage(frame.first + frame.stories.pageSize) end)
  frame.next:SetSize(48, 22)
  frame.next:SetPoint("LEFT", frame.back, "RIGHT", 6, 0)
end

local function drawHero(summary)
  local stories, hero = summary.stories, frame.hero
  local lead = stories.lead
  local name = lead and lead.scene or stories.backdrop
  if name then
    frame.camp:Draw(nil)
    hero:Draw(name, lead or stories.rows[1])
    hero.wash:SetShown(lead ~= nil)
    hero.icon:SetShown(lead ~= nil)
    hero.title:SetText(lead and lead.title or "")
    hero.detail:SetText(lead and lead.detail or "")
    hero.label:SetText(lead and lead.label or "")
    drawReply(hero.reply, lead and lead.action, hero)
    if lead then
      hero.icon:SetKind(lead.kind)
      local height = 28 + hero.title:GetStringHeight() + (lead.action and 38 or 24)
      hero.icon:ClearAllPoints()
      hero.icon:SetPoint("TOPLEFT", 18, -(HERO_HEIGHT - height) / 2)
    end
    return HERO_HEIGHT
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
  tile:SetWidth(CARD_WIDTH)
  Skin.fill(tile, Skin.RAISED)
  Skin.border(tile, Skin.BORDER)
  tile.scene = ns.AwayScene.new(tile)
  tile.scene:SetSize(CARD_WIDTH - 2, 104)
  tile.scene:SetPoint("TOPLEFT", 1, -1)
  tile.reply = reply(tile)
  tile.reply:SetPoint("TOPRIGHT", -7, -114)
  tile.text = Skin.label(tile, "body")
  tile.text:SetPoint("TOPLEFT", 8, -112)
  tile.text:SetWordWrap(true)
  cards[index] = tile
  return tile
end

local function drawCards(items, y)
  Skin.hideFrom(cards, #items + 1)
  if #items == 0 then return y end
  local height = 150
  for i, item in ipairs(items) do
    local tile = card(i)
    tile:ClearAllPoints()
    local x = #items == 1 and (WIDTH - CARD_WIDTH) / 2 or 12 + (i - 1) * 234
    tile:SetPoint("TOPLEFT", x, y - 10)
    tile.scene:Draw(item.scene, item)
    local used = drawReply(tile.reply, item.action, tile.scene)
    tile.text:SetWidth(CARD_WIDTH - 16 - used)
    local text = item.text
    if item.name then
      local color = { Skin.classColor(item.figure and item.figure.classFilename) }
      text = Skin.hex(color) .. item.name .. "|r\n" .. Skin.hex(Skin.MUTED) .. item.detail .. "|r"
    end
    tile.text:SetText(text)
    height = math.max(height, 120 + tile.text:GetStringHeight())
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
  line.reply = reply(line)
  line.reply:SetPoint("RIGHT")
  rows[index] = line
  return line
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
    local used = drawReply(line.reply, item.action, stories.backdrop and frame.hero or nil)
    line.text:SetWidth(WIDTH - 2 * INSET - 32 - used)
    line.text:SetText(item.text)
    if item.reaction then line.icon:SetGlyph(item.reaction) else line.icon:SetKind(item.kind, item.icon) end
    local height = math.max(40, line.text:GetStringHeight() + 12)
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
  local height = -y + 52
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
  frame.more:SetText(more or "")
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
  if hero:IsShown() and hero.name == "rain" and hero.item.action
    and reaction.grave == ns.Reactions.id(hero.item.action.key) then
    hero:Respond("respects")
  end
end

function Away.petCue(kind)
  if frame and frame:IsShown() and frame.camp:IsShown() then frame.camp:PetCue(kind) end
end

function Away.show(summary)
  if not frame then create() end
  frame:SetScale(1)
  frame.stories = summary.stories
  frame.headerRight:SetText(summary.date)
  local updateOnly = summary.update and summary.stories.total == 0
  local y = drawUpdate(summary.update, -Skin.HEADER_HEIGHT - drawHero(summary), updateOnly)
  frame.opens = updateOnly and "whatsnew" or "feed"
  frame.open:SetText(updateOnly and "What's new" or "Open Feed")
  frame.top = drawCards(summary.stories.cards, y)
  drawPage(1)
  frame:Show()
end
