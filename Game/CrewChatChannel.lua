local _, ns = ...

local CrewChatChannel = {}
ns.CrewChatChannel = CrewChatChannel

-- WoW: the channel list keeps changing for a while after login, and the game
-- joins a Character's permanent channels again by itself.
local START_AFTER = 10
local RETRY = 2
local CONFIRM_WITHIN = 10
local MAX_JOINS = 3
local REFUSALS = { WRONG_PASSWORD = true, INVALID_NAME = true, BANNED = true }
local CONFIRMATIONS = { YOU_CHANGED = true, YOU_JOINED = true }
local JOINED = "joined the Crew chat %s. Type /%d to talk in it."
local JOINED_UNNUMBERED = "joined the Crew chat %s."
local ALREADY_IN = "Your Crew chat %s is /%d."
local HIDDEN_CHANNEL = "That's BFF's hidden channel, so nobody sees what you type there. "
local TALK_IN = HIDDEN_CHANNEL .. "Talk to your Crew in /%d (%s)."
local NOT_IN = HIDDEN_CHANNEL .. "Your Crew chat is %s, but you're not in it. Its name and password are in BFF's Settings."
local SET_ONE_UP = HIDDEN_CHANNEL .. "Set up a Crew chat in BFF's Settings to talk to your Crew."
local POINT_EVERY = 30
local FULL = "Can't join the Crew chat %s: you're in too many chat channels. Leave one and /reload."

local core, trace, saved
local want
local started = false
local pending
local tries = {}
local refused = {}
local leftByHand = {}
local announced = {}
local pointedAt
local leaving = {}
local toLeave = {}
local full = false

local function lockdown()
  return C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()
end

-- WoW: chat event arguments can be secret under Midnight restrictions.
local function readable(text)
  return type(text) == "string" and not (issecretvalue and issecretvalue(text))
end

local function keyOf(name)
  return name:upper()
end

local function traced(line)
  if trace then trace("crew chat: " .. line) end
end

local function channelIndex(name)
  local index = GetChannelName(name)
  return index and index > 0 and index or nil
end

local function wanted(key)
  return want ~= nil and keyOf(want.name) == key
end

local function chats()
  saved.crewChats = saved.crewChats or {}
  return saved.crewChats
end

local function addToChatWindow(name)
  local frame = ChatFrame1
  if frame and frame.AddChannel then
    frame:AddChannel(name)
  else
    AddChatWindowChannel(1, name)
  end
end

local function joined(name)
  local key = keyOf(name)
  pending = nil
  local entry = chats()[key]
  if not entry then
    entry = {}
    chats()[key] = entry
    addToChatWindow(name)
  end
  entry.joined = true
  traced("in " .. name)
  announced[key] = true
  local index = channelIndex(name)
  ns.say(index and JOINED:format(name, index) or JOINED_UNNUMBERED:format(name))
end

local function tryJoin()
  if not started or not want or pending or full or lockdown() then return end
  local key = keyOf(want.name)
  if refused[key] or leftByHand[key] or channelIndex(want.name) then return end
  if (tries[key] or 0) >= MAX_JOINS then return end
  tries[key] = (tries[key] or 0) + 1
  pending = { key = key, name = want.name, since = GetTime() }
  traced("joining " .. want.name)
  JoinPermanentChannel(want.name, want.password)
end

local function checkPending()
  if not pending or GetTime() - pending.since < CONFIRM_WITHIN then return end
  local name = pending.name
  pending = nil
  if channelIndex(name) then
    joined(name)
  else
    traced(("join of %s not confirmed after %d s"):format(name, CONFIRM_WITHIN))
  end
end

local function flushLeaves()
  if lockdown() then return end
  for key, name in pairs(toLeave) do
    toLeave[key] = nil
    leaving[key] = true
    traced(("leaving %s (renamed or cleared)"):format(name))
    LeaveChannelByName(name)
  end
end

-- WoW: a chat event's arg 9 can be empty; arg 4 is the numbered name ("6. Campfire").
local function baseName(arg4, arg9)
  if readable(arg9) and arg9 ~= "" then return arg9 end
  return readable(arg4) and arg4:gsub("^%d+%.%s*", "") or nil
end

local events = {}

function events.CHAT_MSG_CHANNEL_NOTICE(kind, _, _, arg4, _, _, _, _, arg9)
  local name = baseName(arg4, arg9)
  if not readable(kind) or not name then return end
  local key = keyOf(name)
  if REFUSALS[kind] and wanted(key) then
    traced(("the game won't let you into %s (%s)"):format(name, kind))
    refused[key] = true
    if pending and pending.key == key then pending = nil end
    core:crewChatRefused(want.name)
  elseif CONFIRMATIONS[kind] and pending and pending.key == key then
    joined(name)
  elseif kind == "YOU_LEFT" then
    if leaving[key] then
      leaving[key] = nil
    elseif wanted(key) then
      traced(("you left %s, not joining it again this session"):format(name))
      leftByHand[key] = true
      if chats()[key] then chats()[key].joined = nil end
    end
  end
end

-- WoW: Forever can send INVALID_NAME for a join as a user notice.
function events.CHAT_MSG_CHANNEL_NOTICE_USER(kind, ...)
  if readable(kind) and kind == "INVALID_NAME" then events.CHAT_MSG_CHANNEL_NOTICE(kind, ...) end
end

-- WoW: "You can only be in %d channels at a time."
local function isTooMany(text)
  local prefix = ERR_TOO_MANY_CHAT_CHANNELS and ERR_TOO_MANY_CHAT_CHANNELS:match("^(.-)%%d")
  return prefix ~= nil and prefix ~= "" and readable(text) and text:sub(1, #prefix) == prefix
end

local function onError(text)
  if not pending or full or not isTooMany(text) then return end
  traced("too many channels to join " .. pending.name)
  full = true
  ns.say(FULL:format(pending.name))
  pending = nil
end

function events.CHAT_MSG_SYSTEM(text)
  onError(text)
end

function events.UI_ERROR_MESSAGE(_, text)
  onError(text)
end

local function crewChatName()
  local chat = core:crewChat()
  return chat and chat.name
end

local function announce()
  local name = crewChatName()
  local index = name and channelIndex(name)
  if not started or not index or announced[keyOf(name)] then return end
  announced[keyOf(name)] = true
  ns.say(ALREADY_IN:format(name, index))
end

function CrewChatChannel.start(theCore, theTrace, characterDb)
  core, trace, saved = theCore, theTrace, characterDb
  local frame = CreateFrame("Frame")
  for event in pairs(events) do frame:RegisterEvent(event) end
  frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)
  C_Timer.After(START_AFTER, function()
    started = true
    tryJoin()
    announce()
  end)
  C_Timer.NewTicker(RETRY, function()
    flushLeaves()
    checkPending()
    tryJoin()
    announce()
  end)
end

function CrewChatChannel.setTarget(target)
  local before = want
  want = target and { name = target.name, password = target.password }
  if want and before and keyOf(before.name) == keyOf(want.name) and before.password ~= want.password then
    refused[keyOf(want.name)], tries[keyOf(want.name)] = nil, nil
  end
  if pending and not wanted(pending.key) then pending = nil end
  if want then toLeave[keyOf(want.name)] = nil end
  tryJoin()
end

function CrewChatChannel.leave(name)
  if type(name) ~= "string" then return end
  local key = keyOf(name)
  local entry = chats()[key]
  if not (entry and entry.joined) or wanted(key) then return end
  entry.joined = nil
  toLeave[key] = name
  flushLeaves()
end

function CrewChatChannel.number(name)
  return type(name) == "string" and channelIndex(name) or nil
end

function CrewChatChannel.pointToCrewChat()
  if pointedAt and GetTime() - pointedAt < POINT_EVERY then return end
  pointedAt = GetTime()
  local name = crewChatName()
  local index = name and channelIndex(name)
  if index then
    ns.say(TALK_IN:format(index, name))
  elseif name then
    ns.say(NOT_IN:format(name))
  else
    ns.say(SET_ONE_UP)
  end
end
