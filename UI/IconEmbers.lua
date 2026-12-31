local _, ns = ...

local IconEmbers = {}
ns.IconEmbers = IconEmbers

local TEXTURE = "Interface\\AddOns\\BFF\\Media\\BFFEmbers"
local SHEET = { columns = 8, rows = 4, loop = 1.5 }
local FRAMES = SHEET.columns * SHEET.rows
-- WoW: LibDBIcon cuts 5% off each side of a button's icon, and shows it whole while pressed.
local CROP = 0.05
local FADE_IN, FADE_OUT = 0.25, 0.5

local function showFrame(texture, frame, pressed)
  local crop = pressed and 0 or CROP
  local column, row = frame % SHEET.columns, math.floor(frame / SHEET.columns)
  texture:SetTexCoord((column + crop) / SHEET.columns, (column + 1 - crop) / SHEET.columns,
    (row + crop) / SHEET.rows, (row + 1 - crop) / SHEET.rows)
end

function IconEmbers.attach(button)
  local litIcon = button:CreateTexture(nil, "ARTWORK", nil, 1)
  litIcon:SetTexture(TEXTURE)
  litIcon:SetAllPoints(button.icon)
  litIcon:SetAlpha(0)
  showFrame(litIcon, 0)
  button:GetHighlightTexture():SetAlpha(0)

  local driver = CreateFrame("Frame", nil, button)
  local hovered, heat, time = false, 0, 0
  driver:Hide()
  driver:SetScript("OnUpdate", function(_, elapsed)
    time = time + elapsed
    heat = hovered and math.min(1, heat + elapsed / FADE_IN) or math.max(0, heat - elapsed / FADE_OUT)
    litIcon:SetAlpha(heat)
    showFrame(litIcon, math.floor(time / SHEET.loop * FRAMES) % FRAMES, button.isMouseDown)
    if heat == 0 and not hovered then driver:Hide() end
  end)
  button:HookScript("OnEnter", function()
    if heat == 0 then time = 0 end
    hovered = true
    driver:Show()
  end)
  button:HookScript("OnLeave", function() hovered = false end)
  button:HookScript("OnHide", function()
    hovered, heat = false, 0
    litIcon:SetAlpha(0)
    driver:Hide()
  end)
end
