local wow = require("tests.wow_stubs")

local CHANNEL = "BFFABCDEFG"

local function fakeCore()
  local core = { calls = {} }
  for _, method in ipairs({ "up", "down", "gone", "sendFailed", "received", "joinFailed", "channelBroken", "heldFrom" }) do
    core[method] = function(_, ...)
      core.calls[#core.calls + 1] = { method, ... }
    end
  end
  core.known, core.asked = {}, {}
  function core.fromKnownMember(_, message)
    core.asked[#core.asked + 1] = message
    return core.known[message] == true
  end
  function core.count(method, arg)
    local n = 0
    for _, call in ipairs(core.calls) do
      if call[1] == method and (arg == nil or call[2] == arg) then n = n + 1 end
    end
    return n
  end
  return core
end

local function linked()
  local game = wow()
  local ns = game.load("Game/ChannelLink.lua", {})
  local link = ns.ChannelLink
  local core = fakeCore()
  link.start(core, function() end)
  link.setCrew({ channel = CHANNEL, password = "pw" })
  game.advance(11)
  game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob, Cat-Realm", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
  assert.equal(1, core.count("up"))
  return game, link, core, ns
end

local function targets(game, mark)
  game.answerAll()
  local names = {}
  for i = (mark or 0) + 1, #game.whispers do names[#names + 1] = game.whispers[i].target end
  table.sort(names)
  return names
end

local function body(whisper)
  return whisper.text:sub(#"2|" + 7)
end

local function chunksOf(ns, message)
  return ns.Framing.new({ now = function() return 0 end }):split(message)
end

describe("The channel link", function()
  it("never whispers to your own Character when it has a last name", function()
    local game = wow()
    game.player = { "Moorwyn", "Stormgaard" }
    local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
    local core = fakeCore()
    link.start(core, function() end)
    link.setCrew({ channel = CHANNEL, password = "pw" })
    game.advance(11)
    game.fire("CHAT_MSG_CHANNEL_LIST", "*Moorwyn Stormgaard, Gawd Zillah", nil, nil, "5. " .. CHANNEL,
      nil, nil, nil, nil, CHANNEL)
    link.send("2|short")
    assert.same({ "Gawd Zillah" }, targets(game))
  end)

  it("sends a compact whisper directly and frames the fallback only for peers who need it", function()
    local game, link, core = linked()
    local packet = { text = "Gabcde", peers = { Cat = true } }
    link.sendCompact(packet, function() return "2|full" end, nil, "DIGEST")
    assert.same({ "Bob", "Cat-Realm" }, targets(game))
    for _, whisper in ipairs(game.whispers) do
      if whisper.target == "Bob" then
        assert.equal("2|full", body(whisper))
      else
        assert.equal(packet.text, whisper.text)
        game.fire("CHAT_MSG_ADDON", "BFF", whisper.text, "WHISPER", whisper.target)
        assert.same({ "received", packet.text, "Cat" }, core.calls[#core.calls])
      end
    end
    packet.peers.Bob = true
    local mark = #game.whispers
    link.sendCompact(packet, function() error("unneeded full encoding") end, nil, "DIGEST")
    assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
  end)

  it("measures confirmed traffic against one full encoding for both formats without extra whispers", function()
    local game, link = linked()
    local encodes, recorded = 0, {}
    local function encode()
      encodes = encodes + 1
      return string.rep("x", 248)
    end
    link.setTraffic(function(name, chunk, fullSize)
      recorded[#recorded + 1] = { name, #chunk, fullSize }
    end)
    local packet = { text = "Gabc", peers = { Cat = true } }
    link.sendCompact(packet, encode)
    assert.same({}, recorded)
    game.answerAll()
    assert.equal(1, encodes)
    assert.equal(3, #game.whispers)
    assert.same({ { "Cat-Realm", 4, 248 }, { "Bob", 255 }, { "Bob", 9 } }, recorded)
    packet.peers.Bob = true
    link.sendCompact(packet, encode)
    game.answerAll()
    assert.equal(2, encodes)
    assert.equal(5, #recorded)
    assert.equal(248, recorded[5][3])
    link.setTraffic(nil)
    link.sendCompact(packet, encode)
    game.answerAll()
    assert.equal(2, encodes)
    assert.equal(5, #recorded)
  end)

  it("excludes old sessions, failed whispers and replacements from measured traffic", function()
    local game, link = linked()
    local recorded = {}
    link.setTraffic(function() error("old session") end)
    link.send("pending")
    link.setTraffic(function(_, chunk) recorded[#recorded + 1] = chunk end)
    game.answerAll()
    assert.same({}, recorded)
    link.send("first", "Bob")
    link.send("stale", "Cat", nil, "WHERE")
    link.send("fresh", "Cat", nil, "WHERE")
    game.failed(game.whispers[#game.whispers])
    game.answerAll()
    assert.equal(1, #recorded)
    assert.equal("fresh", recorded[1]:sub(9))
  end)

  it("waits for the real callback even if the outbox has timed out", function()
    local game, link, _, ns = linked()
    local count = 0
    link.setTraffic(function() count = count + 1 end)
    link.send("pending", "Bob")
    game.advance(ns.Outbox.NO_CALLBACK_AFTER + 2)
    assert.equal(0, count)
    game.sent(game.whispers[1])
    assert.equal(1, count)
  end)

  it("whispers a message to every peer, or to one", function()
    local game, link = linked()
    link.send("2|short")
    assert.same({ "Bob", "Cat-Realm" }, targets(game))

    local mark = #game.whispers
    link.send("2|short", "Cat")
    assert.same({ "Cat-Realm" }, targets(game, mark))

    mark = #game.whispers
    link.send("2|short", "Dan")
    assert.same({}, targets(game, mark))
  end)

  it("sends a one-chunk message at ALERT and a longer one at NORMAL", function()
    local game, link = linked()
    link.send("2|" .. ("x"):rep(200), "Bob")
    link.send("2|" .. ("x"):rep(400), "Bob")
    assert.equal("ALERT", game.whispers[1].priority)
    game.sent(game.whispers[1])
    assert.equal("NORMAL", game.whispers[2].priority)
  end)

  describe("sending", function()
    local long = "2|" .. ("x"):rep(600)

    local function order(game)
      local sent = {}
      for i, whisper in ipairs(game.whispers) do sent[i] = whisper.target .. (#whisper.text < 100 and " short" or " long") end
      return sent
    end

    it("hands ChatThrottleLib one chunk at a time for the whole link", function()
      local game, link = linked()
      link.send(long)
      link.send("2|digest")
      assert.equal(1, #game.whispers)
      game.sent(game.whispers[1])
      assert.equal(2, #game.whispers)
      game.answerAll()
      assert.equal(1, game.mostHeld)
      assert.equal(8, #game.whispers)
      for _, whisper in ipairs(game.whispers) do assert.is_true(#whisper.text <= 255) end
    end)

    it("sends short messages first, then a long message to one friend in full before the next", function()
      local game, link = linked()
      link.send(long)
      link.send("2|digest")
      game.answerAll()
      assert.same({ "Bob long", "Bob short", "Cat-Realm short", "Bob long", "Bob long",
        "Cat-Realm long", "Cat-Realm long", "Cat-Realm long" }, order(game))
    end)

    it("starts the next long message to everyone with another friend", function()
      local game, link = linked()
      link.send(long)
      game.answerAll()
      local mark = #game.whispers
      link.send(long)
      assert.equal("Cat-Realm", game.whispers[mark + 1].target)
    end)

    it("replaces a waiting message of the same kind to a friend, and says so in the trace", function()
      local game, link = linked()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      local gone = {}
      link.send(long, "Bob", nil, "own")
      link.send("2|old", "Bob", function(name, whole) if whole then gone[#gone + 1] = "old " .. name end end, "DOING")
      link.send("2|new", "Bob", function(name, whole) if whole then gone[#gone + 1] = "new " .. name end end, "DOING")
      game.answerAll()
      local texts = {}
      for i, whisper in ipairs(game.whispers) do texts[i] = body(whisper) end
      assert.equal("2|new", texts[2])
      assert.equal(4, #game.whispers)
      assert.same({ "new Bob" }, gone)
      assert.truthy(table.concat(lines, "\n"):find("  to Bob · replaced a waiting DOING", 1, true))
    end)

    it("counts a chunk as gone when ChatThrottleLib hasn't called back for 30 s, and moves on", function()
      local game, link = linked()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      local gone = 0
      link.send("2|x", "Bob", function(_, whole) if whole then gone = gone + 1 end end)
      game.advance(30)
      assert.equal(0, gone)
      game.sent(game.whispers[1])
      assert.equal(0, gone)
      game.whispers = {}
      link.send(long, "Bob")
      game.advance(29)
      assert.equal(1, #game.whispers)
      game.advance(1)
      assert.equal(2, #game.whispers)
      assert.truthy(table.concat(lines, "\n"):find("  chunk 1/3 to Bob · 255 B · no callback after 30 s, counted as gone",
        1, true))
      game.failed(game.whispers[1])
      game.advance(0)
      assert.equal(2, #game.whispers)
      assert.truthy(table.concat(lines, "\n"):find("  dropped 1 unsent chunks to Bob (a chunk failed)", 1, true))
    end)

    it("sends chunks another BFF puts back together", function()
      local game, link, _, ns = linked()
      link.send(long, "Bob")
      local receiver = ns.Framing.new({ now = function() return 0 end })
      local whole
      for i = 1, 3 do
        whole = receiver:receive("Me", game.whispers[i].text)
        game.sent(game.whispers[i])
      end
      assert.equal(long, whole)
    end)

    it("sends every chunk in order when ChatThrottleLib sends each at once", function()
      local game, link, _, ns = linked()
      game.instant = true
      link.send(long)
      link.send("2|digest")
      link.send(long, "Bob")
      assert.equal(11, #game.whispers)
      assert.equal(1, game.mostHeld)
      local receiver = ns.Framing.new({ now = function() return 0 end })
      local whole = {}
      for _, whisper in ipairs(game.whispers) do
        if whisper.target == "Bob" then whole[#whole + 1] = receiver:receive("Me", whisper.text) end
      end
      assert.same({ long, "2|digest", long }, whole)
      game.fire("CHAT_MSG_CHANNEL_LEAVE", "", "Bob", nil, "5. " .. CHANNEL, nil, nil, nil, 5, CHANNEL)
      game.advance(31)
      assert.is_false(game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM", "No player named 'Bob' is currently playing."))
    end)

    it("tells the sender when a message is handed over to each peer and when all of it has gone", function()
      local game, link = linked()
      local heard = {}
      local function progress(name, whole) heard[#heard + 1] = name .. (whole and " gone" or " handed over") end
      link.send(long, nil, progress)
      assert.same({ "Bob handed over", "Cat handed over" }, heard)

      game.sent(game.whispers[1])
      game.sent(game.whispers[2])
      assert.equal(2, #heard)
      game.sent(game.whispers[3])
      assert.equal("Bob gone", heard[3])
      game.sent(game.whispers[4])
      game.sent(game.whispers[5])
      assert.equal(3, #heard)
      game.sent(game.whispers[6])
      assert.equal("Cat gone", heard[4])

      heard = {}
      link.send("2|digest", "Bob", progress)
      game.sent(game.whispers[7])
      assert.same({ "Bob handed over", "Bob gone" }, heard)
    end)

    it("never says a message has gone when a chunk of it failed", function()
      local game, link = linked()
      local gone = 0
      local function progress(_, whole) if whole then gone = gone + 1 end end
      link.send(long, "Bob", progress)
      game.sent(game.whispers[1])
      game.failed(game.whispers[2])
      link.send("2|digest", "Bob", progress)
      game.failed(game.whispers[3])
      assert.equal(0, gone)
    end)

    it("lets a one-chunk message go between the chunks of a long one", function()
      local game, link = linked()
      link.send(long, "Bob")
      link.send("2|digest", "Bob")
      game.sent(game.whispers[1])
      assert.equal("2|digest", body(game.whispers[2]))
      assert.equal("ALERT", game.whispers[2].priority)
    end)

    it("drops a peer's unsent chunks when they leave", function()
      local game, link = linked()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      link.send(long)
      game.fire("CHAT_MSG_CHANNEL_LEAVE", "", "Bob", nil, "5. " .. CHANNEL, nil, nil, nil, 5, CHANNEL)
      assert.same({ "Bob", "Cat-Realm", "Cat-Realm", "Cat-Realm" }, targets(game))
      assert.truthy(table.concat(lines, "\n"):find("\n  dropped 2 unsent chunks to Bob (gone)\n", 1, true))
    end)

    it("drops everyone's unsent chunks when the link goes down", function()
      local game, link = linked()
      link.send(long)
      game.lockdown = true
      game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
      game.sent(game.whispers[1])
      assert.equal(1, #game.whispers)
    end)

    it("drops the rest of a message when a chunk of it fails, and tells Core", function()
      local game, link, core = linked()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      link.send(long, "Bob")
      link.send(long, "Bob")
      game.failed(game.whispers[1], 7)
      game.advance(0)
      assert.equal(1, core.count("sendFailed", "Bob"))
      assert.equal("  chunk 1/3 to Bob · 255 B · failed (result 7)", lines[3])
      assert.equal("  dropped 2 unsent chunks to Bob (a chunk failed)", lines[4])

      assert.equal(2, #game.whispers)
      game.sent(game.whispers[2])
      assert.equal("  chunk 1/3 to Bob · 255 B · sent", lines[#lines])
      assert.equal(3, #game.whispers)
    end)
  end)

  describe("receiving", function()
    local long = "2|" .. ("y"):rep(700)

    local function whisperFrom(game, sender, message)
      game.fire("CHAT_MSG_ADDON", "BFF", message, "WHISPER", sender)
    end

    it("delivers a message once all its chunks are in, in any order", function()
      local game, _, core, ns = linked()
      local chunks = chunksOf(ns, long)
      assert.equal(3, #chunks)
      whisperFrom(game, "Bob", chunks[3])
      whisperFrom(game, "Bob", chunks[1])
      assert.equal(0, core.count("received"))
      whisperFrom(game, "Bob", chunks[2])
      assert.equal(1, core.count("received", long))
    end)

    it("delivers a one-chunk message at once", function()
      local game, _, core, ns = linked()
      whisperFrom(game, "Bob", chunksOf(ns, "2|digest")[1])
      assert.equal(1, core.count("received", "2|digest"))
    end)

    it("tells Core the sender's bare Character name with each message", function()
      local game, _, core, ns = linked()
      local chunks = chunksOf(ns, long)
      for _, chunk in ipairs(chunks) do whisperFrom(game, "Cat-Realm", chunk) end
      whisperFrom(game, "Bob", "Gabcde")
      assert.same({ "received", long, "Cat" }, core.calls[#core.calls - 1])
      assert.same({ "received", "Gabcde", "Bob" }, core.calls[#core.calls])
    end)

    it("accepts only readable whispers on our registered prefix", function()
      local game, link, core = linked()
      assert.equal("BFF", game.prefix)
      link.setTrace(function() end)
      for _, event in ipairs({
        { "OTHER", "Gabcde", "WHISPER", "Bob" },
        { "BFF", "Gabcde", "PARTY", "Bob" },
        { "BFF", "Gabcde", "WHISPER", "Me" },
        { game.secret(), "Gabcde", "WHISPER", "Bob" },
        { "BFF", game.secret(), "WHISPER", "Bob" },
        { "BFF", "Gabcde", game.secret(), "Bob" },
        { "BFF", "Gabcde", "WHISPER", game.secret() },
      }) do game.fire("CHAT_MSG_ADDON", unpack(event)) end
      assert.equal(0, core.count("received"))
      whisperFrom(game, "Bob", "Gabcde")
      assert.equal(1, core.count("received", "Gabcde"))
    end)

    it("ignores protocol 1 and its multipart control bytes before handling presence", function()
      local game, _, core = linked()
      for _, text in ipairs({ "1|old", "\0011|start", "\002middle", "\003end", "\004escaped" }) do
        whisperFrom(game, "Dan", text)
        whisperFrom(game, "Bob", text)
      end
      assert.same({}, core.asked)
      assert.equal(0, core.count("received"))
    end)

    it("asks a peer again when a message from them stays incomplete for 30 s", function()
      local game, link, core, ns = linked()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      local chunks = chunksOf(ns, long)
      whisperFrom(game, "Cat-Realm", chunks[1])
      whisperFrom(game, "Cat-Realm", chunks[3])
      game.advance(29)
      assert.equal(0, core.count("sendFailed"))
      game.advance(1)
      assert.equal(1, core.count("sendFailed", "Cat"))
      assert.equal(0, core.count("received"))
      assert.equal("message from Cat-Realm lost: 2 of 3 chunks after 30 s", lines[#lines])
    end)

    it("forgets a half-received message when its sender leaves or the link goes down", function()
      local game, _, core, ns = linked()
      local chunks = chunksOf(ns, long)
      whisperFrom(game, "Bob", chunks[1])
      whisperFrom(game, "Cat-Realm", chunks[1])
      game.fire("CHAT_MSG_CHANNEL_LEAVE", "", "Bob", nil, "5. " .. CHANNEL, nil, nil, nil, 5, CHANNEL)
      game.lockdown = true
      game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
      game.lockdown = false
      game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
      game.advance(60)
      assert.equal(0, core.count("sendFailed"))
    end)
  end)

  it("keeps the link up after a failed send, and tells Core who it failed to", function()
    local game, link, core = linked()
    link.send("2|data")
    game.answerAll(function(whisper) return whisper.target == "Cat-Realm" and game.failed end)
    game.advance(0)
    assert.equal(0, core.count("down"))
    assert.equal(1, core.count("sendFailed", "Cat"))
    assert.equal(0, core.count("sendFailed", "Bob"))

    local mark = #game.whispers
    link.send("2|more")
    assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
  end)

  it("drops a peer when Player is offline follows a failed send to them", function()
    local game, link, core = linked()
    link.send("2|data")
    game.answerAll(function(whisper) return whisper.target == "Bob" and game.failed end)
    game.advance(0)
    game.advance(1)
    game.fire("CHAT_MSG_SYSTEM", "Player is offline.")
    assert.equal(1, core.count("gone", "Bob"))
    assert.is_true(game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM", "Player is offline."))

    local mark = #game.whispers
    link.send("2|more")
    assert.same({ "Cat-Realm" }, targets(game, mark))
  end)

  it("keeps everyone when Player is offline follows failures to several peers", function()
    local game, link, core = linked()
    link.send("2|data")
    game.answerAll(function() return game.failed end)
    game.advance(0)
    game.fire("CHAT_MSG_SYSTEM", "Player is offline.")
    assert.equal(0, core.count("gone"))
    assert.is_false(game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM", "Player is offline."))
  end)

  it("keeps everyone after a Player is offline with no failed send near it", function()
    local game, link, core = linked()
    link.send("2|data")
    game.failed(game.whispers[1])
    game.advance(10)
    game.fire("CHAT_MSG_SYSTEM", "Player is offline.")
    assert.equal(0, core.count("gone"))
    assert.is_false(game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM", "Player is offline."))

    local mark = #game.whispers
    link.send("2|more")
    assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
  end)

  it("drops a peer on No player named, and ignores their failed chunks after", function()
    local game, link, core = linked()
    link.send("2|data", "Bob")
    game.fire("CHAT_MSG_SYSTEM", "No player named 'Bob' is currently playing.")
    game.failed(game.whispers[1])
    game.advance(0)
    assert.equal(1, core.count("gone", "Bob"))
    assert.equal(0, core.count("sendFailed"))
  end)

  local function whisperFrom(game, sender, message)
    game.fire("CHAT_MSG_ADDON", "BFF", message or "2|0001012|digest", "WHISPER", sender)
  end

  it("stops whispering a peer who hasn't answered for 3 minutes, until they whisper again", function()
    local game, link, core = linked()
    for _ = 1, 4 do
      link.send("2|digest")
      whisperFrom(game, "Cat-Realm")
      game.advance(60)
    end
    local mark = #game.whispers
    link.send("2|digest")
    link.send("2|digest", "Bob")
    assert.same({ "Cat-Realm" }, targets(game, mark))
    assert.equal(0, core.count("gone"))
    assert.equal(0, core.count("down"))
    assert.equal(2, link.state().peers)

    whisperFrom(game, "Bob")
    mark = #game.whispers
    link.send("2|digest")
    assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
  end)

  it("asks for the member list when a restriction lifts, not while one starts", function()
    -- WoW: on a boss pull, InChatMessagingLockdown turns true only after the
    -- ADDON_RESTRICTION_STATE_CHANGED events (seen in a trace).
    local game = linked()
    local mark = #game.listed
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 1)
    whisperFrom(game, "Dan")
    assert.equal(mark, #game.listed)
    game.lockdown = true
    game.advance(0)
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
    game.advance(60)
    assert.equal(mark, #game.listed)

    game.lockdown = false
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
    assert.same({ CHANNEL }, { select(mark + 1, unpack(game.listed)) })
  end)

  it("goes down once a restriction that starts activating locks chat a frame later, and back up when it ends", function()
    local game, link, core = linked()
    local lines = {}
    link.setTrace(function(line) lines[#lines + 1] = line end)
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 4, 1)
    assert.is_true(link.state().up)
    game.lockdown = true
    game.advance(0)
    assert.equal(1, core.count("down"))
    assert.is_true(lines[#lines] == "link down (lockdown)", lines[#lines])
    assert.same({ up = false, reason = "lockdown", peers = 2, lockdown = true, slowestMessage = 0 }, link.state())

    local mark = #game.whispers
    link.send("2|digest")
    game.advance(60)
    link.send("2|digest", "Bob")
    assert.equal(mark, #game.whispers)

    game.lockdown = false
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 4, 0)
    assert.equal(2, core.count("up"))
    link.send("2|digest")
    assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
  end)

  it("never sends or reports the link up while chat is locked, and goes down within a second", function()
    local game, link, core = linked()
    game.lockdown = true
    assert.same({ up = false, reason = "lockdown", peers = 2, lockdown = true, slowestMessage = 0 }, link.state())
    local mark = #game.whispers
    link.send("2|digest")
    assert.equal(mark, #game.whispers)
    assert.equal(0, core.count("down"))
    game.advance(1)
    assert.equal(1, core.count("down"))
  end)

  it("asks for the member list again a frame after a restriction that doesn't lock chat starts", function()
    local game = linked()
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
    game.advance(0)
    local mark = #game.listed
    whisperFrom(game, "Dan")
    assert.same({ CHANNEL }, { select(mark + 1, unpack(game.listed)) })
  end)

  it("doesn't count silence while the link is down", function()
    local game, link = linked()
    link.send("2|digest")
    game.lockdown = true
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    game.advance(1200)
    game.lockdown = false
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
    local mark = #game.whispers
    link.send("2|digest")
    assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
  end)

  it("leaves a peer dropped on No player named out when the member list still names them", function()
    local game, link, core = linked()
    link.send("2|data", "Bob")
    game.fire("CHAT_MSG_SYSTEM", "No player named 'Bob' is currently playing.")
    game.advance(60)
    game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob, Cat-Realm", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
    assert.equal(1, link.state().peers)
    assert.equal(0, core.count("down"))
    assert.equal(1, core.count("up"))

    whisperFrom(game, "Bob")
    assert.equal(2, link.state().peers)
    assert.equal(1, core.count("received"))
  end)

  it("holds a whisper from a stranger until a member list shows them", function()
    local game, _, core = linked()
    whisperFrom(game, "Dan")
    assert.equal(0, core.count("received"))
    game.fire("CHAT_MSG_CHANNEL_LIST", "Dan", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
    assert.equal(1, core.count("received"))
    assert.equal(1, core.count("down"))
    assert.equal(2, core.count("up"))
  end)

  describe("a whisper from a stranger", function()
    local function listless()
      local game = wow()
      local ns = game.load("Game/ChannelLink.lua", {})
      local link = ns.ChannelLink
      local core = fakeCore()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      link.start(core, function() end)
      link.setCrew({ channel = CHANNEL, password = "pw" })
      game.advance(16)
      assert.equal(1, core.count("up"))
      assert.equal(0, link.state().peers)
      return game, link, core, ns, lines
    end

    it("from a known Member is delivered at once, and they are whispered from then on", function()
      local game, link, core, _, lines = listless()
      core.known["2|digest"] = true
      whisperFrom(game, "Dan Duke")
      assert.same({ "received", "2|digest", "Dan Duke" }, core.calls[#core.calls])
      assert.equal(1, link.state().peers)
      assert.truthy(table.concat(lines, "\n"):find("peer added: Dan Duke (known Member)", 1, true))
      link.send("2|short")
      assert.same({ "Dan Duke" }, targets(game))
    end)

    it("of several chunks from a known Member is delivered once, when whole", function()
      local game, link, core, ns = listless()
      local long = "2|" .. ("y"):rep(700)
      core.known[long] = true
      local chunks = chunksOf(ns, long)
      assert.equal(3, #chunks)
      for _, chunk in ipairs(chunks) do whisperFrom(game, "Dan", chunk) end
      assert.equal(1, core.count("received"))
      assert.same({ "received", long, "Dan" }, core.calls[#core.calls])
      assert.equal(1, link.state().peers)
      local again = "2|" .. ("z"):rep(700)
      for _, chunk in ipairs(chunksOf(ns, again)) do whisperFrom(game, "Dan", chunk) end
      assert.equal(2, core.count("received"))
      assert.same({ "received", again, "Dan" }, core.calls[#core.calls])
    end)

    it("from an unknown Member is dropped after 10 s, as before", function()
      local game, link, core = listless()
      whisperFrom(game, "Dan")
      assert.same({ "2|digest" }, core.asked)
      game.advance(10)
      assert.equal(0, core.count("received"))
      assert.equal(0, link.state().peers)
      game.fire("CHAT_MSG_CHANNEL_LIST", "Dan", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.equal(0, core.count("received"))
    end)

    it("from a peer isn't asked about", function()
      local game, _, core = linked()
      whisperFrom(game, "Bob")
      assert.same({}, core.asked)
    end)
  end)

  it("comes up 5 s after joining when no member list arrives", function()
    local game = wow()
    local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
    local core = fakeCore()
    link.start(core, function() end)
    link.setCrew({ channel = CHANNEL, password = "pw" })
    game.advance(15)
    assert.equal(0, core.count("up"))
    game.advance(1)
    assert.equal(1, core.count("up"))
  end)

  describe("whispering Characters outside the channel", function()
    local function isHidden(game, name)
      return game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM",
        ("No player named '%s' is currently playing."):format(name))
    end

    it("reaches each by name without making them a peer", function()
      local game, link = linked()
      link.whisper("1|digest", { "Dan Smith", "Eve Jones" })
      assert.same({ "Dan Smith", "Eve Jones" }, targets(game))
      assert.is_false(link.inChannel("Dan Smith"))
      local mark = #game.whispers
      link.send("1|short")
      assert.same({ "Bob", "Cat-Realm" }, targets(game, mark))
    end)

    it("hides the notice that they are offline, and no one else's", function()
      local game, link, core = linked()
      link.whisper("1|digest", { "Dan Smith" })
      game.answerAll()
      game.advance(2)
      assert.is_true(isHidden(game, "Dan Smith"))
      assert.is_false(isHidden(game, "Eve Jones"))
      game.fire("CHAT_MSG_SYSTEM", "No player named 'Dan Smith' is currently playing.")
      assert.equal(0, core.count("gone"))
    end)

    it("makes one a peer once they whisper back as a known Member", function()
      local game, link, core = linked()
      link.whisper("1|digest", { "Dan Smith" })
      core.known["2|reply"] = true
      game.fire("CHAT_MSG_ADDON", "BFF", "2|0001012|reply", "WHISPER", "Dan Smith")
      assert.is_true(link.inChannel("Dan Smith"))
      assert.equal(1, core.count("received", "2|reply"))
    end)

    it("shows the notice again once lockdown dropped a whisper that never went out", function()
      local game, link = linked()
      link.whisper("1|digest", { "Dan Smith", "Eve Jones" })
      game.lockdown = true
      game.advance(2)
      assert.is_true(isHidden(game, "Dan Smith"))
      assert.is_false(isHidden(game, "Eve Jones"))
    end)

    it("sends nothing in lockdown", function()
      local game, link = linked()
      game.lockdown = true
      link.whisper("1|digest", { "Dan Smith" })
      assert.same({}, game.whispers)
    end)
  end)

  describe("after a peer left the channel", function()
    local NOT_FOUND = "No player named 'Bob' is currently playing."

    local function hidden(game)
      return game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM", NOT_FOUND)
    end

    local function left(game)
      game.fire("CHAT_MSG_CHANNEL_LEAVE", "", "Bob", nil, "5. " .. CHANNEL, nil, nil, nil, 5, CHANNEL)
    end

    it("hides No player named while a whisper to them is still queued, however long", function()
      local game, link, core = linked()
      link.send("2|data", "Bob")
      left(game)
      assert.equal(1, core.count("gone", "Bob"))
      game.advance(120)
      assert.is_true(hidden(game))
    end)

    it("hides it for a while after their last chunk went out, then no longer", function()
      local game, link = linked()
      link.send("2|data", "Bob")
      left(game)
      game.sent(game.whispers[1])
      game.advance(5)
      assert.is_true(hidden(game))
      game.advance(30)
      assert.is_false(hidden(game))
    end)

    it("keeps hiding it until the chunk already handed over went out", function()
      local game, link = linked()
      link.send("2|" .. ("x"):rep(600), "Bob")
      left(game)
      game.advance(120)
      assert.is_true(hidden(game))
      game.sent(game.whispers[1])
      assert.equal(1, #game.whispers)
      game.advance(31)
      assert.is_false(hidden(game))
    end)

    it("counts a message whose last chunk failed as out of the queue", function()
      local game, link = linked()
      link.send("2|data", "Bob")
      left(game)
      game.failed(game.whispers[1])
      game.advance(31)
      assert.is_false(hidden(game))
    end)

    it("shows it when nothing was whispered to them", function()
      local game = linked()
      left(game)
      assert.is_false(hidden(game))
    end)
  end)

  describe("trace", function()
    local function traced(link)
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      return lines
    end

    local function containing(lines, text)
      local found = {}
      for _, line in ipairs(lines) do
        if line:find(text, 1, true) then found[#found + 1] = line end
      end
      return found
    end

    it("reports a No player named that only shares a peer's first name, and leaves out other addons' names", function()
      local game, link, core = linked()
      local lines = traced(link)
      game.fire("CHAT_MSG_SYSTEM", "No player named 'Dan Smith' is currently playing.")
      game.fire("CHAT_MSG_SYSTEM", "No player named 'Bob Smith' is currently playing.")
      assert.same({ "notice: No player named Bob Smith · not a peer (peers: bob, cat)" }, lines)
      assert.equal(0, core.count("gone"))
    end)

    it("reports a No player named for a peer who left with a whisper queued as already gone", function()
      local game, link = linked()
      local lines = traced(link)
      link.send("2|data", "Bob")
      game.fire("CHAT_MSG_CHANNEL_LEAVE", "", "Bob", nil, "5. " .. CHANNEL, nil, nil, nil, 5, CHANNEL)
      game.fire("CHAT_MSG_SYSTEM", "No player named 'Bob' is currently playing.")
      assert.equal(1, #containing(lines, "notice: No player named Bob (already gone)"))
    end)

    it("still reports a No player named for a peer as before", function()
      local game, link = linked()
      local lines = traced(link)
      game.fire("CHAT_MSG_SYSTEM", "No player named 'Bob' is currently playing.")
      assert.equal(1, #containing(lines, "notice: No player named Bob"))
      assert.equal(0, #containing(lines, "not a peer"))
    end)

    it("reports an unreadable system message shortly after a whisper, without reading it", function()
      local game, link = linked()
      local lines = traced(link)
      game.instance = { true, "party" }
      link.send("2|short")
      game.lockdown = true
      game.advance(1)
      game.fire("CHAT_MSG_SYSTEM", game.secret())
      local found = containing(lines, "notice: unreadable system message")
      assert.equal(1, #found)
      assert.truthy(found[1]:find("1.0 s after a whisper", 1, true), found[1])
      assert.truthy(found[1]:find("in instance: party", 1, true), found[1])
      assert.truthy(found[1]:find("lockdown: yes", 1, true), found[1])
      assert.is_false(game.filters.CHAT_MSG_SYSTEM(nil, "CHAT_MSG_SYSTEM", game.secret()))
    end)

    it("leaves out an unreadable system message long after any whisper", function()
      local game, link = linked()
      local lines = traced(link)
      game.fire("CHAT_MSG_SYSTEM", game.secret())
      link.send("2|short")
      game.advance(30)
      game.fire("CHAT_MSG_SYSTEM", game.secret())
      assert.equal(0, #containing(lines, "unreadable"))
    end)

    it("reports entering and leaving an instance", function()
      local game, link = linked()
      local lines = traced(link)
      game.fire("PLAYER_ENTERING_WORLD", false, false)
      game.instance = { true, "party" }
      game.fire("PLAYER_ENTERING_WORLD", false, false)
      game.fire("PLAYER_ENTERING_WORLD", false, false)
      game.instance = { false, "none" }
      game.fire("PLAYER_ENTERING_WORLD", false, false)
      assert.same({ "entered an instance (party)", "left an instance (party)" }, lines)
    end)

    it("adds how long a chunk waited in ChatThrottleLib when it was 1 s or more", function()
      local game, link = linked()
      local lines = traced(link)
      link.send("2|short", "Bob")
      game.advance(3.84)
      game.sent(game.whispers[1])
      link.send("2|short", "Bob")
      game.advance(1)
      game.failed(game.whispers[2], 9)
      assert.same({ "  chunk 1/1 to Bob · 15 B · sent · waited 3.8 s",
        "  chunk 1/1 to Bob · 15 B · failed (result 9) · waited 1.0 s" }, containing(lines, "chunk 1/1"))
    end)

    it("times a chunk's wait on the real clock, not the frame's", function()
      local game, link = linked()
      local lines = traced(link)
      game.realAhead = 6.35
      link.send("2|short", "Bob")
      game.realAhead = 0
      game.advance(6.4)
      game.sent(game.whispers[1])
      assert.same({ "  chunk 1/1 to Bob · 15 B · sent" }, containing(lines, "chunk 1/1"))
    end)

    it("says how long a message of several chunks took to all go to a peer, when 1 s or more", function()
      local game, link = linked()
      local lines = traced(link)
      link.send("2|" .. ("x"):rep(600), "Bob")
      game.advance(0.5)
      game.sent(game.whispers[1])
      game.advance(0.5)
      game.sent(game.whispers[2])
      game.advance(0.54)
      game.sent(game.whispers[3])
      assert.same({ "  to Bob · all 3 chunks sent after 1.5 s" }, containing(lines, "chunks sent after"))
    end)

    it("leaves out the whole message line for a fast message, a single chunk or a dropped one", function()
      local game, link = linked()
      local lines = traced(link)
      link.send("2|" .. ("x"):rep(600), "Bob")
      game.advance(0.9)
      for i = 1, 3 do game.sent(game.whispers[i]) end
      link.send("2|short", "Bob")
      game.advance(2)
      game.sent(game.whispers[4])
      link.send("2|" .. ("x"):rep(600), "Bob")
      game.advance(2)
      game.failed(game.whispers[5], 9)
      assert.same({}, containing(lines, "chunks sent after"))
    end)

    it("traces a chunk that went out within 1 s as before", function()
      local game, link = linked()
      local lines = traced(link)
      link.send("2|short", "Bob")
      game.advance(0.9)
      game.sent(game.whispers[1])
      game.instant = true
      link.send("2|short", "Bob")
      assert.same({ "  chunk 1/1 to Bob · 15 B · sent", "  chunk 1/1 to Bob · 15 B · sent" },
        containing(lines, "chunk 1/1"))
    end)

    it("reports leaving the group or the group disbanding", function()
      local game, link = linked()
      local lines = traced(link)
      game.fire("GROUP_LEFT")
      assert.same({ "left the group, or it disbanded" }, lines)
    end)
  end)

  it("tells whether the link is up, why not, and how many peers it has", function()
    local game = wow()
    local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
    link.start(fakeCore(), function() end)
    assert.same({ up = false, reason = "no Crew", peers = 0, lockdown = false, slowestMessage = 0 }, link.state())

    link.setCrew({ channel = CHANNEL, password = "pw" })
    game.advance(11)
    game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob, Cat-Realm", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
    assert.same({ up = true, peers = 2, lockdown = false, slowestMessage = 0 }, link.state())

    game.instance = { true, "party" }
    game.lockdown = true
    game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    assert.same({ up = false, reason = "lockdown", peers = 2, instance = "party", lockdown = true, slowestMessage = 0 }, link.state())
  end)

  it("lists its peers for /bff report, each by the key Ledger matches a Character's channel name to", function()
    local _, link = linked()
    local list = link.peerList()
    assert.same({ { "Bob", "bob", "member list" }, { "Cat-Realm", "cat", "member list" } },
      { { list[1].name, list[1].key, list[1].found }, { list[2].name, list[2].key, list[2].found } })
  end)

  it("keeps the slowest message to a peer this session, even when the trace is off", function()
    local game, link = linked()
    local long = "2|" .. ("x"):rep(600)
    link.send(long, "Bob")
    game.advance(1)
    game.sent(game.whispers[1])
    game.advance(1.5)
    game.sent(game.whispers[2])
    game.advance(2)
    game.sent(game.whispers[3])
    assert.equal(4.5, link.state().slowestMessage)

    link.send(long, "Bob")
    game.advance(1)
    for i = 4, 6 do game.sent(game.whispers[i]) end
    assert.equal(4.5, link.state().slowestMessage)

    link.send("2|short", "Bob")
    game.advance(9)
    game.sent(game.whispers[7])
    assert.equal(4.5, link.state().slowestMessage)
  end)

  -- WoW: channel join and leave notices carry text, sender, language, then
  -- arg 4 channel name, arg 8 channel index, arg 9 base name.
  local function notice(sender, arg4, index, base)
    return "", sender, "", arg4, sender, "", 0, index, base
  end

  it("traces every join and leave notice with its channel arguments, for any channel", function()
    local game, link = linked()
    local lines = {}
    link.setTrace(function(line) lines[#lines + 1] = line end)
    game.fire("CHAT_MSG_CHANNEL_LEAVE", notice("Bob", "7. Friends", 7, "Friends"))
    game.fire("CHAT_MSG_CHANNEL_JOIN", notice("Dan", "5", 5, ""))
    game.fire("CHAT_MSG_CHANNEL_LEAVE", notice("Cat-Realm", "5. " .. CHANNEL, 5, CHANNEL))
    assert.same({
      'channel leave: Bob · arg 4 "7. Friends" · arg 8 7 · arg 9 "Friends" (other channel)',
      'channel join: Dan · arg 4 "5" · arg 8 5 · arg 9 "" (other channel)',
      'channel leave: Cat-Realm · arg 4 "5. ' .. CHANNEL .. '" · arg 8 5 · arg 9 "' .. CHANNEL .. '" (Crew channel)',
      "peer removed: Cat-Realm (left the channel)",
    }, lines)
  end)

  it("traces secret channel arguments without reading them", function()
    local game, link = linked()
    local lines = {}
    link.setTrace(function(line) lines[#lines + 1] = line end)
    game.fire("CHAT_MSG_CHANNEL_LEAVE", notice(game.secret(), game.secret(), game.secret(), nil))
    assert.same({ "channel leave: secret · arg 4 secret · arg 8 secret · arg 9 nil (other channel)" }, lines)
  end)

  describe("member list trace", function()
    -- WoW: a channel member list carries text, then arg 4 channel name,
    -- arg 8 channel index, arg 9 base name.
    local function list(text, arg4, index, base)
      return text, "", "", arg4, "", "", 0, index, base
    end

    local function joining()
      local game = wow()
      local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      link.start(fakeCore(), function() end)
      link.setCrew({ channel = CHANNEL, password = "pw" })
      return game, lines
    end

    local function listLines(lines)
      local found = {}
      for _, line in ipairs(lines) do
        if line:find("^member list") then found[#found + 1] = line end
      end
      return found
    end

    it("traces the first Crew member list after joining, with its channel arguments, and no later one", function()
      local game, lines = joining()
      game.advance(11)
      game.fire("CHAT_MSG_CHANNEL_LIST", list("*Bob, Cat-Realm", "5. " .. CHANNEL, 5, CHANNEL))
      game.fire("CHAT_MSG_CHANNEL_LIST", list("*Bob, Cat-Realm, Dan", "5. " .. CHANNEL, 5, CHANNEL))
      assert.same({
        'member list: 2 names · arg 4 "5. ' .. CHANNEL .. '" · arg 8 5 · arg 9 "' .. CHANNEL .. '" (Crew channel)',
      }, listLines(lines))
    end)

    it("traces each member list it ignores, and why, once per channel arguments and why", function()
      local game, lines = joining()
      game.fire("CHAT_MSG_CHANNEL_LIST", list("Bob", "5. " .. CHANNEL, 5, CHANNEL))
      game.advance(11)
      game.fire("CHAT_MSG_CHANNEL_LIST", list("Bob, Dan", "7. Friends", 7, "Friends"))
      game.fire("CHAT_MSG_CHANNEL_LIST", list("Bob", "7. Friends", 7, "Friends"))
      game.fire("CHAT_MSG_CHANNEL_LIST", list("Bob", "8. Trade", 8, "Trade"))
      game.fire("CHAT_MSG_CHANNEL_LIST", list(game.secret(), "5. " .. CHANNEL, 5, CHANNEL))
      game.fire("CHAT_MSG_CHANNEL_LIST", list(game.secret(), "5. " .. CHANNEL, 5, CHANNEL))
      game.fire("CHAT_MSG_CHANNEL_LIST", list(game.secret(), game.secret(), game.secret(), game.secret()))
      local crew = '"5. ' .. CHANNEL .. '" · arg 8 5 · arg 9 "' .. CHANNEL .. '"'
      assert.same({
        "member list: 1 name · arg 4 " .. crew .. " (ignored: not in the Crew channel yet)",
        'member list: 2 names · arg 4 "7. Friends" · arg 8 7 · arg 9 "Friends" (other channel)',
        'member list: 1 name · arg 4 "8. Trade" · arg 8 8 · arg 9 "Trade" (other channel)',
        "member list: text unreadable · arg 4 " .. crew .. " (Crew channel, ignored: text unreadable)",
        "member list: text unreadable · arg 4 secret · arg 8 secret · arg 9 secret (other channel)",
      }, listLines(lines))
    end)

    it("traces them again after joining the channel again", function()
      local game, lines = joining()
      game.advance(11)
      game.fire("CHAT_MSG_CHANNEL_LIST", list("Bob", "7. Friends", 7, "Friends"))
      game.fire("CHAT_MSG_CHANNEL_NOTICE", "YOU_LEFT", "", "", "", "", "", "", 5, CHANNEL)
      game.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
      game.fire("CHAT_MSG_CHANNEL_LIST", list("Bob", "7. Friends", 7, "Friends"))
      assert.equal(2, #listLines(lines))
    end)
  end)

  describe("when joining fails", function()
    -- WoW: a channel notice carries its kind, then arg 2 and arg 5 names,
    -- arg 4 channel name, arg 8 channel index and arg 9 base name.
    local function channelNotice(kind, arg2, arg5)
      return kind, arg2 or "", "", "5. " .. CHANNEL, arg5 or "", "", 0, 5, CHANNEL
    end

    local function refused()
      local game = wow()
      game.refuseJoin = true
      local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      local core = fakeCore()
      link.start(core)
      link.setCrew({ channel = CHANNEL, password = "pw" })
      game.advance(11)
      return game, link, core, lines
    end

    it("tells Core and gives the wrong password as the reason the link is down", function()
      local game, link, core, lines = refused()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", channelNotice("WRONG_PASSWORD"))
      assert.same({ { "joinFailed", "wrongPassword" } }, core.calls)
      assert.equal("wrong password", link.state().reason)
      assert.same({
        "joining the Crew channel",
        'channel notice WRONG_PASSWORD: arg 2 "" · arg 5 "" · arg 4 "5. ' .. CHANNEL
          .. '" · arg 8 5 · arg 9 "' .. CHANNEL .. '"',
        "join failed: wrong password",
      }, lines)

      game.advance(30)
      assert.equal(1, game.joins)
      assert.equal(1, core.count("joinFailed"))
    end)

    it("gives too many channels as the reason, from the game's error or a timeout", function()
      local game, link, core, lines = refused()
      game.fire("UI_ERROR_MESSAGE", 0, "You can only be in 10 channels at a time.")
      assert.same({ { "joinFailed", "tooManyChannels" } }, core.calls)
      assert.equal("too many channels", link.state().reason)
      assert.equal("join failed: too many channels", lines[#lines])

      game, link, core, lines = refused()
      game.advance(10)
      assert.same({ { "joinFailed", "tooManyChannels" } }, core.calls)
      assert.equal("too many channels", link.state().reason)
      assert.equal("join failed: timed out after 10 s", lines[#lines])
    end)

    local function leftAndJoinedWithoutNumber(game)
      game.fire("CHAT_MSG_CHANNEL_NOTICE", "YOU_LEFT", "", "", "6. " .. CHANNEL, "", "", 0, 6, CHANNEL)
      game.fire("CHAT_MSG_CHANNEL_NOTICE", "YOU_JOINED", "", "", CHANNEL, "", "", 0, 0, "")
    end

    it("asks for the member list when the game says it joined without a channel number", function()
      local game, link = refused()
      leftAndJoinedWithoutNumber(game)
      assert.same({ CHANNEL }, game.listed)
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.is_true(link.state().up)
    end)

    it("leaves and joins again, not too many channels, when the game answered but never confirmed", function()
      local game, link, core, lines = refused()
      game.channels[CHANNEL] = 3
      leftAndJoinedWithoutNumber(game)
      game.channels[CHANNEL] = nil
      game.refuseJoin = false
      game.advance(10)
      assert.equal(1, game.joins)
      assert.equal("join not confirmed after 10 s, leaving and joining again", lines[#lines])
      game.advance(2)
      assert.equal(2, game.joins)
      assert.equal(0, core.count("joinFailed"))
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.is_true(link.state().up)
    end)

    it("leaves before joining again", function()
      local game = refused()
      game.channels[CHANNEL] = 3
      leftAndJoinedWithoutNumber(game)
      local leftFirst
      game.env.LeaveChannelByName = function(name)
        leftFirst = game.joins == 1
        game.channels[name:upper()] = nil
      end
      game.advance(12)
      assert.is_true(leftFirst)
    end)

    it("waits out a lockdown that starts before joining again, then joins", function()
      local game, link = refused()
      leftAndJoinedWithoutNumber(game)
      game.refuseJoin = false
      game.advance(10)
      game.lockdown = true
      game.advance(2)
      assert.equal(1, game.joins)
      game.lockdown = false
      game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
      game.advance(1)
      assert.equal(2, game.joins)
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.is_true(link.state().up)
    end)

    it("doesn't take a confirmation while waiting to join again, having just left", function()
      local game, link = refused()
      leftAndJoinedWithoutNumber(game)
      game.advance(10)
      game.fire("CHAT_MSG_CHANNEL_NOTICE", channelNotice("YOU_CHANGED"))
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.equal("not in the channel", link.state().reason)
      game.advance(2)
      assert.equal(2, game.joins)
    end)

    it("doesn't join the old Crew's channel when the Crew changes while waiting to join again", function()
      local game, link = refused()
      leftAndJoinedWithoutNumber(game)
      game.advance(10)
      game.refuseJoin = false
      link.setCrew({ channel = "BFFHIJKMNP", password = "pw" })
      game.advance(5)
      assert.same({ CHANNEL, "BFFHIJKMNP" }, game.joined)
    end)

    it("counts joins again from the last time it got in", function()
      local game, link, core = refused()
      leftAndJoinedWithoutNumber(game)
      game.advance(12)
      leftAndJoinedWithoutNumber(game)
      game.fire("CHAT_MSG_CHANNEL_NOTICE", channelNotice("YOU_CHANGED"))
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.is_true(link.state().up)

      game.fire("CHAT_MSG_CHANNEL_NOTICE", channelNotice("YOU_LEFT"))
      game.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
      for _ = 1, 2 do
        leftAndJoinedWithoutNumber(game)
        game.advance(12)
      end
      assert.equal(0, core.count("joinFailed"))
      assert.equal(5, game.joins)
    end)

    it("asks for a relog after 3 joins the game answered but never confirmed", function()
      local game, link, core, lines = refused()
      for _ = 1, 3 do
        leftAndJoinedWithoutNumber(game)
        game.advance(12)
      end
      game.advance(60)
      assert.equal(3, game.joins)
      assert.same({ { "joinFailed", "stuckChannel" } }, core.calls)
      assert.equal("join failed: not confirmed after 3 joins", lines[#lines])
      assert.equal("the game left BFF half in the channel", link.state().reason)
    end)

    it("tries again for a new Crew", function()
      local game, link, core = refused()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", channelNotice("WRONG_PASSWORD"))
      game.refuseJoin = false
      link.setCrew(nil)
      link.setCrew({ channel = "BFFHIJKMNP", password = "pw" })
      game.advance(1)
      assert.equal(2, game.joins)
      assert.equal("waiting for the member list", link.state().reason)
      assert.equal(1, core.count("joinFailed"))
    end)

    it("traces joining, and being in the channel already after a reload", function()
      local game = wow()
      local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      link.start(fakeCore())
      link.setCrew({ channel = CHANNEL, password = "pw" })
      game.advance(11)
      assert.same({
        "joining the Crew channel",
        'channel notice YOU_CHANGED: arg 2 "" · arg 5 "" · arg 4 "5. ' .. CHANNEL
          .. '" · arg 8 5 · arg 9 "' .. CHANNEL .. '"',
        "joined the Crew channel",
      }, lines)

      game = wow()
      game.channels[CHANNEL] = 5
      link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      link.start(fakeCore())
      link.setCrew({ channel = CHANNEL, password = "pw" })
      assert.same({ "already in the Crew channel" }, lines)
    end)

    it("traces every notice for the Crew channel with both names, and none for another channel", function()
      local game, link = linked()
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", channelNotice("PASSWORD_CHANGED", "Bob"))
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", channelNotice("OWNER_CHANGED", "Cat-Realm", "Bob"))
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", "OWNER_CHANGED", "Dan", "", "7. Friends", "", "", 0, 7, "Friends")
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", channelNotice(game.secret(), game.secret()))
      local where = ' · arg 4 "5. ' .. CHANNEL .. '" · arg 8 5 · arg 9 "' .. CHANNEL .. '"'
      assert.same({
        'channel notice PASSWORD_CHANGED: arg 2 "Bob" · arg 5 ""' .. where,
        'channel notice OWNER_CHANGED: arg 2 "Cat-Realm" · arg 5 "Bob"' .. where,
        'channel notice secret: arg 2 secret · arg 5 ""' .. where,
      }, lines)
    end)

    it("ignores a wrong password notice once in the channel", function()
      local game, link, core = linked()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", channelNotice("WRONG_PASSWORD"))
      assert.equal(0, core.count("joinFailed"))
      assert.is_true(link.state().up)
    end)
  end)

  describe("when the game breaks the channel", function()
    local NEXT = "BFFHIJKMNP"

    local function crewNotice(kind, name)
      return kind, "", "", "5. " .. name, "", "", 0, 5, name
    end

    local function joining(answer)
      local game = wow()
      game.joinAnswer = answer
      local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      local lines = {}
      link.setTrace(function(line) lines[#lines + 1] = line end)
      local core = fakeCore()
      link.start(core)
      link.setCrew({ channel = CHANNEL, password = "pw" })
      game.advance(11)
      return game, link, core, lines
    end

    it("doesn't count a channel number alone as joined, and waits for the member list", function()
      local game, link, core, lines = joining(function() return "none" end)
      assert.equal("not in the channel", link.state().reason)
      assert.same({ CHANNEL }, game.listed)
      game.advance(10)
      assert.equal("join not confirmed after 10 s", lines[#lines])
      assert.equal(0, core.count("joinFailed"))

      game.advance(30)
      assert.equal(1, game.joins)
      assert.equal("not in the channel", link.state().reason)

      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.is_true(link.state().up)
      assert.equal(1, core.count("up"))
    end)

    it("ignores a member list for another channel while joining", function()
      local game, link = joining(function() return "none" end)
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "6. Friends", nil, nil, nil, nil, "Friends")
      assert.equal("not in the channel", link.state().reason)
    end)

    it("tells Core when the join gets INVALID_NAME, and joins the channel Core moves to", function()
      local game = wow()
      game.joinAnswer = function(name) return name == CHANNEL and "INVALID_NAME" or "YOU_CHANGED" end
      local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      local core = fakeCore()
      local reasons = {}
      function core.channelBroken()
        core.calls[#core.calls + 1] = { "channelBroken" }
        reasons[#reasons + 1] = link.state().reason
        link.setCrew({ channel = NEXT, password = "pw" })
      end
      link.start(core)
      link.setCrew({ channel = CHANNEL, password = "pw" })
      game.advance(11)

      assert.equal(1, core.count("channelBroken"))
      assert.same({ "the game broke the channel" }, reasons)
      assert.same({ CHANNEL, NEXT }, game.joined)
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. NEXT, nil, nil, nil, nil, NEXT)
      assert.is_true(link.state().up)
      game.advance(5)
      assert.is_nil(game.channels[CHANNEL])
    end)

    it("tells Core when the game doesn't allow BFF in the channel twice in a row", function()
      local game, _, core = joining(function() return "none" end)
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("NOT_ALLOWED_IN_CHANNEL", CHANNEL))
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", crewNotice("NOT_ALLOWED_IN_CHANNEL", CHANNEL))
      game.advance(3)
      assert.equal(2, game.joins)
      assert.equal(0, core.count("channelBroken"))
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", crewNotice("NOT_ALLOWED_IN_CHANNEL", CHANNEL))
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("NOT_ALLOWED_IN_CHANNEL", CHANNEL))
      game.advance(20)
      assert.equal(2, game.joins)
      assert.equal(1, core.count("channelBroken"))
      assert.equal(0, core.count("joinFailed"))
    end)

    it("doesn't count a join that got no answer as not allowed", function()
      local answers = { "YOU_JOINED", "NOT_ALLOWED_IN_CHANNEL", "YOU_CHANGED" }
      local game, _, core = joining(function() return table.remove(answers, 1) end)
      game.advance(20)
      assert.equal(3, game.joins)
      assert.equal(0, core.count("channelBroken"))
      assert.equal(0, core.count("joinFailed"))
    end)

    it("counts a second refusal that comes late", function()
      local answers = { "NOT_ALLOWED_IN_CHANNEL", "none" }
      local game, _, core = joining(function() return table.remove(answers, 1) end)
      game.advance(30)
      assert.equal(0, core.count("channelBroken"))
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("NOT_ALLOWED_IN_CHANNEL", CHANNEL))
      assert.equal(2, game.joins)
      assert.equal(1, core.count("channelBroken"))
    end)

    it("stays in the channel when the game lets BFF in on the second try", function()
      local answers = { "NOT_ALLOWED_IN_CHANNEL", "YOU_CHANGED" }
      local game, link, core = joining(function() return table.remove(answers, 1) end)
      game.advance(10)
      game.fire("CHAT_MSG_CHANNEL_LIST", "*Bob", nil, nil, "5. " .. CHANNEL, nil, nil, nil, nil, CHANNEL)
      assert.same({ CHANNEL, CHANNEL }, game.joined)
      assert.equal(0, core.count("channelBroken"))
      assert.is_true(link.state().up)
    end)

    it("keeps the link up when the game doesn't allow something while BFF is in the channel", function()
      local game, link, core = linked()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("NOT_ALLOWED_IN_CHANNEL", CHANNEL))
      game.advance(10)
      assert.is_true(link.state().up)
      assert.equal(0, core.count("channelBroken"))
      assert.is_nil(game.left)
    end)

    it("tells Core when the join gets INVALID_NAME as a user notice", function()
      local game, link, core = joining(function() return "none" end)
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", crewNotice("INVALID_NAME", CHANNEL))
      assert.equal(1, core.count("channelBroken"))
      assert.equal("the game broke the channel", link.state().reason)
    end)

    it("takes the link down and tells Core on INVALID_NAME after it was up", function()
      local game, link, core = linked()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("INVALID_NAME", CHANNEL))
      assert.equal(1, core.count("channelBroken"))
      assert.equal(1, core.count("down"))
      assert.equal("the game broke the channel", link.state().reason)
    end)

    it("takes the link down and tells Core on INVALID_NAME as a user notice after it was up", function()
      local game, link, core = linked()
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", crewNotice("INVALID_NAME", CHANNEL))
      assert.equal(1, core.count("channelBroken"))
      assert.equal("the game broke the channel", link.state().reason)
    end)

    it("moves once when the game sends INVALID_NAME as both notices", function()
      local game, _, core = linked()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("INVALID_NAME", CHANNEL))
      game.fire("CHAT_MSG_CHANNEL_NOTICE_USER", crewNotice("INVALID_NAME", CHANNEL))
      assert.equal(1, core.count("channelBroken"))
    end)

    it("stays down when Core won't move again, and tells it only once", function()
      local game, link, core = joining(function() return "INVALID_NAME" end)
      assert.equal(1, core.count("channelBroken"))
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("INVALID_NAME", CHANNEL))
      game.advance(30)
      assert.equal(1, core.count("channelBroken"))
      assert.equal(1, game.joins)
      assert.equal("the game broke the channel", link.state().reason)
    end)

    it("doesn't take a channel number at login as being in the channel, and joins", function()
      local game = wow()
      game.channels[CHANNEL] = 5
      game.joinAnswer = function() return "INVALID_NAME" end
      local link = game.load("Game/ChannelLink.lua", {}).ChannelLink
      local core = fakeCore()
      link.start(core, true)
      link.setCrew({ channel = CHANNEL, password = "pw" })
      assert.equal("not in the channel", link.state().reason)
      game.advance(11)
      assert.equal(1, game.joins)
      assert.equal(1, core.count("channelBroken"))
    end)

    it("ignores INVALID_NAME for another channel", function()
      local game, link, core = linked()
      game.fire("CHAT_MSG_CHANNEL_NOTICE", crewNotice("INVALID_NAME", "Friends"))
      assert.equal(0, core.count("channelBroken"))
      assert.is_true(link.state().up)
    end)
  end)

  describe("searching ahead", function()
    local AHEAD = { "BFFLOOKAA1", "BFFLOOKAA2", "BFFLOOKAA3" }

    local function channels()
      local list = {}
      for i, name in ipairs(AHEAD) do list[i] = { generation = i, channel = name, password = "pw" .. i } end
      return list
    end

    local function alwaysContinue() return true end

    local function searching(answers, keepSearching)
      local game, link, core = linked()
      game.joinAnswer = function(name) return answers[name] or "YOU_CHANGED" end
      local ended = {}
      local started = link.search(channels(), function(found, why)
        ended[#ended + 1] = found and { found.generation, found.names } or why
      end, keepSearching or alwaysContinue)
      return game, link, core, ended, started
    end

    local function list(game, name, text)
      game.fire("CHAT_MSG_CHANNEL_LIST", text, nil, nil, "6. " .. name, nil, nil, nil, nil, name)
    end

    it("walks past broken and empty channels and hands Core the first other players listed", function()
      local game, _, core, ended, started = searching({ BFFLOOKAA1 = "INVALID_NAME" })
      assert.is_true(started)
      game.advance(1)
      assert.same({ CHANNEL, "BFFLOOKAA1", "BFFLOOKAA2" }, game.joined)
      list(game, AHEAD[2], "*Me")
      game.advance(1)
      list(game, AHEAD[3], "*Ann Smith, Me")
      assert.same({ { 3, { "Ann Smith" } } }, ended)
      assert.equal(0, core.count("channelBroken"))
      game.advance(5)
      table.sort(game.left)
      assert.same(AHEAD, game.left)
    end)

    it("takes the channel it found as joined when Core moves there", function()
      local game, link, core = linked()
      game.joinAnswer = function() return "YOU_CHANGED" end
      link.search(channels(), function() link.setCrew({ channel = "BFFLOOKAA1", password = "pw1" }) end, alwaysContinue)
      game.advance(1)
      list(game, "BFFLOOKAA1", "*Ann")
      assert.same({ CHANNEL, "BFFLOOKAA1" }, game.joined)
      list(game, "BFFLOOKAA1", "*Ann")
      assert.is_true(link.state().up)
      assert.equal(1, link.state().peers)
      assert.equal(2, core.count("up"))
      game.advance(5)
      assert.same({ CHANNEL }, game.left)
    end)

    it("leaves a channel it found when Core doesn't move there", function()
      local game, _, _, ended = searching({})
      game.advance(1)
      list(game, "BFFLOOKAA1", "*Ann")
      assert.same({ { 1, { "Ann" } } }, ended)
      game.advance(5)
      assert.same({ "BFFLOOKAA1" }, game.left)
    end)

    it("leaves every empty channel and reports an empty search once for Find them", function()
      local game, _, _, ended = searching({})
      for _, name in ipairs(AHEAD) do
        game.advance(1)
        assert.same({}, ended)
        list(game, name, "*Me")
      end
      game.advance(5)
      assert.same({ "empty" }, ended)
      assert.same(AHEAD, game.left)
      assert.same({ CHANNEL, AHEAD[1], AHEAD[2], AHEAD[3] }, game.joined)
    end)

    it("frees each empty channel before trying the next and stops when someone is listed", function()
      local game, _, _, ended = searching({})
      game.advance(1)
      list(game, AHEAD[1], "*Me")
      assert.same({ AHEAD[1] }, game.left)
      game.advance(1)
      list(game, AHEAD[2], "*Ann, Me")
      game.advance(12)
      assert.same({ CHANNEL, AHEAD[1], AHEAD[2] }, game.joined)
      assert.same({ { 2, { "Ann" } } }, ended)
    end)

    it("counts missing lists as empty and ends once after exhausting the search", function()
      local game, _, _, ended = searching({ BFFLOOKAA2 = "INVALID_NAME", BFFLOOKAA3 = "NOT_ALLOWED_IN_CHANNEL" })
      game.advance(25)
      assert.same({ CHANNEL, AHEAD[1], AHEAD[2], AHEAD[3] }, game.joined)
      assert.same({ "empty" }, ended)
      assert.equal(3, #game.left)
    end)

    it("reports lockdown before trying another empty channel", function()
      local game, _, _, ended = searching({})
      game.advance(1)
      game.lockdown = true
      list(game, AHEAD[1], "*Me")
      assert.same({ CHANNEL, AHEAD[1] }, game.joined)
      assert.same({ "lockdown" }, ended)
    end)

    it("reports cancellation when Core stops the search after an empty channel", function()
      local game, _, _, ended = searching({}, function() return false end)
      game.advance(1)
      list(game, AHEAD[1], "*Me")
      game.advance(12)
      assert.same({ CHANNEL, AHEAD[1] }, game.joined)
      assert.same({ AHEAD[1] }, game.left)
      assert.same({ "cancelled" }, ended)
    end)

    it("stops even on a broken channel when the search is no longer needed", function()
      local game, _, _, ended = searching({ BFFLOOKAA1 = "INVALID_NAME" }, function() return false end)
      game.advance(5)
      assert.same({ CHANNEL, AHEAD[1] }, game.joined)
      assert.same({ AHEAD[1] }, game.left)
      assert.same({ "cancelled" }, ended)
    end)

    it("continues Find them after 5 s without a member list", function()
      local game, _, _, ended = searching({})
      game.advance(4)
      assert.same({ CHANNEL, AHEAD[1] }, game.joined)
      game.advance(2)
      assert.same({ CHANNEL, AHEAD[1], AHEAD[2] }, game.joined)
      list(game, AHEAD[2], "*Ann, Me")
      assert.same({ { 2, { "Ann" } } }, ended)
    end)

    it("gives up on a channel that doesn't answer within 10 s", function()
      local game, _, _, ended = searching({ BFFLOOKAA1 = "none" })
      game.advance(9)
      assert.same({}, ended)
      game.advance(2)
      assert.same({ "noAnswer" }, ended)
      game.advance(5)
      assert.same({ "BFFLOOKAA1" }, game.left)
    end)

    it("says when every channel ahead is broken, and joins no more", function()
      local game, _, _, ended = searching({
        BFFLOOKAA1 = "INVALID_NAME", BFFLOOKAA2 = "INVALID_NAME", BFFLOOKAA3 = "INVALID_NAME",
      })
      game.advance(1)
      assert.same({ "broken" }, ended)
      local joins = #game.joined
      game.advance(30)
      assert.equal(joins, #game.joined)
    end)

    it("takes a wrong password as a channel someone else holds", function()
      local game, _, _, ended = searching({ BFFLOOKAA1 = "WRONG_PASSWORD" })
      game.advance(1)
      assert.same({ "strangers" }, ended)
    end)

    it("stops when lockdown begins, and joins nothing in it", function()
      local game, _, _, ended = searching({ BFFLOOKAA1 = "INVALID_NAME" })
      game.lockdown = true
      game.advance(1)
      assert.same({ "lockdown" }, ended)
      assert.same({ CHANNEL, "BFFLOOKAA1" }, game.joined)
    end)

    it("says a wait that ran out in lockdown was lockdown", function()
      local game, _, _, ended = searching({ BFFLOOKAA1 = "none" })
      game.advance(5)
      game.lockdown = true
      game.advance(6)
      assert.same({ "lockdown" }, ended)
    end)

    it("refuses while already searching, before the channel list settles, and in lockdown", function()
      local _, link, core, _, started = searching({ BFFLOOKAA1 = "none" })
      assert.is_true(started)
      assert.same({ false, "searching" }, { link.search(channels(), function() end, alwaysContinue) })
      assert.is_true(link.state().up)
      assert.equal(0, core.count("down"))

      local game = wow()
      local fresh = game.load("Game/ChannelLink.lua", {}).ChannelLink
      fresh.start(fakeCore(), function() end)
      fresh.setCrew({ channel = CHANNEL, password = "pw" })
      assert.same({ false, "settling" }, { fresh.search(channels(), function() end, alwaysContinue) })
      game.advance(11)
      game.lockdown = true
      assert.same({ false, "lockdown" }, { fresh.search(channels(), function() end, alwaysContinue) })
    end)

    it("hands the searched channel's notices to the Crew join when the Crew moves there", function()
      local game, link, _, ended = searching({ BFFLOOKAA1 = "none" })
      game.advance(1)
      link.setCrew({ channel = "BFFLOOKAA1", password = "pw1" })
      assert.same({ "cancelled" }, ended)
      game.advance(3)
      game.fire("CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "6. BFFLOOKAA1", "", "", 0, 6, "BFFLOOKAA1")
      list(game, "BFFLOOKAA1", "*Ann")
      assert.is_true(link.state().up)
      assert.equal(1, link.state().peers)
    end)

    it("hides the channels it searches from chat", function()
      local game = searching({})
      game.advance(1)
      local filter = game.filters.CHAT_MSG_CHANNEL_NOTICE
      assert.is_true(filter(nil, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "6. BFFLOOKAA1",
        "", "", 0, 6, "BFFLOOKAA1"))
      list(game, "BFFLOOKAA1", "*Me")
      assert.is_true(game.filters.CHAT_MSG_CHANNEL_LIST(nil, "CHAT_MSG_CHANNEL_LIST", "*Me", nil, nil,
        "6. BFFLOOKAA1", nil, nil, nil, nil, "BFFLOOKAA1"))
    end)
  end)

  describe("when someone types in the Crew channel", function()
    local function typed(game, sender, channel)
      game.fire("CHAT_MSG_CHANNEL", "hello?", sender, "", "5. " .. channel, "", "", 0, 5, channel)
    end

    local function watched(link)
      local count = 0
      link.whenYouTypeInCrewChannel(function() count = count + 1 end)
      return function() return count end
    end

    it("tells BFF when it was you", function()
      local game, link = linked()
      local count = watched(link)
      typed(game, "Me", CHANNEL)
      assert.equal(1, count())
      assert.is_true(game.filters.CHAT_MSG_CHANNEL(nil, "CHAT_MSG_CHANNEL", "hello?", "Me", "", "5. " .. CHANNEL,
        "", "", 0, 5, CHANNEL))
    end)

    it("tells BFF when it was you with a last name", function()
      local game, link = linked()
      game.player = { "Moorwyn", "Stormgaard" }
      local count = watched(link)
      typed(game, "Moorwyn Stormgaard", CHANNEL)
      assert.equal(1, count())
    end)

    it("stays quiet when it was someone else, or another channel", function()
      local game, link = linked()
      local count = watched(link)
      typed(game, "Bob", CHANNEL)
      typed(game, "Me", "Campfire")
      game.fire("CHAT_MSG_CHANNEL", game.secret(), game.secret(), "", game.secret(), "", "", 0, 5, game.secret())
      assert.equal(0, count())
    end)
  end)
end)
