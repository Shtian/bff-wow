local load = require("tests.load")

local function crew(names)
  local ns = load()
  local net = ns.FakeNet.new()
  local clients = {}
  for i, name in ipairs(names) do clients[i] = net:add(name):login() end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, ns
end

local function legacyPointsEntries(client)
  local list = {}
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.kind == "legacyPoints" then list[#list + 1] = entry end
    end
  end
  return list
end

local function texts(client)
  local list = {}
  for i, entry in ipairs(legacyPointsEntries(client)) do list[i] = entry.text end
  return list
end

local function events(client, name)
  local list = {}
  for _, event in ipairs(client.events) do
    if event[1] == name then list[#list + 1] = event[2] end
  end
  return list
end

local function reach(net, client, points)
  client.core:legacyPoints(points)
  net:run(90)
end

describe("Legacy Points Feed entries", function()
  it("are made at 15, 25, 40 and 55, once each, naming the Member", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    reach(net, ann, 14)
    for _, points in ipairs({ 15, 16, 24, 25, 39, 40, 54, 55, 56 }) do reach(net, ann, points) end
    assert.same({ "Ann reached 55 Legacy Points", "Ann reached 40 Legacy Points",
      "Ann reached 25 Legacy Points", "Ann reached 15 Legacy Points" }, texts(bob))
    local entry = legacyPointsEntries(bob)[1]
    assert.is_nil(entry.guid)
    assert.equal(55, entry.reward)
    assert.equal(54, entry.from)
  end)

  it("collapse a jump to one entry for the highest threshold crossed", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    reach(net, ann, 10)
    reach(net, ann, 42)
    assert.same({ "Ann reached 40 Legacy Points" }, texts(bob))
    assert.equal(10, legacyPointsEntries(bob)[1].from)
  end)

  it("treat the first Legacy Points seen for a Member as a silent baseline", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    reach(net, ann, 30)
    assert.same({}, texts(bob))
    assert.same({}, texts(ann))
  end)

  it("make nothing for a drop, or a field that goes missing", function()
    local net, clients, ns = crew({ "Ann" })
    local core = clients[1].core
    local function receive(points)
      local record = {
        id = "member01", version = net:now(), displayName = "Kari",
        characters = {
          ["Player-0-Kari"] = { guid = "Player-0-Kari", name = "Kari", level = 10, lastPlayed = net:now() },
        },
        legacyPoints = points,
      }
      core:received(ns.Codec.encode({ type = "DATA", from = "member01", records = { record } }))
      net:run(1)
    end
    receive(30)
    receive(10)
    receive(nil)
    receive(25)
    assert.same({}, texts(clients[1]))
    receive(41)
    assert.same({ "Kari reached 40 Legacy Points" }, texts(clients[1]))
  end)

  it("go out right away, as a live chat line", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    reach(net, ann, 24)
    bob.events = {}
    ann.core:legacyPoints(25)
    net:run(2)
    local lines = {}
    for _, entry in ipairs(events(bob, "feedEntry")) do lines[#lines + 1] = entry.text end
    assert.same({ "Ann reached 25 Legacy Points" }, lines)
  end)

  it("log your own crossings as seen", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann = clients[1]
    reach(net, ann, 24)
    ann.events = {}
    reach(net, ann, 25)
    assert.same({ "You reached 25 Legacy Points" }, texts(ann))
    assert.is_true(legacyPointsEntries(ann)[1].seen)
    assert.same({}, events(ann, "feedEntry"))
  end)

  it("tag the Member once, with the highest reward, in While you were away", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    reach(net, ann, 10)
    bob.core:setChatLines(false)
    bob.core:setToasts(false)
    reach(net, ann, 16)
    reach(net, ann, 26)
    bob:logout()
    net:run(2)
    bob.events = {}
    bob:login()
    net:run(40)
    local summary = events(bob, "awaySummary")[1]
    assert.equal(2, summary.count)
    assert.equal("Ann", summary.members[1].displayName)
    assert.same({ { text = "25 Legacy Points", highlight = false } }, summary.members[1].tags)
    assert.same({}, summary.members[1].characters)
  end)
end)
