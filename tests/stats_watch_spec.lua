local newGame = require("tests.wow_stubs")

local CATEGORIES = { 10, 20 }

local function fakeStatistics()
  local stats = {
    byCategory = { [10] = { 1042, 114 }, [20] = { 594 } },
    names = { [1042] = "Hugs", [114] = "Deaths from falling", [594] = "Deaths from Hogger" },
    values = { [1042] = "4", [114] = "0" },
  }
  stats.reads = 0
  function stats.categories()
    stats.reads = stats.reads + 1
    return CATEGORIES
  end
  function stats.count(category) return #stats.byCategory[category] end
  function stats.statistic(first, index)
    local id = index and stats.byCategory[first][index] or first
    if not stats.names[id] then error("no such statistic") end
    return stats.values[id], false, id
  end
  function stats.info(id) return id, stats.names[id] end
  return stats
end

describe("StatsWatch", function()
  local game, stats, ns, printed, shown

  before_each(function()
    game, stats, printed, shown = newGame(), fakeStatistics(), {}, nil
    ns = { Skin = { copyWindow = function() return { ShowText = function(_, text) shown = text end } end } }
    local env = game.env
    env.BFF_DB = {}
    env.GetStatisticsCategoryList = stats.categories
    env.GetCategoryNumAchievements = stats.count
    env.GetStatistic = stats.statistic
    env.GetAchievementInfo = stats.info
    env.UnitGUID = function() return "Player-1" end
    env.GetBuildInfo = function() return "1.60.1", "71619", "", 16001 end
    env.date = function() return "now" end
    env.print = function(text) printed[#printed + 1] = text end
    local createFrame = env.CreateFrame
    env.CreateFrame = function(...)
      local frame = createFrame(...)
      function frame.UnregisterEvent(self, event) self.events[event] = nil end
      return frame
    end
    game.load("Dev/StatsWatch.lua", ns)
  end)

  local function log() return game.env.BFF_DB.devStats.log end

  it("prints and saves a statistic that changed with CRITERIA_UPDATE", function()
    ns.StatsWatch.command("")
    stats.values[1042] = "5"
    game.fire("CRITERIA_UPDATE")
    game.advance(1)

    assert.equal("BFF stats: Hugs (1042): 4 -> 5 [card], with CRITERIA_UPDATE", printed[#printed])
    assert.equal(1, #log())
  end)

  it("reads once for a burst of CRITERIA_UPDATE", function()
    ns.StatsWatch.command("")
    local before = stats.reads
    for _ = 1, 20 do game.fire("CRITERIA_UPDATE") end
    game.advance(1)
    assert.equal(before + 1, stats.reads)
  end)

  it("finds a change the game sent no event for", function()
    ns.StatsWatch.command("")
    stats.values[594] = "1"
    game.advance(6)

    assert.equal("BFF stats: Deaths from Hogger (594): nil -> 1, found by the poll", printed[#printed])
  end)

  it("stops watching", function()
    ns.StatsWatch.command("")
    ns.StatsWatch.command("")
    stats.values[1042] = "5"
    game.fire("CRITERIA_UPDATE")
    game.advance(20)
    assert.equal(0, #log())
  end)

  it("reports the card's statistics for every Character checked", function()
    ns.StatsWatch.command("show")
    game.env.UnitGUID = function() return "Player-2" end
    stats.values[1042] = "9"
    ns.StatsWatch.command("show")

    assert.is_truthy(shown:find("1042  Hug people · Hugs · 4  /  9", 1, true))
    assert.is_truthy(shown:find("349  Take flights · ? · nil  /  nil", 1, true))
  end)

  it("survives a secret value", function()
    stats.values[1042] = game.secret()
    ns.StatsWatch.command("")
    ns.StatsWatch.command("show")
    assert.is_truthy(shown:find("Hugs · <secret>", 1, true))
  end)

  it("escapes the coin textures in money", function()
    stats.values[1042] = "3|TInterface\\Coin|t"
    ns.StatsWatch.command("show")
    assert.is_truthy(shown:find("3||TInterface\\Coin||t", 1, true))
  end)

  it("says so where the game has no statistics", function()
    game.env.GetStatistic = false
    ns.StatsWatch.command("")
    assert.equal("BFF stats: this game has no statistics to read.", printed[1])
  end)
end)
