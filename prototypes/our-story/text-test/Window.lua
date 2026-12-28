local _, ns = ...

local SIZES = { 6000, 40000, 100000, 150000, 500000 }
local WIDTH, INSET = 620, 16
local SETTLED_AFTER = 1
local GIVE_UP_AFTER = 15
local SHORT_BOX_BYTES = 2500
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

local serial = 0
local expected
local watch
local results
local shortBox = false

local function commas(number)
  local text = tostring(number)
  repeat
    local changed
    text, changed = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
  until changed == 0
  return text
end

local function madeUp(size)
  serial = serial + 1
  local head = ("BFFTEST-%d-%d-%d-"):format(size, time(), serial)
  local block = {}
  for i = 1, 1000 do
    local at = math.random(#LETTERS)
    block[i] = LETTERS:sub(at, at)
  end
  local body = table.concat(block):rep(math.ceil(size / #block))
  return head .. body:sub(1, size - #head - 4) .. "-END"
end

local function save(result)
  BFFTextTest_DB = BFFTextTest_DB or {}
  BFFTextTest_DB.results = BFFTextTest_DB.results or {}
  result.at, result.build, result.mac = date("%Y-%m-%d %H:%M:%S"), select(4, GetBuildInfo()), IsMacClient()
  table.insert(BFFTextTest_DB.results, result)
end

local lines = {}
local function say(text)
  table.insert(lines, 1, text)
  lines[9] = nil
  results:SetText(table.concat(lines, "\n"))
end

local function startWatch(finish, patience)
  watch = { patience = patience, started = GetTimePreciseSec(), last = GetTimePreciseSec(), frame = GetTimePreciseSec(), longest = 0, finish = finish }
end

local function onUpdate()
  if not watch then return end
  local now = GetTimePreciseSec()
  watch.longest, watch.frame = math.max(watch.longest, now - watch.frame), now
  if watch.changed and now - watch.last < SETTLED_AFTER then return end
  if not watch.changed and now - watch.started < watch.patience then return end
  local done = watch
  watch = nil
  done.finish(done)
end

local function firstDifference(a, b)
  for i = 1, math.min(#a, #b), 500 do
    if a:sub(i, i + 499) ~= b:sub(i, i + 499) then
      for at = i, i + 499 do
        if a:byte(at) ~= b:byte(at) then return at end
      end
    end
  end
  return math.min(#a, #b) + 1
end

local function newBox(parent, above)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetSize(WIDTH - 2 * INSET, 26)
  box:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -6)
  box:SetFontObject("GameFontHighlightSmall")
  box:SetTextInsets(8, 8, 0, 0)
  box:SetAutoFocus(false)
  local plate = box:CreateTexture(nil, "BACKGROUND")
  plate:SetAllPoints()
  plate:SetColorTexture(0.2, 0.2, 0.26, 1)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  return box
end

local function newLabel(parent, above, gap, text)
  local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  label:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
  label:SetWidth(WIDTH - 2 * INSET)
  label:SetJustifyH("LEFT")
  label:SetText(text)
  return label
end

local function newButton(parent, text, width, onClick)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  button:SetSize(width, 24)
  button:SetText(text)
  button:SetScript("OnClick", onClick)
  return button
end

local function withCommand() return IsControlKeyDown() or IsMetaKeyDown() end

local copyBox, pasteBox

local function fill(text, about)
  expected = nil
  pasteBox:SetText("")
  local before = GetTimePreciseSec()
  copyBox:SetText(text)
  copyBox:SetCursorPosition(0)
  copyBox:SetFocus()
  copyBox:HighlightText()
  local took = GetTimePreciseSec() - before
  local held = #copyBox:GetText()
  expected = text
  startWatch(function(done)
    save({ step = "show", size = #text, held = held, took = done.sawKey and took or nil, longest = done.longest })
    say(("%s%s characters shown. The box holds %s. Longest stop: %.2f s"):format(about or "", commas(#text), held == #text and "all" or commas(held), math.max(took, done.longest)))
  end, SETTLED_AFTER)
end

local function makeMyLink()
  if type(BFF_DB) ~= "table" or type(BFF_DB.crews) ~= "table" then return say("BFF isn't on, or has no Crew here.") end
  local version = C_AddOns.GetAddOnMetadata("BFF", "Version")
  local before = GetTimePreciseSec()
  local content = ns.Export.table(BFF_DB, GetServerTime(), version and version:match("^%d+%.%d+%.%d+"))
  if not content.crews.list or #content.crews.list == 0 then return say("BFF has no Crew here.") end
  local link, jsonSize = ns.Export.link(content)
  local made = GetTimePreciseSec()
  local read, problem = ns.Import.read(link)
  local readTook = GetTimePreciseSec() - made
  save({ step = "link", size = #link, json = jsonSize, took = made - before, readTook = readTook, problem = problem })
  fill(link, ("Your link took %.2f s to make, and %s. "):format(made - before, read and ("%.2f s to read back"):format(readTook) or "could NOT be read back: " .. tostring(problem)))
end

local function checkPaste(done)
  if not done.changed then
    save({ step = "paste", size = #expected, got = 0, whole = false, longest = done.longest, shortBox = done.collected ~= nil, sawKey = done.sawKey == true })
    return say(("|cffff6666Nothing arrived in %d seconds.|r Longest stop: %.2f s. Click outside and in again to retry."):format(GIVE_UP_AFTER, done.longest))
  end
  local got = done.collected and table.concat(done.collected) or pasteBox:GetText()
  local whole = got == expected
  local took = (done.changed and done.last or GetTimePreciseSec()) - done.started
  local result = {
    step = "paste", size = #expected, got = #got, whole = whole, took = done.sawKey and took or nil, longest = done.longest,
    shortBox = done.collected ~= nil, sawKey = done.sawKey == true, differsAt = not whole and firstDifference(expected, got) or nil,
  }
  save(result)
  local how = result.shortBox and "Short box" or "Plain box"
  if whole then
    say(("|cff66dd66%s: all %s characters arrived.|r Longest stop: %.2f s"):format(how, commas(#got), done.longest))
  else
    say(("|cffff6666%s: %s of %s characters arrived,|r different from character %s"):format(how, commas(#got), commas(#expected), commas(result.differsAt)))
  end
end

local function waitForPaste()
  startWatch(checkPaste, GIVE_UP_AFTER)
  watch.collected = shortBox and {} or nil
end

local function setUpBoxes()
  copyBox:SetScript("OnKeyDown", function(_, key)
    if key == "C" and withCommand() and expected then
      save({ step = "copyKey", size = #expected })
      say("Copy pressed. Now click the lower box and paste.")
    end
  end)
  copyBox:SetScript("OnTextChanged", function(self, byUser)
    if byUser and expected then
      self:SetText(expected)
      self:HighlightText()
    end
  end)
  pasteBox:SetScript("OnKeyDown", function(self, key)
    if key == "V" and withCommand() and expected then
      self:SetText("")
      waitForPaste()
      watch.sawKey = true
    end
  end)
  pasteBox:SetScript("OnEditFocusGained", function(self)
    if not expected then return end
    self:SetText("")
    waitForPaste()
  end)
  pasteBox:SetScript("OnChar", function(_, char)
    if not expected then return end
    if not watch or watch.finish ~= checkPaste then waitForPaste() end
    watch.changed, watch.last = true, GetTimePreciseSec()
    if watch.collected then watch.collected[#watch.collected + 1] = char end
  end)
  pasteBox:SetScript("OnTextChanged", function(_, byUser)
    if not byUser or not expected then return end
    if not watch or watch.finish ~= checkPaste then waitForPaste() end
    watch.changed, watch.last = true, GetTimePreciseSec()
  end)
end

local function newWindow()
  local window = CreateFrame("Frame", "BFFTextTestWindow", UIParent)
  window:SetSize(WIDTH, 470)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:EnableMouse(true)
  window:SetMovable(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  window:SetScript("OnUpdate", onUpdate)
  local plate = window:CreateTexture(nil, "BACKGROUND")
  plate:SetAllPoints()
  plate:SetColorTexture(0.06, 0.06, 0.09, 0.97)
  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -2, -2)

  local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", INSET, -INSET)
  title:SetText("BFF text test")

  local first = newLabel(window, title, 14, "1. Pick a length. The text is selected for you.")
  local left
  for _, size in ipairs(SIZES) do
    local button = newButton(window, commas(size), 84, function() fill(madeUp(size)) end)
    if left then button:SetPoint("LEFT", left, "RIGHT", 6, 0) else button:SetPoint("TOPLEFT", first, "BOTTOMLEFT", 0, -6) end
    left = button
  end
  local mine = newButton(window, "My real link", 110, makeMyLink)
  mine:SetPoint("LEFT", left, "RIGHT", 6, 0)

  local second = newLabel(window, first, 44, "2. Press Ctrl+C (Cmd+C on a Mac).")
  copyBox = newBox(window, second)
  local third = newLabel(window, copyBox, 14, "3. Click this box and press Ctrl+V. The result shows up below.")
  pasteBox = newBox(window, third)

  local kind
  kind = newButton(window, "Paste box: plain", 200, function()
    shortBox = not shortBox
    pasteBox:SetText("")
    pasteBox:SetMaxBytes(shortBox and SHORT_BOX_BYTES or 0)
    kind:SetText(shortBox and "Paste box: short" or "Paste box: plain")
  end)
  kind:SetPoint("TOPLEFT", pasteBox, "BOTTOMLEFT", 0, -8)

  local about = newLabel(window, kind, 10, "If a plain box stops the game or loses text, press the button above and try again.\n\"My real link\" has your Crew code in it, so keep it to yourself. Opened in a browser, it lights your Crew's fire on the site's world map.")
  about:SetFontObject("GameFontDisableSmall")
  results = newLabel(window, about, 14, "")
  results:SetFontObject("GameFontHighlight")
  setUpBoxes()
  return window
end

local window
SLASH_BFFTEXTTEST1 = "/bfftext"
SlashCmdList.BFFTEXTTEST = function()
  if not window then
    window = newWindow()
  else
    window:SetShown(not window:IsShown())
  end
end
