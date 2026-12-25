local load = require("tests.load")

local function crew(mixed)
  local ns = load()
  local net = ns.FakeNet.new({ clock = 1797500000, throttle = { burst = 4000, rate = 800, overhead = 40 } })
  local a = net:add("Ann"):login()
  local b = net:add("Bob"):login()
  local c = net:add("Cat", { fullOnly = mixed }):login()
  local code = a:join()
  b:join(code)
  c:join(code)
  net:run(150)
  return net, a, b, c
end

local function packets(net, mark, to, prefix)
  local found = {}
  for i = mark + 1, #net.went do
    local item = net.went[i]
    if item.from == "Ann" and item.to == to and item.chunk:sub(1, #prefix) == prefix then
      assert.is_nil(item.chunk:find("%z"))
      assert.is_true(#item.chunk <= 255)
      found[#found + 1] = item.chunk
    end
  end
  return found
end

describe("Compact whispers", function()
  it("negotiates per peer and keeps protocol 2 working in both directions", function()
    local net, a, b, c = crew(true)
    local mark = #net.went
    a:play({ level = 11, money = 1050 })
    c:play({ level = 12 })
    net:run(3)
    assert.equal(1, #packets(net, mark, "Bob", "D"))
    assert.is_true(#packets(net, mark, "Cat", "2|") > 0)
    assert.equal(0, #packets(net, mark, "Cat", "D"))
    assert.equal(11, b:rowFor(a).level)
    assert.equal(1050, c:rowFor(a).money)
    assert.equal(12, a:rowFor(c).level)
    assert.equal(12, b:rowFor(c).level)
  end)

  it("refuses a delta against the wrong record and recovers the newest version from a full reply", function()
    local net, a, b, c = crew()
    local mark = #net.went
    net.drop = function(_, from, to) return from == "Ann" and to == "Bob" end
    a:play({ level = 11, money = 200 })
    net:run(3)
    net.drop = nil
    a:play({ level = 12 })
    net:run(3)
    assert.equal(2, #packets(net, mark, "Bob", "D"))
    assert.equal(10, b:rowFor(a).level)
    assert.equal(12, c:rowFor(a).level)
    net:run(20)
    assert.equal(12, b:rowFor(a).level)
    assert.equal(200, b:rowFor(a).money)
    assert.is_true(#packets(net, mark, "Bob", "2|") > 0)
  end)

  it("rejects truncated or repeated updates without changing the record", function()
    local net, a, b = crew()
    local mark = #net.went
    a:play({ level = 11 })
    net:run(3)
    local text = assert(packets(net, mark, "Bob", "D")[1])
    local wireMark = #net.wire
    for i = 1, #text do b.core:received(text:sub(1, i), "Ann") end
    assert.equal(11, b:rowFor(a).level)
    net:run(10)
    local asks = 0
    for _, item in ipairs(net:sent(wireMark, "Bob", "DIGEST")) do
      if item.to == "Ann" then asks = asks + 1 end
    end
    assert.equal(1, asks)
  end)

  it("keeps four decimal places and activity changes on the compact path", function()
    local net, a, b = crew()
    local mark = #net.went
    a:move({ mapId = 1429, x = 0.0001, y = 0.9876 })
    a.core:doing({ vendor = true })
    net:run(4)
    assert.equal(1, #packets(net, mark, "Bob", "W"))
    assert.equal(1, #packets(net, mark, "Bob", "A"))
    local pin = assert(b.core:mapPins()[1])
    assert.same({ a.memberId, 1429, 0.0001, 0.9876 }, { pin.memberId, pin.mapId, pin.x, pin.y })
    local pose
    for _, actor in ipairs(b.core:pocketCamp().actors) do
      if actor.memberId == a.memberId then pose = actor.pose end
    end
    assert.equal("vendor", pose)
  end)
end)

describe("Switching addon versions", function()
  it("resumes once a split Crew is back together", function()
    local ns = load()
    local net = ns.FakeNet.new({
      channels = true, clock = 1797500000, throttle = { burst = 4000, rate = 800, overhead = 40 },
    })
    local function add(name)
      return net:add(name, { version = "3.0.0", character = {
        guid = "Player-0-" .. name, name = name, lastName = "Smith", classFilename = "WARRIOR",
        level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
      } }):login()
    end
    local a, b = add("Ann"), add("Bob")
    b:join(a:join())
    net:run(150)
    b.core:channelBroken()
    net:run(5)
    assert.is_false(a:rowFor(b).online)

    net:run(11 * 60)
    assert.equal(1, a.core:crew().generation)
    assert.is_true(a:rowFor(b).online)
    net:run(150)
    local mark = #net.went
    a:play({ level = 11 })
    net:run(3)
    assert.equal(1, #packets(net, mark, "Bob", "D"))
    assert.equal(0, #packets(net, mark, "Bob", "2|"))
    assert.equal(11, b:rowFor(a).level)
  end)

  it("renegotiates after a downgrade and upgrade with the same saved Crew", function()
    local net, a, b = crew()
    local id, channel = b.memberId, b.core:channel().channel
    for i, fullOnly in ipairs({ true, false, true, false }) do
      b:logout(true)
      b.fullOnly = fullOnly
      b.version = fullOnly and "v2.35.4" or "v3.0.0-beta-abcdef0"
      b:login()
      net:run(150)
      assert.equal(id, b.memberId)
      assert.equal(channel, b.core:channel().channel)
      local mark = #net.went
      a:play({ level = 10 + i })
      b:play({ level = 20 + i })
      net:run(10)
      assert.equal(10 + i, b:rowFor(a).level)
      assert.equal(20 + i, a:rowFor(b).level)
      assert.equal(0, b:count("notice", "outOfDate"))
      assert.equal(fullOnly and 0 or 1, #packets(net, mark, "Bob", "D"))
    end
  end)
end)
