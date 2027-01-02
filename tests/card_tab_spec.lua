local load = require("tests.load")

local MONDAY = 1798416000
local DAY = 24 * 60 * 60
local WEEK = 7 * DAY
local MIDDLE = 5
local ns = load()
local CrewCard = ns.CrewCard

local function newCrew(names, clock)
  local net = ns.FakeNet.new({ clock = clock or MONDAY + DAY })
  local clients = {}
  for i, name in ipairs(names) do clients[i] = net:add(name):login() end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(60)
  return net, clients
end

local function epicCrew(names)
  for week = 0, 8 do
    local net, clients = newCrew(names, MONDAY + DAY + week * WEEK)
    if clients[1].core:crewCard().squares[MIDDLE].isEpic then return net, clients end
  end
  error("no epic week")
end

local function finish(client, index)
  local mission = ns.Missions.byKey(client.core:crewCard().squares[index].key)
  local card = client.core.session.card
  card.of = function(self, key) return self.finishedKeys[key] and mission.need or 0 end
  card.finishedKeys = card.finishedKeys or {}
  card.finishedKeys[mission.key] = true
  client.core.session:cardProgress("count", "nothing")
end

local function finishCard(client, but)
  for i = 1, 9 do
    if i ~= MIDDLE and i ~= but then finish(client, i) end
  end
end

local function finishEpic(client)
  local card = client.core.session.card
  local key = client.core:crewCard().squares[MIDDLE].key
  card.of = function(_, asked) return asked == key and 1e6 or 0 end
  client.core.session:cardProgress("count", "nothing")
end

local function told(client, kind)
  local list = {}
  for _, event in ipairs(client.events) do
    if event[1] == "feedEntry" and event[2].kind == kind then list[#list + 1] = event end
  end
  return list
end

local function missionsTold(client)
  local list = {}
  for _, event in ipairs(client.events) do
    if event[1] == "missionDone" then list[#list + 1] = event end
  end
  return list
end

local function kept(client, kind)
  local list = {}
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.kind == kind then list[#list + 1] = entry end
    end
  end
  return list
end

local function toReset(net, client)
  net:step(ns.CardWeek.new():startOf(client.core:crewCard().week + 1) + 60)
  net:run(5)
end

describe("The Crew card tab", function()
  it("shows who did a square, you first, and what's left of the others", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finish(bob, 1)
    net:run(70)
    finish(ann, 1)
    net:run(70)
    local card = ann.core:crewCard()
    assert.equal(1, card.count)
    assert.is_false(card.isFinished)
    assert.same({ "You", "Bob" }, { card.squares[1].names[1].name, card.squares[1].names[2].name })
    assert.equal(2, #card.squares[1].cloth)
    assert.is_true(card.squares[1].isDone)
    assert.is_false(card.squares[2].isDone)
    assert.equal("Open", card.squares[2].status)
    assert.equal("2 of 2 have joined in", card.joined)
    assert.equal("2 days left", card.left)
  end)

  it("gives Members of one class different shades", function()
    local net, clients = newCrew({ "Ann", "Bob", "Cat" })
    for _, client in ipairs(clients) do finish(client, 1) end
    net:run(70)
    local shades = {}
    for _, thread in ipairs(clients[1].core:crewCard().squares[1].cloth) do shades[thread.shade] = thread.class end
    assert.equal(3, #shades)
    assert.equal(shades[1], shades[3])
  end)

  it("sews last week's card onto the quilt, oldest first", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    assert.same({}, ann.core:crewCard().quilt)
    finish(ann, 1)
    toReset(net, ann)
    toReset(net, ann)
    local card = ann.core:crewCard()
    assert.equal(0, card.count)
    assert.equal(2, #card.quilt)
    assert.equal("Week of 23 Dec", card.quilt[1].title)
    assert.equal("1 of 8", card.quilt[1].text)
    assert.is_true(card.quilt[1].squares[1].isDone)
    assert.is_false(card.quilt[1].isFinished)
  end)

  it("starts the quilt with the first week anybody did something", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    toReset(net, ann)
    assert.same({}, ann.core:crewCard().quilt)
    finish(ann, 1)
    toReset(net, ann)
    toReset(net, ann)
    assert.equal(2, #ann.core:crewCard().quilt)
    assert.equal("0 of 8", ann.core:crewCard().quilt[2].text)
  end)

  it("dates a patch from the reset, in your own time", function()
    local KOREA, SEOUL = 2, 9 * 60 * 60
    local net = ns.FakeNet.new({ clock = MONDAY + DAY, region = KOREA })
    local ann = net:add("Ann", { utcOffset = SEOUL }):login()
    ann:join()
    net:run(5)
    finish(ann, 1)
    net:step(ns.CardWeek.new(KOREA):startOf(ann.core:crewCard().week + 1))
    assert.equal("7 days left", ann.core:crewCard().left)
    assert.equal("Week of 24 Dec", ann.core:crewCard().quilt[1].title)
  end)

  it("takes squares that arrive the week after into last week's patch, and none later", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann:logout()
    finish(bob, 1)
    net:run(5)
    net:step(ns.CardWeek.new():startOf(bob.core:crewCard().week + 1) + 60)
    ann:login()
    net:run(60)
    assert.equal("1 of 8", ann.core:crewCard().quilt[1].text)
    assert.same({}, kept(ann, "card"))
  end)

  it("starts a new Member's quilt empty", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    toReset(net, ann)
    local cat = net:add("Cat"):login()
    cat:join(ann.core:crew().code)
    net:run(60)
    assert.same({}, cat.core:crewCard().quilt)
    assert.same({}, kept(cat, "card"))
    assert.equal(1, #ann.core:crewCard().quilt)
  end)
end)

describe("A finished Crew card", function()
  it("is one Feed entry with a toast, on every client", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finishCard(ann, 9)
    net:run(70)
    assert.same({}, kept(bob, "card"))
    finish(bob, 9)
    net:run(70)
    for _, client in ipairs(clients) do
      assert.equal(1, #kept(client, "card"))
      assert.is_true(client.core:crewCard().isFinished)
      assert.equal(1, #told(client, "card"))
      assert.same({ chat = true, toast = true }, told(client, "card")[1][3])
      assert.equal("card", told(client, "card")[1][2].opens)
    end
  end)

  it("stays finished when a Member leaves", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finishCard(ann, 9)
    finish(bob, 9)
    net:run(70)
    bob.core:leaveCrew()
    net:run(70)
    assert.is_true(ann.core:crewCard().isFinished)
    assert.equal(8, ann.core:crewCard().count)
  end)

  it("isn't news again after a reload", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    ann:reload()
    net:run(60)
    assert.equal(1, #kept(ann, "card"))
    assert.is_true(ann.core:crewCard().isFinished)
  end)

  it("isn't news to someone who joins after it", function()
    local net, clients = newCrew({ "Ann" })
    finishCard(clients[1])
    local cat = net:add("Cat"):login()
    cat:join(clients[1].core:crew().code)
    net:run(60)
    assert.is_true(cat.core:crewCard().isFinished)
    assert.same({}, kept(cat, "card"))
    assert.is_true(cat.core:trophies().shelf[1].quiet)
  end)

  it("is a Trophy the first time, and each epic once", function()
    local net, clients = epicCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    finishEpic(ann)
    assert.equal(CrewCard.GOLD, ann.core:camp(300).prize)
    net:run(5)
    local byTrack = {}
    for _, group in ipairs(ann.core:trophies().cabinet) do byTrack[group.track] = group.trophies end
    assert.equal(1, #byTrack.cards)
    assert.equal(1, #byTrack.epics)
    assert.equal("epic", byTrack.epics[1].quality)
    assert.is_true(byTrack.cards[1].fresh)
    toReset(net, ann)
    finishCard(ann)
    for _, group in ipairs(ann.core:trophies().cabinet) do byTrack[group.track] = group.trophies end
    assert.equal(1, #byTrack.cards)
  end)
end)

describe("An epic", function()
  it("is a Feed entry with a toast, naming who did it, and doesn't count towards the eight", function()
    local net, clients = epicCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finishEpic(ann)
    net:run(70)
    local yours, theirs = told(ann, "epic"), told(bob, "epic")
    assert.equal(1, #yours)
    assert.equal(1, #theirs)
    assert.is_true(theirs[1][3].toast)
    assert.equal("card", theirs[1][2].opens)
    assert.is_truthy(yours[1][2].text:find("^You "))
    assert.is_truthy(theirs[1][2].text:find("^Ann "))
    assert.equal(0, ann.core:crewCard().count)
    toReset(net, ann)
    assert.equal("0 of 8, and the epic", ann.core:crewCard().quilt[1].text)
  end)

  it("is the one that was really done, when the friend who did it drew another", function()
    for week = 0, 30 do
      local net, clients = newCrew({ "Ann", "Bob" }, MONDAY + DAY + week * WEEK)
      local ann, bob = clients[1], clients[2]
      local shown = ann.core:crewCard().squares[MIDDLE]
      local code, thisWeek = ann.core:crew().code, ann.core:crewCard().week
      local raid = shown.isEpic and CrewCard.draw(code, thisWeek, { sixty = true })[MIDDLE]
      if raid and raid ~= shown.key then
        bob.core.session.ledger:changeOwn(function(record) return CrewCard.markDone(record, thisWeek, raid, net:now()) end)
        bob:play({ level = bob.character.level + 1 })
        net:run(70)
        assert.is_true(ann.core:crewCard().squares[MIDDLE].isDone)
        assert.is_truthy(kept(ann, "epic")[1].text:find(ns.Missions.byKey(raid).done, 1, true))
        return
      end
    end
    error("no week with two epics")
  end)

  it("has words for when it's done", function()
    for _, list in ipairs({ ns.Missions.EPICS, ns.Missions.RAIDS }) do
      for _, mission in ipairs(list) do assert.is_string(mission.done, mission.key) end
    end
  end)
end)

describe("A mission you did", function()
  it("is told to you alone, and isn't a Feed entry", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finish(ann, 1)
    net:run(70)
    local mission = ann.core:crewCard().squares[1]
    local events = missionsTold(ann)
    assert.equal(1, #events)
    assert.equal(mission.glyph, events[1][2].glyph)
    assert.is_truthy(events[1][2].text:find(mission.words, 1, true))
    assert.equal("card", events[1][2].opens)
    assert.same({ chat = true, toast = true }, events[1][3])
    assert.same({}, kept(ann, "mission"))
    assert.same({}, missionsTold(bob))
  end)

  it("is told when a friend did it first", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    finish(clients[2], 1)
    net:run(70)
    finish(clients[1], 1)
    assert.equal(1, #missionsTold(clients[1]))
  end)

  it("gives way to the news that the week is finished", function()
    local _, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    assert.equal(1, #told(ann, "card"))
    assert.equal(7, #missionsTold(ann))
  end)

  it("gives way to the news of the epic, but not when a friend did the epic first", function()
    local net, clients = epicCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finishEpic(ann)
    net:run(70)
    assert.same({}, missionsTold(ann))
    finishEpic(bob)
    assert.equal(1, #told(bob, "epic"))
    assert.equal(1, #missionsTold(bob))
  end)

  it("gives way to the epic's news when one moment does both", function()
    local _, clients = epicCrew({ "Ann" })
    local ann = clients[1]
    local card = ann.core.session.card
    local epic, other = ann.core:crewCard().squares[MIDDLE].key, ann.core:crewCard().squares[1].key
    card.of = function(_, asked) return (asked == epic or asked == other) and 1e6 or 0 end
    ann.core.session:cardProgress("count", "nothing")
    assert.equal(1, #told(ann, "epic"))
    assert.same({}, missionsTold(ann))
  end)

  it("is still told when it finishes the week before sync settles", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann = clients[1]
    finishCard(ann, 9)
    net:run(70)
    ann:logout()
    net:step(net:now() + 600)
    ann:login()
    local before = #missionsTold(ann)
    finish(ann, 9)
    assert.same({}, told(ann, "card"))
    assert.equal(1, #missionsTold(ann) - before)
  end)

  it("follows the chat line and toast settings", function()
    local _, clients = newCrew({ "Ann" })
    local ann = clients[1]
    ann.core:setChatLines(false)
    finish(ann, 1)
    assert.same({ chat = false, toast = true }, missionsTold(ann)[1][3])
    ann.core:setToasts(false)
    finish(ann, 2)
    assert.equal(1, #missionsTold(ann))
  end)
end)

describe("New squares while you were away", function()
  local function summaryLines(client)
    local lines = {}
    for _, event in ipairs(client.events) do
      if event[1] == "awaySummary" then
        for _, row in ipairs(event[2].stories.rows) do
          if row.kind == "squares" then lines[#lines + 1] = row.text end
        end
      end
    end
    return lines
  end

  it("are one line, only for squares nobody had done when you left", function()
    local net, clients = newCrew({ "Ann", "Bob", "Cat" })
    local ann, bob, cat = clients[1], clients[2], clients[3]
    finish(bob, 1)
    net:run(70)
    ann:logout()
    finish(cat, 1)
    finish(bob, 2)
    finish(cat, 3)
    net:run(70)
    ann:login()
    net:run(60)
    assert.same({ "2 weekly missions done by Bob and Cat" }, summaryLines(ann))
    ann:logout()
    net:run(70)
    ann:login()
    net:run(60)
    assert.equal(1, #summaryLines(ann))
  end)

  it("leaves out squares you saw being done after a reload", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann:logout()
    ann:login()
    net:run(60)
    ann:reload()
    net:run(60)
    finish(bob, 1)
    net:run(70)
    ann:logout()
    net:run(5)
    ann:login()
    net:run(60)
    assert.same({}, summaryLines(ann))
  end)
end)

describe("What's new on the card since you looked", function()
  local function newKeys(client)
    local new = {}
    for i, square in ipairs(client.core:crewCard().squares) do new[i] = square.isNew or nil end
    return new
  end

  it("is what got done since, and nothing once you've looked", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finish(bob, 1)
    net:run(70)
    assert.same({ [1] = true, [MIDDLE] = true }, newKeys(ann))
    ann.core:crewCardSeen()
    assert.same({}, newKeys(ann))
    finish(bob, 2)
    net:run(70)
    ann:reload()
    net:run(60)
    assert.same({ [2] = true }, newKeys(ann))
  end)

  it("is last week's patch the first time you look in a new week", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finish(ann, 1)
    ann.core:crewCardSeen()
    assert.is_nil(ann.core:crewCard().sewnOn)
    toReset(net, ann)
    assert.equal(1, ann.core:crewCard().sewnOn)
    ann.core:crewCardSeen()
    assert.is_nil(ann.core:crewCard().sewnOn)
    toReset(net, ann)
    assert.is_nil(ann.core:crewCard().sewnOn)
  end)

  it("is a patch that a friend's late news filled after you looked, or from weeks ago", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann.core:crewCardSeen()
    ann:logout()
    finish(bob, 1)
    toReset(net, bob)
    bob:logout()
    ann:login()
    net:run(60)
    ann.core:crewCardSeen()
    assert.is_nil(ann.core:crewCard().sewnOn)
    bob:login()
    net:run(120)
    assert.equal(1, ann.core:crewCard().sewnOn)
    toReset(net, ann)
    toReset(net, ann)
    assert.equal(1, ann.core:crewCard().sewnOn)
  end)

  it("isn't a patch for someone who never looked", function()
    local net, clients = newCrew({ "Ann" })
    finish(clients[1], 1)
    toReset(net, clients[1])
    assert.is_nil(clients[1].core:crewCard().sewnOn)
  end)
end)

describe("The badge on Weekly missions", function()
  local function updated(db)
    local net = ns.FakeNet.new({ clock = MONDAY + DAY })
    return net:add("Ann", { db = db or { changesSeen = "3.4.0" } }):login(), net
  end

  it("says New until the tab is opened, also after a reload", function()
    local ann = updated()
    ann:join()
    assert.equal("new", ann.core:crewCardMark())
    ann.core:crewCardSeen()
    assert.is_nil(ann.core:crewCardMark())
    ann:reload()
    assert.is_nil(ann.core:crewCardMark())
  end)

  it("goes away 14 days after it first showed", function()
    local ann, net = updated()
    ann:join()
    ann.core:crewCardMark()
    net:step(net.clock + 13 * DAY)
    assert.equal("new", ann.core:crewCardMark())
    net:step(net.clock + DAY)
    assert.is_nil(ann.core:crewCardMark())
  end)

  it("waits until you have a Crew, and isn't there on a fresh install", function()
    local ann, net = updated()
    assert.is_nil(ann.core:crewCardMark())
    net:step(net.clock + 20 * DAY)
    ann:join()
    assert.equal("new", ann.core:crewCardMark())
    local bob = net:add("Bob"):login()
    bob:join()
    assert.is_nil(bob.core:crewCardMark())
  end)

  it("is apart from the one on Our story", function()
    local ann = updated({ changesSeen = "3.4.0", story = { badgeDone = true } })
    ann:join()
    assert.is_nil(ann.core:storyMark())
    assert.equal("new", ann.core:crewCardMark())
  end)
end)

describe("The saved quilt", function()
  it("keeps a finished week as it was when its missions have been replaced since", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    local patch = ann:slot().quilt.patches[ann.core:crewCard().week]
    local gone = patch.keys[1]
    patch.keys[1], patch.done.waves, patch.cloth.waves = "waves", patch.done[gone], patch.cloth[gone]
    patch.done[gone], patch.cloth[gone] = nil, nil
    ann:reload()
    net:run(60)
    local card = ann.core:crewCard()
    assert.same({ 8, "Wave 10 times", true }, { card.count, card.squares[1].words, card.squares[1].isDone })
  end)

  it("keeps its good patches when another is damaged", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    toReset(net, ann)
    local patches = ann:slot().quilt.patches
    local week = ann.core:crewCard().week
    patches[week - 5], patches[week - 6] = { keys = {} }, "torn"
    patches.last, ann:slot().quilt.told = {}, { w = "?" }
    ann:slot().quilt.earlier = { w = week - 1, prize = "a pony" }
    patches[week - 1].prize = "a pony"
    patches[week - 7] = { keys = { "a", "b", "c", nil, "e", "f", "g", "h", "i" }, done = {}, cloth = {} }
    ann:reload()
    net:run(60)
    local card = ann.core:crewCard()
    assert.equal(1, #card.quilt)
    assert.is_true(card.quilt[1].isFinished)
    assert.equal(CrewCard.prize(ann.core:crew().code, week - 1), ann.core:camp(300).prize)
  end)
end)

describe("Who did a square", function()
  local function doersOf(client, week, index)
    local patch, ids = client:slot().quilt.patches[week], {}
    for i, thread in ipairs(patch.cloth[patch.keys[index]]) do ids[i] = thread.by or "nobody" end
    return ids
  end

  it("is kept in the patch, for more Members than there are colours", function()
    local names = { "Ann", "Bob", "Cat", "Dan", "Eve", "Fay", "Gus", "Hal", "Ida" }
    local net, clients = newCrew(names)
    local ann, ids = clients[1], {}
    for i, client in ipairs(clients) do
      finish(client, 1)
      net:run(70)
      ids[i] = client.memberId
    end
    local week = ann.core:crewCard().week
    assert.equal(8, #ann.core:crewCard().squares[1].cloth)
    toReset(net, ann)
    toReset(net, ann)
    ann:reload()
    net:run(60)
    assert.same(ids, doersOf(ann, week, 1))
    assert.equal(8, #ann.core:crewCard().quilt[1].squares[1].cloth)
  end)

  it("goes from every patch when you Remove them, but their colour stays", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finish(ann, 1)
    net:run(70)
    finish(bob, 1)
    net:run(70)
    local week = ann.core:crewCard().week
    for _ = 1, 3 do toReset(net, ann) end
    assert.same({ ann.memberId, bob.memberId }, doersOf(ann, week, 1))
    assert(ann.core:removeMember(bob.memberId))
    assert.same({ ann.memberId, "nobody" }, doersOf(ann, week, 1))
    ann:reload()
    net:run(60)
    assert.equal(2, #ann.core:crewCard().quilt[1].squares[1].cloth)
  end)

  it("is still you when your new id turns out to be your old one", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    local id, code = ann.memberId, ann.core:crew().code
    bob:logout()
    ann:logout()
    ann.db = {}
    net:run(60)
    ann:login()
    ann:join(code)
    ann:relink()
    net:run(60)
    ann:noteMemberId()
    assert.are_not.equal(id, ann.memberId)
    finish(ann, 1)
    local week = ann.core:crewCard().week
    for _ = 1, 3 do toReset(net, ann) end
    assert.same({ ann.memberId }, doersOf(ann, week, 1))
    bob:login()
    net:run(200)
    ann:noteMemberId()
    assert.equal(id, ann.memberId)
    assert.same({ id }, doersOf(ann, week, 1))
  end)
end)

describe("A square's card field", function()
  it("is the same only while no square is added", function()
    local a = { w = 5, d = { fish = 1 }, last = { w = 4, d = {} } }
    assert.is_true(CrewCard.same(a, { w = 5, d = { fish = 2 }, last = { w = 4, d = {} } }))
    assert.is_false(CrewCard.same(a, { w = 5, d = { fish = 1, hugs = 2 }, last = { w = 4, d = {} } }))
    assert.is_false(CrewCard.same(a, { w = 5, d = { hugs = 1 }, last = { w = 4, d = {} } }))
    assert.is_false(CrewCard.same(nil, a))
    assert.is_true(CrewCard.same(nil, nil))
  end)
end)

describe("The prize", function()
  local function weekOf(client)
    return client.core:crewCard().week
  end

  local function tellsPrize(entry, prize)
    return entry.text:find(ns.Text.sentence(CrewCard.PRIZE_WORDS[prize]), 1, true) ~= nil
  end

  it("starts when the card is finished, and ends after the week that follows", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    local prize = CrewCard.prize(ann.core:crew().code, weekOf(ann))
    finishCard(ann, 9)
    net:run(70)
    assert.is_nil(ann.core:camp(300).prize)
    finish(ann, 9)
    net:run(70)
    assert.is_true(tellsPrize(kept(ann, "card")[1], prize))
    for _, client in ipairs(clients) do
      assert.equal(prize, client.core:camp(300).prize)
      assert.equal(prize, client.core:pocketCamp().prize)
    end
    toReset(net, ann)
    assert.equal(prize, bob.core:camp(300).prize)
    toReset(net, ann)
    assert.is_nil(bob.core:camp(300).prize)
  end)

  it("is shown from the first day, and as won once the card is finished", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    local prize = CrewCard.prize(ann.core:crew().code, weekOf(ann))
    assert.equal(prize, ann.core:crewCard().prize.camp.prize)
    assert.is_false(ann.core:crewCard().prize.isWon)
    finishCard(ann)
    assert.is_true(ann.core:crewCard().prize.isWon)
    toReset(net, ann)
    assert.is_false(ann.core:crewCard().prize.isWon)
    assert.equal(CrewCard.prize(ann.core:crew().code, weekOf(ann)), ann.core:crewCard().prize.camp.prize)
  end)

  it("gives way to the next finished card's", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    toReset(net, ann)
    finishCard(ann)
    assert.equal(CrewCard.prize(ann.core:crew().code, weekOf(ann)), ann.core:camp(300).prize)
  end)

  it("is gold for an epic, whether or not the card is finished", function()
    local net, clients = epicCrew({ "Ann" })
    local ann = clients[1]
    finishEpic(ann)
    net:run(5)
    assert.equal("gold", ann.core:camp(300).prize)
    finishCard(ann)
    assert.equal("gold", ann.core:camp(300).prize)
    assert.is_false(tellsPrize(kept(ann, "card")[1], CrewCard.prize(ann.core:crew().code, weekOf(ann))))
  end)

  it("is there for someone who joins the week after", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    local prize = ann.core:camp(300).prize
    toReset(net, ann)
    local cat = net:add("Cat"):login()
    cat:join(ann.core:crew().code)
    net:run(60)
    assert.equal(prize, cat.core:camp(300).prize)
  end)

  it("stays for them when a friend who earned it leaves", function()
    local net, clients = newCrew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    finishCard(ann, 9)
    finish(bob, 9)
    net:run(70)
    local prize = ann.core:camp(300).prize
    toReset(net, ann)
    local cat = net:add("Cat"):login()
    cat:join(ann.core:crew().code)
    net:run(60)
    bob.core:leaveCrew()
    net:run(70)
    assert.equal(prize, cat.core:camp(300).prize)
    cat:reload()
    net:run(60)
    assert.equal(prize, cat.core:camp(300).prize)
    assert.same({}, cat.core:crewCard().quilt)
    toReset(net, ann)
    assert.is_nil(cat.core:camp(300).prize)
  end)

  it("stays what it was when a later version has other prizes, for a new Member too", function()
    local net, clients = newCrew({ "Ann" })
    local ann = clients[1]
    finishCard(ann)
    local prize = ann.core:camp(300).prize
    toReset(net, ann)
    local cat = net:add("Cat"):login()
    cat:join(ann.core:crew().code)
    net:run(60)
    local prizeNow = CrewCard.prize
    CrewCard.prize = function() return prize == "bard" and "feast" or "bard" end
    finish(ann, 1)
    net:run(70)
    ann:reload()
    cat:reload()
    net:run(60)
    local anns, cats = ann.core:camp(300).prize, cat.core:camp(300).prize
    CrewCard.prize = prizeNow
    assert.same({ prize, prize }, { anns, cats })
  end)

  it("isn't promised or shown with the Camp off", function()
    local _, clients = newCrew({ "Ann" })
    local ann = clients[1]
    assert.is_string(ann.core:crewCard().prize.title)
    assert.is_table(ann.core:crewCard().prize.camp)
    ann.core:setSetting("camp", false)
    assert.is_nil(ann.core:crewCard().prize.title)
    assert.is_nil(ann.core:crewCard().prize.camp)
    finishCard(ann)
    assert.is_nil(ann.core:prize())
    assert.is_false(tellsPrize(kept(ann, "card")[1], CrewCard.prize(ann.core:crew().code, weekOf(ann))))
  end)

  it("has words for every prize", function()
    for _, prize in ipairs(CrewCard.PRIZES) do assert.is_string(CrewCard.PRIZE_WORDS[prize], prize) end
    assert.is_string(CrewCard.PRIZE_WORDS[CrewCard.GOLD])
  end)
end)
