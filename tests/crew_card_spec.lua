local load = require("tests.load")

local ns = load()
local CrewCard, Missions = ns.CrewCard, ns.Missions
local CODE = "7K3Q-M9TA"
local MIDDLE = CrewCard.MIDDLE

local function withoutMiddle(keys)
  local list = {}
  for i, key in ipairs(keys) do
    if i ~= MIDDLE then list[#list + 1] = key end
  end
  return list
end

local function weekWith(wants)
  for week = 2972, 3100 do
    if wants(CrewCard.draw(CODE, week)[MIDDLE] ~= "fire", week) then return week end
  end
end
local fireWeek = weekWith(function(epic) return not epic end)
local epicWeek = weekWith(function(epic) return epic end)

local function member(id, week, squares, last)
  return { id = id, card = { w = week, d = squares, last = last } }
end

local function done(keys, first, last, from)
  local squares = {}
  for i = first, last do squares[keys[i]] = from + i end
  return squares
end

describe("Drawing the Crew card", function()
  it("gives the cards the prototype drew, for many Crews and weeks", function()
    local compared = 0
    for line in io.lines("tests/fixtures/crew-card-draws.txt") do
      local code, week, sixty, squares = line:match("^(%S+) (%d+) (%S+) (%S+)$")
      local drawn = CrewCard.draw(code, tonumber(week), { sixty = sixty == "60" })
      local expected = {}
      for key in squares:gmatch("[^,]+") do
        local raid = Missions.byKey(key) and Missions.byKey(key).raid
        local unseen = raid and not ns.Clears.instance(raid).finals
        expected[#expected + 1] = unseen and "raidAny" or key
      end
      assert.same(expected, drawn, line)
      compared = compared + 1
    end
    assert.equal(192, compared)
  end)

  it("never puts two of a kind from one group on a card, or brings a mission back within five weeks", function()
    for _, hardcore in ipairs({ false, true }) do
      local lastSeen = {}
      for week = 2972, 3272 do
        local kinds = {}
        for _, key in ipairs(withoutMiddle(CrewCard.draw(CODE, week, { hardcore = hardcore }))) do
          local mission = Missions.byKey(key)
          local kind = mission.group .. " " .. mission.kind
          assert.is_nil(kinds[kind], ("two of %s in week %d"):format(kind, week))
          kinds[kind] = true
          assert.is_true(week - (lastSeen[key] or 0) >= 5, key .. " came back early")
          lastSeen[key] = week
        end
      end
    end
  end)

  it("puts an epic in the middle exactly one week in every four", function()
    for block = 743, 800 do
      local epics = 0
      for week = block * 4, block * 4 + 3 do
        if CrewCard.draw(CODE, week)[MIDDLE] ~= "fire" then epics = epics + 1 end
      end
      assert.equal(1, epics)
    end
  end)

  it("draws raids only once someone is 60, and changes nothing else", function()
    local raids = 0
    for week = 2972, 3172 do
      local before, after = CrewCard.draw(CODE, week), CrewCard.draw(CODE, week, { sixty = true })
      assert.same(withoutMiddle(before), withoutMiddle(after))
      assert.is_nil(before[MIDDLE]:match("^raid"))
      if after[MIDDLE]:match("^raid") then raids = raids + 1 end
    end
    assert.equal(25, raids)
  end)

  it("leaves out the missions that need a death on Hardcore", function()
    local deadly = { die = true, fall = true, drown = true, facepalmDeath = true }
    local normal = 0
    for week = 2972, 3000 do
      for _, key in ipairs(CrewCard.draw(CODE, week, { hardcore = true })) do assert.is_nil(deadly[key]) end
      for _, key in ipairs(CrewCard.draw(CODE, week)) do normal = normal + (deadly[key] and 1 or 0) end
    end
    assert.is_true(normal > 0)
  end)

  it("gives each prize once in eight weeks", function()
    local seen = {}
    for week = 2972, 2979 do seen[CrewCard.prize(CODE, week)] = true end
    for _, prize in ipairs(CrewCard.PRIZES) do assert.is_true(seen[prize]) end
    assert.equal(CrewCard.prize(CODE, 2972), CrewCard.prize(CODE, 2980))
  end)
end)

describe("The card worked out from records", function()
  local keys = CrewCard.draw(CODE, fireWeek)

  it("is the same from records in any order", function()
    local ann = member("ann", fireWeek, done(keys, 1, 4, 100))
    local bob = member("bob", fireWeek, done(keys, 3, 7, 50))
    local card = CrewCard.fill(CODE, fireWeek, keys, { ann, bob })
    assert.same(card, CrewCard.fill(CODE, fireWeek, keys, { bob, ann }))
    assert.equal(6, card.count)
    assert.equal(2, card.joined)
    assert.same({ { id = "bob", time = 53 }, { id = "ann", time = 103 } }, card.squares[3].by)
    assert.is_nil(card.finishedAt)
  end)

  it("can be finished by one Member, when the last of the eight is done", function()
    local card = CrewCard.fill(CODE, fireWeek, keys, { member("ann", fireWeek, done(keys, 1, 9, 100)) })
    assert.equal(8, card.count)
    assert.equal(109, card.finishedAt)
  end)

  it("lights the fire with any square, once per Member", function()
    local card = CrewCard.fill(CODE, fireWeek, keys, { member("ann", fireWeek, done(keys, 1, 3, 100)) })
    assert.same({ { id = "ann", time = 101 } }, card.squares[MIDDLE].by)
    assert.is_nil(card.epic)
  end)

  it("reads friends whose record is already on the next week, and ignores other weeks", function()
    local ahead = member("ann", fireWeek + 1, {}, { w = fireWeek, d = done(keys, 1, 2, 100) })
    local old = member("bob", fireWeek - 1, done(keys, 6, 9, 10))
    assert.equal(2, CrewCard.fill(CODE, fireWeek, keys, { ahead, old, { id = "cid" } }).count)
  end)

  it("ignores missions it doesn't know", function()
    local card = CrewCard.fill(CODE, fireWeek, keys, { member("ann", fireWeek, { fromTheFuture = 5 }) })
    assert.equal(0, card.count)
    assert.equal(0, card.joined)
  end)

  it("finishes without the epic, and counts the epic whichever version of it was done", function()
    local raidWeek = weekWith(function(epic, week)
      return epic and CrewCard.draw(CODE, week, { sixty = true })[MIDDLE] ~= CrewCard.draw(CODE, week)[MIDDLE]
    end)
    local epicKeys, raidKeys = CrewCard.draw(CODE, raidWeek), CrewCard.draw(CODE, raidWeek, { sixty = true })
    local squares = done(epicKeys, 1, 9, 100)
    squares[epicKeys[MIDDLE]] = nil
    assert.is_nil(CrewCard.fill(CODE, raidWeek, epicKeys, { member("ann", raidWeek, squares) }).epic)
    assert.equal(109, CrewCard.fill(CODE, raidWeek, epicKeys, { member("ann", raidWeek, squares) }).finishedAt)
    local other = { member("ann", raidWeek, { [raidKeys[MIDDLE]] = 77 }) }
    assert.equal(77, CrewCard.fill(CODE, raidWeek, epicKeys, other).epic.time)
    assert.equal(0, CrewCard.fill(CODE, epicWeek, epicKeys, other).count)
  end)
end)

describe("Your squares in your record", function()
  it("keep the first time a square was done", function()
    local record = {}
    assert.is_true(CrewCard.markDone(record, 2972, "fish", 10))
    assert.is_false(CrewCard.markDone(record, 2972, "fish", 20))
    assert.same({ w = 2972, d = { fish = 10 } }, record.card)
  end)

  it("keep only the week before when a new week starts", function()
    local record = {}
    CrewCard.markDone(record, 2972, "fish", 10)
    CrewCard.markDone(record, 2973, "hugs", 20)
    assert.same({ w = 2973, d = { hugs = 20 }, last = { w = 2972, d = { fish = 10 } } }, record.card)
    CrewCard.markDone(record, 2975, "lol", 30)
    assert.same({ w = 2975, d = { lol = 30 } }, record.card)
  end)

  it("join two installs' weeks at the earliest time", function()
    local here = { w = 2973, d = { hugs = 20, lol = 25 }, last = { w = 2972, d = { fish = 10 } } }
    local there = { w = 2972, d = { fish = 5, waves = 6 }, last = { w = 2971, d = { kills = 1 } } }
    local expected = { w = 2973, d = { hugs = 20, lol = 25 }, last = { w = 2972, d = { fish = 5, waves = 6 } } }
    assert.same(expected, CrewCard.combined(here, there))
    assert.same(expected, CrewCard.combined(there, here))
    assert.same(here, CrewCard.combined(here, nil))
    assert.same(here, CrewCard.combined(nil, here))
  end)
end)

describe("The card field from another client", function()
  it("is refused when it isn't a card, and kept when it has missions this version doesn't know", function()
    assert.is_true(CrewCard.valid({ w = 2973, d = { fromTheFuture = 5 } }))
    assert.is_true(CrewCard.valid({ w = 2973, d = {}, last = { w = 2972, d = {} }, more = true }))
    for _, bad in ipairs({ 5, {}, { w = 2973 }, { w = 1.5, d = {} }, { w = 2973, d = { fish = "x" } },
      { w = 2973, d = { 5 } }, { w = 2973, d = {}, last = 5 } }) do
      assert.is_false(CrewCard.valid(bad))
    end
  end)
end)
