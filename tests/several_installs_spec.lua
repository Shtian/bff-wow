local load = require("tests.load")

local DAY = 24 * 60 * 60
local SETTLED = 40

local function copied(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for k, v in pairs(value) do result[k] = copied(v) end
  return result
end

local function legacyGossip()
  local legacy = {}
  assert(loadfile("tests/fixtures/legacy_gossip.lua"))("BFF", legacy)
  return legacy.Gossip
end

local function crew(friends, friendOptions)
  local ns = load()
  local net = ns.FakeNet.new({ clock = 1000000 })
  local ann = net:add("Ann"):login()
  local code = ann:join()
  local others = {}
  for i = 1, friends or 1 do
    others[i] = net:add("Bob" .. string.char(96 + i), friendOptions):login()
    others[i]:join(code)
  end
  net:run(SETTLED)
  return net, ann, others, ns
end

local function useOtherComputer(net, ann, otherDb)
  ann:logout()
  local thisDb = ann.db
  ann.db = otherDb
  net:run(60)
  return thisDb
end

local function login(net, client)
  client:login()
  net:run(SETTLED)
  return client
end

local function slayRare(net, client, npcId)
  client.core:rareKilled({ npcId = npcId, name = "Rare " .. npcId, zone = "Durotar" })
  net:run(70)
end

local function lastDataFrom(net, client)
  local record
  for _, message in ipairs(net:sent(0, client.name, "DATA")) do
    for _, sent in ipairs(message.records) do
      if sent.id == client.memberId then record = sent end
    end
  end
  return record
end

local function raresSent(net, client)
  local ids = {}
  for id in pairs(lastDataFrom(net, client).rares or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end

local function kindsAbout(client, memberId)
  local kinds = {}
  for _, day in ipairs(client.core:feed()) do
    for _, entry in ipairs(day.entries or {}) do
      if entry.memberId == memberId then kinds[#kinds + 1] = entry.kind end
    end
  end
  return kinds
end

describe("A Member on two computers", function()
  it("keeps what each computer did, back and forth", function()
    local net, ann = crew()
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    local desktop = useOtherComputer(net, ann, laptop)
    login(net, ann)
    slayRare(net, ann, 222)
    assert.same({ 111, 222 }, raresSent(net, ann))

    useOtherComputer(net, ann, desktop)
    login(net, ann)
    slayRare(net, ann, 333)
    assert.same({ 111, 222, 333 }, raresSent(net, ann))
  end)

  it("gets it back from any of nine friends", function()
    local net, ann = crew(9)
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(70)
    assert.same({ 111 }, raresSent(net, ann))
  end)

  it("gets it back from a friend on an older BFF", function()
    local net, ann = crew(1, { gossip = legacyGossip() })
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(70)
    assert.same({ 111 }, raresSent(net, ann))
  end)

  it("takes in the other computer's copy when the friend holding it logs in later", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    others[1]:logout()
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    slayRare(net, ann, 222)
    others[1]:login()
    net:run(SETTLED + 70)
    assert.same({ 111, 222 }, raresSent(net, ann))
  end)

  it("sends nothing of its own until friends have had time to answer", function()
    local net, ann = crew()
    ann:logout()
    net:run(60)
    local mark = #net.wire
    ann:login()
    ann:play({ level = 11 })
    net:run(9)
    assert.same({}, net:sent(mark, "Ann", "DATA"))
    net:run(5)
    assert.is_true(#net:sent(mark, "Ann", "DATA") > 0)
  end)

  it("shows online at once while it listens", function()
    local net, ann, others = crew()
    ann:logout()
    net:run(60)
    assert.is_false(others[1]:rowFor(ann).online)
    ann:login()
    net:run(3)
    assert.is_true(others[1]:rowFor(ann).online)
  end)

  it("brings nothing taken in as news", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    ann:play({ level = 12, deaths = 2 })
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.events = {}
    login(net, ann)
    assert.equal(0, ann:count("notice"))
    assert.equal(2, ann.core:deaths(ann.character.guid))
    assert.same({}, kindsAbout(ann, ann.memberId))
    assert.is_true(others[1]:rowFor(ann).online)
  end)

  it("counts a death on top of those from the other computer", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    ann:play({ deaths = 3 })
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.character.deaths = 0
    login(net, ann)
    assert.equal(3, others[1]:rowFor(ann).deaths)
    ann:play({ deaths = ann.core:deaths(ann.character.guid) + 1 })
    net:run(5)
    assert.equal(4, others[1]:rowFor(ann).deaths)
  end)

  it("keeps an Alt removed on the other computer removed", function()
    local net, ann, others = crew()
    ann:logout()
    ann.character = { guid = "Player-0-Annalt", name = "Annalt", level = 4, classFilename = "MAGE", zone = "Durotar" }
    login(net, ann)
    ann:logout()
    ann.character = { guid = "Player-0-Ann", name = "Ann", level = 10, classFilename = "MAGE", zone = "Durotar" }
    login(net, ann)
    local desktop = useOtherComputer(net, ann, copied(ann.db))
    slayRare(net, login(net, ann), 111)
    local laptop = useOtherComputer(net, ann, desktop)
    login(net, ann)
    assert.equal(1, #others[1]:rowFor(ann).alts)

    assert.is_true(ann.core:removeAlt(ann.memberId, "Player-0-Annalt"))
    net:run(5)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    assert.same({}, others[1]:rowFor(ann).alts)
    assert.same({}, ann.core:rows()[1].alts)
  end)

  it("takes the display name chosen on the other computer", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    ann.core:setDisplayName("Annie")
    net:run(5)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    assert.equal("Annie", others[1]:rowFor(ann).displayName)
  end)

  it("leaves the Crew here too after leaving it on the other computer", function()
    local net, ann = crew()
    local laptop = copied(ann.db)
    ann.core:leaveCrew()
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.events = {}
    login(net, ann)
    assert.is_nil(ann.core:crew())
    assert.equal(1, ann:count("notice", "leftCrewElsewhere"))
    assert.equal(1, #ann.core:crews().left)

    ann.core:rejoinCrew(ann.core:crews().left[1].id)
    ann:relink()
    net:run(SETTLED + 70)
    assert.is_table(ann.core:crew())
  end)

  it("keeps sending to a friend who can't send its copy back", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    others[1].core:removeMember(ann.memberId)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(5 * 60)
    local mark = #net.wire
    ann:play({ level = 11 })
    net:run(5)
    assert.is_true(#net:sent(mark, "Ann", "DATA") > 0)
  end)
end)

describe("A game crash", function()
  it("loses nothing a friend had already received", function()
    local net, ann = crew()
    ann:reload()
    net:run(5)
    slayRare(net, ann, 111)
    ann:crash()
    net:run(60)
    login(net, ann)
    net:run(70)
    assert.same({ 111 }, raresSent(net, ann))
  end)
end)

describe("OwnCopies", function()
  local ns = load()
  local OwnCopies = ns.OwnCopies

  local function record(fields)
    local result = { id = "ann", version = 100, characters = {} }
    for k, v in pairs(fields or {}) do result[k] = v end
    return result
  end

  local function spare(id, item, time, to)
    return { i = id, s = item, l = 1, t = time, r = to, c = to and "Player-0-Bob" or nil }
  end

  local function spareIds(merged)
    local ids = {}
    for _, item in ipairs(merged.spares or {}) do ids[item.i] = item.s end
    return ids
  end

  it("keeps the earliest first catch and rare, and the highest count", function()
    local merged = OwnCopies.merge(
      record({ catches = { [1] = { t = 50, n = 5, z = "Here" } }, rares = { [7] = { t = 50 } } }),
      record({ catches = { [1] = { t = 20, n = 3, z = "There" }, [2] = { t = 30, n = 1 } }, rares = { [7] = { t = 10 }, [8] = { t = 11 } } }))
    assert.same({ [1] = { t = 20, n = 5, z = "There" }, [2] = { t = 30, n = 1 } }, merged.catches)
    assert.same({ [7] = { t = 10 }, [8] = { t = 11 } }, merged.rares)
  end)

  it("adds up counts when the copy continues what was loaded here", function()
    local base = record({ catches = { [1] = { t = 5, n = 10 } } })
    local mine = record({ catches = { [1] = { t = 5, n = 12 } } })
    local theirs = record({ catches = { [1] = { t = 5, n = 14 } } })
    assert.equal(16, OwnCopies.merge(mine, theirs, base, true).catches[1].n)
    assert.equal(14, OwnCopies.merge(mine, theirs, base, false).catches[1].n)
  end)

  it("drops what the other computer deleted only when its copy continues this one", function()
    local held = { spares = { spare(1, "100", 5) } }
    local mine, theirs, base = record(held), record(), record(held)
    assert.is_nil(OwnCopies.merge(mine, theirs, base, true).spares)
    assert.same({ [1] = "100" }, spareIds(OwnCopies.merge(mine, theirs, base, false)))
  end)

  it("doesn't bring back what was deleted here this session", function()
    local held = { spares = { spare(1, "100", 5) } }
    assert.is_nil(OwnCopies.merge(record(), record(held), record(held), false).spares)
  end)

  it("lets Given beat open", function()
    local merged = OwnCopies.merge(record({ spares = { spare(1, "100", 5, "bob") } }), record({ spares = { spare(1, "100", 5) } }))
    assert.equal("bob", merged.spares[1].r)
  end)

  it("renumbers this computer's Spare when both used the number", function()
    local merged, renumbered = OwnCopies.merge(
      record({ spares = { spare(3, "100", 5) } }), record({ spares = { spare(3, "200", 6), spare(4, "300", 7) } }))
    assert.same({ [3] = "200", [4] = "300", [5] = "100" }, spareIds(merged))
    assert.same({ [3] = 5 }, renumbered)
  end)

  it("keeps the newest of each Character with the highest death count", function()
    local function character(level, lastPlayed, deaths)
      return { a = { guid = "a", name = "Ann", level = level, lastPlayed = lastPlayed, deaths = deaths } }
    end
    local merged = OwnCopies.merge(record({ characters = character(5, 10, 4) }), record({ characters = character(9, 20, 1) }))
    assert.equal(9, merged.characters.a.level)
    assert.equal(4, merged.characters.a.deaths)
  end)

  it("keeps a field a newer BFF wrote", function()
    assert.same({ x = 1 }, OwnCopies.merge(record(), record({ shiny = { x = 1 } })).shiny)
  end)

  it("survives fields of the wrong shape", function()
    local merged = OwnCopies.merge(record({ catches = { [1] = { t = 1, n = 1 } } }),
      record({ catches = "no", rares = { [1] = 5 }, clears = 3, spares = "x", claims = { 4 }, reactions = 1, quests = 7 }))
    assert.same({ [1] = { t = 1, n = 1 } }, merged.catches)
    assert.is_nil(merged.rares)
  end)

  it("forgets gaps after 30 days and keeps at most 30", function()
    local gaps = OwnCopies.noteGap({}, 10, 20)
    assert.is_table(OwnCopies.gapAt(gaps, 15))
    assert.is_nil(OwnCopies.gapAt(gaps, 10))
    assert.is_nil(OwnCopies.gapAt(gaps, 20))
    assert.equal(1, #OwnCopies.noteGap(gaps, 25, 21 + 30 * DAY))
    for i = 2, 60 do gaps = OwnCopies.noteGap(gaps, i * 10, i * 10 + 5) end
    assert.equal(30, #gaps)
  end)
end)

describe("Play times from two computers", function()
  local PlayTimes = load().PlayTimes

  local function summary(week, slot, digit, since)
    return { since = since, week = week, slots = ("0"):rep(slot) .. digit .. ("0"):rep(167 - slot) }
  end

  it("count an hour played on either, week by week", function()
    local both = PlayTimes.combined(summary(100, 3, "1", 50), summary(99, 3, "1", 40))
    assert.same(summary(100, 3, "3", 40), both)
  end)

  it("let weeks older than four age out", function()
    assert.same(summary(104, 3, "1", 40), PlayTimes.combined(summary(104, 3, "1", 50), summary(99, 3, "f", 40)))
  end)
end)
