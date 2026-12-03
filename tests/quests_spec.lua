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
  local net = ns.FakeNet.new({ questTitles = (options or {}).titles or TITLES })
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

local function section(view, key)
  for _, s in ipairs(view.sections) do
    if s.key == key then return s end
  end
  return nil
end

local function zonesOf(view, key)
  local found = section(view, key)
  local zones = {}
  for _, zone in ipairs(found.zones) do zones[#zones + 1] = zone end
  for _, zone in ipairs(found.rest and found.rest.zones or {}) do zones[#zones + 1] = zone end
  return zones
end

local function questIn(view, key, id)
  for _, zone in ipairs(zonesOf(view, key)) do
    for _, quest in ipairs(zone.quests) do
      if quest.id == id then return quest, zone.name end
    end
  end
  return nil
end

local function ids(view, key)
  local list = {}
  for _, zone in ipairs(zonesOf(view, key)) do
    for _, quest in ipairs(zone.quests) do list[#list + 1] = quest.id end
  end
  return list
end

local function whoText(quest)
  local parts = {}
  for i, segment in ipairs(quest.who) do parts[i] = segment.text end
  return table.concat(parts)
end

local function idOf(client, other)
  return client:rowFor(other).memberId
end

local function pickerEntry(view, name)
  for _, member in ipairs(view.with.members) do
    if member.text == name then return member end
  end
  return nil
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
    it("shares your log with friends, and shows what you could pick up", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall", true }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { WORGEN, 24, "Duskwood" }))
      net:run(70)

      local view = c[2].core:quests()
      local shared, zone = questIn(view, "yours", DEFIAS)
      assert.equal("Westfall", zone)
      assert.equal("The Defias Brotherhood", shared.title)
      assert.equal("Ann", whoText(shared))
      assert.equal("Ann", shared.who[1].text)
      assert.equal("WARRIOR", shared.who[1].classFilename)
      assert.equal("only you", whoText((questIn(view, "yours", WORGEN))))

      local pickup, where = questIn(view, "pickup", BANDANAS)
      assert.equal("The Deadmines", where)
      assert.equal("Ann", whoText(pickup))
      assert.is_nil(questIn(view, "pickup", DEFIAS))
      assert.equal(2, section(view, "yours").count)
      assert.equal(1, section(view, "pickup").count)
    end)

    it("says when a friend can share a quest, if you've done the quests before it", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall", true }))
      c[2]:quests(log())
      net:run(70)
      local pickup = questIn(c[2].core:quests(), "pickup", DEFIAS)
      assert.equal("Ann · Ann can share it", whoText(pickup))
      assert.equal("Ann can share it in a party, if you've done the quests before it", pickup.tip[#pickup.tip])
    end)

    it("leaves quests you've done or that don't suit your level out of what you could pick up", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      c[2].questsDone = { [WATCH] = true }
      c[1]:quests(log({ WORGEN, 24, "Duskwood" }, { WATCH, 25, "Duskwood" }, { HERMIT, 28, "Duskwood" },
        { BLACKROCK, 16, "Redridge Mountains" }, { DEFIAS, 17, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local list = ids(c[2].core:quests(), "pickup")
      table.sort(list)
      assert.same({ DEFIAS, WORGEN }, list)
    end)

    it("puts quests you can do together first, and dims a friend too far from your level", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 30 } })
      c[1]:quests(log({ WATCH, 25, "Duskwood" }, { HERMIT, 28, "Duskwood" }, { WORGEN, 24, "Duskwood" }))
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      c[3]:quests(log({ HERMIT, 28, "Duskwood" }))
      net:run(70)
      local view = c[1].core:quests()
      assert.same({ WORGEN, HERMIT, WATCH }, ids(view, "yours"))
      local far = questIn(view, "yours", HERMIT)
      assert.is_true(far.far)
      assert.equal("Cat", whoText(far))
      assert.equal("Cat: Cat · level 30 · 6 levels apart", far.tip[1])
      assert.is_true(far.who[1].far)
      assert.is_nil(questIn(view, "yours", WORGEN).far)
      assert.same({ "Bob: Bob · level 23", "Not in Cat's log" }, questIn(view, "yours", WORGEN).tip)
    end)

    it("words a friend's side as not in their log", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      c[1]:quests(log({ WATCH, 25, "Duskwood", true }))
      c[2]:quests(log())
      net:run(70)
      local view = c[1].core:quests({ idOf(c[1], c[2]) })
      local quest = questIn(view, "yours", WATCH)
      assert.equal("not in Bob's log", whoText(quest))
      assert.same({ "Not in Bob's log", "You can share this in a party" }, quest.tip)
    end)

    it("replaces a friend's log with the Character they played last, marked as an alt", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      net:run(70)
      assert.truthy(questIn(c[1].core:quests(), "pickup", WORGEN))

      assert(c[2].core:setMain(c[2].character.guid))
      c[2].character = character("Brannoc", 25)
      c[2].questLog = nil
      c[2]:play()
      c[2]:quests(log({ WATCH, 25, "Duskwood" }))
      net:run(70)
      local view = c[1].core:quests()
      assert.is_nil(questIn(view, "pickup", WORGEN))
      local quest = questIn(view, "pickup", WATCH)
      assert.equal("Bob", whoText(quest))
      assert.equal("Bob: Brannoc (alt) · level 25", quest.tip[2])
      assert.equal(1, #view.with.members)
      assert.equal("Brannoc (alt) · level 25", pickerEntry(view, "Bob").tip[1])
    end)

    it("leaves out Members the Roster hides", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 24 } })
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }))
      c[3]:quests(log({ WATCH, 25, "Duskwood" }))
      net:run(70)
      c[3].core:leaveCrew()
      net:run(70)
      local view = c[1].core:quests()
      assert.is_nil(pickerEntry(view, "Cat"))
      assert.is_nil(questIn(view, "pickup", WATCH))
      assert.truthy(questIn(view, "pickup", WORGEN))
    end)

    it("narrows to the Members picked and fades your other quests", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 }, { "Cat", 25 } })
      c[1]:quests(log({ WORGEN, 24, "Duskwood" }, { WATCH, 25, "Duskwood" }))
      c[2]:quests(log({ WORGEN, 24, "Duskwood" }, { DEFIAS, 22, "Westfall" }))
      c[3]:quests(log({ WATCH, 25, "Duskwood" }, { HERMIT, 26, "Duskwood" }))
      net:run(70)
      local bob = idOf(c[1], c[2])
      local view = c[1].core:quests({ bob })
      assert.same({ bob }, view.selected)
      assert.is_true(pickerEntry(view, "Bob").on)
      assert.is_false(view.with.everyone.on)
      assert.is_true(questIn(view, "yours", WATCH).faded)
      assert.is_nil(questIn(view, "yours", WORGEN).faded)
      local yours = section(view, "yours")
      assert.equal("1 not in Bob's log", yours.rest.text)
      assert.equal(WATCH, yours.rest.zones[1].quests[1].id)
      assert.equal(1, #yours.zones)
      assert.same({ DEFIAS }, ids(view, "pickup"))

      assert.same({ bob, idOf(c[1], c[3]) }, c[1].core.selectQuests({ bob }, { idOf(c[1], c[3]) }, true))
      assert.same({}, c[1].core.selectQuests({ bob }, { bob }, false))
    end)

    it("sends a together mark right away, shows it to friends, and drops it when the quest leaves the log", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)

      assert.is_true(c[1].core:setQuestTogether(DEFIAS, true))
      assert.is_true(questIn(c[1].core:quests(), "yours", DEFIAS).together)
      net:run(5)
      local shared = questIn(c[2].core:quests(), "yours", DEFIAS)
      assert.equal("Ann wants to do it together", whoText(shared))
      assert.is_true(shared.who[1].gold)

      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }))
      c[1]:quests(log({ BANDANAS, 24, "The Deadmines" }, { DEFIAS, 22, "Westfall" }))
      net:run(70)
      assert.is_false(questIn(c[1].core:quests(), "yours", DEFIAS).together)
      assert.equal("Ann", whoText((questIn(c[2].core:quests(), "yours", DEFIAS))))
    end)

    it("clears a together mark right away when you take it off", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      net:run(5)
      assert.is_true(c[1].core:setQuestTogether(DEFIAS, false))
      assert.is_false(questIn(c[1].core:quests(), "yours", DEFIAS).together)
      net:run(5)
      assert.equal("Ann", whoText((questIn(c[2].core:quests(), "yours", DEFIAS))))
    end)

    it("keeps together marks over a reload", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      c[1].core:setQuestTogether(DEFIAS, true)
      c[1]:reload()
      net:run(5)
      assert.is_true(questIn(c[1].core:quests(), "yours", DEFIAS).together)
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
      assert.is_nil(questIn(c[2].core:quests(), "pickup", DEFIAS))
      net:run(60)
      assert.truthy(questIn(c[2].core:quests(), "pickup", DEFIAS))
    end)

    it("plans where to meet with the Members picked, together marks first", function()
      local net, c = crew({ { "Ann", 24, { zone = "Darkshire" } }, { "Bob", 23, { zone = "Westfall" } } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }, { WORGEN, 24, "Duskwood" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }, { WATCH, 25, "Westfall" },
        { WORGEN, 24, "Duskwood" }))
      net:run(70)
      local bob = idOf(c[1], c[2])
      local plan = c[1].core:quests({ bob }).plan
      assert.equal("Westfall", plan.zone)
      assert.equal("Meet in Westfall: 2 quests to do together. Bob is in Westfall.", plan.text)
      assert.equal("Whisper Bob", plan.whisper.text)
      assert.equal("Bob", plan.whisper.fullName)
      assert.equal("Bob", plan.invite.fullName)

      c[2].core:setQuestTogether(WORGEN, true)
      net:run(5)
      plan = c[1].core:quests({ bob }).plan
      assert.equal("Duskwood", plan.zone)
      assert.equal("Meet in Duskwood: 1 quest to do together, 1 wants company. Bob is in Westfall.",
        plan.text)
    end)

    it("says when a zone will suit a friend picked, and that their quests are greyed", function()
      local net, c = crew({ { "Ann", 24 }, { "Cat", 16 } })
      c[1]:quests(log({ HERMIT, 28, "Duskwood" }))
      c[2]:quests(log({ HERMIT, 28, "Duskwood" }))
      net:run(70)
      local plan = c[1].core:quests({ idOf(c[1], c[2]) }).plan
      assert.equal("Meet in Duskwood: 1 shared quest. Cat is in Elwynn Forest.", plan.text)
      assert.same({ "Duskwood's quests fit Cat in 8 levels", "Cat is 8 levels from you, so quests with Cat are greyed",
        "Click to go to Duskwood in the list" }, plan.tip)
    end)

    it("says when a zone will suit you as well as the friends picked", function()
      local net, c = crew({ { "Ann", 20 }, { "Bob", 22 } })
      c[1]:quests(log({ HERMIT, 30, "Duskwood" }))
      c[2]:quests(log({ HERMIT, 30, "Duskwood" }))
      net:run(70)
      local plan = c[1].core:quests({ idOf(c[1], c[2]) }).plan
      assert.equal("Duskwood's quests fit you in 6 levels", plan.tip[1])
      assert.equal("Duskwood's quests fit Bob in 4 levels", plan.tip[2])
    end)

    it("says when you usually both play, from Play times", function()
      local net, c = crew({ { "Ann", 24 }, { "Bob", 23 } })
      local PlayTimes = load().PlayTimes
      local now = net.clock
      local monday = now - (now + 3 * 86400) % PlayTimes.WEEK
      local function played(client, day, hour)
        local slots = {}
        slots[(day - 1) * 24 + hour + 1] = 1200
        local weeks = {}
        for age = 0, 3 do weeks[PlayTimes.week(monday) - age] = slots end
        client.db.crews[next(client.db.crews)].playTimes = { since = now - 40 * 86400, weeks = weeks }
      end
      for _, client in ipairs(c) do
        played(client, 4, 20)
        client:reload()
      end
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      local plan = c[1].core:quests({ idOf(c[1], c[2]) }).plan
      assert.equal("You both usually play Thu, 20–21", plan.tip[1])
    end)

    it("shows Loading… until the game has a quest's name", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } }, { titles = {} })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local quest = questIn(c[1].core:quests(), "yours", DEFIAS)
      assert.equal("Loading…", quest.title)
      assert.is_true(quest.loading)
      net.questTitles[DEFIAS] = "The Defias Brotherhood"
      quest = questIn(c[1].core:quests(), "yours", DEFIAS)
      assert.equal("The Defias Brotherhood", quest.title)
      assert.is_nil(quest.loading)
    end)

    it("names a quest the game can't load by its ID instead of loading forever", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } }, { titles = { [DEFIAS] = false } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      c[2]:quests(log())
      net:run(70)
      local quest = questIn(c[1].core:quests(), "yours", DEFIAS)
      assert.equal("Quest " .. DEFIAS, quest.title)
      assert.is_nil(quest.loading)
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
      local view = c[1].core:quests()
      assert.equal(20, c[1]:rowFor({ memberId = "junklog" }).level)
      assert.same({ "Couldn't read junklog's quest log.", "Couldn't read badquest's quest log.",
        "Couldn't read badheader's quest log." }, (function()
          local sorted = {}
          for _, note in ipairs(view.notes) do sorted[#sorted + 1] = note end
          local order = { junklog = 1, badquest = 2, badheader = 3 }
          table.sort(sorted, function(a, b) return order[a:match("read (%w+)'s")] < order[b:match("read (%w+)'s")] end)
          return sorted
        end)())
      assert.is_true(pickerEntry(view, "badquest").unknown)
      assert.equal("Couldn't read their quest log", pickerEntry(view, "badquest").tip[1])
      assert.truthy(questIn(view, "pickup", DEFIAS))
    end)

    it("counts the quests in common for the Character tooltip", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }))
      c[2]:quests(log({ DEFIAS, 22, "Westfall" }, { BANDANAS, 24, "The Deadmines" }, { WORGEN, 24, "Duskwood" }))
      net:run(70)
      assert.equal("2 quests in common", c[1]:rowFor(c[2]).sharedQuestsText)
    end)

    it("says so when no friend has shared a quest log yet", function()
      local net, c = crew({ { "Ann", 22 }, { "Bob", 23 } })
      c[1]:quests(log({ DEFIAS, 22, "Westfall" }))
      net:run(70)
      local view = c[1].core:quests()
      assert.equal("No quests shared yet", view.empty.title)
      assert.equal("Your own quests: 1 in Ann's log.", view.empty.note)
      assert.is_nil(view.sections)
      assert.equal("No quest log shared yet", pickerEntry(view, "Bob").tip[1])
    end)

    it("says so when no one else is in the Crew", function()
      local ns = load()
      local net = ns.FakeNet.new()
      local ann = net:add("Ann"):login()
      ann:join()
      assert.equal("No one to quest with yet", ann.core:quests().empty.title)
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
      assert.truthy(questIn(c[3].core:quests(), "pickup", BANDANAS))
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
