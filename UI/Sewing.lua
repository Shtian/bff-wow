local _, ns = ...

local Sewing = {}
ns.Sewing = Sewing

local Skin, Cloth = ns.Skin, ns.Cloth

local ROOM = 0.42
local ART_MOST = 8
local LIFT = 24
local WORDS_GAP = 18
local VEIL = 0.92
local SEW, FLY_AT, FLY, ENDS = 1.1, 2, 0.6, 3
local ABOVE = 20

local sheet

local function smooth(share)
  return share * share * (3 - 2 * share)
end

local function step()
  local t = GetTime() - sheet.startedAt
  if t >= ENDS then return Sewing.stop() end
  local big = sheet.patch
  if t < FLY_AT then
    big:Draw(sheet.view, sheet.unit, Cloth.piecesWoven(math.min(1, t / SEW)))
    return
  end
  if not sheet.isFlying then
    sheet.isFlying = true
    big:Draw(sheet.view, sheet.unit)
    sheet.scroll:SetVerticalScroll(math.max(0, sheet.scroll.content:GetHeight() - sheet.scroll:GetHeight()))
  end
  local way = smooth(math.min(1, (t - FLY_AT) / FLY))
  local scale = 1 + (sheet.slot:GetWidth() / big:GetWidth() - 1) * way
  local x = sheet.x + (sheet.slot:GetLeft() - sheet:GetLeft() - sheet.x) * way
  local y = sheet.y + (sheet.slot:GetTop() - sheet:GetTop() - sheet.y) * way
  big:SetScale(scale)
  big:ClearAllPoints()
  -- WoW: a frame's own scale also scales the offsets of its anchors.
  big:SetPoint("TOPLEFT", sheet, "TOPLEFT", x / scale, y / scale)
  sheet.veil:SetAlpha(1 - way)
  sheet.words:SetAlpha(1 - way)
  sheet.count:SetAlpha(1 - way)
  if way >= 1 then
    big:Hide()
    sheet.slot:SetAlpha(1)
  end
end

local function create(parent)
  sheet = CreateFrame("Frame", nil, parent)
  sheet:SetAllPoints()
  sheet:EnableMouse(true)
  sheet:SetScript("OnMouseDown", function() Sewing.stop() end)
  sheet:SetScript("OnUpdate", step)
  sheet.veil = Skin.fill(sheet, Skin.alpha(Skin.WINDOW, VEIL))
  sheet.words = Skin.label(sheet, "prize", Skin.WARM)
  sheet.words:SetText("Last week's patch is sewn on")
  sheet.count = Skin.label(sheet, "small", Skin.MUTED)
  sheet.count:SetPoint("TOP", sheet.words, "BOTTOM", 0, -5)
  sheet.patch = Cloth.patch(sheet)
  sheet:Hide()
end

function Sewing.play(parent, scroll, view, slot)
  if not sheet then create(parent) end
  Sewing.stop()
  local width, height = parent:GetWidth(), parent:GetHeight()
  local unit = Skin.artUnit(sheet, math.min(ART_MOST, math.min(width, height) * ROOM / Cloth.PATCH_ART))
  local size = unit * Cloth.PATCH_ART
  sheet.view, sheet.slot, sheet.scroll, sheet.unit = view, slot, scroll, unit
  sheet.x, sheet.y = (width - size) / 2, -(height - size) / 2 + LIFT
  sheet.startedAt, sheet.isFlying = GetTime(), false
  sheet:SetFrameLevel(parent:GetFrameLevel() + ABOVE)
  sheet.patch:SetFrameLevel(sheet:GetFrameLevel() + 1)
  slot:SetAlpha(0)
  sheet.count:SetText(view.title .. ": " .. view.text)
  for _, part in ipairs({ sheet.veil, sheet.words, sheet.count }) do part:SetAlpha(1) end
  sheet.patch:SetScale(1)
  sheet.patch:ClearAllPoints()
  sheet.patch:SetPoint("TOPLEFT", sheet.x, sheet.y)
  sheet.patch:Draw(view, unit, Cloth.piecesWoven(0))
  sheet.patch:Show()
  sheet.words:ClearAllPoints()
  sheet.words:SetPoint("TOP", 0, sheet.y - size - WORDS_GAP)
  sheet:Show()
  return ENDS
end

function Sewing.stop()
  if not (sheet and sheet:IsShown()) then return end
  sheet:Hide()
  sheet.slot:SetAlpha(1)
  if sheet.isFlying then sheet.scroll:SetVerticalScroll(0) end
end
