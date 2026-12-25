local wow = require("tests.wow_stubs")

local function report(options)
  options = options or {}
  local game = wow()
  local env = game.env
  env.date = function(_, at) return at == 1700000000 and "2023-11-14 22:13:20" or "2026-11-11 20:31:05" end
  env.GetBuildInfo = function() return "1.16.0", "65000", "Nov 1 2026", 16001 end
  env.WOW_PROJECT_CAMELOT = 21
  env.WOW_PROJECT_ID = 21
  local ns = { VERSION = "v0.9.0" }
  game.load("Game/SyncLog.lua", ns)
  ns.syncLog = ns.SyncLog.new()
  ns.syncLog:add("20:30:00 1.000  link up (member list)")
  ns.syncLog:add("20:30:01 2.000  left the group, or it disbanded")
  ns.core = {
    crew = function()
      if options.crew == false then return nil end
      return options.crew or { code = "X", generation = 0, generationFrom = "saved", moves = 0 }
    end,
    rosterCounts = function() return { members = 2 } end,
    presenceReport = function(_, keys)
      options.askedKeys = keys
      return { members = options.members or {}, matches = options.matches or {} }
    end,
    diary = function() return {}, { zones = 12, milestones = 3, clears = 2, left = 1 } end,
    setting = function(_, key) return key == "diary" end,
    joinFailure = function() return options.failure end,
    elsewhere = function() return options.elsewhere or {} end,
    ruleset = function()
      return options.ruleset or {
        key = "mode:15:Alliance", recordId = 15, faction = "Alliance", serverId = "6939",
        serverIds = { "6939", "6944" }, name = "Normal", provisional = false,
      }
    end,
  }
  ns.ChannelLink = {
    FAILURE_REASONS = {
      wrongPassword = "wrong password", tooManyChannels = "too many channels",
      stuckChannel = "the game left BFF half in the channel",
    },
    SHORTEST_SHOWN_WAIT = 1,
    state = function() return options.link or { up = true, peers = 1, instance = "party", lockdown = true } end,
    peerList = function() return options.peerList or {} end,
  }
  game.load("UI/Report.lua", ns)
  return ns.Report.text()
end

describe("/bff report", function()
  it("holds the versions, Crew, link, instance and lockdown state, then the sync log oldest first", function()
    assert.equal(table.concat({
      "BFF report · 2026-11-11 20:31:05",
      "BFF v0.9.0",
      "Game 1.16.0 (build 65000) · interface 16001 · WoW: Forever: yes",
      "Ruleset: mode:15:Alliance · realm name: none · record ID: 15 · faction: Alliance · name: Normal",
      "Server ID: 6939 · seen: 6939, 6944 · provisional: no",
      "Ruleset repair this session: none",
      "Crew: yes · other Members known: 2 · peers in the channel: 1",
      "Link: up · ChatThrottleLib: none over 1 s",
      "Last join failure: none since the last join",
      "Channel generation: 0 (saved) · moves this session: 0",
      "In an instance: party · chat messaging lockdown: yes",
      "Diary: on · zones: 12 · milestones: 3 · clears: 2 · Members who left: 1",
      "Peers in the channel: none",
      "Other Members: none",
      "",
      "Sync log, oldest first (2 lines):",
      "20:30:00 1.000  link up (member list)",
      "20:30:01 2.000  left the group, or it disbanded",
    }, "\n"), report())
  end)

  it("says why the link is down", function()
    local text = report({ crew = false, link = { up = false, reason = "no Crew", peers = 0 } })
    assert.truthy(text:find("Crew: no · other Members known: 0 · peers in the channel: 0", 1, true))
    assert.truthy(text:find("Link: down (no Crew)", 1, true))
  end)

  it("gives the slowest message through ChatThrottleLib next to the link, or none over 1 s", function()
    local text = report({ link = { up = true, peers = 1, slowestMessage = 4.34 } })
    assert.truthy(text:find("Link: up · ChatThrottleLib: slowest message 4.3 s\n", 1, true))
    text = report({ link = { up = false, reason = "lockdown", peers = 1, slowestMessage = 0.6 } })
    assert.truthy(text:find("Link: down (lockdown) · ChatThrottleLib: none over 1 s\n", 1, true))
  end)

  it("gives the last join failure, which Core keeps until a join succeeds", function()
    local text = report({
      link = { up = false, reason = "wrong password", peers = 0 },
      failure = { kind = "wrongPassword", at = 1700000000 },
    })
    assert.truthy(text:find("Link: down (wrong password)", 1, true))
    assert.truthy(text:find("Last join failure: wrong password at 2023-11-14 22:13:20", 1, true))
  end)

  it("gives the channel generation, where it came from, and the moves this session", function()
    local text = report({ crew = { code = "X", generation = 3, generationFrom = "Ann's record", moves = 2 } })
    assert.truthy(text:find("Channel generation: 3 (Ann's record) · moves this session: 2", 1, true))
    assert.truthy(report({ crew = false }):find("Channel generation: none (no Crew)", 1, true))
  end)

  it("gives the Ruleset BFF thinks it's on, whether its Crew is provisional, and a repair this session", function()
    local text = report({ ruleset = {
      key = "mode:20:Horde", recordId = 20, faction = "Horde", serverId = "6939", serverIds = { "6939" },
      provisional = true, repair = "mode:15:Horde moved to mode:20:Horde (by server ID)",
    } })
    assert.truthy(text:find("Ruleset: mode:20:Horde · realm name: none · record ID: 20 · faction: Horde · name: none",
      1, true))
    assert.truthy(text:find("Server ID: 6939 · seen: 6939 · provisional: yes", 1, true))
    assert.truthy(text:find("Ruleset repair this session: mode:15:Horde moved to mode:20:Horde (by server ID)", 1, true))
  end)

  it("says none for the facts the game didn't give", function()
    local text = report({ ruleset = { key = "default", serverIds = {}, provisional = false } })
    assert.truthy(text:find("Ruleset: default · realm name: none · record ID: none · faction: none · name: none",
      1, true))
    assert.truthy(text:find("Server ID: none · seen: none · provisional: no", 1, true))
  end)

  it("without a Crew, says whether a Crew from before Rulesets waits unplaced, and the no-Crew card", function()
    local ruleset = { key = "mode:15:Alliance", serverId = "6855", serverIds = { "6855" }, provisional = false,
      unplacedCrew = true }
    local text = report({ crew = false, ruleset = ruleset, elsewhere = { ask = "Is this where your Crew is?" } })
    assert.truthy(text:find("Crew: no · other Members known: 0 · peers in the channel: 1\n"
      .. "Crew from before Rulesets waiting unplaced: yes\n"
      .. "No-Crew card ask: Is this where your Crew is?\nLink: up", 1, true))
    ruleset.unplacedCrew = false
    text = report({ crew = false, ruleset = ruleset, elsewhere = { hint = "Your Crew is on PvP.", offer = "Bring it." } })
    assert.truthy(text:find("Crew from before Rulesets waiting unplaced: no\n"
      .. "No-Crew card hint: Your Crew is on PvP.\nNo-Crew card offer: Bring it.\nLink:", 1, true))
    text = report({ crew = false, ruleset = ruleset })
    assert.truthy(text:find("No-Crew card: none\nLink:", 1, true))
    assert.falsy(report():find("No-Crew card", 1, true))
  end)

  it("gives the realm name on a game that has realms", function()
    local text = report({ ruleset = {
      key = "realm:Stormrage:Horde", realmName = "Stormrage", faction = "Horde", serverId = "1084",
      serverIds = { "1084" }, provisional = false,
    } })
    assert.truthy(text:find("Ruleset: realm:Stormrage:Horde · realm name: Stormrage · record ID: none", 1, true))
  end)

  it("lists each peer with every Member it matches, and each Member with what BFF knows of their presence", function()
    local options = {
      peerList = {
        { name = "Ann Smith", key = "ann smith", found = "member list", heardAgo = 3 },
        { name = "Zed", key = "zed", found = "joined the channel", unanswered = 220, silent = true, retryIn = 260 },
      },
      matches = {
        ["ann smith"] = { { id = "ann00000", name = "Ann" }, { id = "ann00001", name = "Ann" } },
        zed = {},
      },
      members = {
        { id = "ann00000", name = "Ann", state = "online", heardAgo = 3, inChannel = true,
          channelNames = { "ann", "ann smith" }, recordAge = 75 },
        { id = "bob00000", name = "Bob", state = "offline", inChannel = false,
          channelNames = { "bob", "bob stone" }, recordAge = 3 * 60 * 60 + 5, via = "Ann",
          shownAs = { id = "bob00001", state = "online" } },
      },
    }
    local text = report(options)
    assert.same({ "ann smith", "zed" }, options.askedKeys)
    local function line(start)
      return text:match("\n(  " .. start .. "[^\n]*)")
    end
    local ann, zed = line("Ann Smith"), line("Zed")
    assert.truthy(ann:find("ann smith", 1, true) and ann:find("3 s", 1, true))
    assert.truthy(ann:find("Ann (ann00000), Ann (ann00001)", 1, true))
    assert.truthy(zed:find("220 s", 1, true) and zed:find("retry in 260 s", 1, true) and zed:find("Member: none", 1, true))
    local bob = line("Bob")
    assert.truthy(bob:find("bob00000", 1, true) and bob:find("offline", 1, true) and bob:find("3 h", 1, true))
    assert.truthy(bob:find("bob, bob stone", 1, true) and bob:find("via Ann", 1, true))
    assert.truthy(bob:find("bob00001: online", 1, true))
    assert.falsy(line("Ann %(ann00000%)"):find("via", 1, true))
  end)
end)
