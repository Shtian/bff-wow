local load = require("tests.load")

local DAY = 24 * 60 * 60
local COLUMNS = 300

local function character(name, extra)
  local c = {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for k, v in pairs(extra or {}) do c[k] = v end
  return c
end

local function crew(names, options, netOptions)
  local ns = load()
  local net = ns.FakeNet.new(netOptions)
  local clients = {}
  for i, name in ipairs(names) do
    local o = options and options[name] or {}
    o.character = o.character or character(name)
    clients[i] = net:add(name, o):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, ns, code
end

local function skip(net, seconds)
  net:step(net:now() + seconds)
  net:run(5)
end

local function actorFor(view, client)
  for _, actor in ipairs(view.actors) do
    if actor.memberId == client.memberId then return actor end
  end
  return nil
end

local function gravesOf(view, client)
  local list = {}
  for _, grave in ipairs(view.graves) do
    if grave.memberId == client.memberId then list[#list + 1] = grave end
  end
  return list
end

local function entries(client)
  local all = {}
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do all[#all + 1] = entry end
  end
  return all
end

local function entry(client, text)
  for _, candidate in ipairs(entries(client)) do
    if candidate.text == text then return candidate end
  end
  error(("%s has no entry %q"):format(client.name, text))
end

local layout = load().Core.CAMP_LAYOUT
local seasons = load().Core.SEASONS

local function assertApart(list, columns, at)
  local left, right = -math.floor(columns / 2), columns - math.floor(columns / 2)
  for i, span in ipairs(list) do
    assert.is_true(span[1] >= left and span[2] <= right, "out of the band " .. at)
    assert.is_true(span[2] <= -layout.fire or span[1] >= layout.fire, "on the fire " .. at)
    for j = i + 1, #list do
      local other = list[j]
      assert.is_true(span[2] <= other[1] or other[2] <= span[1], "overlap " .. at)
    end
  end
end

local function spans(view)
  local list = {}
  for _, actor in ipairs(view.actors) do
    list[#list + 1] = { actor.x, actor.x + actor.width }
    if actor.pet then list[#list + 1] = { actor.pet.x, actor.pet.x + layout.pet } end
  end
  for _, grave in ipairs(view.graves) do
    list[#list + 1] = { grave.x, grave.x + layout.grave }
  end
  return list
end

describe("The Camp", function()
  it("seats online Members by the fire and puts offline ones to sleep", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" })
    local a, b, c = clients[1], clients[2], clients[3]
    local view = a.core:camp(COLUMNS)
    assert.equal("seated", actorFor(view, b).pose)
    assert.equal("seated", actorFor(view, c).pose)

    b:logout()
    net:run(2)
    view = a.core:camp(COLUMNS)
    assert.equal("asleep", actorFor(view, b).pose)

    c.ticks = false
    c:lockdown(true)
    skip(net, 13 * 60)
    assert.equal("seated", actorFor(a.core:camp(COLUMNS), c).pose)
    assert.equal("by the fire · quiet", a:rowFor(c).status)
    assert.same({ "You: by the fire", "Cid: by the fire · quiet" }, a.core:pocketCamp().tooltip.lines)

    c:lockdown(false)
    c.ticks = true
    net:run(10)
    assert.equal("seated", actorFor(a.core:camp(COLUMNS), c).pose)
    assert.equal("by the fire", a:rowFor(c).status)
  end)

  it("always seats you, labelled You, and others by display name", function()
    local net, clients = crew({ "Ann", "Bob" }, { Bob = { character = character("Bobby", { classFilename = "MAGE" }) } })
    local a, b = clients[1], clients[2]
    a:lockdown(true)
    skip(net, 20 * 60)
    local view = a.core:camp(COLUMNS)
    local you = view.actors[1]
    assert.same({ "seated", "You", true }, { you.pose, you.label, you.you })
    local bob = actorFor(view, b)
    assert.equal("Bob", bob.label)
    assert.equal("MAGE", bob.classFilename)
    assert.is_nil(bob.you)
  end)

  it("leaves out Members who left, were Removed or are hidden after 30 days", function()
    local net, clients = crew({ "Ann", "Bob", "Cid", "Dee" })
    local a, b, c, d = clients[1], clients[2], clients[3], clients[4]
    assert.equal(4, #a.core:camp(COLUMNS).actors)
    b.core:leaveCrew()
    net:run(10)
    a.core:removeMember(c.memberId)
    d:logout()
    skip(net, 31 * DAY)
    local view = a.core:camp(COLUMNS)
    assert.equal(1, #view.actors)
    assert.is_true(view.actors[1].you)
  end)

  it("shows a Member once, with the class of the Character the Roster shows", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:play(character("Bobalt", { guid = "Player-0-Bobalt", classFilename = "PRIEST" }))
    net:run(15)
    local view = a.core:camp(COLUMNS)
    assert.equal(2, #view.actors)
    assert.equal("PRIEST", actorFor(view, b).classFilename)

    b:logout()
    net:run(2)
    assert.equal(a:rowFor(b).classFilename, actorFor(a.core:camp(COLUMNS), b).classFilename)
  end)

  it("fits online Members first, then the most recently seen sleepers, and counts the rest", function()
    local names = { "Ann", "Bob", "Cid", "Dee", "Eve", "Fay", "Gus", "Hal", "Ivy", "Jon" }
    local net, clients = crew(names)
    local a = clients[1]
    for i = 4, 10 do
      clients[i]:logout()
      net:run(60)
    end
    local view = a.core:camp(128)
    assert.equal("seated", actorFor(view, clients[2]).pose)
    assert.equal("seated", actorFor(view, clients[3]).pose)
    local shown = #view.actors
    assert.is_true(shown < 10)
    assert.equal(10 - shown, view.more)
    assert.equal(("+%d more"):format(10 - shown), view.moreText)
    for i = 10, 4, -1 do
      local expected = (10 - i) < shown - 3
      assert.equal(expected, actorFor(view, clients[i]) ~= nil, clients[i].name)
    end
    assert.is_nil(a.core:camp(375).more)
  end)

  it("never overlaps anything, keeps it inside the band, and drops the tent when there's no room", function()
    local names = { "Ann", "Bob", "Cid", "Dee", "Eve", "Fay", "Gus", "Hal" }
    local net, clients = crew(names)
    local pets = { "cat", "dog", "owl", "frog", "rabbit", "fox", "cat", "dog" }
    for i, client in ipairs(clients) do client.core:setLook({ pet = pets[i] }) end
    net:run(5)
    clients[5]:logout()
    clients[6]:logout()
    clients[2]:play({ deaths = 2 })
    clients[6]:login()
    clients[6]:play({ deaths = 1 })
    net:run(15)
    clients[6]:logout()
    net:run(5)
    local a = clients[1]
    local sawTent, sawNoTent, sawPets = false, false, false
    local sawDecor, sawNoDecor = {}, {}
    for columns = 128, 375 do
      a.core:forceSeason("off")
      local plain = a.core:camp(columns)
      for _, season in ipairs(seasons) do
        a.core:forceSeason(season.key)
        local view = a.core:camp(columns)
        local at = ("%s at %d"):format(season.key, columns)
        assert.same(spans(plain), spans(view), "decor moved someone: " .. at)
        assert.same({ plain.tent, plain.more }, { view.tent, view.more }, "decor took the tent's room: " .. at)
        local list = spans(view)
        if view.tent then list[#list + 1] = { view.tent.x, view.tent.x + layout.tent } end
        for i, piece in ipairs(view.decor or {}) do
          assert.equal(season.decor[i], piece.key, at)
          assert.is_truthy(view.tent, "decor without the tent: " .. at)
          list[#list + 1] = { piece.x, piece.x + layout[piece.key] }
        end
        if view.decor then sawDecor[season.key] = true else sawNoDecor[season.key] = true end
        assertApart(list, columns, at)
      end
      local list = spans(plain)
      for _, actor in ipairs(plain.actors) do sawPets = sawPets or actor.pet ~= nil end
      if plain.tent then
        list[#list + 1] = { plain.tent.x, plain.tent.x + layout.tent }
        sawTent = true
      else
        sawNoTent = true
      end
      assertApart(list, columns, ("at %d"):format(columns))
      local labels = {}
      for _, actor in ipairs(plain.actors) do
        local centre = actor.x + actor.width / 2
        labels[#labels + 1] = { centre - actor.labelWidth / 2, centre + actor.labelWidth / 2 }
      end
      for i, label in ipairs(labels) do
        for j = i + 1, #labels do
          assert.is_true(label[2] <= labels[j][1] or labels[j][2] <= label[1], ("labels overlap at %d"):format(columns))
        end
      end
    end
    assert.is_true(sawTent)
    assert.is_true(sawNoTent)
    assert.is_true(sawPets)
    for _, season in ipairs(seasons) do
      local placed = #season.decor > 0
      assert.equal(placed, sawDecor[season.key] == true, season.key)
      assert.is_true(sawNoDecor[season.key], season.key)
    end
  end)

  it("never moves anyone or the tent for a prize, and seats a guest only where there's room", function()
    local net, clients = crew({ "Ann", "Bob", "Cid", "Dee", "Eve" })
    clients[5]:logout()
    net:run(60)
    local a = clients[1]
    a.core:setLook({ pet = "fox" })
    a.core:forceSeason("winter")
    local sawGuest, sawNoGuest = false, false
    for columns = 128, 375 do
      a.core:forcePrize("off")
      local plain = a.core:camp(columns)
      for _, prize in ipairs({ "bard", "whelp", "gold", "feast", "fair" }) do
        a.core:forcePrize(prize)
        local view = a.core:camp(columns)
        local at = ("%s at %d"):format(prize, columns)
        assert.same(spans(plain), spans(view), at)
        assert.same({ plain.tent, plain.more }, { view.tent, view.more }, at)
        local list = spans(view)
        if view.tent then list[#list + 1] = { view.tent.x, view.tent.x + layout.tent } end
        for _, piece in ipairs(view.decor or {}) do list[#list + 1] = { piece.x, piece.x + layout[piece.key] } end
        local guest = view.guest
        if guest then list[#list + 1] = { guest.x, guest.x + (guest.key == "bard" and layout.seated or layout.whelp) } end
        if prize == "whelp" then sawGuest, sawNoGuest = sawGuest or guest ~= nil, sawNoGuest or guest == nil end
        assertApart(list, columns, at)
        for _, stand in ipairs(view.stands or {}) do
          assertApart({ { stand.x, stand.x + layout[stand.key] } }, columns, at)
        end
      end
    end
    assert.is_true(sawGuest)
    assert.is_true(sawNoGuest)
  end)

  it("leaves out a season's piece where the feast or the fair stands, and keeps it elsewhere", function()
    local _, clients = crew({ "Ann", "Bob" })
    local core = clients[1].core
    local kept, dropped = 0, 0
    for _, season in ipairs({ "winter", "autumn", "midsummer" }) do
      core:forceSeason(season)
      for columns = 128, 375 do
        core:forcePrize("off")
        local plain = core:camp(columns).decor
        for _, prize in ipairs({ "feast", "fair" }) do
          core:forcePrize(prize)
          local view = core:camp(columns)
          if view.decor then kept = kept + 1 elseif plain then dropped = dropped + 1 end
          for _, piece in ipairs(view.decor or {}) do
            for _, stand in ipairs(view.stands) do
              local apart = piece.x + layout[piece.key] <= stand.x or stand.x + layout[stand.key] <= piece.x
              assert.is_true(apart or stand.key == "balloon", ("%s, %s at %d"):format(season, prize, columns))
            end
          end
        end
      end
    end
    assert.is_true(kept > 0)
    assert.is_true(dropped > 0)
  end)

  describe("graves", function()
    it("mark each death in the last day, beside the Member, and go after it", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      b:play({ deaths = 1 })
      net:run(15)
      local view = a.core:camp(COLUMNS)
      local graves = gravesOf(view, b)
      assert.equal(1, #graves)
      local bob = actorFor(view, b)
      local gap = math.min(math.abs(graves[1].x - (bob.x + bob.width)), math.abs(bob.x - (graves[1].x + layout.grave)))
      assert.is_true(gap <= 4)

      b:play({ deaths = 2 })
      net:run(15)
      assert.equal(2, #gravesOf(a.core:camp(COLUMNS), b))

      skip(net, DAY)
      assert.equal(0, #gravesOf(a.core:camp(COLUMNS), b))
    end)

    it("count a death entry as its deaths, capped at 2 a Member and 4 in all", function()
      local net, clients = crew({ "Ann", "Bob", "Cid", "Dee" })
      local a, b, c, d = clients[1], clients[2], clients[3], clients[4]
      b:play({ deaths = 3 })
      net:run(15)
      assert.equal("Bob died 3 times", entry(a, "Bob died 3 times").text)
      assert.equal(2, #gravesOf(a.core:camp(COLUMNS), b))
      c:play({ deaths = 2 })
      net:run(15)
      d:play({ deaths = 1 })
      net:run(15)
      local view = a.core:camp(COLUMNS)
      assert.equal(4, #view.graves)
      assert.equal(1, #gravesOf(view, d))
      assert.equal(2, #gravesOf(view, c))
      assert.equal(1, #gravesOf(view, b))
    end)

    it("include your own deaths", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a = clients[1]
      a:play({ deaths = 1 })
      net:run(5)
      assert.equal(1, #gravesOf(a.core:camp(COLUMNS), a))
    end)

    it("get a flower once you pay Respects", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      b:play({ deaths = 1 })
      net:run(15)
      assert.is_nil(gravesOf(a.core:camp(COLUMNS), b)[1].flower)
      assert.is_true(a.core:react(entry(a, "Bob died").key))
      assert.is_true(gravesOf(a.core:camp(COLUMNS), b)[1].flower)
    end)

    it("get a flower from anyone's Respects, gossiped while you were offline, yours included", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      a:play({ deaths = 1 })
      net:run(15)
      b:play({ deaths = 1 })
      net:run(15)
      a:logout()
      net:run(5)
      assert.is_true(c.core:react(entry(c, "Ann died").key))
      assert.is_true(c.core:react(entry(c, "Bob died").key))
      net:run(15)
      a:login()
      net:run(40)
      local view = a.core:camp(COLUMNS)
      assert.is_true(gravesOf(view, a)[1].flower)
      assert.is_true(gravesOf(view, b)[1].flower)
    end)
  end)

  describe("sparks", function()
    it("mark a max level in the last day, and go after it; a ding makes none", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      b:play({ level = 60 })
      c:play({ level = 11 })
      net:run(15)
      local view = a.core:camp(COLUMNS)
      assert.is_true(actorFor(view, b).spark)
      assert.is_nil(actorFor(view, c).spark)
      skip(net, DAY)
      assert.is_nil(actorFor(a.core:camp(COLUMNS), b).spark)
    end)
  end)

  describe("While you were away", function()
    local function summaryOf(client)
      for _, event in ipairs(client.events) do
        if event[1] == "awaySummary" then return event[2] end
      end
      return nil
    end

    it("opens on the Camp, with what each Main gained and max level highlighted", function()
      local net, clients, ns = crew({ "Ann", "Bob", "Cid", "Dee" })
      local a, b, c, d = clients[1], clients[2], clients[3], clients[4]
      a:logout()
      net:run(5)
      b:play({ level = 13 })
      c:play({ level = 60 })
      net:run(15)
      a.events = {}
      a:login()
      net:run(40)
      local summary = summaryOf(a)
      local camp = summary.camp
      assert.equal(ns.Core.CAMP_LAYOUT.awayColumns, camp.columns)
      assert.is_nil(camp.tent)
      assert.same({ "+3", nil }, { actorFor(camp, b).gained, actorFor(camp, b).highlight })
      assert.same({ "+50", true }, { actorFor(camp, c).gained, actorFor(camp, c).highlight })
      local dee = actorFor(camp, d)
      if dee then assert.is_nil(dee.gained) end
      assert.is_nil(actorFor(camp, a).gained)
    end)
  end)

  describe("setting", function()
    it("is on by default, and off gives no Camp and today's wording", function()
      local net, clients = crew({ "Ann", "Bob", "Cid" })
      local a, b, c = clients[1], clients[2], clients[3]
      c:logout()
      net:run(5)
      assert.is_true(a.core:setting("camp"))
      assert.equal("2 of 3 by the fire", a.core:rosterCounts().header)
      assert.equal("by the fire", a:rowFor(b).status)
      assert.equal("asleep · 0m ago", a:rowFor(c).status)
      assert.equal("BY THE FIRE", a:rowFor(b).section)
      assert.equal("ASLEEP IN CAMP", a:rowFor(c).section)
      assert.equal("CREW", a.core:rows("level")[2].section)
      assert.is_nil(a.core:rows()[1].status)
      assert.equal("online", a:rowFor(b).lastSeenText)

      a.events = {}
      a.core:setSetting("camp", false)
      assert.same({ "settingChanged", "camp", false }, a.events[1])
      assert.is_nil(a.core:camp(COLUMNS))
      assert.equal("1 of 2 online", a.core:rosterCounts().header)
      assert.equal("online", a:rowFor(b).status)
      assert.equal("0m ago", a:rowFor(c).status)
      assert.equal("CREW", a:rowFor(c).section)
    end)

    it("off keeps the news in plain rows", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      a.core:setSetting("camp", false)
      a:logout()
      net:run(5)
      b:play({ level = 11 })
      net:run(15)
      a.events = {}
      a:login()
      net:run(40)
      local summary
      for _, event in ipairs(a.events) do
        if event[1] == "awaySummary" then summary = event[2] end
      end
      assert.is_nil(summary.camp)
      assert.equal("Bob · Level 10 to 11", summary.stories.rows[1].text)
    end)

    it("puts the Member's figure on a toast about them only while on", function()
      local net, clients = crew({ "Ann", "Bob" }, { Bob = { character = character("Bob", { classFilename = "MAGE" }) } })
      local a, b = clients[1], clients[2]
      local function lastEntry()
        local found
        for _, event in ipairs(a.events) do
          if event[1] == "feedEntry" then found = event[2] end
        end
        return found
      end
      b:play({ level = 11 })
      net:run(15)
      assert.equal("MAGE", lastEntry().figure)
      assert.is_nil(lastEntry().hat)
      b.core:setLook({ hat = "fez" })
      net:run(5)
      b:play({ level = 12 })
      net:run(15)
      assert.equal("fez", lastEntry().hat)
      a.core:setSetting("camp", false)
      b:play({ level = 13 })
      net:run(15)
      assert.is_nil(lastEntry().figure)
      assert.is_nil(lastEntry().hat)
    end)
  end)

  it("changes no record and sends nothing when read", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:play({ deaths = 1 })
    net:run(15)
    a.events = {}
    local mark = #net.wire
    for columns = 128, 375, 13 do a.core:camp(columns) end
    a.core:rows()
    a.core:rosterCounts()
    net:step()
    assert.equal(mark, #net.wire)
    assert.same({}, a.events)
  end)
end)

describe("Head pieces", function()
  local function hatOf(viewer, client)
    return actorFor(viewer.core:camp(COLUMNS), client).hat
  end

  local function receive(client, ns, net, from, record)
    record.version = record.version or net:now()
    record.characters = record.characters or {
      ["Player-0-" .. record.id] = { guid = "Player-0-" .. record.id, name = record.id, level = 20, lastPlayed = net:now() },
    }
    client.core:received(ns.Codec.encode({ type = "DATA", from = from, records = { record } }))
  end

  it("are written to your record and sent, and reach the others' Camps", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    assert.is_nil(a.core:look().hat)
    local mark = #net.wire
    assert.is_true(a.core:setLook({ hat = "wizard" }))
    assert.equal("wizard", a.core:look().hat)
    net:step()
    assert.is_true(#net.wire > mark)
    net:run(5)
    assert.equal("wizard", hatOf(b, a))
    assert.equal("wizard", hatOf(a, a))
    assert.is_nil(hatOf(a, b))
  end)

  it("go back to none, and refuse a piece that isn't on the list", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setLook({ hat = "fez" })
    net:run(5)
    assert.same({ nil, "unknownHat" }, { a.core:setLook({ hat = "crown" }) })
    assert.equal("fez", a.core:look().hat)
    assert.is_true(a.core:setLook({ hat = "none" }))
    net:run(5)
    assert.is_nil(a.core:look().hat)
    assert.is_nil(hatOf(b, a))
  end)

  it("send nothing when the piece doesn't change", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    a.core:setLook({ hat = "beret" })
    net:run(5)
    local mark = #net.wire
    assert.is_true(a.core:setLook({ hat = "beret" }))
    net:step()
    assert.equal(mark, #net.wire)
  end)

  it("read as none when unknown or malformed, keeping the rest of the record", function()
    local net, clients, ns = crew({ "Ann" })
    local a = clients[1]
    receive(a, ns, net, "newer", { id = "newer", displayName = "Newer", look = { hat = "monocle", pet = "cat" } })
    receive(a, ns, net, "junk", { id = "junk", displayName = "Junk", look = "tophat" })
    receive(a, ns, net, "badhat", { id = "badhat", displayName = "Badhat", look = { hat = 7 } })
    for _, id in ipairs({ "newer", "junk", "badhat" }) do
      local row = a:rowFor({ memberId = id })
      assert.equal(20, row.level)
      assert.is_nil(row.hat)
    end
  end)

  it("survive a merge relayed by another client, and are passed on", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    receive(a, ns, net, "relay", { id = "far", displayName = "Far", look = { hat = "straw", pet = "cat" } })
    assert.equal("straw", a:rowFor({ memberId = "far" }).hat)
    net:run(70)
    assert.equal("straw", b:rowFor({ memberId = "far" }).hat)
  end)

  it("are kept on your record when you leave", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    a.core:setLook({ hat = "horns" })
    net:run(5)
    a.core:leaveCrew()
    net:run(5)
    assert.equal("horns", a.core:look().hat)
  end)
end)

describe("Pets", function()
  local function receive(client, ns, net, from, record)
    record.version = record.version or net:now()
    record.characters = record.characters or {
      ["Player-0-" .. record.id] = { guid = "Player-0-" .. record.id, name = record.id, level = 20, lastPlayed = net:now() },
    }
    client.core:received(ns.Codec.encode({ type = "DATA", from = from, records = { record } }))
  end

  local function seats(view)
    local list = {}
    for _, actor in ipairs(view.actors) do list[#list + 1] = actor.memberId end
    for _, grave in ipairs(view.graves) do list[#list + 1] = "grave:" .. grave.memberId end
    list[#list + 1] = view.tent and "tent" or "no tent"
    list[#list + 1] = "more:" .. tostring(view.more)
    return table.concat(list, " ")
  end

  it("sit beside their Member on the side away from the fire, in every Camp", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" })
    local a, b, c = clients[1], clients[2], clients[3]
    b.core:setLook({ pet = "fox" })
    c.core:setLook({ pet = "owl" })
    net:run(5)
    c:logout()
    net:run(5)
    local view = a.core:camp(COLUMNS)
    for _, client in ipairs({ b, c }) do
      local actor = actorFor(view, client)
      if actor.x > 0 then
        assert.equal(actor.x + actor.width + layout.petGap, actor.pet.x)
      else
        assert.equal(actor.x - layout.petGap - layout.pet, actor.pet.x)
      end
    end
    assert.equal("fox", actorFor(view, b).pet.key)
    assert.same({ "asleep", "owl" }, { actorFor(view, c).pose, actorFor(view, c).pet.key })
    assert.is_nil(actorFor(view, a).pet)
  end)

  it("keep the Graves after them, on the far side", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b.core:setLook({ pet = "dog" })
    b:play({ deaths = 1 })
    net:run(15)
    local view = a.core:camp(COLUMNS)
    local bob, grave = actorFor(view, b), gravesOf(view, b)[1]
    if bob.x > 0 then
      assert.is_true(grave.x >= bob.pet.x + layout.pet)
    else
      assert.is_true(grave.x + layout.grave <= bob.pet.x)
    end
  end)

  it("are left out first in a narrow band, before any Member, Grave or the tent, and come back as it widens", function()
    local names = { "Ann", "Bob", "Cid", "Dee", "Eve", "Fay", "Gus", "Hal" }
    local net, clients = crew(names)
    local a = clients[1]
    clients[2]:play({ deaths = 2 })
    net:run(15)
    local function settle()
      clients[7]:logout()
      clients[8]:logout()
      net:run(15)
    end
    settle()
    local without = {}
    for columns = 128, 375 do without[columns] = seats(a.core:camp(columns)) end
    clients[7]:login()
    clients[8]:login()
    for _, client in ipairs(clients) do client.core:setLook({ pet = "cat" }) end
    net:run(15)
    settle()
    local fewest, most = #names, 0
    for columns = 128, 375 do
      local view = a.core:camp(columns)
      assert.equal(without[columns], seats(view), ("seats changed at %d"):format(columns))
      local count = 0
      for _, actor in ipairs(view.actors) do count = count + (actor.pet and 1 or 0) end
      fewest, most = math.min(fewest, count), math.max(most, count)
    end
    assert.equal(0, fewest)
    assert.equal(#names, most)
    for _, actor in ipairs(a.core:camp(375).actors) do assert.equal("cat", actor.pet.key) end
  end)

  it("are written with your head piece, refuse a pet that isn't on the list, and go back to none", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setLook({ hat = "fez" })
    assert.is_true(a.core:setLook({ pet = "rabbit" }))
    assert.same({ "fez", "rabbit" }, { a.core:look().hat, a.core:look().pet })
    assert.same({ nil, "unknownPet" }, { a.core:setLook({ pet = "dragon" }) })
    assert.equal("rabbit", a.core:look().pet)
    net:run(5)
    assert.same({ "fez", "rabbit" }, { actorFor(b.core:camp(COLUMNS), a).hat, actorFor(b.core:camp(COLUMNS), a).pet.key })
    assert.is_true(a.core:setLook({ pet = "none" }))
    net:run(5)
    assert.is_nil(a.core:look().pet)
    assert.equal("fez", actorFor(b.core:camp(COLUMNS), a).hat)
    assert.is_nil(actorFor(b.core:camp(COLUMNS), a).pet)
  end)

  it("send no more than a head piece does", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    local mark = #net.wire
    a.core:setLook({ hat = "beret" })
    net:step()
    local forHat = #net.wire - mark
    net:run(5)
    mark = #net.wire
    a.core:setLook({ pet = "frog" })
    net:step()
    assert.equal(forHat, #net.wire - mark)
    net:run(5)
    mark = #net.wire
    assert.is_true(a.core:setLook({ pet = "frog" }))
    for columns = 128, 375, 13 do a.core:camp(columns) end
    net:step()
    assert.equal(mark, #net.wire)
  end)

  it("read as none when unknown or malformed, keeping the head piece and the record", function()
    local net, clients, ns = crew({ "Ann" })
    local a = clients[1]
    receive(a, ns, net, "newer", { id = "newer", displayName = "Newer", look = { hat = "fez", pet = "dragon" } })
    receive(a, ns, net, "badpet", { id = "badpet", displayName = "Badpet", look = { pet = 7 } })
    local newer = a:rowFor({ memberId = "newer" })
    assert.same({ 20, "fez" }, { newer.level, newer.hat })
    assert.is_nil(newer.pet)
    assert.is_nil(a:rowFor({ memberId = "badpet" }).pet)
    assert.is_nil(actorFor(a.core:camp(COLUMNS), { memberId = "newer" }).pet)
  end)
end)

describe("Seasons", function()
  local DEC_1_2026 = 1796083200
  local JAN_3_2027 = 1798934400
  local SEP_1_2026 = 1788220800
  local HOUR = 60 * 60

  it("are yearly windows of real dates that never overlap", function()
    local ns = load()
    local lengths = { 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
    local keys = {}
    for _, season in ipairs(ns.Core.SEASONS) do
      assert.is_nil(keys[season.key], season.key)
      keys[season.key] = true
      for _, date in ipairs({ season.from, season.to }) do
        assert.is_true(date[1] >= 1 and date[1] <= 12 and date[2] >= 1 and date[2] <= lengths[date[1]], season.key)
      end
    end
    for month = 1, 12 do
      for day = 1, lengths[month] do
        local today, found = month * 100 + day, 0
        for _, season in ipairs(ns.Core.SEASONS) do
          local from, to = season.from[1] * 100 + season.from[2], season.to[1] * 100 + season.to[2]
          local within = from <= to and (from <= today and today <= to) or from > to and (today >= from or today <= to)
          if within then found = found + 1 end
        end
        assert.is_true(found <= 1, ("%d/%d is in %d seasons"):format(day, month, found))
      end
    end
  end)

  it("puts winter from 1 Dec to 2 Jan in your local date, across the new year", function()
    local season = load().Camp.season
    assert.is_nil(season(DEC_1_2026 - 1, 0))
    assert.equal("winter", season(DEC_1_2026, 0))
    assert.equal("winter", season(DEC_1_2026 + 31 * DAY - 1, 0))
    assert.equal("winter", season(DEC_1_2026 + 31 * DAY, 0))
    assert.equal("winter", season(JAN_3_2027 - 1, 0))
    assert.is_nil(season(JAN_3_2027, 0))
    assert.is_nil(season(SEP_1_2026, 0))
    assert.equal("winter", season(DEC_1_2026 - HOUR, HOUR))
    assert.is_nil(season(DEC_1_2026 + HOUR - 1, -HOUR))
    assert.is_nil(season(JAN_3_2027 - HOUR, HOUR))
    assert.equal("winter", season(JAN_3_2027 + HOUR - 1, -HOUR))
  end)

  it("puts autumn, the lunar new year and Midsummer on their fixed days, both days included", function()
    local season = load().Camp.season
    local windows = {
      { "autumn", 1792281600, 1793577600 },
      { "lunar", 1800576000, 1802476800 },
      { "midsummer", 1781913600, 1783296000 },
    }
    for _, window in ipairs(windows) do
      local key, first, after = window[1], window[2], window[3]
      assert.is_nil(season(first - 1, 0), key)
      assert.equal(key, season(first, 0))
      assert.equal(key, season(after - 1, 0))
      assert.is_nil(season(after, 0), key)
      assert.equal(key, season(first - HOUR, HOUR))
      assert.is_nil(season(after - HOUR, HOUR), key)
    end
  end)

  it("come on camp(), the Pocket Camp and While you were away, from Core's utcOffset", function()
    local net, clients = crew({ "Ann", "Bob" }, { Ann = { utcOffset = HOUR } }, { clock = DEC_1_2026 - HOUR - 60 })
    local a, b = clients[1], clients[2]
    assert.is_nil(a.core:camp(COLUMNS).season)
    assert.is_nil(a.core:pocketCamp().season)
    skip(net, 60)
    assert.equal("winter", a.core:camp(COLUMNS).season)
    assert.equal("winter", a.core:pocketCamp().season)
    assert.is_nil(b.core:camp(COLUMNS).season)
    a:logout()
    net:run(5)
    b:play({ level = 11 })
    net:run(15)
    a.events = {}
    a:login()
    net:run(40)
    local summary
    for _, event in ipairs(a.events) do
      if event[1] == "awaySummary" then summary = event[2] end
    end
    assert.equal("winter", summary.camp.season)
  end)

  it("are nil with Seasonal decorations off, or the Camp off", function()
    local _, clients = crew({ "Ann", "Bob" }, nil, { clock = DEC_1_2026 + DAY })
    local a = clients[1]
    assert.is_true(a.core:setting("seasons"))
    a.core:setSetting("seasons", false)
    local view = a.core:camp(375)
    assert.same({ nil, nil }, { view.season, view.decor })
    assert.is_nil(a.core:pocketCamp().season)
    a.core:forceSeason("winter")
    assert.is_nil(a.core:camp(375).season)
    a.core:setSetting("seasons", true)
    a.core:setSetting("camp", false)
    assert.is_nil(a.core:season())
  end)

  it("can be forced for a dev check, off or back to the date, and refuse an unknown key", function()
    local _, clients = crew({ "Ann" }, nil, { clock = SEP_1_2026 })
    local a = clients[1]
    assert.is_nil(a.core:camp(COLUMNS).season)
    local before = a:count("changed")
    assert.is_true(a.core:forceSeason("winter"))
    assert.equal(before + 1, a:count("changed"))
    assert.equal("winter", a.core:camp(COLUMNS).season)
    assert.is_true(a.core:forceSeason("off"))
    assert.is_nil(a.core:camp(COLUMNS).season)
    assert.is_false(a.core:forceSeason("spring"))
    assert.is_nil(a.core:camp(COLUMNS).season)
    assert.is_true(a.core:forceSeason("auto"))
    assert.is_nil(a.core:camp(COLUMNS).season)
  end)

  it("place the pumpkin and the Midsummer pole like the tree, and give the lunar new year no decor", function()
    local names = { "Ann", "Bob", "Cid", "Dee", "Eve", "Fay", "Gus", "Hal", "Ivy" }
    local net, clients = crew(names, nil, { clock = SEP_1_2026 })
    local a = clients[1]
    local expected = { winter = "tree", autumn = "pumpkin", midsummer = "pole" }
    for _, season in ipairs(seasons) do
      assert.same(expected[season.key] and { expected[season.key] } or {}, season.decor, season.key)
      a.core:forceSeason(season.key)
      assert.is_nil(a.core:pocketCamp().decor, season.key)
    end
    for i = 3, #names do clients[i]:logout() end
    net:run(5)
    skip(net, 10 * 60)
    local half = layout.pocketColumns / 2
    for _, season in ipairs(seasons) do
      a.core:forceSeason(season.key)
      local roomy = a.core:pocketCamp()
      assert.equal(layout.pocketColumns, roomy.columns, season.key)
      local piece = roomy.decor and roomy.decor[1]
      assert.equal(expected[season.key], piece and piece.key, season.key)
      if piece then
        assert.is_true(piece.x >= -half and piece.x + layout[piece.key] <= half, season.key)
      end
    end
  end)

  describe("winter's tree", function()
    it("stands after everyone and the tent, on the side with more room left", function()
      local _, clients = crew({ "Ann", "Bob", "Cid" }, nil, { clock = DEC_1_2026 })
      local view = clients[1].core:camp(375)
      assert.equal(1, #view.decor)
      local tree, tent = view.decor[1], view.tent
      assert.is_true((tree.x < 0) ~= (tent.x < 0))
      for _, actor in ipairs(view.actors) do
        if (actor.x < 0) == (tree.x < 0) then
          assert.is_true(math.abs(tree.x) > math.abs(actor.x), actor.label)
        end
      end
    end)

    it("is in the Pocket Camp only when it has spare width, and never widens it", function()
      local names = { "Ann", "Bob", "Cid", "Dee", "Eve", "Fay", "Gus", "Hal", "Ivy" }
      local net, clients = crew(names, nil, { clock = DEC_1_2026 })
      local a = clients[1]
      local crowded = a.core:pocketCamp()
      assert.is_nil(crowded.decor)
      a.core:forceSeason("off")
      assert.equal(a.core:pocketCamp().columns, crowded.columns)
      for i = 3, #names do clients[i]:logout() end
      net:run(5)
      skip(net, 10 * 60)
      a.core:forceSeason("auto")
      local roomy = a.core:pocketCamp()
      assert.equal(layout.pocketColumns, roomy.columns)
      assert.equal("tree", roomy.decor[1].key)
      local half = layout.pocketColumns / 2
      assert.is_true(roomy.decor[1].x >= -half and roomy.decor[1].x + layout.tree <= half)
    end)
  end)
end)

describe("Day and night", function()
  it("follow the game's day and night, or realm time from 05:30 to 21:00 without it", function()
    local phase = load().Camp.phase
    assert.equal("day", phase(true))
    assert.equal("night", phase(false))
    assert.equal("day", phase(true, 23, 0))
    assert.equal("night", phase(nil, 5, 29))
    assert.equal("day", phase(nil, 5, 30))
    assert.equal("day", phase(nil, 20, 59))
    assert.equal("night", phase(nil, 21, 0))
    assert.equal("night", phase(nil, 0, 0))
    assert.equal("night", phase(nil, nil, nil))
  end)

  it("come on camp(), the Pocket Camp and While you were away", function()
    local net, clients = crew({ "Ann", "Bob" }, { Ann = { daylight = { isDay = true } } })
    local a, b = clients[1], clients[2]
    assert.equal("day", a.core:camp(COLUMNS).phase)
    assert.equal("day", a.core:pocketCamp().phase)
    assert.equal("night", b.core:camp(COLUMNS).phase)
    a.daylight = { hour = 22, minute = 0 }
    assert.equal("night", a.core:camp(COLUMNS).phase)
    a.daylight = { isDay = true }
    a:logout()
    net:run(5)
    b:play({ level = 11 })
    net:run(15)
    a.events = {}
    a:login()
    net:run(40)
    local summary
    for _, event in ipairs(a.events) do
      if event[1] == "awaySummary" then summary = event[2] end
    end
    assert.equal("day", summary.camp.phase)
  end)

  it("redraw when the game says day turned to night", function()
    local _, clients = crew({ "Ann" }, { Ann = { daylight = { isDay = true } } })
    local a = clients[1]
    local before = a:count("changed")
    a.daylight = { isDay = false }
    a.core:daylightChanged()
    assert.equal(before + 1, a:count("changed"))
    assert.equal("night", a.core:camp(COLUMNS).phase)
  end)

  it("are nil with Day and night off, or the Camp off", function()
    local _, clients = crew({ "Ann" }, { Ann = { daylight = { isDay = true } } })
    local a = clients[1]
    assert.is_true(a.core:setting("dayNight"))
    a.core:setSetting("dayNight", false)
    assert.is_nil(a.core:camp(COLUMNS).phase)
    assert.is_nil(a.core:pocketCamp().phase)
    assert.is_true(a.core:forcePhase("day"))
    assert.is_nil(a.core:camp(COLUMNS).phase)
    a.core:setSetting("dayNight", true)
    assert.equal("day", a.core:camp(COLUMNS).phase)
    a.core:setSetting("camp", false)
    assert.is_nil(a.core:phase())
  end)

  it("can be forced for a dev check, back to the game, and refuse an unknown key", function()
    local _, clients = crew({ "Ann" }, { Ann = { daylight = { isDay = true } } })
    local a = clients[1]
    local before = a:count("changed")
    assert.is_true(a.core:forcePhase("night"))
    assert.equal(before + 1, a:count("changed"))
    assert.equal("night", a.core:camp(COLUMNS).phase)
    assert.is_false(a.core:forcePhase("dusk"))
    assert.equal("night", a.core:camp(COLUMNS).phase)
    assert.is_true(a.core:forcePhase("day"))
    a.daylight = { isDay = false }
    assert.equal("day", a.core:camp(COLUMNS).phase)
    assert.is_true(a.core:forcePhase("auto"))
    assert.equal("night", a.core:camp(COLUMNS).phase)
  end)
end)

describe("The moon", function()
  local ECLIPSE_APRIL_2024 = 1712599200
  local LUNAR_ECLIPSE_MARCH_2025 = 1741935600
  local LUNAR_ECLIPSE_SEPTEMBER_2025 = 1757268000
  local ECLIPSE_AUGUST_2026 = 1786557600
  local FIRST_QUARTER_APRIL_2024 = 1713207600
  local LAST_QUARTER_MAY_2024 = 1714561200
  local NOON_DECEMBER_2026 = 1796126400

  it("is new, half and full on the nights the real one is", function()
    local Camp = load().Camp
    local function nightsOff(night, now)
      local off = math.abs(Camp.moon(now) - night)
      return math.min(off, Camp.MOON_NIGHTS - off)
    end
    assert.is_true(nightsOff(1, ECLIPSE_APRIL_2024) <= 1)
    assert.is_true(nightsOff(15, LUNAR_ECLIPSE_MARCH_2025) <= 1)
    assert.is_true(nightsOff(15, LUNAR_ECLIPSE_SEPTEMBER_2025) <= 1)
    assert.is_true(nightsOff(1, ECLIPSE_AUGUST_2026) <= 1)
    assert.is_true(nightsOff(8, FIRST_QUARTER_APRIL_2024) <= 1)
    assert.is_true(nightsOff(22, LAST_QUARTER_MAY_2024) <= 1)
  end)

  it("keeps its shape from noon to noon", function()
    local moon = load().Camp.moon
    for day = 0, 29 do
      local noon = NOON_DECEMBER_2026 + day * 86400
      assert.equal(moon(noon), moon(noon + 86399))
    end
  end)

  it("has a sprite for every night", function()
    local ns = load()
    assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
    for night = 1, ns.Camp.MOON_NIGHTS do assert.is_table(ns.CampSheet.sprites["moon" .. night]) end
  end)

  it("comes on camp(), can be forced for a dev check, and is nil with Day and night off", function()
    local _, clients = crew({ "Ann" }, { Ann = { daylight = { isDay = false } } })
    local core = clients[1].core
    local tonight = core:camp(COLUMNS).moon
    assert.equal(core:moon(), tonight)
    local other = tonight % 28 + 1
    assert.is_true(core:forceMoon(other))
    assert.equal(other, core:camp(COLUMNS).moon)
    assert.is_false(core:forceMoon(0))
    assert.is_false(core:forceMoon(29))
    assert.is_true(core:forceMoon(nil))
    assert.equal(tonight, core:camp(COLUMNS).moon)
    core:setSetting("dayNight", false)
    assert.is_nil(core:camp(COLUMNS).moon)
  end)
end)

describe("Race heads", function()
  local function receive(client, ns, net, from, saved)
    saved.guid = "Player-0-" .. from
    saved.name = from
    saved.level = 20
    saved.lastPlayed = net:now()
    local record = { id = from, version = net:now(), displayName = from, characters = { [saved.guid] = saved } }
    client.core:received(ns.Codec.encode({ type = "DATA", from = from, records = { record } }))
  end

  local function figureOf(viewer, client)
    local actor = actorFor(viewer.core:camp(COLUMNS), client)
    local row = viewer:rowFor(client)
    return { actor.race, actor.sex }, { row.race, row.sex }
  end

  it("reach the others' Camps, roster rows and toasts from the Character shown", function()
    local net, clients = crew({ "Ann", "Bob" }, {
      Ann = { character = character("Ann", { raceFile = "Gnome", sex = 3 }) },
      Bob = { character = character("Bob", { raceFile = "Tauren", sex = 2 }) },
    })
    local a, b = clients[1], clients[2]
    local actor, row = figureOf(b, a)
    assert.same({ "gnome", "f" }, actor)
    assert.same({ "gnome", "f" }, row)
    actor, row = figureOf(a, b)
    assert.same({ "tauren" }, actor)
    assert.same({ "tauren" }, row)
    local found
    a.events = {}
    b:play({ level = 11 })
    net:run(15)
    for _, event in ipairs(a.events) do
      if event[1] == "feedEntry" then found = event[2] end
    end
    assert.same({ "tauren" }, { found.race, found.sex })
  end)

  it("follow the Character you switch to, as the class colour does", function()
    local net, clients = crew({ "Ann", "Bob" }, {
      Ann = { character = character("Ann", { raceFile = "Dwarf", sex = 2 }) },
    })
    local a, b = clients[1], clients[2]
    a:play({ guid = "Player-0-Alt", name = "Alt", raceFile = "Skyborne", sex = 3 })
    net:run(5)
    local actor, row = figureOf(b, a)
    assert.same({ "skyborne" }, actor)
    assert.same({ "skyborne" }, row)
  end)

  it("give way to the hood everywhere with Race-specific heads off, the Pocket Camp too", function()
    local net, clients = crew({ "Ann", "Bob" }, {
      Bob = { character = character("Bob", { raceFile = "Dwarf", sex = 3 }),
        location = { mapId = 1429, x = 0.4, y = 0.6 } },
    })
    local a, b = clients[1], clients[2]
    assert.is_true(a.core:setting("raceHeads"))
    a.core:setSetting("raceHeads", false)
    local actor, row = figureOf(a, b)
    assert.same({}, actor)
    assert.same({}, row)
    assert.same({}, { a.core:rows()[1].race, a.core:rows()[1].sex })
    local pin = a.core:mapPins()[1]
    assert.same({}, { pin.race, pin.sex })
    local pocket = actorFor(a.core:pocketCamp(), b)
    assert.same({}, { pocket.race, pocket.sex })
    local found
    b:play({ level = 11 })
    net:run(15)
    for _, event in ipairs(a.events) do
      if event[1] == "feedEntry" then found = event[2] end
    end
    assert.same({}, { found.race, found.sex })
    a.core:setSetting("raceHeads", true)
    actor = figureOf(a, b)
    assert.same({ "dwarf", "f" }, actor)
    pocket = actorFor(a.core:pocketCamp(), b)
    assert.same({ "dwarf", "f" }, { pocket.race, pocket.sex })
  end)

  it("read an unknown, missing or malformed race as the Human look, keeping the record", function()
    local net, clients, ns = crew({ "Ann" })
    local a = clients[1]
    receive(a, ns, net, "newer", { raceFile = "Vulpera", sex = 3 })
    receive(a, ns, net, "older", {})
    receive(a, ns, net, "junk", { raceFile = 7, sex = "female" })
    local expected = { newer = { "human", "f" }, older = { "human", "m" }, junk = { "human", "m" } }
    for id, look in pairs(expected) do
      local row = a:rowFor({ memberId = id })
      assert.equal(20, row.level, id)
      assert.same(look, { row.race, row.sex }, id)
    end
  end)
end)
