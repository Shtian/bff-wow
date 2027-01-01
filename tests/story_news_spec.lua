local load = require("tests.load")

local DAY = 24 * 60 * 60
local NOON = 20800 * DAY + DAY / 2
local SETTLED = 40
local BOSSES = { [101] = "The Deadmines", [102] = "Wailing Caverns" }
local STORY_UPDATE = [[
## 3.2.0
<sub>2026-12-13</sub>

- *(minor)*
  Our story: your Crew's days together

  A new page.
- *(patch)* A fix.

]]
local OLDER = [[
## 3.1.0
<sub>2026-12-01</sub>

- *(minor)* Something else.
]]
local NEXT_UPDATE = [[
## 3.2.1
<sub>2026-12-14</sub>

- *(patch)* Another fix.

]]

local function playing(name)
  return {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR", level = 10, xp = 0, maxXp = 1000,
    zone = "Elwynn Forest", deaths = 0,
  }
end

local function crew(options)
  local ns = load()
  local net = ns.FakeNet.new({ clock = NOON, finalBosses = BOSSES, zones = { [1429] = 1429 } })
  local ann = net:add("Ann", { character = playing("Ann"), db = options and options.db, version = "3.1.0", changelog = OLDER })
  local bob = net:add("Bob", { character = playing("Bob") })
  ann:login()
  local code = ann:join()
  bob:login():join(code)
  net:run(SETTLED)
  return net, ann, bob, ns
end

local function slotOf(client)
  return client.core.session.slot
end

local function writeDays(client, ...)
  local slot = slotOf(client)
  slot.diary = slot.diary or {}
  slot.diary.zones = slot.diary.zones or {}
  local visited = slot.diary.zones["Player-0-Bob"] or {}
  slot.diary.zones["Player-0-Bob"] = visited
  for _, day in ipairs({ ... }) do visited[day] = "1429:10" end
end

local function writeHistory(client, count)
  slotOf(client).diary = nil
  local today = math.floor(client.net.clock / DAY)
  for back = 0, count - 1 do writeDays(client, today - back) end
end

local function nextLogin(client, whileAway)
  local net = client.net
  client:logout()
  net:run(60)
  if whileAway then whileAway() end
  client.events = {}
  client:login()
  net:run(SETTLED)
end

local function summaryAfterNews(net, ann, bob)
  nextLogin(ann, function()
    bob:play({ level = bob.character.level + 1 })
    net:run(SETTLED)
  end)
  for _, event in ipairs(ann.events) do
    if event[1] == "awaySummary" then return event[2] end
  end
end

local function rowAfterNews(net, ann, bob)
  local summary = assert(summaryAfterNews(net, ann, bob))
  return summary.story and summary.story.text
end

local function later(client, days)
  client.net:step(client.net.clock + days * DAY)
end

local function mayTellAgain(client)
  later(client, 15)
end

local function clear(clients, encounterId)
  local party = {}
  for i, client in ipairs(clients) do party[i] = { guid = client.character.guid, name = client.name, isPlayer = true } end
  for _, client in ipairs(clients) do
    client.core:encounterEnded({ encounterId = encounterId, instanceType = "party", success = true, party = party })
  end
  clients[1].net:run(SETTLED)
end

describe("The row about Our story in While you were away", function()
  it("isn't there while there's nothing worth reading", function()
    local net, ann, bob = crew()
    writeHistory(ann, 5)
    assert.is_nil(rowAfterNews(net, ann, bob))
  end)

  it("says when Our story began a year ago or more, for two weeks", function()
    for _, case in ipairs({
      { 365, "A year ago, Our story began" }, { 379, "A year ago, Our story began" }, { 380, nil }, { 364, nil },
      { 731, "Two years ago, Our story began" }, { 2192, "6 years ago, Our story began" },
    }) do
      local net, ann, bob = crew()
      writeDays(ann, 20800 - case[1])
      assert.equal(case[2], rowAfterNews(net, ann, bob), case[1] .. " days")
    end
  end)

  it("says 30 days and whole hundreds, while they are new", function()
    for days, words in pairs({
      [30] = "30 days together, all in Our story", [43] = "30 days together, all in Our story",
      [44] = "Our story has 44 new days to read", [113] = "100 days together, all in Our story",
      [200] = "200 days together, all in Our story", [250] = "Our story has 250 new days to read",
    }) do
      local net, ann, bob = crew()
      writeHistory(ann, days)
      assert.equal(words, rowAfterNews(net, ann, bob), days .. " days")
    end
  end)

  it("says the first week once, and only to someone who hasn't opened Our story", function()
    local net, ann, bob = crew()
    writeHistory(ann, 9)
    assert.equal("Our story has its first week in it", rowAfterNews(net, ann, bob))
    mayTellAgain(ann)
    assert.is_nil(rowAfterNews(net, ann, bob))

    net, ann, bob = crew()
    writeHistory(ann, 6)
    ann.core:storyShown()
    writeHistory(ann, 7)
    assert.is_nil(rowAfterNews(net, ann, bob))
  end)

  it("counts the days since the last time, and waits 30 days between", function()
    local net, ann, bob = crew()
    writeHistory(ann, 60)
    assert.equal("Our story has 60 new days to read", rowAfterNews(net, ann, bob))
    later(ann, 20)
    writeHistory(ann, 80)
    assert.is_nil(rowAfterNews(net, ann, bob))
    later(ann, 11)
    writeHistory(ann, 91)
    assert.equal("Our story has 31 new days to read", rowAfterNews(net, ann, bob))
  end)

  it("counts days long ago that no row has told of", function()
    local net, ann, bob = crew()
    writeHistory(ann, 1)
    for day = 1, 10 do writeDays(ann, 20600 + day) end
    ann.core:storyShown()
    slotOf(ann).story.mark = 0
    assert.equal("Our story has 11 new days to read", rowAfterNews(net, ann, bob))
  end)

  it("leaves at least 14 days between two, in all your Crews together", function()
    local net, ann, bob = crew()
    writeHistory(ann, 30)
    assert.truthy(rowAfterNews(net, ann, bob))
    local code = assert(ann.core:startCrew("Ann")).code
    ann:relink()
    bob.core:leaveCrew()
    net:run(SETTLED)
    bob:join(code)
    net:run(SETTLED)
    writeHistory(ann, 100)
    assert.is_nil(rowAfterNews(net, ann, bob))
    mayTellAgain(ann)
    writeHistory(ann, 100)
    assert.equal("100 days together, all in Our story", rowAfterNews(net, ann, bob))
  end)

  it("says only years and whole hundreds after two that weren't opened, until Our story is", function()
    local net, ann, bob = crew()
    for _, days in ipairs({ 9, 30 }) do
      writeHistory(ann, days)
      assert.truthy(rowAfterNews(net, ann, bob))
      later(ann, 31)
    end
    writeHistory(ann, 60)
    assert.is_nil(rowAfterNews(net, ann, bob))
    writeHistory(ann, 101)
    assert.equal("100 days together, all in Our story", rowAfterNews(net, ann, bob))
    later(ann, 31)
    ann.core:storyShown()
    writeHistory(ann, 150)
    assert.equal("Our story has 49 new days to read", rowAfterNews(net, ann, bob))
  end)

  it("is never alone, and never there with the popup or the Diary off", function()
    local net, ann, bob = crew()
    writeHistory(ann, 30)
    nextLogin(ann)
    assert.equal(0, ann:count("awaySummary"))
    ann.core:setSetting("diary", false)
    assert.is_nil(rowAfterNews(net, ann, bob))
    ann.core:setSetting("diary", true)
    ann.core:setSetting("awayPopup", false)
    assert.is_nil(summaryAfterNews(net, ann, bob))
    ann.core:setSetting("awayPopup", true)
    assert.truthy(rowAfterNews(net, ann, bob))
  end)

  it("tells of your first clear once, for two weeks", function()
    local net, ann, bob = crew()
    clear({ ann, bob }, 101)
    assert.equal("Your first clear of The Deadmines is in Our story", rowAfterNews(net, ann, bob))
    mayTellAgain(ann)
    clear({ ann, bob }, 101)
    assert.is_nil(rowAfterNews(net, ann, bob))
    clear({ ann, bob }, 102)
    mayTellAgain(ann)
    assert.is_nil(rowAfterNews(net, ann, bob))
  end)

  it("isn't about a clear a friend had before you", function()
    for _, wait in ipairs({ 1 / 24, 1 }) do
      local net, ann, bob = crew()
      clear({ bob }, 101)
      later(ann, wait)
      clear({ ann, bob }, 101)
      assert.is_nil(rowAfterNews(net, ann, bob))
    end
  end)

  it("drops a first clear when a friend's earlier one arrives late, and tells of the other", function()
    local net, ann, bob = crew()
    ann:logout()
    clear({ bob }, 102)
    bob:logout()
    net:step(net.clock + 3600)
    ann:login()
    net:run(SETTLED)
    clear({ ann }, 101)
    net:step(net.clock + 3600)
    clear({ ann }, 102)
    assert.truthy(slotOf(ann).story.firstClears["Wailing Caverns"])
    bob:login()
    net:run(SETTLED)
    assert.equal("Your first clear of The Deadmines is in Our story", rowAfterNews(net, ann, bob))
  end)

  it("doesn't tell of a first clear the Diary doesn't have", function()
    local net, ann, bob = crew()
    ann.core:setSetting("diary", false)
    clear({ ann, bob }, 101)
    ann.core:setSetting("diary", true)
    assert.is_nil(rowAfterNews(net, ann, bob))
  end)

  it("starts over when the Diary is deleted, but still waits 14 days", function()
    local net, ann, bob = crew()
    writeHistory(ann, 30)
    assert.truthy(rowAfterNews(net, ann, bob))
    ann.core:storyShown()
    ann.core:storyMark()
    later(ann, 1)
    ann.core:deleteDiary()
    writeHistory(ann, 12)
    assert.is_nil(rowAfterNews(net, ann, bob))
    mayTellAgain(ann)
    writeHistory(ann, 14)
    assert.is_nil(rowAfterNews(net, ann, bob))
    mayTellAgain(ann)
    writeHistory(ann, 29)
    assert.equal("Our story has 29 new days to read", rowAfterNews(net, ann, bob))
  end)

  it("isn't an error when what it saved is broken", function()
    local net, ann, bob = crew()
    writeHistory(ann, 9)
    ann.db.story = { openedAt = "x", readAt = {}, saidAt = "x", rowAt = true, ignored = {}, badgeAt = "x" }
    slotOf(ann).story = { mark = "x", years = {}, firstClears = { ["The Deadmines"] = false, ["Wailing Caverns"] = "x" } }
    assert.is_nil(ann.core:storyMark())
    assert.is_nil(rowAfterNews(net, ann, bob))
    ann.db.story, slotOf(ann).story = 7, 7
    assert.equal("new", ann.core:storyMark())
    assert.equal("Our story has its first week in it", rowAfterNews(net, ann, bob))
  end)

  it("takes a clear 10 minutes before yours for another run, and one just after that for the same", function()
    for wait, words in pairs({ [600] = false, [599] = "Your first clear of The Deadmines is in Our story" }) do
      local net, ann, bob = crew()
      bob.core:encounterEnded({ encounterId = 101, instanceType = "party", success = true, party = {} })
      net:run(wait)
      ann.core:encounterEnded({ encounterId = 101, instanceType = "party", success = true, party = {} })
      net:run(SETTLED)
      assert.equal(words or nil, rowAfterNews(net, ann, bob), wait .. " seconds")
    end
  end)

  it("says nothing of history that came with a backup", function()
    for _, days in ipairs({ 9, 365 }) do
      local net, ann, bob = crew()
      local content = { at = net.clock, crews = { {
        code = ann.core:crew().code,
        me = { id = "oldann", version = 1, characters = { { guid = "Player-0-Ann", name = "Ann", level = 10 } } },
        ruleset = {}, diary = { zones = { ["Player-0-Ann"] = {} } },
      } } }
      for day = 1, days do content.crews[1].diary.zones["Player-0-Ann"][tostring(20800 - day)] = "1429:10" end
      assert(ann.core:importBackup({ content = content }))
      ann:relink()
      net:run(SETTLED + 70)
      assert.truthy(ann.core:storyFacts().title:find(days, 1, true), ann.core:storyFacts().title)
      assert.is_nil(rowAfterNews(net, ann, bob), days .. " days")
    end
  end)

  it("keeps what it has said out of the link", function()
    local _, ann = crew()
    writeHistory(ann, 30)
    local before = ann.core:story().text
    ann.core:storyShown()
    assert.equal(before, ann.core:story().text)
  end)
end)

describe("The badge on Our story", function()
  local function updated()
    local net, ann, bob = crew({ db = { changesSeen = "3.1.0" } })
    return ann, net, bob
  end

  it("says New until Our story is opened", function()
    local ann = updated()
    assert.equal("new", ann.core:storyMark())
    ann.core:storyShown()
    assert.is_nil(ann.core:storyMark())
    nextLogin(ann)
    assert.is_nil(ann.core:storyMark())
  end)

  it("goes away 14 days after it first showed", function()
    local ann = updated()
    ann.core:storyMark()
    later(ann, 13)
    assert.equal("new", ann.core:storyMark())
    later(ann, 1)
    assert.is_nil(ann.core:storyMark())
  end)

  it("waits until you have a Crew, and isn't there on a fresh install", function()
    local ns = load()
    local net = ns.FakeNet.new({ clock = NOON })
    local ann = net:add("Ann", { db = { changesSeen = "3.1.0" } }):login()
    assert.is_nil(ann.core:storyMark())
    later(ann, 20)
    ann:join()
    assert.equal("new", ann.core:storyMark())
    local bob = net:add("Bob"):login()
    bob:join()
    assert.is_nil(bob.core:storyMark())
  end)

  it("is a dot while a row is unread, until Our story is opened or for 14 days", function()
    local net, ann, bob = crew()
    writeHistory(ann, 30)
    assert.is_nil(ann.core:storyMark())
    assert.truthy(rowAfterNews(net, ann, bob))
    assert.equal("unread", ann.core:storyMark())
    ann.core:setSetting("diary", false)
    assert.is_nil(ann.core:storyMark())
    ann.core:setSetting("diary", true)
    later(ann, 14)
    assert.is_nil(ann.core:storyMark())
    later(ann, 20)
    writeHistory(ann, 60)
    assert.truthy(rowAfterNews(net, ann, bob))
    ann.core:storyShown()
    assert.is_nil(ann.core:storyMark())
  end)

  it("goes when the Diary is deleted", function()
    local net, ann, bob = crew()
    writeHistory(ann, 30)
    assert.truthy(rowAfterNews(net, ann, bob))
    ann.core:deleteDiary()
    assert.is_nil(ann.core:storyMark())
  end)
end)

describe("The headline about Our story", function()
  local HEADLINE = "Your Crew has a story now"

  local function update(ann, version, changelog)
    ann.version, ann.changelog = version, changelog
    nextLogin(ann)
    local summary
    for _, event in ipairs(ann.events) do
      if event[1] == "awaySummary" then summary = event[2] end
    end
    return summary and summary.update
  end

  it("is said once by the popup, over two updates", function()
    local net, ann, bob = crew()
    local told = update(ann, "3.2.0", STORY_UPDATE .. OLDER)
    assert.equal(HEADLINE, told.lines[1])
    assert.equal(HEADLINE, told.headline.title)
    assert.equal("NEW IN BFF 3.2.0", told.headline.over)
    assert.equal("1 more change", told.more)
    told = update(ann, "3.2.1", NEXT_UPDATE .. STORY_UPDATE .. OLDER)
    assert.is_nil(told.headline)
    assert.equal("Another fix.", told.lines[1])
    writeHistory(ann, 30)
    assert.is_nil(rowAfterNews(net, ann, bob))
    mayTellAgain(ann)
    writeHistory(ann, 30)
    assert.truthy(rowAfterNews(net, ann, bob))
  end)

  it("counts as said with the popup off", function()
    local net, ann, bob = crew()
    ann.core:setSetting("awayPopup", false)
    assert.is_nil(update(ann, "3.2.0", STORY_UPDATE .. OLDER))
    ann.core:setSetting("awayPopup", true)
    assert.is_nil(update(ann, "3.2.1", NEXT_UPDATE .. STORY_UPDATE .. OLDER).headline)
    writeHistory(ann, 30)
    assert.is_nil(rowAfterNews(net, ann, bob))
  end)

  it("is said to someone who jumps over the release", function()
    local _, ann = crew()
    assert.equal("NEW IN BFF 3.2.0", update(ann, "3.2.1", NEXT_UPDATE .. STORY_UPDATE .. OLDER).headline.over)
  end)

  it("is in What's new while the release is new there", function()
    local _, ann = crew()
    assert.is_nil(ann.core:whatsNew().headline)
    update(ann, "3.2.0", STORY_UPDATE .. OLDER)
    ann.core:openWhatsNew()
    local headline = ann.core:whatsNew().headline
    assert.same({ HEADLINE, "Open Our story", "story" }, { headline.title, headline.button, headline.page })
    assert.equal("globe", headline.picture)
    ann.core:leaveWhatsNew()
    assert.is_nil(ann.core:whatsNew().headline)
  end)
end)
