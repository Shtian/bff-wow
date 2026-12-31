local _, ns = ...

local IconEmbers = {}
ns.IconEmbers = IconEmbers

local TEXTURE = "Interface\\AddOns\\BFF\\Media\\BFFEmbers"
local SHEET = { columns = 8, rows = 4, frames = 32, loop = 1.5 }
-- WoW: LibDBIcon shows a button's icon with 5% cut off each side.
local CROP = 0.05
local FADE_IN, FADE_OUT = 0.25, 0.5

local function showFrame(texture, frame)
  local column, row = frame % SHEET.columns, math.floor(frame / SHEET.columns)
  texture:SetTexCoord((column + CROP) / SHEET.columns, (column + 1 - CROP) / SHEET.columns,
    (row + CROP) / SHEET.rows, (row + 1 - CROP) / SHEET.rows)
end

function IconEmbers.attach(button)
  local lit = button:CreateTexture(nil, "ARTWORK", nil, 1)
  lit:SetTexture(TEXTURE)
  lit:SetAllPoints(button.icon)
  lit:SetAlpha(0)
  showFrame(lit, 0)
  button:GetHighlightTexture():SetAlpha(0)

  local driver = CreateFrame("Frame", nil, button)
  local hovered, heat, time = false, 0, 0
  driver:Hide()
  driver:SetScript("OnUpdate", function(_, elapsed)
    time = time + elapsed
    heat = hovered and math.min(1, heat + elapsed / FADE_IN) or math.max(0, heat - elapsed / FADE_OUT)
    lit:SetAlpha(heat)
    showFrame(lit, math.floor(time / SHEET.loop * SHEET.frames) % SHEET.frames)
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
    lit:SetAlpha(0)
    driver:Hide()
  end)
end
