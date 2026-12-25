local load = require("tests.load")
local ROOM = load().Framing.ROOM

local function fixed(value)
  return function() return value end
end

local function crew(names, options, netOptions)
  local ns = load()
  local net = ns.FakeNet.new(netOptions)
  local clients = {}
  for i, name in ipairs(names) do
    clients[i] = net:add(name, options and options[name]):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(20)
  return net, clients, ns, code
end

local function sentSince(net, _, from, name, kind)
  return net:sent(from, name, kind)
end

describe("Two Members", function()
  it("see each other's row within one DIGEST round", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    local row = a:rowFor(b)
    assert.is_table(row)
    assert.equal("Bob", row.name)
    assert.equal("Bob", row.displayName)
    assert.is_true(row.online)
    assert.is_table(b:rowFor(a))
    assert.is_true(b:rowFor(a).online)
    assert.is_false(a.core:crew().alone)
    assert.is_true(a:count("changed") > 0)
    assert.is_number(net:now())
  end)

  it("see a ding right away, but a zone change only after 10 seconds", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a:play({ level = 11 })
    net:run(2)
    assert.equal(11, b:rowFor(a).level)

    a:play({ zone = "Westfall" })
    net:run(5)
    assert.equal("Elwynn Forest", b:rowFor(a).zone)
    a:play({ zone = "Duskwood" })
    net:run(7)
    assert.equal("Duskwood", b:rowFor(a).zone)
  end)

  local function ownData(net, mark, client)
    local id = client.memberId
    local records = {}
    for _, message in ipairs(net:sent(mark, client.name, "DATA")) do
      for _, record in ipairs(message.records) do
        if record.id == id then records[#records + 1] = record end
      end
    end
    return records
  end

  local function zoneOf(record)
    local _, character = next(record.characters)
    return character.zone
  end

  it("send the zone once you land, not for each zone you fly over", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a.core:doing({ flying = true })
    local mark = #net.wire
    a:play({ zone = "Westfall" })
    net:run(15)
    a:play({ zone = "Duskwood" })
    net:run(15)
    assert.same({}, ownData(net, mark, a))
    assert.equal("Elwynn Forest", b:rowFor(a).zone)

    a.core:doing({})
    net:run(5)
    assert.same({}, ownData(net, mark, a))
    net:run(6)
    local sent = ownData(net, mark, a)
    assert.equal(1, #sent)
    assert.equal("Duskwood", zoneOf(sent[1]))
    assert.equal("Duskwood", b:rowFor(a).zone)
  end)

  it("send a death in flight right away, with the zone you're over", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a.core:doing({ flying = true })
    a:play({ zone = "Westfall" })
    net:run(15)
    local mark = #net.wire
    a:play({ deaths = 1 })
    net:run(2)
    local sent = ownData(net, mark, a)
    assert.equal(1, #sent)
    assert.equal("Westfall", zoneOf(sent[1]))
    assert.equal("Westfall", b:rowFor(a).zone)

    mark = #net.wire
    a.core:doing({})
    net:run(15)
    assert.same({}, ownData(net, mark, a))
  end)

  it("sends a death right away, and XP along with the next send", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    local mark = #net.wire
    a:play({ xp = 500 })
    net:run(5)
    assert.same({}, sentSince(net, ns, mark, "Ann", "DATA"))
    assert.equal(0, b:rowFor(a).xp)

    a:play({ deaths = 1 })
    net:run(2)
    assert.equal(500, b:rowFor(a).xp)
  end)

  it("send XP and gold within a minute, without waiting for the heartbeat", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    net:run(5 * 60)
    a:play({ xp = 500, money = 12345 })
    net:run(61)
    assert.equal(500, b:rowFor(a).xp)
    assert.equal(12345, b:rowFor(a).money)
  end)

  it("send a heartbeat every 5 minutes, so neither goes offline", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    local mark = #net.wire
    net:run(30 * 60)
    local beats = 0
    for _, message in ipairs(sentSince(net, ns, mark, "Ann")) do
      if message.type == "DATA" then beats = beats + 1 end
    end
    assert.is_true(beats >= 5 and beats <= 7, "heartbeats: " .. beats)
    assert.is_true(b:rowFor(a).online)
    assert.is_true(a:rowFor(b).online)
  end)

  it("ignore their own messages echoed back by the channel", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a = clients[1]
    net:run(40)
    local events = #a.events
    local mark = #net.wire
    for _, item in ipairs(net.wire) do
      if item.from == "Ann" then a.core:received(item.message) end
    end
    net:run(10)
    assert.equal(events, #a.events)
    assert.same({}, sentSince(net, ns, mark, "Ann"))
  end)

  it("mark a Member offline the moment they leave the channel", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    b:logout()
    net:run(1)
    assert.is_false(a:rowFor(b).online)
    assert.equal("Bob", a:rowFor(b).name)
  end)

  it("flip someone who goes quiet to offline after 12 minutes", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    b:logout(true)
    net:run(11 * 60)
    assert.is_true(a:rowFor(b).online)
    local changed = a:count("changed")
    net:run(2 * 60)
    assert.is_false(a:rowFor(b).online)
    assert.equal(changed + 1, a:count("changed"))
  end)

  it("keep a silent Member online but quiet while they stay in the channel", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    b:lockdown(true)
    local changed = a:count("changed")
    net:run(13 * 60)
    local row = a:rowFor(b)
    assert.is_true(row.online)
    assert.is_true(row.quiet)
    assert.equal("online · quiet", row.lastSeenText)
    assert.is_true(a:count("changed") > changed)
    assert.equal(1, a.core:rosterCounts().online)

    b:lockdown(false)
    net:run(5)
    row = a:rowFor(b)
    assert.is_true(row.online)
    assert.is_false(row.quiet)
    assert.equal("online", row.lastSeenText)
  end)

  it("mark a quiet Member offline when they leave the channel", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    b:lockdown(true)
    net:run(13 * 60)
    b:logout()
    net:run(1)
    assert.is_false(a:rowFor(b).online)
  end)

  it("mark a quiet Member offline when a whisper to them bounces", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    b:lockdown(true)
    net:run(13 * 60)
    b:logoutStillListed()
    assert.is_true(a:rowFor(b).online)
    net:run(6 * 60)
    assert.is_false(a:rowFor(b).online)
  end)

  it("send nothing at logout", function()
    local net, clients = crew({ "Ann", "Bob" })
    local mark = #net.wire
    clients[2]:logout()
    net:run(1)
    assert.equal(mark, #net.wire)
  end)
end)

describe("Gossip", function()
  it("lets C learn A's ding from B and D, who send it to C only", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat", "Dan" }, {
      Bob = { random = fixed(0) },
      Dan = { random = fixed(0.99) },
    })
    local a, c = clients[1], clients[3]

    c:logout()
    net:run(1)
    a:play({ level = 11 })
    net:run(2)
    a:logout()
    net:run(1)

    local mark = #net.wire
    c:login()
    net:run(10)

    assert.equal(11, c:rowFor(a).level)
    assert.is_false(c:rowFor(a).online)
    for _, name in ipairs({ "Bob", "Dan" }) do
      local data = sentSince(net, ns, mark, name, "DATA")
      assert.equal(1, #data, name)
      assert.equal("Cat", data[1].to, name)
    end
  end)

  it("keeps an own change that can wait for everyone, whoever sends a DIGEST meanwhile", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)

    local mark = #net.wire
    a:play({ xp = 500 })
    b:relink()
    net:run(10)
    assert.same({}, sentSince(net, ns, mark, "Ann", "DATA"))
    for _, digest in ipairs(sentSince(net, ns, mark)) do assert.is_nil(digest.to, digest.sender) end

    net:run(60)
    local data = sentSince(net, ns, mark, "Ann", "DATA")
    assert.equal(1, #data)
    assert.is_nil(data[1].to)
    assert.equal(500, b:rowFor(a).xp)
    assert.equal(500, c:rowFor(a).xp)
  end)

  it("sends an own change that could wait to everyone, once a friend lacks what went out before it", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)

    net.drop = function(_, from, to) return from == "Ann" and to == "Bob" end
    a:play({ level = 11 })
    net:run(2)
    net.drop = nil
    local mark = #net.wire
    a:play({ xp = 500 })
    b:relink()
    net:run(6)
    local data = sentSince(net, ns, mark, "Ann", "DATA")
    assert.equal(1, #data)
    assert.is_nil(data[1].to)
    assert.equal(500, b:rowFor(a).xp)
    assert.equal(500, c:rowFor(a).xp)

    net:run(70)
    assert.equal(1, #sentSince(net, ns, mark, "Ann", "DATA"))
    for _, message in ipairs(sentSince(net, ns, mark, nil, "DATA")) do
      assert.is_true(message.to ~= "Ann", message.sender)
    end
  end)

  it("sends an own change that could wait to everyone when a reply owed to one friend would carry it", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)

    local mark = #net.wire
    a.core:received(ns.Codec.encode({
      type = "DIGEST", from = b.memberId, turns = true, partial = true, versions = { [a.memberId] = 1 },
    }), "Bob")
    a:play({ xp = 500 })
    net:run(75)
    for _, message in ipairs(sentSince(net, ns, mark, nil, "DATA")) do
      assert.is_true(message.to ~= "Ann", message.sender)
    end
    for _, message in ipairs(sentSince(net, ns, mark, "Ann", "DATA")) do assert.is_nil(message.to) end
    assert.equal(500, b:rowFor(a).xp)
    assert.equal(500, c:rowFor(a).xp)
  end)

  it("still sends own DATA and the DIGESTs on link up, after own DATA and every minute to everyone", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" })
    local a = clients[1]
    net:run(60)

    local mark = #net.wire
    a:relink()
    a:play({ level = 11 })
    net:run(3 * 60)
    local data, digests = sentSince(net, ns, mark, "Ann", "DATA"), sentSince(net, ns, mark, "Ann", "DIGEST")
    assert.is_true(#data >= 1)
    assert.is_true(#digests >= 4, "DIGESTs: " .. #digests)
    for _, message in ipairs(data) do assert.is_nil(message.to) end
    for _, message in ipairs(digests) do assert.is_nil(message.to) end
  end)

  it("owes nothing to a friend who logged out before the reply was due", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" }, { Ann = { random = fixed(0.99) } })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)
    c:logout()
    net:run(1)
    b:play({ level = 11 })
    net:run(2)

    local mark = #net.wire
    c:login()
    net:step()
    a.core:received(ns.Codec.encode({
      type = "DIGEST", from = b.memberId, turns = true, versions = { [b.memberId] = net:now() + 100 },
    }), "Bob")
    c:logout()
    b:logout()
    net:run(10)
    for _, message in ipairs(sentSince(net, ns, mark, "Ann")) do assert.is_nil(message.to) end
  end)

  it("asks only the sender of a DIGEST for what it shows newer", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" })
    local a, b = clients[1], clients[2]
    net:run(60)

    local mark = #net.wire
    local version = net:now() + 100
    a.core:received(ns.Codec.encode({
      type = "DIGEST", from = b.memberId, turns = true, versions = { [b.memberId] = version },
    }), "Bob")
    net:run(5)
    local digests = sentSince(net, ns, mark, "Ann", "DIGEST")
    assert.equal(1, #digests)
    assert.equal("Bob", digests[1].to)
  end)

  it("replies to everyone when the link doesn't say who sent a DIGEST", function()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat" })
    local a, b = clients[1], clients[2]
    net:run(60)

    local mark = #net.wire
    a.core:received(ns.Codec.encode({
      type = "DIGEST", from = b.memberId, turns = true,
      versions = { [b.memberId] = net:now() + 100 },
    }))
    net:run(5)
    local digests = sentSince(net, ns, mark, "Ann", "DIGEST")
    assert.equal(1, #digests)
    assert.is_nil(digests[1].to)
    local data = sentSince(net, ns, mark, "Ann", "DATA")
    assert.equal(1, #data)
    assert.is_nil(data[1].to)
  end)

  it("drops messages during lockdown and catches up with a DIGEST after it", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    b:lockdown(true)
    a:play({ level = 11 })
    net:run(5)
    assert.equal(10, b:rowFor(a).level)

    local mark = #net.wire
    b:lockdown(false)
    local fromB = sentSince(net, ns, mark, "Bob")
    assert.equal(1, #fromB)
    assert.equal("DIGEST", fromB[1].type)
    net:run(6)
    assert.equal(11, b:rowFor(a).level)
  end)

  it("sends changes made during lockdown after one DIGEST once it clears", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a:lockdown(true)
    local mark = #net.wire
    a:play({ level = 11 })
    net:run(30)
    assert.same({}, sentSince(net, ns, mark, "Ann"))

    a:lockdown(false)
    net:run(1)
    assert.equal(11, b:rowFor(a).level)
    local fromA = sentSince(net, ns, mark, "Ann")
    assert.equal("DIGEST", fromA[1].type)
    assert.equal("DATA", fromA[2].type)
  end)

  it("recovers a lost send at the next up()", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    net.drop = function(_, from, to) return from == "Ann" and to == "Bob" end
    a:play({ level = 11 })
    net:run(2)
    net.drop = nil
    assert.equal(10, b:rowFor(a).level)

    a:relink()
    net:run(15)
    assert.equal(11, b:rowFor(a).level)
  end)

  it("keeps sync through a reload", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a:reload()
    net:run(5)
    assert.is_true(a:rowFor(b).online)
    a:play({ level = 11 })
    net:run(2)
    assert.equal(11, b:rowFor(a).level)
  end)

  it("lets a crashed Member's next version win over what was lost", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a:reload()
    a:play({ level = 11 })
    net:run(2)
    a:crash()
    net:run(60)
    a:play({ level = 12 }):login()
    net:run(15)
    assert.equal(12, b:rowFor(a).level)

    a:play({ level = 13 })
    net:run(2)
    a:crash()
    net:run(60)
    a:login()
    net:run(15)
    assert.equal(13, b:rowFor(a).level)
  end)

  it("takes a paused Member out of the channel, so they show offline at once, and catches up on resume", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a.core:setPaused(true)
    assert.is_true(a.core:isPaused())
    assert.is_nil(a.core:channel())
    assert.is_table(a.core:crew())
    local mark = #net.wire
    a:play({ level = 11 })
    net:run(2)
    assert.is_false(b:rowFor(a).online)
    net:run(13 * 60)
    assert.same({}, sentSince(net, ns, mark, "Ann"))
    assert.is_false(b:rowFor(a).online)
    assert.equal(10, b:rowFor(a).level)
    b:play({ level = 14 })
    net:run(2)
    assert.equal(10, a:rowFor(b).level)

    a:reload()
    assert.is_true(a.core:isPaused())
    a.core:setPaused(false)
    assert.is_table(a.core:channel())
    net:run(5)
    assert.equal(11, b:rowFor(a).level)
    assert.is_true(b:rowFor(a).online)
    assert.equal(14, a:rowFor(b).level)
  end)

  it("lets a paused Member leave the Crew through the channel", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a.core:setPaused(true)
    net:run(2)
    assert.is_true(a.core:leaveCrew())
    net:run(2)
    assert.is_nil(a.core:crew())
    assert.is_nil(b:rowFor(a))
  end)

  it("fits ten Members with three Characters each in one DIGEST", function()
    local names = {}
    for i = 1, 10 do names[i] = "Member" .. i end
    local LAST_TEN_DIGIT_TIME = 9999999000
    local net, clients, ns = crew(names, nil, { clock = LAST_TEN_DIGIT_TIME })
    for _, client in ipairs(clients) do
      for n = 1, 2 do
        net:run(1)
        client:play({ guid = client.character.guid .. "-" .. n, name = client.name .. "alt" .. n })
      end
    end
    net:run(60)

    local first = clients[1]
    for i = 2, 10 do
      local row = first:rowFor(clients[i])
      assert.is_table(row)
      assert.equal(2, #row.alts)
    end

    local mark = #net.wire
    first:relink()
    local digest = sentSince(net, ns, mark, first.name)[1]
    assert.equal("DIGEST", digest.type)
    local entries = 0
    for _ in pairs(digest.versions) do entries = entries + 1 end
    assert.equal(10, entries)
    assert.is_true(digest.size <= ROOM, "DIGEST is " .. digest.size .. " bytes")
  end)

  it("shows one out of date notice for messages from a newer BFF", function()
    local _, clients, ns = crew({ "Ann", "Bob" })
    local a = clients[1]
    local newer = (ns.Codec.PROTOCOL + 1) .. "|whatever"
    a.core:received(newer)
    a.core:received(newer)
    assert.equal(1, a:count("notice", "outOfDate"))
  end)

  it("ignores garbage", function()
    local _, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    local rows = a.core:rows()
    a.core:received("1|junk")
    a.core:received("")
    assert.same(rows, a.core:rows())
  end)
end)

local function size(versions)
  local n = 0
  for _ in pairs(versions) do n = n + 1 end
  return n
end

local function bigCrew(count, options, netOptions)
  local names = {}
  for i = 1, count do names[i] = "Member" .. i end
  return crew(names, options, netOptions)
end

describe("Lost and failed sends", function()
  it("bring a lost ding to the friend who missed it within a minute", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)

    local lost = 0
    net.drop = function(_, from, to)
      if from == "Ann" and to == "Bob" then
        lost = lost + 1
        return true
      end
    end
    a:play({ level = 11 })
    net:run(2)
    net.drop = nil
    assert.equal(1, lost)
    assert.equal(11, c:rowFor(a).level)
    assert.equal(10, b:rowFor(a).level)

    net:run(60)
    assert.equal(11, b:rowFor(a).level)
  end)

  it("follow own DATA with a DIGEST 20 to 30 seconds later", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    net:run(120)

    local mark = #net.wire
    a:play({ level = 11 })
    net:run(31)
    local digests = net:sent(mark, "Ann", "DIGEST")
    assert.equal(1, #digests)
    local data = net:sent(mark, "Ann", "DATA")
    assert.equal(1, #data)
  end)

  it("send a DIGEST about every minute while the link is up", function()
    local net = crew({ "Ann", "Bob" })
    net:run(120)
    local mark = #net.wire
    net:run(10 * 60)
    local digests = net:sent(mark, "Ann", "DIGEST")
    assert.is_true(#digests >= 9 and #digests <= 12, "DIGESTs: " .. #digests)
    for _, digest in ipairs(digests) do assert.is_nil(digest.to) end
  end)

  it("keep a failed send to one friend from stalling the others", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)

    c:logout()
    net:run(1)
    a:play({ level = 11 })
    net:run(2)
    c:login()
    local failed = 0
    net.fail = function(_, from, to)
      if from == "Ann" and to == "Bob" and failed == 0 then
        failed = 1
        return true
      end
    end
    a:play({ deaths = 1 })
    net:run(2)
    net.fail = nil
    assert.equal(1, failed)
    assert.equal(0, b:rowFor(a).deaths)

    local mark = #net.wire
    net:run(10)
    assert.equal(11, c:rowFor(a).level)
    assert.equal(1, c:rowFor(a).deaths)
    assert.equal(1, b:rowFor(a).deaths)
    local toBob = {}
    for _, digest in ipairs(net:sent(mark, "Ann", "DIGEST")) do
      if digest.to then toBob[#toBob + 1] = digest.to end
    end
    assert.same({ "Bob" }, toBob)
  end)

  it("send a friend whose sends keep failing at most one DIGEST of their own a minute", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local a, c = clients[1], clients[3]
    net:run(60)
    net.fail = function(_, from, to) return from == "Ann" and to == "Bob" end

    local mark = #net.wire
    net:run(10 * 60)
    local own = 0
    for _, digest in ipairs(net:sent(mark, "Ann", "DIGEST")) do
      if digest.to == "Bob" then own = own + 1 end
    end
    assert.is_true(own >= 1 and own <= 10, "DIGESTs to Bob: " .. own)
    a:play({ level = 11 })
    net:run(2)
    assert.equal(11, c:rowFor(a).level)
  end)

  it("send no DIGEST of their own to a friend who logged out", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" })
    local b = clients[2]
    net:run(60)
    net.fail = function(_, from, to) return from == "Ann" and to == "Bob" end
    clients[1]:play({ level = 11 })
    net:run(1)
    net.fail = nil
    b:logout()
    local mark = #net.wire
    net:run(10)
    for _, digest in ipairs(net:sent(mark, "Ann", "DIGEST")) do assert.is_nil(digest.to) end
  end)
end)

describe("In a Crew of more than ten Members", function()
  it("every record is listed in some DIGEST within two rounds", function()
    local net, clients = bigCrew(14)
    local first = clients[1]
    net:run(120)

    local mark = #net.wire
    net:run(2 * 66)
    local listed, rounds = {}, 0
    for _, digest in ipairs(net:sent(mark, first.name, "DIGEST")) do
      rounds = rounds + 1
      assert.equal(10, size(digest.versions))
      assert.is_true(digest.partial)
      assert.is_true(digest.size <= ROOM, "DIGEST is " .. digest.size .. " bytes")
      for id in pairs(digest.versions) do listed[id] = true end
    end
    assert.is_true(rounds >= 2, "rounds: " .. rounds)
    for _, client in ipairs(clients) do
      assert.is_true(listed[client.memberId], client.name .. " never listed")
    end
  end)

  it("records left off a full DIGEST don't make friends send DATA", function()
    local net, clients = bigCrew(14)
    net:run(6 * 60)

    local mark = #net.wire
    net:run(4 * 60)
    for _, data in ipairs(net:sent(mark, nil, "DATA")) do
      local sender
      for _, client in ipairs(clients) do
        if client.name == data.sender then sender = client end
      end
      assert.equal(1, #data.records)
      assert.equal(sender.memberId, data.records[1].id, data.sender .. " sent someone else's record")
    end
  end)

  it("a Member who logs in late still learns every record", function()
    local net, clients = bigCrew(14)
    local late = clients[14]
    late:logout()
    net:run(2)
    for i = 1, 13 do clients[i]:play({ level = 20 + i }) end
    net:run(2)
    late:login()
    net:run(5 * 60)
    for i = 1, 13 do assert.equal(20 + i, late:rowFor(clients[i]).level, clients[i].name) end
  end)
end)

local function noise(length)
  local letters, state, out = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789", 12345, {}
  for i = 1, length do
    state = (state * 1103515245 + 12345) % 2147483648
    local at = state % #letters + 1
    out[i] = letters:sub(at, at)
  end
  return table.concat(out)
end

describe("Lost and reordered chunks", function()
  local function pair()
    local net, clients, ns = crew({ "Ann", "Bob" })
    net:run(60)
    return net, clients[1], clients[2], ns
  end

  local function dataChunks(net, ns, mark)
    local counts = {}
    for i, message in ipairs(net:sent(mark, "Ann", "DATA")) do counts[i] = ns.Framing.count(message.size) end
    return counts
  end

  it("deliver a message whose chunks arrive in another order", function()
    local net, a, b, ns = pair()
    local mark = #net.wire
    net.chunked = function(chunks)
      local reversed = {}
      for i = #chunks, 1, -1 do reversed[#reversed + 1] = chunks[i] end
      return reversed
    end
    a:play({ level = 11, zone = noise(600) })
    net:run(2)
    assert.is_true(dataChunks(net, ns, mark)[1] > 1)
    assert.equal(11, b:rowFor(a).level)
  end)

  it("lose the whole message when one chunk is lost, and the friend who missed it asks again", function()
    local net, a, b, ns = pair()
    local mark = #net.wire
    local lost = 0
    net.chunked = function(chunks, from, to)
      if from ~= "Ann" or to ~= "Bob" or #chunks == 1 then return chunks end
      lost = lost + 1
      return { chunks[1] }
    end
    a:play({ level = 11, zone = noise(600) })
    net:run(2)
    net.chunked = nil
    assert.equal(1, lost)
    assert.is_true(dataChunks(net, ns, mark)[1] > 1)
    assert.equal(10, b:rowFor(a).level)

    net:run(40)
    local asked = 0
    for _, digest in ipairs(net:sent(mark, "Bob", "DIGEST")) do
      if digest.to == "Ann" then asked = asked + 1 end
    end
    assert.equal(1, asked)
    assert.equal(11, b:rowFor(a).level)
  end)
end)

describe("A DATA still on its way", function()
  local THROTTLE = { burst = 4000, rate = 800, overhead = 40 }

  local function slowCrew()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat", "Dan" }, nil, { throttle = THROTTLE })
    net:run(120)
    return net, clients, ns
  end

  local function annData(net, ann, mark)
    local data = {}
    for _, message in ipairs(net:sent(mark, ann.name, "DATA")) do
      for _, record in ipairs(message.records) do
        if record.id == ann.memberId then data[#data + 1] = message end
      end
    end
    return data
  end

  local function untilDing(net, ann, friend)
    local seconds = 0
    while friend:rowFor(ann).level < 11 and seconds < 30 do
      net:step()
      seconds = seconds + 1
    end
    return seconds
  end

  it("takes seconds to reach the friend at the back of the queue", function()
    local net, clients, ns = slowCrew()
    local a, d = clients[1], clients[4]
    local mark = #net.wire
    a:play({ level = 11, zone = noise(4000) })
    local seconds = untilDing(net, a, d)
    local data = annData(net, a, mark)
    assert.equal(1, #data)
    assert.is_true(ns.Framing.count(data[1].size) >= 12, "chunks: " .. ns.Framing.count(data[1].size))
    assert.is_true(seconds >= 4, "seconds: " .. seconds)
    assert.equal(11, d:rowFor(a).level)
  end)

  it("isn't sent again to a friend whose DIGEST crossed it", function()
    local net, clients = slowCrew()
    local a, b, c, d = clients[1], clients[2], clients[3], clients[4]
    local mark = #net.wire
    a:play({ level = 11, zone = noise(4000) })
    net:run(3)
    assert.equal(10, d:rowFor(a).level)
    d:relink()
    net:run(10)

    assert.equal(1, #annData(net, a, mark))
    assert.equal(11, b:rowFor(a).level)
    assert.equal(11, c:rowFor(a).level)
    assert.equal(11, d:rowFor(a).level)
  end)

  it("is sent again to a friend still behind once it has all gone and a moment more", function()
    local net, clients, ns = slowCrew()
    local a, d = clients[1], clients[4]
    local mark = #net.wire
    a:play({ level = 11, zone = noise(4000) })
    net:step()
    local first
    for i = mark + 1, #net.wire do
      local item = net.wire[i]
      if item.from == "Ann" and ns.Codec.decode(item.message).type == "DATA" then first = item.message end
    end
    local unsent = ns.Framing.count(#first)
    net.drop = function(message, from, to)
      if to ~= "Dan" or ns.Codec.decode(message).type ~= "DATA" then return false end
      if from ~= "Ann" then return true end
      unsent = unsent - 1
      return unsent >= 0
    end
    net:run(45)
    assert.is_true(unsent < 0, "Ann's first DATA to Dan never went")
    local fromAnn = {}
    for _, message in ipairs(annData(net, a, mark)) do
      if message.sender == "Ann" then fromAnn[#fromAnn + 1] = message.to or "everyone" end
    end
    assert.same({ "everyone", "Dan" }, fromAnn)
    assert.equal(11, d:rowFor(a).level)
  end)

  it("counts as gone 30 seconds after it was handed over when the link never says it went", function()
    local net, clients = slowCrew()
    local a, d = clients[1], clients[4]
    a:stall()
    local mark = #net.wire
    a:play({ level = 11, zone = noise(4000) })
    net:run(10)
    d:relink()
    net:run(10)
    assert.equal(1, #annData(net, a, mark))

    net:run(15)
    d:relink()
    net:run(5)
    local data = annData(net, a, mark)
    assert.equal(2, #data)
    assert.equal("Dan", data[2].to)
  end)
end)

describe("What each message is, for the link", function()
  it("is own DATA, a DIGEST or DOING to everyone, and nothing the link may replace for a reply or an ask", function()
    local ns = load()
    local net = ns.FakeNet.new()
    local kinds = {}
    local broadcast = net.broadcast
    function net.broadcast(self, from, message, to, progress, kind)
      if from.name == "Ann" then
        local line = ns.Codec.decode(message).type .. (to and " to " .. to or "") .. " · " .. tostring(kind)
        kinds[line] = true
      end
      return broadcast(self, from, message, to, progress, kind)
    end
    local a = net:add("Ann"):login()
    local b = net:add("Bob"):login()
    local code = a:join()
    a:play({ level = 11 })
    net:run(5)
    b:join(code)
    net:run(20)
    a.core:doing({ combat = true })
    net:run(5)
    a.core:leaveCrew()
    net:run(5)

    assert.is_true(kinds["DATA · own"])
    assert.is_true(kinds["DIGEST · DIGEST"])
    assert.is_true(kinds["DOING · DOING"])
    assert.is_true(kinds["DATA to Bob · nil"])
    for line in pairs(kinds) do
      if line:find(" to ", 1, true) then assert.truthy(line:find(" · nil$"), line) end
    end
  end)
end)

describe("Inside an instance, where the game allows 10 messages at once and then 1 a second", function()
  local LIMITED = { burst = 4000, rate = 800, overhead = 40, messages = { burst = 10, rate = 1 } }

  local function busyCrew()
    local net, clients, ns = crew({ "Ann", "Bob", "Cat", "Dan", "Eve" }, nil, { throttle = LIMITED })
    net:run(120)
    return net, clients, ns
  end

  local function wentFromAnn(net, ns, mark)
    local went = {}
    for i = mark + 1, #net.went do
      local item = net.went[i]
      if item.from == "Ann" then
        local decoded = ns.Codec.decode(item.message)
        went[#went + 1] = { kind = decoded.type, to = item.to, time = item.time, versions = decoded.versions }
      end
    end
    return went
  end

  local function last(went, kind)
    local at
    for i, item in ipairs(went) do
      if item.kind == kind then at = i end
    end
    return at
  end

  local function dataStarted(net, ns, mark)
    for _ = 1, 10 do
      net:step()
      local went = wentFromAnn(net, ns, mark)
      if last(went, "DATA") and #went >= 10 then return end
    end
    error("Ann's DATA never started")
  end

  it("sends a DOING and a DIGEST handed over just after own DATA to 4 friends within seconds, ahead of the DATA", function()
    local net, clients, ns = busyCrew()
    local a = clients[1]
    local mark = #net.went
    a:play({ level = 11, zone = noise(1200) })
    dataStarted(net, ns, mark)
    local handedOver = net:now()
    a.core:doing({ combat = true })
    a.core.gossip:askAround()
    net:run(10)
    local went = wentFromAnn(net, ns, mark)
    local lastShort = math.max(last(went, "DOING"), last(went, "DIGEST"))
    net:run(30)
    went = wentFromAnn(net, ns, mark)

    for _, kind in ipairs({ "DOING", "DIGEST" }) do
      local friends = {}
      for i = 1, lastShort do
        local item = went[i]
        if item.kind == kind and item.time >= handedOver then friends[#friends + 1] = item.to end
      end
      table.sort(friends)
      assert.same({ "Bob", "Cat", "Dan", "Eve" }, friends)
    end
    local dataBetween = 0
    for i, item in ipairs(went) do
      if item.kind == "DATA" and item.time > handedOver and i < lastShort then dataBetween = dataBetween + 1 end
    end
    assert.is_true(dataBetween <= 1, ("%d DATA chunks went ahead of them"):format(dataBetween))
    assert.is_true(lastShort < last(went, "DATA"), "the DATA was done before them")
  end)

  it("doesn't hold a DIGEST behind own DATA still going, so it lists the versions of when it was handed over", function()
    local net, clients, ns = busyCrew()
    local a = clients[1]
    local mark = #net.went
    local wireMark = #net.wire
    a:play({ level = 11, zone = noise(1200) })
    dataStarted(net, ns, mark)
    a:play({ level = 12 })
    while #net:sent(wireMark, "Ann", "DIGEST") == 0 and net:now() < 1500 do net:step() end
    local digest = net:sent(wireMark, "Ann", "DIGEST")[1]
    local handedOver = net:now()
    net:run(60)

    local went = wentFromAnn(net, ns, mark)
    local digests = 0
    for _, item in ipairs(went) do
      if item.kind == "DIGEST" and item.time < handedOver + 30 then
        digests = digests + 1
        assert.is_true(item.time - handedOver <= 5, ("DIGEST to %s after %d s"):format(item.to, item.time - handedOver))
        assert.same(digest.versions, item.versions)
      end
    end
    assert.equal(4, digests)
    assert.is_true(went[last(went, "DATA")].time > handedOver + 5, "the DATA was done before the DIGEST")
  end)

  describe("a DIGEST handed over while own DATA goes out and friends' records come in", function()
    local function bigRecordsCrew()
      local net, clients = crew({ "Ann", "Bob", "Cat" }, nil, { throttle = LIMITED })
      net:run(120)
      local dataReceived = {}
      clients[1].core:setTrace(function(line)
        if line:find("^receive DATA") then dataReceived[#dataReceived + 1] = line end
      end)
      return net, clients, dataReceived
    end

    local function notMerged(dataReceived)
      local lines = {}
      for _, line in ipairs(dataReceived) do
        if line:find("not merged", 1, true) then lines[#lines + 1] = line end
      end
      return lines
    end

    local function levelsSeen(viewer, ...)
      local levels = {}
      for i, other in ipairs({ ... }) do levels[i] = viewer:rowFor(other).level end
      return levels
    end

    it("goes out before friends' records come in, so nobody sends them again", function()
      local net, clients, dataReceived = bigRecordsCrew()
      local a, b, c = clients[1], clients[2], clients[3]
      b:play({ level = 11, zone = noise(1200) })
      c:play({ level = 11, zone = noise(1200) })
      a:play({ level = 11, zone = noise(1200) })
      net:step()
      a.core.gossip:askAround()
      net:run(60)

      assert.same({}, notMerged(dataReceived))
      assert.same({ 11, 11 }, levelsSeen(a, b, c))
    end)

    it("is still answered when it really is behind", function()
      local net, clients, dataReceived = bigRecordsCrew()
      local a, b, c = clients[1], clients[2], clients[3]
      net.drop = function(_, _, to) return to == "Ann" end
      b:play({ level = 11, zone = noise(1200) })
      c:play({ level = 11, zone = noise(1200) })
      net:run(40)
      net.drop = nil
      assert.same({ 10, 10 }, levelsSeen(a, b, c))
      a:play({ level = 11, zone = noise(1200) })
      net:step()
      local mark = #dataReceived
      a.core.gossip:askAround()
      net:run(30)

      assert.same({ 11, 11 }, levelsSeen(a, b, c))
      assert.is_true(#dataReceived > mark, "nobody answered Ann's DIGEST")
    end)
  end)
end)

describe("Traffic", function()
  local function whispersPerMinute(count, grinding)
    local net, clients = bigCrew(count, nil, { throttle = { burst = 4000, rate = 800, overhead = 40 } })
    net:run(120)
    local mark = #net.went
    local grinder = clients[1]
    for second = 1, 10 * 60 do
      if grinding then
        if second % 5 == 0 then grinder:play({ xp = second }) end
        if second % 120 == 0 then grinder:play({ level = grinder.character.level + 1 }) end
        if second % 180 == 0 then grinder:play({ zone = "Zone" .. second }) end
      end
      net:step()
    end
    local busiest, total = 0, 0
    for _, client in ipairs(clients) do
      local whispers = 0
      for i = mark + 1, #net.went do
        if net.went[i].from == client.name then whispers = whispers + 1 end
      end
      assert.is_true(whispers > 0, client.name)
      busiest = math.max(busiest, whispers / 10)
      total = total + whispers / 10
    end
    return busiest, total
  end

  for _, count in ipairs({ 4, 6 }) do
    it(("stays well under the throttle in a Crew of %d"):format(count), function()
      for _, grinding in ipairs({ false, true }) do
        local busiest, total = whispersPerMinute(count, grinding)
        -- WoW: the server allows about one addon message a second per prefix.
        assert.is_true(busiest < 30, ("busiest Member: %.1f whispers a minute"):format(busiest))
        if os.getenv("BFF_TRAFFIC") then
          print(("Crew of %d, %s: busiest Member %.1f whispers/min, Crew %.1f"):format(
            count, grinding and "grinding" or "idle", busiest, total))
        end
      end
    end)
  end
end)

local LEGACY_GOSSIP = "tests/fixtures/legacy_gossip.lua"

local function checksum(path)
  local file = assert(io.open(path, "rb"))
  local text = file:read("*a")
  file:close()
  local hash = 0
  for i = 1, #text do hash = (hash * 31 + text:byte(i)) % 4294967296 end
  return hash
end

local function legacyGossip()
  local legacy = {}
  assert(loadfile(LEGACY_GOSSIP))("BFF", legacy)
  return legacy.Gossip
end

describe("A Crew with a Member on an older BFF", function()
  it("runs the older BFF's Gossip exactly as it shipped", function()
    assert.equal(3668508986, checksum(LEGACY_GOSSIP))
  end)

  it("syncs both ways, and a lost ding still arrives within a minute", function()
    local net, clients = crew({ "Ann", "Bob", "Cat" }, { Bob = { gossip = legacyGossip() } })
    local a, b, c = clients[1], clients[2], clients[3]
    net:run(60)

    a:play({ level = 11 })
    b:play({ level = 12 })
    net:run(3)
    assert.equal(11, b:rowFor(a).level)
    assert.equal(12, a:rowFor(b).level)
    assert.equal(12, c:rowFor(b).level)

    net.drop = function(_, from, to)
      return (from == "Bob" and to == "Ann") or (from == "Ann" and to == "Bob")
    end
    a:play({ level = 13 })
    b:play({ level = 14 })
    net:run(2)
    net.drop = nil
    assert.equal(11, b:rowFor(a).level)
    assert.equal(12, a:rowFor(b).level)
    net:run(60)
    assert.equal(13, b:rowFor(a).level)
    assert.equal(14, a:rowFor(b).level)
  end)

  it("syncs in a Crew of more than ten Members", function()
    local old = legacyGossip()
    local net, clients = bigCrew(13, { Member13 = { gossip = old }, Member12 = { gossip = old } })
    local late = clients[13]
    late:logout()
    net:run(2)
    for i = 1, 12 do clients[i]:play({ level = 20 + i }) end
    net:run(2)
    late:login()
    late:play({ level = 40 })
    net:run(5 * 60)
    for i = 1, 12 do
      assert.equal(20 + i, late:rowFor(clients[i]).level, clients[i].name)
      assert.equal(40, clients[i]:rowFor(late).level, clients[i].name)
    end
  end)

  it("keeps traffic under the throttle in a Crew of more than ten", function()
    local old = legacyGossip()
    local net, clients, ns = bigCrew(14, { Member13 = { gossip = old }, Member14 = { gossip = old } })
    net:run(140)
    local mark = #net.wire
    net:run(10 * 60)
    for _, client in ipairs(clients) do
      local whispers = 0
      for _, message in ipairs(net:sent(mark, client.name)) do
        whispers = whispers + ns.Framing.count(message.size) * (message.to and 1 or 13)
      end
      assert.is_true(whispers / 10 < 30, ("%s: %.1f whispers a minute"):format(client.name, whispers / 10))
    end
  end)
end)

describe("A message from a Character not known to be in the channel", function()
  local function lastFrom(net, name)
    for i = #net.wire, 1, -1 do
      if net.wire[i].from == name then return net.wire[i].message end
    end
  end

  it("is from a known Member when another Member's record is held", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    assert.is_true(a.core:fromKnownMember(lastFrom(net, "Bob")))
  end)

  it("is from a known Member when they left the Crew: one who whispers you is rejoining", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local message = lastFrom(net, "Bob")
    b.core:leaveCrew()
    net:run(5)
    assert.is_nil(a:rowFor(b))
    assert.is_true(a.core:fromKnownMember(message))
  end)

  it("isn't when it is your own, from a Member you removed, unknown or not a message", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    assert.is_false(a.core:fromKnownMember(lastFrom(net, "Ann")))
    assert.is_false(a.core:fromKnownMember(ns.Codec.encode({ type = "DIGEST", from = "unknown1", versions = {} })))
    assert.is_false(a.core:fromKnownMember("2|not a message"))
    assert.is_false(a.core:fromKnownMember(nil))
    local message = lastFrom(net, "Bob")
    assert.is_true(a.core:removeMember(b.memberId))
    assert.is_false(a.core:fromKnownMember(message))
  end)

  it("isn't enough when it is compact, whoever's name it comes under: it carries no Member id", function()
    local _, clients = crew({ "Ann", "Bob" })
    assert.is_false(clients[1].core:fromKnownMember("Gabcde"))
  end)

  it("is answered with your own version alone when it is compact and under a known Member's name", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:play({ lastName = "Smith" })
    net:run(5 * 60)
    local mark = #net.wire
    local function asked()
      local list = {}
      for _, message in ipairs(net:sent(mark, "Ann")) do
        if message.direct then list[#list + 1] = message end
      end
      return list
    end
    for _, name in ipairs({ "Bob Jones", "Dan Smith", "Ann" }) do a.core:heldFrom(name, "Gabcde") end
    a.core:heldFrom("Bob Smith", "2|full")
    assert.same({}, asked())
    a.core:heldFrom("Bob Smith", "Gabcde")
    a.core:heldFrom("Bob Smith", "Dabcde")
    assert.equal(1, #asked())
    assert.equal("Bob Smith", asked()[1].to)
    assert.is_true(asked()[1].partial)
    local ids = {}
    for id in pairs(asked()[1].versions) do ids[#ids + 1] = id end
    assert.same({ a.memberId }, ids)

    net:run(60)
    mark = #net.wire
    assert.is_true(a.core:removeMember(b.memberId))
    a.core:heldFrom("Bob Smith", "Gabcde")
    assert.same({}, asked())
  end)
end)
