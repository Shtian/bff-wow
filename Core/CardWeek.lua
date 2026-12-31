local _, ns = ...

local CardWeek = {}
CardWeek.__index = CardWeek
ns.CardWeek = CardWeek

local HOUR = 60 * 60
local DAY = 24 * HOUR
local WEEK = 7 * DAY
local EPOCH_TO_TUESDAY, EPOCH_TO_WEDNESDAY = 5 * DAY, 6 * DAY
local EUROPE = 3
-- WoW: regions 1 Americas and Oceania, 2 Korea, 3 Europe, 4 Taiwan. Each region's raids reset at one moment a week.
local FIRST_RESET = {
  EPOCH_TO_TUESDAY + 15 * HOUR,
  EPOCH_TO_WEDNESDAY + 23 * HOUR,
  EPOCH_TO_WEDNESDAY + 4 * HOUR,
  EPOCH_TO_WEDNESDAY + 23 * HOUR,
}

function CardWeek.new(region)
  return setmetatable({ firstReset = FIRST_RESET[region] or FIRST_RESET[EUROPE] }, CardWeek)
end

function CardWeek:at(time)
  return math.floor((time - self.firstReset) / WEEK)
end

function CardWeek:startOf(week)
  return self.firstReset + week * WEEK
end
