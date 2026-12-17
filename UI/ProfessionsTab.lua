local _, ns = ...

local ProfessionsTab = {}
ns.ProfessionsTab = ProfessionsTab

local Skin = ns.Skin

local INSET = 12
local SUMMARY = 32
local HEAD = 34
local ICON = 21
local NAME = 76
local NAME_MAX = 140
local TILE = 21
local DIVIDER = 7
local ROW = 32
local KEY_HEIGHT = 32
local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan", tostring(ns.Professions.CAP) }
local BAR = 2
local EMPTY = { art = "professions", title = "No trades yet",
  text = "When anyone learns a profession, it shows up here with their skill." }
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

local MUTED = Skin.MUTED
local DIM = Skin.DIM
local TEXT = Skin.TEXT

local core
local page
local view
local sortBy
local rosterOrder = function() return nil end

function ProfessionsTab.sortLike(order)
  rosterOrder = order
end

local function showTooltip(owner)
  if not owner.tooltip then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  owner.tooltip(owner)
  GameTooltip:Show()
end

local function hoverable(parent)
  local item = CreateFrame("Frame", nil, parent)
  item:EnableMouse(true)
  item:SetScript("OnEnter", function(self)
    if self.column and not view.data.none then
      view.columnWash:ClearAllPoints()
      view.columnWash:SetPoint("TOPLEFT", view.list.content, "TOPLEFT", self.x, 0)
      view.columnWash:SetPoint("BOTTOMLEFT", view.key, "TOPLEFT", self.x, 0)
      view.columnWash:SetWidth(self.width)
      view.columnWash:Show()
    end
    if self.row then self.row.hover:Show() end
    showTooltip(self)
  end)
  item:SetScript("OnLeave", function(self)
    view.columnWash:Hide()
    if self.row then self.row.hover:Hide() end
    GameTooltip:Hide()
  end)
  return item
end

local function createView()
  view = CreateFrame("Frame", nil, page.frame)
  view:SetAllPoints()
  local summary = CreateFrame("Frame", nil, view)
  summary:SetPoint("TOPLEFT", 0, -2)
  summary:SetPoint("TOPRIGHT", 0, -2)
  summary:SetHeight(SUMMARY - 2)
  local title = Skin.sectionLabel(summary, INSET, 0)
  title:SetText("CREW SKILLS")
  view.coverage = Skin.label(summary, "small", MUTED)
  view.coverage:SetPoint("RIGHT", -INSET, 0)
  local rule = Skin.rule(summary)
  rule:SetPoint("LEFT", title, "RIGHT", 8, 0)
  rule:SetPoint("RIGHT", view.coverage, "LEFT", -8, 0)

  view.head = CreateFrame("Frame", nil, view)
  view.head:SetPoint("TOPLEFT", 0, -SUMMARY)
  view.head:SetPoint("TOPRIGHT", 0, -SUMMARY)
  view.head:SetHeight(HEAD)
  Skin.edge(view.head, "BOTTOM", Skin.LINE)
  view.sort = Skin.icon(view.head, "sort", MUTED)
  view.sort:SetPoint("LEFT", INSET, 0)
  view.order = Skin.label(view.head, "small", MUTED)
  view.order:SetWordWrap(false)
  view.icons = {}
  view.sortMark = Skin.fill(view.head, TEXT, "ARTWORK")
  view.sortMark:ClearAllPoints()
  view.sortMark:SetHeight(2)
  view.list = page:scrollView()
  view.list:Between(SUMMARY + HEAD, 0)
  view.dividers = {}
  for _, parent in ipairs({ view.head, view.list.content }) do
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(unpack(Skin.LINE))
    line:SetWidth(1)
    view.dividers[#view.dividers + 1] = line
  end
  view.key = CreateFrame("Frame", nil, view.list.content)
  view.key:SetHeight(KEY_HEIGHT)
  Skin.edge(view.key, "TOP", Skin.LINE)
  local anchor
  for _, rank in ipairs(RANKS) do
    local swatch = view.key:CreateTexture(nil, "ARTWORK")
    swatch:SetSize(9, 9)
    swatch:SetColorTexture(unpack(Skin.RANK_SHADES[rank] or Skin.TILE_CAPPED))
    if anchor then
      swatch:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
    else
      swatch:SetPoint("LEFT", INSET, 0)
    end
    anchor = Skin.label(view.key, "tiny", MUTED)
    anchor:SetPoint("LEFT", swatch, "RIGHT", 4, 0)
    anchor:SetText(rank)
  end
  view.columnWash = Skin.fill(view.list.content, Skin.HOVER, "BORDER")
  view.columnWash:Hide()
  view.rows = {}
  view.empty = ns.EmptyState.new(view)
end

local function columns(professions)
  local divider = 0
  for _, p in ipairs(professions) do
    if p.secondary then divider = DIVIDER end
  end
  local count = math.max(#professions, 1)
  local room = page.listWidth - INSET - (INSET - ns.ScrollView.GUTTER) - divider
  local name = math.max(NAME, math.min(NAME_MAX, math.floor(room * 0.24), room - count * 20))
  local pitch = (room - name) / count
  local gap = pitch >= 24 and 3 or 1
  local cells, dividerX = {}, nil
  local start = INSET + name
  for i, p in ipairs(professions) do
    local x = start + math.floor((i - 1) * pitch)
    if p.secondary and not dividerX then
      dividerX = x + math.floor((DIVIDER - gap) / 2)
      start = start + DIVIDER
      x = x + DIVIDER
    end
    cells[i] = { x = x, width = start + math.floor(i * pitch) - x - gap }
  end
  return cells, dividerX, name
end

local function iconTooltip(icon)
  local p = icon.profession
  GameTooltip:AddLine(p.name, 1, 1, 1)
  local count = 0
  for _, member in ipairs(view.data.members) do
    if member.cells[icon.index] then count = count + 1 end
  end
  local text = count == 0 and "Nobody in the Crew has it yet"
    or ("%d Member%s %s it"):format(count, count == 1 and "" or "s", count == 1 and "has" or "have")
  GameTooltip:AddLine(text, MUTED[1], MUTED[2], MUTED[3])
  GameTooltip:AddLine(sortBy == p.skillLine and "Click to sort as the Roster" or "Click to sort by it",
    DIM[1], DIM[2], DIM[3])
end

local function professionIcon(index)
  local icon = view.icons[index]
  if icon then return icon end
  icon = hoverable(view.head)
  icon.column = true
  Skin.fill(icon, Skin.HOVER, "HIGHLIGHT")
  icon.texture = icon:CreateTexture(nil, "ARTWORK")
  icon.texture:SetPoint("CENTER")
  icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon.tooltip = iconTooltip
  icon:SetScript("OnMouseUp", function(self)
    sortBy = sortBy ~= self.profession.skillLine and self.profession.skillLine or nil
    ProfessionsTab.draw(page)
    if GameTooltip:IsOwned(self) then showTooltip(self) end
  end)
  view.icons[index] = icon
  return icon
end

local function tileTooltip(tile)
  local member, profession = tile.member, tile.profession
  GameTooltip:AddLine(profession.name, 1, 1, 1)
  local cell = member.cells[tile.index]
  if not cell then
    local who = member.own and "You don't" or ("%s doesn't"):format(member.displayName or "They")
    GameTooltip:AddLine(who .. " have it", MUTED[1], MUTED[2], MUTED[3])
    return
  end
  for _, character in ipairs(cell.characters) do
    local skill = ("%d/%d"):format(character.skill, character.max)
    if character.rank then skill = Skin.hex(MUTED) .. character.rank .. "|r " .. skill end
    local r, g, b = Skin.classColor(character.classFilename)
    GameTooltip:AddDoubleLine(character.fullName, skill, r, g, b, TEXT[1], TEXT[2], TEXT[3])
  end
end

local function professionTile(row, index)
  local tile = row.tiles[index]
  if tile then return tile end
  tile = hoverable(row)
  tile.row = row
  tile.column = true
  tile.tooltip = tileTooltip
  tile.plate = tile:CreateTexture(nil, "ARTWORK")
  tile.plate:SetPoint("TOPLEFT")
  tile.plate:SetPoint("TOPRIGHT")
  tile.plate:SetHeight(TILE)
  tile.value = Skin.label(tile, "tiny")
  tile.value:SetPoint("CENTER", tile.plate, "CENTER", 0, 0)
  tile.track = Skin.fill(tile, Skin.TRACK, "ARTWORK")
  tile.track:ClearAllPoints()
  tile.track:SetPoint("BOTTOMLEFT")
  tile.track:SetPoint("BOTTOMRIGHT")
  tile.track:SetHeight(BAR)
  tile.bar = Skin.fill(tile, Skin.BAR, "OVERLAY")
  tile.bar:ClearAllPoints()
  tile.bar:SetPoint("BOTTOMLEFT")
  tile.bar:SetHeight(BAR)
  row.tiles[index] = tile
  return tile
end

local function drawTile(tile, cell, width)
  tile:SetSize(width, TILE + 2 + BAR)
  tile.width = width
  local shade = not cell and Skin.TILE_NONE or cell.capped and Skin.TILE_CAPPED
    or Skin.RANK_SHADES[cell.rank] or Skin.RANK_SHADES.Apprentice
  tile.plate:SetColorTexture(shade[1], shade[2], shade[3], shade[4])
  tile.value:SetFontObject(width >= 22 and Skin.fonts.small or Skin.fonts.tiny)
  tile.value:SetShown(cell ~= false)
  tile.track:SetShown(cell ~= false)
  tile.bar:SetShown(cell ~= false and cell.skill > 0)
  if cell then
    tile.value:SetText(cell.skill)
    Skin.color(tile.value, cell.capped and Skin.WINDOW or TEXT)
    tile.bar:SetWidth(math.max(1, width * math.min(cell.skill / cell.max, 1)))
  end
  tile:Show()
end

local function professionRow(index)
  local row = view.rows[index]
  if row then return row end
  row = CreateFrame("Frame", nil, view.list.content)
  row:SetHeight(ROW)
  row.ownBackground = Skin.litWash(row)
  row.hover = Skin.fill(row, Skin.HOVER, "BORDER")
  row.hover:Hide()
  row.edge = Skin.edge(row, "TOP", Skin.LINE)
  row.name = Skin.label(row, "body")
  row.name:SetPoint("LEFT", INSET, 0)
  row.name:SetWordWrap(false)
  row.unknown = Skin.label(row, "small", MUTED)
  row.unknown:SetText("Not shared yet")
  row.tiles = {}
  view.rows[index] = row
  return row
end

function ProfessionsTab.draw(thePage)
  page, core = thePage, thePage.core
  if not view then createView() end
  local data = core:professions(rosterOrder(), sortBy)
  view.data = data
  local cells, dividerX, nameWidth = columns(data.professions)
  local covered, sorted = 0, nil

  for i, p in ipairs(data.professions) do
    local icon = professionIcon(i)
    icon.profession, icon.index = p, i
    icon:ClearAllPoints()
    local cell = cells[i]
    local size = math.max(1, math.min(ICON, cell.width - 3))
    icon.x, icon.width = cell.x, cell.width
    icon:SetSize(cell.width, HEAD)
    icon:SetPoint("TOPLEFT", cell.x, 0)
    icon.texture:SetSize(size, size)
    if p.had then covered = covered + 1 end
    if p.skillLine == sortBy then sorted = i end
    icon.texture:SetTexture(p.icon or QUESTION_MARK)
    icon.texture:SetDesaturated(not p.had)
    icon:SetAlpha(p.had and 1 or 0.55)
    icon:Show()
  end
  Skin.hideFrom(view.icons, #data.professions + 1)
  view.coverage:SetText(("%d of %d professions"):format(covered, #data.professions))
  view.order:SetText(sorted and data.professions[sorted].name or "Roster order")
  local sortWidth = view.sort:GetWidth() + 4
  if view.order:GetUnboundedStringWidth() + sortWidth > nameWidth - 6 then sortWidth = 0 end
  view.sort:SetShown(sortWidth > 0)
  view.order:ClearAllPoints()
  view.order:SetPoint("LEFT", INSET + sortWidth, 0)
  view.order:SetWidth(nameWidth - sortWidth - 6)
  view.sortMark:SetShown(sorted ~= nil)
  if sorted then
    view.sortMark:ClearAllPoints()
    view.sortMark:SetWidth(cells[sorted].width)
    view.sortMark:SetPoint("BOTTOM", view.icons[sorted], "BOTTOM", 0, 1)
  end

  local members = data.none and {} or data.members
  if data.none then
    view.empty:Set(ns.EmptyState.view(EMPTY, not core:setting("camp")))
    view.empty:Place(view, page.width, page.height - HEAD - SUMMARY, HEAD + SUMMARY)
  else
    view.empty:Hide()
  end
  local y = 0
  for i, member in ipairs(members) do
    local row = professionRow(i)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", view.list.content, "TOPLEFT", 0, y)
    row:SetPoint("TOPRIGHT", view.list.content, "TOPRIGHT", 0, y)
    row.ownBackground:SetShown(member.own)
    row.edge:SetShown(i > 1)
    row.name:SetWidth(nameWidth - 4)
    row.name:SetText(member.displayName or (member.own and "You") or "")
    row.unknown:ClearAllPoints()
    row.unknown:SetPoint("LEFT", INSET + nameWidth, 0)
    Skin.color(row.name, TEXT)
    row.unknown:SetShown(not member.known)
    for c, p in ipairs(data.professions) do
      local tile = professionTile(row, c)
      if member.known then
        tile.member, tile.profession, tile.index, tile.x = member, p, c, cells[c].x
        tile:ClearAllPoints()
        tile:SetPoint("TOPLEFT", row, "TOPLEFT", tile.x, -4)
        drawTile(tile, member.cells[c], cells[c].width)
      else
        tile:Hide()
      end
    end
    Skin.hideFrom(row.tiles, #data.professions + 1)
    row:Show()
    y = y - ROW
  end
  Skin.hideFrom(view.rows, #members + 1)

  view.key:SetShown(not data.none)
  view.key:SetPoint("TOPLEFT", 0, y)
  view.key:SetPoint("TOPRIGHT", 0, y)
  for _, line in ipairs(view.dividers) do
    line:SetShown(dividerX ~= nil and not data.none)
  end
  if dividerX and not data.none then
    view.dividers[1]:SetPoint("TOPLEFT", dividerX, -4)
    view.dividers[1]:SetHeight(HEAD - 4)
    view.dividers[2]:SetPoint("TOPLEFT", dividerX, 0)
    view.dividers[2]:SetHeight(-y)
  end

  view.list:Fit(data.none and 1 or -y + KEY_HEIGHT)
end
