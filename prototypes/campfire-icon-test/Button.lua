local NAME = ...
local MEDIA = "Interface\\AddOns\\" .. NAME .. "\\"
local COLUMNS, ROWS, FRAMES, LOOP = 8, 4, 32, 1.5
local CROP = 0.05
local FADE_IN, FADE_OUT = 0.25, 0.5

local function showFrame(texture, frame)
  local column, row = frame % COLUMNS, math.floor(frame / COLUMNS)
  texture:SetTexCoord((column + CROP) / COLUMNS, (column + 1 - CROP) / COLUMNS,
    (row + CROP) / ROWS, (row + 1 - CROP) / ROWS)
end

local function addEmbers(button)
  local lit = button:CreateTexture(nil, "ARTWORK", nil, 1)
  lit:SetTexture(MEDIA .. "Embers")
  lit:SetAllPoints(button.icon)
  lit:SetAlpha(0)
  showFrame(lit, 0)

  local driver = CreateFrame("Frame", nil, button)
  local hovered, heat, time = false, 0, 0
  driver:Hide()
  driver:SetScript("OnUpdate", function(self, elapsed)
    time = time + elapsed
    heat = hovered and math.min(1, heat + elapsed / FADE_IN) or math.max(0, heat - elapsed / FADE_OUT)
    lit:SetAlpha(heat)
    showFrame(lit, math.floor(time / LOOP * FRAMES) % FRAMES)
    if heat == 0 and not hovered then self:Hide() end
  end)
  button:HookScript("OnEnter", function()
    if heat == 0 then time = 0 end
    hovered = true
    driver:Show()
  end)
  button:HookScript("OnLeave", function() hovered = false end)
  button:HookScript("OnHide", function()
    hovered, heat = false, 0
    lit:SetAlpha(0)
    driver:Hide()
  end)
  button:GetHighlightTexture():SetAlpha(0)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
  BFFEmberTest_DB = BFFEmberTest_DB or { minimapPos = 200 }
  local icons = LibStub("LibDBIcon-1.0")
  local broker = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
    type = "launcher",
    label = "BFF ember test",
    icon = MEDIA .. "Still",
    OnTooltipShow = function(tooltip)
      tooltip:AddLine("BFF ember test")
      tooltip:AddLine("3 of 5 online · 2 can play with you now", 1, 1, 1)
      tooltip:AddLine("Click: open BFF. Right-click: options.", 0.6, 0.6, 0.6)
    end,
  })
  icons:Register(NAME, broker, BFFEmberTest_DB)
  addEmbers(icons:GetMinimapButton(NAME))
end)
