local load = require("tests.load")

local function playing(name)
  return {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
end

local function crew(names)
  local ns = load()
  local net = ns.FakeNet.new()
  local clients = {}
  for i, name in ipairs(names) do
    clients[i] = net:add(name, { character = playing(name) }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, ns
end

local function eventsOf(client, name)
  local found = {}
  for _, e in ipairs(client.events) do
    if e[1] == name then found[#found + 1] = e end
  end
  return found
end

local function lastLeave(client)
  local changes = eventsOf(client, "crewChatChanged")
  local last = changes[#changes]
  return last and last[2]
end

describe("The Crew chat", function()
  it("is unset in a new Crew and joins nothing", function()
    local _, clients = crew({ "Ann" })
    local chat = clients[1].core:crewChat()
    assert.is_nil(chat.name)
    assert.is_nil(chat.setText)
    assert.equal(1, chat.members)
    assert.is_nil(clients[1].core:crewChatJoin())
  end)

  it("reaches every Member, who join it with its password", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    assert.equal(3, a.core:crewChat().members)

    assert.is_true(a.core:setCrewChat("  Campfire ", "s3cret"))
    net:run(10)

    for _, client in ipairs({ a, b, c }) do
      assert.same({ name = "Campfire", password = "s3cret" }, client.core:crewChatJoin())
    end
    local chat = b.core:crewChat()
    assert.equal("Campfire", chat.name)
    assert.equal("s3cret", chat.password)
    assert.equal("set by Ann, 0m ago", chat.setText)
    assert.equal("set by you, 0m ago", a.core:crewChat().setText)
  end)

  it("prints one chat line when a new value arrives, not for your own write", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net:run(10)
    net:run(10)

    assert.same({ { "crewChatNews", "Ann set the Crew chat to Campfire." } }, eventsOf(b, "crewChatNews"))
    assert.same({}, eventsOf(a, "crewChatNews"))

    a.core:clearCrewChat()
    net:run(10)
    assert.equal("Ann cleared the Crew chat.", eventsOf(b, "crewChatNews")[2][2])
    assert.is_nil(b.core:crewChatJoin())
    assert.is_nil(b.core:crewChat().name)
    assert.equal("cleared by Ann, 0m ago", b.core:crewChat().setText)
  end)

  it("uses the newest write among Members, the Member id breaking a tie", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net.clock = net.clock + 5
    b.core:setCrewChat("Hearth")
    net:run(10)
    assert.equal("Hearth", a.core:crewChat().name)
    assert.equal("Hearth", b.core:crewChat().name)

    a.core:setCrewChat("Lantern")
    b.core:setCrewChat("Lodge")
    net:run(10)
    assert.equal(a.core:crewChat().name, b.core:crewChat().name)
  end)

  it("makes your own change win even within the same second as the last one", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local second = net.clock
    b.core:setCrewChat("Hearth")
    net:run(10)
    assert.equal("Hearth", a.core:crewChat().name)
    net.clock = second
    a.core:setCrewChat("Campfire")
    assert.equal("Campfire", a.core:crewChat().name)
    net:run(10)
    assert.equal("Campfire", b.core:crewChat().name)
  end)

  it("skips left and Removed Members' writes", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    a.core:setCrewChat("Campfire")
    net.clock = net.clock + 5
    c.core:setCrewChat("Hearth")
    net:run(10)
    assert.equal("Hearth", b.core:crewChat().name)

    b.core:removeMember(c.memberId)
    assert.equal("Campfire", b.core:crewChat().name)

    net.clock = net.clock + 5
    a.core:setCrewChat("Lantern")
    net:run(10)
    a.core:leaveCrew()
    net:run(10)
    assert.is_nil(b.core:crewChat().name)
    assert.is_nil(b.core:crewChatJoin())
  end)

  it("asks the client to leave the previous Crew chat only when it's renamed or cleared", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net:run(10)
    assert.is_nil(lastLeave(b))

    a.core:setCrewChat("Campfire", "newpass")
    net:run(10)
    assert.is_nil(lastLeave(b))
    assert.same({ name = "Campfire", password = "newpass" }, b.core:crewChatJoin())

    a.core:setCrewChat("Hearth")
    net:run(10)
    assert.equal("Campfire", lastLeave(b))
    assert.equal("Campfire", lastLeave(a))

    a.core:clearCrewChat()
    net:run(10)
    assert.equal("Hearth", lastLeave(b))
  end)

  it("never asks to leave it when switching or leaving the Crew", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net:run(10)
    local before = #eventsOf(b, "crewChatChanged")
    b.core:leaveCrew()
    net:run(10)
    assert.is_nil(b.core:crewChatJoin())
    for i = before + 1, #eventsOf(b, "crewChatChanged") do
      assert.is_nil(eventsOf(b, "crewChatChanged")[i][2])
    end
  end)

  it("never asks to leave it while a leave waits for the link, even when your write was the newest", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b.core:setCrewChat("Campfire")
    net.clock = net.clock + 5
    a.core:setCrewChat("Hearth")
    net:run(10)
    local before = #eventsOf(a, "crewChatChanged")
    a:lockdown(true)
    a.core:leaveCrew()
    a.core:tick()
    assert.equal(before, #eventsOf(a, "crewChatChanged"))
    assert.is_nil(a.core:crewChat())
    assert.is_nil(a.core:crewChatJoin())
  end)

  it("words the confirmation for every Member", function()
    local _, clients = crew({ "Ann", "Bob", "Cat" })
    assert.equal("This changes the Crew chat for all 3 Members.", clients[1].core:crewChat().confirm)
    local _, alone = crew({ "Dan" })
    assert.equal("This changes the Crew chat for everyone in your Crew.", alone[1].core:crewChat().confirm)
  end)

  it("joins only while the personal setting is on, which it is by default", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net:run(10)
    assert.is_true(b.core:setting("crewChat"))
    b.core:setSetting("crewChat", false)
    assert.is_nil(b.core:crewChatJoin())
    assert.equal("Campfire", b.core:crewChat().name)
    b.core:setSetting("crewChat", true)
    assert.same({ name = "Campfire" }, b.core:crewChatJoin())
  end)

  it("keeps what it last saw across a reload, so it says nothing again", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net:run(10)
    local said, changes = #eventsOf(b, "crewChatNews"), #eventsOf(b, "crewChatChanged")
    b:reload()
    b.core:tick()
    net:run(10)
    assert.equal(said, #eventsOf(b, "crewChatNews"))
    assert.equal(changes, #eventsOf(b, "crewChatChanged"))
  end)

  it("says once when the game won't let you in, and shows it until the Crew chat changes", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setCrewChat("Campfire")
    net:run(10)
    local said = #eventsOf(b, "crewChatNews")

    b.core:crewChatRefused("Elsewhere")
    assert.is_nil(b.core:crewChat().problem)
    b.core:crewChatRefused("campfire")
    b.core:crewChatRefused("Campfire")
    local message = "The game won't let you into Campfire. Pick a new name."
    assert.equal(message, b.core:crewChat().problem)
    assert.equal(said + 1, #eventsOf(b, "crewChatNews"))
    assert.equal(message, eventsOf(b, "crewChatNews")[said + 1][2])

    a.core:setCrewChat("Campfire", "fixed")
    net:run(10)
    assert.is_nil(b.core:crewChat().problem)
  end)

  it("follows the game's name rules and refuses a case-only rename", function()
    local _, clients = crew({ "Ann" })
    local core = clients[1].core
    local function refused(name, password) return select(2, core:setCrewChat(name, password)) end
    assert.equal("crewChatEmpty", refused("  "))
    assert.equal("crewChatSpaces", refused("Camp fire"))
    assert.equal("crewChatTooLong", refused(("x"):rep(32)))
    assert.equal("crewChatDigits", refused("12345"))
    assert.equal("crewChatBuiltIn", refused("trade"))
    assert.equal("crewChatBuiltIn", refused("LookingForGroup"))
    assert.equal("crewChatBff", refused("bffabc1234"))
    assert.equal("crewChatPassword", refused("Campfire", ("p"):rep(17)))
    assert.is_true(core:setCrewChat(("x"):rep(31), ("p"):rep(16)))
    assert.is_true(core:setCrewChat("Campfire1"))
    assert.equal("crewChatCase", refused("CAMPFIRE1"))
    assert.is_true(core:setCrewChat("Campfire1", "other"))
  end)

  it("needs a Crew", function()
    local ns = load()
    local net = ns.FakeNet.new()
    local a = net:add("Ann", { character = playing("Ann") }):login()
    assert.is_nil(a.core:crewChat())
    assert.same({ nil, "noCrew" }, { a.core:setCrewChat("Campfire") })
    assert.same({ nil, "noCrew" }, { a.core:clearCrewChat() })
  end)

  it("merges a well-formed value in a record and refuses a malformed one", function()
    local ns = load()
    local ledger = ns.Ledger.new({}, function() return 1 end, math.random)
    local record = {
      id = "other123", version = 5, characters = {},
      crewChat = { name = "Campfire", password = "pw", setAt = 10 },
    }
    assert.is_true((ledger:merge(record, "other123")))
    assert.is_false((ledger:merge({ id = "bad12345", version = 5, crewChat = { name = 3, setAt = 1 } }, "x")))
  end)
end)
