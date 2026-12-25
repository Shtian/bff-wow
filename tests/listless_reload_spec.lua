local wow, load = require("tests.wow_stubs"), require("tests.load")

local START = 1797500000

local function seeded(seed)
  return function()
    seed = (seed * 1103515245 + 12345) % 2 ^ 31
    return seed / 2 ^ 31
  end
end

local function player(name, lastName, db, time, initialLogin)
  local game = wow()
  game.player, game.time = { name, lastName }, time
  local ns = load()
  game.load("Game/ChannelLink.lua", ns)
  local link = ns.ChannelLink
  local character = {
    guid = "Player-0-" .. name, name = name, lastName = lastName, classFilename = "WARRIOR",
    level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  local core = ns.Core.new({
    db = db, now = function() return math.floor(game.time) end, random = seeded(name:byte()), link = link,
    ruleset = { guid = character.guid }, lockdown = function() return false end, listener = function() end,
    initialLogin = initialLogin, maxLevel = 60, version = "3.0.0",
  })
  core:updateOwn(character)
  return {
    fullName = lastName and name .. " " .. lastName or name,
    game = game, link = link, core = core, character = character, db = db, carried = 0, sent = {},
  }
end

local function connect(client, initialLogin)
  client.link.start(client.core, initialLogin)
  client.link.setCrew(client.core:channel())
end

local function carry(from, to)
  from.game.answerAll()
  for i = from.carried + 1, #from.game.whispers do
    local whisper = from.game.whispers[i]
    from.sent[#from.sent + 1] = whisper.text
    if whisper.target == to.fullName then
      to.game.fire("CHAT_MSG_ADDON", "BFF", whisper.text, "WHISPER", from.fullName)
    end
  end
  from.carried = #from.game.whispers
end

local function run(a, b, seconds)
  for _ = 1, seconds do
    for _, client in ipairs({ a, b }) do
      client.game.advance(1)
      client.core:tick()
    end
    carry(a, b)
    carry(b, a)
  end
end

local function list(client, other)
  local channel = client.core:channel().channel
  client.game.fire("CHAT_MSG_CHANNEL_LIST", other.fullName, nil, nil, "5. " .. channel, nil, nil, nil, nil, channel)
end

local function levelOf(viewer, other)
  for _, row in ipairs(viewer.core:rows()) do
    if row.guid == other.character.guid then return row.level end
  end
end

describe("A client that gets no member list after a reload", function()
  for name, lastName in pairs({ ["with last names"] = "Smith", ["without last names"] = false }) do
    it("hears a friend who sends compact updates, " .. name, function()
      local a = player("Ann", lastName or nil, {}, START, true)
      local b = player("Bob", lastName or nil, {}, START, true)
      local code = a.core:startCrew("Ann").code
      b.core:joinCrew(code, "Bob")
      connect(a, true)
      connect(b, true)
      run(a, b, 12)
      list(a, b)
      list(b, a)
      run(a, b, 200)

      local channels = b.game.channels
      b = player("Bob", lastName or nil, b.db, b.game.time, false)
      b.game.channels = channels
      connect(b, false)
      b.game.advance(7)
      assert.equal(0, b.link.state().peers)

      local mark = #a.sent
      a.character.level = 11
      a.core:updateOwn(a.character)
      run(a, b, 2)
      assert.equal("D", a.sent[mark + 1]:sub(1, 1))
      run(a, b, 28)
      assert.equal(11, levelOf(b, a))
      assert.equal(1, b.link.state().peers)
    end)
  end
end)
