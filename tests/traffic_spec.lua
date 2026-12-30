local ns = require("tests.load")()
local OVERHEAD = 40
local WEEK_WITH_A_SQUARE = 1797500000
local WEEK_WITHOUT_SQUARES = WEEK_WITH_A_SQUARE + 7 * 86400
local SQUARE_BYTES = 100
local REPORT = os.getenv("BFF_TRAFFIC")

local function prepare(client, i)
  local log = { headers = { "Westfall", "Duskwood", "Redridge Mountains" }, quests = {} }
  for q = 1, 24 do
    log.quests[q] = { id = 100 + q * 13, level = 18 + q % 7, header = 1 + q % 3, shareable = true, step = q % 5 }
  end
  client:play({
    guid = ("Player-1234-%08X"):format(123456 + i), level = 20, xp = 0, maxXp = 24000, money = 12450,
    lastName = "Oakheart", raceFile = "Human", sex = 2, zone = "Westfall",
    professions = {
      { skillLine = 171, name = "Alchemy", icon = 136240, skill = 90, max = 150 },
      { skillLine = 182, name = "Herbalism", icon = 136246, skill = 104, max = 150 },
    },
  }):quests(log):move({ mapId = 1436, x = 0.42, y = 0.65 })
end

local NAMES = { "Ann", "Bob", "Cat", "Dan", "Eve", "Finn", "Gia", "Hal", "Ivy", "Jo", "Kim", "Lea", "Meg", "Ned" }

local function measure(count, workload, fullOnly, clock)
  local net = ns.FakeNet.new({
    fullOnly = fullOnly, clock = clock or WEEK_WITHOUT_SQUARES, throttle = { burst = 4000, rate = 800, overhead = OVERHEAD },
  })
  local clients, code = {}
  for i = 1, count do
    local client = net:add(NAMES[i], { version = "2.35.2" }):login()
    if workload ~= "idle" and workload ~= "grinding" then prepare(client, i) end
    code = client:join(code)
    clients[i] = client
  end
  if workload ~= "login" then net:run(120) end
  local start = #net.went
  local ann = clients[1]
  for s = 1, workload == "login" and 120 or 600 do
    if workload == "grinding" or workload == "active" then
      if s % 5 == 0 then ann:play({ xp = s }) end
      if s % 120 == 0 then ann:play({ level = ann.character.level + 1 }) end
      if s % 180 == 0 then ann:play({ zone = "Zone" .. s }) end
    end
    if workload == "active" then
      ann:move({ mapId = 1436, x = 0.42 + s / 2000, y = 0.65 - s / 3000 })
      if s % 30 == 0 then ann.core:doing({ combat = s % 60 == 0 }) end
    end
    net:step()
  end
  if workload ~= "login" then net:run(20) end
  local bytes, chunks, byKind = 0, #net.went - start, {}
  for i = start + 1, #net.went do
    local item = net.went[i]
    bytes = bytes + #item.chunk
    if REPORT then
      local kind = ns.Codec.decode(item.message).type
      byKind[kind] = (byKind[kind] or 0) + #item.chunk
    end
  end
  for _, viewer in ipairs(clients) do
    for _, other in ipairs(clients) do
      local row = assert(viewer:rowFor(other))
      if workload ~= "login" and workload ~= "idle" and other == ann and viewer ~= ann then
        assert(row.level == ann.character.level and row.xp == ann.character.xp and row.zone == ann.character.zone)
      end
    end
  end
  local cost = bytes + chunks * OVERHEAD
  if REPORT then
    print(("%2d %-10s %-7s %7d bytes %4d whispers %7d with overhead   DATA %d  DIGEST %d  WHERE %d  DOING %d"):format(
      count, workload, fullOnly and "full" or "compact", bytes, chunks, cost,
      byKind.DATA or 0, byKind.DIGEST or 0, byKind.WHERE or 0, byKind.DOING or 0))
  end
  return { bytes = bytes, chunks = chunks, cost = cost, squares = ann.core:crewCard().count }
end

local function compare(count, workload)
  local before, after = measure(count, workload, true), measure(count, workload, false)
  if REPORT then
    print(("  %.2fx framed bytes, %.2fx whispers, %.2fx with overhead"):format(
      before.bytes / after.bytes, before.chunks / after.chunks, before.cost / after.cost))
  end
  assert.is_true(after.bytes > 0)
  assert.equal(0, after.squares)
  local factor = workload == "login" and 1 or 10
  assert.is_true(before.bytes >= after.bytes * factor, ("%d to %d bytes"):format(before.bytes, after.bytes))
  assert.is_true(after.cost < before.cost)
end

describe("Framed traffic", function()
  it("keeps cold login within the original byte budget", function()
    compare(6, "login")
  end)

  for _, count in ipairs({ 2, 4, 6, 14 }) do
    for _, workload in ipairs({ "idle", "grinding", "active" }) do
      it(("syncs %d Members in a tenth of the bytes when %s"):format(count, workload), function()
        compare(count, workload)
      end)
    end
  end

  it("sends a done square along with what already goes out", function()
    local without = measure(2, "active", false)
    local with = measure(2, "active", false, WEEK_WITH_A_SQUARE)
    assert.equal(1, with.squares)
    assert.equal(without.chunks, with.chunks)
    assert.is_true(with.bytes - without.bytes <= SQUARE_BYTES, ("%d to %d bytes"):format(without.bytes, with.bytes))
  end)
end)
