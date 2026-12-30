local _, ns = ...

local Text = {}
ns.Text = Text

local HOUR, DAY = 60 * 60, 24 * 60 * 60

local WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = {
  "January", "February", "March", "April", "May", "June",
  "July", "August", "September", "October", "November", "December",
}

function Text.list(words)
  if #words < 2 then return words[1] or "" end
  return table.concat(words, ", ", 1, #words - 1) .. " and " .. words[#words]
end

function Text.sentence(words)
  return words:sub(1, 1):upper() .. words:sub(2) .. "."
end

function Text.ago(seconds)
  seconds = math.max(0, seconds)
  if seconds < HOUR then return ("%dm"):format(math.floor(seconds / 60)) end
  if seconds < DAY then return ("%dh"):format(math.floor(seconds / HOUR + 0.5)) end
  return ("%dd"):format(math.floor(seconds / DAY + 0.5))
end

function Text.since(seconds)
  return Text.ago(seconds) .. " ago"
end

local function localDate(time, utcOffset)
  local days = math.floor((time + utcOffset) / DAY)
  local weekday = (days + 4) % 7 + 1
  local z = days + 719468
  local era = math.floor(z / 146097)
  local doe = z - era * 146097
  local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
  local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
  local mp = math.floor((5 * doy + 2) / 153)
  local day = doy - math.floor((153 * mp + 2) / 5) + 1
  local month = mp < 10 and mp + 3 or mp - 9
  local year = era * 400 + yoe + (month <= 2 and 1 or 0)
  return weekday, day, month, year
end

function Text.dayTitle(daysAgo, time, utcOffset)
  if daysAgo == 0 then return "TODAY" end
  if daysAgo == 1 then return "YESTERDAY" end
  local weekday, day, month = localDate(time, utcOffset)
  return ("%s %02d %s"):format(WEEKDAYS[weekday], day, MONTHS[month]):upper()
end

function Text.monthDay(time, utcOffset)
  local _, day, month = localDate(time, utcOffset)
  return month, day
end

local function shortDate(day, month)
  return ("%d %s"):format(day, MONTHS[month]:sub(1, 3))
end

function Text.shortDate(time, utcOffset)
  local _, day, month = localDate(time, utcOffset)
  return shortDate(day, month)
end

function Text.longDate(time, utcOffset)
  local _, day, month, year = localDate(time, utcOffset)
  return ("%d %s %d"):format(day, MONTHS[month], year)
end

local function dateNumber(time)
  local _, day, month, year = localDate(time, 0)
  return year * 10000 + month * 100 + day
end

function Text.years(from, to)
  return math.floor((dateNumber(to) - dateNumber(from)) / 10000)
end

function Text.dateRange(first, last, utcOffset)
  local _, startDay, startMonth, startYear = localDate(first, utcOffset)
  local _, endDay, endMonth, endYear = localDate(last, utcOffset)
  local date = shortDate(endDay, endMonth)
  if startYear ~= endYear then
    return ("%s %d – %s %d"):format(shortDate(startDay, startMonth), startYear, date, endYear)
  end
  if startMonth ~= endMonth then return shortDate(startDay, startMonth) .. " – " .. date end
  if startDay == endDay then return date end
  return startDay .. "–" .. date
end

function Text.grouped(count)
  return (tostring(count):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
