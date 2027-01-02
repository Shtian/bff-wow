local _, ns = ...

local Sim = {}
ns.Sim = Sim

local DAY = 24 * 60 * 60
-- WoW: Forever's level cap is 60.
local MAX_LEVEL = 60
local BASE_LEVEL = 24
local LOGOUT_AFTER = 20
local CAMP_NEWS_AFTER = 5

-- WoW: Forever's encounter IDs aren't known yet.
local SIM_BOSS = 900000
local SIM_FINALS = {}
for _, dungeon in ipairs(ns.Core.DUNGEONS) do
  if dungeon.kind == "dungeon" or dungeon.kind == "raid" then SIM_FINALS[SIM_BOSS + dungeon.index] = dungeon.name end
end

local PROFESSIONS = {
  alchemy = { 171, "Alchemy", 136240 },
  herbalism = { 182, "Herbalism", 136246 },
  mining = { 186, "Mining", 136248 },
  blacksmithing = { 164, "Blacksmithing", 136241 },
  tailoring = { 197, "Tailoring", 136249 },
  skinning = { 393, "Skinning", 134366 },
  enchanting = { 333, "Enchanting", 136244 },
  engineering = { 202, "Engineering", 136243 },
  leatherworking = { 165, "Leatherworking", 136247 },
  firstAid = { 129, "First Aid", 135966, true },
  fishing = { 356, "Fishing", 136245, true },
  cooking = { 185, "Cooking", 133971, true },
}

local function professions(...)
  local list = {}
  for i = 1, select("#", ...), 3 do
    local key, skill, max = select(i, ...)
    local p = PROFESSIONS[key]
    list[#list + 1] = { skillLine = p[1], name = p[2], icon = p[3], skill = skill, max = max, secondary = p[4] }
  end
  return list
end

local MEMBERS = {
  { name = "Simone", characters = {
    { name = "Simone", raceFile = "Gnome", sex = 3, classFilename = "MAGE", levelOffset = 2, zone = "Westfall",
      professions = professions("herbalism", 280, 300, "alchemy", 287, 300, "cooking", 300, 300) },
    { name = "Simonette", raceFile = "Human", sex = 3, classFilename = "PRIEST", levelOffset = -8, zone = "Darkshore", ago = 2 * DAY,
      professions = professions("tailoring", 140, 150, "firstAid", 150, 150) },
  } },
  { name = "Simbad", main = 2, characters = {
    { name = "Simbad", raceFile = "Dwarf", sex = 2, classFilename = "ROGUE", levelOffset = 10, zone = "Redridge Mountains",
      professions = professions("skinning", 120, 150, "fishing", 211, 225) },
    { name = "Simbadsson", raceFile = "Orc", sex = 2, classFilename = "WARRIOR", levelOffset = -1, zone = "Wetlands", ago = DAY,
      professions = professions("mining", 290, 300, "blacksmithing", 262, 300) },
  } },
  { name = "Simba", offline = true, characters = {
    { name = "Simba", raceFile = "NightElf", sex = 2, classFilename = "DRUID", levelOffset = 6, zone = "Teldrassil",
      professions = professions("skinning", 240, 300, "leatherworking", 225, 300, "fishing", 90, 150) },
    { name = "Simbalina", raceFile = "Troll", sex = 3, classFilename = "HUNTER", levelOffset = -15, zone = "Durotar", ago = 40 * DAY,
      professions = professions("engineering", 175, 225, "mining", 160, 225) },
  } },
  { name = "Mirelle", offline = true, characters = {
    { name = "Mirelle", raceFile = "Dwarf", sex = 3, classFilename = "PALADIN", levelOffset = -5, zone = "Darkshore",
      professions = professions("enchanting", 260, 300, "tailoring", 300, 300, "firstAid", 225, 300, "cooking", 120, 150) },
  } },
}

local CROWD = {
  { name = "Simeon", characters = { { name = "Simeon", raceFile = "Gnome", sex = 2, classFilename = "WARLOCK", levelOffset = 1, zone = "Duskwood" } } },
  { name = "Simka", characters = { { name = "Simka", raceFile = "Tauren", sex = 3, classFilename = "SHAMAN", levelOffset = -2, zone = "The Barrens" } } },
  { name = "Simmy", characters = { { name = "Simmy", raceFile = "Skyborne", sex = 2, classFilename = "HUNTER", levelOffset = 3, zone = "Ashenvale" } } },
  { name = "Simara", offline = true, characters = {
    { name = "Simara", raceFile = "Scourge", sex = 3, classFilename = "PRIEST", levelOffset = 0, zone = "Westfall" } } },
  { name = "Simbo", characters = { { name = "Simbo", raceFile = "Human", sex = 2, classFilename = "WARRIOR", levelOffset = -4, zone = "Redridge Mountains" } } },
  { name = "Simrit", characters = { { name = "Simrit", raceFile = "Troll", sex = 2, classFilename = "ROGUE", levelOffset = 5, zone = "Stranglethorn Vale" } } },
  { name = "Simeo", offline = true, characters = {
    { name = "Simeo", raceFile = "Tauren", sex = 2, classFilename = "DRUID", levelOffset = -1, zone = "Duskwood" } } },
  { name = "Simonne", characters = { { name = "Simonne", raceFile = "Human", sex = 3, classFilename = "PALADIN", levelOffset = 2, zone = "Elwynn Forest" } } },
}

local ZONES = {
  "Elwynn Forest", "Westfall", "Duskwood", "Redridge Mountains", "Stormwind City",
  "Durotar", "The Barrens", "Ashenvale", "Stranglethorn Vale", "Ironforge",
}

-- WoW: classic-era clients and retail number uiMapIDs differently, and
-- Forever may have its own numbering.
local MAP_IDS = {
  ["Elwynn Forest"] = { 1429, 37 }, ["Westfall"] = { 1436, 52 }, ["Duskwood"] = { 1431, 47 },
  ["Redridge Mountains"] = { 1433, 49 }, ["Stormwind City"] = { 1453, 84 }, ["Durotar"] = { 1411, 1 },
  -- WoW: retail splits the Barrens; its Northern Barrens is 10.
  ["The Barrens"] = { 1413, 10 }, ["Ashenvale"] = { 1440, 63 }, ["Stranglethorn Vale"] = { 1434, 224 },
  ["Ironforge"] = { 1455, 87 }, ["Teldrassil"] = { 1438, 57 }, ["Darkshore"] = { 1439, 62 },
  ["Wetlands"] = { 1437, 56 },
}
local MAP_ALIASES = { ["The Barrens"] = "Northern Barrens" }
-- WoW: inside an instance the C_Map tree can't be read; back out it can.
local resolved = {}

local function named(info, zone)
  return info and (info.name == zone or info.name == MAP_ALIASES[zone])
end

local function rootMap()
  local id = C_Map.GetBestMapForUnit("player")
  local info = id and C_Map.GetMapInfo(id)
  while info and info.parentMapID and info.parentMapID ~= 0 do
    id = info.parentMapID
    info = C_Map.GetMapInfo(id)
  end
  return id
end

local function searchTree(zone)
  local root = rootMap()
  if not root then return nil end
  local wanted = { [Enum.UIMapType.Zone] = true, [Enum.UIMapType.City] = true }
  for _, info in ipairs(C_Map.GetMapChildrenInfo(root, nil, true) or {}) do
    if wanted[info.mapType] and named(info, zone) then return info.mapID end
  end
  return nil
end

local function mapIdFor(zone)
  if resolved[zone] then return resolved[zone] end
  local found
  for _, id in ipairs(MAP_IDS[zone] or {}) do
    if named(C_Map.GetMapInfo(id), zone) then
      found = id
      break
    end
  end
  found = found or searchTree(zone)
  resolved[zone] = found
  return found
end

local function spotIn(zone)
  local mapId = mapIdFor(zone)
  if not mapId then return nil end
  return { mapId = mapId, x = 0.3 + 0.4 * math.random(), y = 0.3 + 0.4 * math.random() }
end

local net
local ticker
local members
local yourId
local yourCore

local function guidFor(i, j)
  return ("Player-0-Sim%d-%d"):format(i, j)
end

local function character(i, j, spec, yourLevel)
  return {
    guid = guidFor(i, j), name = spec.name, classFilename = spec.classFilename,
    raceFile = spec.raceFile, sex = spec.sex,
    level = math.max(1, math.min(MAX_LEVEL, yourLevel + spec.levelOffset)), xp = 300 * j, maxXp = 1000 + 200 * i,
    zone = spec.zone, deaths = i + j, professions = spec.professions,
  }
end

local function playHistory(client, i, spec, yourLevel, now)
  local order = {}
  for j = #spec.characters, 1, -1 do order[#order + 1] = j end
  table.sort(order, function(a, b)
    return (spec.characters[a].ago or 0) > (spec.characters[b].ago or 0)
  end)
  for _, j in ipairs(order) do
    net.clock = now - (spec.characters[j].ago or 0)
    client.characters[j] = character(i, j, spec.characters[j], yourLevel)
    client.current = j
    client.character = client.characters[j]
    client:move(spotIn(client.character.zone))
    if client.core then client:play() else client:login() end
  end
  net.clock = now
  if spec.main then client.core:setMain(guidFor(i, spec.main)) end
end

local function playTimesHistory(i, now)
  local PlayTimes = ns.PlayTimes
  local current = PlayTimes.week(now)
  local weeks = {}
  for age = 0, PlayTimes.WEEKS - 1 do
    local week = current - age
    local slots = {}
    for day = 0, 6 do
      for hour = 0, 23 do
        local evening = day < 5 and hour >= 17 + i and hour <= 20 + i
        local weekend = day >= 5 and hour >= 12 + i and hour <= 15 + i
        if (evening and (week + day + i) % 3 ~= 0) or (weekend and (week + i) % 2 == 0) then
          slots[day * 24 + hour + 1] = 20 * 60
        end
      end
    end
    weeks[week] = slots
  end
  return { since = now - 30 * 24 * 60 * 60, weeks = weeks }
end

local QUEST_POOL = { first = 1000, size = 160 }
local QUEST_ZONES = {
  "Westfall", "Duskwood", "Redridge Mountains", "The Barrens", "Ashenvale", "Stranglethorn Vale",
  "Wetlands", "Hillsbrad Foothills", "The Deadmines", "Scarlet Monastery",
}
local SHORTEST_LOG, LOG_SPREAD = 20, 16

local function stepFor(id, i, counts)
  local own = counts and counts[id]
  if not own or #own.objectives == 0 then return id % (ns.Quests.READY + 1) end
  local share = ((id + i) % (ns.Quests.READY + 1)) / ns.Quests.READY
  local objectives = {}
  for n, objective in ipairs(own.objectives) do
    objectives[n] = { done = math.floor(objective.needed * share), needed = objective.needed }
  end
  return ns.Quests.stepOf(objectives, share == 1)
end

local function questLog(i, yourLevel, own, counts)
  local headers, quests, headerOf, seen = {}, {}, {}, {}
  local function add(id, zone, level, shareable)
    if not headerOf[zone] then
      headers[#headers + 1] = zone
      headerOf[zone] = #headers
    end
    quests[#quests + 1] = { id = id, level = level, header = headerOf[zone], shareable = shareable == true,
      step = stepFor(id, i, counts) }
  end
  if ns.Quests.valid(own) then
    for n, quest in ipairs(own.q) do
      if (n + i) % 2 == 0 then
        seen[quest[1]] = true
        add(quest[1], own.h[quest[3]] or "Other", quest[2], quest[4])
      end
    end
  end
  local wanted = SHORTEST_LOG + (i * 7) % LOG_SPREAD
  local k = 0
  while #quests < wanted and #quests < ns.Quests.MAX do
    local id = QUEST_POOL.first + (i * 13 + k * 7) % QUEST_POOL.size
    k = k + 1
    if not seen[id] then
      seen[id] = true
      local zone = QUEST_ZONES[id % #QUEST_ZONES + 1]
      add(id, zone, math.max(1, yourLevel - 5 + id % 10), id % 3 == 0)
    end
  end
  return { headers = headers, quests = quests }
end

local UNLISTED = { 271647, 271648 }

local function fishUp(client)
  local itemId
  if math.random() < 0.1 then
    itemId = UNLISTED[math.random(#UNLISTED)]
  else
    local types = ns.Catches.TYPES
    local t = types[math.random(#types)]
    itemId = t.items[math.random(#t.items)]
  end
  client.core:caught({
    items = { { itemId = itemId, quantity = 1 } },
    zone = client.character.zone,
    mapId = client.location and client.location.mapId,
  })
  return itemId
end

local function fishHistory(client, i, now)
  if i > 2 then return end
  for day = 6, 1, -1 do
    net.clock = now - day * DAY + i * 3600
    fishUp(client)
  end
  net.clock = now
end

local function tellGroup()
  if not yourCore then return end
  local ok, party = pcall(ns.Snapshot.party)
  party = ok and party or {}
  for _, client in ipairs(members or {}) do
    if client.grouped and client.core then
      local c = client.character
      party[#party + 1] = { guid = c.guid, name = c.name, lastName = c.lastName }
    end
  end
  yourCore:group(party)
end

local sandbox
local selected = 1

function Sim.enter(crowd)
  BFF_CharacterDB.devSim = { crowd = crowd }
  C_UI.Reload()
end

function Sim.stop()
  BFF_CharacterDB.devSim = nil
  C_UI.Reload()
end

local function disconnect()
  ticker:Cancel()
  net, ticker, members = nil, nil, nil
  tellGroup()
  yourCore = nil
end

local function populate(core)
  local crew = core:startCrew(ns.defaultDisplayName()) or assert(core:startCrew("Tester"))
  local now = GetServerTime()
  local own = core:rows()[1]
  local yourLevel = own and own.level or 10
  if yourLevel > MAX_LEVEL then yourLevel = BASE_LEVEL end
  net = ns.FakeNet.new({
    clock = now, maxLevel = math.min(MAX_LEVEL, GetMaxLevelForPlayerExpansion()), finalBosses = SIM_FINALS,
    region = GetCurrentRegion(),
  })
  local you = net:attach(core)
  yourId = core.session.ledger:memberId()
  yourCore = core
  local code = crew.code
  local function inSimCrew()
    local current = core:crew()
    return current ~= nil and current.code == code
  end
  sandbox.link.send = function(message, to, progress, kind, shorter)
    if net and inSimCrew() then net:broadcast(you, message, to, progress, kind, shorter) end
  end
  sandbox.link.setTraffic = function(fn) you.onTraffic = fn end
  sandbox.link.state = function()
    local peers = 0
    for _, client in ipairs(members or {}) do
      if client.core and client.linkUp then peers = peers + 1 end
    end
    return { simulated = true, up = net ~= nil and inSimCrew(), peers = peers }
  end
  core:up()
  members = {}
  local current = members
  local specs = {}
  for _, spec in ipairs(MEMBERS) do specs[#specs + 1] = spec end
  if sandbox.options.crowd then
    for _, spec in ipairs(CROWD) do specs[#specs + 1] = spec end
  end
  for i, spec in ipairs(specs) do
    local client = net:add(spec.name, { whispersMissing = false })
    client.characters = {}
    playHistory(client, i, spec, yourLevel, now)
    fishHistory(client, i, now)
    client:join(crew.code, true)
    local yours = core.session.ledger:own()
    client:quests(questLog(i, yourLevel, yours and yours.quests, core.questCounts))
    if i % 2 == 1 then client.core:setQuestTogether(client.questLog.quests[1].id, true) end
    local saved = client.core.session.playTimes.saved
    for key, value in pairs(playTimesHistory(i, now)) do saved[key] = value end
    client.core.session.playTimesDue = true
    members[i] = client
    if spec.offline then
      C_Timer.After(LOGOUT_AFTER, function()
        if members == current and client.core then client:logout() end
      end)
    end
  end
  C_Timer.After(CAMP_NEWS_AFTER, function()
    if members ~= current then return end
    local simone, simba = members[1], members[3]
    if simone.core then simone:play({ deaths = (simone.character.deaths or 0) + 2 }) end
    if simba.core then simba:play({ level = net.maxLevel, xp = 0 }) end
  end)
  ticker = C_Timer.NewTicker(1, function()
    if not inSimCrew() then return disconnect() end
    net:step(GetServerTime())
    tellGroup()
  end)
  ns.Console.open(core)
end

function Sim.prepare(isInitialLogin)
  if isInitialLogin then BFF_CharacterDB.devSim = nil end
  local options = BFF_CharacterDB.devSim
  if not options then return end
  selected = options.selected or 1
  sandbox = {
    db = {}, options = options, start = populate,
    link = {
      send = function() end,
      sendCompact = function(shorter, encode, progress, kind)
        sandbox.link.send(encode(), nil, progress, kind, shorter)
      end,
      search = function(_, done)
        C_Timer.After(0, function() done(nil, "empty") end)
        return true
      end,
    },
  }
  return sandbox
end

function Sim.ding()
  if not net then return nil end
  local online = {}
  for _, client in ipairs(members) do
    if client.core then online[#online + 1] = client end
  end
  if #online == 0 then return nil end
  local client = online[math.random(#online)]
  client:play({ level = client.character.level + 1, xp = 0 })
  return client.character.name
end

function Sim.fish()
  if not net then return nil end
  local online = {}
  for _, client in ipairs(members) do
    if client.core then online[#online + 1] = client end
  end
  if #online == 0 then return nil end
  local client = online[math.random(#online)]
  return client.character.name, fishUp(client)
end

function Sim.isRunning()
  return net ~= nil
end

function Sim.members()
  local list = {}
  for i, client in ipairs(members or {}) do
    list[i] = { name = client.name, online = client.core ~= nil, character = client.character, grouped = client.grouped }
  end
  return list
end

local function otherZone(current)
  local zone
  repeat zone = ZONES[math.random(#ZONES)] until zone ~= current
  return zone
end

local function reactToYou(client, you)
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.memberId == you and entry.canReact and not entry.reacted then
        return client.core:react(entry.key)
      end
    end
  end
  return false
end

local function reactWith(client, reaction)
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.reaction == reaction and entry.canReact and not entry.reacted then
        return client.core:react(entry.key)
      end
    end
  end
  return false
end

local TEST_ITEMS = {
  { link = "|cff1eff00|Hitem:5191::::::::18:::::::|h[Cruel Barb]|h|r", level = 19 },
  { link = "|cff1eff00|Hitem:2042:1897:::::::20:::::::|h[Staff of Westfall]|h|r", level = 18 },
  { link = "|cff1eff00|Hitem:15210::::::-19:1238425:30:::::::|h[Raider Shortsword of the Monkey]|h|r", level = 15 },
}

local function offer(client, i)
  local item = TEST_ITEMS[(i - 1) % #TEST_ITEMS + 1]
  return client.core:postSpare(item.link, item.level)
end

local function claimYours(client, you)
  for _, row in ipairs(client.core:spares().crew) do
    if row.ownerId == you and row.canClaim then
      return client.core:claimSpare(row.ownerId, row.id)
    end
  end
  return false
end

local function skillUp(client)
  local known = client.character.professions
  if not known then return end
  local list = {}
  for i, p in ipairs(known) do
    list[i] = { skillLine = p.skillLine, name = p.name, icon = p.icon, skill = p.skill, max = p.max,
      secondary = p.secondary }
  end
  for _, p in ipairs(list) do
    for _, milestone in ipairs(ns.Professions.MILESTONES) do
      if p.skill < milestone then
        p.skill, p.max = milestone, math.max(p.max, milestone)
        client:play({ professions = list })
        return
      end
    end
  end
  local tailoring = PROFESSIONS.tailoring
  if #list < 2 then
    list[#list + 1] = { skillLine = tailoring[1], name = tailoring[2], icon = tailoring[3], skill = 1, max = 75 }
    client:play({ professions = list })
  end
end

local DOING = { { vendor = true }, { auction = true }, { combat = true }, { afk = true }, { resting = true },
  { flying = true } }

local FORMS = { "wolf", "bear", "cat", "travel", "seal", "moonkin" }

local INSTANCES = { "The Deadmines", "Molten Core" }

local function simulateDoing(client)
  local facts = {}
  for key, value in pairs(DOING[client.doingStep] or {}) do facts[key] = value end
  facts.form = FORMS[client.formStep]
  client.core:doing(facts)
end

local ACTIONS = {
  skill = skillUp,
  ding = function(client) client:play({ level = client.character.level + 1, xp = 0 }) end,
  xp = function(client)
    local c = client.character
    client:play({ xp = math.min(c.maxXp - 1, c.xp + math.floor(c.maxXp / 4)) })
  end,
  die = function(client) client:play({ deaths = (client.character.deaths or 0) + 1 }) end,
  zone = function(client)
    local zone = otherZone(client.character.zone)
    client:move(spotIn(zone))
    client:play({ zone = zone })
  end,
  max = function(client) client:play({ level = net.maxLevel, xp = 0 }) end,
  alt = function(client)
    client.current = client.current % #client.characters + 1
    client.character = client.characters[client.current]
    client:move(spotIn(client.character.zone))
    client:play()
  end,
  react = function(client) reactToYou(client, yourId) end,
  cheer = function(client) reactWith(client, "cheer") end,
  respects = function(client) reactWith(client, "respects") end,
  welcome = function(client) reactWith(client, "welcome") end,
  fish = fishUp,
  doing = function(client)
    client.doingStep = (client.doingStep or 0) % (#DOING + 1) + 1
    simulateDoing(client)
  end,
  form = function(client)
    client.formStep = (client.formStep or 0) % (#FORMS + 1) + 1
    simulateDoing(client)
  end,
  quest = function(client) client.core:questHandedIn() end,
  inside = function(client)
    client.insideStep = (client.insideStep or 0) % (#INSTANCES + 1) + 1
    local instance = INSTANCES[client.insideStep]
    if instance then
      client.outside = client.outside or client.character.zone
      client:move({ instance = instance })
      client:play({ zone = instance })
    else
      local zone = client.outside or otherZone(client.character.zone)
      client.outside = nil
      client:move(spotIn(zone))
      client:play({ zone = zone })
    end
  end,
  group = function(client) client.grouped = not client.grouped or nil end,
  offer = function(client, i) offer(client, i) end,
  claim = function(client) claimYours(client, yourId) end,
  online = function(client)
    if client.core then client:logout() else client:login() end
  end,
}

function Sim.act(i, action)
  local client = members and members[i]
  if not client or not ACTIONS[action] then return false end
  if action ~= "online" and not client.core then return false end
  ACTIONS[action](client, i)
  tellGroup()
  return true
end

local AWAY_LOGOUT_AFTER = 5

local function levelUp(client, levels)
  return { level = math.min(net.maxLevel, client.character.level + levels), xp = 0 }
end

local function playCharacter(client, j)
  client.current = j
  client.character = client.characters[j]
  client:play()
end

local AWAY = {
  function(client, i)
    local was = client.current
    local j
    for k, c in ipairs(client.characters) do
      if c.name == "Simonetta" then j = k end
    end
    if not j then
      j = #client.characters + 1
      client.characters[j] = {
        guid = guidFor(i, j), name = "Simonetta", raceFile = "Orc", sex = 3, classFilename = "WARLOCK",
        level = 1, xp = 0, maxXp = 400, zone = "Elwynn Forest", deaths = 0,
      }
    end
    playCharacter(client, j)
    client:play(levelUp(client, 4))
    playCharacter(client, was)
    client:play(levelUp(client, 3))
    client:play({ deaths = (client.character.deaths or 0) + 2 })
  end,
  function(client)
    client:play(levelUp(client, 2))
    client:play({ deaths = (client.character.deaths or 0) + 1 })
    playCharacter(client, client.current % #client.characters + 1)
    client:play(levelUp(client, 1))
  end,
  function(client)
    client:play({ level = net.maxLevel, xp = 0 })
  end,
}

function Sim.away(core)
  if not net then return nil, "notRunning" end
  local feed = core.session.feed
  feed.settle:restart()
  if core.linkUp then feed:linkUp() end
  local current = members
  for i, client in ipairs(members) do
    local wasOffline = not client.core
    if wasOffline then client:login() end
    if AWAY[i] then AWAY[i](client, i) end
    reactToYou(client, core.session.ledger:memberId())
    if wasOffline then
      C_Timer.After(AWAY_LOGOUT_AFTER, function()
        if members == current and client.core then client:logout() end
      end)
    end
  end
  return true
end

function Sim.goal(core)
  if not net then return nil, "notRunning" end
  local client
  for _, member in ipairs(members) do
    if member.core then client = client or member end
  end
  if not client then return nil, "nobodyOnline" end
  for _, goal in ipairs(core:goals()) do
    if goal.track == "deaths" then
      client:play({ deaths = (client.character.deaths or 0) + goal.goal - goal.value })
      return goal.rung
    end
  end
end

function Sim.clear(core, kind)
  if not net then return nil, "notRunning" end
  local party = {}
  for _, member in ipairs(members) do
    if member.core then party[#party + 1] = member end
  end
  if #party == 0 then return nil, "nobodyOnline" end
  local trophies = core:trophies()
  local grid = kind == "raid" and trophies.raids or trophies.dungeons
  local target
  for _, slot in ipairs(grid.slots) do
    if not slot.cleared then target = target or slot end
  end
  if not target then return nil, "allCleared" end
  local id
  for boss, name in pairs(SIM_FINALS) do
    if name == target.name then id = boss end
  end
  local group = {}
  for i, member in ipairs(party) do
    group[i] = { guid = member.character.guid, name = member.character.name }
  end
  for _, member in ipairs(party) do
    member.core:encounterEnded({
      encounterId = id, success = true, instanceType = kind == "raid" and "raid" or "party", party = group,
    })
  end
  return target.name
end

function Sim.rare(core)
  if not net then return nil, "notRunning" end
  local online = {}
  for _, member in ipairs(members) do
    if member.core then online[#online + 1] = member end
  end
  if #online == 0 then return nil, "nobodyOnline" end
  local target
  for _, slot in ipairs(core:trophies().rares.slots) do
    if not slot.slain then target = target or slot end
  end
  if not target then return nil, "allSlain" end
  local rare = ns.Rares.byId(target.npcId)
  local client = online[math.random(#online)]
  client.core:rareKilled({ npcId = rare.id, signal = "loot", zone = rare.zone })
  return client.character.name, rare.name
end

local function doSquare(client, key)
  local session = client.core.session
  local _, week = session.card:keys()
  if session.ledger:changeOwn(function(record) return ns.CrewCard.markDone(record, week, key, client.core.now()) end) then
    session:checkCard()
    session:ownChanged("card", "now")
    return true
  end
  return false
end

local function openSquare(client, epic)
  for i, square in ipairs(client.core:crewCard().squares) do
    local you = square.by[1] and square.by[1].you
    if (i == ns.CrewCard.MIDDLE) == epic and square.glyph and not you then return square end
  end
end

ACTIONS.square = function(client)
  local square = openSquare(client, false)
  if square then doSquare(client, square.key) end
end

local function someoneOnline()
  local online = {}
  for _, member in ipairs(members or {}) do
    if member.core then online[#online + 1] = member end
  end
  return online[1] and online[math.random(#online)] or nil
end

function Sim.square(epic)
  local client = someoneOnline()
  if not client then return nil, "log in a Member first" end
  local square = openSquare(client, epic)
  if not square then return nil, epic and "no epic this week" or client.name .. " has done them all" end
  doSquare(client, square.key)
  return client.name, square.words
end

local TRIES = 60

function Sim.finishCard(core)
  for _ = 1, TRIES do
    if core:crewCard().isFinished then return true end
    local open
    for i, square in ipairs(core:crewCard().squares) do
      if i ~= ns.CrewCard.MIDDLE and not square.isDone then open = open or square.key end
    end
    local client = someoneOnline()
    if not client then return false end
    doSquare(client, open)
    for _ = 1, 5 do net:step() end
  end
  return core:crewCard().isFinished
end

local function weekEarlier(card)
  if not card then return end
  card.w = card.w - 1
  weekEarlier(card.last)
end

local function endWeek(core)
  local session = core.session
  for _, record in session.ledger:records() do weekEarlier(record.card) end
  local patches = {}
  for week, patch in pairs(session.slot.quilt.patches) do patches[week - 1] = patch end
  session.slot.quilt.patches, session.slot.cardProgress = patches, nil
  session:checkCard()
end

function Sim.endWeek(core)
  endWeek(core)
  for _, member in ipairs(members or {}) do
    if member.core then endWeek(member.core) end
  end
end

local function isSimulated(record)
  local any = false
  for _, held in pairs(record.characters or {}) do
    if type(held.guid) ~= "string" or not held.guid:find("^Player%-0%-Sim%d") then
      return false
    end
    any = true
  end
  return any
end

function Sim.purge(core)
  if net then return nil, "running" end
  local count = 0
  for id, record in core.session.ledger:records() do
    if id ~= core.session.ledger:memberId() and not record.left and isSimulated(record) then
      local tombstone = {
        id = id, version = math.max(GetServerTime(), record.version + 1),
        displayName = record.displayName, left = true,
      }
      core:received(ns.Codec.encode({ type = "DATA", from = id, records = { tombstone } }))
      count = count + 1
    end
  end
  return count
end

local Console = {}
ns.Console = Console

local Skin = ns.Skin

local WIDTH = 500
local HEIGHT = 510
local INSET = 12
local MAX_LINES = 5000

local SENT = "ffd14a"
local RECEIVED = "70e370"
local EVENT = "8fb6ff"
local LINK = "c0a0ff"
local DIM = "8c8a99"
local TRACE = "e0a070"

local ACTION_GROUPS = {
  { "Character", { { "ding", "Ding" }, { "xp", "Gain XP" }, { "max", "Max level" },
    { "die", "Die" }, { "zone", "Change zone" }, { "alt", "Switch Alt" },
    { "skill", "Skill" }, { "fish", "Fish" }, { "quest", "Turn in quest" }, { "square", "Card square" } } },
  { "Status", { { "doing", "Doing" }, { "form", "Form" }, { "inside", "Instance" }, { "group", "Group" } }, 2 },
  { "Reactions and Spares", { { "cheer", "Cheer" }, { "respects", "Respects" }, { "welcome", "Welcome" },
    { "react", "React to me" }, { "offer", "Offer Spare" }, { "claim", "Claim mine" } } },
}

local frame
local watched
local showChanged = false

local function color(hex, text)
  return "|cff" .. hex .. text .. "|r"
end

local function log(text)
  if not frame then return end
  frame.log:AddMessage(color(DIM, date("%H:%M:%S")) .. "  " .. text)
end

ns.traceSink = function(stamp, text)
  if not frame then return false end
  frame.log:AddMessage(color(DIM, stamp) .. "  " .. color(TRACE, "trace  ") .. text)
  return true
end

local function nameOf(id)
  if id == watched.session.ledger:memberId() then return "you" end
  for _, client in ipairs(members or {}) do
    if client.memberId == id then return client.name end
  end
  for _, row in ipairs(watched:rows()) do
    if row.memberId == id then return row.displayName or row.name end
  end
  return id
end

local function describeRecord(record)
  local latest
  for _, c in pairs(record.characters or {}) do
    if not latest or (c.lastPlayed or 0) > (latest.lastPlayed or 0) then latest = c end
  end
  local who = record.displayName or nameOf(record.id)
  if not latest then return who end
  return ("%s: %s L%s %s, %s deaths"):format(who, latest.name, latest.level, latest.zone or "?", latest.deaths or 0)
end

local function describe(message)
  local kind = ns.Compact.kind(message)
  if kind then return kind .. " (compact)" end
  local decoded, reason = ns.Codec.decode(message)
  if type(decoded) ~= "table" then return color(DIM, "undecodable (" .. tostring(reason) .. ")") end
  if decoded.type == "DIGEST" then
    local n = 0
    for _ in pairs(decoded.versions or {}) do n = n + 1 end
    return ("DIGEST %d version%s"):format(n, n == 1 and "" or "s"), decoded.from
  elseif decoded.type == "DATA" then
    local parts = {}
    for _, record in ipairs(decoded.records or {}) do parts[#parts + 1] = describeRecord(record) end
    return "DATA " .. table.concat(parts, "; "), decoded.from
  end
  return tostring(decoded.type), decoded.from
end

local function onEvent(event, arg)
  if event == "changed" then
    if showChanged then log(color(DIM, "changed")) end
  elseif event == "feedEntry" then
    log(color(EVENT, "feed  ") .. arg.text)
  elseif event == "reaction" then
    log(color(EVENT, "reaction  ") .. arg.text)
  elseif event == "spare" then
    log(color(EVENT, "spare  ") .. arg.text)
  elseif event == "pocketCampAnimation" then
    log(color(EVENT, "pocket camp  ") .. arg.kind .. (arg.memberId and "  " .. nameOf(arg.memberId) or ""))
  elseif event == "campReaction" then
    log(color(EVENT, "camp  ") .. arg.kind .. "  " .. nameOf(arg.memberId))
  elseif event == "awaySummary" then
    log(color(EVENT, "away summary  ") .. tostring(arg.count) .. " entries from " .. #arg.members .. " Members")
  else
    log(color(EVENT, event) .. (arg ~= nil and "  " .. tostring(arg) or ""))
  end
end

local function watch(core)
  if watched then return end
  watched = core

  local link = core.link
  core.link = {
    search = link.search,
    inChannel = link.inChannel,
    sendCompact = link.sendCompact and function(shorter, encode, progress, kind)
      log(color(SENT, "-> sent  ") .. (describe(shorter.text)))
      return link.sendCompact(shorter, encode, progress, kind)
    end,
    send = function(message, to, progress, kind)
      log(color(SENT, "-> sent  ") .. (describe(message)) .. (to and (" to " .. to) or ""))
      return link.send(message, to, progress, kind)
    end,
    whisper = link.whisper and function(message, names)
      log(color(SENT, "-> whispered  ") .. (describe(message)) .. " to " .. table.concat(names, ", "))
      return link.whisper(message, names)
    end,
  }

  local listener = core.listener
  core.listener = function(event, ...)
    onEvent(event, ...)
    return listener(event, ...)
  end

  local received, up, down, gone = core.received, core.up, core.down, core.gone
  function core.received(self, message, sender)
    local text, from = describe(message)
    if from ~= self.session.ledger:memberId() then
      log(color(RECEIVED, "<- " .. (from and nameOf(from) or "?") .. "  ") .. text)
    end
    return received(self, message, sender)
  end
  function core.up(self)
    log(color(LINK, "link up"))
    return up(self)
  end
  function core.down(self)
    log(color(LINK, "link down"))
    return down(self)
  end
  function core.gone(self, name)
    log(color(LINK, "gone  ") .. tostring(name))
    return gone(self, name)
  end
end

local function label(parent, text, x, y, font, tint)
  local line = Skin.label(parent, font or "small", tint or Skin.MUTED)
  line:SetPoint("TOPLEFT", x, -y)
  line:SetText(text)
  return line
end

local function button(parent, text, x, y, width, click, primary)
  local control = Skin.button(parent, text, click, primary)
  control:SetWidth(width)
  control:SetPoint("TOPLEFT", x, -y)
  return control
end

local function page(top)
  local pane = CreateFrame("Frame", nil, frame)
  pane:SetPoint("TOPLEFT", INSET, -top)
  pane:SetPoint("BOTTOMRIGHT", -INSET, INSET)
  return pane
end

local function refreshMembers()
  if not sandbox then return end
  local list = Sim.members()
  local member = list[selected]
  frame.controls:SetShown(member ~= nil and not frame.history:IsShown())
  frame.disconnected:SetShown(not member and not frame.history:IsShown())
  if not frame.controls:IsShown() then return end
  for i, row in ipairs(frame.rows) do
    local other = list[i]
    row.selected:SetShown(i == selected)
    row.level:SetText((other.grouped and color(EVENT, "G  ") or "") .. other.character.level)
    Skin.color(row.name, other.online and Skin.TEXT or Skin.DIM)
    row.dot:SetColorTexture(unpack(other.online and Skin.ONLINE or Skin.OFFLINE))
  end
  local c = member.character
  local state = member.online and color(RECEIVED, "Online") or color(DIM, "Offline")
  frame.who:SetText(member.name .. "   " .. state .. (member.grouped and color(EVENT, "   In group") or ""))
  frame.detail:SetText(("%s  ·  Level %d  ·  %s\n%d XP  ·  %d deaths"):format(c.name, c.level, c.zone, c.xp, c.deaths or 0))
  frame.online:SetText(member.online and "Log out" or "Log in")
  for _, control in ipairs(frame.actionButtons) do control:SetEnabled(member.online) end
end

local function feedback(text)
  frame.feedback:SetText(text)
  log(color(DIM, "sim  " .. text))
end

local function act(action, title)
  if Sim.act(selected, action) then
    local member = Sim.members()[selected]
    feedback(member.name .. "  ·  " .. title)
  end
  refreshMembers()
end

local function memberRow(parent, i, member)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(132, 26)
  row:SetPoint("TOPLEFT", 0, -68 - (i - 1) * 27)
  row.selected = Skin.fill(row, Skin.LIT_FROM)
  Skin.fill(row, Skin.HOVER, "HIGHLIGHT")
  row.dot = row:CreateTexture(nil, "ARTWORK")
  row.dot:SetSize(6, 6)
  row.dot:SetPoint("LEFT", 7, 0)
  row.name = Skin.label(row, "text")
  row.name:SetPoint("LEFT", 20, 0)
  row.name:SetText(member.name)
  row.level = Skin.label(row, "small", Skin.MUTED)
  row.level:SetPoint("RIGHT", -6, 0)
  row:SetScript("OnClick", function()
    selected = i
    sandbox.options.selected = i
    refreshMembers()
  end)
  return row
end

local function crewEvent(action)
  if action == "away" then
    Sim.away(watched)
    feedback(watched:isAwayPopupOn() and "Away summary in about 10 seconds." or "Away popup is off in Settings.")
  elseif action == "goal" then
    local rung, reason = Sim.goal(watched)
    if rung then feedback(("Crew goal reached at %d deaths."):format(rung))
    elseif reason then feedback("Log in a Member first.")
    else feedback("No more death goals.") end
  elseif action == "rare" then
    local name, rare = Sim.rare(watched)
    if name then feedback(name .. " slays " .. rare .. ".")
    else feedback(rare == "allSlain" and "All Rares slain." or "Log in a Member first.") end
  else
    local name, reason = Sim.clear(watched, action)
    if name then feedback("Cleared " .. name .. ".")
    else feedback(reason == "allCleared" and "All " .. action .. "s cleared." or "Log in a Member first.") end
  end
  refreshMembers()
end

local function controls()
  local pane = page(77)
  frame.controls = pane
  for i, title in ipairs({ "Away", "Goal", "Dungeon", "Raid", "Rare" }) do
    button(pane, title, (i - 1) * 96, 0, 92, function() crewEvent(title:lower()) end)
  end
  label(pane, "Members", 5, 46, "heading", Skin.GOLD)
  frame.rows = {}
  for i, member in ipairs(Sim.members()) do frame.rows[i] = memberRow(pane, i, member) end

  local left = 148
  frame.who = label(pane, "", left, 44, "heading", Skin.GOLD)
  frame.detail = label(pane, "", left, 63)
  frame.online = button(pane, "", 398, 42, 78, function(self) act("online", self.label:GetText()) end)
  frame.actionButtons = {}
  local y = 103
  for _, group in ipairs(ACTION_GROUPS) do
    label(pane, group[1], left, y, "section", Skin.MUTED)
    y = y + 17
    local cols = group[3] or 3
    local stride = (WIDTH - 2 * INSET - left + 5) / cols
    for i, spec in ipairs(group[2]) do
      local x = left + (i - 1) % cols * stride
      local top = y + math.floor((i - 1) / cols) * 29
      local control = button(pane, spec[2], x, top, stride - 5, function() act(spec[1], spec[2]) end)
      frame.actionButtons[#frame.actionButtons + 1] = control
    end
    y = y + math.ceil(#group[2] / cols) * 29 + 9
  end
  frame.feedback = label(pane, "Reload to reset this Crew. Exit sim to return to live play.", 0, 404)
  frame.disconnected = label(frame, "You changed Crews. Reload to restart the sim, or exit to return to live play.", INSET, 96)
end

local function history(top)
  local pane = page(top)
  frame.history = pane
  local changed = Skin.checkbox(pane, "Log every change", function(self)
    showChanged = self:GetChecked()
  end)
  changed:SetPoint("TOPLEFT", 0, -5)
  frame.trace = Skin.checkbox(pane, "Sync trace", function(self)
    ns.setSyncTrace(self:GetChecked())
    log(color(DIM, ns.isSyncTraceOn() and "sync trace on" or "sync trace off"))
  end)
  frame.trace:SetPoint("LEFT", changed.label, "RIGHT", 18, 0)
  button(pane, "Clear log", 388, 0, 88, function() frame.log:Clear() end)
  local plate = CreateFrame("Frame", nil, pane)
  plate:SetPoint("TOPLEFT", 0, -32)
  plate:SetPoint("BOTTOMRIGHT")
  Skin.fill(plate, { 0, 0, 0, 0.35 })
  Skin.border(plate, Skin.BORDER)

  local messages = CreateFrame("ScrollingMessageFrame", nil, plate)
  messages:SetPoint("TOPLEFT", 6, -6)
  messages:SetPoint("BOTTOMRIGHT", -6, 6)
  messages:SetFontObject(Skin.fonts.small)
  messages:SetJustifyH("LEFT")
  messages:SetFading(false)
  messages:SetMaxLines(MAX_LINES)
  messages:EnableMouseWheel(true)
  messages:SetScript("OnMouseWheel", function(self, delta)
    if delta > 0 then self:ScrollUp() else self:ScrollDown() end
  end)
  frame.log = messages
end

local function create()
  frame = Skin.window("BFFDevConsole", WIDTH, "BFF dev")
  frame:SetHeight(HEIGHT)
  local place = BFF_CharacterDB.devConsole
  if place then
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", place.x, place.y)
  else
    frame:SetPoint("RIGHT", -20, 0)
  end
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    BFF_CharacterDB.devConsole = { x = self:GetLeft(), y = self:GetTop() }
  end)

  if sandbox then
    frame.headerRight:SetText(color(RECEIVED, "Local only") .. ("   ·   %d simulated Members"):format(#members))
    controls()
    history(77)
    frame.history:Hide()
    button(frame, "BFF panel", 12, 41, 104, ns.Panel.toggle)
    button(frame, "Event log", 122, 41, 104, function(self)
      frame.history:SetShown(not frame.history:IsShown())
      self:SetText(frame.history:IsShown() and "Controls" or "Event log")
      refreshMembers()
    end)
    button(frame, sandbox.options.crowd and "Reload with 4" or "Reload with 12", 256, 41, 122, function()
      Sim.enter(not sandbox.options.crowd)
    end)
    button(frame, "Exit sim", 384, 41, 104, Sim.stop)
  else
    frame.headerRight:SetText("Live  ·  Simulator off")
    label(frame, "Test in a local Crew", INSET, 46, "heading", Skin.GOLD)
    label(frame, "Starting reloads the UI. Your live Crew stays separate and receives no test data.", INSET, 66)
    button(frame, "Start sim (4)", INSET, 91, 142, function() Sim.enter(false) end, true)
    button(frame, "Start crowd (12)", 162, 91, 142, function() Sim.enter(true) end)
    label(frame, "Live event log", INSET, 141, "heading", Skin.GOLD)
    history(164)
  end

  local elapsedSince = 0
  frame:SetScript("OnUpdate", function(_, elapsed)
    elapsedSince = elapsedSince + elapsed
    if elapsedSince >= 0.5 then
      elapsedSince = 0
      refreshMembers()
      frame.trace:SetChecked(ns.isSyncTraceOn())
    end
  end)
end

function Console.open(core)
  if not frame then create() end
  watch(core)
  refreshMembers()
  frame.trace:SetChecked(ns.isSyncTraceOn())
  frame:Show()
end

function Console.toggle(core)
  if frame and frame:IsShown() then frame:Hide() else Console.open(core) end
end

SLASH_BFFDEV1 = "/bffdev"
local SAMPLE_TOASTS = {
  { kind = "ding", text = "Simone dinged 24" },
  { kind = "death", text = "Simbad died 2 times" },
  { kind = "maxLevel", text = "Simba reached max level!", highlight = true },
  { kind = "newCharacter", text = "Simone has a new Character: Simonette (Priest)" },
  { kind = "joined", text = "Simbad joined the Crew", highlight = true },
  { kind = "left", text = "Simba left the Crew" },
  { kind = "goal", text = "The Crew reached 300 Crew levels!", highlight = true },
  { kind = "goal", text = "The Crew has an Engineer now!", highlight = true },
  { kind = "goal", text = "The Crew cleared The Deadmines!", highlight = true },
  { kind = "goal", text = "Simone slew Rak'shiri!", highlight = true },
  { kind = "epic", text = "Simba and Simbad cleared Onyxia's Lair. Epic!", highlight = true, glyph = "dragon", opens = "card" },
  { kind = "card", text = "The Crew did all of this week's missions! The fair comes to town.", highlight = true, opens = "card" },
  { kind = "mission", text = "Mission done: Take 5 flights", glyph = "gryphon", opens = "card" },
  { kind = "claimed", text = "Simone claimed [Cruel Barb] for Simonette", opens = "spares" },
  { kind = "given", text = "Simbad sent you [Staff of Westfall]. Check Simonette's mailbox.", opens = "spares" },
  { kind = "gave", text = "Simbad gave Simone [Staff of Westfall]" },
  { kind = "newProfession", text = "Simone's Alt Simmy picked up Tailoring", icon = 136249 },
  { kind = "professionSkill", text = "Simbad reached 225 Blacksmithing", icon = 136241 },
  { kind = "professionMaxed", text = "Simone maxed Alchemy", icon = 136240, highlight = true },
  { kind = "legacyPoints", text = "Simbad reached 3 Legacy Points" },
}

local ENCOUNTER_LOG_MAX = 200
local SECRET = "<secret>"

local function plain(value)
  if issecretvalue and issecretvalue(value) then return SECRET, true end
  return value, false
end

local function logEncounter(...)
  local args = { ... }
  local entry = { time = GetServerTime(), secret = {}, instance = {} }
  local fields = { "encounterID", "encounterName", "difficultyID", "groupSize", "success" }
  for i, field in ipairs(fields) do
    entry[field], entry.secret[field] = plain(args[i])
  end
  local info = { GetInstanceInfo() }
  local infoFields = {
    "name", "instanceType", "difficultyID", "difficultyName", "maxPlayers",
    "dynamicDifficulty", "isDynamic", "instanceID", "instanceGroupSize", "LfgDungeonID",
  }
  for i, field in ipairs(infoFields) do
    entry.instance[field] = (plain(info[i]))
    if select(2, plain(info[i])) then entry.secret["instance." .. field] = true end
  end
  -- WoW: in Midnight, UnitGUID and UnitName can return secret values.
  entry.party = {}
  local units = {}
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
  else
    units[1] = "player"
    for i = 1, 4 do units[#units + 1] = "party" .. i end
  end
  for _, unit in ipairs(units) do
    if UnitExists(unit) then
      local guid, guidSecret = plain(UnitGUID(unit))
      local name, nameSecret = plain((UnitName(unit)))
      entry.party[#entry.party + 1] = { unit = unit, guid = guid, name = name }
      if guidSecret then entry.secret[unit .. ".guid"] = true end
      if nameSecret then entry.secret[unit .. ".name"] = true end
    end
  end
  local name, reason = ns.Clears.cleared(ns.Snapshot.encounter(...), ns.Core.FINAL_BOSSES)
  entry.bff = name and ("clears " .. name) or reason
  BFF_DB.devEncounters = BFF_DB.devEncounters or {}
  local saved = BFF_DB.devEncounters
  saved[#saved + 1] = entry
  while #saved > ENCOUNTER_LOG_MAX do table.remove(saved, 1) end

  local secrets = {}
  for field in pairs(entry.secret) do
    if entry.secret[field] then secrets[#secrets + 1] = field end
  end
  local names = {}
  for i, unit in ipairs(entry.party) do names[i] = unit.name or "?" end
  print(("BFF dev: ENCOUNTER_END %s %q in %s (%s, instance %s) success %s; party %s; secret: %s; BFF: %s"):format(
    tostring(entry.encounterID), tostring(entry.encounterName), tostring(entry.instance.name),
    tostring(entry.instance.instanceType), tostring(entry.instance.instanceID), tostring(entry.success),
    table.concat(names, ", "), #secrets > 0 and table.concat(secrets, ", ") or "none", entry.bff))
  log(color(EVENT, "encounter  ") .. ("%s %s: %s"):format(tostring(entry.encounterID), tostring(entry.encounterName), entry.bff))
end

local encounterFrame = CreateFrame("Frame")
encounterFrame:RegisterEvent("ENCOUNTER_END")
encounterFrame:SetScript("OnEvent", function(_, _, ...)
  local ok, err = pcall(logEncounter, ...)
  if not ok then print("BFF dev: couldn't log ENCOUNTER_END: " .. tostring(err)) end
end)

local function showEncounters(rest)
  if rest == "clear" then
    BFF_DB.devEncounters = nil
    return print("BFF dev: encounter log cleared.")
  end
  local saved = BFF_DB.devEncounters or {}
  print(("BFF dev: %d encounters saved in BFF_DB.devEncounters (written to SavedVariables on /reload or logout)."):format(#saved))
  for i = math.max(1, #saved - 4), #saved do
    local e = saved[i]
    print(("  %s %s %q in %s (instance %s): %s"):format(date("%d %b %H:%M", e.time), tostring(e.encounterID),
      tostring(e.encounterName), tostring(e.instance.name), tostring(e.instance.instanceID), tostring(e.bff)))
  end
end

local RARE_LOG_MAX = 300

local function worthLogging(info)
  if info.signal ~= "seen" then return true end
  if info.result == "secret" then return info.unit == "target" end
  return info.result ~= "notRare" and info.result ~= "notCreature"
end

ns.rareSink = function(info, kills, results)
  if not worthLogging(info) then return end
  local entry = {
    time = GetServerTime(), signal = info.signal, event = info.event, unit = info.unit,
    read = info.read, secret = info.secret, result = info.result, error = info.error, kills = {},
  }
  for i, kill in ipairs(kills) do
    local rare = ns.Rares.byId(kill.npcId)
    entry.kills[i] = {
      npcId = kill.npcId, name = rare and rare.name or kill.name, unlisted = kill.unlisted, core = results[i],
    }
  end
  BFF_DB.devRares = BFF_DB.devRares or {}
  local saved = BFF_DB.devRares
  saved[#saved + 1] = entry
  while #saved > RARE_LOG_MAX do table.remove(saved, 1) end

  local made = {}
  for i, kill in ipairs(entry.kills) do made[i] = ("%s %s: %s"):format(tostring(kill.npcId), tostring(kill.name), tostring(kill.core)) end
  local line = ("%s%s%s: %s; secret: %s%s"):format(entry.signal, entry.unit and (" " .. entry.unit) or "",
    entry.event and (" (" .. entry.event .. ")") or "", tostring(entry.result),
    #entry.secret > 0 and table.concat(entry.secret, ", ") or "none",
    #made > 0 and ("; BFF: " .. table.concat(made, ", ")) or "")
  print("BFF dev: rare " .. line)
  log(color(EVENT, "rare  ") .. line)
end

local function showRares(rest)
  if rest == "clear" then
    BFF_DB.devRares = nil
    return print("BFF dev: rare log cleared.")
  end
  local saved = BFF_DB.devRares or {}
  print(("BFF dev: %d rare reads saved in BFF_DB.devRares (written to SavedVariables on /reload or logout)."):format(#saved))
  for i = math.max(1, #saved - 7), #saved do
    local e = saved[i]
    local values = {}
    for name, value in pairs(e.read or {}) do values[#values + 1] = name .. "=" .. tostring(value) end
    table.sort(values)
    local kills = {}
    for j, kill in ipairs(e.kills or {}) do kills[j] = ("%s %s: %s"):format(tostring(kill.npcId), tostring(kill.name), tostring(kill.core)) end
    print(("  %s %s%s: %s [%s]%s"):format(date("%d %b %H:%M", e.time), e.signal, e.unit and (" " .. e.unit) or "",
      tostring(e.result), table.concat(values, ", "), #kills > 0 and (" BFF: " .. table.concat(kills, ", ")) or ""))
  end
end

local function sampleHeadline(version, headline, more)
  return {
    title = "BFF UPDATED TO " .. version, lines = { headline.title }, more = more,
    headline = ns.WhatsNew.headlineFor(headline, version),
  }
end

local SAMPLE_UPDATES = {
  [""] = {
    title = "BFF UPDATED TO 2.16.1",
    lines = { "More of Forever's new dungeons now count as Clears." },
  },
  more = {
    title = "BFF UPDATED TO 2.16.1",
    lines = { "More of Forever's new dungeons now count as Clears." },
    more = "2 more changes",
  },
  long = {
    title = "BFF UPDATED TO 2.16.1",
    lines = { "Clearing any of Forever's new dungeons now counts as a Crew trophy: Excavation Site, City of Dalaran,"
      .. " The Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold and Shaper's Terrace." },
    more = "4 more changes",
  },
  story = sampleHeadline("3.2.0", ns.WhatsNew.HEADLINES[1], "3 more changes"),
  missions = sampleHeadline("3.5.0", ns.WhatsNew.HEADLINES[2], "9 more changes"),
  major = {
    title = "BFF UPDATED TO 3.0.0",
    lines = { "BFF now talks to your Crew in a new way.", "Make sure the whole Crew updates too" },
    more = "1 more change",
  },
}

local function tellNextAway(core, sample)
  local whatsNew = core.whatsNewState
  function whatsNew.takeAwayLine(self)
    self.takeAwayLine = nil
    return sample
  end
end

local function splitCrew(core)
  local crew = core:channel()
  if net then return nil, "stop the sim first" end
  if not crew or crew.leaving then return nil, "you aren't in a Crew channel" end
  core.session:moveUpTo(crew.generation + 1, "forced by /bffdev split")
  core.listener("crewChanged")
  return crew.generation + 1
end

SlashCmdList.BFFDEV = function(input)
  if not ns.core then return end
  local command, count = (input or ""):match("^%s*(%S*)%s*(%d*)")
  local rest = (input or ""):match("^%s*%S*%s*(.-)%s*$")
  if command == "mem" then return ns.MemProbe.command(rest) end
  if command == "stats" then return ns.StatsWatch.command(rest) end
  if command == "encounters" then return showEncounters(rest) end
  if command == "rares" then return showRares(rest) end
  if command == "prize" then
    if not ns.core:forcePrize(rest) then
      return print(("BFF dev: /bffdev prize %s/gold/off/auto"):format(table.concat(ns.CrewCard.PRIZES, "/")))
    end
    print(("BFF dev: prize %s (now %s)."):format(rest, tostring(ns.core:prize() or "none")))
    return
  end
  if command == "season" then
    if not ns.core:forceSeason(rest) then
      local keys = {}
      for _, season in ipairs(ns.Core.SEASONS) do keys[#keys + 1] = season.key end
      return print(("BFF dev: /bffdev season %s/off/auto"):format(table.concat(keys, "/")))
    end
    print(("BFF dev: season %s (now %s)."):format(rest, tostring(ns.core:season() or "none")))
    return
  end
  if command == "split" then
    local generation, reason = splitCrew(ns.core)
    print(generation and ("BFF dev: moved to channel generation %d, away from your Crew."):format(generation)
      or ("BFF dev: no split (%s)."):format(reason))
    return
  end
  if command == "daynight" then
    if not ns.core:forcePhase(rest) then return print("BFF dev: /bffdev daynight day/night/auto") end
    print(("BFF dev: day and night %s (now %s)."):format(rest, tostring(ns.core:phase() or "off")))
    return
  end
  if command == "moon" then
    local night = tonumber(rest)
    if not (night or rest == "auto") or not ns.core:forceMoon(night) then
      return print(("BFF dev: /bffdev moon 1-%d/auto (1 new, 8 half, 15 full, 22 half)"):format(ns.Camp.MOON_NIGHTS))
    end
    print(("BFF dev: moon %s (now %s)."):format(rest, tostring(ns.core:moon() or "off")))
    return
  end
  if command == "card" then
    if not net then return print("BFF dev: start the sim first (Start sim in /bffdev).") end
    if rest == "week" then
      Sim.endWeek(ns.core)
      return print("BFF dev: the week is over. Its card is on the quilt.")
    end
    if rest == "finish" then
      return print(Sim.finishCard(ns.core) and "BFF dev: the card is finished."
        or "BFF dev: not finished. Log in a Member, and resume the link if it's paused.")
    end
    if rest ~= "" and rest ~= "epic" then return print("BFF dev: /bffdev card [epic/finish/week]") end
    local name, words = Sim.square(rest == "epic")
    return print(name and ("BFF dev: %s: %s."):format(name, words) or ("BFF dev: no square done (%s)."):format(words))
  end
  if command == "rare" then
    local name, rare = Sim.rare(ns.core)
    print(name and ("BFF dev: %s slays %s."):format(name, rare) or ("BFF dev: no Rare kill (%s)."):format(rare))
    return
  end
  if command == "clear" then
    local name, reason = Sim.clear(ns.core, rest == "raid" and "raid" or nil)
    print(name and ("BFF dev: the simulated Members online clear %s."):format(name)
      or ("BFF dev: no clear (%s)."):format(reason))
    return
  end
  if command == "unveil" then
    local days = tonumber(count) or 7
    ns.Panel.hide()
    ns.core.session.slot.goals.seen = GetServerTime() - days * 24 * 60 * 60
    ns.Panel.show("trophies")
    print(("BFF dev: Trophies tab opened as if last looked at %d days ago."):format(days))
    return
  end
  if command == "purge" then
    local purged = Sim.purge(ns.core)
    print(purged and ("BFF: %d simulated Members marked as left."):format(purged)
      or "BFF: stop the sim first (/bff sim stop).")
    return
  end
  if command == "update" then
    local withNews = rest:match("^news%f[%A]") ~= nil
    local sample = SAMPLE_UPDATES[withNews and rest:match("^news%s*(.-)$") or rest]
    if not sample then
      return print("BFF dev: /bffdev update [news] [more/long/story/missions/major]")
    end
    if not withNews then return ns.core:previewAwayUpdate(sample) end
    if not Sim.away(ns.core) then
      return print("BFF dev: start the sim first (Start sim in /bffdev).")
    end
    tellNextAway(ns.core, sample)
    print("BFF dev: you were away; the popup shows the sample update with the news once sync settles (about 10 s).")
    return
  end
  if command == "greeting" then return ns.core:previewGreeting(({ alliance = "Alliance", horde = "Horde" })[rest]) end
  if command == "toast" then
    for i = 1, tonumber(count) or 1 do
      ns.Toasts.show(SAMPLE_TOASTS[(i - 1) % #SAMPLE_TOASTS + 1])
    end
    return
  end
  Console.toggle(ns.core)
end
