local _, ns = ...

local Headline = {}
ns.Headline = Headline

local Skin = ns.Skin

local GLOBE_UNIT = 1
local BESIDE_GLOBE = 24
local SMALLEST_TEXT = 200

local function openPage(block)
  if block.onOpen then block.onOpen() end
  ns.Panel.show(block.headline.page)
end

local function draw(block, headline, width, height, note)
  block.headline = headline
  block:SetSize(width, height)
  local beside = ns.StoryGlobe.SIDE * GLOBE_UNIT + BESIDE_GLOBE
  local hasGlobe = headline.hasGlobe and width - beside - block.left - block.right >= SMALLEST_TEXT
  block.globe:SetShown(hasGlobe or false)
  if hasGlobe then block.globe:Place(GLOBE_UNIT, headline.fire) end
  local room = width - block.left - block.right - (hasGlobe and beside or 0)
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
    block.open:SetText(headline.button)
    tall = tall + block.open.gap + block.open:GetHeight()
  end
  block.over:SetPoint("TOPLEFT", block.left, -(height - tall) / 2)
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
  block.globe = ns.StoryGlobe.new(block)
  block.globe:SetPoint("RIGHT", -options.right, 0)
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
