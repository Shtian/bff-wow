local function loadProbe()
  local ns = {}
  assert(loadfile("Dev/MemProbe.lua"))("BFF", ns)
  return ns.MemProbe
end

local function heap()
  local state = { kb = 0 }
  function state.count() return state.kb end
  function state.allocate(kb) state.kb = state.kb + kb end
  function state.collect(kb) state.kb = state.kb - kb end
  return state
end

local function rowNamed(rows, label)
  for _, row in ipairs(rows) do
    if row.label == label then return row end
  end
end

describe("MemProbe sampler", function()
  local MemProbe, memory, modules

  before_each(function()
    MemProbe = loadProbe()
    memory = heap()
    modules = {
      Roster = {},
      Professions = {},
    }
    function modules.Professions.describe()
      memory.allocate(2)
      return "described"
    end
    function modules.Roster.rows(count)
      memory.allocate(10)
      for _ = 1, count do modules.Professions.describe() end
      return "rows"
    end
  end)

  it("splits a function's own allocation from its wrapped callees'", function()
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules(modules)

    assert.equal("rows", modules.Roster.rows(3))

    local rows = sampler:rows()
    local roster, describe = rowNamed(rows, "Roster.rows"), rowNamed(rows, "Professions.describe")
    assert.same({ 10, 16, 1 }, { roster.own, roster.total, roster.calls })
    assert.same({ 6, 6, 3 }, { describe.own, describe.total, describe.calls })
    assert.equal("Roster.rows", rows[1].label)
  end)

  it("puts the original functions back", function()
    local original = modules.Roster.rows
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules(modules)
    assert.are_not.equal(original, modules.Roster.rows)

    sampler:unwrap()

    assert.equal(original, modules.Roster.rows)
  end)

  it("counts a recursive function's inclusive allocation once", function()
    local Tree = {}
    function Tree.walk(depth)
      memory.allocate(1)
      if depth > 1 then Tree.walk(depth - 1) end
    end
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules({ Tree = Tree })

    Tree.walk(3)

    local walk = rowNamed(sampler:rows(), "Tree.walk")
    assert.same({ 3, 3, 3 }, { walk.own, walk.total, walk.calls })
  end)

  it("lets errors through untouched and keeps counting afterwards", function()
    local Broken = {}
    function Broken.fail()
      memory.allocate(4)
      error("broken on purpose")
    end
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules({ Broken = Broken, Roster = modules.Roster, Professions = modules.Professions })

    local ok, message = pcall(Broken.fail)
    modules.Roster.rows(1)

    assert.is_false(ok)
    assert.matches("broken on purpose", message)
    local roster = rowNamed(sampler:rows(), "Roster.rows")
    assert.same({ 10, 12, 1 }, { roster.own, roster.total, roster.calls })
  end)

  it("keeps counting a function's inclusive allocation after it threw to the top", function()
    local Flaky = { broken = true }
    function Flaky.run()
      memory.allocate(1)
      modules.Professions.describe()
      if Flaky.broken then error("broken on purpose") end
    end
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules({ Flaky = Flaky, Professions = modules.Professions })

    assert.is_false(pcall(Flaky.run))
    sampler:resync()
    Flaky.broken = false
    Flaky.run()

    local run = rowNamed(sampler:rows(), "Flaky.run")
    assert.same({ 1, 3, 1 }, { run.own, run.total, run.calls })
    assert.equal(2, rowNamed(sampler:rows(), "Professions.describe").calls)
  end)

  it("leaves out instances, the dev tools and functions nobody called", function()
    local sampler = MemProbe.sampler(memory.count)
    local core = { tick = function() end }
    local Sim = { start = function() end }
    sampler:wrapModules({ core = core, Sim = Sim, Roster = modules.Roster, Professions = modules.Professions })

    modules.Professions.describe()

    local rows = sampler:rows()
    assert.equal(1, #rows)
    assert.equal("Professions.describe", rows[1].label)
    assert.is_function(core.tick)
    sampler:unwrap()
  end)

  it("leaves out a call a GC step landed in, and the calls around it", function()
    function modules.Professions.describe()
      memory.allocate(2)
      memory.collect(5)
    end
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules(modules)

    modules.Roster.rows(1)

    local rows = sampler:rows()
    local roster, describe = rowNamed(rows, "Roster.rows"), rowNamed(rows, "Professions.describe")
    assert.same({ 0, 0, 1 }, { roster.own, roster.calls, roster.dropped })
    assert.same({ 0, 0, 1 }, { describe.own, describe.calls, describe.dropped })
  end)

  it("counts calls after a dropped one again", function()
    local collecting = true
    function modules.Professions.describe()
      memory.allocate(2)
      if collecting then memory.collect(5) end
    end
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules(modules)

    modules.Roster.rows(1)
    collecting = false
    modules.Roster.rows(1)

    local roster = rowNamed(sampler:rows(), "Roster.rows")
    assert.same({ 10, 12, 1, 1 }, { roster.own, roster.total, roster.calls, roster.dropped })
  end)

  it("wraps functions one table down, for rule tables", function()
    local Rules = { spare = { check = function() memory.allocate(1) end } }
    local sampler = MemProbe.sampler(memory.count)
    sampler:wrapModules({ Rules = Rules })

    Rules.spare.check()

    assert.equal(1, rowNamed(sampler:rows(), "Rules.spare.check").own)
  end)
end)

describe("MemProbe heap watch", function()
  it("adds up growth and collections frame by frame", function()
    local MemProbe = loadProbe()
    local memory = heap()
    local watch = MemProbe.heapWatch(memory.count)

    memory.allocate(30)
    watch:frame()
    memory.collect(20)
    watch:frame()
    memory.allocate(5)
    watch:frame()

    assert.same({ 35, 20, 1 }, { watch.grown, watch.freed, watch.collections })
  end)
end)

describe("MemProbe report", function()
  local MemProbe

  before_each(function()
    MemProbe = loadProbe()
  end)

  local function result(overrides)
    local base = {
      when = "2026-12-06 12:00:00",
      build = "BFF dev · game 1.0 (build 1) · interface 16001",
      seconds = 10,
      gcStopped = true,
      collections = 0,
      grown = 600,
      freed = 0,
      before = { { "Crew", "yes" }, { "online", 4 } },
      after = { { "Crew", "yes" }, { "online", 4 } },
      allLua = 600,
      addon = 500,
      rows = {
        { label = "Roster.rows", own = 300, total = 400, calls = 20, dropped = 0 },
        { label = "Roster.online", own = 50, total = 50, calls = 100, dropped = 0 },
        { label = "lib:LibDeflate.CompressDeflate", own = 100, total = 100, calls = 2, dropped = 0 },
      },
    }
    for key, value in pairs(overrides or {}) do base[key] = value end
    return base
  end

  it("gives totals per second and what wrapping missed", function()
    local text = MemProbe.format(result())

    assert.matches("Sampled 10.0 s · GC stopped", text, 1, true)
    assert.matches("Setup: Crew yes · online 4", text, 1, true)
    assert.matches("all Lua                60.0", text, 1, true)
    assert.matches("BFF                    50.0", text, 1, true)
    assert.matches("wrapped functions      45.0", text, 1, true)
    assert.matches("BFF not wrapped         5.0", text, 1, true)
    assert.is_nil(text:find("Changed during the sample", 1, true))
  end)

  it("sums functions by module", function()
    local text = MemProbe.format(result())

    assert.matches("    35.0      12.0  Roster\n", text, 1, true)
    assert.matches("    10.0       0.2  lib:LibDeflate\n", text, 1, true)
  end)

  it("lists each function with its rates and bytes per call", function()
    local text = MemProbe.format(result())

    assert.matches("    30.0     40.0       2.0    15360      0  Roster.rows", text, 1, true)
    assert.matches("     5.0      5.0      10.0      512      0  Roster.online", text, 1, true)
  end)

  it("says what changed during the sample", function()
    local text = MemProbe.format(result({ after = { { "Crew", "yes" }, { "online", 2 } } }))

    assert.matches("Changed during the sample: online 4 -> 2", text, 1, true)
  end)

  it("folds the long tail into one line", function()
    local text = MemProbe.format(result({ maxRows = 1 }))

    assert.matches("Roster.rows", text, 1, true)
    assert.matches("    15.0  in 2 more functions", text, 1, true)
  end)

  it("folds functions that barely allocate into the tail", function()
    local rows = result().rows
    rows[#rows + 1] = { label = "Text.ago", own = 0.1, total = 0.1, calls = 450, dropped = 0 }
    local text = MemProbe.format(result({ rows = rows }))

    assert.is_nil(text:find("Text.ago", 1, true))
    assert.matches("     0.0  in 1 more functions", text, 1, true)
  end)

  it("matches setup fields by name, not by position", function()
    local text = MemProbe.format(result({
      before = { { "Crew", "yes" }, { "sim", "off" }, { "online", 4 } },
      after = { { "Crew", "yes" }, { "online", 4 } },
    }))

    assert.is_nil(text:find("Changed during the sample", 1, true))
  end)

  it("warns that the sim's Members are in the numbers", function()
    local text = MemProbe.format(result({ simRunning = true }))

    assert.matches("Warning: the sim was running", text, 1, true)
  end)

  it("gives finite rates for a sample stopped at once", function()
    local text = MemProbe.format(result({ seconds = 0 }))

    assert.is_nil(text:find("inf", 1, true))
    assert.is_nil(text:find("nan", 1, true))
  end)

  it("warns when the GC couldn't be stopped", function()
    local text = MemProbe.format(result({ gcStopped = false, addon = false }))

    assert.matches("GC running", text, 1, true)
    assert.is_nil(text:find("BFF not wrapped", 1, true))
  end)

  it("doesn't call a sample exact when the GC ran anyway", function()
    local rows = result().rows
    rows[1].dropped = 5
    local text = MemProbe.format(result({ collections = 3, freed = 900, grown = 1200, allLua = -300, rows = rows }))

    assert.matches("GC stopped, but it still ran: the heap shrank in 3 frames, 900 KB freed", text, 1, true)
    assert.matches("Rough: 5 calls (3.9%) had a GC step inside them", text, 1, true)
    assert.matches("all Lua, at least     120.0", text, 1, true)
    assert.is_nil(text:find("(exact)", 1, true))
    assert.is_nil(text:find("BFF   ", 1, true))
    assert.is_nil(text:find("BFF not wrapped", 1, true))
    assert.matches("     5  Roster.rows", text, 1, true)
  end)
end)
