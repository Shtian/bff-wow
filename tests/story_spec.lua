local load = require("tests.load")
local readJson = require("dkjson").decode

local DAY = 24 * 60 * 60
local TODAY = 20800
local NOON = TODAY * DAY + DAY / 2
local ELWYNN, WESTFALL, STORMWIND = 1429, 1436, 1453
local ZONES = { [ELWYNN] = ELWYNN, [WESTFALL] = WESTFALL, [STORMWIND] = STORMWIND }
local BOSSES = { [101] = "The Deadmines", [102] = "Wailing Caverns" }
local NORMAL = { realmName = "Forever Normal", recordId = 7, faction = "Alliance", serverId = "1", name = "Normal" }
local FIXTURE, QUILT_FIXTURE = "tests/fixtures/story-1.json", "tests/fixtures/story-1-quilt.json"
local SITE = "https://bffcamp.com/crews#BFF1:"
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local SETTLED = 40

local function playing(name, extra)
  local character = {
    guid = "Player-1-" .. name, name = name, lastName = "Frost", classFilename = "WARRIOR", raceFile = "Human", sex = 2,
    level = 10, xp = 55, maxXp = 1000, zone = "Elwynn Forest", deaths = 0, money = 12345,
    professions = { { skillLine = 356, name = "Fishing", icon = 136245, skill = 40, max = 75, secondary = true } },
  }
  for field, value in pairs(extra or {}) do character[field] = value end
  return character
end

local function add(net, name, extra)
  return net:add(name, { character = playing(name, extra), ruleset = NORMAL, version = "3.2.0" }):login()
end

local function crew(...)
  local ns = load()
  local net = ns.FakeNet.new({ clock = NOON, zones = ZONES, finalBosses = BOSSES })
  local clients = {}
  for i, name in ipairs({ ... }) do clients[i] = add(net, name) end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(SETTLED)
  return net, clients, ns
end

local function visit(net, client, mapId)
  client:move({ mapId = mapId, x = 0.5, y = 0.5 })
  net:run(3)
end

local function clear(net, clients, encounterId)
  local party = {}
  for i, client in ipairs(clients) do party[i] = { guid = client.character.guid, name = client.name, isPlayer = true } end
  for _, client in ipairs(clients) do
    client.core:encounterEnded({ encounterId = encounterId, instanceType = "party", success = true, party = party })
  end
  net:run(SETTLED)
end

local function unpacked(link)
  local bytes, held, bits = {}, 0, 0
  for letter in link:sub(#SITE + 1):gmatch(".") do
    held, bits = held * 64 + LETTERS:find(letter, 1, true) - 1, bits + 6
    if bits >= 8 then
      bits = bits - 8
      bytes[#bytes + 1] = string.char(math.floor(held / 2 ^ bits))
      held = held % 2 ^ bits
    end
  end
  return (assert(_G.LibStub("LibDeflate"):DecompressDeflate(table.concat(bytes))))
end

local function jsonOf(client)
  return unpacked(client.core:story().text)
end

local function storyOf(client)
  return readJson(jsonOf(client))
end

local function friendIn(story, id)
  for _, friend in ipairs(story.crews[1].friends) do
    if friend.id == id then return friend end
  end
end

local function keysIn(value, found)
  found = found or {}
  for key, item in pairs(value) do
    found[key] = true
    if type(item) == "table" then keysIn(item, found) end
  end
  return found
end

local function catch(client, itemId)
  client.core:caught({ items = { { itemId = itemId } }, zone = "Elwynn Forest", mapId = ELWYNN })
end

local function slay(client, npcId)
  client.core:rareKilled({ npcId = npcId, name = "Timber", zone = "Dun Morogh" })
end

local function playedCrew()
  local net, clients, ns = crew("Ann", "Bob", "Cat")
  local ann, bob, cat = unpack(clients)
  visit(net, ann, ELWYNN)
  visit(net, ann, WESTFALL)
  visit(net, bob, ELWYNN)
  catch(ann, 6289)
  slay(bob, 1132)
  slay(cat, 1132)
  ann.core:setLook({ hat = "wizard", pet = "owl" })
  bob:play({ level = 11 })
  clear(net, { ann, bob, cat }, 101)
  net:run(SETTLED)
  cat.core:leaveCrew()
  net:run(SETTLED)
  return net, clients, ns
end

local function contentsOf(path)
  local file = assert(io.open(path))
  local text = file:read("*a"):gsub("%s+$", "")
  file:close()
  return text
end

local function patch(keys, start, doneBy)
  local made = { keys = keys, done = {}, cloth = {} }
  for i, by in pairs(doneBy) do made.done[keys[i]], made.cloth[keys[i]] = start + i * DAY / 2, by end
  return made
end

local function crewWithQuilt()
  local _, clients, ns = crew("Ann", "Bob")
  local ann, bob = clients[1], clients[2]
  local weeks, slot = ns.CardWeek.new(), ann:slot()
  local code, thisWeek = slot.crew.code, weeks:at(NOON)
  local function thread(client, shade) return { class = "WARRIOR", shade = shade, by = client.memberId } end
  local a, b = thread(ann, 1), thread(bob, 2)
  local gone = { class = "MAGE", shade = 1, by = "goneaway" }
  slot.removed.goneaway = { displayName = "Cat", version = NOON - DAY }

  local function draw(week) return ns.CrewCard.draw(code, week) end
  local function hasQuests(week) return table.concat(draw(week), " "):find("quests%f[^%w]") ~= nil end
  local function isEpicWeek(week) return draw(week)[ns.CrewCard.MIDDLE] ~= ns.CrewCard.FIRE end
  local function latest(fits, before)
    while not fits(before) do before = before - 1 end
    return before
  end
  local epicWeek = latest(isEpicWeek, thisWeek - 1)
  local finishedWeek = latest(function(week) return hasQuests(week) and not isEpicWeek(week) end, epicWeek - 1)

  local start = weeks:startOf(finishedWeek)
  local finished = patch(draw(finishedWeek), start, {
    { a }, { b, a }, { a }, { gone }, { a, b, gone }, { b }, { a, gone }, { b }, { a, b },
  })
  finished.finished = { time = start + 9 * DAY / 2, seen = start + 9 * DAY / 2 + 60 }
  finished.prize = ns.CrewCard.prize(code, finishedWeek)
  start = weeks:startOf(epicWeek)
  local epic = patch(draw(epicWeek), start, { [2] = { b }, [5] = { a, b } })
  epic.epic = { key = epic.keys[5], time = epic.done[epic.keys[5]], seen = start + 3 * DAY }
  epic.prize = ns.CrewCard.GOLD
  slot.quilt.patches = {
    [finishedWeek] = finished, [epicWeek] = epic,
    [thisWeek] = patch(draw(thisWeek), weeks:startOf(thisWeek), { { a } }),
  }
  slot.feed = {
    { kind = "card", week = finishedWeek, time = finished.finished.time, seen = true, text = "The Crew did all of this week's missions!" },
    { kind = "epic", week = epicWeek, mission = epic.epic.key, time = epic.epic.time, seen = true, text = ("You and Bob %s. Epic!"):format(ns.Missions.byKey(epic.epic.key).done) },
  }
  return ann, { finished = finishedWeek, epic = epicWeek, this = thisWeek }, ns
end

describe("The link to Our story", function()
  it("says what the site was told it says", function()
    local _, clients = playedCrew()
    clients[1]:slot().quilt = nil
    assert.equal(contentsOf(FIXTURE), jsonOf(clients[1]))
  end)

  it("says what the site was told about the quilt", function()
    assert.equal(contentsOf(QUILT_FIXTURE), jsonOf((crewWithQuilt())))
  end)

  it("has every patch with everyone's thread, and no name on that of someone Removed", function()
    local ann, week, ns = crewWithQuilt()
    local slot = ann:slot()
    local many = {}
    for i = 1, 12 do many[i] = { class = "MAGE", shade = 3, by = ("many%04d"):format(i) } end
    slot.quilt.patches[week.epic].cloth[slot.quilt.patches[week.epic].keys[2]] = many
    slot.records.oldid = { id = "oldid", version = 5, left = true, now = ann.memberId, characters = {} }
    slot.quilt.patches[week.this].cloth[slot.quilt.patches[week.this].keys[1]][1].by = "oldid"
    slot.quilt.earlier = { w = week.this - 1, prize = "fair" }
    local before = ns.Ledger.copied(slot.quilt)
    local quilt = storyOf(ann).crews[1].quilt
    assert.same(before, slot.quilt)
    assert.same({ "patches" }, { next(quilt) and "patches", next(quilt, "patches") })
    local finished, epic = quilt.patches[tostring(week.finished)], quilt.patches[tostring(week.epic)]
    local this = quilt.patches[tostring(week.this)]
    assert.equal(ns.CardWeek.new():startOf(week.finished), finished.start)
    assert.same({ { class = "MAGE", shade = 1 } }, finished.cloth[finished.keys[4]])
    assert.equal(12, #epic.cloth[epic.keys[2]])
    assert.equal(ann.memberId, this.cloth[this.keys[1]][1].by)
  end)

  it("skips a damaged patch or quilt, and a week nobody did anything in has only its missions", function()
    local ann, week = crewWithQuilt()
    local patches = ann:slot().quilt.patches
    patches[week.finished].done.wave = "yesterday"
    patches[week.epic].epic.time = -1
    patches.last, patches[week.this].done, patches[week.this].cloth = patches[week.this], {}, {}
    patches[week.this].prize, patches[week.this].card = "a pony", { w = 1 }
    local quilt = storyOf(ann).crews[1].quilt
    assert.same({ [tostring(week.this)] = { start = quilt.patches[tostring(week.this)].start, keys = patches[week.this].keys } },
      quilt.patches)
    for _, broken in ipairs({ 5, { patches = "none" }, {} }) do
      ann:slot().quilt = broken
      assert.is_nil(storyOf(ann).crews[1].quilt)
    end
  end)

  it("has the quilt of a Crew you've left too, by the region's own week", function()
    local ns = load()
    local KOREA = 2
    local net = ns.FakeNet.new({ clock = NOON, region = KOREA })
    local ann = add(net, "Ann")
    ann:join()
    net:run(SETTLED)
    ann.core:leaveCrew()
    net:run(SETTLED)
    ann.core:startAnother()
    ann:join()
    net:run(SETTLED)
    local weeks = ns.CardWeek.new(KOREA)
    for i = 1, 2 do
      local week = weeks:at(NOON)
      assert.equal(weeks:startOf(week), storyOf(ann).crews[i].quilt.patches[tostring(week)].start)
    end
  end)

  it("has only letters an address can hold after the #", function()
    local _, clients = crew("Ann", "Bob")
    local link = clients[1].core:story().text
    assert.equal(SITE, link:sub(1, #SITE))
    assert.is_nil(link:sub(#SITE + 1):find("[^%w%-_]"))
  end)

  it("isn't there without a Crew", function()
    local ns = load()
    local ann = add(ns.FakeNet.new({ clock = NOON }), "Ann")
    assert.is_nil(ann.core:story())
    assert.is_nil(ann.core:storyFacts())
  end)

  it("puts the Crew you're playing with first and those you've left last", function()
    local net, clients = crew("Ann", "Bob")
    local ann = clients[1]
    local first = ann.core:crew().code
    ann.core:startAnother()
    local left = ann:join()
    net:run(SETTLED)
    ann.core:leaveCrew()
    net:run(SETTLED)
    ann.core:startAnother()
    local latest = ann:join()
    net:run(SETTLED)
    local story = storyOf(ann)
    assert.same({ latest, first, left }, { story.crews[1].code, story.crews[2].code, story.crews[3].code })
    assert.same({ false, false, true }, { story.crews[1].left, story.crews[2].left, story.crews[3].left })
    assert.equal("It has all 3 of your Crews in it, also one you've left. This one comes first.", ann.core:story().crewsText)
  end)

  it("says who caught and killed something by name, with the GUID beside it", function()
    local net, clients = playedCrew()
    local story = storyOf(clients[1])
    local mine = story.crews[1].me.catches["6289"]
    assert.same({ "Ann", "Player-1-Ann" }, { mine.c, mine.g })
    assert.equal("Bob", friendIn(story, clients[2].memberId).rares["1132"].c)
    local kill = story.crews[1].goals.rareKills["1132"]
    assert.equal(kill.g, "Player-1-" .. kill.character)
    local gone = story.crews[1].diary.left[clients[3].memberId].record
    assert.same({ "Cat", "Player-1-Cat" }, { gone.rares["1132"].c, gone.rares["1132"].g })
    assert.truthy(net)
  end)

  it("keeps gold, XP, the Crew chat and where friends are out of it", function()
    local net, clients = playedCrew()
    clients[1].core:setCrewChat("OurSecretChat", "hunter2")
    net:run(SETTLED)
    local json, story = jsonOf(clients[1]), storyOf(clients[1])
    local names = keysIn(story)
    for _, field in ipairs({ "money", "xp", "maxXp", "crewChat", "quests", "heard", "via", "generation" }) do
      assert.is_nil(names[field], field)
    end
    assert.is_nil(json:find("OurSecretChat", 1, true))
    assert.is_nil(json:find("hunter2", 1, true))
    local theirs = keysIn(friendIn(story, clients[2].memberId).characters)
    local gone = keysIn(story.crews[1].diary.left[clients[3].memberId].record.characters)
    for _, field in ipairs({ "lastPlayed", "mapId", "x", "y", "zone", "instance" }) do
      assert.is_nil(theirs[field], field)
      assert.is_nil(gone[field], field)
    end
    local friend = friendIn(story, clients[2].memberId)
    for _, field in ipairs({ "playTimes", "spares", "claims", "reactions" }) do assert.is_nil(friend[field], field) end
    assert.equal(WESTFALL, story.crews[1].me.characters[1].mapId)
  end)

  it("leaves empty tables out, and keeps numbered steps as names", function()
    local _, clients = crew("Ann", "Bob")
    local ann = clients[1]
    ann.db.crews[ann.core.session.id].goals.reached.crewLevels = { [1] = NOON }
    local json = jsonOf(ann)
    assert.is_nil(json:find("{}", 1, true))
    assert.is_nil(json:find("[]", 1, true))
    assert.truthy(json:find('"crewLevels":{"1":' .. NOON .. "}", 1, true))
  end)

  it("has nothing but the name of someone you Removed", function()
    local net, clients = playedCrew()
    local ann, bob = clients[1], clients[2]
    local slot = ann.db.crews[ann.core.session.id]
    slot.feed[#slot.feed + 1] = {
      kind = "ding", time = NOON, memberId = ann.memberId, own = true, level = 11,
      reactions = { { by = bob.memberId, n = 1, time = NOON }, { by = "someone", n = 1, time = NOON } },
    }
    slot.feedJoins[bob.memberId] = NOON
    assert(ann.core:removeMember(bob.memberId))
    net:run(SETTLED)
    local json, story = jsonOf(ann), storyOf(ann)
    assert.is_nil(json:find("Player-1-Bob", 1, true))
    local reactions = story.crews[1].feed[#story.crews[1].feed].reactions
    assert.equal(1, #reactions)
    assert.equal("someone", reactions[1].by)
    assert.is_nil((story.crews[1].feedJoins or {})[bob.memberId])
    assert.same({ displayName = "Bob" }, story.crews[1].removed[bob.memberId])
    assert.is_nil(friendIn(story, bob.memberId))
  end)

  it("says which settings you've changed, but not where windows stand", function()
    local _, clients = crew("Ann", "Bob")
    local core = clients[1].core
    assert.is_nil(storyOf(clients[1]).settings)
    core:setToasts(false)
    core:setPaused(true)
    core:setPanelPlace(700, 600, 10, 900)
    core:setToastPosition(10, 20)
    core:setPocketCampPosition(10, 20)
    assert.same({ toasts = false }, storyOf(clients[1]).settings)
  end)

  it("skips what is broken in the saved data", function()
    local _, clients = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    local slot = ann.db.crews[ann.core.session.id]
    ann.db.crews.broken = 5
    ann.db.crews.nobody = { crew = { code = "AAAA-BBBB" }, memberId = "nobody" }
    slot.records.wrong = "a"
    slot.records["ex-bob"] = { id = "ex-bob", version = 1, characters = {} }
    slot.records.other = { id = "another", version = 1, characters = {} }
    slot.records[bob.memberId].look = { hat = "not a key", pet = "cat" }
    slot.records[bob.memberId].characters.bad = 7
    slot.records[bob.memberId].characters["Player-1-Bob"].sex = 77
    slot.records[bob.memberId].catches = { [6289] = "caught", [6291] = { t = NOON, money = 500, z = {} } }
    slot.label = ("x"):rep(61)
    slot.goals.rareKills = { [1132] = false }
    slot.diary = { zones = 4, clears = { 1 }, left = { x = 1 } }
    local story = storyOf(ann)
    assert.equal(1, #story.crews)
    assert.is_nil(story.crews[1].label)
    assert.equal(1, #story.crews[1].friends)
    local friend = friendIn(story, bob.memberId)
    assert.same({ pet = "cat" }, friend.look)
    assert.equal(1, #friend.characters)
    assert.is_nil(friend.characters[1].sex)
    assert.same({ ["6291"] = { t = NOON } }, friend.catches)
  end)

  it("sends the Crew nothing", function()
    local net, clients = playedCrew()
    local mark = #net.wire
    clients[1].core:story()
    clients[1].core:storyFacts()
    assert.equal(mark, #net.wire)
  end)
end)

describe("A story over the site's limits", function()
  local function withFriends(client, count, change)
    local slot = client.db.crews[client.core.session.id]
    for i = 1, count do
      local id = ("many%04d"):format(i)
      slot.records[id] = { id = id, version = NOON + i, characters = {}, displayName = "Friend" .. i }
      if change then change(slot.records[id], i) end
    end
  end

  it("drops those who left first, oldest first, when there are over 100 friends", function()
    local _, clients = crew("Ann")
    withFriends(clients[1], 105, function(record, i) record.left = i > 95 or nil end)
    local story = storyOf(clients[1])
    assert.equal(100, #story.crews[1].friends)
    assert.truthy(friendIn(story, "many0001"))
    assert.is_nil(friendIn(story, "many0100"))
    assert.truthy(friendIn(story, "many0101"))
  end)

  it("keeps the 60 Characters played last", function()
    local _, clients = crew("Ann")
    withFriends(clients[1], 1, function(record)
      for i = 1, 70 do
        local guid = ("Player-1-%04d"):format(i)
        record.characters[guid] = { guid = guid, name = "Alt", level = 1, lastPlayed = i }
      end
    end)
    local characters = storyOf(clients[1]).crews[1].friends[1].characters
    assert.equal(60, #characters)
    assert.equal("Player-1-0011", characters[1].guid)
  end)

  local function noise(length)
    local state, letters = 7, {}
    for i = 1, length do
      state = state * 16807 % 2147483647
      letters[i] = string.char(97 + state % 26)
    end
    return table.concat(letters)
  end

  it("drops Crews you've left before the one you're playing with, and says which", function()
    local net, clients = crew("Ann")
    local ann = clients[1]
    local big = ann.core.session.id
    ann.core:renameCrew("Old guild")
    ann.core:leaveCrew()
    net:run(SETTLED)
    ann.core:startAnother()
    ann:join()
    net:run(SETTLED)
    ann.db.crews[big].feed = { { kind = "ding", text = noise(900000) } }
    local made = ann.core:story()
    assert.same({ 1, 0, { "Old guild" } }, { made.crews, made.left, made.dropped })
    assert.equal("There wasn't room for Old guild.", made.droppedText)
    assert.equal(1, #storyOf(ann).crews)
  end)

  it("gives no link when the Crew you're playing with is too big alone", function()
    local _, clients = crew("Ann")
    local ann = clients[1]
    ann.db.crews[ann.core.session.id].feed = { { kind = "ding", text = noise(900000) } }
    assert.is_nil(ann.core:story().text)
  end)

  it("has at most 20 Crews", function()
    local _, clients, ns = crew("Ann")
    local ann = clients[1]
    for i = 1, 25 do
      local copy = ns.Ledger.copied(ann.db.crews[ann.core.session.id])
      copy.label = "Crew " .. i
      ann.db.crews["copy" .. i] = copy
    end
    assert.equal(20, ann.core:story().crews)
    assert.equal(6, #ann.core:story().dropped)
  end)
end)

describe("What the page says about the story", function()
  it("counts days, zones, clears and friends", function()
    local net, clients = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    visit(net, ann, ELWYNN)
    net:step(NOON + DAY)
    visit(net, ann, WESTFALL)
    clear(net, { ann, bob }, 101)
    local facts = ann.core:storyFacts()
    assert.equal("2 days together", facts.title)
    assert.equal("2 zones, 1 dungeon clear and 1 friend", facts.text)
    assert.is_false(facts.alone)
  end)

  it("says it takes friends when you're alone, and lights no fire", function()
    local net, clients = crew("Ann")
    visit(net, clients[1], ELWYNN)
    local facts = clients[1].core:storyFacts()
    assert.equal("Your story starts here", facts.title)
    assert.equal("It gets better with friends in it, and every day you play.", facts.text)
    assert.is_true(facts.alone)
    assert.is_nil(facts.fire)
  end)

  it("lights the fire where the Crew was on most days, a city counting as the zone round it", function()
    local net, clients, ns = crew("Ann", "Bob")
    visit(net, clients[1], WESTFALL)
    visit(net, clients[1], ELWYNN)
    assert.same(ns.Globe.spot("westfall"), clients[1].core:storyFacts().fire)
    net:step(NOON + DAY)
    visit(net, clients[1], STORMWIND)
    assert.same(ns.Globe.spot("elwynn"), clients[1].core:storyFacts().fire)
  end)

  it("knows when no Diary is kept", function()
    local _, clients = crew("Ann", "Bob")
    assert.is_true(clients[1].core:storyFacts().keepsDiary)
    clients[1].core:setSetting("diary", false)
    assert.is_false(clients[1].core:storyFacts().keepsDiary)
  end)
end)
