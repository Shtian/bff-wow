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

  frame.plate = Skin.copyBox(frame)
  frame.plate:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -10)
  frame.plate:SetPoint("RIGHT", -INSET, 0)
  frame.plate:SetPoint("BOTTOM", close, "TOP", 0, 10)
end

function Report.show()
  if not frame then create() end
  frame:Show()
  frame.plate:ShowText(Report.text())
end
