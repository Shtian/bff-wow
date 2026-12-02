local load = require("tests.load")

local Outbox = load().Outbox

local function newOutbox()
  local world = { time = 100 }
  world.outbox = Outbox.new(function() return world.time end)
  return world, world.outbox
end

local function peers(...)
  local list = {}
  for i, name in ipairs({ ... }) do list[i] = { key = name:lower(), name = name } end
  return list
end

local function message(label, chunks, kind)
  local list = {}
  for i = 1, chunks do list[i] = label .. i end
  return { chunks = list, kind = kind }
end

local function drain(outbox, limit)
  local sent = {}
  for _ = 1, limit or 100 do
    local flight = outbox:take()
    if not flight then break end
    sent[#sent + 1] = flight.chunk .. ">" .. flight.name
    outbox:sent(flight, false)
  end
  return sent
end

describe("The outbox", function()
  it("hands over one chunk at a time, the next once the one before has gone", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 3))
    local first = outbox:take()
    assert.equal("d1", first.chunk)
    assert.is_nil(outbox:take())
    outbox:sent(first, false)
    assert.equal("d2", outbox:take().chunk)
  end)

  it("sends short messages before any chunk of a longer one, oldest first", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 3))
    outbox:add(peers("Bob"), message("x", 1))
    outbox:add(peers("Cat"), message("y", 1))
    assert.same({ "x1>Bob", "y1>Cat", "d1>Bob", "d2>Bob", "d3>Bob" }, drain(outbox))
  end)

  it("lets a short message go between the chunks of a long one already going", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 3))
    local flight = outbox:take()
    outbox:add(peers("Cat"), message("x", 1))
    outbox:sent(flight, false)
    assert.same({ "x1>Cat", "d2>Bob", "d3>Bob" }, drain(outbox))
  end)

  it("finishes a long message to one friend before the next", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob", "Cat"), message("d", 2))
    assert.same({ "d1>Bob", "d2>Bob", "d1>Cat", "d2>Cat" }, drain(outbox))
  end)

  it("finishes a long message started to a friend before an older one waiting for another", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob", "Cat"), message("d", 2))
    local flight = outbox:take()
    outbox:add(peers("Bob"), message("r", 2))
    outbox:sent(flight, false)
    assert.same({ "d2>Bob", "d1>Cat", "d2>Cat", "r1>Bob", "r2>Bob" }, drain(outbox))
  end)

  it("starts each long message to everyone with a different friend", function()
    local _, outbox = newOutbox()
    local starts = {}
    for i = 1, 4 do
      outbox:add(peers("Cat", "Bob", "Dan"), message("d" .. i .. "-", 2))
      starts[i] = drain(outbox, 1)[1]:match(">(.+)$")
      drain(outbox)
    end
    assert.same({ "Bob", "Cat", "Dan", "Bob" }, starts)
  end)

  it("puts a newer message of the same kind to a friend in the waiting one's place", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("old", 1, "DIGEST"))
    outbox:add(peers("Bob"), message("doing", 1, "DOING"))
    local replaced = outbox:add(peers("Bob"), message("new", 1, "DIGEST"))
    assert.equal(1, #replaced)
    assert.equal("Bob", replaced[1].name)
    assert.equal("old1", replaced[1].message.chunks[1])
    assert.same({ "new1>Bob", "doing1>Bob" }, drain(outbox))
  end)

  it("replaces a waiting own DATA only for the friends it hasn't started to", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob", "Cat"), message("old", 2, "own"))
    local flight = outbox:take()
    assert.equal("Bob", flight.name)
    local replaced = outbox:add(peers("Bob", "Cat"), message("new", 2, "own"))
    assert.equal(1, #replaced)
    assert.equal("Cat", replaced[1].name)
    outbox:sent(flight, false)
    assert.same({ "old2>Bob", "new1>Cat", "new2>Cat", "new1>Bob", "new2>Bob" }, drain(outbox))
  end)

  it("never replaces a message without a kind, such as a reply", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("a", 2))
    local replaced = outbox:add(peers("Bob"), message("b", 2))
    assert.same({}, replaced)
    assert.same({ "a1>Bob", "a2>Bob", "b1>Bob", "b2>Bob" }, drain(outbox))
  end)

  it("never replaces a message of the same kind to another friend", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("a", 1, "DIGEST"))
    assert.same({}, outbox:add(peers("Cat"), message("b", 1, "DIGEST")))
    assert.same({ "a1>Bob", "b1>Cat" }, drain(outbox))
  end)

  it("says a friend has a message once its last chunk has gone, never when one failed", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 2))
    local first = outbox:take()
    assert.same({ whole = false, dropped = 0, queued = true, late = false }, outbox:sent(first, false))
    assert.same({ whole = true, dropped = 0, queued = false, late = false }, outbox:sent(outbox:take(), false))

    outbox:add(peers("Bob"), message("x", 1))
    assert.same({ whole = false, dropped = 0, queued = false, late = false }, outbox:sent(outbox:take(), true))
  end)

  it("drops the rest of a message when a chunk of it fails", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 3))
    outbox:add(peers("Bob"), message("e", 2))
    assert.same({ whole = false, dropped = 2, queued = true, late = false }, outbox:sent(outbox:take(), true))
    assert.same({ "e1>Bob", "e2>Bob" }, drain(outbox))
  end)

  it("drops a friend's unsent chunks when they leave, but not the one already handed over", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob", "Cat"), message("d", 3))
    outbox:add(peers("Bob"), message("x", 1))
    local flight = outbox:take()
    local name, count = outbox:drop("bob")
    assert.equal("Bob", name)
    assert.equal(3, count)
    assert.is_false(outbox:has("bob"))
    assert.same({ whole = true, dropped = 0, queued = false, late = false }, outbox:sent(flight, false))
    assert.same({ "d1>Cat", "d2>Cat", "d3>Cat" }, drain(outbox))
  end)

  it("drops everyone's unsent chunks when the link goes down", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob", "Cat"), message("d", 3))
    local flight = outbox:take()
    assert.same({ { name = "Bob", count = 2 }, { name = "Cat", count = 3 } }, outbox:dropAll())
    outbox:sent(flight, false)
    assert.is_nil(outbox:take())
  end)

  it("moves on after 30 s with no callback, and ignores that callback if it comes later", function()
    local world, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 2))
    local flight = outbox:take()
    world.time = world.time + 29
    assert.is_nil(outbox:overdue())
    world.time = world.time + 1
    assert.equal(flight, outbox:overdue())
    outbox:sent(flight, false)
    local next = outbox:take()
    assert.equal("d2", next.chunk)
    assert.same({ whole = false, dropped = 0, queued = false, late = true }, outbox:sent(flight, false))
    assert.is_nil(outbox:take())
  end)

  it("drops the rest of a message when a callback that comes late says its chunk failed", function()
    local world, outbox = newOutbox()
    outbox:add(peers("Bob"), message("d", 3))
    local flight = outbox:take()
    world.time = world.time + 30
    outbox:sent(outbox:overdue(), false)
    local second = outbox:take()
    assert.same({ whole = false, dropped = 1, queued = false, late = true }, outbox:sent(flight, true))
    outbox:sent(second, false)
    assert.is_nil(outbox:take())
  end)

  it("doesn't move the next start on for a long message to one friend", function()
    local _, outbox = newOutbox()
    outbox:add(peers("Bob", "Cat", "Dan"), message("a", 2))
    drain(outbox)
    outbox:add(peers("Dan"), message("r", 2))
    drain(outbox)
    outbox:add(peers("Bob", "Cat", "Dan"), message("b", 2))
    assert.equal("Cat", outbox:take().name)
  end)
end)
