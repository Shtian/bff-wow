local wow = require("tests.wow_stubs")

local function standalone(game)
  for _, path in ipairs({ "LibStub/LibStub", "LibSerialize/LibSerialize", "LibDeflate/LibDeflate" }) do
    assert(loadfile("Libs/" .. path .. ".lua"))()
  end
  local lib = {}
  for _, file in ipairs({ "Framing", "Outbox", "Payload", "Whispers" }) do
    setfenv(assert(loadfile("Comm/" .. file .. ".lua")), game.env)("Inventory", lib)
  end
  return lib
end

local function inventory()
  local items = {}
  for id = 1, 240 do items[id] = { id = 37 * id, count = id % 13 } end
  return { items = items, gold = 1200 }
end

describe("Standalone addon communication", function()
  it("sends a full inventory then a compact change with no Crew or Core loaded", function()
    local game = wow()
    local lib = standalone(game)
    local payload, received = lib.Payload, {}
    local wire = lib.Whispers.new("Inventory", {
      key = string.lower,
      name = tostring,
      received = function(text, sender)
        if text:sub(1, 1) == "I" then
          received[sender] = assert(payload.restore(payload.serialize(received[sender]), payload.body(text)))
        else
          assert.equal("F", text:sub(1, 1))
          received[sender] = assert(payload.decode(text:sub(2)))
        end
      end,
    })
    wire:listen()
    local function deliver(index)
      local w = game.whispers[index]
      assert.equal("Inventory", w.prefix)
      assert.equal("WHISPER", w.distribution)
      assert.is_true(#w.text <= 255)
      game.fire("CHAT_MSG_ADDON", w.prefix, w.text, w.distribution, "Alice")
    end
    local bag = inventory()
    local base = payload.serialize(bag)
    wire:send({ "Bob" }, function() return "F" .. payload.encode(bag) end)
    game.answerAll()
    local n = #game.whispers
    assert.is_true(n > 1)
    for i = n, 1, -1 do deliver(i) end
    assert.same(bag, received.Alice)
    bag.gold = bag.gold + 50
    local delta = payload.delta(base, payload.serialize(bag))
    local packet = assert(payload.packet("I", delta))
    wire:send({ "Bob" }, function() error("unexpected full send") end, { text = packet, peers = { Bob = true } })
    game.answerAll()
    assert.equal(n + 1, #game.whispers)
    deliver(n + 1)
    assert.same(bag, received.Alice)
    local value, reason = payload.restore(payload.serialize(bag), delta)
    assert.is_nil(value)
    assert.equal("mismatch", reason)
  end)

  it("counts escaped bytes and the tag when deciding whether to fall back", function()
    local payload = standalone(wow()).Payload
    assert.equal(255, #payload.packet("I", ("X"):rep(254)))
    assert.is_nil(payload.packet("I", ("X"):rep(255)))
    assert.is_nil(payload.packet("I", ("\000"):rep(254)))
  end)

  it("isolates prefixes and drains synchronous callbacks without recursion", function()
    local game = wow()
    local lib = standalone(game)
    game.instant = true
    local seen = {}
    for _, prefix in ipairs({ "Inventory", "Recipes" }) do
      local wire = lib.Whispers.new(prefix, {
        key = string.lower, name = tostring,
        received = function(text) seen[prefix] = text end,
      })
      wire:listen()
      if prefix == "Recipes" then
        wire:send({ "Bob" }, function() return ("x"):rep(1000 * lib.Framing.ROOM) end)
      end
    end
    assert.equal(1000, #game.whispers)
    game.fire("CHAT_MSG_ADDON", "Recipes", "Iabc", "WHISPER", "Ann")
    assert.same({ Recipes = "Iabc" }, seen)
  end)
end)
