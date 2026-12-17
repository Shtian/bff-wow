local _, ns = ...

local CatchesTab = {}
ns.CatchesTab = CatchesTab

local Skin = ns.Skin

local GOLD = Skin.GOLD
local TEXT = Skin.TEXT
local MUTED = Skin.MUTED
local DIM = Skin.DIM

local INSET = 12
local SMALL_BUTTON = 20
local PICKER_GAP = 6
local BAR = 4
local TICK = 8
local SUMMARY_PAD = 8
local MIN_TRACK = 120
local TRACK_GAP = 10
local PROGRESS = Skin.warm(0.6)
local TILE = 28
local GAP_X = 6
local GAP_Y = 7
local FRESH_LINE = 2
local SECTION_PAD = 14
local HEADING = 21
local RECENT_ROW = 22
local RECENT_ICON = 16
local RECENT_LABEL = 14
local RECENT_SHORT = 320
local EMPTY_PAD = 18
local UNCAUGHT_ALPHA = 0.45
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

local view
local page
local core
local group = "where"
local show = "all"
local sectionFrames, tileFrames, recentRows = {}, {}, {}

local function item(itemId, fallback)
  local name, icon, quality = Skin.item(itemId)
  return name or fallback, icon or QUESTION_MARK, quality
end

local function colored(text, color)
  return Skin.hex(color) .. text .. "|r"
end

local function who(first)
  if first.own or not first.classFilename then return colored(first.who, TEXT) end
  local r, g, b = Skin.classColor(first.classFilename)
  return colored(first.who, { r, g, b })
end

local function line(text, color, wrap)
  color = color or MUTED
  GameTooltip:AddLine(text, color[1], color[2], color[3], wrap)
end

local function tileTooltip(frame)
  local t = frame.tile
  local tip = t.tooltip
  GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
  if t.named then
    local name, _, quality = item(t.itemId, t.name)
    line(name, quality or TEXT)
  else
    line(tip.unnamed, DIM)
  end
  if tip.note then line(tip.note, MUTED, true) end
  if tip.extra then line(tip.extra, MUTED, true) end
  if tip.first then
    local first = tip.first
    local by = tip.firstBy .. " " .. who(first)
    if not first.own and first.character and first.character ~= first.displayName then
      by = by .. colored(" (" .. first.character .. ")", MUTED)
    end
    line(by, TEXT)
    line(tip.when, MUTED)
    GameTooltip:AddDoubleLine(tip.crew, tostring(tip.count), MUTED[1], MUTED[2], MUTED[3], TEXT[1], TEXT[2], TEXT[3])
    if tip.also then line(tip.also, MUTED, true) end
  end
  if tip.none then line(tip.none, MUTED, true) end
  if tip.hint then line(tip.hint, DIM, true) end
  if tip.where then line(tip.where, MUTED, true) end
  GameTooltip:Show()
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function picture(parent, size)
  local frame = Skin.feedPicture(parent, size)
  frame.border = {}
  for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
    frame.border[#frame.border + 1] = Skin.edge(frame, side, Skin.BORDER, "OVERLAY")
  end
  frame.question = Skin.label(frame, "text", Skin.FAINT_MARK)
  frame.question:SetPoint("CENTER", 0, 0)
  frame.question:SetText("?")
  function frame:Draw(t)
    local _, icon, quality = item(t.itemId, t.name)
    local caught = t.caught
    self.picture:SetTexture(icon)
    self:FitPicture()
    self.picture:SetDesaturated(not caught)
    self.picture:SetAlpha(caught and 1 or UNCAUGHT_ALPHA)
    self.picture:SetShown(t.named)
    self.question:SetShown(not t.named)
    if caught then
      self.back:SetColorTexture(Skin.RAISED[1], Skin.RAISED[2], Skin.RAISED[3], 1)
    else
      local none = Skin.TILE_NONE
      self.back:SetColorTexture(none[1], none[2], none[3], none[4])
    end
    for _, edge in ipairs(self.border) do edge:SetShown(not caught) end
    self.edge:SetShown(caught and quality ~= nil)
    if quality then self.edge:SetColorTexture(quality[1], quality[2], quality[3], Skin.ITEM_EDGE_ALPHA) end
  end
  return frame
end

local function createTile()
  local frame = picture(view.content, TILE)
  frame:EnableMouse(true)
  local hover = frame:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(Skin.HOVER[1], Skin.HOVER[2], Skin.HOVER[3], Skin.HOVER[4])
  frame.fresh = frame:CreateTexture(nil, "ARTWORK")
  frame.fresh:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  frame.fresh:SetHeight(FRESH_LINE)
  frame.fresh:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -2)
  frame.fresh:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -2)
  frame:SetScript("OnEnter", tileTooltip)
  frame:SetScript("OnLeave", hideTooltip)
  return frame
end

local function createSection()
  local frame = CreateFrame("Frame", nil, view.content)
  frame.title = Skin.label(frame, "section", MUTED)
  frame.title:SetPoint("TOPLEFT", INSET, -SECTION_PAD)
  frame.count = Skin.label(frame, "small", MUTED)
  frame.count:SetPoint("LEFT", frame.title, "RIGHT", 7, 0)
  frame.rule = Skin.rule(frame)
  frame.sub = Skin.label(frame, "small", MUTED)
  frame.sub:SetWordWrap(true)
  return frame
end

local function redraw()
  if view and view:IsVisible() then CatchesTab.draw(page) end
end

local function showMenu(owner, menu, onPick)
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(menu.title)
    for _, option in ipairs(menu.options) do
      local label = option.label
      if option.count then label = label .. "  " .. colored(tostring(option.count), DIM) end
      root:CreateRadio(label, function() return option.picked end, function()
        onPick(option.id)
        redraw()
      end)
    end
    if menu.names then
      root:CreateDivider()
      -- WoW: a menu callback returning MenuResponse.Refresh keeps the menu open.
      root:CreateCheckbox(menu.names.label, function() return view.data.show.names.value end, function()
        core:setSetting("catchesNames", not view.data.show.names.value)
        redraw()
        return MenuResponse and MenuResponse.Refresh
      end)
    end
  end)
end

local function picker(kind, onClick)
  local button = CreateFrame("Button", nil, view.summary)
  button:SetHeight(SMALL_BUTTON)
  Skin.fill(button, Skin.SECONDARY)
  Skin.border(button, Skin.BORDER)
  Skin.fill(button, Skin.HOVER, "HIGHLIGHT")
  button.label = Skin.label(button, "text", TEXT)
  button.iconRoom = Skin.leadIcon(button, kind, MUTED)
  button:SetScript("OnClick", onClick)
  return button
end

local function setPicker(button, text)
  button.label:SetText(text)
  button:SetWidth(button.label:GetStringWidth() + button.iconRoom + 16)
end

local function createView()
  view = CreateFrame("Frame", nil, page.frame)
  view:SetAllPoints()

  view.summary = CreateFrame("Frame", nil, view)
  view.summary:SetPoint("TOPLEFT")
  view.summary:SetPoint("TOPRIGHT")
  view.summary.line = Skin.edge(view.summary, "BOTTOM", Skin.LINE)
  view.count = Skin.label(view.summary, "figure", TEXT)
  view.countOf = Skin.label(view.summary, "small", MUTED)
  view.countOf:SetPoint("BOTTOMLEFT", view.count, "BOTTOMRIGHT", 4, 2)
  view.show = picker("filter", function(self) showMenu(self, view.data.show, function(id) show = id end) end)
  view.group = picker("group", function(self) showMenu(self, view.data.group, function(id) group = id end) end)
  view.track = view.summary:CreateTexture(nil, "ARTWORK")
  view.track:SetColorTexture(Skin.TRACK[1], Skin.TRACK[2], Skin.TRACK[3], Skin.TRACK[4])
  view.track:SetHeight(BAR)
  view.fill = view.summary:CreateTexture(nil, "ARTWORK", nil, 1)
  view.fill:SetHeight(BAR)
  view.fill:SetPoint("LEFT", view.track, "LEFT")
  view.ticks = {}
  view.next = Skin.label(view.summary, "small", MUTED)

  view.recent = CreateFrame("Frame", nil, view)
  view.recent:SetPoint("BOTTOMLEFT")
  view.recent:SetPoint("BOTTOMRIGHT")
  Skin.fill(view.recent, Skin.SIDEBAR)
  Skin.edge(view.recent, "TOP", Skin.RULE)
  view.recent.label = Skin.sectionLabel(view.recent, INSET, -10, "TOPLEFT")

  view.scroller = page:scrollView()
  view.content = view.scroller.content

  view.message = CreateFrame("Frame", nil, view.content)
  view.message.title = Skin.label(view.message, "heading", TEXT)
  view.message.title:SetPoint("TOP", 0, -EMPTY_PAD)
  view.message.title:SetJustifyH("CENTER")
  view.message.text = Skin.label(view.message, "small", MUTED)
  view.message.text:SetPoint("TOP", view.message.title, "BOTTOM", 0, -4)
  view.message.text:SetJustifyH("CENTER")
  view.message.text:SetWordWrap(true)
  view.empty = ns.EmptyState.new(view.content)

  -- WoW: GameTooltip is shared with the rest of the UI and other addons.
  view:SetScript("OnHide", function()
    local owner = GameTooltip:GetOwner()
    if owner and owner.tile then GameTooltip:Hide() end
  end)
end

local function picked(menu)
  for _, option in ipairs(menu.options) do
    if option.picked then return option.label end
  end
  return menu.label
end

local function drawSummary(data, width)
  setPicker(view.group, data.group.label)
  setPicker(view.show, data.show.label)
  view.count:SetText(data.countOf and tostring(data.caught) or data.count)
  view.countOf:SetText(data.countOf or "")
  Skin.color(view.count, data.done and GOLD or TEXT)
  local countWidth = view.count:GetStringWidth() + (data.countOf and 4 + view.countOf:GetStringWidth() or 0)
  local pickers = view.group:GetWidth() + PICKER_GAP + view.show:GetWidth()
  local inner = width - 2 * INSET
  local oneLine = countWidth + 8 + pickers <= inner
  if not oneLine then
    setPicker(view.group, picked(data.group))
    setPicker(view.show, picked(data.show))
    pickers = view.group:GetWidth() + PICKER_GAP + view.show:GetWidth()
    oneLine = countWidth + 8 + pickers <= inner
  end
  view.count:ClearAllPoints()
  view.count:SetPoint("TOPLEFT", INSET, -SUMMARY_PAD)
  view.show:ClearAllPoints()
  local pickersY = oneLine and -SUMMARY_PAD or -SUMMARY_PAD - SMALL_BUTTON - 4
  view.show:SetPoint("TOPRIGHT", -INSET, pickersY)
  view.group:ClearAllPoints()
  view.group:SetPoint("RIGHT", view.show, "LEFT", -PICKER_GAP, 0)

  view.next:ClearAllPoints()
  view.next:SetText(data.next)
  local caption = view.next:GetUnboundedStringWidth()
  local inline = inner - caption - TRACK_GAP >= MIN_TRACK
  local trackWidth = inline and inner - caption - TRACK_GAP or inner
  local barY = pickersY - SMALL_BUTTON - 11
  view.track:ClearAllPoints()
  view.track:SetPoint("LEFT", view.summary, "TOPLEFT", INSET, barY)
  view.track:SetWidth(trackWidth)
  local color = data.done and GOLD or PROGRESS
  view.fill:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
  view.fill:SetWidth(math.max(1, trackWidth * data.fill))
  view.fill:SetShown(data.fill > 0)
  for i, at in ipairs(data.ticks) do
    local tick = view.ticks[i]
    if not tick then
      tick = view.summary:CreateTexture(nil, "ARTWORK", nil, 2)
      local mark = Skin.FAINT_MARK
      tick:SetColorTexture(mark[1], mark[2], mark[3], mark[4])
      tick:SetSize(1, TICK)
      view.ticks[i] = tick
    end
    tick:ClearAllPoints()
    tick:SetPoint("CENTER", view.track, "LEFT", math.floor(trackWidth * at), 0)
    tick:Show()
  end
  Skin.hideFrom(view.ticks, #data.ticks + 1)
  view.next:SetWidth(inline and caption or inner)
  local height = -barY + SUMMARY_PAD
  if inline then
    view.next:SetPoint("LEFT", view.track, "RIGHT", TRACK_GAP, 0)
    height = height + view.next:GetStringHeight() / 2
  else
    view.next:SetPoint("TOPLEFT", INSET, barY - TICK)
    height = height + TICK + view.next:GetStringHeight()
  end
  view.summary:SetHeight(height)
  return height
end

local function drawRecent(data, width, height)
  local max = height < RECENT_SHORT and 2 or 3
  local shown = math.min(max, #data.recent)
  if shown == 0 then
    view.recent:Hide()
    Skin.hideFrom(recentRows, 1)
    return 0
  end
  view.recent.label:SetText(data.recentTitle)
  local room = width - 2 * INSET - RECENT_ICON - 12
  local compact = false
  for i = 1, shown do
    local r = data.recent[i]
    local row = recentRows[i]
    if not row then
      row = CreateFrame("Frame", nil, view.recent)
      row:SetHeight(RECENT_ROW)
      row.picture = picture(row, RECENT_ICON)
      row.picture:SetPoint("LEFT", INSET, 0)
      row.when = Skin.label(row, "small", DIM)
      row.when:SetPoint("RIGHT", -INSET, 0)
      row.text = Skin.label(row, "text", TEXT)
      row.text:SetPoint("LEFT", row.picture, "RIGHT", 6, 0)
      row.text:SetPoint("RIGHT", row.when, "LEFT", -6, 0)
      row.text:SetWordWrap(false)
      row:EnableMouse(true)
      row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        line(self.text:GetText(), TEXT, true)
        line(self.details, MUTED, true)
        GameTooltip:Show()
      end)
      row:SetScript("OnLeave", hideTooltip)
      row:SetScript("OnHide", function(self)
        if GameTooltip:IsOwned(self) then hideTooltip() end
      end)
      recentRows[i] = row
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -7 - RECENT_LABEL - (i - 1) * RECENT_ROW)
    row:SetPoint("TOPRIGHT", 0, -7 - RECENT_LABEL - (i - 1) * RECENT_ROW)
    row.picture:Draw({ itemId = r.itemId, name = r.name, caught = true, named = true })
    local name, _, quality = item(r.itemId, r.name)
    row.text:SetText(who(r.first) .. " " .. r.caught .. " " .. colored(name, quality or TEXT))
    row.details = r.when
    row.when:SetText(r.when)
    if row.text:GetUnboundedStringWidth() + row.when:GetStringWidth() > room then compact = true end
    row:Show()
  end
  if compact then
    for i = 1, shown do recentRows[i].when:SetText(data.recent[i].first.since) end
  end
  Skin.hideFrom(recentRows, shown + 1)
  local stripHeight = 7 + RECENT_LABEL + shown * RECENT_ROW + 6
  view.recent:SetHeight(stripHeight)
  view.recent:Show()
  return stripHeight
end

local function drawMessage(message, width, y)
  if not message then
    view.message:Hide()
    return y
  end
  view.message:ClearAllPoints()
  view.message:SetPoint("TOPLEFT", 0, y)
  view.message:SetPoint("TOPRIGHT", 0, y)
  view.message.title:SetText(message.title)
  view.message.text:SetWidth(width - 4 * INSET)
  view.message.text:SetText(message.text)
  local height = EMPTY_PAD + view.message.title:GetStringHeight() + 4 + view.message.text:GetStringHeight() + 10
  view.message:SetHeight(height)
  view.message:Show()
  return y - height
end

local function drawEmpty(empty, width, y)
  if not empty then
    view.empty:Hide()
    return y
  end
  view.empty:Set(ns.EmptyState.view({ art = "catches", title = empty.title, text = empty.text },
    not core:setting("camp")))
  view.empty:ClearAllPoints()
  view.empty:SetPoint("TOPLEFT", 0, y - EMPTY_PAD)
  view.empty:Show()
  return y - EMPTY_PAD - view.empty:Layout(width) - EMPTY_PAD
end

local function drawSections(data, width)
  local y = drawEmpty(data.empty, width, drawMessage(data.filtered, width, 0))
  local columns = math.max(1, math.floor((width - 2 * INSET + GAP_X) / (TILE + GAP_X)))
  local tiles = 0
  for i, s in ipairs(data.sections) do
    local frame = sectionFrames[i] or createSection()
    sectionFrames[i] = frame
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", 0, y)
    frame:SetPoint("TOPRIGHT", 0, y)
    frame.title:SetText(s.title:upper())
    frame.count:SetText(s.count or "")
    frame.rule:ClearAllPoints()
    frame.rule:SetPoint("LEFT", s.count and frame.count or frame.title, "RIGHT", 8, 0)
    frame.rule:SetPoint("RIGHT", frame, "RIGHT", -INSET, 0)
    Skin.color(frame.count, s.done and Skin.WARM or s.got == 0 and DIM or TEXT)
    local top = SECTION_PAD + HEADING
    for j, t in ipairs(s.tiles) do
      tiles = tiles + 1
      local tile = tileFrames[tiles] or createTile()
      tileFrames[tiles] = tile
      tile.tile = t
      tile:Draw(t)
      tile.fresh:SetShown(t.fresh)
      local column, row = (j - 1) % columns, math.floor((j - 1) / columns)
      tile:ClearAllPoints()
      tile:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET + column * (TILE + GAP_X),
        y - top - row * (TILE + GAP_Y))
      tile:Show()
    end
    local rows = math.ceil(#s.tiles / columns)
    local height = top + rows * (TILE + GAP_Y)
    frame.sub:SetShown(s.sub ~= nil)
    if s.sub then
      frame.sub:ClearAllPoints()
      frame.sub:SetPoint("TOPLEFT", INSET, -height)
      frame.sub:SetWidth(width - 2 * INSET)
      frame.sub:SetText(s.sub)
      height = height + frame.sub:GetStringHeight() + 7
    end
    frame:SetHeight(height)
    frame:Show()
    y = y - height
  end
  Skin.hideFrom(sectionFrames, #data.sections + 1)
  Skin.hideFrom(tileFrames, tiles + 1)
  return -y + 6
end

function CatchesTab.draw(thePage)
  page, core = thePage, thePage.core
  if not view then createView() end
  local data = core:catchesTab(group, show)
  view.data = data
  local width, height = page.width, page.height

  local top = drawSummary(data, width)
  local bottom = drawRecent(data, width, height)
  view.scroller:Between(top, bottom)
  view.content:SetWidth(page.listWidth)
  view.scroller:Fit(drawSections(data, page.listWidth))

  local owner = GameTooltip:GetOwner()
  if owner and owner.tile and owner:GetParent() == view.content and owner:IsShown() and owner:IsMouseOver() then
    tileTooltip(owner)
  end
end
