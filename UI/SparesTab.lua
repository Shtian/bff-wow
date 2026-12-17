local _, ns = ...

local SparesTab = {}
ns.SparesTab = SparesTab

local Skin = ns.Skin

local INSET = 12
local SMALL_BUTTON = 22
local SPARE_ROW = 46
local SPARE_ICON = 30
local SPARE_BUTTON = 66
local BUTTON_GAP = 6
local STACK_BELOW = 420
local TEXT_GAP = 10
local ROW_PAD = 8
local SPARE_SECTION = 28
local DROP = "Drop an item from your bags to share it"
local HOW = "Or type /bff spares add and Shift-click the item."
local MAIL = "Mail the item to the winner first, then click Give to let the Crew know."
local EMPTY = { art = "spares", title = "The crate is empty",
  text = "Got something your Crew could use? Drag it from your bags to the drop area below." }
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

local GOLD = Skin.GOLD
local MUTED = Skin.MUTED

local core
local page
local view

StaticPopupDialogs.BFF_GIVE_SPARE = {
  text = "Give %s to %s? Do this once you've mailed it: BFF only tells the Crew.",
  button1 = YES,
  button2 = NO,
  OnAccept = function(_, data)
    local ok, reason = core:giveSpare(data.id, data.winner)
    if not ok then ns.say(ns.MESSAGES[reason]) end
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
}

local function place(line, y)
  line:ClearAllPoints()
  line:SetPoint("TOPLEFT", view.content, "TOPLEFT", 0, y)
  line:SetPoint("TOPRIGHT", view.content, "TOPRIGHT", 0, y)
end

-- WoW: dropping an item from the cursor may arrive as OnReceiveDrag or
-- as OnClick.
local function onDrop()
  if not GetCursorInfo() then return end
  ns.sayPosted(ns.Bags.postFromCursor(core))
end

local function createDrop(parent)
  local drop = CreateFrame("Button", nil, parent)
  Skin.fill(drop, Skin.CHIP_HOVER)
  Skin.border(drop)
  Skin.fill(drop, Skin.HOVER, "HIGHLIGHT")
  drop.plus = Skin.label(drop, "figure", MUTED)
  drop.plus:SetPoint("LEFT", 10, 0)
  drop.plus:SetWidth(SPARE_ICON)
  drop.plus:SetJustifyH("CENTER")
  drop.plus:SetText("+")
  drop.label = Skin.label(drop, "text")
  drop.label:SetPoint("TOPLEFT", SPARE_ICON + 16, -ROW_PAD)
  drop.label:SetWordWrap(true)
  drop.label:SetText(DROP)
  drop.how = Skin.label(drop, "small", MUTED)
  drop.how:SetPoint("TOPLEFT", drop.label, "BOTTOMLEFT", 0, -3)
  drop.how:SetWordWrap(true)
  drop.how:SetText(HOW)
  drop:SetScript("OnReceiveDrag", onDrop)
  drop:SetScript("OnClick", onDrop)
  return drop
end

local function createView()
  view = page:scrollView()
  view.headings = {}
  view.rows = {}
  view.mail = Skin.label(view.content, "small", MUTED)
  view.mail:SetWordWrap(true)
  view.mail:SetText(MAIL)
  view.drop = createDrop(view.content)
  view.empty = ns.EmptyState.new(view.content)
end

local function heading(index)
  local item = view.headings[index]
  if item then return item end
  item = CreateFrame("Frame", nil, view.content)
  item:SetHeight(SPARE_SECTION)
  item.label = Skin.sectionLabel(item, INSET, -2)
  item.count = Skin.label(item, "small", MUTED)
  item.count:SetPoint("RIGHT", -INSET, -2)
  item.line = Skin.rule(item)
  item.line:SetPoint("LEFT", item.label, "RIGHT", 8, 0)
  item.line:SetPoint("RIGHT", item.count, "LEFT", -8, 0)
  view.headings[index] = item
  return item
end

local function showItemTooltip(row)
  if not row.data then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  GameTooltip:SetHyperlink(row.data.item)
  GameTooltip:Show()
end

local function hideTooltip()
  GameTooltip:Hide()
end

local function claim(data, guid)
  local ok, reason = core:claimSpare(data.ownerId, data.id, guid)
  if not ok then ns.say(ns.MESSAGES[reason]) end
end

local function showClaimMenu(owner, data)
  local claimFor = view.claimFor
  if not claimFor or #claimFor == 0 then return end
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle("Claim it for")
    for _, character in ipairs(claimFor) do
      root:CreateButton(character.label, function() claim(data, character.guid) end)
    end
  end)
end

local function onPrimary(button, mouse)
  local row = button:GetParent()
  local data = row.data
  if not data then return end
  if row.yours then
    StaticPopup_Show("BFF_GIVE_SPARE", data.link or "it",
      data.winner and ("%s (%s)"):format(data.winner.name, data.winner.character) or "?",
      { id = data.id, winner = data.winner and data.winner.memberId })
  elseif mouse == "RightButton" then
    showClaimMenu(button, data)
  else
    claim(data)
  end
end

local function onSecondary(button)
  local row = button:GetParent()
  local data = row.data
  if not data then return end
  local ok, reason
  if row.yours then
    ok, reason = core:withdrawSpare(data.id)
  else
    ok, reason = core:withdrawClaim(data.ownerId, data.id)
  end
  if not ok then ns.say(ns.MESSAGES[reason]) end
end

local function createRow()
  local row = CreateFrame("Button", nil, view.content)
  Skin.fill(row, Skin.HOVER, "HIGHLIGHT")
  row:SetScript("OnClick", function(self)
    local insertLink = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
    if self.data and self.data.link and insertLink and IsModifiedClick("CHATLINK") then insertLink(self.data.link) end
  end)
  row:SetScript("OnEnter", showItemTooltip)
  row:SetScript("OnLeave", hideTooltip)

  row.icon = Skin.feedPicture(row, SPARE_ICON)
  row.icon:SetPoint("LEFT", INSET, 0)

  row.primary = Skin.button(row, "Claim", onPrimary, true)
  row.primary:SetSize(SPARE_BUTTON, SMALL_BUTTON)
  row.primary:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row.primary:HookScript("OnEnter", function(self)
    if row.yours or not view.claimFor or #view.claimFor < 2 then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Right-click to claim for another character")
    GameTooltip:Show()
  end)
  row.primary:HookScript("OnLeave", hideTooltip)
  row.secondary = Skin.button(row, "Withdraw", onSecondary)
  row.secondary:SetSize(SPARE_BUTTON, SMALL_BUTTON)

  row.item = Skin.label(row, "body")
  row.item:SetWordWrap(true)
  row.level = Skin.badge(row)
  row.info = Skin.label(row, "small", MUTED)
  row.info:SetPoint("TOPLEFT", row.item, "BOTTOMLEFT", 0, -3)
  row.info:SetWordWrap(true)
  view.rows[#view.rows + 1] = row
  return row
end

local function placeButtons(row, primary, secondary)
  row.primary:SetShown(primary ~= nil)
  row.secondary:SetShown(secondary ~= nil)
  row.primary:ClearAllPoints()
  row.secondary:ClearAllPoints()
  if primary then row.primary:SetText(primary) end
  if secondary then row.secondary:SetText(secondary) end
  if not primary and not secondary then return 0, 0 end
  if primary and secondary and page.listWidth < STACK_BELOW then
    row.primary:SetPoint("BOTTOMRIGHT", row, "RIGHT", -INSET, 2)
    row.secondary:SetPoint("TOPRIGHT", row, "RIGHT", -INSET, -2)
    return SPARE_BUTTON, 2 * SMALL_BUTTON + 4
  end
  row.primary:SetPoint("RIGHT", -INSET, 0)
  if primary and secondary then
    row.secondary:SetPoint("RIGHT", row.primary, "LEFT", -BUTTON_GAP, 0)
    return 2 * SPARE_BUTTON + BUTTON_GAP, SMALL_BUTTON
  end
  row.secondary:SetPoint("RIGHT", -INSET, 0)
  return SPARE_BUTTON, SMALL_BUTTON
end

local function drawRow(row, data, yours)
  row.data, row.yours = data, yours
  local look = Skin.itemLook(data.item)
  row.icon:SetPicture(look.icon or QUESTION_MARK, look.edge or false)
  local buttons, buttonHeight = placeButtons(row, data.primary and data.primary.label,
    data.secondary and data.secondary.label)
  local width = page.listWidth - 2 * INSET - SPARE_ICON - TEXT_GAP - buttons
  if buttons > 0 then width = width - TEXT_GAP end
  row.level:SetShown(data.level > 0)
  row.level:SetText(data.level)
  row.item:SetText(look.text or data.link or "Loading...")
  local levelWidth = data.level > 0 and row.level:GetWidth() + 6 or 0
  row.item:SetWidth(math.min(row.item:GetUnboundedStringWidth() + 1, width - levelWidth))
  row.level:ClearAllPoints()
  row.level:SetPoint("TOPLEFT", row.item, "TOPRIGHT", 6, 0)
  row.info:SetWidth(width)
  row.info:SetText(data.info)
  Skin.color(row.info, data.highlight and GOLD or MUTED)
  local textHeight = row.item:GetStringHeight() + 3 + row.info:GetStringHeight()
  local height = math.max(SPARE_ROW, textHeight + 2 * ROW_PAD, buttonHeight + 12)
  row:SetHeight(height)
  row.item:ClearAllPoints()
  row.item:SetPoint("TOPLEFT", INSET + SPARE_ICON + TEXT_GAP, -math.floor((height - textHeight) / 2))
  if data.primary then row.primary:SetEnabled(data.primary.enabled) end
  row:SetAlpha(data.dimmed and (yours and 0.7 or 0.6) or 1)
  row:Show()
end

function SparesTab.draw(thePage)
  page, core = thePage, thePage.core
  if not view then createView() end
  local spares = core:spares()
  view.claimFor = spares.claimFor
  local y, headings, rows = -4, 0, 0
  local function addHeading(text, count)
    headings = headings + 1
    local item = heading(headings)
    place(item, y)
    item.label:SetText(text)
    item.count:SetText(count)
    item:Show()
    y = y - SPARE_SECTION
  end
  local function list(data, yours)
    for _, item in ipairs(data) do
      rows = rows + 1
      local row = view.rows[rows] or createRow()
      place(row, y)
      drawRow(row, item, yours)
      y = y - row:GetHeight()
    end
  end

  addHeading("FROM THE CREW", ("%d of %d Claims"):format(spares.claims, spares.maxClaims))
  view.empty:SetShown(#spares.crew == 0)
  if #spares.crew == 0 then
    view.empty:Set(ns.EmptyState.view(EMPTY, not core:setting("camp")))
    view.empty:ClearAllPoints()
    view.empty:SetPoint("TOPLEFT", view.content, "TOPLEFT", 0, y - 10)
    y = y - 10 - view.empty:Layout(page.listWidth) - 16
  end
  list(spares.crew, false)
  y = y - 6
  addHeading("YOURS", ("%d of %d up"):format(spares.open, spares.maxOpen))
  local width = page.listWidth - 2 * INSET
  local drop = view.drop
  drop:ClearAllPoints()
  drop:SetPoint("TOPLEFT", INSET, y - 5)
  drop:SetWidth(width)
  drop.label:SetWidth(width - SPARE_ICON - 26)
  drop.how:SetWidth(drop.label:GetWidth())
  drop:SetHeight(2 * ROW_PAD + drop.label:GetStringHeight() + 3 + drop.how:GetStringHeight())
  y = y - drop:GetHeight() - 10
  list(spares.yours, true)
  view.mail:SetShown(spares.open > 0)
  if spares.open > 0 then
    view.mail:ClearAllPoints()
    view.mail:SetPoint("TOPLEFT", INSET, y - 6)
    view.mail:SetWidth(width)
    y = y - view.mail:GetStringHeight() - 12
  end

  Skin.hideFrom(view.headings, headings + 1)
  Skin.hideFrom(view.rows, rows + 1)
  view:Fit(-y + 6)
  if spares.unseen > 0 then core:sparesSeen() end
end
