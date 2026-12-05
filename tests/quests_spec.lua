local load = require("tests.load")

local DEFIAS, BANDANAS, WORGEN, WATCH, HERMIT, BLACKROCK = 155, 214, 221, 56, 57, 20
local TITLES = {
  [DEFIAS] = "The Defias Brotherhood",
  [BANDANAS] = "Red Silk Bandanas",
  [WORGEN] = "Worgen in the Woods",
  [WATCH] = "The Night Watch",
  [HERMIT] = "The Hermit",
  [BLACKROCK] = "Blackrock Menace",
}

local function character(name, level, extra)
  local c = {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = level, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for k, v in pairs(extra or {}) do c[k] = v end
  return c
end

local function crew(members, options)
  local ns = load()
  local net = ns.FakeNet.new({ questTitles = (options or {}).titles or TITLES, questTags = (options or {}).tags })
  local clients = {}
  for i, member in ipairs(members) do
    clients[i] = net:add(member[1], { character = character(member[1], member[2], member[3]),
      gossip = member.gossip }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(20)
  return net, clients, ns
end

local function log(...)
  local headers, quests, headerOf = {}, {}, {}
  for i = 1, select("#", ...) do
    local quest = select(i, ...)
    local zone = quest[3]
    if not headerOf[zone] then
      headers[#headers + 1] = zone
      headerOf[zone] = #headers
    end
    quests[#quests + 1] = { id = quest[1], level = quest[2], header = headerOf[zone], shareable = quest[4] == true }
  end
  return { headers = headers, quests = quests }
end

local function questIn(view, id)
  for _, zone in ipairs(view.zones or {}) do
    for _, quest in ipairs(zone.quests) do
      if quest.id == id then return quest, zone end
    end
  end
  return nil
end

local function ids(view)
  local list = {}
  for _, zone in ipairs(view.zones or {}) do
    for _, quest in ipairs(zone.quests) do list[#list + 1] = quest.id end
  end
  return list
end

local function zoneIn(view, name)
  for _, zone in ipairs(view.zones or {}) do
    if zone.name == name then return zone end
  end
  return nil
end

local function whoText(entry)
  local parts = {}
  for i, segment in ipairs(entry.who or entry.summary) do parts[i] = segment.text end
  return table.concat(parts)
end

local function idOf(client, other)
  return client:rowFor(other).memberId
end

local function tabFor(view, text)
  for _, tab in ipairs(view.tabs) do
    if tab.text == text then return tab end
  end
  return nil
end

local function friendView(client, other)
  return client.core:quests(idOf(client, other))
end

describe("Quests", function()
  describe("read from the game", function()
    local Quests
    before_each(function() Quests = load().Quests end)

    local function game(entries, options)
      options = options or {}
      return {
        getNumEntries = function()
          if options.fail then error("no quest log") end
          return #entries
        end,
        getInfo = function(index) return entries[index] end,
        isPushable = function(id) return options.pushable ~= nil and options.pushable[id] == true end,
        isSecret = options.secret,
      }
    end

    local function header(title) return { title = title, isHeader = true } end
    local function quest(id, level, extra)
      local info = { title = "Quest " .. id, questID = id, level = level, isHeader = false }
      for k, v in pairs(extra or {}) do info[k] = v end
      return info
    end

    it("maps zone headers and quests, each header once", function()
      local api = game({ header("Westfall"), quest(DEFIAS, 22), quest(BANDANAS, 24), header("Duskwood"),
        quest(WORGEN, 24), quest(99, 20, { isHidden = true }), quest(98, 20, { isTask = true }) },
        { pushable = { [DEFIAS] = true } })
      local read = Quests.read(api)
      assert.same({ "Westfall", "Duskwood" }, read.headers)
      assert.same({
        { id = DEFIAS, level = 22, header = 1, shareable = true },
        { id = BANDANAS, level = 24, header = 1, shareable = false },
        { id = WORGEN, level = 24, header = 2, shareable = false },
      }, read.quests)
    end)

    it("keeps at most 40 quests", function()
      local entries = { header("Westfall") }
      for id = 1, 45 do entries[#entries + 1] = quest(id, 10) end
      local read = Quests.read(game(entries))
      assert.equal(40, #read.quests)
      assert.equal(40, read.quests[40].id)
    end)

    it("keeps the last good log when a value is secret or the read errors", function()
      local last = Quests.read(game({ header("Westfall"), quest(DEFIAS, 22) }))
      local secret = function(value) return value == BANDANAS end
      assert.equal(last, Quests.read(game({ header("Westfall"), quest(BANDANAS, 24) }, { secret = secret }), last))
      assert.equal(last, Quests.read(game({}, { fail = true }), last))
    end)

    it("reads nothing before its first good read", function()
      local secret = function(value) return value == 2 end
      assert.is_nil(Quests.read(game({ header("Westfall"), quest(DEFIAS, 22) }, { secret = secret })))
      assert.is_nil(Quests.read(game({}, { fail = true })))
    end)
  end)

  describe("in a Crew", function()
    it("shows your log on Yours, with the friends who have each quest", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall", true }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood" }))
      net:run(70)

      local view = c[2].core:quests("yours")
      assert.equal("yours", view.tab)
      local shared, zone = questIn(view, DEFIAS)
      assert.equal("Westfall", zone.name)
      assert.equal("The Defias Brotherhood", shared.title)
      assert.equal("Ann", whoText(shared))
      assert.equal("WARRIOR", shared.who[1].classFilename)
      assert.is_true(shared.inLog)
      assert.equal("only you", whoText((questIn(view, WORGEN))))
      assert.is_nil(questIn(view, BANDANAS))
      assert.equal(2, tabFor(view, "Yours").count)
    end)

    it("shows a friend's log on their tab, with where you stand on each quest", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      c[2].questsDone = { [WATCH] = true }
      c[1]:quests(log({ WORGEN, 24, "Duskwood" }, { WATCH, 25, "Duskwood" }, { HERMIT, 28, "Duskwood" },
        { BLACKROCK, 16, "Redridge Mountains" }, { DEFIAS, 17, "Westfall", true }))
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      net:run(70)
      local view = friendView(c[2], c[1])
      assert.equal("Ann · level 24 · in Elwynn Forest", view.header)
      assert.equal("in your log", whoText((questIn(view, WORGEN))))
      assert.is_nil(questIn(view, WORGEN).flagTip)
      local done = questIn(view, WATCH)
      assert.equal("done", whoText(done))
      assert.is_true(done.faded)
      assert.equal("", whoText((questIn(view, HERMIT))))
      assert.equal("", whoText((questIn(view, BLACKROCK))))
      local pickup = questIn(view, DEFIAS)
      assert.equal("Ann can share it", whoText(pickup))
      assert.equal("Ann can share it in a party, if you've done the quests before it", pickup.tip[#pickup.tip])
    end)

    it("puts shared quests first on Yours, whatever the friend's level", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 30 } })
      c[1]:quests(log({ WATCH, 25, "Duskwood" }, { HERMIT, 28, "Duskwood" }, { WORGEN, 24, "Duskwood" }))
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      c[3]:quests(log({ HERMIT, 28, "Duskwood" }))
      net:run(70)
      local view = c[1].core:quests("yours")
      assert.same({ WORGEN, HERMIT, WATCH }, ids(view))
      assert.equal("Cat", whoText((questIn(view, HERMIT))))
      assert.same({ "Bob: Bob · level 23" }, questIn(view, WORGEN).tip)
      assert.same({ "Only in your log" }, questIn(view, WATCH).tip)
    end)

    it("says in a friend's tab who else has a quest", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 24 } })
      c[1]:quests(log())
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      c[3]:quests(log({ WORGEN, 24, "Duskwood" }))
      net:run(70)
      local quest = questIn(friendView(c[1], c[2]), WORGEN)
      assert.same({ "Not in your log, not done yet, and around your level", "Also in Cat's log" }, quest.tip)
    end)

    it("gives a friend's tab the log of the Character they played last, marked as an alt", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      c[1]:quests(log())
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      net:run(70)
      assert.truthy(questIn(friendView(c[1], c[2]), WORGEN))

      assert(c[2].core:setMain(c[2].character.guid))
      c[2].character = character("Brannoc", 25)
      c[2].questLog = nil
      c[2]:play()
      c[2]:quests(log({ WATCH, 25, "Duskwood" }))
      net:run(70)
      local view = friendView(c[1], c[2])
      assert.is_nil(questIn(view, WORGEN))
      assert.truthy(questIn(view, WATCH))
      assert.equal("Brannoc (alt) · level 25 · in Elwynn Forest", view.header)
      assert.equal(3, #view.tabs)
      assert.equal("Brannoc (alt) · level 25", tabFor(view, "Bob").tip[1])
    end)

    it("leaves out Members the Roster hides", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 24 } })
      c[1]:quests(log())
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      c[3]:quests(log({ WATCH, 25, "Duskwood" }))
      net:run(70)
      c[3].core:leaveCrew()
      net:run(70)
      local view = c[1].core:quests()
      assert.truthy(tabFor(view, "Bob"))
      assert.is_nil(tabFor(view, "Cat"))
    end)

    it("opens on Flagged when anyone has flagged a quest, else on Yours", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      local view = c[1].core:quests()
      assert.equal("yours", view.tab)
      assert.is_true(tabFor(view, "Yours").on)
      assert.equal(0, tabFor(view, "Flagged").count)
      c[2].core:setQuestTogether(DEFIAS, true)
      net:run(5)
      view = c[1].core:quests()
      assert.equal("flagged", view.tab)
      assert.equal(1, tabFor(view, "Flagged").count)
      assert.equal("yours", c[1].core:quests("yours").tab)
      assert.equal("flagged", c[1].core:quests("nobody").tab)
      assert.truthy(c[1].core:quests("flagged").note == nil)
    end)

    it("lists every flagged quest on Flagged, with where you stand", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 25 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood", true }))
      c[3]:quests(log({ HERMIT, 40, "Duskwood" }))
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      c[2].core:setQuestTogether(DEFIAS, true)
      c[2].core:setQuestTogether(WORGEN, true)
      c[3].core:setQuestTogether(HERMIT, true)
      net:run(5)
      local view = c[1].core:quests("flagged")
      assert.same({ DEFIAS, WORGEN, HERMIT }, ids(view))
      assert.equal("You and Bob want to do it together", whoText((questIn(view, DEFIAS))))
      assert.equal("Bob wants to do it together · Bob can share it",
        whoText((questIn(view, WORGEN))))
      assert.equal("Cat wants to do it together", whoText((questIn(view, HERMIT))))
      c[1].questsDone = { [WORGEN] = true }
      local done = questIn(c[1].core:quests("flagged"), WORGEN)
      assert.equal("Bob wants to do it together · done", whoText(done))
      assert.is_true(done.faded)
      for _, zone in ipairs(view.zones) do assert.is_true(zone.open) end
    end)

    it("says so on Flagged when nothing is flagged", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local view = c[1].core:quests("flagged")
      assert.same({}, view.zones)
      assert.is_nil(view.note)
      assert.equal("The board is bare", view.empty.title)
    end)

    it("opens every zone of a short log, and only the zone you're in and flagged zones of a long one", function()
      local net, c = crew({ { "Ann", 24, { zone = "Duskwood" } }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      for _, zone in ipairs(c[1].core:quests("yours").zones) do assert.is_true(zone.open) end

      local quests = { { DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood" }, { BANDANAS, 24, "The Deadmines" } }
      for i = 1, 12 do quests[#quests + 1] = { 3000 + i, 24, "Zone " .. (i % 3) } end
      c[1]:quests(log(unpack(quests)))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      net:run(70)
      c[1].core:setQuestTogether(BANDANAS, true)
      local view = c[1].core:quests("yours")
      assert.is_true(zoneIn(view, "Duskwood").open)
      assert.is_true(zoneIn(view, "The Deadmines").open)
      assert.is_false(zoneIn(view, "Westfall").open)
      assert.is_false(zoneIn(view, "Zone 1").open)
      assert.equal("Bob", whoText(zoneIn(view, "Westfall")))
      assert.equal("1 flagged · Bob", whoText(zoneIn(view, "The Deadmines")))
      assert.equal(1, zoneIn(view, "Westfall").count)
      assert.equal("", whoText(zoneIn(view, "Zone 1")))
    end)

    it("sums up a friend's zone by what's in your log and what they can share", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      c[1]:quests(log({ WORGEN, 24, "Duskwood" }))
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }, { WATCH, 25, "Duskwood", true }, { HERMIT, 26, "Duskwood" }))
      net:run(70)
      assert.equal("1 in your log · 1 Bob can share", whoText(zoneIn(friendView(c[1], c[2]), "Duskwood")))
    end)

    it("sends a together mark right away, shows it to friends, and drops it when the quest is handed in", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)

      assert.is_true(c[1].core:setQuestTogether(DEFIAS, true))
      assert.is_true(questIn(c[1].core:quests("yours"), DEFIAS).together)
      net:run(5)
      local shared = questIn(c[2].core:quests("yours"), DEFIAS)
      assert.equal("Ann wants to do it together", whoText(shared))
      assert.is_true(shared.who[1].gold)
      assert.equal("Ann wants to do it together · in your log", whoText((questIn(friendView(c[2], c[1]), DEFIAS))))

      c[1]:questRemoved(DEFIAS)
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }))
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }, { DEFIAS, 22, "Westfall" }))
      net:run(70)
      assert.is_false(questIn(c[1].core:quests("yours"), DEFIAS).together)
      assert.equal("Ann", whoText((questIn(c[2].core:quests("yours"), DEFIAS))))
    end)

    it("keeps a together mark through a read that misses the quest", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log())
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }))
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }, { DEFIAS, 22, "Westfall" }))
      net:run(70)
      assert.is_true(questIn(c[1].core:quests("yours"), DEFIAS).together)
      assert.equal("Ann wants to do it together", whoText((questIn(friendView(c[2], c[1]), DEFIAS))))
    end)

    it("drops a together mark once the quest reads as done", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      c[1].questsDone = { [DEFIAS] = true }
      c[1]:quests(log())
      c[1].questsDone = {}
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      assert.is_false(questIn(c[1].core:quests("yours"), DEFIAS).together)
    end)

    it("clears a together mark right away when you take it off", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      net:run(5)
      assert.is_true(c[1].core:setQuestTogether(DEFIAS, false))
      assert.is_false(questIn(c[1].core:quests("yours"), DEFIAS).together)
      net:run(5)
      assert.equal("Ann", whoText((questIn(c[2].core:quests("yours"), DEFIAS))))
    end)

    it("keeps together marks over a reload", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      c[1]:reload()
      net:run(5)
      assert.is_true(questIn(c[1].core:quests("yours"), DEFIAS).together)
    end)

    it("refuses a together mark on a quest that isn't in your log", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }))
      net:run(70)
      assert.same({ false, "notInLog" }, { c[1].core:setQuestTogether(DEFIAS, true) })
    end)

    it("sends a change to the log with the next send, within a minute", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log())
      c[2]:quests(log())
      net:run(70)
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(5)
      assert.is_nil(questIn(friendView(c[2], c[1]), DEFIAS))
      net:run(60)
      assert.truthy(questIn(friendView(c[2], c[1]), DEFIAS))
    end)

    it("heads a friend's tab with their Character and where they are, with Whisper and Invite", function()
      local net, c = crew({ { "Ann", 24, { zone = "Darkshire" } }, { "Bob", 23, { zone = "Westfall" } } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood" }))
      local quests = { { DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood" } }
      for i = 1, 12 do quests[#quests + 1] = { 3000 + i, 24, "Zone " .. (i % 3) } end
      c[2]:quests(log(unpack(quests)))
      net:run(70)
      local view = friendView(c[1], c[2])
      assert.equal("Bob · level 23 · in Westfall", view.header)
      assert.equal("Whisper Bob", view.whisper.text)
      assert.equal("Bob", view.whisper.fullName)
      assert.equal("Bob", view.invite.fullName)
      assert.is_true(zoneIn(view, "Westfall").open)
      assert.is_false(zoneIn(view, "Duskwood").open)
    end)

    it("shows Loading… until the game has a quest's name", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } }, { titles = {} })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local quest = questIn(c[1].core:quests("yours"), DEFIAS)
      assert.equal("Loading…", quest.title)
      assert.is_true(quest.loading)
      net.questTitles[DEFIAS] = "The Defias Brotherhood"
      quest = questIn(c[1].core:quests("yours"), DEFIAS)
      assert.equal("The Defias Brotherhood", quest.title)
      assert.is_nil(quest.loading)
    end)

    it("names a quest the game can't load by its ID instead of loading forever", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } }, { titles = { [DEFIAS] = false } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local quest = questIn(c[1].core:quests("yours"), DEFIAS)
      assert.equal("Quest " .. DEFIAS, quest.title)
      assert.is_nil(quest.loading)
    end)

    it("tags a dungeon or raid quest with the game's own word, on every tab", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } }, { tags = { [BANDANAS] = "Dungeon", [BLACKROCK] = "Raid" } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ BANDANAS, 24, "The Deadmines" }, { BLACKROCK, 58, "Blackrock Spire" }))
      net:run(70)
      c[2].core:setQuestTogether(BANDANAS, true)
      net:run(5)
      local yours = c[1].core:quests("yours")
      assert.equal("Dungeon", questIn(yours, BANDANAS).tag)
      assert.equal("Red Silk Bandanas", questIn(yours, BANDANAS).title)
      assert.is_nil(questIn(yours, DEFIAS).tag)
      assert.equal("Dungeon", questIn(c[1].core:quests("flagged"), BANDANAS).tag)
      local friend = friendView(c[1], c[2])
      assert.equal("Dungeon", questIn(friend, BANDANAS).tag)
      assert.equal("Raid", questIn(friend, BLACKROCK).tag)
    end)

    it("leaves out a blank tag, and the tag of a quest still loading", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } },
        { titles = { [BANDANAS] = "Red Silk Bandanas" }, tags = { [BANDANAS] = "", [DEFIAS] = "Dungeon" } })
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }, { DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local view = c[1].core:quests("yours")
      assert.is_nil(questIn(view, BANDANAS).tag)
      assert.is_true(questIn(view, DEFIAS).loading)
      assert.is_nil(questIn(view, DEFIAS).tag)
      net.questTitles[DEFIAS] = "The Defias Brotherhood"
      assert.equal("Dungeon", questIn(c[1].core:quests("yours"), DEFIAS).tag)
    end)

    it("ignores a malformed log from another client and keeps the rest of the record", function()
      local net, c, ns = crew({ { "Ann", 22 }, { "Cat", 23 } })
      c[1]:quests(log())
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      local function send(id, quests)
        local guid = "Player-0-" .. id
        c[1].core:received(ns.Codec.encode({
          type = "DATA", from = id,
          records = { { id = id, version = net:now(), displayName = id, quests = quests, characters = {
            [guid] = { guid = guid, name = id, level = 20, lastPlayed = net:now() },
          } } },
        }))
      end
      send("junklog", "junk")
      send("badquest", { c = "Player-0-badquest", h = { "Westfall" }, q = { { "x", 22, 1 } } })
      send("badheader", { c = "Player-0-badheader", h = { "Westfall" }, q = { { DEFIAS, 22, 2 } } })
      assert.equal(20, c[1]:rowFor({ memberId = "junklog" }).level)
      for _, id in ipairs({ "junklog", "badquest", "badheader" }) do
        local view = c[1].core:quests(id)
        assert.equal(("Couldn't read %s's quest log."):format(id), view.note)
        assert.is_true(tabFor(view, id).unknown)
        assert.equal("Couldn't read their quest log", tabFor(view, id).tip[1])
      end
      assert.truthy(questIn(friendView(c[1], c[2]), DEFIAS))
    end)

    it("counts the quests in common for the Character tooltip", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }, { WORGEN, 24, "Duskwood" }))
      net:run(70)
      assert.equal("2 quests in common", c[1]:rowFor(c[2]).sharedQuestsText)
    end)

    it("says so on Yours when no friend has shared a quest log yet", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      local view = c[1].core:quests()
      assert.equal("yours", view.tab)
      assert.truthy(view.note:find("No friend has shared a quest log yet", 1, true))
      assert.equal("only you", whoText((questIn(view, DEFIAS))))
      assert.equal("No quest log shared yet", tabFor(view, "Bob").tip[1])
    end)

    it("shows your own log when no one else is in the Crew", function()
      local ns = load()
      local net = ns.FakeNet.new({ questTitles = TITLES })
      local ann = net:add("Ann", { character = character("Ann", 22) }):login()
      ann:join()
      ann:quests(log({ DEFIAS, 22, "Westfall" }))
      local view = ann.core:quests()
      assert.equal("yours", view.tab)
      assert.equal(2, #view.tabs)
      assert.truthy(view.note:find("No one else in the Crew yet", 1, true))
      assert.truthy(questIn(view, DEFIAS))
    end)

    it("keeps syncing with a Member on an older BFF, who passes the log on", function()
      local legacy = {}
      assert(loadfile("tests/fixtures/legacy_gossip.lua"))("BFF", legacy)
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23, gossip = legacy.Gossip }, { "Cat", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[3]:quests(log())
      net:run(70)
      net.drop = function(_, from, to) return from == "Ann" and to == "Cat" end
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[1]:play({ level = 23 })
      net:run(200)
      assert.equal(23, c[2]:rowFor(c[1]).level)
      assert.truthy(questIn(friendView(c[3], c[1]), BANDANAS))
    end)

    it("adds about one chunk to a DATA for a full log, and no new kind of message", function()
      local function dataSize(withLog)
        local net, c = crew({ { "Ann", 30 }, { "Bob", 30 } })
        if withLog then
          local quests = {}
          for i = 1, 40 do quests[i] = { 24000 + i * 37, 20 + i % 15, "Zone " .. (i % 8) } end
          c[1]:quests(log(unpack(quests)))
          c[1].core:setQuestTogether(24000 + 37, true)
        end
        net:run(70)
        local mark = #net.wire
        c[1]:play({ level = 31 })
        net:run(70)
        local sizes, kinds = 0, {}
        for _, message in ipairs(net:sent(mark, "Ann")) do
          kinds[message.type] = true
          if message.type == "DATA" then sizes = math.max(sizes, message.size) end
        end
        return sizes, kinds
      end
      local Framing = load().Framing
      local without, kindsWithout = dataSize(false)
      local with, kindsWith = dataSize(true)
      assert.is_true(with - without <= 300, ("a full log adds %d bytes"):format(with - without))
      assert.is_true(Framing.count(with) - Framing.count(without) <= 1)
      for kind in pairs(kindsWith) do assert.is_true(kindsWithout[kind], kind) end
    end)
  end)
end)
