local _, ns = ...

local Snapshot = {}
ns.Snapshot = Snapshot

local EVENTS = {
  "PLAYER_ENTERING_WORLD",
  "PLAYER_LEVEL_UP",
  "PLAYER_XP_UPDATE",
  "ZONE_CHANGED_NEW_AREA",
  "PLAYER_DEAD",
  "PLAYER_ALIVE",
  "PLAYER_UNGHOST",
  "PLAYER_MONEY",
  "SKILL_LINES_CHANGED",
}
local BACK_TO_LIFE_EVENTS = { PLAYER_ALIVE = true, PLAYER_UNGHOST = true }
local PROFESSION_EVENTS = { PLAYER_ENTERING_WORLD = true, SKILL_LINES_CHANGED = true }

local level = 0
local zone
local money
local professions

local PROFESSION_API = {
  getProfessions = GetProfessions,
  getProfessionInfo = GetProfessionInfo,
  isSecret = issecretvalue,
}
local function readProfessions()
  if not (GetProfessions and GetProfessionInfo) then return end
  professions = ns.Professions.read(PROFESSION_API, professions)
end

local QUEST_EVENTS = { QUEST_ACCEPTED = true, QUEST_REMOVED = true, QUEST_LOG_UPDATE = true }
local QUEST_READ_DELAY = 0.5
local questLog
local questReadDue = false
local QUEST_API = C_QuestLog and {
  getNumEntries = C_QuestLog.GetNumQuestLogEntries,
  getInfo = C_QuestLog.GetInfo,
  isPushable = C_QuestLog.IsPushableQuest,
  getObjectives = C_QuestLog.GetQuestObjectives,
  isComplete = C_QuestLog.IsComplete,
  isSecret = issecretvalue,
}

local function readQuests(core)
  questReadDue = false
  if not (QUEST_API and QUEST_API.getNumEntries and QUEST_API.getInfo and QUEST_API.isPushable) then return end
  questLog = ns.Quests.read(QUEST_API, questLog)
  if questLog then core:questLog(questLog) end
end

-- WoW: at login the quest log can read as empty until the first
-- QUEST_LOG_UPDATE, which reads it again.
local function readQuestsAtStart(core)
  if not (QUEST_API and QUEST_API.getNumEntries and QUEST_API.getInfo and QUEST_API.isPushable) then return end
  local log = ns.Quests.read(QUEST_API)
  if log and #log.quests > 0 then
    questLog = log
    core:questLog(log)
  end
end

-- WoW: QUEST_LOG_UPDATE fires often and in bursts; QUEST_REMOVED passes the
-- questID of a quest handed in or abandoned.
local function questEvent(core, event, questId)
  if event == "QUEST_REMOVED" and type(questId) == "number" then core:questRemoved(questId) end
  if questReadDue then return end
  questReadDue = true
  C_Timer.After(QUEST_READ_DELAY, function() readQuests(core) end)
end

function Snapshot.character()
  local guid = UnitGUID("player")
  if not guid then return nil end

  -- WoW: PLAYER_LEVEL_UP fires before UnitLevel catches up.
  level = math.max(level, UnitLevel("player"))
  -- WoW: GetRealZoneText reads empty while loading.
  local currentZone = GetRealZoneText()
  if currentZone and currentZone ~= "" then zone = currentZone end
  local currentMoney = GetMoney()
  if type(currentMoney) == "number" and not (issecretvalue and issecretvalue(currentMoney)) then
    money = currentMoney
  end

  local _, classFilename = UnitClass("player")
  local _, raceFile = UnitRace("player")
  -- WoW: on Forever UnitName's second value is the last name (retail's realm).
  local name, lastName = UnitName("player")
  if (issecretvalue and issecretvalue(lastName)) or type(lastName) ~= "string" or lastName == "" then
    lastName = nil
  end
  return {
    guid = guid,
    name = name,
    lastName = lastName,
    classFilename = classFilename,
    raceFile = raceFile,
    sex = UnitSex("player"),
    level = level,
    xp = UnitXP("player"),
    maxXp = UnitXPMax("player"),
    zone = zone,
    deaths = BFF_CharacterDB.deaths,
    money = money,
    professions = professions,
  }
end

local function locate()
  if IsInInstance() then
    local name = GetInstanceInfo()
    if type(name) == "string" and name ~= "" then return { instance = name } end
    return nil
  end
  local mapId = C_Map.GetBestMapForUnit("player")
  if not mapId then return nil end
  local position = C_Map.GetPlayerMapPosition(mapId, "player")
  if not position then return nil end
  local x, y = position:GetXY()
  if type(x) ~= "number" or type(y) ~= "number" then return nil end
  if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then return nil end
  return { mapId = mapId, x = x, y = y }
end

function Snapshot.locate()
  local ok, location = pcall(locate)
  return ok and location or nil
end

-- WoW: Enum.UIMapType numbers a zone 3; continents are 2, and caves and micro maps are above 3.
local ZONE_MAP = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
local MOST_PARENTS = 10
local zones = {}

local function findZone(mapId)
  for _ = 1, MOST_PARENTS do
    local info = C_Map.GetMapInfo(mapId)
    if not info then return nil end
    if info.mapType == ZONE_MAP then return mapId end
    mapId = info.parentMapID
  end
  return nil
end

function Snapshot.zoneOf(mapId)
  if not zones[mapId] then
    local ok, found = pcall(findZone, mapId)
    zones[mapId] = ok and found or nil
  end
  return zones[mapId]
end

local function readable(value)
  if issecretvalue and issecretvalue(value) then return nil end
  return value
end

local function groupUnits()
  local units = {}
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
  else
    units[1] = "player"
    for i = 1, 4 do units[#units + 1] = "party" .. i end
  end
  return units
end

function Snapshot.party()
  local party = {}
  for _, unit in ipairs(groupUnits()) do
    if UnitExists(unit) then
      local name, lastName = UnitName(unit)
      name, lastName = readable(name), readable(lastName)
      if lastName == "" then lastName = nil end
      party[#party + 1] = { guid = readable(UnitGUID(unit)), name = name, lastName = lastName }
    end
  end
  return party
end

local function encounter(encounterID, success)
  local _, instanceType = GetInstanceInfo()
  success = readable(success)
  -- WoW: the wiki has ENCOUNTER_END's success as 1 or 0; a boolean is taken too.
  if success == 1 then success = true elseif success == 0 then success = false end
  if type(success) ~= "boolean" then success = nil end
  return {
    encounterId = readable(encounterID),
    success = success,
    instanceType = readable(instanceType),
    party = Snapshot.party(),
  }
end

function Snapshot.encounter(encounterID, _, _, _, success)
  local ok, result = pcall(encounter, encounterID, success)
  return ok and result or nil
end

-- WoW: Fishing's cast events can hide their spell from addons, and there
-- are 12 Fishing spells, so IsFishingLoot() alone tells a catch.
local CATCH_API = {
  isFishingLoot = IsFishingLoot,
  getNumLootItems = GetNumLootItems,
  getLootSlotLink = GetLootSlotLink,
  getLootSlotInfo = GetLootSlotInfo,
  zone = GetRealZoneText,
  subzone = GetSubZoneText,
  mapId = function() return C_Map.GetBestMapForUnit("player") end,
  itemClass = C_Item and C_Item.GetItemInfoInstant and function(itemId)
    local _, _, _, _, _, classId, subclassId = C_Item.GetItemInfoInstant(itemId)
    return classId, subclassId
  end or nil,
  isSecret = issecretvalue,
}

function Snapshot.catch()
  if not (IsFishingLoot and GetNumLootItems and GetLootSlotLink and GetLootSlotInfo) then return nil end
  return ns.Catches.read(CATCH_API)
end

local function call(name)
  return function(...)
    local fn = _G[name]
    if fn then return fn(...) end
  end
end
local RARE_API = {
  unitGUID = call("UnitGUID"),
  unitName = call("UnitName"),
  unitClassification = call("UnitClassification"),
  unitIsDead = call("UnitIsDead"),
  unitIsTapDenied = call("UnitIsTapDenied"),
  getNumLootItems = call("GetNumLootItems"),
  getLootSourceInfo = call("GetLootSourceInfo"),
  zone = call("GetRealZoneText"),
  subzone = call("GetSubZoneText"),
  mapId = function() return C_Map.GetBestMapForUnit("player") end,
  isSecret = issecretvalue,
}

local RARE_EVENTS = {
  "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED",
  "LOOT_READY", "LOOT_CLOSED", "PLAYER_TARGET_DIED", "PLAYER_REGEN_ENABLED", "PARTY_KILL",
}

local function watchRares(core)
  local watch = ns.Rares.watch(RARE_API)
  local lootRead = false
  local function report(kills, info)
    local results = {}
    if info.elite then core:eliteKilled() end
    for i, kill in ipairs(kills) do
      local changed, reason = core:rareKilled(kill)
      results[i] = changed and "recorded" or reason
    end
    if ns.rareSink then pcall(ns.rareSink, info, kills, results) end
  end
  local frame = CreateFrame("Frame")
  for _, event in ipairs(RARE_EVENTS) do pcall(frame.RegisterEvent, frame, event) end
  frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_TARGET_CHANGED" then
      report({}, watch:see("target"))
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
      report({}, watch:see("mouseover"))
    elseif event == "NAME_PLATE_UNIT_ADDED" then
      local unit = ...
      if type(unit) == "string" and not (issecretvalue and issecretvalue(unit)) then report({}, watch:see(unit)) end
    elseif event == "LOOT_READY" then
      if lootRead then return end
      lootRead = true
      report(watch:loot())
    elseif event == "LOOT_CLOSED" then
      lootRead = false
    elseif event == "PLAYER_TARGET_DIED" or event == "PLAYER_REGEN_ENABLED" then
      local kill, info = watch:targetDied()
      info.event = event
      report(kill and { kill } or {}, info)
    elseif event == "PARTY_KILL" then
      local kill, info = watch:partyKill(...)
      report(kill and { kill } or {}, info)
    end
  end)
end

local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo

-- WoW: asking starts loading an uncached item, and GET_ITEM_INFO_RECEIVED
-- says when it has.
function Snapshot.itemLink(itemString)
  local _, link = getItemInfo(itemString)
  return link
end

local GIVE_UP_LOADING = 10
local questAsked, questUnknown = {}, {}

-- WoW: QUEST_DATA_LOAD_RESULT passes (questID, success); success is false for
-- an ID this client has no quest for.
function Snapshot.questLoaded(questId, success)
  if type(questId) == "number" and success == false then questUnknown[questId] = true end
end

-- WoW: asking for a quest outside your log starts loading it, and
-- QUEST_DATA_LOAD_RESULT says when it has.
function Snapshot.questTitle(questId)
  if not C_QuestLog or not C_QuestLog.GetTitleForQuestID then return nil end
  local title = C_QuestLog.GetTitleForQuestID(questId)
  if issecretvalue and issecretvalue(title) then return nil end
  if type(title) == "string" and title ~= "" then return title end
  if questUnknown[questId] then return false end
  local now = GetTime()
  if questAsked[questId] and now - questAsked[questId] > GIVE_UP_LOADING then return false end
  if not questAsked[questId] then
    questAsked[questId] = now
    if C_QuestLog.RequestLoadQuestByID then C_QuestLog.RequestLoadQuestByID(questId) end
  end
  return nil
end

-- WoW: Enum.QuestTag numbers a quest's tag; Dungeon is 81 and Raid 62.
local GROUP_TAGS = {
  [Enum and Enum.QuestTag and Enum.QuestTag.Dungeon or 81] = true,
  [Enum and Enum.QuestTag and Enum.QuestTag.Raid or 62] = true,
}

local tagAsked = {}

-- WoW: GetQuestTagInfo answers nil until the quest's data has loaded, and its
-- tagName is in the client's language.
function Snapshot.questTag(questId)
  if not C_QuestLog or not C_QuestLog.GetQuestTagInfo then return nil end
  local info = C_QuestLog.GetQuestTagInfo(questId)
  if issecretvalue and issecretvalue(info) then return nil end
  if info == nil and not tagAsked[questId] then
    tagAsked[questId] = true
    if C_QuestLog.RequestLoadQuestByID then C_QuestLog.RequestLoadQuestByID(questId) end
  end
  if type(info) ~= "table" then return nil end
  local id, name = info.tagID, info.tagName
  if issecretvalue and (issecretvalue(id) or issecretvalue(name)) then return nil end
  if not GROUP_TAGS[id] or type(name) ~= "string" or name == "" then return nil end
  return name
end

function Snapshot.questDone(questId)
  if not C_QuestLog or not C_QuestLog.IsQuestFlaggedCompleted then return false end
  local done = C_QuestLog.IsQuestFlaggedCompleted(questId)
  if issecretvalue and issecretvalue(done) then return false end
  return done == true
end

function Snapshot.requiredLevel(link)
  return (select(5, getItemInfo(link)))
end

local windows = { vendor = false, auction = false }
local professionWindows = {}
local function flag(ask, ...)
  if not ask then return false end
  local value = ask(...)
  if issecretvalue and issecretvalue(value) then return false end
  return value and true or false
end

-- WoW: GetShapeshiftFormID: cat 1, travel 3, aquatic 4, bear 5, dire bear 8,
-- Ghost Wolf 16, moonkin 31 and 35.
local FORM_IDS = { [1] = "cat", [3] = "travel", [4] = "seal", [5] = "bear", [8] = "bear", [16] = "wolf",
  [31] = "moonkin", [35] = "moonkin" }
local FORM_CLASSES = { DRUID = true, SHAMAN = true }
-- WoW: Ghost Wolf can read as no form while its aura (this spell) shows.
local GHOST_WOLF = 2645
-- WoW: under Midnight's restrictions the form reads secret in combat.
local lastForm = nil
local playerClass = nil

local function askSafely(ask, ...)
  if not ask then return nil end
  local ok, value = pcall(ask, ...)
  if not ok or (issecretvalue and issecretvalue(value)) then return nil, true end
  return value
end

local function form(inCombat)
  playerClass = playerClass or select(2, UnitClass("player"))
  if not FORM_CLASSES[playerClass] then return nil end
  if inCombat then return lastForm end
  local id, secret = askSafely(GetShapeshiftFormID)
  if secret then return lastForm end
  local found = FORM_IDS[id]
  if not found and playerClass == "SHAMAN" and C_UnitAuras then
    local aura, auraSecret = askSafely(C_UnitAuras.GetPlayerAuraBySpellID, GHOST_WOLF)
    if auraSecret then return lastForm end
    if aura then found = "wolf" end
  end
  lastForm = found
  return found
end

local function lineNamed(name)
  return ns.Professions.lineNamed(professions, readable(name))
end

-- WoW: the profession window can show someone else's linked or guild profession.
local function someoneElses()
  local ui = C_TradeSkillUI
  if not ui then return false end
  return askSafely(ui.IsTradeSkillLinked) == true or askSafely(ui.IsTradeSkillGuild) == true
end

-- WoW: Midnight names the open profession by C_TradeSkillUI.GetBaseProfessionInfo's
-- professionID; classic only by its localised name, GetTradeSkillLine's, or
-- GetCraftDisplaySkillLine's for the craft window (enchanting).
local function openProfession(window)
  if window == "craft" then return lineNamed((askSafely(GetCraftDisplaySkillLine))) or true end
  if someoneElses() then return nil end
  local info = C_TradeSkillUI and askSafely(C_TradeSkillUI.GetBaseProfessionInfo)
  if type(info) == "table" then
    local id = readable(info.professionID)
    if ns.Professions.workOf(id) then return id end
    local named = lineNamed(info.professionName)
    if named then return named end
  end
  return lineNamed((askSafely(GetTradeSkillLine))) or true
end

function Snapshot.doing()
  local inCombat = flag(InCombatLockdown)
  return {
    combat = inCombat,
    vendor = windows.vendor,
    auction = windows.auction,
    afk = flag(UnitIsAFK, "player"),
    resting = flag(IsResting),
    flying = flag(UnitOnTaxi, "player") or flag(IsFlying),
    form = form(inCombat),
    profession = professionWindows.trade or professionWindows.craft or nil,
  }
end

-- WoW: C_DateAndTime.IsDayTime and DIEL_CYCLE_CHANGED are Forever's, behind its minimap's sun and moon.
function Snapshot.daylight()
  if C_DateAndTime and C_DateAndTime.IsDayTime then return C_DateAndTime.IsDayTime() end
  return nil, GetGameTime()
end

-- WoW: registering an event the client doesn't have is an error.
local function knownEvent(event)
  return C_EventUtils and C_EventUtils.IsEventValid and C_EventUtils.IsEventValid(event) or false
end

local function watchDaylight(core)
  local event = "DIEL_CYCLE_CHANGED"
  if not knownEvent(event) then return end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent(event)
  frame:SetScript("OnEvent", function() core:daylightChanged() end)
end

local WINDOW_EVENTS = {
  MERCHANT_SHOW = { "vendor", true }, MERCHANT_CLOSED = { "vendor", false },
  AUCTION_HOUSE_SHOW = { "auction", true }, AUCTION_HOUSE_CLOSED = { "auction", false },
}
local PROFESSION_WINDOW_EVENTS = {
  TRADE_SKILL_SHOW = { "trade", "open" }, TRADE_SKILL_CLOSE = { "trade", "close" },
  TRADE_SKILL_LIST_UPDATE = { "trade", "update" }, TRADE_SKILL_DATA_SOURCE_CHANGED = { "trade", "update" },
  CRAFT_SHOW = { "craft", "open" }, CRAFT_CLOSE = { "craft", "close" },
}

local function professionWindow(event)
  local window, change = event[1], event[2]
  if change == "close" then
    professionWindows[window] = nil
  elseif change == "open" or professionWindows[window] ~= nil then
    professionWindows[window] = openProfession(window) or false
  end
end

-- WoW: Legacy Points are the Legacy Track's renown level (major faction 2802), account-wide; 0 until unlocked or loaded.
local LEGACY_TRACK = 2802

function Snapshot.legacyPoints()
  if not (C_MajorFactions and C_MajorFactions.GetCurrentRenownLevel) then return nil end
  local points = askSafely(C_MajorFactions.GetCurrentRenownLevel, LEGACY_TRACK)
  if type(points) ~= "number" or points <= 0 then return nil end
  return points
end

local function readLegacy(core)
  local points = Snapshot.legacyPoints()
  if points then core:legacyPoints(points) end
end

-- WoW: MAJOR_FACTION_RENOWN_LEVEL_CHANGED passes (majorFactionID, newRenownLevel, oldRenownLevel).
local function watchLegacy(core)
  local event = "MAJOR_FACTION_RENOWN_LEVEL_CHANGED"
  readLegacy(core)
  if not knownEvent(event) then return end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent(event)
  frame:SetScript("OnEvent", function(_, _, factionId)
    if readable(factionId) == LEGACY_TRACK then readLegacy(core) end
  end)
end

local function watchGroup(core)
  local function tell()
    local ok, party = pcall(Snapshot.party)
    if ok then core:group(party) end
  end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("GROUP_ROSTER_UPDATE")
  frame:SetScript("OnEvent", tell)
  tell()
end

local function watchDoing(core)
  local frame = CreateFrame("Frame")
  for event in pairs(WINDOW_EVENTS) do frame:RegisterEvent(event) end
  for event in pairs(PROFESSION_WINDOW_EVENTS) do
    if knownEvent(event) then frame:RegisterEvent(event) end
  end
  frame:RegisterEvent("QUEST_TURNED_IN")
  if knownEvent("UNIT_SPELLCAST_SUCCEEDED") then frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player") end
  frame:SetScript("OnEvent", function(_, event, ...)
    local window = WINDOW_EVENTS[event]
    if window then
      windows[window[1]] = window[2]
    elseif PROFESSION_WINDOW_EVENTS[event] then
      professionWindow(PROFESSION_WINDOW_EVENTS[event])
    elseif event == "QUEST_TURNED_IN" then
      core:questHandedIn()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
      core:gathered(readable((select(3, ...))))
    end
  end)
end

function Snapshot.start(core)
  BFF_CharacterDB = BFF_CharacterDB or {}
  BFF_CharacterDB.deaths = BFF_CharacterDB.deaths or 0
  ns.Deaths.checkAlive(BFF_CharacterDB, UnitIsDeadOrGhost("player"))

  local function countDeathsElsewhere()
    BFF_CharacterDB.deaths = math.max(BFF_CharacterDB.deaths, core:deaths(UnitGUID("player")))
  end

  local function update()
    countDeathsElsewhere()
    local character = Snapshot.character()
    if character then core:updateOwn(character) end
  end

  local frame = CreateFrame("Frame")
  for _, event in ipairs(EVENTS) do frame:RegisterEvent(event) end
  for event in pairs(QUEST_EVENTS) do frame:RegisterEvent(event) end
  readProfessions()
  frame:SetScript("OnEvent", function(_, event, ...)
    if QUEST_EVENTS[event] then return questEvent(core, event, ...) end
    if event == "PLAYER_LEVEL_UP" then
      level = math.max(level, (...))
    elseif event == "PLAYER_DEAD" then
      local _, instanceType = GetInstanceInfo()
      countDeathsElsewhere()
      ns.Deaths.died(BFF_CharacterDB, instanceType)
    elseif BACK_TO_LIFE_EVENTS[event] then
      ns.Deaths.checkAlive(BFF_CharacterDB, UnitIsDeadOrGhost("player"))
    end
    if PROFESSION_EVENTS[event] then readProfessions() end
    if event == "PLAYER_ENTERING_WORLD" then readLegacy(core) end
    update()
  end)
  update()
  readQuestsAtStart(core)
  watchDoing(core)
  watchRares(core)
  watchGroup(core)
  watchDaylight(core)
  watchLegacy(core)
end
