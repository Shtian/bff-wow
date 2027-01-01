local _, ns = ...

local Headline = {}
ns.Headline = Headline

local Skin = ns.Skin

local GLOBE_UNIT = 1
local BESIDE_PICTURE = 24
local SMALLEST_TEXT = 200
local LEAST_MARGIN = 6

local PICTURES = {
  globe = {
    new = ns.StoryGlobe.new,
    draw = function(globe, headline)
      globe:Place(GLOBE_UNIT, headline.fire)
      return ns.StoryGlobe.SIDE * GLOBE_UNIT, ns.StoryGlobe.SIDE * GLOBE_UNIT
    end,
  },
  quilt = { new = ns.QuiltPicture.new, draw = function(quilt) return quilt:Draw() end },
}

local function openPage(block)
  if block.onOpen then block.onOpen() end
  ns.Panel.show(block.headline.page)
end

local function pictureOf(block, name)
  local picture = block.pictures[name] or PICTURES[name].new(block)
  block.pictures[name] = picture
  picture:ClearAllPoints()
  picture:SetPoint("RIGHT", -block.right, 0)
  return picture
end

local function drawPicture(block, headline, room)
  for _, picture in pairs(block.pictures) do picture:Hide() end
  if not headline.picture then return room, 0 end
  local picture = pictureOf(block, headline.picture)
  local wide, tall = PICTURES[headline.picture].draw(picture, headline)
  local beside = room - wide - BESIDE_PICTURE
  local fits = beside >= SMALLEST_TEXT
  picture:SetShown(fits)
  if not fits then return room, 0 end
  return beside, tall
end

local function draw(block, headline, width, leastHeight, note)
  block.headline = headline
  local room, pictureTall = drawPicture(block, headline, width - block.left - block.right)
  block.over:SetText(headline.over)
  block.title:SetText(headline.title)
  block.text:SetText(headline.text)
  block.note:SetText(note or "")
  block.note:SetShown(note ~= nil)
  local tall = block.over:GetStringHeight()
  for _, item in ipairs({ block.title, block.text, block.note }) do
    item:SetWidth(room)
    if item:IsShown() then tall = tall + item.gap + item:GetStringHeight() end
  end
  if block.open then
    block.open:SetFittedText(headline.button)
    tall = tall + block.open.gap + block.open:GetHeight()
  end
  local height = math.max(leastHeight, math.max(tall, pictureTall) + 2 * LEAST_MARGIN)
  block:SetSize(width, height)
  block.over:SetPoint("TOPLEFT", block.left, -(height - tall) / 2)
  return height
end

local function line(block, font, color, above, gap)
  local label = Skin.label(block, font, color)
  label:SetWordWrap(true)
  label.gap = gap
  label:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
  return label
end

function Headline.new(parent, options)
  local block = CreateFrame("Frame", nil, parent)
  block.left, block.right = options.left, options.right
  block.pictures = {}
  block.over = Skin.label(block, "section", Skin.GOLD)
  block.title = line(block, "story", Skin.WARM, block.over, 8)
  block.text = line(block, "text", Skin.TEXT, block.title, 5)
  block.note = line(block, "small", Skin.MUTED, block.text, 8)
  if options.hasButton then
    block.open = Skin.button(block, "", function() openPage(block) end, true)
    block.open.gap = 11
    block.open:SetPoint("TOPLEFT", block.text, "BOTTOMLEFT", 0, -block.open.gap)
  end
  block.Draw = draw
  return block
end
