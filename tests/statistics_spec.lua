local NAMES = { "GetStatistic", "issecretvalue", "C_Timer", "CreateFrame" }
local previous = {}

local function started(values)
  local timers, frame = {}, {}
  _G.GetStatistic = function(id)
    if values[id] == "error" then error("no such statistic") end
    return values[id]
  end
  _G.issecretvalue = function(value) return value == "secret" end
  _G.C_Timer = { After = function(delay, run) timers[#timers + 1] = { delay = delay, run = run } end }
  _G.CreateFrame = function()
    return { RegisterEvent = function() end, SetScript = function(_, _, run) frame.onEvent = run end }
  end
  local ns, told = {}, { count = 0 }
  assert(loadfile("Game/Statistics.lua"))("BFF", ns)
  ns.Statistics.start({ statisticsChanged = function() told.count = told.count + 1 end })
  return ns.Statistics, timers, frame, told
end

describe("Reading the game's statistics", function()
  before_each(function()
    for _, name in ipairs(NAMES) do previous[name] = _G[name] end
  end)
  after_each(function()
    for _, name in ipairs(NAMES) do _G[name] = previous[name] end
  end)

  it("waits until a while after login", function()
    local statistics, timers = started({ [107] = "6550" })
    assert.is_nil(statistics.read({ 107 }))
    timers[1].run()
    assert.same({ [107] = 6550 }, statistics.read({ 107 }))
  end)

  it("reads never as 0, keeps money as text, and leaves out what it can't read", function()
    local statistics, timers = started({ [1] = "--", [2] = "30|TCoin|t", [3] = "secret", [4] = "error" })
    timers[1].run()
    assert.same({ [1] = 0, [2] = "30|TCoin|t" }, statistics.read({ 1, 2, 3, 4, 5 }))
  end)

  it("tells Core once for a burst of changes", function()
    local _, timers, frame, told = started({})
    timers[1].run()
    for _ = 1, 20 do frame.onEvent() end
    assert.equal(2, #timers)
    timers[2].run()
    assert.equal(2, told.count)
  end)
end)
