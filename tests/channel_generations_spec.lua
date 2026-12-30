local load = require("tests.load")

local function newDeps(db)
  local deps = {
    sent = {},
    events = {},
    db = db or {},
    clock = 1000,
    random = math.random,
    initialLogin = true,
    maxLevel = 60,
  }
  deps.now = function() return deps.clock end
  deps.link = { send = function(message) deps.sent[#deps.sent + 1] = message end }
  deps.listener = function(...) deps.events[#deps.events + 1] = { ... } end
  return deps
end

local function countEvents(deps, name, arg)
  local n = 0
  for _, e in ipairs(deps.events) do
    if e[1] == name and (arg == nil or e[2] == arg) then n = n + 1 end
  end
  return n
end

local function record(id, version, fields)
  local result = { id = id, version = version, displayName = id, characters = {} }
  for k, v in pairs(fields or {}) do result[k] = v end
  return result
end

local function sentOwn(ns, deps)
  for i = #deps.sent, 1, -1 do
    local decoded = ns.Codec.decode(deps.sent[i])
    for _, sent in ipairs(type(decoded) == "table" and decoded.records or {}) do
      if sent.id == decoded.from then return sent end
    end
  end
  return nil
end

local function receive(ns, core, from, records)
  core:received(ns.Codec.encode({ type = "DATA", from = from, records = records }), from)
end

describe("Channel generations", function()
  it("start at generation 0, the channel a Crew always had", function()
    local ns = load()
    local deps = newDeps()
    local core = ns.Core.new(deps)
    core:up()
    local crew = core:startCrew("Stian")
    local channel, password = ns.CrewCode.channel(crew.code)
    assert.equal(0, crew.generation)
    assert.equal(channel, crew.channel)
    assert.equal(password, crew.password)
    assert.is_table(sentOwn(ns, deps))
    assert.is_nil(sentOwn(ns, deps).generation)
  end)

  it("name generation N from the code and N, with the generation 0 password", function()
    local CrewCode = load().CrewCode
    local zero, password = CrewCode.channel("K3F9-A2QX", 0)
    local one, onePassword = CrewCode.channel("K3F9-A2QX", 1)
    local two = CrewCode.channel("K3F9-A2QX", 2)
    assert.equal(CrewCode.channel("K3F9-A2QX"), zero)
    assert.equal(one, (CrewCode.channel("K3F9-A2QX#1")))
    assert.are_not.equal(zero, one)
    assert.are_not.equal(one, two)
    assert.equal(password, onePassword)
    assert.matches("^BFF[0-9A-Z]+$", one)
    assert.equal(10, #one)
  end)

  it("step up one when the game breaks the channel, saved and written into your own record", function()
    local ns = load()
    local db = {}
    local deps = newDeps(db)
    local core = ns.Core.new(deps)
    local code = core:startCrew("Stian").code
    core:up()
    deps.sent = {}

    core:channelBroken()
    local crew = core:crew()
    assert.equal(1, crew.generation)
    assert.equal(ns.CrewCode.channel(code, 1), crew.channel)
    assert.equal(1, crew.moves)
    assert.equal("moved this session", crew.generationFrom)
    assert.equal(2, countEvents(deps, "crewChanged"))
    core:tick()
    assert.equal(1, sentOwn(ns, deps).generation)

    local again = ns.Core.new(newDeps(db))
    assert.equal(1, again:crew().generation)
    assert.equal("saved", again:crew().generationFrom)
  end)

  it("stop after 5 steps in a session, say so once, and try again from the next login", function()
    local ns = load()
    local db = {}
    local deps = newDeps(db)
    local core = ns.Core.new(deps)
    core:startCrew("Stian")
    for _ = 1, 5 do core:channelBroken() end
    assert.equal(5, core:crew().generation)
    assert.is_false(core:crew().capped)

    core:channelBroken()
    core:channelBroken()
    local crew = core:crew()
    assert.equal(5, crew.generation)
    assert.is_true(crew.capped)
    assert.equal("The game won't let BFF into any channel for your Crew. Try again later.", crew.status)
    assert.is_true(crew.waiting)
    assert.equal(6, countEvents(deps, "crewChanged"))
    assert.equal(1, countEvents(deps, "notice", "noChannel"))

    local reloaded = ns.Core.new((function()
      local d = newDeps(db)
      d.initialLogin = false
      return d
    end)())
    reloaded:channelBroken()
    assert.equal(5, reloaded:crew().generation)

    local deps2 = newDeps(db)
    local nextLogin = ns.Core.new(deps2)
    assert.equal(0, nextLogin:crew().moves)
    assert.is_false(nextLogin:crew().capped)
    nextLogin:channelBroken()
    assert.equal(6, nextLogin:crew().generation)
  end)

  it("keep counting moves across leaving and rejoining, and say it once across a reload", function()
    local ns = load()
    local db = {}
    local deps = newDeps(db)
    local core = ns.Core.new(deps)
    local code = core:startCrew("Stian").code
    for _ = 1, 5 do core:channelBroken() end
    core:leaveCrew()
    core:up()
    core:joinCrew(code)
    assert.equal(5, core:crew().moves)
    core:channelBroken()
    assert.is_true(core:crew().capped)

    local reloadDeps = newDeps(db)
    reloadDeps.initialLogin = false
    local reloaded = ns.Core.new(reloadDeps)
    reloaded:channelBroken()
    assert.is_true(reloaded:crew().capped)
    assert.equal(1, countEvents(deps, "notice", "noChannel"))
    assert.equal(0, countEvents(reloadDeps, "notice", "noChannel"))
  end)

  it("finish a leave started once capped, since the link won't come up", function()
    local deps = newDeps()
    local core = load().Core.new(deps)
    core:startCrew("Stian")
    for _ = 1, 6 do core:channelBroken() end
    core:leaveCrew()
    assert.is_nil(core:crew())
    assert.same({ "notice", "leftCrew" }, { unpack(deps.events[#deps.events], 1, 2) })
  end)

  it("finish a waiting leave at the cap, since the link won't come up", function()
    local deps = newDeps()
    local core = load().Core.new(deps)
    core:startCrew("Stian")
    for _ = 1, 5 do core:channelBroken() end
    core:leaveCrew()
    core:channelBroken()
    assert.is_nil(core:crew())
    assert.same({ "notice", "leftCrew" }, { unpack(deps.events[#deps.events], 1, 2) })
  end)

  it("join the highest generation in a current Member's record, and never go down", function()
    local ns = load()
    local deps = newDeps()
    local core = ns.Core.new(deps)
    local code = core:startCrew("Stian").code

    receive(ns, core, "ann", { record("ann", 2000, { generation = 2 }) })
    local crew = core:crew()
    assert.equal(2, crew.generation)
    assert.equal(ns.CrewCode.channel(code, 2), crew.channel)
    assert.equal("ann's record", crew.generationFrom)
    assert.equal(0, crew.moves)
    assert.equal(2, countEvents(deps, "crewChanged"))

    receive(ns, core, "bob", { record("bob", 2000, { generation = 1 }) })
    assert.equal(2, core:crew().generation)
    assert.equal(2, countEvents(deps, "crewChanged"))
  end)

  it("join a Crew's current generation at login from a record received earlier", function()
    local ns = load()
    local db = {}
    local core = ns.Core.new(newDeps(db))
    core:startCrew("Stian")
    core.db.records.ann = record("ann", 2000, { generation = 3 })

    local deps = newDeps(db)
    local again = ns.Core.new(deps)
    assert.equal(3, again:crew().generation)
    assert.equal("ann's record", again:crew().generationFrom)
    assert.equal(0, countEvents(deps, "crewChanged"))
  end)

  it("never take a generation from a left or Removed Member", function()
    local ns = load()
    local core = ns.Core.new(newDeps())
    core:startCrew("Stian")
    receive(ns, core, "ann", { record("ann", 2000, { generation = 4, left = true }) })
    assert.equal(0, core:crew().generation)

    receive(ns, core, "bob", { record("bob", 2000) })
    assert.is_true(core:removeMember("bob"))
    receive(ns, core, "cat", { record("bob", 3000, { generation = 4 }) })
    assert.equal(0, core:crew().generation)

    local db = {}
    local first = ns.Core.new(newDeps(db))
    first:startCrew("Stian")
    first.db.records.ann = record("ann", 2000, { generation = 4, left = true })
    assert.equal(0, ns.Core.new(newDeps(db)):crew().generation)
  end)

  it("reject a record whose generation isn't a whole number from 0", function()
    local ns = load()
    local core = ns.Core.new(newDeps())
    core:startCrew("Stian")
    receive(ns, core, "ann", { record("ann", 2000, { generation = 1.5 }) })
    receive(ns, core, "bob", { record("bob", 2000, { generation = -1 }) })
    receive(ns, core, "cat", { record("cat", 2000, { generation = "2" }) })
    assert.equal(0, core:crew().generation)
    assert.is_true(core:crew().alone)
  end)

  it("bring two Members together when only one of them can't use the channel", function()
    local ns = load()
    local net = ns.FakeNet.new({ channels = true })
    local ann = net:add("Ann"):login()
    local bob = net:add("Bob"):login()
    local code = ann:join()
    bob:join(code)
    net:run(20)
    assert.is_table(ann:rowFor(bob))
    assert.is_table(bob:rowFor(ann))

    bob.core:channelBroken()
    net:run(1)
    assert.are_not.equal(ann.core:crew().channel, bob.core:crew().channel)

    net.sees = function(from, to) return from == "Ann" and to == "Bob" end
    net:run(180)

    assert.equal(1, ann.core:crew().generation)
    assert.equal(1, bob.core:crew().generation)
    assert.equal(ann.core:crew().channel, bob.core:crew().channel)
    assert.is_true(ann:rowFor(bob).online)
    assert.is_true(bob:rowFor(ann).online)
  end)

  describe("searching ahead", function()
    local ANN_GONE = 15 * 60

    local function searchingCore(search)
      local ns = load()
      local deps = newDeps()
      deps.link.search = search
      local core = ns.Core.new(deps)
      local code = core:startCrew("Stian").code
      receive(ns, core, "ann", { record("ann", 2000, { characters = { g1 = { guid = "g1", name = "Ann", lastName = "Smith", level = 10, lastPlayed = 1000 } } }) })
      return ns, core, deps, code
    end

    local function answering(found, why)
      return function(_, done) done(found, why) return true end
    end

    it("ask the link about the next 5 generations, each with its channel and password", function()
      local asked
      local ns, core, _, code = searchingCore(function(channels) asked = channels return true end)
      receive(ns, core, "bob", { record("bob", 2000, { generation = 2 }) })
      assert.is_true(core:searchAhead())
      assert.equal(5, #asked)
      for i, at in ipairs(asked) do
        local channel, password = ns.CrewCode.channel(code, 2 + i)
        assert.same({ generation = 2 + i, channel = channel, password = password }, at)
      end
    end)

    it("move to the generation where the link found a Member's Character, and say so", function()
      local ns, core, deps, code = searchingCore(answering({ generation = 3, names = { "Ann Smith" } }))
      core:up()
      assert.is_true(core:searchAhead())
      local crew = core:crew()
      assert.equal(3, crew.generation)
      assert.equal(ns.CrewCode.channel(code, 3), crew.channel)
      assert.equal("found the Crew there", crew.generationFrom)
      assert.equal(0, crew.moves)
      core:tick()
      assert.equal(3, sentOwn(ns, deps).generation)
      assert.equal(1, countEvents(deps, "notice", "crewFound"))
      assert.equal(2, countEvents(deps, "crewChanged"))
    end)

    it("stay put when only players outside the Crew are there", function()
      local _, core, deps = searchingCore(answering({ generation = 1, names = { "Atm Moochine" } }))
      assert.is_true(core:searchAhead())
      assert.equal(0, core:crew().generation)
      assert.equal(1, countEvents(deps, "notice", "searchStrangers"))
      assert.equal(1, countEvents(deps, "crewChanged"))
    end)

    it("say what stopped the search, and nothing when the Crew changed under it", function()
      for why, notice in pairs({
        empty = "crewNotFound", strangers = "searchStrangers", broken = "searchBroken",
        noAnswer = "searchNoAnswer", lockdown = "searchLockdown",
      }) do
        local _, core, deps = searchingCore(answering(nil, why))
        deps.clock = deps.clock + ANN_GONE
        assert.is_true(core:searchAhead())
        assert.equal(0, core:crew().generation)
        assert.equal(1, countEvents(deps, "notice", notice))
      end
      local _, core, deps = searchingCore(answering(nil, "cancelled"))
      core:searchAhead()
      assert.equal(0, countEvents(deps, "notice"))
    end)

    it("suggest a friend searches when the channels after a later generation are empty", function()
      local ns, core, deps = searchingCore(answering(nil, "empty"))
      receive(ns, core, "bob", { record("bob", 2000, { generation = 1 }) })
      deps.clock = deps.clock + ANN_GONE
      assert.is_true(core:searchAhead())
      assert.equal(1, core:crew().generation)
      assert.equal(1, countEvents(deps, "notice", "crewMayBeBehind"))
      assert.equal(0, countEvents(deps, "notice", "crewNotFound"))
    end)

    it("stop Find them and ignore a late result while leaving the Crew", function()
      local finish, keepSearching
      local _, core, deps = searchingCore(function(_, done, wanted)
        finish, keepSearching = done, wanted
        return true
      end)
      assert.is_true(core:searchAhead())
      assert.is_true(keepSearching())
      core:leaveCrew()
      assert.is_true(core:crew().leaving)
      assert.is_false(keepSearching())
      finish({ generation = 2, names = { "Ann" } })
      assert.equal(0, core:crew().generation)
      assert.equal(0, countEvents(deps, "notice"))
    end)

    it("never go down to a generation found after the Crew moved past it", function()
      local finish
      local ns, core = searchingCore(function(_, done) finish = done return true end)
      assert.is_true(core:searchAhead())
      receive(ns, core, "bob", { record("bob", 2000, { generation = 4 }) })
      finish({ generation = 2, names = { "Ann" } })
      assert.equal(4, core:crew().generation)
    end)

    it("refuse in messaging lockdown, without a Crew, and when the link won't start", function()
      local ns = load()
      local deps = newDeps()
      local refusal
      deps.link.search = function() return refusal == nil, refusal end
      local locked = false
      deps.lockdown = function() return locked end
      local core = ns.Core.new(deps)
      assert.same({ false, "noCrew" }, { core:searchAhead() })
      core:startCrew("Stian")
      locked = true
      assert.same({ false, "searchLockdown" }, { core:searchAhead() })
      locked = false
      assert.is_true(core:searchAhead())
      for given, reason in pairs({ searching = "alreadySearching", settling = "searchSettling", lockdown = "searchLockdown" }) do
        refusal = given
        assert.same({ false, reason }, { core:searchAhead() })
      end
    end)

    it("bring back a Member who was away while the rest of the Crew moved channel", function()
      local ns = load()
      local net = ns.FakeNet.new({ channels = true })
      local ann = net:add("Ann"):login()
      local bob = net:add("Bob"):login()
      local cat = net:add("Cat"):login()
      local code = ann:join()
      bob:join(code)
      cat:join(code)
      net:run(30)
      cat:logout()
      net:run(30)
      bob.core:channelBroken()
      net.sees = function(from, to) return from == "Ann" and to == "Bob" end
      net:run(180)
      net.sees = nil
      cat:login()
      net:run(300)
      assert.equal(0, cat.core:crew().generation)
      assert.is_false(cat:rowFor(ann).online)
      assert.is_false(ann:rowFor(cat).online)

      assert.is_true(cat.core:searchAhead())
      net:run(60)
      assert.equal(1, cat.core:crew().generation)
      assert.is_true(cat:rowFor(ann).online)
      assert.is_true(ann:rowFor(cat).online)
    end)

    it("stop Find them after five empty channels even when a Member is in the sixth", function()
      local ns = load()
      local net = ns.FakeNet.new({ channels = true })
      local ann = net:add("Ann"):login()
      local cat = net:add("Cat"):login()
      cat:join(ann:join())
      net:run(30)
      cat:logout()
      for _ = 1, 5 do
        ann.core:channelBroken()
        net:run(5)
      end
      ann:logout():login()
      ann.core:channelBroken()
      net:run(5)
      assert.equal(6, ann.core:crew().generation)
      cat:login()
      net:run(30)
      assert.is_true(cat.core:searchAhead())
      net:run(60)
      assert.equal(0, cat.core:crew().generation)
      assert.equal(1, cat:count("notice", "crewNotFound"))
    end)

    it("find a known Member beyond an empty channel with one press of Find them", function()
      local ns = load()
      local net = ns.FakeNet.new({ channels = true })
      local ann = net:add("Ann"):login()
      local cat = net:add("Cat"):login()
      local code = ann:join()
      cat:join(code)
      net:run(30)
      cat:logout()
      ann.core:channelBroken()
      net:run(5)
      ann.core:channelBroken()
      net:run(5)
      cat:login()
      net:run(30)
      assert.is_true(cat.core:searchAhead())
      net:run(60)
      assert.equal(2, cat.core:crew().generation)
      assert.is_true(cat:rowFor(ann).online)
      assert.equal(1, cat:count("notice", "crewFound"))
      assert.equal(0, cat:count("notice", "crewNotFound"))
    end)
  end)

  describe("a fresh join", function()
    local function searchDeps(db)
      local deps = newDeps(db)
      deps.searches = {}
      deps.link.search = function(channels, done, keepSearching)
        deps.searches[#deps.searches + 1] = { channels = channels, done = done, keepSearching = keepSearching }
        if deps.refusal then return false, deps.refusal end
        return true
      end
      return deps
    end

    local function joiningCore(db)
      local ns = load()
      local deps = searchDeps(db)
      local code = ns.Core.new(newDeps()):startCrew("Ann").code
      local core = ns.Core.new(deps)
      assert.is_table(core:joinCrew(code, "Dan"))
      return ns, core, deps, code
    end

    local function wait(deps, core, seconds)
      for _ = 1, seconds do
        deps.clock = deps.clock + 1
        core:tick()
      end
    end

    it("search ahead once by itself when no Member is heard from after the link comes up", function()
      local _, core, deps = joiningCore()
      wait(deps, core, 60)
      assert.equal(0, #deps.searches)
      core:up()
      wait(deps, core, 14)
      assert.equal(0, #deps.searches)
      wait(deps, core, 1)
      assert.equal(1, #deps.searches)
      assert.equal(1, deps.searches[1].channels[1].generation)
      wait(deps, core, 300)
      assert.equal(1, #deps.searches)
    end)

    it("start the wait again when the link goes down", function()
      local _, core, deps = joiningCore()
      core:up()
      wait(deps, core, 10)
      core:down()
      core:up()
      wait(deps, core, 14)
      assert.equal(0, #deps.searches)
      wait(deps, core, 1)
      assert.equal(1, #deps.searches)
    end)

    it("try again after the link refused the search", function()
      local _, core, deps = joiningCore()
      deps.refusal = "searching"
      core:up()
      wait(deps, core, 15)
      assert.equal(1, #deps.searches)
      deps.refusal = nil
      wait(deps, core, 15)
      assert.equal(2, #deps.searches)
      wait(deps, core, 300)
      assert.equal(2, #deps.searches)
    end)

    it("try again after the search was cancelled", function()
      local _, core, deps = joiningCore()
      core:up()
      wait(deps, core, 15)
      deps.searches[1].done(nil, "cancelled")
      wait(deps, core, 15)
      assert.equal(2, #deps.searches)
    end)

    it("retry an interrupted search only after another 15 seconds with the link up", function()
      for _, why in ipairs({ "lockdown", "cancelled" }) do
        local _, core, deps = joiningCore()
        core:up()
        wait(deps, core, 15)
        core:down()
        deps.searches[1].done(nil, why)
        wait(deps, core, 30)
        core:up()
        wait(deps, core, 14)
        assert.equal(1, #deps.searches)
        wait(deps, core, 1)
        assert.equal(2, #deps.searches)
        deps.searches[2].done(nil, "empty")
        wait(deps, core, 300)
        assert.equal(2, #deps.searches)
        assert.equal(0, countEvents(deps, "notice"))
      end
    end)

    it("not search when a Member answers in the channel it joined", function()
      local ns, core, deps = joiningCore()
      core:up()
      wait(deps, core, 5)
      receive(ns, core, "ann", { record("ann", 2000) })
      wait(deps, core, 300)
      assert.equal(0, #deps.searches)
    end)

    it("still search, and take anyone it finds, when it has only heard from a Member who left", function()
      local ns, core, deps = joiningCore()
      core:up()
      receive(ns, core, "ann", { record("ann", 2000, { left = true }) })
      wait(deps, core, 15)
      assert.equal(1, #deps.searches)
      deps.searches[1].done({ generation = 1, names = { "Bob Smith" } })
      assert.equal(1, core:crew().generation)
    end)

    it("not search after starting a Crew, or rejoining one where it knows a Member", function()
      local ns, core, deps = joiningCore()
      core:startCrew("Dan")
      core:up()
      wait(deps, core, 300)
      assert.equal(0, #deps.searches)
      local code = core:crew().code
      receive(ns, core, "ann", { record("ann", 2000) })
      core:leaveCrew()
      core:joinCrew(code, "Dan")
      core:up()
      wait(deps, core, 300)
      assert.equal(0, #deps.searches)
    end)

    it("search after leaving and rejoining before hearing anyone", function()
      local _, core, deps, code = joiningCore()
      core:up()
      core:leaveCrew()
      assert.is_nil(core:crew())
      core:joinCrew(code, "Dan")
      core:up()
      wait(deps, core, 15)
      assert.equal(1, #deps.searches)
    end)

    it("move to the first generation where anyone answers, and say so", function()
      local _, core, deps = joiningCore()
      core:up()
      wait(deps, core, 15)
      deps.searches[1].done({ generation = 1, names = { "Ann Smith" } })
      assert.equal(1, core:crew().generation)
      assert.equal(1, countEvents(deps, "notice", "crewFound"))
    end)

    it("stay put and say nothing when no one is found", function()
      local _, core, deps = joiningCore()
      core:up()
      wait(deps, core, 15)
      deps.searches[1].done(nil, "empty")
      assert.equal(0, core:crew().generation)
      assert.equal(0, countEvents(deps, "notice"))
    end)

    it("search again at the next login while it still knows no one", function()
      local db = {}
      local ns, core, deps = joiningCore(db)
      core:up()
      wait(deps, core, 30)
      assert.equal(1, #deps.searches)
      core = ns.Core.new(deps)
      core:up()
      wait(deps, core, 30)
      assert.equal(2, #deps.searches)
    end)

    it("search on upgrade for a join saved before automatic searches", function()
      local ns = load()
      local code = ns.Core.new(newDeps()):startCrew("Ann").code
      local deps = searchDeps({
        crews = { dan = { ruleset = "default", memberId = "dan", crew = { code = code, joined = true } } },
        rulesets = { default = { crews = { "dan" } } },
      })
      local core = ns.Core.new(deps)
      core:up()
      wait(deps, core, 15)
      assert.equal(1, #deps.searches)
      deps.searches[1].done({ generation = 3, names = { "Ann Smith" } })
      assert.equal(3, core:crew().generation)
    end)

    it("leave previously synced joins and Crew creators alone on upgrade", function()
      local ns = load()
      local code = ns.Core.new(newDeps()):startCrew("Ann").code
      for _, slot in ipairs({
        { crew = { code = code, joined = true }, syncedAt = 900 },
        { crew = { code = code } },
      }) do
        slot.ruleset = "default"
        local deps = searchDeps({ crews = { dan = slot }, rulesets = { default = { crews = { "dan" } } } })
        local core = ns.Core.new(deps)
        core:up()
        wait(deps, core, 30)
        assert.equal(0, #deps.searches)
      end
    end)

    it("ignore a search result if a current Member answered in the meantime", function()
      local ns, core, deps = joiningCore()
      core:up()
      wait(deps, core, 15)
      assert.is_true(deps.searches[1].keepSearching())
      receive(ns, core, "ann", { record("ann", 2000) })
      assert.is_falsy(deps.searches[1].keepSearching())
      deps.searches[1].done({ generation = 2, names = { "Bob" } })
      assert.equal(0, core:crew().generation)
      assert.equal(0, countEvents(deps, "notice"))
    end)

    it("never follow a Removed Member on rejoin or through Find them", function()
      local ns, core, deps, code = joiningCore()
      core:up()
      receive(ns, core, "ann", { record("ann", 2000) })
      assert.is_true(core:removeMember("ann"))
      core:leaveCrew()
      core:joinCrew(code, "Dan")
      core:up()
      wait(deps, core, 30)
      assert.equal(0, #deps.searches)
      assert.is_true(core:searchAhead())
      deps.searches[1].done({ generation = 1, names = { "Ann" } })
      assert.equal(0, core:crew().generation)
      assert.equal(1, countEvents(deps, "notice", "searchStrangers"))
    end)

    it("find the Crew after lockdown interrupts the first search", function()
      local ns = load()
      local net = ns.FakeNet.new({ channels = true })
      local ann = net:add("Ann"):login()
      local code = ann:join()
      ann.core:channelBroken()
      net:run(5)
      ann.core:channelBroken()
      net:run(5)
      local dan = net:add("Dan"):login()
      dan:join(code)
      net:run(15)
      dan:lockdown(true)
      net:run(30)
      assert.equal(0, dan.core:crew().generation)
      dan:lockdown(false)
      net:run(14)
      assert.equal(0, dan.core:crew().generation)
      net:run(30)
      assert.equal(2, dan.core:crew().generation)
      assert.is_true(dan:rowFor(ann).online)
      assert.equal(1, dan:count("notice", "crewFound"))
    end)

    it("skip empty and broken channels up to the fifth generation, but never visit the sixth", function()
      for _, generation in ipairs({ 5, 6 }) do
        local ns = load()
        local net = ns.FakeNet.new({ channels = true })
        local ann = net:add("Ann"):login()
        local code = ann:join()
        for step = 1, generation do
          if step == 6 then ann:logout():login() end
          ann.core:channelBroken()
          net:run(5)
        end
        assert.equal(generation, ann.core:crew().generation)
        net.broken[ns.CrewCode.channel(code, 2)] = true
        local dan = net:add("Dan"):login()
        dan:join(code)
        net:run(60)
        if generation == 5 then
          assert.equal(5, dan.core:crew().generation)
          assert.is_true(dan:rowFor(ann).online)
          assert.equal(1, dan:count("notice", "crewFound"))
        else
          assert.equal(0, dan.core:crew().generation)
          assert.equal(0, dan:count("notice"))
        end
      end
    end)

    it("find the Crew that moved channel, joining with no saved data (#464)", function()
      local ns = load()
      local net = ns.FakeNet.new({ channels = true })
      local ann = net:add("Ann"):login()
      local bob = net:add("Bob"):login()
      local code = ann:join()
      bob:join(code)
      net:run(30)
      ann.core:channelBroken()
      bob.core:channelBroken()
      net:run(30)
      assert.equal(1, bob.core:crew().generation)

      local dan = net:add("Dan"):login()
      dan:join(code)
      net:run(60)
      assert.equal(1, dan.core:crew().generation)
      assert.is_true(dan:rowFor(ann).online)
      assert.is_true(ann:rowFor(dan).online)
      assert.equal(1, dan:count("notice", "crewFound"))
    end)
  end)
end)
