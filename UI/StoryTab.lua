local _, ns = ...

local StoryTab = {}
ns.StoryTab = StoryTab

local Skin = ns.Skin

local TEXT, MUTED, WARM, GOLD = Skin.TEXT, Skin.MUTED, Skin.WARM, Skin.GOLD
local INSET = 12
local PITCH_X = 16
local PITCH_WIDTH = 350
local PITCH_MARGIN = 8
local GLOBE_RIGHT = 8
local BESIDE_GLOBE = 34
local PITCH_NEEDS, NAMES_NEED = 288, 230
local NAMES_ROOM = 240
local GLOBE_UNIT = 2
local SMALLEST_UNIT = 0.3
local ICON_UNIT = 1.6
local ICON_ROOM = 32
local NARROW = 280
local LOW = 270
local LINE_SPACING = 2
local FOOT_PADDING = 10
local TURN_ON_WIDTH, TURN_ON_HEIGHT = 92, 20

local ONE_MOMENT = "One moment."
local PRESS = "Press Ctrl+C, then paste it into your browser."
local COPIED = "Copied. Now paste it into your browser."
local TOO_BIG = "Your story has grown too big for a link."
local WARNING = "Keep this link to yourself. Your Crew code is in it."
local FIRE = "Opening it lights your Crew's fire on the site's world map, without names."
local DIARY_OFF = "Keep a Diary is off, so new days aren't written down. The story has what came before."
local ON_THE_SITE = ("On %sbffcamp.com|r you can"):format(Skin.hex(GOLD))

local PERKS = {
  {
    rows = { "....r.....", "...rr..r..", "..rror.r..", "..roorrr..", "..roooor..", ".rooyoorr.", ".royyyoor.", ".rooyyoor.", "..rooorr..", ".bbbbbbbb." },
    colors = { r = { 0.79, 0.28, 0.11 }, o = { 0.94, 0.63, 0.11 }, y = { 1, 0.91, 0.63 }, b = { 0.42, 0.26, 0.16 } },
    name = "Light your Crew's fire",
    long = "It burns among other Crews' on the globe. Visit theirs, and leave a log to say hello.",
    short = "Visit other Crews' too, and leave a log.",
    alone = "It takes two. Invite a friend, and yours burns on the globe too.",
  },
  {
    rows = { "gg.......", "gggg.....", "gggggg...", "gggggggg.", "ggggggggg", "gggggggg.", "gggggg...", "gggg.....", "gg......." },
    colors = { g = GOLD },
    name = "Play the story",
    long = "Watch it unfold on a map, day by day.",
    short = "Day by day, on a map.",
  },
  {
    rows = { ".........ww", ".......wwwl", "......wwwl.", ".....wwwl..", "....wwwl...", "....wwl....", "...www.....", "..b........", ".b.........", "iiiiiiii..." },
    colors = { w = { 1, 0.95, 0.82 }, l = { 0.72, 0.62, 0.48 }, b = { 0.6, 0.42, 0.26 }, i = { 0.45, 0.6, 0.86 } },
    name = "Add memories",
    long = "Log in to write about the best evenings together.",
    short = "Log in to write them down.",
  },
  {
    rows = { ".ddddddddddd.", "dllllgggllld.", "dbbbbgggbbbd.", "ggggggkggggg.", "dllllgkgllld.", "dbbbbgggbbbd.", "dbbbbbbbbbbd.", "dddddddddddd." },
    colors = { d = { 0.3, 0.17, 0.1 }, l = { 0.62, 0.37, 0.2 }, b = { 0.48, 0.27, 0.15 }, g = { 0.88, 0.65, 0.24 }, k = { 0.13, 0.08, 0.06 } },
    name = "Keep a backup",
    long = "Log in to save one. You can import it in Settings.",
    short = "Log in to save one.",
  },
}

local core
local page
local view
local link

local function drawRow(art, y, row, colors)
  local from = 1
  while from <= #row do
    local key, to = row:sub(from, from), from
    while row:sub(to + 1, to + 1) == key do to = to + 1 end
    if colors[key] then
      local bit = art:CreateTexture(nil, "ARTWORK")
      bit:SetColorTexture(unpack(colors[key]))
      bit:SetPoint("TOPLEFT", (from - 1) * ICON_UNIT, -y * ICON_UNIT)
      bit:SetSize((to - from + 1) * ICON_UNIT, ICON_UNIT)
    end
    from = to + 1
  end
end

local function pixelIcon(parent, perk)
  local art = CreateFrame("Frame", nil, parent)
  art:SetSize(#perk.rows[1] * ICON_UNIT, #perk.rows * ICON_UNIT)
  for i, row in ipairs(perk.rows) do drawRow(art, i - 1, row, perk.colors) end
  return art
end

local function paragraph(parent, font, color)
  local label = Skin.label(parent, font, color)
  label:SetWordWrap(true)
  label:SetSpacing(LINE_SPACING)
  return label
end

local function perkRow(parent, perk)
  local row = CreateFrame("Frame", nil, parent)
  row.perk = perk
  pixelIcon(row, perk):SetPoint("TOPLEFT", 0, -1)
  row.name = paragraph(row, "body", WARM)
  row.name:SetPoint("TOPLEFT", ICON_ROOM, 0)
  row.name:SetText(perk.name)
  row.text = paragraph(row, "text", MUTED)
  row.text:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
  return row
end

local function selectLink()
  view.box:SetCursorPosition(0)
  view.box:SetFocus()
  view.box:HighlightText()
end

local function setHint(text, color)
  view.hint:SetText(text)
  Skin.color(view.hint, color)
end

local function createBox(foot)
  local box = Skin.editBox(foot, 100)
  box:SetFontObject(Skin.fonts.small)
  box:SetMaxLetters(0)
  box:SetScript("OnKeyDown", function(_, key)
    if key == "C" and (IsControlKeyDown() or IsMetaKeyDown()) then setHint(COPIED, Skin.ONLINE) end
  end)
  box:SetScript("OnTextChanged", function(self, byUser)
    if not byUser then return end
    self:SetText(link.text)
    self:HighlightText()
  end)
  box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  box:SetScript("OnMouseUp", function(self) self:HighlightText() end)
  return box
end

local function createDiaryOff(foot)
  local row = CreateFrame("Frame", nil, foot)
  row.text = paragraph(row, "small", WARM)
  row.text:SetPoint("LEFT")
  row.text:SetText(DIARY_OFF)
  local button = Skin.button(row, "Keep a Diary", function()
    core:setSetting("diary", true)
    page.redraw()
  end)
  button:SetSize(TURN_ON_WIDTH, TURN_ON_HEIGHT)
  button.label:SetFontObject(Skin.fonts.small)
  button:SetPoint("RIGHT")
  return row
end

local function create()
  view = CreateFrame("Frame", nil, page.frame)
  view:SetAllPoints()
  view.globe = ns.StoryGlobe.new(view)
  view.title = paragraph(view, "story", GOLD)
  view.facts = paragraph(view, "text", TEXT)
  view.lead = paragraph(view, "text", TEXT)
  view.lead:SetText(ON_THE_SITE)
  view.perks = {}
  for i, perk in ipairs(PERKS) do view.perks[i] = perkRow(view, perk) end

  local foot = CreateFrame("Frame", nil, view)
  foot:SetPoint("BOTTOMLEFT")
  foot:SetPoint("BOTTOMRIGHT")
  Skin.edge(foot, "TOP", Skin.LINE)
  view.foot = foot
  view.diaryOff = createDiaryOff(foot)
  view.hint = paragraph(foot, "text", TEXT)
  view.box = createBox(foot)
  view.crews = paragraph(foot, "small", MUTED)
  view.notes = paragraph(foot, "small", MUTED)
  view:SetScript("OnHide", function() link = nil end)
end

local function heightOf(item)
  return item:GetObjectType() == "FontString" and item:GetStringHeight() or item:GetHeight()
end

local function heightOfAll(items)
  local height = 0
  for _, item in ipairs(items) do height = height + item.gap + heightOf(item[1]) end
  return height
end

local function stack(parent, items, x, y)
  for _, item in ipairs(items) do
    y = y - item.gap
    item[1]:ClearAllPoints()
    item[1]:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    y = y - heightOf(item[1])
  end
end

local function footItems(width, facts)
  local items, isUsed = {}, {}
  local function add(item, gap)
    isUsed[item] = true
    item:SetWidth(width)
    items[#items + 1] = { item, gap = #items > 0 and gap or 0 }
  end
  if not facts.keepsDiary then
    view.diaryOff.text:SetWidth(width - TURN_ON_WIDTH - INSET)
    view.diaryOff:SetHeight(math.max(TURN_ON_HEIGHT, view.diaryOff.text:GetStringHeight()))
    add(view.diaryOff, 0)
  end
  add(view.hint, 6)
  if link.text or not link.isMade then
    add(view.box, 6)
    if link.crewsText then
      view.crews:SetText(link.crewsText)
      add(view.crews, 7)
    end
    view.notes:SetText(facts.alone and WARNING or WARNING .. " " .. FIRE)
    add(view.notes, link.crewsText and 3 or 7)
  end
  for _, item in ipairs({ view.diaryOff, view.hint, view.box, view.crews, view.notes }) do item:SetShown(isUsed[item] == true) end
  return items
end

local function placeFoot(facts)
  local items = footItems(page.width - 2 * INSET, facts)
  stack(view.foot, items, INSET, -FOOT_PADDING)
  local height = heightOfAll(items) + 2 * FOOT_PADDING
  view.foot:SetHeight(height)
  return page.height - height
end

local function perkText(perk, wording, facts)
  if wording == "names" then return "" end
  return facts.alone and perk.alone or perk[wording]
end

local function pitchItems(width, facts, wording, isTight)
  local items = {
    { view.title, gap = 0 }, { view.facts, gap = 3 }, { view.lead, gap = isTight and 8 or 14 },
  }
  for _, item in ipairs(items) do item[1]:SetWidth(width) end
  for i, row in ipairs(view.perks) do
    local text = perkText(row.perk, wording, facts)
    row.name:SetWidth(width - ICON_ROOM)
    row.text:SetWidth(width - ICON_ROOM)
    row.text:SetText(text)
    row:SetSize(width, row.name:GetStringHeight() + (text ~= "" and 2 + row.text:GetStringHeight() or 0))
    items[#items + 1] = { row, gap = i == 1 and (isTight and 6 or 9) or isTight and 7 or 11 }
  end
  return items
end

local function placePitch(width, room, facts)
  view.title:SetText(facts.title)
  view.facts:SetText(facts.text)
  local items
  for _, wording in ipairs({ width >= NARROW and "long" or "short", "short", "names" }) do
    items = pitchItems(width, facts, wording, wording ~= "long" or room < LOW)
    if heightOfAll(items) <= room - 2 * PITCH_MARGIN then break end
  end
  stack(view, items, PITCH_X, -math.max(PITCH_MARGIN, (room - heightOfAll(items)) / 2))
end

local function layOut()
  local facts = core:storyFacts()
  local room = placeFoot(facts)
  local side = ns.StoryGlobe.SIDE
  local pitchNeeds = room < NAMES_ROOM and NAMES_NEED or PITCH_NEEDS
  local unit = math.min(GLOBE_UNIT, (page.width - pitchNeeds) / side, (room - 4) / side)
  local hasGlobe = unit >= SMALLEST_UNIT
  view.globe:SetShown(hasGlobe)
  if hasGlobe then
    view.globe:Place(unit, facts.fire)
    view.globe:ClearAllPoints()
    view.globe:SetPoint("TOPRIGHT", -GLOBE_RIGHT, -(room - side * unit) / 2)
  end
  placePitch(math.min(PITCH_WIDTH, page.width - (hasGlobe and side * unit + BESIDE_GLOBE or 2 * PITCH_X)), room, facts)
end

local function makeLink()
  view:SetScript("OnUpdate", nil)
  if not (link and core:crew()) then return end
  local made = core:story()
  link.isMade, link.text = true, made.text
  link.crewsText = made.droppedText and (made.crewsText and made.crewsText .. " " or "") .. made.droppedText or made.crewsText
  view.box:SetText(made.text or "")
  setHint(made.text and PRESS or TOO_BIG, TEXT)
  layOut()
  if made.text then selectLink() end
end

local function startLink(code)
  link = { code = code }
  view.box:SetText("")
  setHint(ONE_MOMENT, TEXT)
  view.globe:TurnIntoPlace()
  local isDrawn = false
  view:SetScript("OnUpdate", function()
    if isDrawn then makeLink() end
    isDrawn = true
  end)
end

function StoryTab.draw(thePage)
  page, core = thePage, thePage.core
  if not view then create() end
  local code = core:crew().code
  if not link or link.code ~= code then startLink(code) end
  layOut()
end
