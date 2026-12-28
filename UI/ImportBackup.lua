local _, ns = ...
local Skin = ns.Skin
local ImportBackup = {}
ns.ImportBackup = ImportBackup

local WIDTH, INSET = 366, 14
local INNER = WIDTH - 2 * INSET
local BUTTON_HEIGHT = 24
local ERROR = { 1, 0.42, 0.42 }
local LINE_INDENT, LINE_GAP = 16, 6
-- WoW: a box takes pasted text one character at a time, and each takes longer the more the box
-- already holds. 100,000 characters stopped the game for 13 seconds, and 0.7 in a box this short.
local SHORT_BOX = 2048

local COPY_IT = "Copy your backup from your account on bffcamp.com, then press Ctrl+V here."
local ONCE_MORE = "Only the start of it got here. Press Ctrl+V once more."
local PASTED = "Backup pasted, %s characters"
local ADDS = "It adds to what BFF has here and replaces nothing. Anything newer your friends have is kept too."
local BACK = "Your Crews, your Diary and your settings are back. "
local FRIENDS = "Friends show up when they're online."
local NOT_IN_CREW = "This Character isn't in any of them yet. Open BFF to see where they are."

local frame
local paste, backup

local function paragraph(font, color)
  local label = Skin.label(frame, font, color)
  label:SetWidth(INNER)
  label:SetWordWrap(true)
  label:SetSpacing(2)
  return label
end

local function lineAt(i)
  local line = frame.lines[i]
  if line then return line end
  line = paragraph("text", Skin.TEXT)
  line:SetWidth(INNER - LINE_INDENT)
  line.dot = Skin.unreadDot(frame)
  line.dot:SetVertexColor(Skin.MUTED[1], Skin.MUTED[2], Skin.MUTED[3])
  line.dot:SetPoint("RIGHT", line, "TOPLEFT", -7, -7)
  frame.lines[i] = line
  return line
end

local function place(item, x, y)
  item:ClearAllPoints()
  item:SetPoint("TOPLEFT", INSET + x, -y)
  item:Show()
end

local function draw(step)
  frame.title:SetText(step.title)
  frame.body:SetText(step.text)
  local y = Skin.HEADER_HEIGHT + INSET
  place(frame.body, 0, y)
  y = y + frame.body:GetStringHeight()
  frame.box:SetShown(step.hasBox == true)
  if step.hasBox then
    place(frame.box, 0, y + 10)
    y = y + 10 + frame.box:GetHeight()
  end
  local lines = step.lines or {}
  for i, text in ipairs(lines) do
    local line = lineAt(i)
    line:SetText(text)
    place(line, LINE_INDENT, y + LINE_GAP)
    line.dot:Show()
    y = y + LINE_GAP + line:GetStringHeight()
  end
  for i = #lines + 1, #frame.lines do
    frame.lines[i]:Hide()
    frame.lines[i].dot:Hide()
  end
  for _, note in ipairs({ { frame.question, step.question }, { frame.note, step.note }, { frame.error, step.error } }) do
    note[1]:SetText(note[2] or "")
    note[1]:SetShown(note[2] ~= nil)
    if note[2] then
      place(note[1], 0, y + 10)
      y = y + 10 + note[1]:GetStringHeight()
    end
  end
  frame.accept:SetText(step.accept)
  frame.accept:SetEnabled(step.onAccept ~= nil)
  frame.accept:SetPrimary(step.onAccept ~= nil)
  frame.onAccept = step.onAccept
  frame.cancel:SetText(step.cancel)
  frame:SetHeight(y + INSET + BUTTON_HEIGHT + INSET)
end

local function drawDone(result)
  draw({
    title = "Welcome back", text = BACK .. (result.inCrew and FRIENDS or NOT_IN_CREW),
    accept = result.inCrew and "Open Our story" or "Open BFF", cancel = CLOSE,
    onAccept = function()
      frame:Hide()
      ns.Panel.show(result.inCrew and "story" or "roster")
    end,
  })
end

local function drawCheck(errorText)
  draw({
    title = "Import a backup", text = backup.title, lines = backup.lines, question = backup.question, note = ADDS,
    error = errorText, accept = "Import", cancel = CANCEL,
    onAccept = function()
      local result, reason = ns.core:importBackup(backup)
      if result then return drawDone(result) end
      drawCheck(ns.MESSAGES[reason])
    end,
  })
end

local function drawPaste(errorText)
  draw({
    title = "Import a backup", text = COPY_IT, hasBox = true, error = errorText, accept = "Next", cancel = CANCEL,
    onAccept = backup and function()
      frame.box:ClearFocus()
      drawCheck()
    end,
  })
end

local function startPaste(longest)
  paste = { characters = {}, seen = 0, longest = longest }
  frame.box:SetMaxBytes(longest)
end

local function readPasted()
  local shown, collected = frame.box:GetText(), table.concat(paste.characters)
  local isCut = #collected <= #shown and paste.longest > 0 and #shown >= paste.longest - 1
  if isCut then
    backup = nil
    startPaste(0)
    frame.box:SetText("")
    return drawPaste(ONCE_MORE)
  end
  local text = #collected >= #shown and collected or shown
  startPaste(paste.longest)
  local reason
  backup, reason = ns.core:readBackup(text)
  if backup then frame.box:SetText(PASTED:format(ns.Text.grouped(#text))) end
  frame.box:HighlightText()
  drawPaste(reason and ns.MESSAGES[reason])
end

local function waitForTheRest()
  if not paste.isComing then return end
  if #paste.characters > paste.seen or paste.isFirstFrame then
    paste.seen, paste.isFirstFrame = #paste.characters, false
    return
  end
  readPasted()
end

local function somethingCame()
  if not paste.isComing then paste.isComing, paste.isFirstFrame = true, true end
end

local function build()
  frame = Skin.window("BFFImportBackup", WIDTH, "")
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetPoint("CENTER")
  frame.lines = {}
  frame.body = paragraph("text", Skin.TEXT)
  frame.question = paragraph("text", Skin.GOLD)
  frame.note = paragraph("small", Skin.MUTED)
  frame.error = paragraph("small", ERROR)
  frame.box = Skin.editBox(frame, INNER)
  frame.box:SetMaxLetters(0)
  frame.box:SetScript("OnChar", function(_, character)
    paste.characters[#paste.characters + 1] = character
    somethingCame()
  end)
  frame.box:SetScript("OnTextChanged", function(_, byUser)
    if byUser then somethingCame() end
  end)
  frame.box:SetScript("OnEscapePressed", function() frame:Hide() end)
  frame.box:SetScript("OnEnterPressed", function() if frame.onAccept then frame.onAccept() end end)
  frame.cancel = Skin.button(frame, CANCEL, function() frame:Hide() end)
  frame.cancel:SetPoint("BOTTOMLEFT", INSET, INSET)
  frame.accept = Skin.button(frame, "", function() if frame.onAccept then frame.onAccept() end end)
  frame.accept:SetPoint("BOTTOMRIGHT", -INSET, INSET)
  frame:SetScript("OnUpdate", waitForTheRest)
  frame:SetScript("OnHide", function() paste, backup = nil, nil end)
end

function ImportBackup.show()
  if not frame then build() end
  backup = nil
  frame.box:SetText("")
  startPaste(SHORT_BOX)
  drawPaste()
  frame:Show()
  frame:Raise()
  frame.box:SetFocus()
end
