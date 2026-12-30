local load = require("tests.load")
local wow = require("tests.wow_stubs")

local function noop() end

local function boot(account, character, login)
  local ns, game = load(), wow()
  local env = game.env
  env.BFF_DB, env.BFF_CharacterDB = account, character
  env.GetServerTime = function() return 1800000000 + game.time end
  env.GetCurrentRegion = function() return 1 end
  env.GetMaxLevelForPlayerExpansion = function() return 80 end
  env.time, env.date, env.print = os.time, os.date, noop
  env.C_AddOns = { GetAddOnMetadata = noop }
  env.SlashCmdList = {}
  env.C_Map = { GetMapInfo = noop, GetBestMapForUnit = noop }
  env.C_UI = { Reload = function() game.reload = true end }
  ns.Ruleset = { read = function() return { guid = "Player-1-Me", realmName = "Test", faction = "Alliance" } end }
  ns.Bags, ns.Skin = {}, { HEADER_HEIGHT = 30 }
  ns.Statistics = { start = function() end }
  ns.Snapshot = {
    start = function(core)
      core:updateOwn({ guid = "Player-1-Me", name = "Me", level = 25, classFilename = "MAGE",
        xp = 0, maxXp = 1000, zone = "Westfall", deaths = 0 })
    end,
    party = function() return {} end,
    doing = function() return {} end,
  }
  for _, name in ipairs({ "Panel", "PocketCamp", "CrewMenu", "Minimap", "MapPins", "Away", "Toasts" }) do
    ns[name] = setmetatable({}, { __index = function() return noop end })
  end
  game.load("Game/SyncLog.lua", ns)
  game.load("Game/ChannelLink.lua", ns)
  game.load("Game/CrewChatChannel.lua", ns)
  game.load("Dev/Sim.lua", ns)
  ns.Console.open = function() game.opened = true end
  game.load("UI/Dialog.lua", ns)
  game.load("BFF.lua", ns)
  game.fire("PLAYER_ENTERING_WORLD", login, not login)
  game.advance(8)
  return ns, game
end

describe("In-game simulator", function()
  it("graphs only your outgoing simulated whispers, with no live channel or whispers", function()
    local ns, game = boot({}, { devSim = {} }, false)
    local source
    ns.TrafficWindow = { toggle = function(link) source = link end }
    game.env.SlashCmdList.BFF("debug traffic")
    assert.is_true(source.state().simulated)
    assert.is_true(source.state().up)
    assert.equals(4, source.state().peers)
    local meter = ns.Traffic.new()
    source.setTraffic(function(name, chunk, fullSize)
      meter:record(game.time, name, chunk, fullSize)
    end)
    game.advance(150)
    assert.is_true(meter.compact > 0)
    assert.is_true(meter.full > meter.sent)
    assert.is_true(source.state().peers < 4)
    source.setTraffic(nil)
    local sent = meter.sent
    game.advance(150)
    assert.equals(sent, meter.sent)
    assert.is_nil(game.prefix)
    assert.is_nil(game.joins)
    assert.same({}, game.whispers)
  end)

  it("measures a compact packet and a full fallback once per simulated recipient", function()
    local ns = load()
    local net = ns.FakeNet.new()
    local you = net:add("Me"):login()
    local code = you:join()
    net:add("Bob"):login():join(code)
    net:add("Cat"):login():join(code)
    local meter = ns.Traffic.new()
    you.onTraffic = function(name, chunk, fullSize)
      meter:record(net.clock, name, chunk, fullSize)
    end
    net:broadcast(you, string.rep("x", 248), nil, nil, nil, { text = "Gabc", peers = { Bob = true } })
    assert.same({ 528, 268, 4, 3, 1 }, { meter.full, meter.sent, meter.fullChunks, meter.chunks, meter.compact })
    assert.equals("Bob", meter.last.name)
  end)

  it("starts from a real Crew and rebuilds after reload without touching that Crew or either channel", function()
    local account, character = {}, {}
    local ns, game = boot(account, character, true)
    local code = assert(ns.core:startCrew("Me")).code
    local net = ns.FakeNet.new({ clock = game.env.GetServerTime() })
    net:attach(ns.core)
    net:add("Anna"):login():join(code, true)
    net:run(5)
    assert.equals(2, #ns.core:rows())
    game.env.SlashCmdList.BFF("sim")
    assert.is_true(game.reload)
    game.fire("PLAYER_LOGOUT")
    local saved = character.syncLog
    local original = ns.Codec.encode(account)
    for _ = 1, 2 do
      ns, game = boot(account, character, false)
      assert.is_true(game.opened)
      assert.equals(4, #ns.Sim.members())
      assert.equals(5, #ns.core:rows())
      local compactSent = false
      local sendCompact = ns.core.link.sendCompact
      ns.core.link.sendCompact = function(...)
        compactSent = true
        return sendCompact(...)
      end
      game.advance(150)
      assert.is_true(compactSent)
      assert.is_true(ns.Sim.act(1, "ding"))
      assert(ns.core:setCrewChat("TestChat", ""))
      game.advance(5)
      assert.equals(original, ns.Codec.encode(account))
      game.fire("PLAYER_LOGOUT")
      assert.equals(saved, character.syncLog)
      assert.is_nil(game.prefix)
      assert.is_nil(game.joins)
      assert.same({}, game.whispers)
    end
    game.env.SlashCmdList.BFF("sim stop")
    assert.is_true(game.reload)
    ns, game = boot(account, character, false)
    assert.is_false(ns.Sim.isRunning())
    assert.equals(code, ns.core:crew().code)
    assert.equals(2, #ns.core:rows())
    assert.equals("BFF", game.prefix)
  end)

  it("fills the Crew card with /bffdev card, and sews it on when the week ends", function()
    local ns, game = boot({}, { devSim = {} }, false)
    local command = game.env.SlashCmdList.BFFDEV
    local function timesDone()
      local times = 0
      for _, square in ipairs(ns.core:crewCard().squares) do times = times + #square.by end
      return times
    end
    local before = timesDone()

    command("card")
    game.advance(5)
    assert.is_true(timesDone() > before)

    command("card finish")
    game.advance(5)
    local card = ns.core:crewCard()
    assert.is_true(card.isFinished)

    command("card week")
    game.advance(5)
    local after = ns.core:crewCard()
    assert.equal(card.week, after.week)
    assert.equal(0, after.count)
    assert.equal(1, #after.quilt)
    assert.is_true(after.quilt[1].isFinished)
  end)

  it("splits you from your Crew with /bffdev split, in your own record too", function()
    local account = {}
    local ns, game = boot(account, {}, true)
    game.env.SlashCmdList.BFFDEV("split")
    assert.is_nil(ns.core:crew())
    local code = assert(ns.core:startCrew("Me")).code
    game.env.SlashCmdList.BFFDEV("split")
    assert.equals(1, ns.core:crew().generation)
    local net = ns.FakeNet.new({ clock = game.env.GetServerTime() })
    local you = net:attach(ns.core)
    ns.ChannelLink.send = function(...) net:broadcast(you, ...) end
    ns.core:up()
    local anna = net:add("Anna"):login()
    anna:join(code)
    net:run(10)
    assert.equals(1, anna.core:crew().generation)
  end)

  it("can start a crowd without a Crew and returns to normal on a new login", function()
    local account, character = {}, {}
    local ns, game = boot(account, character, true)
    assert.is_nil(ns.core:crew())
    game.env.SlashCmdList.BFF("sim crowd")
    assert.is_true(game.reload)
    ns, game = boot(account, character, false)
    assert.is_true(game.opened)
    assert.equals(12, #ns.Sim.members())
    assert.equals(13, #ns.core:rows())
    ns = boot(account, character, true)
    assert.is_nil(ns.core:crew())
    assert.is_false(ns.Sim.isRunning())
  end)
end)
