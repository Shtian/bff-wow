local addonName, ns = ...

local version = C_AddOns.GetAddOnMetadata(addonName, "Version")
if not version or version:find("@", 1, true) then version = "dev" end
ns.VERSION = version

local function say(text)
  print("|cff33ff99BFF|r: " .. text)
end
ns.say = say

local MESSAGES = {
  invalidCode = "That code doesn't look right.",
  inCrew = "You're in a Crew already.",
  invalidName = "A display name is 2 to 16 characters (/bff name <name>).",
  noCrew = "You're not in a Crew. Type /bff to start or join one.",
  tooManyChannels = "BFF couldn't join its channel: leave a chat channel and /reload.",
  wrongPassword = "BFF couldn't join its channel: leave the Crew and start a new one.",
  stuckChannel = "BFF couldn't get into its channel: log out and back in (a /reload isn't enough).",
  leftCrew = "You left %s.",
  leftCrewElsewhere = "You left %s on another computer. You can rejoin it from Left Crews.",
  welcomeBack = "Welcome back, %s. Your friends kept your BFF data safe.",
  noChannel = "The game won't let BFF into any channel for your Crew. Try again later.",
  searchingAhead = "Looking for your Crew in BFF's next channels...",
  crewFound = "Found your Crew in another channel, and moved there.",
  crewNotFound = "No one from your Crew is in BFF's next channels. Try again while a friend you can't see is online.",
  everyoneHere = "BFF can see everyone in your Crew already. "
    .. "A friend in combat or an instance can show as offline until they're out.",
  crewAsked = "No one else from your Crew is in BFF's next channels, so BFF is messaging the missing ones directly. "
    .. "A friend who's online, outside combat and instances, should show up within a couple of minutes.",
  crewMayBeBehind = "No one from your Crew is in BFF's next channels. They may be in an earlier one: "
    .. "while you're both online, ask a friend to press Find them in Settings.",
  searchStrangers = "BFF's next channel has players in it, but none from your Crew. BFF stayed where it was.",
  searchBroken = "The game won't let BFF into its next channels for your Crew. Try again later.",
  searchNoAnswer = "The game didn't answer when BFF looked for your Crew. Try again in a moment.",
  searchLockdown = "Can't look for your Crew right now. The game blocks it in combat and instances.",
  searchSettling = "BFF is still joining its channel. Try again in a moment.",
  alreadySearching = "BFF is still looking for your Crew.",
  minimapHidden = "Minimap button hidden. Type /bff minimap to show it again.",
  outOfDate = "BFF is out of date: someone in your Crew has a newer version. Update to keep seeing them.",
  invalidItem = "That isn't an item. Drop one on the Spares tab (/bff spares), or type /bff spares add and shift-click it into the chat box.",
  bound = "That item is bound to you, so it can't be passed on.",
  questItem = "That's a quest item, so it can't be passed on.",
  accountBound = "That item is bound to your account, so only your own characters can have it.",
  notInBags = "That item isn't in your bags. BFF can only offer what you're carrying.",
  tooMany = "You have 20 Spares up already. Withdraw one first (/bff spares).",
  tooManyClaims = "You have 20 open Claims already. Withdraw one first.",
  claimed = "You've claimed that one already.",
  own = "That's your own Spare.",
  unknown = "That Spare isn't up any more.",
  otherInstall = "Another BFF installation lists this Alt. You can't remove it for the Crew from here.",
  altClaim = "Withdraw this Alt's open claims in Spares before removing it.",
  playingCharacter = "You can't remove the Character you're playing.",
  mainCharacter = "Set another Character as Main before removing this one.",
  unknownMember = "The Crew has changed. Open the Roster and try again.",
  unknownCharacter = "That isn't one of your Characters.",
  noClaim = "Nobody has claimed that one yet.",
  given = "That one has been given already.",
  notClaimed = "You haven't claimed that one.",
  notWaiting = "That Crew isn't waiting here any more.",
  lockdown = "Can't switch Crew right now. The game blocks addon messages in combat and instances.",
  leaving = "Can't switch Crew until your leave finishes.",
  unknownCrew = "That Crew isn't one of yours here any more.",
  invalidLabel = "That's too long: a Crew label is up to 32 characters.",
  winnerChanged = "Someone claimed it earlier in the meantime. Have another look before you Give it.",
  crewChatEmpty = "Type a name for the Crew chat.",
  crewChatSpaces = "A channel name can't have spaces.",
  crewChatTooLong = "A channel name is up to 31 characters.",
  crewChatDigits = "A channel name can't be only digits.",
  crewChatBuiltIn = "That's one of the game's own channels. Pick another name.",
  crewChatBff = "That name looks like BFF's own hidden channel. Pick another name.",
  crewChatCase = "The game sees that as the same channel. Pick a new name, not just new capitals.",
  crewChatPassword = "A channel password is up to 16 characters.",
  notABackup = "This isn't a backup from bffcamp.com.",
  damaged = "Part of this backup is missing. Copy it again with the Copy button on the site.",
  tooNew = "This backup is from a newer BFF. Update BFF first.",
  importLockdown = "Can't import a backup right now. The game blocks addon messages in combat and instances.",
  importLeaving = "Can't import a backup until your leave finishes.",
}
ns.MESSAGES = MESSAGES

local function chatLine(entry)
  local text = entry.text
  if not text:find("[.!?]$") then text = text .. "." end
  say(text)
end

local pendingGreeting, pendingAway, newsPending
local eventFrame = CreateFrame("Frame")

local function showAway(summary)
  if InCombatLockdown() then
    pendingAway = summary
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
  else
    ns.Away.show(summary)
  end
end

local function greetingClosed()
  if InCombatLockdown() then
    newsPending = true
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
  else
    ns.core:greetingClosed()
  end
end

local function showGreeting(greeting)
  if InCombatLockdown() then
    pendingGreeting = greeting
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
  else
    ns.GreetingWindow.show(greeting, function() ns.core:greetingShown() end, greetingClosed)
  end
end

local function spareGone(gone)
  if gone.action == "withdrawn" then
    say(("%s has left your bags, so your Spare is withdrawn."):format(gone.link or "An item"))
  elseif gone.action == "ask" then
    local winner = gone.winner
    ns.Dialog.show({
      title = "What happened to your Spare?",
      text = ("%s is no longer in your bags or bank. %s claimed it."):format(
        gone.link or "Your Spare", winner and winner.character or "?"),
      accept = "Sent it",
      cancel = "Ask me later",
      queue = true,
      alt = "Got rid of it",
      onAccept = function()
        local ok, reason = ns.core:giveSpare(gone.id, winner and winner.memberId)
        if not ok then say(MESSAGES[reason]) end
      end,
      onAlt = function()
        local ok, reason = ns.core:withdrawSpare(gone.id)
        if not ok then say(MESSAGES[reason]) end
      end,
    })
  end
end

local sandbox

local function aimCrewChat()
  if not sandbox then ns.CrewChatChannel.setTarget(ns.core:crewChatJoin()) end
end

local function onCoreEvent(event, arg, more)
  if event == "changed" then
    ns.Panel.refresh()
    ns.PocketCamp.refresh()
    ns.Minimap.refresh()
    ns.MapPins.refresh()
  elseif event == "settingChanged" then
    ns.Panel.settingChanged(arg, more)
    ns.PocketCamp.settingChanged(arg, more)
    ns.Minimap.settingChanged(arg, more)
    ns.Toasts.settingChanged(arg, more)
    ns.MapPins.settingChanged(arg, more)
    if arg == "crewChat" then aimCrewChat() end
  elseif event == "crewChatChanged" then
    aimCrewChat()
    if not sandbox then ns.CrewChatChannel.leave(arg) end
    ns.Panel.refresh()
  elseif event == "crewChatNews" then
    say(arg)
  elseif event == "moved" then
    ns.MapPins.refresh()
  elseif event == "crewChanged" then
    ns.Dialog.crewChanged()
    if not sandbox then ns.ChannelLink.setCrew(ns.core:channel()) end
    aimCrewChat()
    ns.Panel.refresh()
    ns.PocketCamp.refresh()
    ns.Minimap.refresh()
    ns.MapPins.refresh()
  elseif event == "notice" then
    say(MESSAGES[arg]:format(more and (more.crew or more.name) or "the Crew"))
  elseif event == "newerBff" then
    say(arg.text)
  elseif event == "feedEntry" or event == "reaction" or event == "spare" or event == "missionDone" then
    if more.chat then chatLine(arg) end
    if more.toast then ns.Toasts.show(arg) end
  elseif event == "pocketCampAnimation" then
    ns.PocketCamp.animate(arg)
  elseif event == "campReaction" then
    ns.Panel.campReaction(arg)
    ns.Away.campReaction(arg)
    ns.PocketCamp.campReaction(arg)
  elseif event == "petCue" then
    ns.Panel.petCue(arg)
    ns.Away.petCue(arg)
    ns.PocketCamp.petCue(arg)
  elseif event == "greeting" then
    showGreeting(arg)
  elseif event == "awaySummary" then
    showAway(arg)
  elseif event == "spareGone" then
    spareGone(arg)
  end
end

local function utcOffset()
  local now = time()
  return time(date("*t", now)) - time(date("!*t", now))
end

local panelRefreshDue = false
local function refreshPanelSoon()
  if panelRefreshDue then return end
  panelRefreshDue = true
  C_Timer.After(0.2, function()
    panelRefreshDue = false
    ns.Panel.refresh()
  end)
end

local syncLog = ns.SyncLog.new()
ns.syncLog = syncLog
local syncTrace = false
local function traceLine(text)
  local stamp = ("%s %.3f"):format(date("%H:%M:%S"), GetTime())
  syncLog:add(stamp .. "  " .. text)
  if not syncTrace then return end
  if ns.traceSink and ns.traceSink(stamp, text) then return end
  print(("|cff33ff99BFF|r |cff888888%s|r %s"):format(stamp, text))
end

function ns.setSyncTrace(on)
  syncTrace = on and true or false
end

function ns.isSyncTraceOn()
  return syncTrace
end

local function start(isInitialLogin)
  BFF_DB = BFF_DB or {}
  local ruleset = ns.Ruleset.read()
  BFF_CharacterDB = ns.CharacterFile.claim(BFF_CharacterDB, ruleset.guid)
  sandbox = ns.Sim and ns.Sim.prepare(isInitialLogin)
  local db, link = BFF_DB, ns.ChannelLink
  if sandbox then
    db, link = sandbox.db, sandbox.link
  else
    syncLog:restore(BFF_CharacterDB.syncLog,
      ("-- earlier sessions above · this one began %s --"):format(date("%Y-%m-%d %H:%M:%S")))
  end
  ns.core = ns.Core.new({
    db = db,
    ruleset = ruleset,
    now = GetServerTime,
    random = math.random,
    link = link,
    listener = onCoreEvent,
    initialLogin = isInitialLogin,
    maxLevel = GetMaxLevelForPlayerExpansion(),
    utcOffset = utcOffset(),
    daylight = ns.Snapshot.daylight,
    locate = ns.Snapshot.locate,
    zoneOf = ns.Snapshot.zoneOf,
    statistics = ns.Statistics.read,
    region = GetCurrentRegion(),
    lockdown = function() return C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() end,
    itemLink = ns.Snapshot.itemLink,
    itemLook = ns.Skin.itemLook,
    questTitle = ns.Snapshot.questTitle,
    questTag = ns.Snapshot.questTag,
    questDone = ns.Snapshot.questDone,
    findItem = ns.Bags.findItem,
    version = version,
    changelog = ns.CHANGELOG_TEXT,
  })
  ns.core:setTrace(traceLine)
  if not sandbox then
    ns.ChannelLink.setTrace(traceLine)
    ns.ChannelLink.whenYouTypeInCrewChannel(ns.CrewChatChannel.pointToCrewChat)
    ns.ChannelLink.start(ns.core, isInitialLogin)
    ns.ChannelLink.setCrew(ns.core:channel())
    ns.CrewChatChannel.start(ns.core, traceLine, BFF_CharacterDB)
    aimCrewChat()
  end
  ns.Panel.start(ns.core)
  ns.CrewMenu.start(ns.core)
  ns.PocketCamp.start(ns.core)
  ns.Minimap.start(ns.core)
  ns.MapPins.start(ns.core)
  ns.Toasts.start(ns.core)
  ns.Snapshot.start(ns.core)
  ns.Statistics.start(ns.core)
  if sandbox then sandbox.start(ns.core) end
  C_Timer.NewTicker(1, function()
    ns.core:doing(ns.Snapshot.doing())
    ns.core:tick()
  end)
  if isInitialLogin and not ns.core:crew() then
    local card = ns.core:elsewhere()
    local question = card.ask or card.offer
    if question then
      say(question .. " Type /bff to answer.")
    elseif card.hint then
      say(card.hint .. " Type /bff to open BFF.")
    else
      say("type /bff to start or join a Crew, or import a backup.")
    end
  end
end

eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LOGOUT")
eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
eventFrame:RegisterEvent("QUEST_DATA_LOAD_RESULT")
-- WoW: after a real login the bags read as empty until the first BAG_UPDATE_DELAYED.
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("ENCOUNTER_END")
-- WoW: with auto-loot the slots are still filled when LOOT_READY fires, and it can
-- fire more than once for one loot window, before LOOT_CLOSED.
eventFrame:RegisterEvent("LOOT_READY")
eventFrame:RegisterEvent("LOOT_CLOSED")
local lootRead = false
-- WoW: channel numbers change as channels are joined and left.
eventFrame:RegisterEvent("CHANNEL_UI_UPDATE")
eventFrame:RegisterEvent("UI_SCALE_CHANGED")
eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
-- WoW: Battle.net info, the rich presence among it, may not be ready at login.
eventFrame:RegisterEvent("BN_INFO_CHANGED")
eventFrame:SetScript("OnEvent", function(_, event, ...)
  if event == "PLAYER_ENTERING_WORLD" and not ns.core then
    start((...))
  elseif event == "PLAYER_LOGOUT" then
    if ns.core and not sandbox then BFF_CharacterDB.syncLog = syncLog:save() end
  elseif event == "GET_ITEM_INFO_RECEIVED" or event == "CHANNEL_UI_UPDATE" then
    if ns.core then refreshPanelSoon() end
  elseif event == "QUEST_DATA_LOAD_RESULT" then
    ns.Snapshot.questLoaded(...)
    if ns.core then refreshPanelSoon() end
  elseif event == "BAG_UPDATE_DELAYED" then
    if ns.core then ns.core:bagsUpdated() end
  elseif event == "ENCOUNTER_END" then
    if ns.core then ns.core:encounterEnded(ns.Snapshot.encounter(...)) end
  elseif event == "LOOT_READY" then
    -- WoW: IsFishingLoot() may not be true yet at the first LOOT_READY.
    if ns.core and not lootRead then
      local loot = ns.Snapshot.catch()
      if loot then
        lootRead = true
        ns.core:caught(loot)
      end
    end
  elseif event == "LOOT_CLOSED" then
    lootRead = false
  elseif event == "BN_INFO_CHANGED" then
    if ns.core then ns.core:rulesetNamed(ns.Ruleset.name()) end
  elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
    if ns.core then
      ns.Panel.refresh()
      ns.PocketCamp.refresh()
    end
  elseif event == "PLAYER_REGEN_ENABLED" then
    eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local greeting, summary, news = pendingGreeting, pendingAway, newsPending
    pendingGreeting, pendingAway, newsPending = nil, nil, nil
    if greeting then showGreeting(greeting) end
    if summary then showAway(summary) end
    if news then greetingClosed() end
  end
end)

function ns.confirmLeave()
  local current = ns.core:crews().current
  ns.Dialog.show({
    title = "Leave Crew",
    text = ("Leave %s? The others will see that you left."):format(current and current.label or "your Crew"),
    accept = "Leave Crew",
    onAccept = function() ns.core:leaveCrew() end,
  })
end

function ns.searchForCrew()
  local ok, reason = ns.core:searchAhead()
  if ok then say(MESSAGES.searchingAhead) else say(MESSAGES[reason]) end
end

-- WoW: a Forever Character's name can be "First Last".
function ns.defaultDisplayName(code)
  return ns.core:displayName(code) or (UnitName("player") or ""):match("^%S*")
end
local defaultName = ns.defaultDisplayName

local function printCode(crew)
  say("your Crew code is " .. crew.code .. ". Share it with the others outside the game.")
end

local commands = {}

function commands.start()
  local crew, reason = ns.core:startCrew(defaultName())
  if crew then printCode(crew) else say(MESSAGES[reason]) end
end

function commands.join(code)
  local crew, reason = ns.core:joinCrew(code, defaultName(code))
  if crew then say("you're in the Crew " .. crew.code .. ".") else say(MESSAGES[reason]) end
end

function commands.code()
  local crew = ns.core:crew()
  if crew then printCode(crew) else say(MESSAGES.noCrew) end
end

function commands.name(name)
  local ok, reason = ns.core:setDisplayName(name)
  if ok then say("your display name is " .. ns.core:displayName() .. ".") else say(MESSAGES[reason]) end
end

function commands.feed()
  ns.Panel.show("feed")
end

function commands.roster()
  ns.Panel.show("roster")
end

function commands.trophies()
  ns.Panel.show("trophies")
end

function ns.sayPosted(id, result)
  if id then
    say(result .. " is up for your Crew. See /bff spares.")
  else
    say(MESSAGES[result])
  end
end

function commands.spares(rest)
  local sub, link = rest:match("^(%S*)%s*(.-)$")
  if sub:lower() ~= "add" then return ns.Panel.show("spares") end
  ns.sayPosted(ns.Bags.postLink(ns.core, link))
end

function commands.playtimes()
  ns.Panel.showPlayTimes(nil)
end

function commands.story()
  ns.Panel.show("story")
end

function commands.professions()
  ns.Panel.show("professions")
end

function commands.catches()
  ns.Panel.show("catches")
end

function commands.dungeons()
  ns.Panel.show("dungeons")
end

function commands.quests()
  ns.Panel.show("quests")
end

function commands.whatsnew()
  ns.Panel.show("whatsnew")
end

function commands.settings()
  ns.Panel.show("settings")
end

function commands.minimap()
  ns.core:setMinimapShown(true)
  say("minimap button shown.")
end

function commands.leave()
  if ns.core:crew() then ns.confirmLeave() else say(MESSAGES.noCrew) end
end

function commands.sim(rest)
  if rest == "stop" then
    if sandbox then ns.Sim.stop() else say("/bff sim isn't running.") end
  elseif rest == "ding" then
    local name = ns.Sim.ding()
    say(name and name .. " dinged." or "/bff sim isn't running.")
  elseif rest == "fish" then
    local name, itemId = ns.Sim.fish()
    say(name and ("%s caught item %d. See /bff catches."):format(name, itemId) or "/bff sim isn't running.")
  else
    ns.Sim.enter(rest == "crowd")
  end
end

function commands.report()
  ns.Report.show()
end

function commands.debug(rest)
  if rest:lower() == "traffic" then
    return ns.TrafficWindow.toggle(sandbox and sandbox.link or ns.ChannelLink)
  end
  if rest:lower() ~= "sync" then return say("Use /bff debug sync for the trace or /bff debug traffic for the graph.") end
  ns.setSyncTrace(not syncTrace)
  say(syncTrace and "sync trace on. /bff debug sync turns it off." or "sync trace off.")
end

local function isDev()
  return ns.Sim ~= nil
end

local function sayLines(lines)
  say(lines[1])
  for i = 2, #lines do print(lines[i]) end
end

function commands.help(rest)
  local word = rest:match("^%S*")
  if word == "" then return sayLines(ns.Commands.help(isDev())) end
  local lines = ns.Commands.helpFor(word, isDev())
  if lines then sayLines(lines) else say(ns.Commands.unknown(word, isDev())) end
end

SLASH_BFF1 = "/bff"
SlashCmdList.BFF = function(input)
  if not ns.core then return end
  local command, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
  command = command:lower()
  if command == "" then
    return ns.Panel.toggle()
  end
  local name = ns.Commands.resolve(command, isDev())
  if name then
    commands[name](rest)
  else
    say(ns.Commands.unknown(command, isDev()))
  end
end

-- WoW: Key Bindings labels Bindings.xml entries from BINDING_HEADER_ and BINDING_NAME_ globals.
BINDING_HEADER_BFF = "BFF"
BINDING_NAME_BFF_TOGGLE = "Open or close the BFF panel"

function BFF_TogglePanel()
  if ns.core then ns.Panel.toggle() end
end
