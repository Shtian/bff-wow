local _, ns = ...

local PlayTimesTab = {}
ns.PlayTimesTab = PlayTimesTab

local Skin = ns.Skin

local INSET = 12
local SMALL_BUTTON = 20
local BLOCK_GAP = 3
local WEEKEND_GAP = 5
local MIN_CELL_WIDTH = 6
local MIN_CELL_HEIGHT = 8
local LEGEND_STEPS = 5
local DAYS = 30
local DAY_NAMES = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
local EMPTY_TITLE = "Too soon to tell"

local GOLD = Skin.GOLD
local MUTED = Skin.MUTED
local TEXT = Skin.TEXT

local core
local page
local view
local member

function PlayTimesTab.pick(memberId)
  member = memberId
end

local function showMenu(owner)
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle("Show")
    root:CreateRadio("The Crew", function() return member == nil end, function()
      member = nil
      page.redraw()
    end)
    for _, row in ipairs(core:rows("name")) do
      local label = row.own and "You" or row.displayName or row.name
      root:CreateRadio(label, function() return member == row.memberId end, function()
        member = row.memberId
        page.redraw()
      end)
    end
  end)
end

local function shade(cell, value, max)
  if value <= 0 or max <= 0 then
    cell.texture:SetColorTexture(unpack(Skin.HOVER))
  else
    cell.texture:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.2 + 0.8 * math.min(value / max, 1))
  end
end

local function showCellTooltip(cell)
  local data = view.data
  if not data then return end
  local value = data.grid[cell.day][cell.hour]
  GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
  GameTooltip:AddLine(("%s %02d:00-%02d:00"):format(DAY_NAMES[cell.day], cell.hour - 1, cell.hour % 24), 1, 1, 1)
  if data.memberId then
    local who = data.own and "You" or data.displayName or "They"
    GameTooltip:AddLine(("%s played %d of the last %d weeks"):format(who, value, data.weeks),
      MUTED[1], MUTED[2], MUTED[3])
  else
    GameTooltip:AddLine(("%d of %d Members usually play"):format(value, data.max), MUTED[1], MUTED[2], MUTED[3])
  end
  GameTooltip:Show()
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function createView()
  view = CreateFrame("Frame", nil, page.frame)
  view:SetAllPoints()

  local header = CreateFrame("Frame", nil, view)
  header:SetPoint("TOPLEFT", INSET, -INSET)
  header:SetPoint("TOPRIGHT", -INSET, -INSET)
  header:SetHeight(SMALL_BUTTON)
  view.heading = Skin.sectionLabel(header, 0, 0)
  view.pick = CreateFrame("Button", nil, header)
  view.pick:SetHeight(SMALL_BUTTON)
  view.pick:SetPoint("RIGHT")
  local rule = Skin.rule(header)
  rule:SetPoint("LEFT", view.heading, "RIGHT", 8, 0)
  rule:SetPoint("RIGHT", view.pick, "LEFT", -8, 0)
  Skin.fill(view.pick, Skin.SECONDARY)
  Skin.border(view.pick, Skin.BORDER)
  Skin.fill(view.pick, Skin.HOVER, "HIGHLIGHT")
  view.pick.label = Skin.label(view.pick, "small", TEXT)
  view.pick.label:SetWordWrap(false)
  view.pick.iconRoom = Skin.leadIcon(view.pick, "filter", TEXT)
  view.pick:SetScript("OnClick", showMenu)

  view.intro = Skin.label(view, "small", MUTED)
  view.intro:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
  view.intro:SetWordWrap(true)
  view.intro:SetJustifyH("LEFT")

  view.hours = {}
  for hour = 0, 21, 3 do
    local label = Skin.label(view, "tiny", MUTED)
    label:SetText(("%02d"):format(hour))
    label.hour = hour
    view.hours[#view.hours + 1] = label
  end
  view.days = {}
  view.cells = {}
  for day = 1, 7 do
    local label = Skin.label(view, "small", MUTED)
    label:SetText(DAY_NAMES[day])
    view.days[day] = label
    for hour = 1, 24 do
      local cell = CreateFrame("Frame", nil, view)
      cell.texture = cell:CreateTexture(nil, "ARTWORK")
      cell.texture:SetAllPoints()
      Skin.fill(cell, Skin.warm(0.2), "HIGHLIGHT")
      cell.day, cell.hour = day, hour
      cell:EnableMouse(true)
      cell:SetScript("OnEnter", showCellTooltip)
      cell:SetScript("OnLeave", hideTooltip)
      view.cells[#view.cells + 1] = cell
    end
  end

  view.clock = Skin.label(view, "small", MUTED)
  view.clock:SetText("Your local time")
  view.legendHigh = Skin.label(view, "small", MUTED)
  view.legendLow = Skin.label(view, "small", MUTED)
  view.legendLow:SetText("0")
  view.legend = {}
  for i = 1, LEGEND_STEPS + 1 do
    local swatch = view:CreateTexture(nil, "ARTWORK")
    swatch:SetSize(10, 10)
    view.legend[i] = { texture = swatch }
  end

  view.note = Skin.label(view, "small", MUTED)
  view.note:SetWordWrap(true)
  view.note:SetJustifyH("LEFT")

  view.grid = { view.intro, view.clock, view.legendLow, view.legendHigh, view.note }
  for _, list in ipairs({ view.hours, view.days, view.cells }) do
    for _, item in ipairs(list) do view.grid[#view.grid + 1] = item end
  end
  for _, swatch in ipairs(view.legend) do view.grid[#view.grid + 1] = swatch.texture end
  view.empty = ns.EmptyState.new(view)
end

local function placeLegend(data)
  local steps = math.min(LEGEND_STEPS, data.max)
  local unit = data.memberId and "weeks" or data.max == 1 and "Member" or "Members"
  view.legendHigh:SetText(("%d %s"):format(data.max, unit))
  local anchor = view.legendHigh
  for i, swatch in ipairs(view.legend) do
    local step = steps - i + 1
    swatch.texture:SetShown(step >= 0)
    if step >= 0 then
      shade(swatch, step, steps)
      swatch.texture:SetPoint("RIGHT", anchor, "LEFT", i == 1 and -6 or -2, 0)
      anchor = swatch.texture
    end
  end
  view.legendLow:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
end

local function placeGrid(data)
  local top = -INSET - SMALL_BUTTON - 6 - view.intro:GetStringHeight() - 28
  local noteHeight = data.note and view.note:GetStringHeight() + 8 or 0
  local bottom = -page.height + INSET + noteHeight + 24
  local width = math.max(24 * MIN_CELL_WIDTH, page.width - 2 * INSET - DAYS - 3 * BLOCK_GAP)
  local height = math.max(7 * MIN_CELL_HEIGHT, top - bottom - WEEKEND_GAP)
  local function hourX(hour)
    return INSET + DAYS + math.floor(hour * width / 24) + math.floor(hour / 6) * BLOCK_GAP
  end
  for _, label in ipairs(view.hours) do
    label:SetPoint("BOTTOM", view, "TOPLEFT", hourX(label.hour) + math.floor(width / 48), top + 5)
  end
  for day, label in ipairs(view.days) do
    local y = top - math.floor((day - 1) * height / 7) - (day > 5 and WEEKEND_GAP or 0)
    local h = math.floor(day * height / 7) - math.floor((day - 1) * height / 7) - 2
    label:SetPoint("LEFT", view, "TOPLEFT", INSET, y - math.floor(h / 2))
    for hour = 0, 23 do
      local cell = view.cells[(day - 1) * 24 + hour + 1]
      local w = math.floor((hour + 1) * width / 24) - math.floor(hour * width / 24) - 1
      cell:SetSize(w, h)
      cell:SetPoint("TOPLEFT", hourX(hour), y)
    end
  end
  view.clock:SetPoint("TOPLEFT", INSET + DAYS, bottom - 10)
  view.legendHigh:SetPoint("TOPRIGHT", -INSET, bottom - 10)
  view.note:SetPoint("TOPLEFT", INSET, bottom - 32)
  placeLegend(data)
end

function PlayTimesTab.draw(thePage)
  page, core = thePage, thePage.core
  if not view then createView() end
  local data = member and core:playTimes(member)
  if not data then
    member = nil
    data = core:playTimes()
  end
  view.data = data
  view.heading:SetText(data.memberId and "HOURS PLAYED" or "USUAL HOURS")
  view.pick.label:SetText("Show: " .. data.title)
  local room = page.width - 2 * INSET - view.heading:GetStringWidth() - 36
  local padding = view.pick.iconRoom + 16
  local width = math.min(room, view.pick.label:GetUnboundedStringWidth() + padding)
  view.pick:SetWidth(width)
  view.pick.label:SetWidth(width - padding)
  view.intro:SetWidth(page.width - 2 * INSET)
  view.intro:SetText(data.intro)
  view.note:SetWidth(page.width - 2 * INSET)
  view.note:SetText(data.note or "")
  for _, cell in ipairs(view.cells) do
    shade(cell, data.grid[cell.day][cell.hour], data.max)
  end
  local owner = GameTooltip:GetOwner()
  if owner and owner:GetParent() == view and owner.day then showCellTooltip(owner) end
  local empty = data.empty and not data.memberId
  for _, item in ipairs(view.grid) do item:SetShown(not empty) end
  if empty then
    view.empty:Set(ns.EmptyState.view({ art = "playTimes", title = EMPTY_TITLE, text = data.note },
      not core:setting("camp")))
    local top = INSET + SMALL_BUTTON
    view.empty:Place(view, page.width, page.height - top, top)
  else
    view.empty:Hide()
    placeGrid(data)
  end
end
