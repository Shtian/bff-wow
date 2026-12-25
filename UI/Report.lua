local _, ns = ...

local Report = {}
ns.Report = Report

local WIDTH = 560
local HEIGHT = 420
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

local function ago(seconds)
  if seconds < 120 then return ("%d s"):format(seconds) end
  if seconds < 2 * 60 * 60 then return ("%d min"):format(math.floor(seconds / 60)) end
  if seconds < 2 * 24 * 60 * 60 then return ("%d h"):format(math.floor(seconds / 3600)) end
  return ("%d d"):format(math.floor(seconds / 86400))
end

local function lastWhisper(heardAgo, never)
  return heardAgo and ("last whisper %s ago"):format(ago(heardAgo)) or never
end

local function membersText(matches)
  if #matches == 0 then return "none" end
  local labels = {}
  for i, member in ipairs(matches) do labels[i] = ("%s (%s)"):format(member.name, member.id) end
  return table.concat(labels, ", ")
end

local function peerLine(peer, matches)
  local parts = {
    ("%s (key %s)"):format(peer.name, peer.key),
    "found by " .. tostring(peer.found),
    lastWhisper(peer.heardAgo, "no whisper yet"),
  }
  if peer.unanswered then parts[#parts + 1] = ("unanswered for %d s"):format(peer.unanswered) end
  if peer.silent then parts[#parts + 1] = ("silent, retry in %d s"):format(peer.retryIn) end
  parts[#parts + 1] = "Member: " .. membersText(matches[peer.key])
  return "  " .. table.concat(parts, " · ")
end

local function memberLine(member)
  local written = ("record written %s ago"):format(ago(member.recordAge))
  if member.via then written = written .. " via " .. member.via end
  local shown = member.shownAs and ("Roster row %s: %s"):format(member.shownAs.id, member.shownAs.state)
  return "  " .. table.concat({
    ("%s (%s)"):format(member.name, member.id),
    member.state,
    lastWhisper(member.heardAgo, "no whisper since login or since they last left"),
    "in the channel: " .. yesNo(member.inChannel),
    "names: " .. table.concat(member.channelNames, ", "),
    written,
    shown,
  }, " · ")
end

local function addListLines(lines, title, list, line)
  if #list == 0 then
    lines[#lines + 1] = title .. ": none"
    return
  end
  lines[#lines + 1] = ("%s (%d):"):format(title, #list)
  for _, item in ipairs(list) do lines[#lines + 1] = line(item) end
end

local function addPresenceLines(lines)
  local peers = ns.ChannelLink.peerList()
  local keys = {}
  for i, peer in ipairs(peers) do keys[i] = peer.key end
  local report = ns.core:presenceReport(keys)
  addListLines(lines, "Peers in the channel", peers, function(peer) return peerLine(peer, report.matches) end)
  addListLines(lines, "Other Members", report.members, memberLine)
end

local function diaryLine()
  local _, counts = ns.core:diary()
  return ("Diary: %s · zones: %d · milestones: %d · clears: %d · Members who left: %d"):format(
    ns.core:setting("diary") and "on" or "off", counts.zones, counts.milestones, counts.clears, counts.left)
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
    diaryLine(),
  }) do lines[#lines + 1] = line end
  addPresenceLines(lines)
  lines[#lines + 1] = ""
  lines[#lines + 1] = ("Sync log, oldest first (%d lines):"):format(#log)
  for _, line in ipairs(log) do lines[#lines + 1] = line end
  return table.concat(lines, "\n")
end

local frame

function Report.show()
  frame = frame or ns.Skin.copyWindow("BFFReport", WIDTH, HEIGHT, "BFF report", INTRO)
  frame:ShowText(Report.text())
end
