local TARGET = { "UnitExists", "UnitPlayerControlled", "UnitIsDead", "UnitIsTapDenied", "UnitCanAttack", "UnitClassification" }
local NAMES = { "GetStatistic", "issecretvalue", "C_Timer", "CreateFrame", "GetInstanceInfo", unpack(TARGET) }
local previous = {}

local function facing(target)
  for _, name in ipairs(TARGET) do
    _G[name] = function() return target[name] end
  end
end

local function started(values)
  local timers, frame = {}, {}
  _G.GetStatistic = function(id)
    if values[id] == "error" then error("no such statistic") end
    return values[id]
  end
  _G.issecretvalue = function(value) return value == "secret" end
  _G.C_Timer = { After = function(delay, run) timers[#timers + 1] = { delay = delay, run = run } end }
  _G.GetInstanceInfo = function() return "Somewhere", values.instanceType or "none" end
  facing({ UnitExists = false })
  _G.CreateFrame = function()
    return { RegisterEvent = function() end, SetScript = function(_, _, run) frame.onEvent = run end }
  end
  local ns, told = {}, { count = 0, moments = {} }
  assert(loadfile("Game/Statistics.lua"))("BFF", ns)
  ns.Statistics.start({
    statisticsChanged = function() told.count = told.count + 1 end,
    criteriaUpdated = function(_, moment) told.moments[#told.moments + 1] = moment end,
  })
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
    for _ = 1, 20 do frame.onEvent(frame, "CRITERIA_UPDATE") end
    assert.equal(2, #timers)
    timers[2].run()
    assert.equal(2, told.count)
  end)

  local function momentFacing(target, instanceType)
    local _, _, frame, told = started({ instanceType = instanceType })
    facing(target)
    frame.onEvent(frame, "CRITERIA_UPDATE")
    return told.moments[1]
  end

  it("tells where you were and what you had targeted at once, before the numbers are read", function()
    local elite = { UnitExists = true, UnitPlayerControlled = false, UnitIsDead = false, UnitCanAttack = true, UnitClassification = "rareelite" }
    assert.same({ target = "elite", instanceType = "party" }, momentFacing(elite, "party"))
    elite.UnitCanAttack = false
    assert.is_nil(momentFacing(elite).target)
    elite.UnitCanAttack, elite.UnitClassification = true, "normal"
    assert.is_nil(momentFacing(elite).target)
    elite.UnitClassification, elite.UnitIsDead = "elite", "secret"
    assert.is_nil(momentFacing(elite).target)
  end)

  it("tells a kill of yours from a corpse somebody else made, a player's, or one it can't read", function()
    local corpse = { UnitExists = true, UnitPlayerControlled = false, UnitIsDead = true, UnitIsTapDenied = false }
    assert.equal("kill", momentFacing(corpse).target)
    corpse.UnitIsTapDenied = true
    assert.is_nil(momentFacing(corpse).target)
    corpse.UnitIsTapDenied, corpse.UnitPlayerControlled = false, true
    assert.is_nil(momentFacing(corpse).target)
    corpse.UnitPlayerControlled = "secret"
    assert.is_nil(momentFacing(corpse).target)
  end)

  it("tells no moment when leaving combat is all that happened", function()
    local _, timers, frame, told = started({})
    timers[1].run()
    frame.onEvent(frame, "PLAYER_REGEN_ENABLED")
    timers[2].run()
    assert.same({}, told.moments)
  end)
end)
