local load = require("tests.load")

local NEW_YEAR = 1798761600
local DAY = 24 * 60 * 60

describe("The New Year greeting", function()
  local ns

  before_each(function() ns = load() end)

  local function login(clock, db)
    local net = ns.FakeNet.new({ clock = clock })
    local ann = net:add("Ann", { db = db }):login()
    if not ann.core:channel() then ann:join() end
    net:run(60)
    return net, ann
  end

  local function again(net, ann)
    ann:logout()
    ann.events = {}
    ann:login()
    net:run(60)
  end

  local function greetings(ann)
    local list = {}
    for _, event in ipairs(ann.events) do
      if event[1] == "greeting" then list[#list + 1] = event[2] end
    end
    return list
  end

  local function hadBffBefore() return { changesSeen = "3.5.0" } end

  it("is said once, with the link to All of us", function()
    local net, ann = login(NEW_YEAR + DAY, hadBffBefore())
    local said = greetings(ann)
    assert.equal(1, #said)
    assert.equal("https://bffcamp.com/together", said[1].url)
    ann.core:greetingShown()
    again(net, ann)
    assert.equal(0, #greetings(ann))
  end)

  it("comes before the Weekly missions headline for someone who skipped 3.5.0", function()
    local net = ns.FakeNet.new({ clock = NEW_YEAR + DAY })
    local ann = net:add("Ann", { version = "3.5.2", db = { changesSeen = "3.4.0" }, changelog = [[
# Changelog

## 3.5.2
<sub>2027-01-01</sub>

- *(patch)* A fix.

## 3.5.0
<sub>2026-12-31</sub>

- *(minor)* Weekly missions: small things for your Crew to do each week.

## 3.4.0
<sub>2026-12-30</sub>

- *(minor)* Something older.
]] }):login()
    ann:join()
    net:run(60)
    ann.core:greetingShown()
    ann.core:greetingClosed()
    local order, update = {}, nil
    for _, event in ipairs(ann.events) do
      if event[1] == "greeting" or event[1] == "awaySummary" then order[#order + 1] = event[1] end
      if event[1] == "awaySummary" then update = event[2].update end
    end
    assert.same({ "greeting", "awaySummary" }, order)
    assert.equal("card", update.headline.page)
  end)

  it("is said at the next login, and the news with it, if the game closed before it showed", function()
    local net, ann = login(NEW_YEAR + DAY, hadBffBefore())
    assert.equal(1, #greetings(ann))
    again(net, ann)
    assert.equal(1, #greetings(ann))
  end)

  it("keeps the news for the next login if the game closes while it's being read", function()
    local net = ns.FakeNet.new({ clock = NEW_YEAR + DAY })
    local ann = net:add("Ann", { version = "3.5.0", db = hadBffBefore() }):login()
    ann.db.changesSeen = "3.4.0"
    ann:logout()
    ann.changelog = "## 3.5.0\n<sub>2026-12-31</sub>\n\n- *(minor)* Weekly missions: small things.\n"
    ann:login()
    ann:join()
    net:run(60)
    ann.core:greetingShown()
    again(net, ann)
    local headline
    for _, event in ipairs(ann.events) do
      if event[1] == "awaySummary" then headline = event[2].update.headline end
    end
    assert.equal("card", headline.page)
  end)

  it("isn't counted as said by a preview", function()
    local net, ann = login(NEW_YEAR - DAY, hadBffBefore())
    ann.core:previewGreeting()
    ann.core:greetingShown()
    ann.core:greetingClosed()
    net:run(2 * DAY)
    again(net, ann)
    assert.equal(1, #greetings(ann))
  end)

  it("is outside your faction's own city", function()
    local _, ann = login(NEW_YEAR + DAY, hadBffBefore())
    local function placeFor(faction)
      ann.events = {}
      ann.core:previewGreeting(faction)
      return greetings(ann)[1].place
    end
    assert.equal("ironforge", placeFor("Alliance"))
    assert.equal("orgrimmar", placeFor("Horde"))
    assert.equal("ironforge", placeFor(nil))
  end)

  it("isn't said before the new year, or once January is over", function()
    for _, clock in ipairs({ NEW_YEAR - DAY, NEW_YEAR + 31 * DAY }) do
      local _, ann = login(clock, hadBffBefore())
      assert.equal(0, #greetings(ann))
    end
  end)

  it("isn't said to someone who just installed BFF", function()
    local net, ann = login(NEW_YEAR + DAY)
    assert.equal(0, #greetings(ann))
    again(net, ann)
    assert.equal(0, #greetings(ann))
  end)

  it("counts as said with the popup off", function()
    local net, ann = login(NEW_YEAR - DAY, hadBffBefore())
    ann.core:setSetting("awayPopup", false)
    net:run(2 * DAY)
    again(net, ann)
    assert.equal(0, #greetings(ann))
    ann.core:setSetting("awayPopup", true)
    again(net, ann)
    assert.equal(0, #greetings(ann))
  end)

  it("has everyone in the Crew by the fire, asleep or not, you first", function()
    local net = ns.FakeNet.new({ clock = NEW_YEAR + DAY })
    local ann = net:add("Ann", { db = hadBffBefore() }):login()
    local bob = net:add("Bob"):login()
    bob:join(ann:join())
    net:run(60)
    bob:logout()
    net:run(DAY)
    ann.events = {}
    ann.core:previewGreeting()
    local members = greetings(ann)[1].members
    assert.equal(2, #members)
    for _, row in ipairs(ann.core:rows()) do
      if row.own then assert.equal(row.memberId, members[1].memberId) end
    end
    ann.events = {}
    ann.core:setSetting("camp", false)
    ann.core:previewGreeting()
    assert.equal(0, #greetings(ann)[1].members)
  end)

  it("seats 1 to 15 members inside the picture, clear of each other and the fire", function()
    local scene, wide, overhang = ns.Greeting.SCENE, 12, 2
    for count = 1, ns.Greeting.MOST do
      local seats = ns.Greeting.seats(count)
      assert.equal(count, #seats)
      for i, a in ipairs(seats) do
        local half = wide * a.size / 2
        local reach = half + overhang * a.size
        assert.is_true(a.x - reach >= 0 and a.x + reach <= scene.width and a.y <= scene.height, count .. " members, seat " .. i)
        if not a.isBehind then
          assert.is_true(math.abs(a.x - scene.fire.x) >= half + 15 * scene.fire.size / 2, count .. " members, seat " .. i)
        end
        for j = i + 1, #seats do
          local b = seats[j]
          assert.is_true(a.y ~= b.y or math.abs(a.x - b.x) >= wide * a.size, ("%d members, seats %d and %d"):format(count, i, j))
        end
      end
    end
  end)

  it("leaves room for everyone's pet, clear of the fire, up to 4 members", function()
    local pet = 12 + ns.Core.CAMP_LAYOUT.petGap
    for count = 1, 4 do
      local taken = { { ns.Greeting.SCENE.fire.x - 30, ns.Greeting.SCENE.fire.x + 30 } }
      for _, seat in ipairs(ns.Greeting.seats(count)) do
        local left, right = seat.x - (6 + pet) * seat.size, seat.x + 6 * seat.size
        assert.is_true(left >= 0 and right <= ns.Greeting.SCENE.width)
        for _, other in ipairs(taken) do assert.is_true(right <= other[1] or left >= other[2], count .. " members") end
        taken[#taken + 1] = { left, right }
      end
    end
  end)

  it("seats the first 15 of a bigger Crew", function()
    local rows = {}
    for i = 1, 20 do rows[i] = { memberId = i, own = i == 1, lastSeen = 100 - i, classFilename = "MAGE", pet = "petFox" } end
    local members = ns.Greeting.gathering(rows)
    assert.equal(15, #members)
    assert.equal(1, members[1].memberId)
    assert.is_nil(members[1].pet)
  end)
end)
