local _, ns = ...

local Greeting = {}
Greeting.__index = Greeting
ns.Greeting = Greeting

local STARTS, ENDS = 1798761600, 1801440000

Greeting.NEW_YEAR = {
  key = "newYear2027",
  window = "A note from the maker of BFF",
  title = "Happy New Year!",
  text = "Thank you for all the feedback and bug reports. You've helped me decide what to build next and find the bits"
    .. " that only broke when I wasn't looking.",
  invite = "Hop aboard for a trip across the Great Sea to see what every Crew that shared its story got up to.",
  url = "https://bffcamp.com/together",
  button = "Cheers!",
}

Greeting.SCENE = { width = 480, height = 200, fire = { x = 240, y = 184, size = 4 } }
Greeting.MOST = 15

local BIG = { most = 6, size = 4, pitch = 66, beside = 60, front = 186, behind = 146 }
local SMALL = { most = Greeting.MOST, size = 3, pitch = 46, beside = 36, front = 188, behind = 150 }
local WITH_PETS = { { x = 185 }, { x = 347 }, { x = 81 }, { x = 447 } }
for _, seat in ipairs(WITH_PETS) do seat.y, seat.size = BIG.front, BIG.size end

local function frontSeats(count)
  return 2 * math.floor(count / 4 + 0.5)
end

local function fromMiddle(i, count)
  local nth = count % 2 == 1 and math.floor(i / 2) or math.floor((i + 1) / 2) - 0.5
  return i % 2 == 1 and -nth or nth
end

function Greeting.seats(count)
  if count <= #WITH_PETS then return { unpack(WITH_PETS, 1, count) } end
  local rule = count <= BIG.most and BIG or SMALL
  local middle = Greeting.SCENE.fire.x
  local front, seats = frontSeats(count), {}
  for i = 1, front do
    local side = i % 2 == 1 and -1 or 1
    local out = rule.beside + (math.ceil(i / 2) - 0.5) * rule.pitch
    seats[i] = { x = middle + side * out, y = rule.front, size = rule.size }
  end
  local behind = count - front
  for i = 1, behind do
    seats[front + i] = { x = middle + fromMiddle(i, behind) * rule.pitch, y = rule.behind, size = rule.size, isBehind = true }
  end
  return seats
end

function Greeting.gathering(rows)
  local everyone = ns.Camp.everyone(rows)
  local seats, members = Greeting.seats(math.min(#everyone, Greeting.MOST)), {}
  for i, seat in ipairs(seats) do
    local row = everyone[i]
    members[i] = {
      memberId = row.memberId, seat = seat, classFilename = row.classFilename, race = row.race, sex = row.sex, hat = row.hat,
      pet = #seats <= #WITH_PETS and row.pet or nil,
    }
  end
  return members
end

function Greeting.place(faction)
  return faction == "Horde" and "orgrimmar" or "ironforge"
end

function Greeting.new(db, fresh)
  local self = setmetatable({ db = db }, Greeting)
  if fresh then self:said() end
  return self
end

function Greeting:said()
  self.db.greetingSaid = Greeting.NEW_YEAR.key
end

function Greeting:due(now)
  if now < STARTS or now >= ENDS or self.db.greetingSaid == Greeting.NEW_YEAR.key then return nil end
  return Greeting.NEW_YEAR
end
