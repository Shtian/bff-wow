local _, ns = ...

local PrizeBox = {}
ns.PrizeBox = PrizeBox

local Skin = ns.Skin

local ROWS = 40
local UNIT = 2
local HEIGHT = 82
local PAD = 12
local PIPS = 8
local PIP = { width = 20, least = 5, height = 8, gap = 4 }
local SHINE = 0.9
local EDGE, WON_EDGE = Skin.warm(0.2), Skin.GOLD
local PIP_EDGE = Skin.warm(0.28)

local function tooltip(box)
  if not box.note then return end
  GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
  GameTooltip:AddLine(box.note, Skin.TEXT[1], Skin.TEXT[2], Skin.TEXT[3], true)
  GameTooltip:Show()
end

local function newPip(box)
  local pip = CreateFrame("Frame", nil, box)
  pip:SetHeight(PIP.height)
  Skin.border(pip, PIP_EDGE)
  pip.fill = Skin.fill(pip, Skin.WARM, "ARTWORK")
  return pip
end

local function drawPips(box, count, isWon, left, room)
  box.count:SetText(("%d of %d"):format(count, PIPS))
  local width = math.floor((room - box.count:GetStringWidth() - PIPS * PIP.gap) / PIPS)
  width = math.max(PIP.least, math.min(PIP.width, width))
  local color = isWon and Skin.GOLD or Skin.WARM
  for i, pip in ipairs(box.pips) do
    pip:SetWidth(width)
    pip:ClearAllPoints()
    pip:SetPoint("BOTTOMLEFT", left + (i - 1) * (width + PIP.gap), PAD)
    pip.fill:SetShown(i <= count)
    pip.fill:SetColorTexture(color[1], color[2], color[3], 1)
  end
end

local function drawScene(box, view)
  box.scene:SetShown(view ~= nil)
  if box.view == view then return end
  box.view = view
  if view then box.scene:SetSize(box.scene:Fit(view.columns, ROWS)) end
  box.scene:Draw(view)
end

function PrizeBox.new(parent)
  local box = CreateFrame("Frame", nil, parent)
  box:SetHeight(HEIGHT)
  Skin.fill(box, Skin.warm(0.045))
  box.edges = Skin.border(box, EDGE)
  box.scene = ns.CampScene.new(box, { target = UNIT, names = false })
  box.scene:SetPoint("LEFT", 1, 0)
  box.over = Skin.label(box, "small", Skin.MUTED)
  box.over:SetWordWrap(false)
  box.title = Skin.label(box, "prize", Skin.WARM)
  box.title:SetWordWrap(true)
  box.title:SetMaxLines(2)
  box.pips = {}
  for i = 1, PIPS do box.pips[i] = newPip(box) end
  box.count = Skin.label(box, "small", Skin.MUTED)
  box.count:SetPoint("LEFT", box.pips[PIPS], "RIGHT", 8, 0)
  box.shine = Skin.shine(box, Skin.GOLD, SHINE)
  box:EnableMouse(true)
  box:SetScript("OnEnter", tooltip)
  box:SetScript("OnLeave", function() GameTooltip:Hide() end)

  function box:Draw(prize, width)
    self.prize, self.note = prize, prize.note
    self:SetWidth(width)
    drawScene(self, prize.camp)
    self.left = PAD + (prize.camp and self.scene:GetWidth() + 1 or 0)
    self.room = width - self.left - PAD
    self.over:SetWidth(self.room)
    self.title:SetWidth(self.room)
    self.title:SetText(prize.title or "")
    self.over:SetPoint("TOPLEFT", self.left, -PAD + 2)
    self.title:SetPoint("TOPLEFT", self.over, "BOTTOMLEFT", 0, -2)
  end

  function box:Count(count, isShown)
    local prize = self.prize
    local isWon = prize.isWon and isShown
    self.over:SetText(isWon and prize.over or prize.before)
    Skin.color(self.over, isWon and Skin.GOLD or Skin.MUTED)
    Skin.color(self.title, isWon and Skin.GOLD or Skin.WARM)
    local edge = isWon and WON_EDGE or EDGE
    for _, side in ipairs(self.edges) do side:SetColorTexture(edge[1], edge[2], edge[3], edge[4] or 1) end
    drawPips(self, count, isWon, self.left, self.room)
    if isWon and self.wasWon == false then self.shine:Play() end
    self.wasWon = isWon
  end

  return box
end

PrizeBox.HEIGHT = HEIGHT
