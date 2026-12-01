local _, ns = ...

local Report = {}
ns.Report = Report

local WIDTH = 560
local HEIGHT = 420
local INSET = 14
local INTRO = "To report a bug: press Ctrl+C to copy all of this, then paste it into your GitHub issue "
  .. "or CurseForge comment (or wherever you were asked), and say what you did and what went wrong. "
  .. "It includes your Crew's Character names."

local function yesNo(value)
  return value and "yes" or "no"
end

local function lastJoinFailure()
  local failure = ns.core:joinFailure()
  if not failure then return "none since the last join" end
  return ("%s at %s"):format(ns.ChannelLink.FAILURE_REASONS[failure.kind], date("%Y-%m-%d %H:%M:%S", failure.at))
end

local function channelGeneration(crew)
  if not crew then return "Channel generation: none (no Crew)" end
  return ("Channel generation: %d (%s) · moves this session: %d"):format(
    crew.generation, crew.generationFrom, crew.moves)
end

local function orNone(value)
  if value == nil then return "none" end
  return tostring(value)
end

local function rulesetLine(ruleset)
  return ("Ruleset: %s · realm name: %s · record ID: %s · faction: %s · name: %s"):format(
    ruleset.key, orNone(ruleset.realmName), orNone(ruleset.recordId), orNone(ruleset.faction), orNone(ruleset.name))
end

local function serverIdsLine(ruleset)
  local seen = #ruleset.serverIds > 0 and table.concat(ruleset.serverIds, ", ") or "none"
  return ("Server ID: %s · seen: %s · provisional: %s"):format(
    orNone(ruleset.serverId), seen, yesNo(ruleset.provisional))
end

local function throttleWaitText(seconds)
  local shortest = ns.ChannelLink.SHORTEST_SHOWN_WAIT
  if not seconds or seconds < shortest then return ("none over %d s"):format(shortest) end
  return ("slowest message %.1f s"):format(seconds)
end

local CARD_KINDS = { "hint", "ask", "offer" }

local function addNoCrewLines(lines, ruleset)
  lines[#lines + 1] = "Crew from before Rulesets waiting unplaced: " .. yesNo(ruleset.unplacedCrew)
  local card = ns.core:elsewhere()
  local shown = false
  for _, kind in ipairs(CARD_KINDS) do
    if card[kind] then
      lines[#lines + 1] = ("No-Crew card %s: %s"):format(kind, card[kind])
      shown = true
    end
  end
  if not shown then lines[#lines + 1] = "No-Crew card: none" end
end

function Report.text()
  local gameVersion, build, _, interface = GetBuildInfo()
  local forever = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
  local crew = ns.core:crew()
  local link = ns.ChannelLink.state()
  local log = ns.syncLog:lines()

  local ruleset = ns.core:ruleset()
  local lines = {
    "BFF report · " .. date("%Y-%m-%d %H:%M:%S"),
    "BFF " .. tostring(ns.VERSION),
    ("Game %s (build %s) · interface %s · WoW: Forever: %s"):format(
      tostring(gameVersion), tostring(build), tostring(interface), yesNo(forever)),
    rulesetLine(ruleset),
    serverIdsLine(ruleset),
    "Ruleset repair this session: " .. orNone(ruleset.repair),
    ("Crew: %s · other Members known: %d · peers in the channel: %d"):format(
      yesNo(crew), crew and ns.core:rosterCounts().members or 0, link.peers),
  }
  if not crew then addNoCrewLines(lines, ruleset) end
  for _, line in ipairs({
    ("Link: %s · ChatThrottleLib: %s"):format(
      link.up and "up" or ("down (%s)"):format(link.reason or "not started"), throttleWaitText(link.slowestMessage)),
    "Last join failure: " .. lastJoinFailure(),
    channelGeneration(crew),
    ("In an instance: %s · chat messaging lockdown: %s"):format(
      link.instance or "no", yesNo(link.lockdown)),
    "",
    ("Sync log, oldest first (%d lines):"):format(#log),
  }) do lines[#lines + 1] = line end
  for _, line in ipairs(log) do lines[#lines + 1] = line end
  return table.concat(lines, "\n")
end

local frame

local function create()
  local Skin = ns.Skin
  frame = Skin.window("BFFReport", WIDTH, "BFF report")
  frame:SetHeight(HEIGHT)
  frame:SetPoint("CENTER")

  local intro = Skin.label(frame, "small", Skin.MUTED)
  intro:SetPoint("TOPLEFT", INSET, -Skin.HEADER_HEIGHT - 10)
  intro:SetPoint("RIGHT", -INSET, 0)
  intro:SetJustifyH("LEFT")
  intro:SetText(INTRO)

  local close = Skin.button(frame, CLOSE, function() frame:Hide() end, true)
  close:SetPoint("BOTTOMRIGHT", -INSET, INSET)

  local plate = CreateFrame("Frame", nil, frame)
  plate:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -10)
  plate:SetPoint("RIGHT", -INSET, 0)
  plate:SetPoint("BOTTOM", close, "TOP", 0, 10)
  Skin.fill(plate, { 0, 0, 0, 0.35 })
  Skin.border(plate, Skin.BORDER)

  local scroller = CreateFrame("ScrollFrame", nil, plate)
  scroller:SetPoint("TOPLEFT", 8, -6)
  scroller:SetPoint("BOTTOMRIGHT", -8, 6)
  scroller:EnableMouseWheel(true)
  scroller:SetScript("OnMouseWheel", function(self, delta)
    local scroll = self:GetVerticalScroll() - delta * 40
    self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), scroll)))
  end)

  local box = CreateFrame("EditBox", nil, scroller)
  box:SetMultiLine(true)
  box:SetMaxLetters(0)
  box:SetAutoFocus(false)
  box:SetFontObject(Skin.fonts.small)
  box:SetWidth(WIDTH - 2 * INSET - 16)
  scroller:SetScrollChild(box)
  scroller:SetScript("OnSizeChanged", function(_, width) box:SetWidth(width) end)
  box:SetScript("OnCursorChanged", function(_, _, y, _, height)
    local top = -y
    local offset = scroller:GetVerticalScroll()
    local visible = scroller:GetHeight()
    if top < offset then
      scroller:SetVerticalScroll(top)
    elseif top + height > offset + visible then
      scroller:SetVerticalScroll(top + height - visible)
    end
  end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(frame.text)
      self:HighlightText()
    end
  end)
  box:SetScript("OnEscapePressed", function() frame:Hide() end)
  frame:SetScript("OnHide", function() box:ClearFocus() end)
  frame.box = box
  frame.scroller = scroller
end

function Report.show()
  if not frame then create() end
  frame.text = Report.text()
  frame:Show()
  frame.box:SetText(frame.text)
  frame.box:SetCursorPosition(0)
  frame.scroller:SetVerticalScroll(0)
  frame.box:SetFocus()
  frame.box:HighlightText()
end
