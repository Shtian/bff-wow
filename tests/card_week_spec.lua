local load = require("tests.load")

local CardWeek = load().CardWeek
local MONDAY = 1798416000
local HOUR = 60 * 60
local DAY = 24 * HOUR
local AMERICAS, KOREA, EUROPE, TAIWAN, UNKNOWN = 1, 2, 3, 4, 90

describe("The Crew card's week", function()
  it("turns when raids reset in your region", function()
    local resets = {
      [AMERICAS] = MONDAY + DAY + 15 * HOUR,
      [EUROPE] = MONDAY + 2 * DAY + 4 * HOUR,
      [KOREA] = MONDAY + 2 * DAY + 23 * HOUR,
      [TAIWAN] = MONDAY + 2 * DAY + 23 * HOUR,
    }
    for region, reset in pairs(resets) do
      local weeks = CardWeek.new(region)
      local week = weeks:at(reset)
      assert.equal(week - 1, weeks:at(reset - 1))
      assert.equal(week, weeks:at(reset + 7 * DAY - 1))
      assert.equal(reset, weeks:startOf(week))
    end
  end)

  it("matches the time the game gave for Europe's next reset", function()
    local now, left = 1798659661, 548337
    local weeks = CardWeek.new(EUROPE)
    assert.is_true(math.abs(weeks:startOf(weeks:at(now) + 1) - (now + left)) < 60)
  end)

  it("is Europe's where the region isn't known", function()
    for _, region in ipairs({ UNKNOWN, 0 }) do
      assert.equal(CardWeek.new(EUROPE):startOf(1), CardWeek.new(region):startOf(1))
    end
    assert.equal(CardWeek.new(EUROPE):startOf(1), CardWeek.new():startOf(1))
  end)
end)
