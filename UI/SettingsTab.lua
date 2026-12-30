local _, ns = ...

local SettingsTab = {}
ns.SettingsTab = SettingsTab

local Skin = ns.Skin

local TEXT = Skin.TEXT
local MUTED = Skin.MUTED
local DIM = Skin.DIM
local ERROR = { 1, 0.42, 0.42 }

local INSET = 12
local TOP_GAP = 6
local SECTION = 26
local SECTION_GAP = 12
local ROW = 34
local ROW_PAD = 8
local CONTROL_GAP = 16
local HELP_GAP = 4
local SMALL_BUTTON = 20
local NAME_BOX = 160
local LOOK_MAX_WIDTH = 585
local LOOK_INSET = 4
local LOOK_MIN_CELL = 28
local LOOK_PREVIEW_COLUMNS = 5
local LOOK_COLUMNS = 8
local LOOK_NAME_HEIGHT = 22
local LOOK_SECTION_GAP = 6
local LOOK_ART_WIDTH = 30
local LOOK_ART_HEIGHT = 20
local LOOK_FEET = 8
local CHILD_INDENT = 14
local SELECTED = Skin.CHIP
local CODE_BOX = 110
local SLIDER = 120
local SLIDER_VALUE = 36
local ERROR_GAP = 6
local CHAT_BOX = 150
local CHAT_FIELD = 64
local PASSWORD_BOX = 110

local view, core
local back
local sections
local rows = {}
local nameRow, lookRow, codeRow, crewsRow, leaveRow, findRow, reportRow
local chatRow, chatEditRow, chatPasswordRow
local chatEditing, passwordShown = false, false

local function smallButton(parent, text, onClick)
  local button = Skin.button(parent, text, onClick)
  button:SetHeight(SMALL_BUTTON)
  button.label:SetFontObject(Skin.fonts.small)
  function button:SetText(value)
    self.label:SetText(value)
    self:SetWidth(math.max(56, self.label:GetStringWidth() + 20))
  end
  button:SetText(text)
  return button
end

local function sectionHeading(title)
  local heading = CreateFrame("Frame", nil, view.content)
  heading:SetHeight(SECTION)
  heading.label = Skin.sectionLabel(heading, 0, 0)
  heading.label:SetText(title:upper())
  local rule = Skin.rule(heading)
  rule:SetPoint("LEFT", heading.label, "RIGHT", 8, 0)
  rule:SetPoint("RIGHT")
  return heading
end

local function createRow(text, clickable)
  local row = CreateFrame(clickable and "Button" or "Frame", nil, view.content)
  if clickable then Skin.fill(row, Skin.HOVER, "HIGHLIGHT") end
  row.line = row:CreateTexture(nil, "BORDER")
  row.line:SetColorTexture(Skin.LINE[1], Skin.LINE[2], Skin.LINE[3], Skin.LINE[4])
  row.line:SetHeight(1)
  row.label = Skin.label(row, "body", TEXT)
  row.label:SetPoint("LEFT", INSET, 0)
  row.label:SetWordWrap(true)
  row.label:SetText(text)
  return row
end

local function placeControl(row, control)
  control:SetPoint("RIGHT", row, "RIGHT", -INSET, 0)
  row.control = control
end

local function dimLabel(row, on)
  Skin.color(row.label, on and TEXT or DIM)
end

local makers = {}

function makers.toggle(setting)
  local row = createRow(setting.label, true)
  local switch = Skin.switch(row)
  placeControl(row, switch)
  row:SetScript("OnClick", function()
    local on = not core:setting(setting.key)
    switch:SetOn(on, true)
    core:setSetting(setting.key, on)
  end)
  function row.draw(on) switch:SetOn(on) end
  function row.setEnabled(on)
    row:SetEnabled(on)
    switch:SetEnabled(on)
    dimLabel(row, on)
  end
  return row
end

function makers.choice(setting)
  local row = createRow(setting.label)
  local control = CreateFrame("Frame", nil, row)
  control:SetHeight(SMALL_BUTTON)
  Skin.border(control, Skin.BORDER)
  local cells, x = {}, 0
  for i, choice in ipairs(setting.choices) do
    local cell = CreateFrame("Button", nil, control)
    cell:SetHeight(SMALL_BUTTON)
    cell.chosen = Skin.fill(cell, SELECTED)
    Skin.fill(cell, Skin.HOVER, "HIGHLIGHT")
    cell.label = Skin.label(cell, "small", MUTED)
    cell.label:SetPoint("CENTER")
    cell.label:SetText(choice.label)
    cell:SetWidth(cell.label:GetStringWidth() + 18)
    cell:SetPoint("LEFT", x, 0)
    if i > 1 then Skin.edge(cell, "LEFT", Skin.BORDER) end
    cell:SetScript("OnClick", function() core:setSetting(setting.key, choice.key) end)
    cell.key = choice.key
    x = x + cell:GetWidth()
    cells[i] = cell
  end
  control:SetWidth(x)
  placeControl(row, control)
  function row.draw(value)
    for _, cell in ipairs(cells) do
      cell.chosen:SetShown(cell.key == value)
      Skin.color(cell.label, cell.key == value and Skin.WARM or MUTED)
    end
  end
  function row.setEnabled(on)
    control:SetAlpha(on and 1 or 0.4)
    for _, cell in ipairs(cells) do cell:SetEnabled(on) end
    dimLabel(row, on)
  end
  return row
end

function makers.sound(setting)
  local row = createRow(setting.label)
  local control = CreateFrame("Frame", nil, row)
  control:SetHeight(SMALL_BUTTON)
  local play = smallButton(control, "Play", function() ns.Toasts.play(core:setting(setting.key)) end)
  play:SetPoint("RIGHT")
  local picker = smallButton(control, "", function(owner)
    MenuUtil.CreateContextMenu(owner, function(_, root)
      for _, sound in ipairs(ns.Toasts.sounds()) do
        root:CreateRadio(sound.label, function() return core:setting(setting.key) == sound.key end, function()
          core:setSetting(setting.key, sound.key)
          ns.Toasts.play(sound.key)
        end)
      end
    end)
  end)
  picker:SetPoint("RIGHT", play, "LEFT", -6, 0)
  placeControl(row, control)
  function row.draw(value)
    picker:SetText(ns.Toasts.soundLabel(value))
    picker:SetWidth(math.max(120, picker:GetWidth()))
    control:SetWidth(picker:GetWidth() + 6 + play:GetWidth())
  end
  function row.setEnabled(on)
    picker:SetEnabled(on)
    play:SetEnabled(on)
    dimLabel(row, on)
  end
  return row
end

function makers.position(setting)
  local row = createRow(setting.label)
  local move = smallButton(row, setting.button, function()
    ns.Panel.hide()
    ns.Toasts.move(function() ns.Panel.show("settings") end)
  end)
  placeControl(row, move)
  function row.setEnabled(on)
    move:SetEnabled(on)
    dimLabel(row, on)
  end
  return row
end

function makers.panelPlace(setting)
  local row = createRow(setting.label)
  local reset = smallButton(row, setting.button, function() core:resetPanelPlace() end)
  placeControl(row, reset)
  function row.draw(place) reset:SetEnabled(place ~= nil) end
  return row
end

function makers.percent(setting)
  local row = createRow(setting.label)
  local control = CreateFrame("Frame", nil, row)
  control:SetSize(SLIDER + 8 + SLIDER_VALUE, 16)
  local slider = CreateFrame("Slider", nil, control)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(SLIDER, 16)
  slider:SetPoint("LEFT")
  slider:SetMinMaxValues(0, 100)
  slider:SetValueStep(5)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  local track = Skin.fill(slider, Skin.TRACK, "BACKGROUND")
  track:ClearAllPoints()
  track:SetPoint("LEFT")
  track:SetPoint("RIGHT")
  track:SetHeight(4)
  local thumb = slider:CreateTexture(nil, "OVERLAY")
  thumb:SetColorTexture(TEXT[1], TEXT[2], TEXT[3], 1)
  thumb:SetSize(6, 14)
  slider:SetThumbTexture(thumb)
  local fill = Skin.fill(slider, Skin.BAR, "ARTWORK")
  fill:ClearAllPoints()
  fill:SetPoint("LEFT", track, "LEFT")
  fill:SetPoint("RIGHT", thumb, "CENTER")
  fill:SetHeight(4)
  local value = Skin.label(control, "small", MUTED)
  value:SetPoint("RIGHT")
  value:SetJustifyH("RIGHT")
  slider:SetScript("OnValueChanged", function(_, percent, userInput)
    value:SetText(("%d%%"):format(percent))
    if userInput then core:setSetting(setting.key, percent) end
  end)
  placeControl(row, control)
  function row.draw(percent) slider:SetValue(percent) end
  function row.setEnabled(on)
    slider:SetEnabled(on)
    control:SetAlpha(on and 1 or 0.4)
    dimLabel(row, on)
  end
  return row
end

local function showName()
  nameRow.box.shown = ns.defaultDisplayName()
  nameRow.box:SetText(nameRow.box.shown)
  nameRow.error:SetText("")
end

local function nameFocusLost(box)
  if box.cancelled then
    box.cancelled = nil
    return showName()
  end
  if box:GetText() == box.shown then return end
  local ok, reason = core:setDisplayName(box:GetText())
  if ok then showName() else nameRow.error:SetText(ns.MESSAGES[reason]) end
end

local function previewChoice(grid, key, label)
  local item = grid.hovered
  grid.name:SetText(item and item.label or label)
  return item and item.key or key
end

local function previewLook(look)
  local hat = previewChoice(lookRow.hats, look.hat, look.hatLabel)
  local pet = previewChoice(lookRow.pets, look.pet, look.petLabel)
  local own = lookRow.own
  if own and own.classFilename then
    lookRow.preview:SetClass(own.classFilename, { hat = hat, pet = pet, race = own.race, sex = own.sex })
  else
    lookRow.preview:Hide()
  end
end

local function hoverChoice(grid, item)
  grid.hovered = item
  previewLook(core:look())
end

local function lookGrid(control, title, items, makeArt, choose)
  local grid = CreateFrame("Frame", nil, control)
  local caption = Skin.label(control, "small", MUTED)
  caption:SetText(title)
  caption:SetPoint("BOTTOMLEFT", grid, "TOPLEFT", 0, 4)
  grid.name = Skin.label(control, "small", Skin.WARM)
  grid.name:SetPoint("LEFT", caption, "RIGHT", 6, 0)
  grid:SetScript("OnHide", function() grid.hovered = nil end)
  grid.cells = {}
  for i, item in ipairs(items) do
    local cell = CreateFrame("Button", nil, grid)
    cell.edges = Skin.border(cell, Skin.BORDER)
    cell.chosen = Skin.fill(cell, SELECTED)
    Skin.fill(cell, Skin.HOVER, "HIGHLIGHT")
    cell.art = makeArt(cell)
    cell.art:SetAllPoints()
    if item.key == "none" then
      local none = Skin.label(cell, "tiny", MUTED)
      none:SetText(item.label)
      none:SetPoint("CENTER")
    end
    cell.key = item.key
    cell:SetScript("OnClick", function() choose(item.key) end)
    cell:SetScript("OnEnter", function() hoverChoice(grid, item) end)
    cell:SetScript("OnLeave", function() hoverChoice(grid, nil) end)
    grid.cells[i] = cell
  end
  return grid
end

local function createLook()
  local row = createRow("Look")
  local control = CreateFrame("Frame", nil, row)
  row.hats = lookGrid(control, "Head", ns.Core.HATS, ns.CampScene.hat, function(key) core:setLook({ hat = key }) end)
  row.hats:SetPoint("TOPRIGHT", 0, -LOOK_NAME_HEIGHT)
  row.pets = lookGrid(control, "Pet", ns.Core.PETS, ns.CampScene.pet, function(key) core:setLook({ pet = key }) end)
  row.pets:SetPoint("TOPRIGHT", row.hats, "BOTTOMRIGHT", 0, -LOOK_NAME_HEIGHT - LOOK_SECTION_GAP)
  row.label:ClearAllPoints()
  row.preview = ns.CampScene.figure(control)
  row.control = control
  control:SetPoint("CENTER")
  return row
end

local function sizeGrid(grid, pitch)
  local gap = math.min(3, pitch - LOOK_MIN_CELL)
  local rowsNeeded = math.ceil(#grid.cells / LOOK_COLUMNS)
  grid:SetSize(LOOK_COLUMNS * pitch - gap, rowsNeeded * pitch - gap)
  for i, cell in ipairs(grid.cells) do
    cell:SetSize(pitch - gap, pitch - gap)
    cell:SetPoint("TOPLEFT", (i - 1) % LOOK_COLUMNS * pitch, -math.floor((i - 1) / LOOK_COLUMNS) * pitch)
  end
end

local function sizeLook(row, width)
  local room = math.min(LOOK_MAX_WIDTH, width - 2 * LOOK_INSET)
  local pitch = math.max(LOOK_MIN_CELL + 1, math.floor(room / (LOOK_COLUMNS + LOOK_PREVIEW_COLUMNS)))
  sizeGrid(row.hats, pitch)
  sizeGrid(row.pets, pitch)
  local height = row.hats:GetHeight() + row.pets:GetHeight() + 2 * LOOK_NAME_HEIGHT + LOOK_SECTION_GAP
  row.control:SetSize(room, height)
  local stageWidth = room - row.hats:GetWidth()
  local target = math.min(stageWidth / LOOK_ART_WIDTH, (height - LOOK_NAME_HEIGHT) / LOOK_ART_HEIGHT)
  local unit = ns.CampScene.fitUnit(row.preview, target)
  row.label:SetPoint("TOP", row.control, "TOPLEFT", stageWidth / 2, -2)
  row.preview:SetTarget(unit)
  row.preview:SetPoint("BOTTOM", row.control, "LEFT", stageWidth / 2, -LOOK_NAME_HEIGHT / 2 - LOOK_FEET * unit)
end

local function ownRow()
  for _, row in ipairs(core:rows()) do
    if row.own then return row end
  end
end

local function drawGrid(grid, chosen, setArt)
  for _, cell in ipairs(grid.cells) do
    setArt(cell.art, cell.key)
    local selected = cell.key == (chosen or "none")
    cell.chosen:SetShown(selected)
    local edgeColor = selected and Skin.WARM or Skin.BORDER
    for _, edge in ipairs(cell.edges) do edge:SetColorTexture(unpack(edgeColor)) end
  end
end

local function drawLook(width)
  sizeLook(lookRow, width)
  local look = core:look()
  drawGrid(lookRow.hats, look.hat, function(art, key) art:SetHat(key) end)
  drawGrid(lookRow.pets, look.pet, function(art, key) art:SetPet(key) end)
  lookRow.own = ownRow()
  previewLook(look)
end

-- WoW: addons can't copy to the clipboard.
local function copyBox(parent, width)
  local box = Skin.editBox(parent, width)
  box:SetJustifyH("CENTER")
  box:SetHighlightColor(1, 1, 1, 0.15)
  box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(self.shown or "")
      self:HighlightText()
    end
  end)
  return box
end

local function createYou()
  nameRow = createRow("Display name")
  local box = Skin.editBox(nameRow, NAME_BOX)
  box:SetMaxLetters(16)
  box:SetScript("OnEnterPressed", box.ClearFocus)
  box:SetScript("OnEscapePressed", function(self)
    self.cancelled = true
    self:ClearFocus()
  end)
  box:SetScript("OnEditFocusLost", nameFocusLost)
  nameRow.box = box
  placeControl(nameRow, box)
  nameRow.error = Skin.label(nameRow, "small", ERROR)
  nameRow.error:SetJustifyH("RIGHT")

  lookRow = createLook()

  codeRow = createRow("Crew code")
  local code = copyBox(codeRow, CODE_BOX)
  codeRow.box = code
  placeControl(codeRow, code)

  return { heading = sectionHeading("You"), rows = { nameRow, lookRow, codeRow } }
end

local function createLeave()
  crewsRow = createRow("Your Crews")
  placeControl(crewsRow, smallButton(crewsRow, "Crew menu", function(self) ns.CrewMenu.show(self) end))
  leaveRow = createRow("Leave your Crew")
  placeControl(leaveRow, smallButton(leaveRow, "Leave Crew", ns.confirmLeave))
  return crewsRow, leaveRow
end

local function confirmDeleteDiary()
  ns.Dialog.show({
    title = "Delete Diary",
    text = "Delete the Diary of every Crew on this computer? It can't be brought back. "
      .. "To keep a copy, open Our story and save a backup first.",
    accept = "Delete Diary",
    onAccept = function() core:deleteDiary() end,
  })
end

local function createDiaryRows()
  local import = createRow("Import a backup from bffcamp.com")
  placeControl(import, smallButton(import, "Import a backup", ns.ImportBackup.show))
  local row = createRow("Delete the Diary of every Crew")
  placeControl(row, smallButton(row, "Delete Diary", confirmDeleteDiary))
  return import, row
end
local extras = { paused = createLeave, diary = createDiaryRows }

local FIND_HELP = {
  "Sometimes the game breaks BFF's hidden channel, and your Crew moves on to a new one. "
    .. "Anyone offline then can end up behind on the old one.",
  "BFF looks for missing friends by itself: a minute after you log in if you're alone, and every 10 minutes after that. "
    .. "Press Find them to do it now, while a friend you can't see is online.",
  "Find them and BFF's first try after you log in go to up to 4 Characters each friend played lately, later ones only to the last. "
    .. "If a friend is on another one, ask them to press Find them too.",
}
local REPORT_HELP = {
  "Opens a report to copy into a CurseForge comment or Discord. It's the same as /bff report.",
}

local function helpRow(text, help)
  local row = createRow(text)
  row.help = Skin.helpIcon(row, text, help)
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self) self.help.show(self.help) end)
  row:SetScript("OnLeave", function(self) self.help.hide() end)
  return row
end

local function createTroubleshooting()
  findRow = helpRow("Friends online but not showing?", FIND_HELP)
  placeControl(findRow, smallButton(findRow, "Find them", ns.searchForCrew))
  reportRow = helpRow("Something else wrong?", REPORT_HELP)
  local report = smallButton(reportRow, "Bug report", function() ns.Report.show() end)
  report:SetWidth(report:GetWidth() + Skin.leadIcon(report, "bug"))
  placeControl(reportRow, report)
  return { heading = sectionHeading("Troubleshooting"), rows = { findRow, reportRow } }
end

local function confirmCrewChat(question, apply, clearing)
  local chat = core:crewChat()
  if not chat then return end
  ns.Dialog.show({
    title = "Crew Chat",
    text = question .. "\n\n" .. chat.confirm,
    accept = clearing and "Clear" or "Confirm",
    primary = not clearing,
    onAccept = apply,
  })
end

local function crewChatFailed(reason)
  chatEditRow.error:SetText(ns.MESSAGES[reason] or "")
  ns.Panel.refresh()
end

local function resetCrewChatEdit()
  chatEditing = false
  chatEditRow.name:ClearFocus()
  chatEditRow.password:ClearFocus()
  chatEditRow.error:SetText("")
end

local function closeCrewChatEdit()
  resetCrewChatEdit()
  ns.Panel.refresh()
end

local function saveCrewChat()
  local name, password = chatEditRow.name:GetText(), chatEditRow.password:GetText()
  local write, reason = core:checkCrewChat(name, password)
  if not write then return crewChatFailed(reason) end
  chatEditRow.error:SetText("")
  confirmCrewChat(("Set the Crew chat to %s?"):format(write.name), function()
    local ok, failed = core:setCrewChat(name, password)
    if ok then closeCrewChatEdit() else crewChatFailed(failed) end
  end)
end

local function editCrewChat()
  local chat = core:crewChat()
  chatEditing = true
  chatEditRow.name:SetText(chat.name or "")
  chatEditRow.password:SetText(chat.password or "")
  chatEditRow.error:SetText("")
  ns.Panel.refresh()
  chatEditRow.name:SetFocus()
end

local function clearCrewChat()
  confirmCrewChat("Clear the Crew chat?", function() core:clearCrewChat() end, true)
end

local function chatField(form, label, maxLetters)
  local box = Skin.editBox(form, CHAT_BOX)
  box:SetMaxLetters(maxLetters)
  box:SetScript("OnEscapePressed", closeCrewChatEdit)
  box.label = Skin.label(form, "small", MUTED)
  box.label:SetPoint("RIGHT", box, "LEFT", -8, 0)
  box.label:SetText(label)
  return box
end

local function createCrewChatEdit()
  chatEditRow = createRow("Pick a channel name, and a password if you want one")
  local form = CreateFrame("Frame", nil, chatEditRow)
  form:SetSize(CHAT_FIELD + CHAT_BOX, 2 * 24 + SMALL_BUTTON + 8)
  local name = chatField(form, "Name", ns.Core.CREW_CHAT_MAX_NAME)
  name:SetPoint("TOPRIGHT")
  local password = chatField(form, "Password", ns.Core.CREW_CHAT_MAX_PASSWORD)
  password:SetPoint("TOPRIGHT", name, "BOTTOMRIGHT", 0, -4)
  name:SetScript("OnEnterPressed", function() password:SetFocus() end)
  name:SetScript("OnTabPressed", function() password:SetFocus() end)
  password:SetScript("OnEnterPressed", saveCrewChat)
  password:SetScript("OnTabPressed", function() name:SetFocus() end)
  local save = smallButton(form, "Save", saveCrewChat)
  save:SetPoint("BOTTOMRIGHT")
  local cancel = smallButton(form, "Cancel", closeCrewChatEdit)
  cancel:SetPoint("RIGHT", save, "LEFT", -6, 0)
  chatEditRow.name, chatEditRow.password = name, password
  placeControl(chatEditRow, form)
  chatEditRow.error = Skin.label(chatEditRow, "small", ERROR)
  chatEditRow.error:SetJustifyH("RIGHT")
end

local function createCrewChatPassword()
  chatPasswordRow = createRow("Crew chat password")
  local control = CreateFrame("Frame", nil, chatPasswordRow)
  local show = smallButton(control, "Show", function()
    passwordShown = not passwordShown
    ns.Panel.refresh()
  end)
  show:SetPoint("RIGHT")
  local box = copyBox(control, PASSWORD_BOX)
  box:SetPoint("RIGHT", show, "LEFT", -6, 0)
  control:SetSize(PASSWORD_BOX + 6 + show:GetWidth(), 24)
  chatPasswordRow.show, chatPasswordRow.box = show, box
  placeControl(chatPasswordRow, control)
end

local function createCrewChat()
  chatRow = createRow("")
  local control = CreateFrame("Frame", nil, chatRow)
  control:SetHeight(SMALL_BUTTON)
  chatRow.clear = smallButton(control, "Clear", clearCrewChat)
  chatRow.clear:SetPoint("RIGHT")
  chatRow.edit = smallButton(control, "Change", editCrewChat)
  placeControl(chatRow, control)
  chatRow.error = Skin.label(chatRow, "small", ERROR)
  createCrewChatEdit()
  createCrewChatPassword()
  return chatRow, chatEditRow, chatPasswordRow
end
local extrasBefore = { crewChat = createCrewChat }

local function chatLabel(chat)
  if chat.name then
    local number = ns.CrewChatChannel.number(chat.name)
    local shown = number and ("%s (/%d)"):format(chat.name, number) or chat.name
    return ("Crew chat: %s · %s"):format(shown, chat.setText)
  end
  if chat.setText then return ("No Crew chat · %s"):format(chat.setText) end
  return "No Crew chat yet. Set one up for the Crew to talk in."
end

local function drawCrewChat(crew)
  local chat = crew and core:crewChat()
  if not chat then
    chatEditing, passwordShown = false, false
    chatRow:Hide()
    chatEditRow:Hide()
    chatPasswordRow:Hide()
    return
  end
  chatRow.label:SetText(chatLabel(chat))
  chatRow.error:SetText(chat.problem or "")
  chatRow.edit:SetText(chat.name and "Change" or "Set up")
  chatRow.clear:SetShown(chat.name ~= nil)
  chatRow.edit:ClearAllPoints()
  if chat.name then
    chatRow.edit:SetPoint("RIGHT", chatRow.clear, "LEFT", -6, 0)
    chatRow.control:SetWidth(chatRow.edit:GetWidth() + 6 + chatRow.clear:GetWidth())
  else
    chatRow.edit:SetPoint("RIGHT")
    chatRow.control:SetWidth(chatRow.edit:GetWidth())
  end
  chatRow.edit:SetEnabled(not chatEditing)
  chatRow:Show()
  chatEditRow:SetShown(chatEditing)
  local password = chat.password
  chatPasswordRow:SetShown(password ~= nil and not chatEditing)
  local box = chatPasswordRow.box
  box.shown = password
  box:SetShown(passwordShown)
  if not box:HasFocus() then box:SetText(password or "") end
  chatPasswordRow.show:SetText(passwordShown and "Hide" or "Show")
end

local function addExtras(list, make)
  if not make then return end
  for _, extra in ipairs({ make() }) do list[#list + 1] = extra end
end

local function create()
  back = smallButton(view.content, "Back", function() ns.Panel.show("roster") end)
  sections = { createYou() }
  for _, section in ipairs(core:settings()) do
    local list = {}
    for _, setting in ipairs(section.settings) do
      addExtras(list, extrasBefore[setting.key])
      local row = makers[setting.kind](setting)
      row.key, row.kind, row.needs, row.section = setting.key, setting.kind, setting.needs, section.title
      rows[setting.key] = row
      list[#list + 1] = row
      addExtras(list, extras[setting.key])
    end
    sections[#sections + 1] = { heading = sectionHeading(section.title), rows = list }
  end
  sections[#sections + 1] = createTroubleshooting()
end

local function enabled(row, values, crew)
  if row.needs and not values[row.needs] then return false end
  if row.kind ~= "toggle" and row.section == rows.toasts.section and not values.toasts then return false end
  if row.key == "paused" then return crew ~= nil end
  return true
end

local function hasError(row)
  return row.error and (row.error:GetText() or "") ~= ""
end

local function placeRow(row, y, first, width)
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", view.content, "TOPLEFT", 0, y)
  row:SetWidth(width)
  row.line:SetShown(not first)
  local helpWidth = row.help and row.help:GetWidth() + HELP_GAP or 0
  local nested = row.needs and rows[row.needs].section == row.section
  local left = INSET + (nested and CHILD_INDENT or 0)
  row.line:ClearAllPoints()
  row.line:SetPoint("TOPLEFT", left, 0)
  row.line:SetPoint("TOPRIGHT", -INSET, 0)
  local height = math.max(ROW, row.control:GetHeight() + 2 * ROW_PAD)
  if row ~= lookRow then
    local labelWidth = width - left - INSET - row.control:GetWidth() - CONTROL_GAP - helpWidth
    row.label:SetWidth(math.max(1, labelWidth))
    height = math.max(height, row.label:GetStringHeight() + 2 * ROW_PAD)
    row.label:ClearAllPoints()
    row.label:SetPoint("LEFT", row, "TOPLEFT", left, -height / 2)
    row.control:ClearAllPoints()
    row.control:SetPoint("RIGHT", row, "TOPRIGHT", -INSET, -height / 2)
  end
  if row.help then
    row.help:ClearAllPoints()
    local textWidth = math.min(row.label:GetStringWidth(), row.label:GetWidth())
    row.help:SetPoint("LEFT", row.label, "LEFT", textWidth + HELP_GAP, 0)
  end
  if hasError(row) then
    row.error:ClearAllPoints()
    row.error:SetPoint("TOPLEFT", row, "TOPLEFT", INSET, -(height - ROW_PAD + ERROR_GAP))
    row.error:SetWidth(width - 2 * INSET)
    height = height + ERROR_GAP + row.error:GetStringHeight()
  end
  row:SetHeight(height)
  row:Show()
  return y - height
end

function SettingsTab.draw(page)
  view, core = page:scrollView(), page.core
  if not sections then create() end
  local crew = core:crew()
  local width = page.listWidth

  local values, hidden = {}, {}
  for _, section in ipairs(core:settings()) do
    for _, setting in ipairs(section.settings) do
      values[setting.key] = setting.value
      hidden[setting.key] = setting.hidden
    end
  end
  for key, row in pairs(rows) do
    if row.draw then row.draw(values[key]) end
    if row.setEnabled then row.setEnabled(enabled(row, values, crew)) end
    row:SetShown(not hidden[key])
  end

  local box = nameRow.box
  if not box:HasFocus() and not hasError(nameRow) then showName() end
  drawLook(width)
  if crew and not codeRow.box:HasFocus() then
    codeRow.box.shown = crew.code
    codeRow.box:SetText(crew.code)
  end
  codeRow:SetShown(crew ~= nil)
  leaveRow:SetShown(crew ~= nil and not crew.leaving)
  findRow:SetShown(crew ~= nil and not crew.leaving and not core:isPaused())
  crewsRow:SetShown(core:crews().menu == true)
  drawCrewChat(crew)

  local y = -INSET
  back:SetShown(crew == nil)
  if not crew then
    back:ClearAllPoints()
    back:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET, y)
    y = y - SMALL_BUTTON - TOP_GAP
  end
  for i, section in ipairs(sections) do
    if i > 1 then y = y - SECTION_GAP end
    local heading = section.heading
    heading:ClearAllPoints()
    heading:SetPoint("TOPLEFT", view.content, "TOPLEFT", INSET - 4, y)
    heading:SetPoint("RIGHT", view.content, "RIGHT", -INSET, 0)
    y = y - SECTION
    local first = true
    for _, row in ipairs(section.rows) do
      if row:IsShown() then
        y = placeRow(row, y, first, width)
        first = false
      end
    end
  end
  view:Fit(-y + INSET)
end

function SettingsTab.leave()
  if not nameRow then return end
  nameRow.box:ClearFocus()
  nameRow.error:SetText("")
  passwordShown = false
  resetCrewChatEdit()
end
