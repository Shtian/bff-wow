local load = require("tests.load")

local MONDAY = 1798416000
local DAY = 24 * 60 * 60
local WEEK = 7 * DAY
local MIDDLE = 5

local function newCrew(names, options)
  options = options or {}
  local ns = load()
  local net = ns.FakeNet.new({ clock = options.clock or MONDAY + DAY, finalBosses = options.finalBosses,
    region = options.region })
  local clients = {}
  for i, name in ipairs(names) do
    clients[i] = net:add(name, { ruleset = options.ruleset })
    if options.level then clients[i].character.level = options.level end
    clients[i]:login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, ns
end

local function keyed(client)
  local byKey = {}
  for _, square in ipairs(client.core:crewCard().squares) do byKey[square.key] = square end
  return byKey
end

local function onCardWith(key, names)
  for week = 0, 60 do
    local clock = MONDAY + DAY + week * WEEK
    local _, alone = newCrew({ "Ann" }, { clock = clock })
    if keyed(alone[1])[key] then
      local net, clients, ns = newCrew(names or { "Ann" }, { clock = clock })
      return net, clients[1], clients, ns
    end
  end
  error("no card with " .. key)
end

local function doneBy(client, key)
  return #keyed(client)[key].by
end

describe("Your Crew card", function()
  it("is the same for the whole Crew, with nothing sent to agree on it", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local mark = #net.wire
    local keys = {}
    for i, client in ipairs(clients) do
      keys[i] = {}
      for n, square in ipairs(client.core:crewCard().squares) do keys[i][n] = square.key end
    end
    assert.equal(9, #keys[1])
    assert.same(keys[1], keys[2])
    assert.equal(mark, #net.wire)
  end)

  it("isn't there without a Crew", function()
    local net = load().FakeNet.new({ clock = MONDAY })
    local ann = net:add("Ann"):login()
    ann.core:gathered(2575)
    assert.is_nil(ann.core:crewCard())
  end)

  it("reaches friends when a square is done, and shows your own count until then", function()
    local net, ann, clients = onCardWith("kills", { "Ann", "Bob" })
    ann:statistic(107, 6550)
    ann:statistic(107, 6699)
    assert.equal(149, keyed(ann).kills.count)
    assert.equal(150, keyed(ann).kills.need)
    net:run(70)
    assert.equal(0, doneBy(clients[2], "kills"))
    ann:statistic(107, 6700)
    assert.is_nil(keyed(ann).kills.count)
    net:run(70)
    assert.equal(1, doneBy(clients[2], "kills"))
    assert.equal("Ann", keyed(clients[2]).kills.by[1].name)
    assert.equal(1, clients[2].core:crewCard().count)
  end)
end)

describe("Statistics for the Crew card", function()
  it("count from the week's first reading on each Character, added up over Characters", function()
    local net, ann = onCardWith("kills")
    ann:statistic(107, 1000)
    ann:statistic(107, 1100)
    ann.statistics[107] = 20
    ann:play({ guid = "Player-0-Alt", name = "Alt" })
    net:run(2)
    ann:statistic(107, 60)
    assert.equal(140, keyed(ann).kills.count)
  end)

  it("survive a reload and a logout", function()
    local net, ann = onCardWith("kills")
    ann:statistic(107, 1000)
    ann:statistic(107, 1100)
    ann:logout()
    net:run(5)
    ann.statistics[107] = 1120
    ann:login()
    net:run(2)
    ann.core:statisticsChanged()
    assert.equal(120, keyed(ann).kills.count)
  end)

  it("start again at the reset of the region you play in", function()
    local AMERICAS = 1
    local net, clients, ns = newCrew({ "Ann", "Bob" }, { region = AMERICAS })
    local ann, bob = clients[1], clients[2]
    local week = ann.core:crewCard().week
    local reset = ns.CardWeek.new(AMERICAS):startOf(week + 1)
    net:step(reset - 1)
    assert.equal(week, ann.core:crewCard().week)
    net:step(reset)
    assert.equal(week + 1, ann.core:crewCard().week)
    assert.equal(week + 1, bob.core:crewCard().week)
  end)

  it("start again when raids reset, also while you're logged in", function()
    local net, ann, _, ns = onCardWith("kills")
    ann:statistic(107, 1000)
    ann:statistic(107, 1100)
    local week = ann.core:crewCard().week
    net:step(ns.CardWeek.new():startOf(week + 1))
    assert.equal(week + 1, ann.core:crewCard().week)
    for _, square in ipairs(ann.core:crewCard().squares) do
      if square.count and ns.Missions.byKey(square.key).statistics then assert.equal(0, square.count, square.key) end
    end
  end)

  it("a value that only has to change can be money", function()
    local _, ann = onCardWith("letter")
    ann:statistic(1148, "30|TCoin|t")
    assert.equal(0, doneBy(ann, "letter"))
    ann:statistic(1148, "60|TCoin|t")
    assert.equal(1, doneBy(ann, "letter"))
  end)

  it("ignore a value that goes backwards", function()
    local _, ann = onCardWith("kills")
    ann:statistic(107, 1000)
    ann:statistic(107, 1050)
    ann:statistic(107, 0)
    assert.equal(50, keyed(ann).kills.count)
  end)
end)

describe("An emote mission", function()
  local HUG, FACEPALM, LOL, WAVE, VIOLIN = 1042, 1047, 1066, 1065, 1067

  local function emote(client, id, times, moment)
    for _ = 1, times do
      client:statistic(id, ((client.statistics or {})[id] or 0) + 1, moment)
    end
  end

  it("wants waves in three zones, however many you do in one", function()
    local _, ann = onCardWith("waveZones")
    ann:statistic(WAVE, 7)
    ann:play({ zone = "Durotar" })
    emote(ann, WAVE, 20)
    assert.equal(1, keyed(ann).waveZones.count)
    ann:play({ zone = "The Barrens" })
    assert.equal(1, keyed(ann).waveZones.count)
    emote(ann, WAVE, 1)
    ann:play({ zone = "Ashenvale" })
    ann.core:criteriaUpdated({})
    ann:play({ zone = "The Barrens" })
    emote(ann, WAVE, 1)
    assert.equal(1, doneBy(ann, "waveZones"))
  end)

  it("wants a hug for an elite, and you alive half a minute later", function()
    local net, ann = onCardWith("hugElite")
    ann:statistic(HUG, 0)
    emote(ann, HUG, 5)
    net:run(40)
    assert.equal(0, doneBy(ann, "hugElite"))
    emote(ann, HUG, 1, { target = "elite" })
    ann:play({ deaths = 1 })
    net:run(40)
    assert.equal(0, doneBy(ann, "hugElite"))
    emote(ann, HUG, 1, { target = "elite" })
    net:run(10)
    assert.equal(0, doneBy(ann, "hugElite"))
    net:run(30)
    assert.equal(1, doneBy(ann, "hugElite"))
  end)

  it("takes the hug that lasted, not a later one that didn't", function()
    local net, ann = onCardWith("hugElite")
    ann:statistic(HUG, 0)
    emote(ann, HUG, 1, { target = "elite" })
    net:run(20)
    emote(ann, HUG, 1, { target = "elite" })
    net.clock = net.clock + 12
    ann:play({ deaths = 1 })
    net:run(5)
    assert.equal(1, doneBy(ann, "hugElite"))
  end)

  it("counts no hug you died from before the game's count was read", function()
    local net, ann = onCardWith("hugElite")
    ann:statistic(HUG, 0)
    ann.core:criteriaUpdated({ target = "elite" })
    ann:play({ deaths = 1 })
    ann.statistics[HUG] = 1
    ann.core:statisticsChanged()
    net:run(60)
    assert.equal(0, doneBy(ann, "hugElite"))
  end)

  it("counts a hug that lasted, though you died before the game's count could be read", function()
    local net, ann = onCardWith("hugElite")
    ann:statistic(HUG, 0)
    ann:statistic(HUG, "secret", { target = "elite" })
    net:run(35)
    ann:play({ deaths = 1 })
    ann:statistic(HUG, 1)
    assert.equal(1, doneBy(ann, "hugElite"))
  end)

  it("keeps what you had targeted through other events, until the count can be read", function()
    local _, ann = onCardWith("violinKill")
    ann:statistic(VIOLIN, 0)
    ann.core:criteriaUpdated({ target = "kill" })
    ann.core:criteriaUpdated({})
    ann.statistics[VIOLIN] = "secret"
    ann.core:statisticsChanged()
    ann:statistic(VIOLIN, 1)
    assert.equal(1, doneBy(ann, "violinKill"))
  end)

  it("wants the facepalm from the Character who died", function()
    local _, ann = onCardWith("facepalmDeath")
    ann:statistic(FACEPALM, 0)
    ann:play({ deaths = 1 })
    ann:play({ guid = "Player-0-Alt", name = "Alt", level = 5 })
    ann.core:statisticsChanged()
    emote(ann, FACEPALM, 1)
    assert.equal(0, doneBy(ann, "facepalmDeath"))
  end)

  it("wants a facepalm soon after you die", function()
    local net, ann = onCardWith("facepalmDeath")
    ann:statistic(FACEPALM, 0)
    emote(ann, FACEPALM, 5)
    ann:play({ deaths = 1 })
    net:run(6 * 60)
    emote(ann, FACEPALM, 1)
    assert.equal(0, doneBy(ann, "facepalmDeath"))
    ann:play({ deaths = 2 })
    net:run(60)
    emote(ann, FACEPALM, 1)
    assert.equal(1, doneBy(ann, "facepalmDeath"))
  end)

  it("wants a LOL inside a dungeon", function()
    local _, ann = onCardWith("lolDungeon")
    ann:statistic(LOL, 0)
    emote(ann, LOL, 5, { instanceType = "none" })
    assert.equal(0, doneBy(ann, "lolDungeon"))
    emote(ann, LOL, 1, { instanceType = "party" })
    assert.equal(1, doneBy(ann, "lolDungeon"))
  end)

  it("wants the violin over something you killed", function()
    local _, ann = onCardWith("violinKill")
    ann:statistic(VIOLIN, 0)
    emote(ann, VIOLIN, 5, { target = "elite" })
    assert.equal(0, doneBy(ann, "violinKill"))
    emote(ann, VIOLIN, 1, { target = "kill" })
    assert.equal(1, doneBy(ann, "violinKill"))
  end)
end)

describe("What BFF sees for the Crew card", function()
  it("a level, but not one gained before this session", function()
    local net, ann = onCardWith("level")
    ann:logout()
    ann.character.level = 12
    net:run(5)
    ann:login()
    net:run(40)
    assert.equal(0, doneBy(ann, "level"))
    ann:play({ level = 13 })
    assert.equal(1, doneBy(ann, "level"))
  end)

  it("a level on an Alt only when it's an Alt", function()
    local _, ann = onCardWith("altLevel")
    ann:play({ level = 11 })
    assert.equal(0, doneBy(ann, "altLevel"))
    ann:play({ guid = "Player-0-Alt", name = "Alt", level = 5 })
    ann:play({ level = 6 })
    assert.equal(1, doneBy(ann, "altLevel"))
  end)

  it("a level without dying only when nobody died since the level before", function()
    local _, ann = onCardWith("deathless")
    ann:play({ deaths = 1 })
    ann:play({ level = 11 })
    assert.equal(0, doneBy(ann, "deathless"))
    ann:play({ level = 12 })
    assert.equal(1, doneBy(ann, "deathless"))
  end)

  it("a death", function()
    local _, ann = onCardWith("die")
    ann:play({ deaths = 1 })
    assert.equal(1, doneBy(ann, "die"))
  end)

  it("three zones", function()
    local net, ann = onCardWith("zones")
    ann:play({ zone = "Westfall" })
    net:run(2)
    ann:play({ zone = "Elwynn Forest" })
    net:run(2)
    assert.equal(2, keyed(ann).zones.count)
    ann:play({ zone = "Stormwind City" })
    net:run(2)
    assert.equal(1, doneBy(ann, "zones"))
  end)

  local function professions(mining, cooking)
    return {
      { skillLine = 186, name = "Mining", skill = mining, max = 150 },
      { skillLine = 185, name = "Cooking", skill = cooking, max = 150, secondary = true },
    }
  end

  it("a profession raised, but not one first known", function()
    local _, ann = onCardWith("skill")
    ann:play({ professions = professions(70, 1) })
    ann:play({ professions = professions(72, 3) })
    assert.equal(2, keyed(ann).skill.count)
    ann:play({ professions = professions(75, 3) })
    assert.equal(1, doneBy(ann, "skill"))
  end)

  it("two professions, cooking, and a milestone", function()
    for key, skills in pairs({ skillTwo = { 71, 2 }, secondary = { 70, 4 }, milestone = { 75, 1 } }) do
      local _, ann = onCardWith(key)
      ann:play({ professions = professions(70, 1) })
      assert.equal(0, doneBy(ann, key), key)
      ann:play({ professions = professions(skills[1], skills[2]) })
      assert.equal(1, doneBy(ann, key), key)
    end
  end)

  local function beat(client, encounterId, instanceType, success)
    client.core:encounterEnded({ encounterId = encounterId, success = success ~= false, instanceType = instanceType, party = {} })
  end

  it("a dungeon cleared, also one cleared before", function()
    local _, ann = onCardWith("dungeon")
    beat(ann, 1, "party")
    assert.equal(0, doneBy(ann, "dungeon"))
    beat(ann, 2747, "party", false)
    assert.equal(0, doneBy(ann, "dungeon"))
    beat(ann, 2747, "party")
    assert.equal(1, doneBy(ann, "dungeon"))
  end)

  it("any dungeon boss, but not a raid's", function()
    local _, ann = onCardWith("boss")
    beat(ann, 1, "raid")
    assert.equal(0, doneBy(ann, "boss"))
    beat(ann, 1, "party")
    assert.equal(1, doneBy(ann, "boss"))
  end)

  it("a rare, on the list or not, killed before or not", function()
    local _, ann = onCardWith("rare")
    ann.core:rareKilled({ npcId = 999, unlisted = true, name = "Bjarn", guid = "one" })
    assert.equal(1, doneBy(ann, "rare"))
  end)

  it("one kill once, however many events tell of it", function()
    local _, ann = onCardWith("epicRares")
    for _ = 1, 3 do ann.core:rareKilled({ npcId = 1132, guid = "one" }) end
    assert.equal(1, keyed(ann).epicRares.count)
    ann.core:rareKilled({ npcId = 1132, guid = "two" })
    ann.core:rareKilled({ npcId = 100, guid = "three" })
    assert.equal(1, doneBy(ann, "epicRares"))
    assert.equal(MIDDLE, 5)
    assert.equal("epicRares", ann.core:crewCard().squares[MIDDLE].key)
  end)

  it("one kill once, also when a reload comes between the kill and the loot", function()
    local net, ann = onCardWith("epicRares")
    ann.core:rareKilled({ npcId = 1132, guid = "one" })
    ann:logout()
    net:run(5)
    ann:login()
    net:run(2)
    ann.core:rareKilled({ npcId = 1132, guid = "one" })
    assert.equal(1, keyed(ann).epicRares.count)
  end)

  it("a rare elite, by the list or by how the game classifies it", function()
    for _, kill in ipairs({ { npcId = 10119 }, { npcId = 999, elite = true } }) do
      local _, ann = onCardWith("epicRareElite")
      ann.core:rareKilled({ npcId = 1132 })
      assert.equal(0, doneBy(ann, "epicRareElite"))
      ann.core:rareKilled(kill)
      assert.equal(1, doneBy(ann, "epicRareElite"))
    end
  end)

  it("an elite", function()
    local _, ann = onCardWith("elite")
    ann.core:eliteKilled()
    assert.equal(1, doneBy(ann, "elite"))
  end)

  it("three types of fish this week, and one of Nat Pagle's", function()
    local _, ann = onCardWith("fishTypes")
    for _, itemId in ipairs({ 6291, 6291, 6303 }) do ann.core:caught({ items = { { itemId = itemId, quantity = 1 } } }) end
    assert.equal(2, keyed(ann).fishTypes.count)
    ann.core:caught({ items = { { itemId = 6289, quantity = 1 } } })
    assert.equal(1, doneBy(ann, "fishTypes"))

    local _, bob = onCardWith("epicPagle")
    bob.core:caught({ items = { { itemId = 16967, quantity = 1 } } })
    assert.equal(1, doneBy(bob, "epicPagle"))
  end)

  it("fifteen things gathered", function()
    local _, ann = onCardWith("gather")
    for _ = 1, 14 do ann.core:gathered(2575) end
    ann.core:gathered(1)
    assert.equal(14, keyed(ann).gather.count)
    ann.core:gathered(8613)
    assert.equal(1, doneBy(ann, "gather"))
  end)

  it("ten minutes at an inn, added up", function()
    local net, ann = onCardWith("rest")
    ann.core:doing({ resting = true })
    net:run(9 * 60)
    ann.core:doing({})
    net:run(5 * 60)
    assert.equal(9, keyed(ann).rest.count)
    ann.core:doing({ resting = true })
    net:run(62)
    assert.equal(1, doneBy(ann, "rest"))
  end)

  it("a new look, a Legacy Point", function()
    local _, ann = onCardWith("look")
    ann.core:setLook({ hat = "none" })
    assert.equal(0, doneBy(ann, "look"))
    ann.core:setLook({ hat = ann.core.HATS[1].key == "none" and ann.core.HATS[2].key or ann.core.HATS[1].key })
    assert.equal(1, doneBy(ann, "look"))

    local _, bob = onCardWith("legacy")
    bob.core:legacyPoints(12)
    assert.equal(0, doneBy(bob, "legacy"))
    bob.core:legacyPoints(13)
    assert.equal(1, doneBy(bob, "legacy"))
  end)

  it("a Spare offered", function()
    local _, ann = onCardWith("offer")
    assert(ann.core:postSpare("|cff1eff00|Hitem:5191::::::::18:::::::|h[Cruel Barb]|h|r", 1, {}))
    assert.equal(1, doneBy(ann, "offer"))
  end)

  it("a quest flagged to do together", function()
    local _, ann = onCardWith("together")
    ann:quests({ headers = { "Westfall" }, quests = { { id = 101, level = 12, header = 1, shareable = true, step = 0 } } })
    assert(ann.core:setQuestTogether(101, false))
    assert.equal(0, doneBy(ann, "together"))
    assert(ann.core:setQuestTogether(101, true))
    assert.equal(1, doneBy(ann, "together"))
  end)

  it("a raid cleared, once the Crew has a level 60 Character", function()
    local seen = {}
    for week = 0, 60 do
      local _, clients, ns = newCrew({ "Ann" }, { clock = MONDAY + DAY + week * WEEK, level = 60 })
      local ann = clients[1]
      local middle = ann.core:crewCard().squares[MIDDLE]
      local mission = ns.Missions.byKey(middle.key)
      if mission and mission.counts == "raid" and not seen[mission.raid] then
        seen[mission.raid] = true
        for encounterId, name in pairs(ns.Clears.FINAL_BOSSES) do
          if name ~= mission.raid then beat(ann, encounterId, "raid") end
        end
        assert.equal(0, doneBy(ann, middle.key), middle.key)
        for encounterId, name in pairs(ns.Clears.FINAL_BOSSES) do
          if name == mission.raid then beat(ann, encounterId, "raid") end
        end
        assert.equal(1, doneBy(ann, middle.key), middle.key)
      end
    end
    assert.same({
      ["Molten Core"] = true, ["Onyxia's Lair"] = true, ["Zul'Gurub"] = true,
      ["The Barrow Deeps"] = true, ["Hyjal Summit"] = true,
    }, seen)
  end)
end)

describe("The Crew card on Hardcore", function()
  it("has no missions that need a death, by the game's own flag or the Ruleset's name", function()
    for _, ruleset in ipairs({ { recordId = 20, hardcore = true }, { recordId = 20, name = "Hardcore" } }) do
      for week = 0, 9 do
        local _, clients = newCrew({ "Ann" }, { clock = MONDAY + DAY + week * WEEK, ruleset = ruleset })
        local squares = keyed(clients[1])
        assert.is_nil(squares.die or squares.fall or squares.drown or squares.facepalmDeath)
      end
    end
  end)
end)
