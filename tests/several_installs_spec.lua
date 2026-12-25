local load = require("tests.load")

local OwnClears = load().Clears

local DAY = 24 * 60 * 60
local SETTLED = 40

local function copied(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for k, v in pairs(value) do result[k] = copied(v) end
  return result
end

local function legacyGossip()
  local legacy = {}
  assert(loadfile("tests/fixtures/legacy_gossip.lua"))("BFF", legacy)
  return legacy.Gossip
end

local function crew(friends, friendOptions)
  local ns = load()
  local net = ns.FakeNet.new({ clock = 1000000 })
  local ann = net:add("Ann"):login()
  local code = ann:join()
  local others = {}
  for i = 1, friends or 1 do
    others[i] = net:add("Bob" .. string.char(96 + i), friendOptions):login()
    others[i]:join(code)
  end
  net:run(SETTLED)
  return net, ann, others, ns
end

local function useOtherComputer(net, ann, otherDb)
  ann:logout()
  local thisDb = ann.db
  ann.db = otherDb
  net:run(60)
  return thisDb
end

local function login(net, client)
  client:login()
  net:run(SETTLED)
  return client
end

local function slayRare(net, client, npcId)
  client.core:rareKilled({ npcId = npcId, name = "Rare " .. npcId, zone = "Durotar" })
  net:run(70)
end

local function lastDataFrom(net, client)
  local record
  for _, message in ipairs(net:sent(0, client.name, "DATA")) do
    for _, sent in ipairs(message.records) do
      if sent.id == client.memberId then record = sent end
    end
  end
  return record
end

local function raresSent(net, client)
  local ids = {}
  for id in pairs(lastDataFrom(net, client).rares or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end

local function kindsAbout(client, memberId)
  local kinds = {}
  for _, day in ipairs(client.core:feed()) do
    for _, entry in ipairs(day.entries or {}) do
      if entry.memberId == memberId then kinds[#kinds + 1] = entry.kind end
    end
  end
  return kinds
end

describe("A Member on two computers", function()
  it("keeps what each computer did, back and forth", function()
    local net, ann = crew()
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    local desktop = useOtherComputer(net, ann, laptop)
    login(net, ann)
    slayRare(net, ann, 222)
    assert.same({ 111, 222 }, raresSent(net, ann))

    useOtherComputer(net, ann, desktop)
    login(net, ann)
    slayRare(net, ann, 333)
    assert.same({ 111, 222, 333 }, raresSent(net, ann))
  end)

  it("gets it back from any of nine friends", function()
    local net, ann = crew(9)
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(70)
    assert.same({ 111 }, raresSent(net, ann))
  end)

  it("gets it back from a friend on an older BFF", function()
    local net, ann = crew(1, { gossip = legacyGossip() })
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(70)
    assert.same({ 111 }, raresSent(net, ann))
  end)

  it("takes in the other computer's copy when the friend holding it logs in later", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    others[1]:logout()
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    slayRare(net, ann, 222)
    others[1]:login()
    net:run(SETTLED + 70)
    assert.same({ 111, 222 }, raresSent(net, ann))
  end)

  it("sends nothing of its own until friends have had time to answer", function()
    local net, ann = crew()
    ann:logout()
    net:run(60)
    local mark = #net.wire
    ann:login()
    ann:play({ level = 11 })
    net:run(9)
    assert.same({}, net:sent(mark, "Ann", "DATA"))
    net:run(5)
    assert.is_true(#net:sent(mark, "Ann", "DATA") > 0)
  end)

  it("shows online at once while it listens", function()
    local net, ann, others = crew()
    ann:logout()
    net:run(60)
    assert.is_false(others[1]:rowFor(ann).online)
    ann:login()
    net:run(3)
    assert.is_true(others[1]:rowFor(ann).online)
  end)

  it("brings nothing taken in as news", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    ann:play({ level = 12, deaths = 2 })
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.events = {}
    login(net, ann)
    assert.equal(0, ann:count("notice"))
    assert.equal(2, ann.core:deaths(ann.character.guid))
    assert.same({}, kindsAbout(ann, ann.memberId))
    assert.is_true(others[1]:rowFor(ann).online)
  end)

  it("counts a death on top of those from the other computer", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    ann:play({ deaths = 3 })
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.character.deaths = 0
    login(net, ann)
    assert.equal(3, others[1]:rowFor(ann).deaths)
    ann:play({ deaths = ann.core:deaths(ann.character.guid) + 1 })
    net:run(5)
    assert.equal(4, others[1]:rowFor(ann).deaths)
  end)

  it("keeps an Alt removed on the other computer removed", function()
    local net, ann, others = crew()
    ann:logout()
    ann.character = { guid = "Player-0-Annalt", name = "Annalt", level = 4, classFilename = "MAGE", zone = "Durotar" }
    login(net, ann)
    ann:logout()
    ann.character = { guid = "Player-0-Ann", name = "Ann", level = 10, classFilename = "MAGE", zone = "Durotar" }
    login(net, ann)
    local desktop = useOtherComputer(net, ann, copied(ann.db))
    slayRare(net, login(net, ann), 111)
    local laptop = useOtherComputer(net, ann, desktop)
    login(net, ann)
    assert.equal(1, #others[1]:rowFor(ann).alts)

    assert.is_true(ann.core:removeAlt(ann.memberId, "Player-0-Annalt"))
    net:run(5)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    assert.same({}, others[1]:rowFor(ann).alts)
    assert.same({}, ann.core:rows()[1].alts)
  end)

  it("takes the display name chosen on the other computer", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    ann.core:setDisplayName("Annie")
    net:run(5)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    assert.equal("Annie", others[1]:rowFor(ann).displayName)
  end)

  it("leaves the Crew here too after leaving it on the other computer", function()
    local net, ann = crew()
    local laptop = copied(ann.db)
    ann.core:leaveCrew()
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.events = {}
    login(net, ann)
    assert.is_nil(ann.core:crew())
    assert.equal(1, ann:count("notice", "leftCrewElsewhere"))
    assert.equal(1, #ann.core:crews().left)

    ann.core:rejoinCrew(ann.core:crews().left[1].id)
    ann:relink()
    net:run(SETTLED + 70)
    assert.is_table(ann.core:crew())
  end)

  it("keeps sending to a friend who can't send its copy back", function()
    local net, ann, others = crew()
    local laptop = copied(ann.db)
    slayRare(net, ann, 111)
    others[1].core:removeMember(ann.memberId)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(5 * 60)
    local mark = #net.wire
    ann:play({ level = 11 })
    net:run(5)
    assert.is_true(#net:sent(mark, "Ann", "DATA") > 0)
  end)
end)

local function wipe(net, client)
  client:logout()
  client.db = {}
  net:run(60)
  client.events = {}
  return client:login()
end

local function crewNews(client)
  local lines = {}
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.kind == "joined" or entry.kind == "left" or entry.kind == "newCharacter" then
        lines[#lines + 1] = entry.text
      end
    end
  end
  return lines
end

local function rejoin(net, client, code, name)
  assert(client.core:joinCrew(code, name or client.name))
  client:relink()
  net:run(SETTLED + 70)
  client:noteMemberId()
  return client
end

local function playAs(client, name, level)
  client.character = { guid = "Player-0-" .. name, name = name, level = level, classFilename = "MAGE", zone = "Durotar", deaths = 0 }
end

describe("A Member whose BFF data is gone", function()
  it("is the same Member again after joining with the code, without a line at friends", function()
    local net, ann, others = crew(2)
    local id, code = ann.memberId, ann.core:crew().code
    slayRare(net, ann, 111)
    local before = crewNews(others[1])
    wipe(net, ann)
    rejoin(net, ann, code)
    assert.equal(id, ann.memberId)
    assert.same({ 111 }, raresSent(net, ann))
    assert.same(before, crewNews(others[1]))
    assert.equal(3, #others[1].core:rows())
    assert.equal(3, #ann.core:rows())
    assert.is_true(others[1]:rowFor(ann).online)
  end)

  it("keeps the name typed when joining and the Main friends kept", function()
    local net, ann, others = crew()
    local code = ann.core:crew().code
    ann:logout()
    playAs(ann, "Annalt", 4)
    login(net, ann)
    assert.is_true(ann.core:setMain("Player-0-Ann"))
    net:run(5)
    wipe(net, ann)
    rejoin(net, ann, code, "Annie")
    local row = others[1]:rowFor(ann)
    assert.equal("Annie", row.displayName)
    assert.is_true(row.onAlt)
  end)

  it("is welcomed back once", function()
    local net, ann = crew()
    local code = ann.core:crew().code
    wipe(net, ann)
    rejoin(net, ann, code)
    assert.equal(1, ann:count("notice", "welcomeBack"))
    ann:logout()
    login(net, ann)
    assert.equal(1, ann:count("notice", "welcomeBack"))
  end)

  it("is recognised when the first friend logs in days after joining, across a /reload", function()
    local net, ann, others = crew()
    local id, code = ann.memberId, ann.core:crew().code
    slayRare(net, ann, 111)
    others[1]:logout()
    wipe(net, ann)
    rejoin(net, ann, code)
    ann:reload()
    net:run(60)
    ann:logout()
    net:run(60)
    login(net, ann)
    others[1]:login()
    net:run(SETTLED + 70)
    ann:noteMemberId()
    assert.equal(id, ann.memberId)
    assert.same({ 111 }, raresSent(net, ann))
    assert.equal(2, #others[1].core:rows())
  end)

  it("is recognised by a friend on an older BFF", function()
    local net, ann, others = crew(1, { gossip = legacyGossip() })
    local id, code = ann.memberId, ann.core:crew().code
    wipe(net, ann)
    rejoin(net, ann, code)
    assert.equal(id, ann.memberId)
    assert.equal(2, #others[1].core:rows())
  end)

  it("joins as someone new after leaving the Crew", function()
    local net, ann = crew()
    local id, code = ann.memberId, ann.core:crew().code
    ann.core:leaveCrew()
    net:run(5)
    wipe(net, ann)
    rejoin(net, ann, code)
    assert.are_not.equal(id, ann.memberId)
    assert.equal(0, ann:count("notice", "welcomeBack"))
  end)
end)

describe("Someone new", function()
  it("joins with one line at friends and none about themselves twice", function()
    local net, ann, others = crew()
    local cat = net:add("Cat"):login()
    cat:join(ann.core:crew().code)
    net:run(SETTLED)
    for _, friend in ipairs({ ann, others[1] }) do
      local lines = 0
      for _, text in ipairs(crewNews(friend)) do
        if text == "Cat joined the Crew" then lines = lines + 1 end
      end
      assert.equal(1, lines)
    end
    assert.equal(0, cat:count("notice", "welcomeBack"))
  end)
end)

describe("Two Member ids for one person", function()
  local function duplicated()
    local net, ann, others = crew()
    local older, code = ann.memberId, ann.core:crew().code
    slayRare(net, ann, 111)
    local desktop = useOtherComputer(net, ann, {})
    ann:login()
    ann:join(code, true)
    ann.core.session.recogniseYou = function() end
    net:run(SETTLED)
    local newer = ann.memberId
    assert.is_nil(others[1].core.session.ledger:record(newer).left)
    assert.is_nil(others[1].core.session.ledger:record(older).left)
    assert.are_not.equal(older, newer)
    return net, ann, others, { older = older, newer = newer, desktop = desktop, code = code }
  end

  it("become the older one at the next login of the newer", function()
    local net, ann, others, ids = duplicated()
    ann:logout()
    net:run(60)
    login(net, ann)
    slayRare(net, ann, 222)
    ann:noteMemberId()
    assert.equal(ids.older, ann.memberId)
    assert.same({ 111, 222 }, raresSent(net, ann))
    local gone = others[1].core.session.ledger:record(ids.newer)
    assert.is_true(gone.left)
    assert.equal(ids.older, gone.now)
    for _, text in ipairs(crewNews(others[1])) do assert.is_nil(text:find("left")) end
  end)

  it("become the older one at the next login of the older, and the other computer follows", function()
    local net, ann, others, ids = duplicated()
    local laptop = useOtherComputer(net, ann, ids.desktop)
    login(net, ann)
    slayRare(net, ann, 222)
    ann:noteMemberId()
    assert.equal(ids.older, ann.memberId)
    assert.equal(ids.older, others[1].core.session.ledger:record(ids.newer).now)

    useOtherComputer(net, ann, laptop)
    login(net, ann)
    slayRare(net, ann, 333)
    ann:noteMemberId()
    assert.equal(ids.older, ann.memberId)
    assert.same({ 111, 222, 333 }, raresSent(net, ann))
    assert.is_true(others[1].core.session.ledger:record(ids.newer).left)
    assert.equal(2, #others[1].core:rows())
  end)

  it("become one even when you Removed your own duplicate", function()
    local net, ann, _, ids = duplicated()
    slayRare(net, ann, 222)
    local laptop = useOtherComputer(net, ann, ids.desktop)
    local slot = ann:slot()
    slot.removed[ids.newer] = { displayName = "Ann", version = 5 }
    slot.records[ids.newer] = nil
    login(net, ann)
    net:run(100)
    ann:noteMemberId()
    assert.equal(ids.older, ann.memberId)
    assert.same({}, ann.core:removed())
    assert.same({ 111, 222 }, raresSent(net, ann))
    assert.is_table(laptop)
  end)

  it("bring no news of an Alt friends knew under the other id", function()
    local net, ann, others, ids = duplicated()
    ann:logout()
    playAs(ann, "Annalt", 4)
    ann:login()
    ann.core.session.recogniseYou = function() end
    net:run(SETTLED)
    playAs(ann, "Ann", 10)
    local before = crewNews(others[1])
    useOtherComputer(net, ann, ids.desktop)
    login(net, ann)
    net:run(100)
    assert.equal(1, #others[1]:rowFor({ memberId = ids.older }).alts)
    assert.same(before, crewNews(others[1]))
  end)

  it("leave together: the computer that kept the old id follows", function()
    local net, ann, others, ids = duplicated()
    local laptop = useOtherComputer(net, ann, ids.desktop)
    login(net, ann)
    ann.core:leaveCrew()
    net:run(5)
    useOtherComputer(net, ann, laptop)
    ann.events = {}
    local before = crewNews(others[1])
    login(net, ann)
    assert.is_nil(ann.core:crew())
    assert.equal(1, ann:count("notice", "leftCrewElsewhere"))
    assert.same(before, crewNews(others[1]))
  end)
end)

describe("Friends' records naming an id that went away", function()
  local BARB = "|cff1eff00|Hitem:5191::::::::18:::::::|h[Cruel Barb]|h|r"
  local CLOTH = "|cffffffff|Hitem:2589::::::::18:::::::|h[Linen Cloth]|h|r"

  local function twoIds(friends)
    local net, ann, others = crew(friends)
    local older, code = ann.memberId, ann.core:crew().code
    assert(ann.core:postSpare(CLOTH, 1, {}))
    net:run(70)
    local desktop = useOtherComputer(net, ann, {})
    ann:login()
    ann:join(code, true)
    ann.core.session.recogniseYou = function() end
    net:run(SETTLED)
    return net, ann, others, { older = older, newer = ann.memberId, desktop = desktop }
  end

  local function rowsNamed(list, item)
    local found = {}
    for _, row in ipairs(list) do
      if row.item:find("item:" .. item, 1, true) then found[#found + 1] = row end
    end
    return found
  end

  local function spareNews(client)
    return client:count("spare")
  end

  local function becomeOne(net, ann, ids, onDesktop)
    if onDesktop then
      useOtherComputer(net, ann, ids.desktop)
    else
      ann:logout()
      net:run(60)
    end
    login(net, ann)
    net:run(150)
    ann:noteMemberId()
    assert.equal(ids.older, ann.memberId)
  end

  for _, onDesktop in ipairs({ false, true }) do
    local where = onDesktop and "the older computer" or "the newer computer"

    it("keep a Claim on the right Spare when both used its number, merged on " .. where, function()
      local net, ann, others, ids = twoIds(2)
      assert(ann.core:postSpare(BARB, 1, {}))
      net:run(5)
      assert.is_true(others[1].core:claimSpare(ids.newer, 1))
      net:run(5)
      becomeOne(net, ann, ids, onDesktop)
      others[1]:play({ level = 15 })
      net:run(5)
      for _, viewer in ipairs(others) do
        local barb, cloth = rowsNamed(viewer.core:spares().crew, 5191), rowsNamed(viewer.core:spares().crew, 2589)
        assert.same({ 1, 1 }, { #barb, #cloth })
        assert.equal(others[1].memberId, barb[1].winner.memberId)
        assert.is_nil(cloth[1].winner)
      end
      local mine = rowsNamed(ann.core:spares().yours, 5191)
      assert.equal(others[1].memberId, mine[1].winner.memberId)
      assert.is_true(others[1].core:withdrawClaim(ids.older, mine[1].id))
      net:run(70)
      assert.is_nil(rowsNamed(others[2].core:spares().crew, 5191)[1].winner)
    end)
  end

  it("list a renumbered Spare once after both computers have merged", function()
    local net, ann, others, ids = twoIds(1)
    assert(ann.core:postSpare(BARB, 1, {}))
    net:run(5)
    local laptop = useOtherComputer(net, ann, ids.desktop)
    login(net, ann)
    net:run(70)
    useOtherComputer(net, ann, laptop)
    login(net, ann)
    net:run(70)
    assert.equal(1, #rowsNamed(others[1].core:spares().crew, 5191))
    assert.equal(1, #rowsNamed(others[1].core:spares().crew, 2589))
  end)

  it("keep your Claim and tell the owner only once", function()
    local net, ann, others, ids = twoIds(1)
    local spare = assert(others[1].core:postSpare(BARB, 1, {}))
    net:run(5)
    assert.is_true(ann.core:claimSpare(others[1].memberId, spare))
    net:run(5)
    assert.equal(1, spareNews(others[1]))
    becomeOne(net, ann, ids)
    assert.equal(ids.older, others[1].core:spares().yours[1].winner.memberId)
    assert.equal(1, spareNews(others[1]))
  end)

  it("show a Spare given to you as yours", function()
    local net, ann, others, ids = twoIds(1)
    local spare = assert(others[1].core:postSpare(BARB, 1, {}))
    net:run(5)
    assert.is_true(ann.core:claimSpare(others[1].memberId, spare))
    net:run(5)
    assert.is_true(others[1].core:giveSpare(spare))
    net:run(5)
    becomeOne(net, ann, ids)
    assert.equal(ids.older, others[1].core:spares().yours[1].given.memberId)
  end)

  it("bring no second notice of a Spare you gave", function()
    local net, ann, others, ids = twoIds(1)
    local spare = assert(ann.core:postSpare(BARB, 1, {}))
    net:run(5)
    assert.is_true(others[1].core:claimSpare(ids.newer, spare))
    net:run(5)
    assert.is_true(ann.core:giveSpare(spare))
    net:run(5)
    local before = spareNews(others[1])
    local function gaveLines()
      local count = 0
      for _, day in ipairs(others[1].core:feed().days) do
        for _, entry in ipairs(day.entries) do
          if entry.kind == "gave" then count = count + 1 end
        end
      end
      return count
    end
    assert.equal(1, gaveLines())
    becomeOne(net, ann, ids)
    assert.equal(before, spareNews(others[1]))
    assert.equal(1, gaveLines())
  end)

  it("count you in a dungeon clear once", function()
    local net, ann, others, ids = twoIds(1)
    others[1].core.session.ledger:changeOwn(function(record)
      return OwnClears.add(record, "The Deadmines", net:now(), { others[1].memberId, ids.newer, ids.older })
    end)
    others[1].core.session:ownChanged("clear", "now")
    net:run(5)
    becomeOne(net, ann, ids)
    local function partyOf(client)
      for _, trophy in ipairs(client.core:trophies().shelf) do
        if trophy.instance == "The Deadmines" then return trophy.party end
      end
    end
    assert.same({ "Bob" .. "a", "You" }, (function(p) table.sort(p) return p end)(partyOf(ann)))
    assert.same({ "Ann", "You" }, (function(p) table.sort(p) return p end)(partyOf(others[1])))
    assert.is_true(others[1].core.session.goals:clearedWith("The Deadmines", ids.older))
  end)

  it("keep a Claim while the note has arrived but the merged record hasn't", function()
    local net, ann, others, ids = twoIds(1)
    assert(ann.core:postSpare(BARB, 1, {}))
    net:run(5)
    assert.is_true(others[1].core:claimSpare(ids.newer, 1))
    ann:logout()
    net:run(5)
    local ledger = others[1].core.session.ledger
    local gone = ledger:record(ids.newer)
    ledger:merge({ id = ids.newer, version = math.max(net:now(), gone.version + 1), left = true, now = ids.older, moved = { [1] = 2 } })
    others[1]:play({ level = 15 })
    net:run(5)
    assert.equal(1, #ledger:own().claims)
  end)
end)

describe("OwnCopies.fold", function()
  local OwnCopies = load().OwnCopies

  local function pair()
    return { id = "old", version = 50, joinedAt = 10, displayName = "Ann", characters = {}, main = "a", bff = "1" },
      { id = "new", version = 90, joinedAt = 80, displayName = "Annie", characters = {}, main = "b", bff = "2" }
  end

  it("reaches the same id from either side and keeps this computer's name", function()
    local old, new = pair()
    assert.is_true(OwnCopies.joinedFirst(old, new))
    assert.is_false(OwnCopies.joinedFirst(new, old))
    old.joinedAt, new.joinedAt = nil, nil
    assert.is_true(OwnCopies.joinedFirst(new, old))
    local fromNew = OwnCopies.fold(old, new, new)
    assert.same({ "old", "Annie", "a", "2", 50 }, { fromNew.id, fromNew.displayName, fromNew.main, fromNew.bff, fromNew.after })
    local fromOld = OwnCopies.fold(old, new, old)
    assert.same({ "old", "Ann", "a", "1" }, { fromOld.id, fromOld.displayName, fromOld.main, fromOld.bff })
    assert.is_nil(fromOld.after)
  end)

  it("drops Claims on your own Spares and names one id in Clears", function()
    local old, new = pair()
    new.claims = { { m = "old", i = 1, c = "b", t = 5 }, { m = "bob", i = 2, c = "b", t = 6 } }
    new.clears = { RFC = { t = 5, m = { "new", "bob", "old" } } }
    local merged = OwnCopies.fold(old, new, new)
    assert.equal(1, #merged.claims)
    assert.equal("bob", merged.claims[1].m)
    assert.same({ "old", "bob" }, merged.clears.RFC.m)
  end)

  it("renumbers only the Spares of the id that goes", function()
    local old, new = pair()
    old.spares, new.spares = { { i = 1, s = "100", l = 1, t = 5 } }, { { i = 1, s = "200", l = 1, t = 6 } }
    local merged, renumbered = OwnCopies.fold(old, new, new)
    assert.same({ [1] = 2 }, renumbered)
    assert.same({ "100", "200" }, { merged.spares[1].s, merged.spares[2].s })
    local _, moved = OwnCopies.fold(old, new, old)
    assert.same({ [1] = 2 }, moved)
  end)

  it("finds a Spare already renumbered instead of listing it twice", function()
    local old, new = pair()
    old.spares = { { i = 1, s = "100", l = 1, t = 5 }, { i = 2, s = "200", l = 1, t = 6 } }
    new.spares = { { i = 1, s = "200", l = 1, t = 6 } }
    local merged, moved = OwnCopies.fold(old, new, new)
    assert.equal(2, #merged.spares)
    assert.same({ [1] = 2 }, moved)
  end)
end)

describe("A game crash", function()
  it("loses nothing a friend had already received", function()
    local net, ann = crew()
    ann:reload()
    net:run(5)
    slayRare(net, ann, 111)
    ann:crash()
    net:run(60)
    login(net, ann)
    net:run(70)
    assert.same({ 111 }, raresSent(net, ann))
  end)
end)

describe("OwnCopies", function()
  local ns = load()
  local OwnCopies = ns.OwnCopies

  local function record(fields)
    local result = { id = "ann", version = 100, characters = {} }
    for k, v in pairs(fields or {}) do result[k] = v end
    return result
  end

  local function spare(id, item, time, to)
    return { i = id, s = item, l = 1, t = time, r = to, c = to and "Player-0-Bob" or nil }
  end

  local function spareIds(merged)
    local ids = {}
    for _, item in ipairs(merged.spares or {}) do ids[item.i] = item.s end
    return ids
  end

  it("keeps the earliest first catch and rare, and the highest count", function()
    local merged = OwnCopies.merge(
      record({ catches = { [1] = { t = 50, n = 5, z = "Here" } }, rares = { [7] = { t = 50 } } }),
      record({ catches = { [1] = { t = 20, n = 3, z = "There" }, [2] = { t = 30, n = 1 } }, rares = { [7] = { t = 10 }, [8] = { t = 11 } } }))
    assert.same({ [1] = { t = 20, n = 5, z = "There" }, [2] = { t = 30, n = 1 } }, merged.catches)
    assert.same({ [7] = { t = 10 }, [8] = { t = 11 } }, merged.rares)
  end)

  it("adds up counts when the copy continues what was loaded here", function()
    local base = record({ catches = { [1] = { t = 5, n = 10 } } })
    local mine = record({ catches = { [1] = { t = 5, n = 12 } } })
    local theirs = record({ catches = { [1] = { t = 5, n = 14 } } })
    assert.equal(16, OwnCopies.merge(mine, theirs, base, true).catches[1].n)
    assert.equal(14, OwnCopies.merge(mine, theirs, base, false).catches[1].n)
  end)

  it("drops what the other computer deleted only when its copy continues this one", function()
    local held = { spares = { spare(1, "100", 5) } }
    local mine, theirs, base = record(held), record(), record(held)
    assert.is_nil(OwnCopies.merge(mine, theirs, base, true).spares)
    assert.same({ [1] = "100" }, spareIds(OwnCopies.merge(mine, theirs, base, false)))
  end)

  it("doesn't bring back what was deleted here this session", function()
    local held = { spares = { spare(1, "100", 5) } }
    assert.is_nil(OwnCopies.merge(record(), record(held), record(held), false).spares)
  end)

  it("lets Given beat open", function()
    local merged = OwnCopies.merge(record({ spares = { spare(1, "100", 5, "bob") } }), record({ spares = { spare(1, "100", 5) } }))
    assert.equal("bob", merged.spares[1].r)
  end)

  it("renumbers this computer's Spare when both used the number", function()
    local merged, renumbered = OwnCopies.merge(
      record({ spares = { spare(3, "100", 5) } }), record({ spares = { spare(3, "200", 6), spare(4, "300", 7) } }))
    assert.same({ [3] = "200", [4] = "300", [5] = "100" }, spareIds(merged))
    assert.same({ [3] = 5 }, renumbered)
  end)

  it("keeps the newest of each Character with the highest death count", function()
    local function character(level, lastPlayed, deaths)
      return { a = { guid = "a", name = "Ann", level = level, lastPlayed = lastPlayed, deaths = deaths } }
    end
    local merged = OwnCopies.merge(record({ characters = character(5, 10, 4) }), record({ characters = character(9, 20, 1) }))
    assert.equal(9, merged.characters.a.level)
    assert.equal(4, merged.characters.a.deaths)
  end)

  it("keeps a field a newer BFF wrote", function()
    assert.same({ x = 1 }, OwnCopies.merge(record(), record({ shiny = { x = 1 } })).shiny)
  end)

  it("survives fields of the wrong shape", function()
    local merged = OwnCopies.merge(record({ catches = { [1] = { t = 1, n = 1 } } }),
      record({ catches = "no", rares = { [1] = 5 }, clears = 3, spares = "x", claims = { 4 }, reactions = 1, quests = 7 }))
    assert.same({ [1] = { t = 1, n = 1 } }, merged.catches)
    assert.is_nil(merged.rares)
  end)

  it("forgets gaps after 30 days and keeps at most 30", function()
    local gaps = OwnCopies.noteGap({}, 10, 20)
    assert.is_table(OwnCopies.gapAt(gaps, 15))
    assert.is_nil(OwnCopies.gapAt(gaps, 10))
    assert.is_nil(OwnCopies.gapAt(gaps, 20))
    assert.equal(1, #OwnCopies.noteGap(gaps, 25, 21 + 30 * DAY))
    for i = 2, 60 do gaps = OwnCopies.noteGap(gaps, i * 10, i * 10 + 5) end
    assert.equal(30, #gaps)
  end)
end)

describe("Play times from two computers", function()
  local PlayTimes = load().PlayTimes

  local function summary(week, slot, digit, since)
    return { since = since, week = week, slots = ("0"):rep(slot) .. digit .. ("0"):rep(167 - slot) }
  end

  it("count an hour played on either, week by week", function()
    local both = PlayTimes.combined(summary(100, 3, "1", 50), summary(99, 3, "1", 40))
    assert.same(summary(100, 3, "3", 40), both)
  end)

  it("let weeks older than four age out", function()
    assert.same(summary(104, 3, "1", 40), PlayTimes.combined(summary(104, 3, "1", 50), summary(99, 3, "f", 40)))
  end)
end)
