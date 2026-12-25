local load = require("tests.load")

local DAY = 24 * 60 * 60
local TODAY = 20000
local NOON = TODAY * DAY + DAY / 2
local ELWYNN, WESTFALL, DUSKWOOD, FARGODEEP, AZEROTH = 1429, 1436, 1431, 40, 947
local ZONES = { [ELWYNN] = ELWYNN, [WESTFALL] = WESTFALL, [DUSKWOOD] = DUSKWOOD, [FARGODEEP] = ELWYNN }
local BOSSES = { [101] = "The Deadmines", [102] = "Wailing Caverns" }

local function copied(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for k, v in pairs(value) do result[k] = copied(v) end
  return result
end

local function newNet()
  local ns = load()
  return ns.FakeNet.new({ clock = NOON, zones = ZONES, finalBosses = BOSSES }), ns
end

local function playing(name, extra)
  local character = {
    guid = "Player-1-" .. name, name = name, classFilename = "WARRIOR",
    level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0, money = 12345,
  }
  for k, v in pairs(extra or {}) do character[k] = v end
  return character
end

local function add(net, name)
  return net:add(name, { character = playing(name) })
end

local function crew(names)
  local net, ns = newNet()
  local clients = {}
  for i, name in ipairs(names) do clients[i] = add(net, name):login() end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, code, ns
end

local function at(mapId, x)
  return { mapId = mapId, x = x or 0.5, y = 0.5 }
end

local function visit(net, client, mapId, x)
  client:move(at(mapId, x))
  net:run(3)
end

local function diary(client)
  return (client.core:diary())
end

local function counts(client)
  return (select(2, client.core:diary()))
end

local function zonesOf(client, guid)
  return diary(client).zones[guid] or {}
end

local function milestonesOf(client, guid)
  return diary(client).milestones[guid] or {}
end

local function clear(clients, encounterId, success)
  local party = {}
  for i, client in ipairs(clients) do party[i] = { guid = client.character.guid, name = client.character.name } end
  party[#party + 1] = { guid = "Player-1-Stranger", name = "Stranger" }
  for _, client in ipairs(clients) do
    client.core:encounterEnded({
      encounterId = encounterId, success = success ~= false, instanceType = "party", party = party,
    })
  end
end

local function kindsIn(client)
  local kinds = {}
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do kinds[entry.kind] = true end
  end
  return kinds
end

local EMPTY = { zones = {}, milestones = {}, clears = {}, left = {}, former = {} }

describe("The Diary's zones", function()
  it("are yours in the order first seen, once a day each, with the level on arrival", function()
    local net = newNet()
    local ann = add(net, "Ann"):login()
    visit(net, ann, ELWYNN)
    ann:play({ level = 11 })
    visit(net, ann, WESTFALL)
    visit(net, ann, DUSKWOOD)
    visit(net, ann, ELWYNN)
    assert.same({ [TODAY] = "1429:10,1436:11,1431:11" }, zonesOf(ann, "Player-1-Ann"))
    net:step(NOON + DAY)
    assert.equal("1429:11", zonesOf(ann, "Player-1-Ann")[TODAY + 1])
    assert.equal(4, counts(ann).zones)
  end)

  it("leave out what you fly over until you land, and instances", function()
    local net = newNet()
    local ann = add(net, "Ann"):login()
    visit(net, ann, ELWYNN)
    ann.core:doing({ flying = true })
    visit(net, ann, WESTFALL)
    assert.same({ [TODAY] = "1429:10" }, zonesOf(ann, "Player-1-Ann"))
    ann.core:doing({})
    net:run(3)
    assert.same({ [TODAY] = "1429:10,1436:10" }, zonesOf(ann, "Player-1-Ann"))
    net:step(NOON + DAY)
    local before = zonesOf(ann, "Player-1-Ann")
    ann:move({ instance = "The Deadmines" })
    net:step(NOON + 2 * DAY)
    net:run(5)
    assert.same(before, zonesOf(ann, "Player-1-Ann"))
  end)

  it("count a cave as the zone it is in, and never a continent", function()
    local net = newNet()
    local ann = add(net, "Ann"):login()
    visit(net, ann, AZEROTH)
    assert.same({}, zonesOf(ann, "Player-1-Ann"))
    visit(net, ann, FARGODEEP)
    assert.same({ [TODAY] = "1429:10" }, zonesOf(ann, "Player-1-Ann"))
  end)

  it("hold at most 20 a day for a Character", function()
    local net = newNet()
    for mapId = 1, 25 do net.zones[mapId] = mapId end
    local ann = add(net, "Ann"):login()
    for mapId = 1, 25 do visit(net, ann, mapId) end
    for mapId = 1, 25 do net.zones[mapId] = nil end
    assert.equal(20, counts(ann).zones)
  end)

  it("follow you from before your first Crew into it", function()
    local net = newNet()
    local ann = add(net, "Ann"):login()
    visit(net, ann, WESTFALL)
    ann:join()
    assert.same({ [TODAY] = "1436:10" }, zonesOf(ann, "Player-1-Ann"))
  end)

  it("from days without a Crew go to the Crew you join again", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann = clients[1]
    visit(net, ann, ELWYNN)
    ann:move(nil)
    ann.core:leaveCrew()
    net:run(5)
    net:step(NOON + DAY)
    visit(net, ann, WESTFALL)
    assert.is_nil(zonesOf(ann, "Player-1-Ann")[TODAY])
    assert(ann.core:rejoinCrew(ann.core:crews().left[1].id))
    assert.equal("1429:10", zonesOf(ann, "Player-1-Ann")[TODAY])
    assert.equal("1436:10", zonesOf(ann, "Player-1-Ann")[TODAY + 1])
  end)
end)

describe("A friend's zones in the Diary", function()
  it("come from their record, with their level", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 14 })
    net:run(5)
    assert.same({ [TODAY] = "1436:14" }, zonesOf(ann, "Player-1-Bob"))
  end)

  it("go under the day they played, also when someone else passes the record on", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local ann, bob = clients[1], clients[2]
    ann:logout()
    net:run(5)
    bob:move(at(DUSKWOOD)):play({ level = 20 })
    net:run(5)
    bob:logout()
    net:step(NOON + 3 * DAY)
    ann:login()
    net:run(40)
    assert.same({ [TODAY] = "1431:20" }, zonesOf(ann, "Player-1-Bob"))
  end)

  it("leave out where their record puts them while they fly", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob.core:doing({ flying = true })
    net:run(20)
    bob:move(at(WESTFALL)):play({ level = 14 })
    net:run(5)
    assert.same({}, zonesOf(ann, "Player-1-Bob"))
    bob.core:doing({})
    net:run(20)
    bob:move(at(WESTFALL, 0.6)):play({ level = 15 })
    net:run(5)
    assert.same({ [TODAY] = "1436:15" }, zonesOf(ann, "Player-1-Bob"))
  end)

  it("leave out where they entered an instance", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    visit(net, bob, WESTFALL)
    bob:move({ instance = "The Deadmines" }):play({ level = 14 })
    net:run(5)
    assert.equal(14, ann:rowFor(bob).level)
    assert.same({}, zonesOf(ann, "Player-1-Bob"))
  end)

  it("never come from a WHERE", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 11 })
    net:run(30)
    local mark = #net.wire
    bob:move(at(DUSKWOOD))
    net:run(20)
    assert.is_true(#net:sent(mark, "Bob", "WHERE") > 0)
    assert.equal(0, #net:sent(mark, "Bob", "DATA"))
    assert.same({ [TODAY] = "1436:11" }, zonesOf(ann, "Player-1-Bob"))
  end)

  it("skip values no game would give, and keep the rest", function()
    for _, spot in ipairs({
      { mapId = 1436.5, lastPlayed = NOON }, { mapId = math.huge, lastPlayed = NOON },
      { mapId = WESTFALL, lastPlayed = 0 / 0 }, { mapId = WESTFALL, lastPlayed = math.huge },
      { mapId = WESTFALL, lastPlayed = -5 }, { mapId = WESTFALL, lastPlayed = NOON, level = 1.5 },
    }) do
      local net, clients, _, ns = crew({ "Ann", "Bob" })
      local character = playing("Zed", { mapId = spot.mapId, x = 0.5, y = 0.5, lastPlayed = spot.lastPlayed })
      character.level = spot.level or 10
      local alt = playing("Zedalt", { mapId = DUSKWOOD, x = 0.5, y = 0.5, lastPlayed = NOON })
      local record = {
        id = "zzzzzzzz", version = net.clock, characters = { [character.guid] = character, [alt.guid] = alt },
      }
      clients[1].core:received(ns.Codec.encode({ type = "DATA", from = "zzzzzzzz", records = { record } }), "Zed")
      assert.same({}, zonesOf(clients[1], "Player-1-Zed"))
      assert.same({ [TODAY] = "1431:10" }, zonesOf(clients[1], "Player-1-Zedalt"))
    end
  end)
end)

describe("The Diary's milestones", function()
  it("are what the Feed made of you and your friends, kept after the Feed drops it", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:play({ level = 12, deaths = 1, professions = { { skillLine = 171, name = "Alchemy", skill = 70, max = 75 } } })
    net:run(5)
    bob:play({ level = 13, deaths = 3, professions = { { skillLine = 171, name = "Alchemy", skill = 80, max = 150 } } })
    net:run(5)
    bob:play({ level = 60, professions = { { skillLine = 171, name = "Alchemy", skill = 300, max = 300 } } })
    ann:play({ level = 11 })
    net:run(5)
    local wrote = "level:12,death:3,level:13,rank:171:75,level:60,maxed:171"
    assert.same({ [TODAY] = wrote }, milestonesOf(ann, "Player-1-Bob"))
    assert.same({ [TODAY] = wrote }, milestonesOf(bob, "Player-1-Bob"))
    assert.same({ [TODAY] = "level:11" }, milestonesOf(ann, "Player-1-Ann"))
    net:step(NOON + 40 * DAY)
    assert.is_nil(kindsIn(ann).ding)
    assert.same({ [TODAY] = wrote }, milestonesOf(ann, "Player-1-Bob"))
  end)

  it("include a new Character and a profession learned", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:play({ professions = {} })
    net:run(70)
    bob:play({ professions = { { skillLine = 356, name = "Fishing", skill = 1, max = 75 } } })
    net:run(70)
    bob:logout()
    bob.character = playing("Bobalt", { level = 3 })
    bob:login()
    net:run(40)
    assert.same({ [TODAY] = "learned:356" }, milestonesOf(ann, "Player-1-Bob"))
    assert.same({ [TODAY] = "new:3" }, milestonesOf(ann, "Player-1-Bobalt"))
  end)
end)

describe("The Diary's clears", function()
  it("are one each time, with the Crew's Characters who were there", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    clear({ ann, bob }, 101)
    net:run(5)
    clear({ ann, cat }, 101)
    clear({ ann, bob }, 102, false)
    assert.same({
      { d = TODAY, n = "The Deadmines", p = { "Player-1-Ann", "Player-1-Bob" } },
      { d = TODAY, n = "The Deadmines", p = { "Player-1-Ann", "Player-1-Cat" } },
    }, diary(ann).clears)
    assert.equal(1, counts(bob).clears)
  end)

  it("don't credit a friend for a stranger with their first name", function()
    local _, clients = crew({ "Ann", "Bob" })
    clients[1].core:encounterEnded({
      encounterId = 101, success = true, instanceType = "party",
      party = { { guid = "Player-1-Ann", name = "Ann" }, { guid = "Player-1-Other", name = "Bob" } },
    })
    assert.same({ "Player-1-Ann" }, diary(clients[1]).clears[1].p)
  end)

  it("name the Character known by that name when the game hides the GUID", function()
    local _, clients = crew({ "Ann", "Bob" })
    clients[1].core:encounterEnded({
      encounterId = 101, success = true, instanceType = "party", party = { { name = "Ann" }, { name = "Bob" } },
    })
    assert.same({ "Player-1-Ann", "Player-1-Bob" }, diary(clients[1]).clears[1].p)
  end)
end)

describe("A Member who leaves", function()
  local function withPrivateThings(net, ann, bob)
    net.items["item:1"] = "[Thing]"
    bob.core:setLook({ hat = "none", pet = "cat" })
    bob.core:setCrewChat("ourchat", "secret")
    bob:quests({ quests = { { id = 5, title = "Q", level = 10, header = "Elwynn" } } })
    bob.core:postSpare("item:1")
    bob.core:caught({
      items = { { itemId = 6291, quantity = 2 } }, zone = "Westfall", subzone = "Longshore", mapId = WESTFALL,
    })
    bob.core:rareKilled({ npcId = 520, name = "Brack", zone = "Westfall", subzone = "Longshore", mapId = WESTFALL })
    clear({ ann, bob }, 101)
    bob:move(at(WESTFALL)):play({ level = 12 })
    ann:play({ level = 11 })
    net:run(70)
  end

  local function allKeys(value, keys)
    keys = keys or {}
    for k, v in pairs(value) do
      if type(k) == "string" then keys[k] = true end
      if type(v) == "table" then allKeys(v, keys) end
    end
    return keys
  end

  it("stays with their name, look and Characters, without what is private", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    withPrivateThings(net, ann, bob)
    local bobId, look = bob.memberId, bob.core:look()
    bob.core:leaveCrew()
    net:run(5)
    local kept = diary(ann).left[bobId]
    assert.equal(TODAY, kept.d)
    assert.equal("Bob", kept.record.displayName)
    assert.same({ pet = look.pet }, kept.record.look)
    assert.equal(12, kept.record.characters["Player-1-Bob"].level)
    assert.equal(1, counts(ann).left)
    local keys = allKeys(kept.record)
    for _, private in ipairs({ "money", "zone", "mapId", "x", "y", "instance", "playTimes", "quests", "spares",
      "claims", "reactions", "crewChat", "lastPlayed", "version", "joinedAt", "t", "z", "s" }) do
      assert.is_nil(keys[private], private)
    end
    assert.is_nil(ann:rowFor({ memberId = bobId }))
    assert.equal(TODAY, kept.record.joined)
    assert.same({ [6291] = { d = TODAY, n = 2, c = "Player-1-Bob" } }, kept.record.catches)
    assert.equal(TODAY, kept.record.rares[520].d)
    assert.is_nil(kept.record.rares[520].m)
    assert.equal(TODAY, kept.record.clears["The Deadmines"].d)
    assert.equal(2, #kept.record.clears["The Deadmines"].m)
  end)

  it("loses the copy by joining again, and keeps their zones", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    bob.core:leaveCrew()
    net:run(10)
    assert.equal(1, counts(ann).left)
    assert(bob.core:rejoinCrew(bob.core:crews().left[1].id))
    net:run(40)
    assert.equal(0, counts(ann).left)
    assert.equal("1436:12", zonesOf(ann, "Player-1-Bob")[TODAY])
  end)
end)

describe("Someone back under a new Member id", function()
  for _, on in ipairs({ true, false }) do
    it("still owns an Alt removed before they left, with the Diary " .. (on and "on" or "off") .. " as they left", function()
      local net, clients, code = crew({ "Ann", "Bob" })
      local ann, bob = clients[1], clients[2]
      bob:move(at(WESTFALL)):play({ level = 12 })
      net:run(5)
      bob:logout()
      bob.character = playing("Bobalt", { level = 13 })
      bob:login()
      net:run(40)
      assert(bob.core:setMain("Player-1-Bobalt"))
      assert(bob.core:removeAlt(bob.memberId, "Player-1-Bob"))
      net:run(5)
      ann.core:setSetting("diary", on)
      bob.core:leaveCrew()
      net:run(5)
      ann.core:setSetting("diary", true)
      bob:logout()
      bob.db = {}
      bob:login()
      bob:join(code)
      net:run(60)
      assert.equal("1436:12", zonesOf(ann, "Player-1-Bob")[TODAY])
      assert(ann.core:removeMember(bob.memberId))
      assert.same({}, diary(ann).zones)
      assert.same({}, diary(ann).former)
    end)
  end

  it("is known by an Alt they had removed, and Remove deletes all of theirs", function()
    local net, clients, code = crew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    bob:move(at(WESTFALL)):play({ level = 12 })
    clear({ ann, bob, cat }, 101)
    net:run(5)
    bob:logout()
    bob.character = playing("Bobalt")
    bob:login()
    net:run(40)
    assert(bob.core:setMain("Player-1-Bobalt"))
    assert(bob.core:removeAlt(bob.memberId, "Player-1-Bob"))
    net:run(5)
    bob.core:leaveCrew()
    cat.core:leaveCrew()
    net:run(5)
    bob:logout()
    bob.db = {}
    bob.character = playing("Bob", { level = 12 })
    bob:move(nil):login()
    bob:join(code)
    net:run(60)
    assert.equal(1, counts(ann).left)
    assert(ann.core:removeMember(bob.memberId))
    local saved = diary(ann)
    assert.same({}, saved.zones)
    assert.same({}, saved.milestones)
    assert.equal(2, #saved.left[cat.memberId].record.clears["The Deadmines"].m)
  end)

  it("takes over the copy kept when they left, and Remove deletes their old Alts too", function()
    local net, clients, code = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    bob:logout()
    bob.character = playing("Bobalt")
    bob:login()
    net:run(40)
    bob.core:leaveCrew()
    net:run(5)
    assert.equal(1, counts(ann).left)
    assert(bob.core:deleteLeftCrew(bob.core:crews().left[1].id))
    bob:logout()
    bob.db = {}
    bob:login()
    bob:join(code)
    net:run(60)
    assert.equal(0, counts(ann).left)
    assert.equal("1436:12", zonesOf(ann, "Player-1-Bob")[TODAY])
    assert(ann.core:removeMember(bob.memberId))
    assert.same({}, zonesOf(ann, "Player-1-Bob"))
    assert.same({}, milestonesOf(ann, "Player-1-Bob"))
  end)
end)

describe("Removing a Member", function()
  it("keeps them out of the clears of a Member who leaves later", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    clear({ ann, bob, cat }, 101)
    net:run(5)
    assert(ann.core:removeMember(bob.memberId))
    cat.core:leaveCrew()
    net:run(5)
    assert.equal(2, #diary(ann).left[cat.memberId].record.clears["The Deadmines"].m)
  end)

  it("takes them out of the clears of a Member who left", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    clear({ ann, bob, cat }, 101)
    net:run(5)
    cat.core:leaveCrew()
    net:run(5)
    assert(ann.core:removeMember(bob.memberId))
    local credited = diary(ann).left[cat.memberId].record.clears["The Deadmines"].m
    table.sort(credited)
    local expected = { ann.memberId, cat.memberId }
    table.sort(expected)
    assert.same(expected, credited)
  end)

  it("deletes what the first run found of an Alt they had already removed", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:play({ level = 12 })
    net:run(5)
    bob:logout()
    bob.character = playing("Bobalt", { level = 13 })
    bob:login()
    net:run(40)
    assert(bob.core:setMain("Player-1-Bobalt"))
    assert(bob.core:removeAlt(bob.memberId, "Player-1-Bob"))
    net:run(5)
    ann:slot().diary, ann:slot().diaryFilled = nil, nil
    ann:reload()
    assert.same({ [TODAY] = "level:12" }, milestonesOf(ann, "Player-1-Bob"))
    assert(ann.core:removeMember(bob.memberId))
    assert.same({}, milestonesOf(ann, "Player-1-Bob"))
  end)

  it("deletes their part of the Diary, a removed Alt's too, and leaves the rest", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    visit(net, ann, ELWYNN)
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    clear({ ann, bob }, 101)
    bob:logout()
    bob.character = playing("Bobalt", { level = 13 })
    bob:login()
    net:run(40)
    assert(bob.core:setMain("Player-1-Bobalt"))
    assert(bob.core:removeAlt(bob.memberId, "Player-1-Bob"))
    net:run(5)
    assert.equal("1436:12", zonesOf(ann, "Player-1-Bob")[TODAY])
    assert(ann.core:removeMember(bob.memberId))
    local saved = diary(ann)
    assert.same({ ["Player-1-Ann"] = { [TODAY] = "1429:10" } }, saved.zones)
    assert.same({}, saved.milestones)
    assert.same({}, saved.former)
    assert.same({ { d = TODAY, n = "The Deadmines", p = { "Player-1-Ann" } } }, saved.clears)
  end)

  it("keeps your own Characters when the Member was you", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann = clients[1]
    visit(net, ann, ELWYNN)
    local character = playing("Ann", { lastPlayed = net.clock })
    local twin = {
      id = "zzzzzzzz", version = net.clock, displayName = "Ann", characters = { [character.guid] = character },
    }
    ann:slot().records.zzzzzzzz = twin
    assert(ann.core:removeMember("zzzzzzzz"))
    assert.same({ [TODAY] = "1429:10" }, zonesOf(ann, "Player-1-Ann"))
  end)
end)

describe("The Diary's first run", function()
  local function beforeTheDiary(client)
    client:slot().diary, client:slot().diaryFilled = nil, nil
  end

  it("fills in spots, the Feed's milestones and your first clears, once", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    visit(net, ann, ELWYNN)
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    clear({ ann, bob }, 101)
    net:run(5)
    ann:play({ xp = 5 })
    ann:logout()
    beforeTheDiary(ann)
    ann:move(nil)
    net:step(NOON + 2 * DAY)
    ann:login()
    local expected = {
      zones = { ["Player-1-Ann"] = { [TODAY] = "1429:10" }, ["Player-1-Bob"] = { [TODAY] = "1436:12" } },
      milestones = { ["Player-1-Bob"] = { [TODAY] = "level:12" } },
      clears = { { d = TODAY, n = "The Deadmines", p = { "Player-1-Ann", "Player-1-Bob" } } },
      left = {}, former = {},
    }
    assert.same(expected, diary(ann))
    ann:reload()
    assert.same(expected, diary(ann))
  end)

  it("credits a friend not seen for weeks, and survives malformed Feed entries", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    clear({ ann, bob }, 101)
    net:run(5)
    ann:logout()
    bob:logout()
    ann:slot().diary, ann:slot().diaryFilled = nil, nil
    ann:slot().feed = { true, { kind = "ding", time = net.clock, guid = 5, level = 4 } }
    net:step(NOON + 45 * DAY)
    ann:login()
    assert.same({ "Player-1-Ann", "Player-1-Bob" }, diary(ann).clears[1].p)
    assert.same({}, diary(ann).milestones)
  end)

  it("doesn't come back after Delete Diary, and collecting goes on", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    ann.core:deleteDiary()
    assert.same(EMPTY, diary(ann))
    ann:reload()
    net:run(40)
    ann:logout()
    ann:login()
    net:run(40)
    assert.same(EMPTY, diary(ann))
    bob:move(at(DUSKWOOD)):play({ level = 13 })
    net:run(5)
    assert.same({ [TODAY] = "1431:13" }, zonesOf(ann, "Player-1-Bob"))
    assert.same({ [TODAY] = "level:13" }, milestonesOf(ann, "Player-1-Bob"))
  end)

  it("doesn't bring back an Alt's old spot after Delete Diary when their record next arrives", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    bob:logout()
    bob.character = playing("Bobalt")
    bob:login()
    net:run(40)
    ann.core:deleteDiary()
    bob:move(at(DUSKWOOD)):play({ level = 11 })
    net:run(5)
    assert.same({}, zonesOf(ann, "Player-1-Bob"))
    assert.same({ [TODAY] = "1431:11" }, zonesOf(ann, "Player-1-Bobalt"))
  end)
end)

describe("Delete Diary", function()
  it("isn't undone by a Member who leaves and joins again", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    bob:logout()
    bob.character = playing("Bobalt")
    bob:move(nil)
    net:step(NOON + DAY)
    bob:login()
    net:run(40)
    ann.core:deleteDiary()
    bob.core:leaveCrew()
    net:run(5)
    assert(bob.core:rejoinCrew(bob.core:crews().left[1].id))
    net:run(40)
    assert.is_not_nil(ann:rowFor(bob))
    assert.same({}, diary(ann).zones)
  end)
end)

describe("Keep a Diary", function()
  local function playAlong(on)
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    local mark = #net.wire
    ann.core:setSetting("diary", on)
    visit(net, ann, WESTFALL)
    bob:move(at(DUSKWOOD)):play({ level = 12, deaths = 2 })
    clear({ ann, bob }, 101)
    net:run(70)
    ann:play({ level = 11 })
    cat.core:leaveCrew()
    net:run(70)
    ann:reload()
    net:run(70)
    assert(ann.core:removeMember(bob.memberId))
    net:run(30)
    return net:sent(mark), ann
  end

  it("changes nothing that is sent", function()
    local withDiary, ann = playAlong(true)
    assert.is_true(counts(ann).zones > 0)
    assert.equal(1, counts(ann).left)
    local without = playAlong(false)
    assert.is_true(#without > 0)
    assert.same(without, withDiary)
  end)

  it("off, adds nothing and keeps what is there, and on again goes on from now", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    visit(net, ann, ELWYNN)
    net:run(5)
    local before = diary(ann)
    ann.core:setSetting("diary", false)
    visit(net, ann, WESTFALL)
    bob:move(at(DUSKWOOD)):play({ level = 12 })
    clear({ ann, bob }, 101)
    cat.core:leaveCrew()
    net:run(10)
    assert.same(before, diary(ann))
    ann.core:setSetting("diary", true)
    net:run(5)
    assert.same({ [TODAY] = "1429:10,1436:10" }, zonesOf(ann, "Player-1-Ann"))
    assert.same({}, milestonesOf(ann, "Player-1-Bob"))
  end)

  it("off in a Crew's first run doesn't fill that Crew in later", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann:slot().diary, ann:slot().diaryFilled = nil, nil
    ann.core:setSetting("diary", false)
    ann:reload()
    bob:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    ann.core:setSetting("diary", true)
    ann:reload()
    assert.same(EMPTY, diary(ann))
  end)
end)

describe("Several Crews' Diaries", function()
  local function twoCrews()
    local net, clients = crew({ "Ann", "Bob" })
    local ann = clients[1]
    visit(net, ann, ELWYNN)
    assert(ann.core:startAnother())
    ann:join()
    visit(net, ann, WESTFALL)
    return net, ann, ann.core:crews().list
  end

  it("stay apart, and Delete Diary empties them all", function()
    local net, ann, list = twoCrews()
    assert.same({ [TODAY] = "1436:10" }, zonesOf(ann, "Player-1-Ann"))
    ann:move(nil)
    assert(ann:switchCrew(list[1].id))
    assert.same({ [TODAY] = "1429:10" }, zonesOf(ann, "Player-1-Ann"))
    ann.core:deleteDiary()
    for _, row in ipairs(list) do
      ann:switchCrew(row.id)
      net:run(3)
      assert.same(EMPTY, diary(ann))
    end
  end)

  it("go with a left Crew, and are gone once it is deleted", function()
    local net, clients, code = crew({ "Ann", "Bob" })
    local ann = clients[1]
    visit(net, ann, ELWYNN)
    ann:move(nil)
    ann.core:leaveCrew()
    net:run(5)
    assert.same(EMPTY, diary(ann))
    assert(ann.core:deleteLeftCrew(ann.core:crews().left[1].id))
    ann:join(code)
    net:run(40)
    assert.same({}, zonesOf(ann, "Player-1-Ann"))
  end)
end)

describe("Two Member ids becoming one", function()
  local function wiped(net, ann, code)
    ann:logout()
    ann.db = {}
    net:run(60)
    ann:login()
    ann:join(code)
  end

  it("leaves a friend's Diary whole, and nobody has left", function()
    local net, clients, code = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann:move(at(WESTFALL)):play({ level = 12 })
    net:run(5)
    bob:logout()
    wiped(net, ann, code)
    net:run(60)
    bob:login()
    net:run(120)
    assert.equal(1, bob.core:rosterCounts().members)
    assert.equal("1436:12", zonesOf(bob, "Player-1-Ann")[TODAY])
    assert.same({}, diary(bob).left)
    assert.equal("1436:12", zonesOf(ann, "Player-1-Ann")[TODAY])
    ann:noteMemberId()
    assert(bob.core:removeMember(ann.memberId))
    assert.is_nil(zonesOf(bob, "Player-1-Ann")[TODAY])
  end)

  it("isn't a leave to a friend who knew both", function()
    local net, clients, code = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann:logout()
    ann.db = {}
    net:run(60)
    local legacy = {}
    assert(loadfile("tests/fixtures/legacy_gossip.lua"))("BFF", legacy)
    ann.gossip = legacy.Gossip
    ann:login()
    ann:join(code, true)
    net:run(40)
    local newer = ann.memberId
    local mark = #net.wire
    ann:logout()
    ann.gossip = nil
    net:run(60)
    ann:login()
    net:run(80)
    ann:noteMemberId()
    assert.are_not.equal(newer, ann.memberId)
    local merged = false
    for _, message in ipairs(net:sent(mark, "Ann", "DATA")) do
      for _, record in ipairs(message.records) do
        if record.id == newer and record.now == ann.memberId then merged = true end
      end
    end
    assert.is_true(merged)
    assert.same({}, diary(bob).left)
  end)

  it("takes in the spots from your other computer's copy", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann = clients[1]
    local laptop = copied(ann.db)
    ann:move(at(DUSKWOOD)):play({ level = 12 })
    net:run(5)
    ann:logout()
    ann.db = laptop
    ann:move(nil)
    net:step(NOON + DAY)
    ann:login()
    net:run(40)
    assert.equal("1431:12", zonesOf(ann, "Player-1-Ann")[TODAY])
  end)
end)

describe("Malformed saved data", function()
  local GOOD_CLEAR = { d = TODAY, n = "The Deadmines", p = { "Player-1-Ann" } }

  local function live(net, clients)
    local ann, bob = clients[1], clients[2]
    visit(net, ann, WESTFALL)
    bob:move(at(DUSKWOOD)):play({ level = 12, deaths = 1 })
    net:run(5)
    clear({ ann, bob }, 101)
    bob.core:leaveCrew()
    net:run(5)
    ann:reload()
    return ann
  end

  it("in any part is skipped, and collecting goes on", function()
    for _, junk in ipairs({ "junk", 5, true, { 1, "x", false } }) do
      for _, name in ipairs({ "zones", "milestones", "clears", "left", "former" }) do
        local net, clients = crew({ "Ann", "Bob" })
        clients[1]:slot().diary = { [name] = copied(junk) }
        local ann = live(net, clients)
        assert.equal("1436:10", zonesOf(ann, "Player-1-Ann")[TODAY])
        assert.same({ zones = 2, milestones = 2, clears = 1, left = 1 }, counts(ann))
      end
      local net, clients = crew({ "Ann", "Bob" })
      clients[1]:slot().diary = junk
      assert.equal(2, counts(live(net, clients)).zones)
    end
  end)

  it("doesn't cost what is good beside it", function()
    local net, clients = crew({ "Ann", "Bob" })
    clients[1]:slot().diary = {
      zones = { ["Player-1-Ann"] = { [TODAY] = "x,1429:9,:", [5] = 7, y = "1429:1" }, ["Player-1-Bob"] = "junk" },
      milestones = { ["Player-1-Ann"] = { [TODAY] = "death:2,??,level:9" }, [3] = {} },
      clears = { "junk", { d = "x" }, copied(GOOD_CLEAR), { d = TODAY, n = "Maraudon", p = { 5, {}, "Player-1-Ann" } } },
      left = { gone = { d = TODAY }, old = { d = TODAY, record = { characters = {}, displayName = "Old" } } },
    }
    local ann = clients[1]
    visit(net, ann, WESTFALL)
    ann:play({ deaths = 1 })
    assert(ann.core:removeMember(clients[2].memberId))
    local saved = diary(ann)
    assert.same({ ["Player-1-Ann"] = { [TODAY] = "1429:9,1436:10" } }, saved.zones)
    assert.same({ ["Player-1-Ann"] = { [TODAY] = "death:3,level:9" } }, saved.milestones)
    assert.same({ GOOD_CLEAR, { d = TODAY, n = "Maraudon", p = { "Player-1-Ann" } } }, saved.clears)
    assert.same({ old = { d = TODAY, record = { characters = {}, displayName = "Old" } } }, saved.left)
  end)
end)

describe("Diary.merge", function()
  local function clearOn(day, ...)
    return { d = day, n = "The Deadmines", p = { ... } }
  end

  local function pair()
    return {
      zones = { A = { [1] = "10:5,11:6" }, B = { [1] = "10:1" } },
      milestones = { A = { [1] = "level:6,death:1" } },
      clears = { clearOn(1, "A", "B"), clearOn(3, "A") },
      left = { m1 = { d = 1, record = { characters = {}, displayName = "Early" } } },
      former = { Z = "m1" },
    }, {
      zones = { A = { [1] = "11:4,12:6", [2] = "10:7" } },
      milestones = { A = { [1] = "death:2,level:6,rank:171:75" } },
      clears = { clearOn(1, "B", "A"), clearOn(1, "A", "B"), clearOn(2, "A") },
      left = { m1 = { d = 2, record = { characters = {}, displayName = "Late" } } },
    }
  end

  it("keeps everything from both once, with the lowest level and the most deaths", function()
    local ns = load()
    local a, b = pair()
    local wasA, wasB = copied(a), copied(b)
    local merged = ns.Diary.merge(a, b)
    assert.same({
      zones = { A = { [1] = "10:5,11:4,12:6", [2] = "10:7" }, B = { [1] = "10:1" } },
      milestones = { A = { [1] = "level:6,death:2,rank:171:75" } },
      clears = { clearOn(1, "A", "B"), clearOn(1, "A", "B"), clearOn(2, "A"), clearOn(3, "A") },
      left = { m1 = { d = 2, record = { characters = {}, displayName = "Late" } } },
      former = { Z = "m1" },
    }, merged)
    assert.same(wasA, a)
    assert.same(wasB, b)
    assert.same(merged, ns.Diary.merge(merged, b))
    assert.same(merged, ns.Diary.merge(merged, merged))
  end)
end)
