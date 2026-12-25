local load = require("tests.load")

local DAY = 24 * 60 * 60

local function crew(names, options)
  local ns = load()
  local net = ns.FakeNet.new()
  local clients = {}
  for i, name in ipairs(names) do
    clients[i] = net:add(name, options and options[name]):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(20)
  return net, clients, ns, code
end

local function character(name, level, extra)
  local c = {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = level, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for k, v in pairs(extra or {}) do c[k] = v end
  return c
end

local function switchTo(client, name, level, extra)
  client.character = character(name, level, extra)
  client:play()
end

local function skip(net, seconds)
  net:step(net:now() + seconds)
  net:run(5)
end

local function names(rows)
  local result = {}
  for i, row in ipairs(rows) do result[i] = row.name end
  return result
end

local function altNames(row)
  local result = {}
  for i, alt in ipairs(row.alts) do result[i] = alt.name end
  return result
end

local function viewing()
  local net, clients, ns = crew({ "Ann" })
  local core = clients[1].core
  local view = { core = core }
  function view.played(name, level, ago)
    return character(name, level, { lastPlayed = net:now() - ago })
  end
  function view.receive(id, characters, extra, from)
    local record = { id = id, version = net:now(), displayName = id, characters = {} }
    for _, c in ipairs(characters) do record.characters[c.guid] = c end
    for k, v in pairs(extra or {}) do record[k] = v end
    core:received(ns.Codec.encode({ type = "DATA", from = from or "relay000", records = { record } }))
  end
  function view.others(order)
    local result = {}
    for _, row in ipairs(core:rows(order)) do
      if not row.own then result[#result + 1] = row end
    end
    return result
  end
  return view
end

describe("Roster", function()
  describe("Main", function()
    it("is your first Character until you choose one, so an Alt you play shows as on alt", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      net:run(5)
      switchTo(a, "Annalt", 4)
      net:run(5)

      local row = b:rowFor(a)
      assert.equal("Annalt", row.name)
      assert.is_false(row.main)
      assert.is_true(row.onAlt)
      assert.same({ "Ann" }, altNames(row))
      assert.is_true(row.alts[1].main)

      a:logout()
      net:run(2)
      assert.equal("Ann", b:rowFor(a).name)
    end)

    it("is the highest-level Character of a record that names no Main", function()
      local view = viewing()
      view.receive("cat00000", { view.played("Cat", 10, 2 * DAY), view.played("Catalt", 4, DAY) })
      local row = view.others()[1]
      assert.equal("Cat", row.name)
      assert.same({ "Catalt" }, altNames(row))
      assert.is_false(row.alts[1].main)
    end)

    it("goes to the most recently played of the highest-level Characters", function()
      local view = viewing()
      view.receive("cat00000", { view.played("Cat", 10, 2 * DAY), view.played("Catalt", 10, DAY) })
      assert.equal("Catalt", view.others()[1].name)
    end)

    it("is the Character set as Main, shown while offline, everywhere after sync", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      net:run(5)
      switchTo(a, "Annalt", 4)
      net:run(5)
      assert.is_true(a.core:setMain("Player-0-Ann"))
      net:run(5)

      local own = a.core:rows()[1]
      assert.equal("Annalt", own.name)
      assert.is_true(own.onAlt)
      assert.is_true(own.alts[1].main)

      local row = b:rowFor(a)
      assert.equal("Annalt", row.name)
      assert.is_true(row.onAlt)
      assert.is_false(row.main)
      assert.is_true(row.playing)
      assert.is_false(row.alts[1].playing)

      a:logout()
      net:run(2)
      row = b:rowFor(a)
      assert.is_false(row.online)
      assert.equal("Ann", row.name)
      assert.is_true(row.main)
      assert.is_false(row.onAlt)
      assert.is_false(row.playing)
      assert.same({ "Annalt" }, altNames(row))
    end)

    it("can only be one of your own Characters", function()
      local _, clients = crew({ "Ann", "Bob" })
      local a = clients[1]
      local ok, reason = a.core:setMain("Player-0-Bob")
      assert.is_nil(ok)
      assert.equal("unknownCharacter", reason)
      ok, reason = a.core:setMain(nil)
      assert.is_nil(ok)
      assert.equal("unknownCharacter", reason)
    end)
  end)

  describe("removing your own Alt", function()
    local function announcements(client)
      local count = 0
      for _, day in ipairs(client.core:feed().days) do
        for _, entry in ipairs(day.entries) do
          if entry.kind == "newCharacter" and entry.guid == "Player-0-Annalt" then count = count + 1 end
        end
      end
      return count
    end

    it("rejects an Alt on another install, even when also held locally", function()
      local view = viewing()
      local core = view.core
      local id = core:rows()[1].memberId
      local guid = "Player-0-Annalt"
      view.receive("away0000", { view.played("Ann", 8, DAY), view.played("Annalt", 4, DAY) })
      assert.same({ nil, "otherInstall" }, { core:canRemoveAlt(id, guid) })
      core:updateOwn(character("Annalt", 5))
      core:updateOwn(character("Ann", 10))
      assert.same({ nil, "otherInstall" }, { core:removeAlt(id, guid) })
    end)

    it("syncs removal with the Crew and adds the Alt back when played again", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      a:logout()
      switchTo(a, "Annalt", 4)
      a:login()
      net:run(15)
      a:logout()
      switchTo(a, "Ann", 10)
      a:login()
      net:run(15)
      assert.same({ "Annalt" }, altNames(b:rowFor(a)))
      assert.equal(1, announcements(a))
      assert.equal(1, announcements(b))

      local memberId = a.core:rows()[1].memberId
      assert.is_nil(a.core:removeAlt("oldCrew", "Player-0-Annalt"))
      assert.is_true(a.core:removeAlt(memberId, "Player-0-Annalt"))
      assert.same({}, altNames(a.core:rows()[1]))
      net:run(5)
      assert.same({}, altNames(b:rowFor(a)))
      assert.is_true(b:rowFor(a).main)

      a:logout()
      switchTo(a, "Annalt", 4)
      a:login()
      net:run(15)
      assert.equal("Annalt", b:rowFor(a).name)
      assert.same({ "Ann" }, altNames(b:rowFor(a)))
      assert.equal(1, announcements(a))
      assert.equal(1, announcements(b))
    end)

    it("protects the Main, the current Alt and other Members' Characters", function()
      local _, clients = crew({ "Ann", "Bob" })
      local a = clients[1]
      switchTo(a, "Annalt", 4)
      local memberId = a.core:rows()[1].memberId
      assert.is_nil(a.core:removeAlt(memberId, "Player-0-Ann"))
      assert.is_nil(a.core:removeAlt(memberId, "Player-0-Annalt"))
      assert.is_nil(a.core:removeAlt(memberId, "Player-0-Bob"))
      assert.same({ "Ann" }, altNames(a.core:rows()[1]))
    end)
  end)

  describe("online", function()
    it("shows the row with an online dot, and Last seen from the owner's clock", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      assert.is_true(b:rowFor(a).online)

      net:run(60)
      a:logout()
      local loggedOut = net:now()
      net:run(2)
      local row = b:rowFor(a)
      assert.is_false(row.online)
      assert.is_true(row.lastSeen <= loggedOut)
      assert.is_true(row.lastSeen >= loggedOut - 5 * 60)
      assert.equal(row.lastSeen, row.lastPlayed)
      assert.equal(net:now() - row.lastSeen, row.sinceSeen)
    end)

    -- WoW: on Forever the channel names a leaving Character "Ann Smith",
    -- while UnitName gives only "Ann".
    it("shows a Member offline when their Character leaves by first and last name", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      a:logout(true)
      net.queue[#net.queue + 1] = { from = a, gone = "Ann Smith" }
      net:run(2)
      assert.is_false(b:rowFor(a).online)
    end)

    it("words Last seen: online, or how long ago, and nothing on your own row", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      assert.equal("online", b:rowFor(a).lastSeenText)
      assert.is_nil(b.core:rows()[1].lastSeenText)
      assert.is_nil(b.core:crew().status)

      switchTo(a, "Jaina", 12)
      net:run(5)
      skip(net, 3 * 60 * 60)
      a:logout()
      skip(net, 2 * DAY)
      local row = b:rowFor(a)
      assert.equal("2d ago", row.lastSeenText)
      assert.same({ "Jaina" }, altNames(row))
      assert.equal("2d ago", row.alts[1].lastSeenText)
    end)

    it("tells /bff report each other Member's presence, channel names and where their record came from", function()
      local net, clients, ns = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local zed = character("Zed", 5, { lastName = "Stone", lastPlayed = net:now() - 30 })
      local otherZed = character("Zed", 9, { guid = "Player-0-Zed2", lastPlayed = net:now() - 30 })
      b.core:received(ns.Codec.encode({ type = "DATA", from = a.memberId, records = {
        { id = "zed00000", version = net:now() - 30, characters = { [zed.guid] = zed } },
        { id = "zed00001", version = net:now() + 2, characters = { [otherZed.guid] = otherZed } },
      } }))

      local report = b.core:presenceReport({ "ann", "zed", "nobody" })
      local members = report.members
      assert.equal(3, #members)
      local ann, stranger = members[1], members[2]
      assert.equal(0, members[3].recordAge)
      assert.same({
        ann = { { id = a.memberId, name = "Ann" } },
        zed = { { id = "zed00000", name = "Zed" }, { id = "zed00001", name = "Zed" } },
        nobody = {},
      }, report.matches)
      assert.same({ "Ann", a.memberId, "online", true, { "ann" }, true },
        { ann.name, ann.id, ann.state, ann.inChannel, ann.channelNames, ann.heardAgo < 60 })
      assert.same({
        id = "zed00000", name = "Zed", state = "offline", inChannel = false,
        channelNames = { "zed", "zed stone" }, recordAge = 30, via = "Ann",
      }, stranger)

      a:lockdown(true)
      net:run(13 * 60)
      assert.equal("quiet", b.core:presenceReport({}).members[1].state)
    end)
  end)

  describe("can play with you", function()
    local function levels(annLevel, bobLevel)
      return crew({ "Ann", "Bob" }, {
        Ann = { character = character("Ann", annLevel) },
        Bob = { character = character("Bob", bobLevel) },
      })
    end

    it("marks a Character within 3 levels of the one you play", function()
      local _, clients = levels(20, 23)
      local a, b = clients[1], clients[2]
      assert.is_true(a:rowFor(b).canPlay)
      assert.is_true(b:rowFor(a).canPlay)
      assert.is_false(a.core:rows()[1].canPlay)
    end)

    it("does not mark one 4 levels away", function()
      local _, clients = levels(20, 24)
      assert.is_false(clients[1]:rowFor(clients[2]).canPlay)
    end)

    it("counts Alts, and says when only a hidden Alt matches", function()
      local net, clients = levels(20, 40)
      local a, b = clients[1], clients[2]
      net:run(5)
      switchTo(b, "Bobalt", 18)
      net:run(5)
      b.core:setMain("Player-0-Bob")
      net:run(5)
      b:logout()
      net:run(2)

      local row = a:rowFor(b)
      assert.equal("Bob", row.name)
      assert.is_false(row.canPlay)
      assert.is_true(row.altsCanPlay)
      assert.is_true(row.alts[1].canPlay)
    end)
  end)

  describe("sorting", function()
    local function fiveOthers()
      local net, clients = crew({ "Ann", "Bea", "Cid", "Dot", "Eve", "Fay" }, {
        Ann = { character = character("Ann", 20) },
        Bea = { character = character("Bea", 30) },
        Cid = { character = character("Cid", 21) },
        Dot = { character = character("Dot", 19) },
        Eve = { character = character("Eve", 45) },
        Fay = { character = character("Fay", 50) },
      })
      clients[4]:logout()
      skip(net, DAY)
      clients[5]:logout()
      skip(net, 60 * 60)
      clients[6]:logout()
      net:run(60)
      return net, clients
    end

    it("puts your own row first, then online, can play and Last seen", function()
      local _, clients = fiveOthers()
      local expected = { "Ann", "Cid", "Bea", "Dot", "Fay", "Eve" }
      assert.same(expected, names(clients[1].core:rows()))
      assert.same(expected, names(clients[1].core:rows("online")))
      assert.is_true(clients[1].core:rows()[1].own)
    end)

    it("sorts by level, highest first", function()
      local _, clients = fiveOthers()
      assert.same({ "Ann", "Fay", "Eve", "Bea", "Cid", "Dot" }, names(clients[1].core:rows("level")))
    end)

    it("sorts by display name", function()
      local _, clients = fiveOthers()
      assert.same({ "Ann", "Bea", "Cid", "Dot", "Eve", "Fay" }, names(clients[1].core:rows("name")))
    end)
  end)

  describe("30-day hide", function()
    it("hides Characters unseen for 30 days and counts them", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      switchTo(b, "Bobalt", 12)
      net:run(5)
      b:logout()
      c:logout()
      skip(net, 29 * DAY)
      assert.same({ "Bobalt" }, altNames(a:rowFor(b)))
      assert.equal(0, a.core:rosterCounts().hidden)

      b:login()
      skip(net, 2 * DAY)
      assert.same({}, a:rowFor(b).alts)
      assert.is_nil(a:rowFor(c))
      assert.equal(2, a.core:rosterCounts().hidden)
    end)

    it("hides your own Alts too", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a = clients[1]
      switchTo(a, "Annalt", 12)
      net:run(5)
      skip(net, 31 * DAY)
      assert.same({}, a.core:rows()[1].alts)
      assert.equal(1, a.core:rosterCounts().hidden)
    end)
  end)

  describe("summary", function()
    it("counts Members online, all Members, and who can play with you now", function()
      local net, clients = crew({ "Ann", "Bob", "Cid", "Dan" }, {
        Ann = { character = character("Ann", 20) },
        Bob = { character = character("Bob", 21) },
        Cid = { character = character("Cid", 40) },
        Dan = { character = character("Dan", 22) },
      })
      clients[4]:logout()
      net:run(2)
      assert.same({ online = 2, members = 3, canPlay = 1, hidden = 0, spares = 0, header = "3 of 4 by the fire" }, clients[1].core:rosterCounts())
    end)
  end)

  describe("tooltip details", function()
    it("gives deaths, XP and who the news came through", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      c:logout()
      a:play({ level = 11, deaths = 2, xp = 40 })
      net:run(5)
      a:logout()
      net:run(2)
      c:login()
      net:run(20)

      local row = c:rowFor(a)
      assert.equal(11, row.level)
      assert.equal(2, row.deaths)
      assert.equal(40, row.xp)
      assert.equal(4, row.xpPercent)
      assert.equal("Bob", row.via)
      assert.is_nil(c:rowFor(b).via)
    end)

    it("stops naming the relay once the owner's own copy arrives", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, c = clients[1], clients[3]
      c:logout()
      a:play({ level = 11 })
      net:run(5)
      a:logout()
      net:run(2)
      c:login()
      net:run(20)
      assert.equal("Bob", c:rowFor(a).via)

      a:login()
      net:run(20)
      assert.is_nil(c:rowFor(a).via)
    end)
  end)

  describe("Remove", function()
    local function copiesSent(net, ns, mark, from, id)
      local count = 0
      for i = mark + 1, #net.wire do
        local message = ns.Codec.decode(net.wire[i].message)
        if net.wire[i].from == from and message.type == "DATA" then
          for _, record in ipairs(message.records) do
            if record.id == id then count = count + 1 end
          end
        end
      end
      return count
    end

    it("hides a Member locally only, and stops relaying them", function()
      local net, clients, ns = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      assert.is_true(a.core:removeMember(b.memberId))
      assert.is_nil(a:rowFor(b))
      assert.same({ { memberId = b.memberId, displayName = "Bob" } }, a.core:removed())
      net:run(2)
      assert.is_table(c:rowFor(b))

      c:logout()
      b:play({ level = 11 })
      net:run(5)
      assert.is_nil(a:rowFor(b))
      b:logout()
      net:run(2)

      local mark = #net.wire
      c:login()
      net:run(20)
      assert.equal(10, c:rowFor(b).level)
      for i = mark + 1, #net.wire do
        local message = ns.Codec.decode(net.wire[i].message)
        if net.wire[i].from == "Ann" and message.type == "DATA" then
          for _, record in ipairs(message.records) do
            assert.are_not.equal(b.memberId, record.id)
          end
        end
      end
    end)

    it("sends no DIGEST meant only to fetch a Member removed meanwhile", function()
      local net, clients, ns = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      a:logout()
      b:play({ level = 11 })
      net:run(5)
      b:logout()
      c:logout()
      net:run(2)
      a:login()
      net:run(10)

      c:login()
      net:step()
      a.core:removeMember(b.memberId)
      local mark = #net.wire
      net:run(10)
      for k = mark + 1, #net.wire do
        if net.wire[k].from == "Ann" then
          assert.are_not.equal("DIGEST", ns.Codec.decode(net.wire[k].message).type)
        end
      end
    end)

    it("lists the Member in DIGESTs, so peers don't send them back to you", function()
      local net, clients, ns = crew({ "Ann", "Bob", "Cid" })
      local a, b = clients[1], clients[2]
      a.core:removeMember(b.memberId)

      local mark = #net.wire
      net:run(5 * 60)
      assert.equal(0, copiesSent(net, ns, mark, "Cid", b.memberId))

      b:play({ level = 11 })
      net:run(5)
      b:logout()
      mark = #net.wire
      net:run(5 * 60)
      assert.equal(0, copiesSent(net, ns, mark, "Cid", b.memberId))
      assert.is_nil(a:rowFor(b))
    end)

    it("gets a Member removed before versions were kept sent once more, then quiet", function()
      local net, clients, ns = crew({ "Ann", "Bob", "Cid" })
      local a, b = clients[1], clients[2]
      a.core:removeMember(b.memberId)
      b:logout()
      a:slot().removed[b.memberId].version = nil
      a:reload()

      local mark = #net.wire
      net:run(2 * 60)
      assert.equal(1, copiesSent(net, ns, mark, "Cid", b.memberId))
      mark = #net.wire
      net:run(5 * 60)
      assert.equal(0, copiesSent(net, ns, mark, "Cid", b.memberId))
      assert.is_nil(a:rowFor(b))
    end)

    it("keeps the Member out across a reload, even when others relay them", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b = clients[1], clients[2]
      a.core:removeMember(b.memberId)
      a:reload()
      b:play({ level = 11 })
      net:run(20)
      assert.is_nil(a:rowFor(b))
    end)

    it("brings the Member back on re-add, from whoever holds them", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b = clients[1], clients[2]
      a.core:removeMember(b.memberId)
      b:play({ level = 11 })
      net:run(5)
      b:logout()
      net:run(2)

      assert.is_true(a.core:readdMember(b.memberId))
      assert.same({}, a.core:removed())
      net:run(10)
      local row = a:rowFor(b)
      assert.is_table(row)
      assert.equal(11, row.level)
    end)

    it("can't remove yourself or someone unknown", function()
      local _, clients = crew({ "Ann", "Bob" })
      local a = clients[1]
      assert.same({ nil, "unknownMember" }, { a.core:removeMember(a.memberId) })
      assert.same({ nil, "unknownMember" }, { a.core:removeMember("nobody") })
      assert.same({ nil, "unknownMember" }, { a.core:readdMember("nobody") })
    end)
  end)

  describe("one person on two installs", function()
    local function levelsOf(row)
      local result = { [row.name] = row.level }
      for _, alt in ipairs(row.alts) do result[alt.name] = alt.level end
      return result
    end

    it("shows two records with the same Characters as one row, the latest record's name, each Character's newest copy", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, 2 * DAY), view.played("Catalt", 3, 5 * DAY) })
      view.receive("away0000", { view.played("Cat", 8, 4 * DAY), view.played("Catalt", 4, 1 * DAY) })
      local rows = view.others()
      assert.equal(1, #rows)
      assert.equal("away0000", rows[1].memberId)
      assert.equal("away0000", rows[1].displayName)
      assert.same({ Cat = 10, Catalt = 4 }, levelsOf(rows[1]))
      assert.equal("Cat", rows[1].name)
    end)

    it("keeps the chosen record's Main when it's among the merged Characters", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, 2 * DAY) })
      view.receive("away0000", { view.played("Cat", 8, 4 * DAY), view.played("Catalt", 4, DAY) }, { main = "Player-0-Cat" })
      local row = view.others()[1]
      assert.equal("Cat", row.name)
      assert.equal(10, row.level)
    end)

    it("picks the lower Member id when both records were played at the same time", function()
      local view = viewing()
      view.receive("bbbb0000", { view.played("Cat", 10, DAY) })
      view.receive("aaaa0000", { view.played("Cat", 10, DAY) })
      local rows = view.others()
      assert.equal(1, #rows)
      assert.equal("aaaa0000", rows[1].memberId)
    end)

    it("shows only your own row when your record shares a Character, with the other record's extra Characters", function()
      local view = viewing()
      local own = view.core:rows()[1].memberId
      view.receive("away0000", { view.played("Ann", 8, DAY), view.played("Annalt", 4, DAY) })
      local rows = view.core:rows()
      assert.equal(1, #rows)
      assert.is_true(rows[1].own)
      assert.equal(own, rows[1].memberId)
      assert.same({ Ann = 10, Annalt = 4 }, levelsOf(rows[1]))
    end)

    it("folds records that share Characters in a chain", function()
      local view = viewing()
      view.receive("aaaa0000", { view.played("Cat", 10, 3 * DAY), view.played("Catalt", 3, 3 * DAY) })
      view.receive("bbbb0000", { view.played("Catalt", 4, 2 * DAY), view.played("Catmage", 5, 2 * DAY) })
      view.receive("cccc0000", { view.played("Catmage", 6, DAY) })
      local rows = view.others()
      assert.equal(1, #rows)
      assert.equal("cccc0000", rows[1].memberId)
      assert.same({ Cat = 10, Catalt = 4, Catmage = 6 }, levelsOf(rows[1]))
    end)

    it("shows the row online when any record in it is", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, 0) })
      view.receive("away0000", { view.played("Cat", 8, DAY) }, nil, "away0000")
      local rows = view.others()
      assert.equal(1, #rows)
      assert.equal("home0000", rows[1].memberId)
      assert.is_true(rows[1].online)
      assert.is_false(rows[1].quiet)
    end)

    it("doesn't fold anything into a record that left", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, DAY) })
      view.receive("gone0000", { view.played("Cat", 12, 0), view.played("Catalt", 4, 0) }, { left = true })
      local rows = view.others()
      assert.equal(1, #rows)
      assert.equal("home0000", rows[1].memberId)
      assert.same({ Cat = 10 }, levelsOf(rows[1]))
    end)

    it("leaves Members with no shared Characters as they are", function()
      local view = viewing()
      view.receive("aaaa0000", { view.played("Cat", 10, DAY), view.played("Catalt", 3, 2 * DAY) }, { main = "Player-0-Catalt" })
      view.receive("bbbb0000", { view.played("Bob", 12, 3 * DAY) })
      local rows = view.others("name")
      assert.equal(2, #rows)
      assert.same({ "aaaa0000", "bbbb0000" }, { rows[1].memberId, rows[2].memberId })
      assert.equal("Catalt", rows[1].name)
      assert.same({ "Cat" }, altNames(rows[1]))
      assert.equal("Bob", rows[2].name)
    end)

    it("gives /bff report each record's own presence and the one row's verdict they're shown under", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, 2 * DAY) }, nil, "home0000")
      view.receive("away0000", { view.played("Cat", 8, DAY) })
      view.receive("bbbb0000", { view.played("Bob", 12, DAY) })
      local rows = view.others()
      assert.same({ { "away0000", true }, { "bbbb0000", false } },
        { { rows[1].memberId, rows[1].online }, { rows[2].memberId, rows[2].online } })

      local byId = {}
      for _, member in ipairs(view.core:presenceReport({}).members) do byId[member.id] = member end
      assert.same({ "online", "offline" }, { byId.home0000.state, byId.away0000.state })
      assert.same({ id = "away0000", state = "online" }, byId.home0000.shownAs)
      assert.same({ id = "away0000", state = "online" }, byId.away0000.shownAs)
      assert.is_nil(byId.bbbb0000.shownAs)

      view.receive("old00000", { view.played("Dot", 5, 35 * DAY) })
      view.receive("old00001", { view.played("Dot", 5, 32 * DAY) })
      for _, member in ipairs(view.core:presenceReport({}).members) do byId[member.id] = member end
      assert.is_nil(byId.old00000.shownAs)
      assert.is_nil(byId.old00001.shownAs)
    end)

    it("counts a Member on two installs once, and their Characters hidden once", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, DAY), view.played("Catold", 2, 40 * DAY) })
      view.receive("away0000", {
        view.played("Cat", 8, 2 * DAY), view.played("Catold", 2, 45 * DAY), view.played("Catalt", 4, 3 * DAY),
      })
      view.receive("bbbb0000", { view.played("Bob", 12, DAY) })
      local counts = view.core:rosterCounts()
      assert.equal(2, counts.members)
      assert.equal(1, counts.hidden)
    end)

    it("doesn't count a Character hidden when another record played it lately", function()
      local view = viewing()
      view.receive("home0000", { view.played("Cat", 10, DAY), view.played("Catalt", 3, 40 * DAY) })
      view.receive("away0000", { view.played("Catalt", 4, 2 * DAY) })
      assert.equal(0, view.core:rosterCounts().hidden)
      assert.same({ Cat = 10, Catalt = 4 }, levelsOf(view.others()[1]))
    end)
  end)

  describe("XP percent", function()
    local Roster = load().Roster

    it("rounds down XP toward the next level", function()
      assert.equal(62, Roster.xpPercent({ level = 26, xp = 629, maxXp = 1000 }, 60))
    end)

    it("is nil at max level, whatever the game reports", function()
      assert.is_nil(Roster.xpPercent({ level = 60, xp = 0, maxXp = 1000 }, 60))
    end)

    it("is nil without a max XP", function()
      assert.is_nil(Roster.xpPercent({ level = 10, xp = 5, maxXp = 0 }, 60))
      assert.is_nil(Roster.xpPercent({ level = 10 }, 60))
    end)
  end)
end)

describe("Roster change watch", function()
  local function ledger(records)
    return {
      records = function() return pairs(records) end,
      record = function(_, id) return records[id] end,
      lastHeard = function() return nil end,
      inChannel = function() return false end,
    }
  end

  local function ids(watch)
    local list = {}
    for id in pairs(watch.version) do list[#list + 1] = id end
    table.sort(list)
    return list
  end

  it("notices a record swapped for another in the same tick, and forgets the gone one", function()
    local ns = load()
    local records = { a = { id = "a", version = 1 }, b = { id = "b", version = 1 } }
    local watch = ns.Roster.changeWatch()
    assert.is_true(ns.Roster.changed(ledger(records), 100, watch))
    assert.is_false(ns.Roster.changed(ledger(records), 101, watch))

    records.b = nil
    records.c = { id = "c", version = 1 }

    assert.is_true(ns.Roster.changed(ledger(records), 102, watch))
    assert.same({ "a", "c" }, ids(watch))
    assert.is_false(ns.Roster.changed(ledger(records), 103, watch))
  end)
end)
