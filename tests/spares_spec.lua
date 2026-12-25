local load = require("tests.load")

local Codec = load().Codec

local DAY = 24 * 60 * 60
local BARB = "|cff1eff00|Hitem:5191::::::::18:::::::|h[Cruel Barb]|h|r"
local SWORD = "|cff1eff00|Hitem:15210::::::-19:1238425:30|h[Raider Shortsword of the Monkey]|h|r"
local ITEMS = {
  ["item:5191"] = "[Cruel Barb]",
  ["item:15210::::::-19:1238425"] = "[Raider Shortsword of the Monkey]",
}

local function playing(name, level, extra)
  local character = {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = level or 20, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for k, v in pairs(extra or {}) do character[k] = v end
  return character
end

local function crew(names, levels)
  local ns = load()
  local net = ns.FakeNet.new({ items = ITEMS })
  local clients = {}
  for i, name in ipairs(names) do
    clients[i] = net:add(name, { character = playing(name, levels and levels[name]) }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, ns, code
end

local function view(client)
  return client.core:spares()
end

local function crewRow(client, owner, id)
  for _, row in ipairs(view(client).crew) do
    if row.ownerId == owner.memberId and row.id == id then return row end
  end
  return nil
end

local function yourRow(client, id)
  for _, row in ipairs(view(client).yours) do
    if row.id == id then return row end
  end
  return nil
end

local function events(client, name)
  local list = {}
  for _, event in ipairs(client.events) do
    if event[1] == name then list[#list + 1] = event[2] end
  end
  return list
end

local function notices(client)
  local texts = {}
  for i, news in ipairs(events(client, "spare")) do texts[i] = news.text end
  return texts
end

local function feedTexts(client, kind)
  local texts = {}
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.kind == kind then texts[#texts + 1] = entry.text end
    end
  end
  return texts
end

local function sent(net, client)
  for i = #net.wire, 1, -1 do
    local message = Codec.decode(net.wire[i].message)
    if type(message) == "table" and message.type == "DATA" and message.from == client.memberId then
      for _, rec in ipairs(message.records) do
        if rec.id == client.memberId then return rec end
      end
    end
  end
  return nil
end

local function post(net, client, link, level)
  local id = assert(client.core:postSpare(link or BARB, level or 18))
  net:run(3)
  return id
end

local function claimUnheard(net, client, owner, id)
  net.drop = function(_, from, to) return from == client.name and to ~= client.name end
  assert(client.core:claimSpare(owner.memberId, id))
  net:run(5)
  net.drop = nil
end

local function resend(net, client)
  client:relink()
  net:run(10)
end

describe("Spares", function()
  it("are posted into the owner's record and show to the rest of the Crew", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local changed = a:count("changed")
    local id = post(net, a)
    assert.is_true(a:count("changed") > changed)

    assert.equal(1, #sent(net, a).spares)
    assert.equal("5191", sent(net, a).spares[1].s)
    local row = crewRow(b, a, id)
    assert.equal("Ann", row.owner)
    assert.equal("item:5191", row.item)
    assert.equal("[Cruel Barb]", row.link)
    assert.equal(18, row.level)
    assert.is_true(row.usable)
    assert.is_true(row.canClaim)
    assert.equal("No claims yet", row.state)
    assert.same({}, view(a).crew)
    assert.equal(1, #view(a).yours)
    assert.equal(1, b.core:rosterCounts().spares)
    assert.equal(0, a.core:rosterCounts().spares)
    assert.same({ nil, "noClaim" }, { a.core:giveSpare(id) })
    assert.is_false(yourRow(a, id).canGive)
    assert.is_true(yourRow(a, id).canWithdraw)
  end)

  it("keep a random suffix", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local id = post(net, a, SWORD, 25)
    local row = crewRow(b, a, id)
    assert.equal("item:15210::::::-19:1238425", row.item)
    assert.equal("[Raider Shortsword of the Monkey]", row.link)
  end)

  it("refuse what isn't an item, and outside a Crew", function()
    local _, clients = crew({ "Ann" })
    local a = clients[1]
    assert.same({ nil, "invalidItem" }, { a.core:postSpare("Cruel Barb", 18) })
    a.core:leaveCrew()
    assert.same({ nil, "noCrew" }, { a.core:postSpare(BARB, 18) })
  end)

  it("are dimmed when none of your Characters is high enough level", function()
    local net, clients = crew({ "Ann", "Bob" }, { Bob = 10 })
    local a, b = clients[1], clients[2]
    local id = post(net, a, BARB, 18)
    assert.is_false(crewRow(b, a, id).usable)
    assert.equal(0, b.core:rosterCounts().spares)

    b.character = playing("Jaina", 30, { guid = "Player-0-Jaina" })
    b:play()
    assert.is_true(crewRow(b, a, id).usable)
    assert.equal(1, b.core:rosterCounts().spares)
  end)

  it("are withdrawn by the owner, and go from everyone's list", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local id = post(net, a)
    assert.is_true(b.core:claimSpare(a.memberId, id))
    net:run(3)
    assert.is_true(a.core:withdrawSpare(id))
    net:run(3)
    assert.same({}, sent(net, a).spares)
    assert.same({}, view(a).yours)
    assert.is_nil(crewRow(b, a, id))
    assert.same({ nil, "unknown" }, { a.core:withdrawSpare(id) })
    assert.equal(1, #sent(net, b).claims)
    b:play({ zone = "Westfall" })
    net:run(15)
    assert.same({}, sent(net, b).claims)
  end)

  it("are at most 20 open per owner", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    for _ = 1, 20 do assert.is_number(a.core:postSpare(BARB, 18)) end
    assert.same({ nil, "tooMany" }, { a.core:postSpare(BARB, 18) })
    local first = view(a).yours[1].id
    a.core:withdrawSpare(first)
    local id = a.core:postSpare(BARB, 18)
    assert.is_number(id)
    assert.is_true(id > 20)
    net:run(3)
  end)

  it("never reuse an id the record still holds, even if the counter is lost", function()
    local net, clients = crew({ "Ann" })
    local a = clients[1]
    local first = post(net, a)
    local second = post(net, a)
    a:slot().nextSpare = nil
    local third = post(net, a)
    assert.is_true(third > second and second > first)
  end)

  it("end 30 days after posting, and are pruned at the owner's next write", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local id = post(net, a)
    net:step(net:now() + 30 * DAY - 10)
    assert.is_table(crewRow(b, a, id))
    net:step(net:now() + 20)
    assert.is_nil(crewRow(b, a, id))
    assert.same({ nil, "unknown" }, { b.core:claimSpare(a.memberId, id) })
    assert.equal(1, #sent(net, a).spares)
    a:play({ zone = "Westfall" })
    net:run(15)
    assert.equal(0, #sent(net, a).spares)
  end)

  describe("Claims", function()
    it("protects a claimed Alt until Give and retains the recipient after removal", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local id = post(net, a)
      b.character = playing("Jaina")
      b:play()
      local guid = b.character.guid
      b.character = playing("Bob")
      b:play()
      assert.is_true(b.core:canRemoveAlt(b.memberId, guid))
      assert.is_true(b.core:claimSpare(a.memberId, id, guid))
      assert.same({ nil, "altClaim" }, { b.core:removeAlt(b.memberId, guid) })
      net:run(5)
      assert.equal("Bob claimed it for Jaina", yourRow(a, id).state)
      assert.is_true(a.core:giveSpare(id))
      net:run(5)
      assert.is_true(b.core:removeAlt(b.memberId, guid))
      net:run(5)
      a:reload()
      assert.equal("Given to Bob (Jaina)", yourRow(a, id).state)
    end)

    it("go into the claimer's record for the Character logged in, or another", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local id = post(net, a)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      assert.equal("You claimed it for Bob", crewRow(b, a, id).state)
      assert.equal("Bob", crewRow(b, a, id).claimCharacter)
      assert.is_true(crewRow(b, a, id).claimed)
      assert.is_false(crewRow(b, a, id).canClaim)
      net:run(3)
      local claim = sent(net, b).claims[1]
      assert.equal(a.memberId, claim.m)
      assert.equal(id, claim.i)
      assert.equal(b.character.guid, claim.c)
      assert.equal("Bob claimed it for Bob", yourRow(a, id).state)
      assert.same({ "Bob claimed [Cruel Barb] for Bob" }, notices(a))

      local other = net:add("Cid", { character = playing("Cid") }):login()
      other:join(a.core:crew().code)
      net:run(40)
      other.character = playing("Jaina", 25, { guid = "Player-0-Jaina" })
      other:play()
      other.character = playing("Cid", 20)
      other:play()
      assert.same({ nil, "unknownCharacter" }, { other.core:claimSpare(a.memberId, id, "Player-0-Nobody") })
      assert.is_true(other.core:claimSpare(a.memberId, id, "Player-0-Jaina"))
      assert.equal("Bob claimed it first (you claimed it for Jaina)", crewRow(other, a, id).state)
    end)

    it("are refused on your own, twice, and on a Removed Member's", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local id = post(net, a)
      assert.same({ nil, "own" }, { a.core:claimSpare(a.memberId, id) })
      assert.is_true(b.core:claimSpare(a.memberId, id))
      assert.same({ nil, "claimed" }, { b.core:claimSpare(a.memberId, id) })
      assert.same({ nil, "unknown" }, { b.core:claimSpare(a.memberId, 99) })
      assert.same({ nil, "unknown" }, { b.core:claimSpare("nobody", id) })
      assert.equal(1, view(b).claims)

      b.core:removeMember(a.memberId)
      assert.same({}, view(b).crew)
      assert.same({ nil, "unknown" }, { b.core:claimSpare(a.memberId, id) })
    end)

    it("are at most 20 open", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local ids = {}
      for i = 1, 20 do ids[i] = a.core:postSpare(BARB, 18) end
      net:run(3)
      for i = 1, 20 do assert.is_true(b.core:claimSpare(a.memberId, ids[i])) end
      local c = net:add("Cid", { character = playing("Cid") }):login()
      c:join(a.core:crew().code)
      net:run(40)
      local extra = c.core:postSpare(BARB, 18)
      net:run(3)
      assert.same({ nil, "tooManyClaims" }, { b.core:claimSpare(c.memberId, extra) })
      assert.equal(20, view(b).claims)
      assert.equal(20, view(b).maxClaims)

      b.core:withdrawClaim(a.memberId, ids[1])
      assert.is_true(b.core:claimSpare(c.memberId, extra))
    end)

    it("are won by the earliest; withdrawing moves the next one up", function()
      local net, clients = crew({ "Ann", "Bob", "Cleo", "Dee" })
      local a, b, c, d = clients[1], clients[2], clients[3], clients[4]
      local id = post(net, a)
      claimUnheard(net, c, a, id)
      net:run(2)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      net:run(5)
      assert.equal(b.memberId, yourRow(a, id).winner.memberId)
      resend(net, c)
      for _, client in ipairs({ b, c, d }) do
        assert.equal(c.memberId, crewRow(client, a, id).winner.memberId)
      end
      assert.equal("Cleo claimed it first", crewRow(d, a, id).state)
      assert.equal("Cleo claimed it first (you claimed it for Bob)", crewRow(b, a, id).state)
      assert.equal("Cleo claimed it for Cleo (2 Claims)", yourRow(a, id).state)

      assert.is_true(c.core:withdrawClaim(a.memberId, id))
      net:run(5)
      assert.equal(b.memberId, yourRow(a, id).winner.memberId)
      assert.equal(b.memberId, crewRow(d, a, id).winner.memberId)
      assert.same({ nil, "notClaimed" }, { c.core:withdrawClaim(a.memberId, id) })
      assert.same({
        "Bob claimed [Cruel Barb] for Bob",
        "Cleo claimed [Cruel Barb] for Cleo",
        "Bob claimed [Cruel Barb] for Bob",
      }, notices(a))
      assert.same({}, notices(b))
      assert.same({}, notices(c))
    end)

    it("tie by Member id the same on every client", function()
      local net, clients = crew({ "Ann", "Bob", "Cleo" })
      local a, b, c = clients[1], clients[2], clients[3]
      local id = post(net, a)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      assert.is_true(c.core:claimSpare(a.memberId, id))
      net:run(5)
      assert.equal(sent(net, b).claims[1].t, sent(net, c).claims[1].t)
      local first = b.memberId < c.memberId and b.memberId or c.memberId
      for _, client in ipairs({ a, b, c }) do
        local row = client == a and yourRow(a, id) or crewRow(client, a, id)
        assert.equal(first, row.winner.memberId)
      end
    end)

    it("from a Removed Member don't count", function()
      local net, clients = crew({ "Ann", "Bob", "Cleo" })
      local a, b, c = clients[1], clients[2], clients[3]
      local id = post(net, a)
      assert.is_true(c.core:claimSpare(a.memberId, id))
      net:run(5)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      net:run(5)
      assert.equal(c.memberId, yourRow(a, id).winner.memberId)
      local before = #notices(a)
      a.core:removeMember(c.memberId)
      assert.equal(b.memberId, yourRow(a, id).winner.memberId)
      assert.equal(before, #notices(a))
      b.core:removeMember(c.memberId)
      assert.equal(b.memberId, crewRow(b, a, id).winner.memberId)
    end)

    it("aren't news on first sight of the claimer", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      net.drop = function(_, from, to) return from == "Bob" and to == "Ann" end
      local id = post(net, a)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      net:run(5)
      net.drop = nil
      a.core:removeMember(b.memberId)
      a.core:readdMember(b.memberId)
      net:run(10)
      assert.equal(b.memberId, yourRow(a, id).winner.memberId)
      assert.same({}, notices(a))
    end)

    it("expire after 30 days", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local id = post(net, a)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      net:run(3)
      net:step(net:now() + 29 * DAY)
      b:play({ zone = "Westfall" })
      net:run(15)
      assert.equal(1, #sent(net, b).claims)
      net:step(net:now() + 2 * DAY)
      b:play({ zone = "Duskwood" })
      net:run(15)
      assert.same({}, sent(net, b).claims)
    end)
  end)

  describe("Giving", function()
    it("goes to the winner, is final, and makes one gave entry everywhere", function()
      local net, clients = crew({ "Ann", "Bob", "Cleo", "Dee" })
      local a, b, c, d = clients[1], clients[2], clients[3], clients[4]
      local id = post(net, a)
      claimUnheard(net, c, a, id)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      net:run(5)
      assert.equal(b.memberId, yourRow(a, id).winner.memberId)
      assert.same({ nil, "unknown" }, { a.core:giveSpare(99) })

      assert.same({ nil, "winnerChanged" }, { a.core:giveSpare(id, c.memberId) })
      assert.is_true(a.core:giveSpare(id, b.memberId))
      assert.same({ nil, "unknown" }, { a.core:giveSpare(id) })
      assert.same({ nil, "unknown" }, { a.core:withdrawSpare(id) })
      net:run(5)
      local given = sent(net, a).spares[1]
      assert.equal(b.memberId, given.r)
      assert.equal(b.character.guid, given.c)

      resend(net, c)
      assert.equal(2, yourRow(a, id).claims)
      assert.equal(b.memberId, yourRow(a, id).given.memberId)
      assert.equal("Given to Bob (Bob)", yourRow(a, id).state)
      for _, client in ipairs({ b, c, d }) do assert.is_nil(crewRow(client, a, id)) end
      assert.same({ nil, "given" }, { b.core:withdrawClaim(a.memberId, id) })

      assert.same({ "Ann sent you [Cruel Barb]. Check Bob's mailbox." }, notices(b))
      assert.same({}, notices(c))
      assert.same({ "You gave Bob [Cruel Barb]" }, feedTexts(a, "gave"))
      assert.same({ "Ann gave you [Cruel Barb]" }, feedTexts(b, "gave"))
      assert.same({ "Ann gave Bob [Cruel Barb]" }, feedTexts(c, "gave"))
      assert.same({ "Ann gave Bob [Cruel Barb]" }, feedTexts(d, "gave"))
      for _, client in ipairs({ a, b, c, d }) do
        for _, day in ipairs(client.core:feed().days) do
          for _, entry in ipairs(day.entries) do
            if entry.kind == "gave" then
              assert.is_false(entry.canReact)
              assert.is_nil(entry.key)
            end
          end
        end
      end
      assert.equal(1, #events(d, "feedEntry"))
      assert.equal(0, #events(b, "feedEntry"))

      a:play({ zone = "Westfall" })
      b:play({ zone = "Westfall" })
      net:run(15)
      assert.equal(1, #sent(net, a).spares)
      assert.same({}, sent(net, b).claims)
    end)

    it("make one gave entry even after skipped versions, never twice", function()
      local net, clients = crew({ "Ann", "Bob", "Cleo" })
      local a, b, c = clients[1], clients[2], clients[3]
      c:lockdown(true)
      local id = post(net, a)
      assert.is_true(b.core:claimSpare(a.memberId, id))
      net:run(5)
      a.core:giveSpare(id)
      net:run(3)
      a:play({ zone = "Westfall" })
      net:run(15)
      c:lockdown(false)
      net:run(10)
      assert.same({ "Ann gave Bob [Cruel Barb]" }, feedTexts(c, "gave"))
      a:play({ zone = "Duskwood" })
      net:run(15)
      assert.same({ "Ann gave Bob [Cruel Barb]" }, feedTexts(c, "gave"))
    end)

    it("keeps Claims in the popup even when more than four arrive together", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = unpack(clients)
      local ids = {}
      for i = 1, 5 do ids[i] = post(net, a) end
      a:logout()
      net:run(5)
      for _, id in ipairs(ids) do assert(b.core:claimSpare(a.memberId, id)) end
      net:run(5)
      a.events = {}
      a:login()
      net:run(40)
      local stories = events(a, "awaySummary")[1].stories
      assert.equal(5, #stories.rows)
      assert.is_nil(stories.more)
      assert.is_true(stories.paged)
    end)

    it("reaches While you were away for the winner, and the Claim for the owner", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      local id = post(net, a)
      a:logout()
      net:run(5)
      b.core:claimSpare(a.memberId, id)
      net:run(5)
      a.events = {}
      a:login()
      net:run(40)
      local summary = events(a, "awaySummary")[1]
      assert.same({ { kind = "claimed", text = "Bob claimed [Cruel Barb] for Bob" } }, (function()
        local lines = {}
        for i, line in ipairs(summary.spares) do lines[i] = { kind = line.kind, text = line.text } end
        return lines
      end)())
      assert.same({}, notices(a))
      assert.equal(0, view(a).unseen)

      b:logout()
      net:run(5)
      a.core:giveSpare(id)
      net:run(5)
      b.events = {}
      b:login()
      net:run(40)
      local texts = {}
      for i, line in ipairs(events(b, "awaySummary")[1].spares) do texts[i] = line.text end
      assert.same({ "Ann sent you [Cruel Barb]. Check Bob's mailbox." }, texts)
      assert.equal("mail", events(b, "awaySummary")[1].stories.cards[1].scene)
    end)

    for _, chat in ipairs({ true, false }) do
      for _, toast in ipairs({ true, false }) do
        it(("go to chat %s and toast %s as Core says"):format(tostring(chat), tostring(toast)), function()
          local net, clients = crew({ "Ann", "Bob" })
          local a, b = clients[1], clients[2]
          a.core:setSetting("chatLines", chat)
          a.core:setSetting("toasts", toast)
          local id = post(net, a)
          b.core:claimSpare(a.memberId, id)
          net:run(5)
          local fired = {}
          for _, event in ipairs(a.events) do
            if event[1] == "spare" then fired[#fired + 1] = event[3] end
          end
          if chat or toast then
            assert.same({ { chat = chat, toast = toast } }, fired)
            assert.equal(0, view(a).unseen)
          else
            assert.same({}, fired)
            assert.equal(1, view(a).unseen)
          end
        end)
      end
    end

    it("stay unseen with chat lines and toasts off until the tab is opened", function()
      local net, clients = crew({ "Ann", "Bob" })
      local a, b = clients[1], clients[2]
      a.core:setChatLines(false)
      a.core:setToasts(false)
      local id = post(net, a)
      b.core:claimSpare(a.memberId, id)
      net:run(5)
      assert.same({}, notices(a))
      assert.equal(1, view(a).unseen)
      a.core:sparesSeen()
      assert.equal(0, view(a).unseen)
    end)
  end)

  it("are relayed by a Member in between, Claims too", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" })
    local a, b, c = clients[1], clients[2], clients[3]
    net.drop = function(_, from, to)
      return (from == "Ann" and to == "Cid") or (from == "Cid" and to == "Ann")
    end
    local id = post(net, a)
    b:relink()
    net:run(10)
    assert.is_table(crewRow(c, a, id))
    c.core:claimSpare(a.memberId, id)
    net:run(10)
    b:relink()
    net:run(10)
    assert.equal(c.memberId, yourRow(a, id).winner.memberId)
  end)

  it("keep records with malformed Spares and Claims, minus those items", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local id = post(net, a)
    local function send(sender, fields)
      local rec = {
        id = sender, version = net:now(), displayName = sender, joinedAt = 1,
        characters = { ["Player-0-X" .. sender] = {
          guid = "Player-0-X" .. sender, name = sender, level = 20, lastPlayed = net:now(),
        } },
      }
      for k, v in pairs(fields) do rec[k] = v end
      b.core:received(ns.Codec.encode({ type = "DATA", from = sender, records = { rec } }))
    end
    send("garbled1", {
      spares = { "junk", { i = 1, s = "bad" }, { i = 2, s = "5191", l = 18, t = net:now() } },
      claims = { "junk", { m = a.memberId, i = id, c = "Player-0-Xgarbled1", t = 1 } },
    })
    send("garbled2", { spares = "junk", claims = 7 })
    assert.is_table(b:rowFor({ memberId = "garbled1" }))
    assert.is_table(b:rowFor({ memberId = "garbled2" }))
    local owners = {}
    for _, row in ipairs(view(b).crew) do owners[#owners + 1] = row.ownerId end
    table.sort(owners)
    assert.same({ a.memberId, "garbled1" }, owners)
    assert.equal("garbled1", crewRow(b, a, id).winner.memberId)
  end)

  it("are cleared, Claims too, when you leave", function()
    local net, clients, _, code = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local id = post(net, a)
    local other = post(net, b)
    a.core:claimSpare(b.memberId, other)
    b.core:claimSpare(a.memberId, id)
    net:run(3)
    a.core:leaveCrew()
    net:run(3)
    assert.same({}, view(a).yours)
    assert.equal(0, view(a).claims)
    assert.is_nil(crewRow(b, a, id))
    a:join(code)
    net:run(40)
    assert.is_nil(sent(net, a).spares)
    assert.is_nil(sent(net, a).claims)
    assert.same({}, view(a).yours)
  end)
end)

describe("The Spares tab's words", function()
  local function drawn(row)
    return {
      primary = row.primary, secondary = row.secondary, info = row.info,
      highlight = row.highlight, dimmed = row.dimmed,
    }
  end

  it("words the Crew's Spares and yours, and which buttons show", function()
    local net, clients = crew({ "Ann", "Bob", "Cleo" }, { Cleo = 5 })
    local a, b, c = clients[1], clients[2], clients[3]
    local id = post(net, a)
    assert.same({
      primary = { label = "Claim", enabled = true }, info = "Ann · No claims yet", highlight = false, dimmed = false,
    }, drawn(crewRow(b, a, id)))
    assert.same({
      primary = { label = "Claim", enabled = true }, info = "Ann · No claims yet", highlight = false, dimmed = true,
    }, drawn(crewRow(c, a, id)))
    assert.same({
      primary = { label = "Give", enabled = false }, secondary = { label = "Withdraw" },
      info = "30d left · No claims yet", highlight = false, dimmed = false,
    }, drawn(yourRow(a, id)))

    assert.is_true(b.core:claimSpare(a.memberId, id))
    net:run(5)
    assert.same({
      secondary = { label = "Withdraw" }, info = "Ann · You claimed it for Bob", highlight = true, dimmed = false,
    }, drawn(crewRow(b, a, id)))
    assert.is_false(crewRow(c, a, id).highlight)
    assert.same({
      primary = { label = "Give", enabled = true }, secondary = { label = "Withdraw" },
      info = "30d left · Bob claimed it for Bob", highlight = true, dimmed = false,
    }, drawn(yourRow(a, id)))

    assert.is_true(a.core:giveSpare(id, b.memberId))
    net:run(5)
    assert.same({ info = "Given to Bob (Bob)", highlight = false, dimmed = true }, drawn(yourRow(a, id)))
  end)

  it("says when your Spare's item has left your bags", function()
    local GUID = "Item-0-0000000000A1B2C3"
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    a:putItem(GUID, "bags")
    local id = assert(a.core:postSpare(BARB, 18, { guid = GUID, bindType = 2 }))
    a:bagsUpdated()
    net:run(5)
    a:putItem(GUID, nil):bagsUpdated()
    local row = yourRow(a, id)
    assert.equal("This item has left your bags · No claims yet", row.info)
    assert.is_true(row.highlight)
  end)

  it("lists your Characters to claim for, Main first", function()
    local net, clients = crew({ "Ann", "Bob" })
    local b = clients[2]
    local main = b.character.guid
    b.character = playing("Jaina", 30, { guid = "Player-0-Jaina" })
    b:play()
    net:run(3)
    assert.same({ { guid = main, label = "Bob (20)" }, { guid = "Player-0-Jaina", label = "Jaina (30)" } },
      view(b).claimFor)
    b.core:setMain("Player-0-Jaina")
    assert.same({ { guid = "Player-0-Jaina", label = "Jaina (30)" }, { guid = main, label = "Bob (20)" } },
      view(b).claimFor)
  end)
end)

describe("Spare items in the bags", function()
  local GUID = "Item-0-0000000000A1B2C3"

  local function holds(value, text)
    if type(value) == "string" then return value:find(text, 1, true) ~= nil end
    if type(value) ~= "table" then return false end
    for k, v in pairs(value) do
      if holds(k, text) or holds(v, text) then return true end
    end
    return false
  end

  it("are remembered for the posting Character, and never sent", function()
    local net, clients, ns = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local id = assert(a.core:postSpare(BARB, 18, { guid = GUID, bindType = 2 }))
    net:run(5)
    a:reload()
    net:run(5)

    assert.same({ [id] = GUID }, a.core:spareItems())
    assert.is_not_nil(crewRow(b, a, id))
    assert.is_true(#net.wire > 0)
    for _, item in ipairs(net.wire) do
      assert.is_false(holds(ns.Codec.decode(item.message), GUID))
    end
  end)

  it("are kept per Character", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    local id = assert(a.core:postSpare(BARB, 18, { guid = GUID, bindType = 2 }))
    a:play({ guid = "Player-0-Annalt", name = "Annalt" })
    local other = assert(a.core:postSpare(SWORD, 25, { guid = "Item-0-0000000000D4E5F6" }))
    net:run(3)
    assert.same({ [other] = "Item-0-0000000000D4E5F6" }, a.core:spareItems())
    a:play({ guid = "Player-0-Ann", name = "Ann" })
    assert.same({ [id] = GUID }, a.core:spareItems())
  end)

  it("are forgotten once the Spare is withdrawn, Given or ends", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local withdrawn = assert(a.core:postSpare(BARB, 18, { guid = "Item-0-1" }))
    local given = assert(a.core:postSpare(BARB, 18, { guid = "Item-0-2" }))
    net:run(3)
    assert(a.core:withdrawSpare(withdrawn))
    assert(b.core:claimSpare(a.memberId, given))
    net:run(5)
    assert(a.core:giveSpare(given))
    assert.same({}, a.core:spareItems())

    local ending = assert(a.core:postSpare(BARB, 18, { guid = "Item-0-3" }))
    net:run(3)
    assert.same({ [ending] = "Item-0-3" }, a.core:spareItems())
    net:step(net:now() + 31 * DAY)
    assert.same({}, a.core:spareItems())
  end)

  it("are forgotten when you leave the Crew", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    assert(a.core:postSpare(BARB, 18, { guid = GUID, bindType = 2 }))
    net:run(3)
    a.core:leaveCrew()
    net:run(3)
    assert.same({}, a.core:spareItems())
  end)

  it("refuse what can't be traded, and post nothing", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    local before = #net.wire
    assert.same({ nil, "bound" }, { a.core:postSpare(BARB, 18, { guid = GUID, isBound = true, bindType = 1 }) })
    assert.same({ nil, "questItem" }, { a.core:postSpare(BARB, 18, { guid = GUID, bindType = 4 }) })
    assert.same({ nil, "accountBound" }, { a.core:postSpare(BARB, 18, { guid = GUID, bindType = 8 }) })
    net:run(3)
    assert.equal(before, #net.wire)
    assert.same({}, view(a).yours)
    assert.same({}, view(b).crew)
    assert.same({}, a.core:spareItems())
  end)

  it("aren't needed for a post", function()
    local net, clients = crew({ "Ann" })
    local a = clients[1]
    assert(a.core:postSpare(BARB, 18))
    net:run(3)
    assert.same({}, a.core:spareItems())
  end)
end)

describe("Spares whose item has left the bags", function()
  local GUID = "Item-0-0000000000A1B2C3"

  local function gone(client)
    return events(client, "spareGone")
  end

  local function posted()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a:putItem(GUID, "bags")
    local id = assert(a.core:postSpare(BARB, 18, { guid = GUID, bindType = 2 }))
    a:bagsUpdated()
    net:run(5)
    return net, a, b, id
  end

  it("aren't checked before the bags first settle after login", function()
    local net, a, b, id = posted()
    a:putItem(GUID, nil)
    a:logout()
    net:run(5)
    a:login()
    net:run(10)
    a.bagReads = 0
    a.core:tick()

    assert.equal(0, a.bagReads)
    assert.is_nil(yourRow(a, id).gone)
    assert.is_not_nil(crewRow(b, a, id))
    assert.same({}, gone(a))

    a:bagsUpdated()
    assert.is_nil(yourRow(a, id))
  end)

  it("are noted on the owner's tab when sold, and the note clears on buyback", function()
    local net, a, b, id = posted()
    a:putItem(GUID, nil):bagsUpdated()
    net:run(5)
    assert.is_true(yourRow(a, id).gone)
    assert.is_not_nil(crewRow(b, a, id))
    assert.same({}, gone(a))

    a:putItem(GUID, "bags"):bagsUpdated()
    assert.is_nil(yourRow(a, id).gone)
  end)

  it("count an equipped item as gone", function()
    local _, a, _, id = posted()
    a:putItem(GUID, "equipped"):bagsUpdated()
    assert.is_true(yourRow(a, id).gone)
  end)

  it("aren't ended by a /reload, since buyback survives it", function()
    local net, a, _, id = posted()
    a:putItem(GUID, nil):bagsUpdated()
    a:reload()
    net:run(5)
    a:bagsUpdated()
    assert.is_true(yourRow(a, id).gone)
    assert.same({}, gone(a))
  end)

  it("are withdrawn at the next login without a Claim, and the owner is told once", function()
    local net, a, b, id = posted()
    a:putItem(GUID, nil):bagsUpdated()
    a:logout()
    net:run(5)
    a:login()
    net:run(15)
    a.events = {}
    a:bagsUpdated()
    assert.same({ "changed", "spareGone" }, { a.events[1][1], a.events[2][1] })
    a:bagsUpdated()
    net:run(5)

    assert.is_nil(yourRow(a, id))
    assert.is_nil(crewRow(b, a, id))
    local told = gone(a)
    assert.equal(1, #told)
    assert.equal("withdrawn", told[1].action)
    assert.equal(id, told[1].id)
    assert.equal("[Cruel Barb]", told[1].link)
    assert.same({}, a.core:spareItems())
  end)

  it("ask the owner at the next login when there's a Claim, and ask again the login after", function()
    local net, a, b, id = posted()
    assert(b.core:claimSpare(a.memberId, id))
    net:run(5)
    a:putItem(GUID, nil):bagsUpdated()
    a:logout()
    net:run(5)
    a:login()
    net:run(5)
    a:bagsUpdated()
    a:bagsUpdated()

    local told = gone(a)
    assert.equal(1, #told)
    assert.equal("ask", told[1].action)
    assert.equal(id, told[1].id)
    assert.equal(b.memberId, told[1].winner.memberId)
    assert.equal("Bob", told[1].winner.character)
    assert.is_true(yourRow(a, id).gone)
    assert.is_not_nil(crewRow(b, a, id))

    a:logout()
    net:run(5)
    a:login()
    a:bagsUpdated()
    assert.equal(2, #gone(a))
    assert.equal("ask", gone(a)[2].action)
    assert(a.core:giveSpare(id, told[1].winner.memberId))
  end)

  it("are kept when the item is back by the next login", function()
    local net, a, b, id = posted()
    a:putItem(GUID, nil):bagsUpdated()
    a:putItem(GUID, "bags")
    a:logout()
    net:run(5)
    a:login()
    a:bagsUpdated()
    net:run(5)
    assert.is_nil(yourRow(a, id).gone)
    assert.is_not_nil(crewRow(b, a, id))
    assert.same({}, gone(a))
  end)

  it("are never checked without a stored item GUID", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a = clients[1]
    local id = assert(a.core:postSpare(BARB, 18))
    a:logout()
    net:run(5)
    a:login()
    a:bagsUpdated()
    assert.is_not_nil(yourRow(a, id))
    assert.is_nil(yourRow(a, id).gone)
    assert.equal(0, a.bagReads)
  end)
end)
