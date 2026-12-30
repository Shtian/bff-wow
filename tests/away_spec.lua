local load = require("tests.load")

local NEW_YEAR = 1000
local WEEK_WITHOUT_SQUARES = NEW_YEAR + 7 * 86400

local function playing(name, level, extra)
  local character = {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = level or 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for k, v in pairs(extra or {}) do character[k] = v end
  return character
end

local function crew(names, levels, clock)
  local ns = load()
  local net = ns.FakeNet.new({ clock = clock or WEEK_WITHOUT_SQUARES })
  local clients = {}
  for i, name in ipairs(names) do
    local level = levels and levels[name]
    clients[i] = net:add(name, { character = playing(name, level) }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients, code
end

local function summaries(client)
  local list = {}
  for _, event in ipairs(client.events) do
    if event[1] == "awaySummary" then list[#list + 1] = event[2] end
  end
  return list
end

local function chatLines(client)
  local lines = {}
  for _, event in ipairs(client.events) do
    if event[1] == "feedEntry" then lines[#lines + 1] = event[2].text end
  end
  return lines
end

local function events(client, name)
  local list = {}
  for _, event in ipairs(client.events) do
    if event[1] == name then list[#list + 1] = event[2] end
  end
  return list
end

local function levels(summary)
  local character = summary.members[1].characters[1]
  return { from = character.from, level = character.level }
end

local WORDING = { cheer = true, respects = true, label = true, gained = true }
local function rows(member)
  local list = {}
  for i, character in ipairs(member.characters) do
    local row = {}
    for k, v in pairs(character) do
      if not WORDING[k] then row[k] = v end
    end
    list[i] = row
  end
  return list
end

local function relog(net, client)
  client.events = {}
  client:login()
  net:run(40)
end

describe("While you were away", function()
  it("dates the summary from the earliest missed entry through login", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" }, nil, NEW_YEAR)
    local a, b = unpack(clients)
    b:logout()
    net:run(5)
    a:play({ level = 12 })
    net:run(5)
    a:logout()
    net:step(net.clock + 2 * 86400)
    relog(net, b)
    assert.equal("1–3 Jan", summaries(b)[1].date)
  end)

  it("shows both years for news over New Year", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" }, nil, NEW_YEAR)
    local a, b = unpack(clients)
    net:step(net.clock + 364 * 86400)
    b:logout()
    net:run(5)
    a:play({ level = 12 })
    net:run(5)
    a:logout()
    net:step(net.clock + 2 * 86400)
    relog(net, b)
    assert.equal("31 Dec 1970 – 2 Jan 1971", summaries(b)[1].date)
  end)

  it("lets you pay Respects beside the Grave, or directly from the text with Camp off", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" })
    local a, b, c = unpack(clients)
    c.core:setSetting("camp", false)
    b:logout()
    c:logout()
    net:run(4)
    a:play({ deaths = 1 })
    relog(net, b)
    relog(net, c)
    local stories = summaries(b)[1].stories
    assert.equal("rain", stories.backdrop)
    assert.is_nil(summaries(c)[1].stories.backdrop)
    assert.is_true(b.core:react(stories.rows[1].action.key))
    assert.is_true(c.core:react(summaries(c)[1].stories.rows[1].action.key))
  end)

  it("rotates the featured level gain across logins, skipping text-only summaries", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = unpack(clients)
    local scenes = {}
    for level = 11, 17 do
      b.core:setSetting("camp", level ~= 12)
      b:logout()
      net:run(5)
      a:play({ level = level })
      relog(net, b)
      local stories = summaries(b)[1].stories
      if level == 12 then
        assert.is_nil(stories.lead)
      else
        scenes[#scenes + 1] = stories.lead.scene
      end
    end
    assert.same({ "moonfall", "harvestHill", "lanternQuay", "frostwatch", "trail", "moonfall" }, scenes)
  end)

  it("gives two level cards different pictures and advances once per shown card", function()
    local net, clients = crew({ "Ann", "Bob", "Cid", "Dee" })
    local a, b, c, d = unpack(clients)
    local scenes = {}
    for level = 11, 13 do
      d:logout()
      net:run(5)
      a:play({ level = level })
      b:play({ level = level })
      c:play({ level = level })
      relog(net, d)
      local stories = summaries(d)[1].stories
      assert.equal(2, #stories.cards)
      for _, card in ipairs(stories.cards) do
        scenes[#scenes + 1] = card.scene
        assert.is_true(d.core:react(card.action.key))
      end
    end
    assert.same({ "glowcapGrove", "amberBridge", "crystalMine", "snowboundInn", "forest", "glowcapGrove" }, scenes)
  end)

  it("keeps each rotation in place while another kind of story takes its spot", function()
    local net, clients = crew({ "Ann", "Bob", "Cid", "Dee" })
    local a, b, c, d = unpack(clients)
    d:logout()
    net:run(5)
    a:play({ level = 11, deaths = 1 })
    b:play({ level = 11, deaths = 1 })
    c:play({ level = 11, deaths = 1 })
    relog(net, d)
    local busy = summaries(d)[1].stories
    assert.equal("moonfall", busy.lead.scene)
    assert.same({}, busy.cards)

    d:logout()
    net:run(5)
    a:play({ level = 12 })
    a.core:encounterEnded({ encounterId = 2747, success = true, instanceType = "party", party = {} })
    net:run(5)
    relog(net, d)
    local clear = summaries(d)[1].stories
    assert.equal("harbour", clear.lead.scene)
    assert.equal("glowcapGrove", clear.cards[1].scene)

    d:logout()
    net:run(5)
    b:play({ level = 13 })
    c:play({ level = 12 })
    relog(net, d)
    local levelsOnly = summaries(d)[1].stories
    assert.equal("harvestHill", levelsOnly.lead.scene)
    assert.equal("amberBridge", levelsOnly.cards[1].scene)
  end)

  it("features the biggest level gain on a busy day without a milestone", function()
    local net, clients = crew({ "Ann", "Bob", "Cid", "Dee" }, { Cid = 42 })
    local a, b, c, d = unpack(clients)
    d:logout()
    net:run(3)
    a:play({ level = 13, deaths = 1 })
    net:run(5)
    b:play({ level = 11, deaths = 1 })
    c:play({ level = 44, deaths = 1 })
    net:run(5)
    relog(net, d)
    local stories = summaries(d)[1].stories
    assert.is_not_nil(stories.lead)
    assert.equal("LEVEL UP", stories.lead.label)
    assert.equal("Ann", stories.lead.title)
    assert.equal("Level 10 to 13", stories.lead.detail)
    assert.equal(6, stories.total)
    assert.equal(5, #stories.rows)
    assert.equal("1 more in Feed", stories.more)
    assert.is_true(d.core:react(stories.lead.action.key))
  end)

  it("keeps every update after a busy weekend with max level at the top and no small scenes", function()
    local net, clients = crew({ "Ann", "Bob", "Cid", "Dee" }, { Ann = 58 })
    local a, b, c, d = unpack(clients)
    d:logout()
    net:run(3)
    a:play({ level = 60, deaths = 1 })
    a.core:encounterEnded({ encounterId = 2760, success = true, instanceType = "party", party = {} })
    b:play({ level = 11, deaths = 1 })
    c:play({ level = 12, deaths = 1 })
    net:run(5)
    relog(net, d)
    local stories = summaries(d)[1].stories
    assert.equal("Ann reached 60", stories.lead.title)
    assert.equal("summit", stories.lead.scene)
    assert.same({}, stories.cards)
    assert.equal(7, #stories.rows)
    assert.equal(8, stories.total)
    assert.equal("squares", stories.rows[7].kind)
    assert.is_true(stories.paged)
    assert.is_true(d.core:react(stories.lead.action.key))
  end)

  it("leads with the first Clear and keeps a level gain alongside it", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:logout()
    a:play({ level = 11 })
    a.core:encounterEnded({ encounterId = 2747, success = true, instanceType = "party", party = {} })
    net:run(5)
    relog(net, b)
    local stories = summaries(b)[1].stories
    assert.equal("The Deadmines", stories.lead.title)
    assert.equal("harbour", stories.lead.scene)
    assert.equal("Ann", stories.cards[1].name)
  end)

  it("condenses missed dings and deaths per Character, once, with no chat lines", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" }, { Ann = 22 })
    local a, c = clients[1], clients[3]

    c:logout()
    net:run(5)
    a:play({ level = 23 })
    net:run(5)
    a:play({ level = 24, deaths = 1 })
    net:run(5)
    a:play({ deaths = 2 })
    net:run(5)

    relog(net, c)
    local all = summaries(c)
    assert.equal(1, #all)
    local summary = all[1]
    assert.equal(2, summary.count)
    local stories = summary.stories
    assert.equal("LEVEL UP", stories.lead.label)
    assert.equal("Level 22 to 24", stories.lead.detail)
    assert.same({}, stories.cards)
    assert.equal("Ann died twice", stories.rows[1].text)
    assert.is_true(c.core:react(stories.lead.action.key))
    assert.is_true(c.core:react(stories.rows[1].action.key))
    assert.equal(1, #summary.members)
    local ann = summary.members[1]
    assert.equal(a.memberId, ann.memberId)
    assert.equal("Ann", ann.displayName)
    assert.equal("Ann", ann.main)
    assert.equal("WARRIOR", ann.classFilename)
    assert.same({
      { name = "Ann", main = true, from = 22, level = 24, deaths = 2 },
    }, rows(ann))
    assert.same({}, ann.highlights)
    assert.same({}, chatLines(c))
    assert.equal(0, c.core:feed().unseen)

    net:run(60)
    assert.equal(1, #summaries(c))
  end)

  it("never shows after a /reload", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b.core:setChatLines(false)
    b.core:setToasts(false)
    a:play({ level = 11 })
    net:run(3)

    b.events = {}
    b:reload()
    net:run(60)
    assert.same({}, summaries(b))
    assert.equal(1, b.core:feed().unseen)
  end)

  it("waits while the link is down", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:logout()
    net:run(5)
    a:play({ level = 11 })
    net:run(5)

    b.events = {}
    b:lockdown(true)
    b:login()
    net:run(60)
    assert.same({}, summaries(b))

    b:lockdown(false)
    net:run(40)
    assert.equal(1, #summaries(b))
    assert.same({ from = 10, level = 11 }, levels(summaries(b)[1]))
  end)

  it("starts settling over when the link drops before it settles", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:logout()
    net:run(5)
    a:play({ level = 11 })
    net:run(5)

    b.events = {}
    a:lockdown(true)
    b:login()
    net:run(5)
    b:lockdown(true)
    a:lockdown(false)
    net:run(60)
    assert.same({}, summaries(b))

    b:lockdown(false)
    net:run(40)
    assert.equal(1, #summaries(b))
    assert.same({ from = 10, level = 11 }, levels(summaries(b)[1]))
  end)

  it("takes in entries that arrive while settling", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b:logout()
    net:run(5)

    b.events = {}
    b:login()
    net:run(3)
    a:play({ level = 11 })
    net:run(40)
    assert.equal(1, #summaries(b))
    assert.same({ from = 10, level = 11 }, levels(summaries(b)[1]))
    assert.same({}, chatLines(b))
  end)

  it("shows nothing when nothing is unseen", function()
    local net, clients = crew({ "Ann", "Bob" })
    local b = clients[2]
    b:logout()
    net:run(5)

    relog(net, b)
    assert.same({}, summaries(b))
  end)

  it("leaves your own entries out", function()
    local net, clients = crew({ "Ann", "Bob" })
    local b = clients[2]
    b:logout()
    net:run(5)
    b.character.level = 11

    relog(net, b)
    assert.same({}, summaries(b))
  end)

  it("isn't shown with the popup setting off, and the entries stay unseen", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    assert.is_true(b.core:isAwayPopupOn())
    local changed = b:count("settingChanged")
    b.core:setAwayPopup(false)
    assert.is_false(b.core:isAwayPopupOn())
    assert.equal(changed + 1, b:count("settingChanged"))
    b.core:setAwayPopup(false)
    assert.equal(changed + 1, b:count("settingChanged"))

    b:logout()
    net:run(5)
    a:play({ level = 11 })
    net:run(5)

    relog(net, b)
    assert.is_false(b.core:isAwayPopupOn())
    assert.same({}, summaries(b))
    assert.equal(1, b.core:feed().unseen)
    assert.same({}, chatLines(b))
  end)

  it("orders Members by recent activity, and highlights max level, joined and left", function()
    local net, clients, code = crew({ "Ann", "Bob", "Cid", "Dee" }, { Ann = 58, Bob = 30 })
    local a, b, c, d = clients[1], clients[2], clients[3], clients[4]

    d:logout()
    net:run(5)
    a:play({ level = 60 })
    net:run(5)
    c.core:leaveCrew()
    net:run(5)
    b:play({ deaths = 1 })
    net:run(5)
    local eve = net:add("Eve"):login()
    eve:join(code)
    net:run(40)

    relog(net, d)
    local members = summaries(d)[1].members
    local names = {}
    for i, member in ipairs(members) do names[i] = member.displayName end
    assert.same({ "Eve", "Bob", "Cid", "Ann" }, names)
    assert.same({ { kind = "joined", text = "Eve joined the Crew" } }, members[1].highlights)
    assert.same({}, members[1].characters)
    assert.same({ { name = "Bob", main = true, deaths = 1 } }, rows(members[2]))
    assert.same({ { kind = "left", text = "Cid left the Crew" } }, members[3].highlights)
    assert.same({
      { name = "Ann", main = true, from = 58, level = 60, maxLevel = true },
    }, rows(members[4]))
    assert.same({ { kind = "maxLevel", text = "Ann reached max level!" } }, members[4].highlights)
    assert.equal(4, summaries(d)[1].count)
    local stories = summaries(d)[1].stories
    assert.equal(4, stories.total)
    assert.equal("Eve joined the Crew", stories.lead.title)
    assert.is_true(d.core:react(stories.lead.action.key))
  end)

  it("introduces a new Alt in the meadow and leaves a plain row with Camp off", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" })
    local a, b, c = unpack(clients)
    c.core:setSetting("camp", false)
    b:logout()
    c:logout()
    net:run(5)
    a.character = playing("Jaina", 5)
    a:play()
    net:run(5)
    relog(net, b)
    relog(net, c)
    local stories = summaries(b)[1].stories
    assert.is_not_nil(stories.lead)
    assert.equal("meadow", stories.lead.scene)
    assert.equal("Ann", stories.lead.title)
    assert.equal("NEW CHARACTER", stories.lead.label)
    assert.equal("Alt Jaina · Level 5", stories.lead.detail)
    assert.is_true(b.core:react(stories.lead.action.key))
    local plain = summaries(c)[1].stories
    assert.is_nil(plain.lead)
    assert.equal("Ann (Alt Jaina) · New Character at level 5", plain.rows[1].text)
  end)

  it("names Alts and new Characters, with the Main first", function()
    local net, clients = crew({ "Ann", "Bob" }, { Ann = 18 })
    local a, b = clients[1], clients[2]
    local thrall = a.character.guid
    a.core:setMain(thrall)
    a.character = playing("Jaina", 10, { guid = "Player-0-Jaina", classFilename = "MAGE" })
    a:play()
    net:run(5)

    b:logout()
    net:run(5)
    a:play({ level = 12, deaths = 1 })
    net:run(5)
    a.character = playing("Rexxar", 5, { guid = "Player-0-Rexxar", classFilename = "HUNTER" })
    a:play()
    net:run(5)
    a:play({ level = 7 })
    net:run(5)
    a.character = playing("Ann", 20, { guid = thrall })
    a:play()
    net:run(5)

    relog(net, b)
    local ann = summaries(b)[1].members[1]
    assert.equal("Ann", ann.main)
    assert.same({
      { name = "Ann", main = true, from = 18, level = 20 },
      { name = "Jaina", from = 10, level = 12, deaths = 1 },
      { name = "Rexxar", new = true, level = 7 },
    }, rows(ann))
  end)

  it("keeps a ding on the first Character while its player is on a lower-level Alt", function()
    local net, clients = crew({ "Ann", "Bob" }, { Ann = 18 })
    local a, b = clients[1], clients[2]
    b:logout()
    net:run(5)
    a:play({ level = 20 })
    net:run(5)
    a.character = playing("Jaina", 10, { guid = "Player-0-Jaina", classFilename = "PALADIN" })
    a:play()
    net:run(5)

    relog(net, b)
    local ann = summaries(b)[1].members[1]
    assert.equal("Ann", ann.main)
    assert.equal("WARRIOR", ann.classFilename)
    assert.same({
      { name = "Ann", main = true, from = 18, level = 20 },
      { name = "Jaina", new = true, level = 10 },
    }, rows(ann))
  end)

  it("gives each row a Cheer and Respects, and a joined Member a Welcome", function()
    local net, clients, code = crew({ "Ann", "Bob", "Cid" }, { Ann = 22 })
    local a, c = clients[1], clients[3]
    c:logout()
    net:run(5)
    a:play({ level = 23 })
    net:run(3)
    a:play({ level = 24, deaths = 1 })
    net:run(3)
    a:play({ deaths = 3 })
    net:run(3)
    local eve = net:add("Eve"):login()
    eve:join(code)
    net:run(40)

    relog(net, c)
    local members = summaries(c)[1].members
    assert.equal("Eve", members[1].displayName)
    local welcome = members[1].welcome
    assert.same({ memberId = eve.memberId, kind = "joined", n = eve.core.ledger:own().joinedAt }, welcome.key)
    assert.is_false(welcome.reacted)

    local ann = members[2].characters[1]
    assert.same({ memberId = a.memberId, guid = a.character.guid, kind = "ding", n = 24 }, ann.cheer.key)
    assert.same({ memberId = a.memberId, guid = a.character.guid, kind = "death", n = 3 }, ann.respects.key)
    assert.is_true(c.core:react(ann.cheer.key))
    assert.is_true(c.core:react(ann.respects.key))
    assert.is_true(c.core:react(welcome.key))
    net:run(5)
    assert.equal(2, #events(a, "reaction"))
    assert.equal(1, #events(eve, "reaction"))
    assert.equal("Cid welcomed you", events(eve, "reaction")[1].text)
  end)

  it("labels Characters and shows levels gained", function()
    local net, clients = crew({ "Ann", "Bob" }, { Ann = 18 })
    local a, b = clients[1], clients[2]
    local thrall = a.character.guid
    a.core:setMain(thrall)
    a.character = playing("Jaina", 10, { guid = "Player-0-Jaina", classFilename = "MAGE" })
    a:play()
    net:run(5)

    b:logout()
    net:run(5)
    a:play({ level = 12 })
    net:run(5)
    a.character = playing("Rexxar", 5, { guid = "Player-0-Rexxar", classFilename = "HUNTER" })
    a:play()
    net:run(5)
    a.character = playing("Ann", 20, { guid = thrall })
    a:play()
    net:run(5)

    relog(net, b)
    local summary = summaries(b)[1]
    assert.equal(3, summary.stories.total)
    assert.equal(60, summary.maxLevel)
    local labels, gained = {}, {}
    for i, character in ipairs(summary.members[1].characters) do
      labels[i] = character.label or false
      gained[i] = character.gained or false
    end
    assert.same({ false, "Alt Jaina", "Alt Rexxar" }, labels)
    assert.same({ "+2", "+2", "new" }, gained)
  end)

  it("names a Main named unlike the Member", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    a.core:setDisplayName("Annie")
    net:run(5)
    b:logout()
    net:run(5)
    a:play({ deaths = 1 })
    net:run(5)

    relog(net, b)
    local summary = summaries(b)[1]
    assert.equal("Annie (Ann) died", summary.stories.rows[1].text)
    local character = summary.members[1].characters[1]
    assert.equal("Ann", character.label)
    assert.is_nil(character.gained)
  end)

  it("tags a Member joined, highlighted, or left, but not max level", function()
    local net, clients, code = crew({ "Ann", "Bob", "Cid", "Dee" }, { Ann = 59 })
    local a, c, d = clients[1], clients[3], clients[4]
    d:logout()
    net:run(5)
    a:play({ level = 60 })
    net:run(5)
    c.core:leaveCrew()
    net:run(5)
    local eve = net:add("Eve"):login()
    eve:join(code)
    net:run(40)

    relog(net, d)
    local tags = {}
    for _, member in ipairs(summaries(d)[1].members) do tags[member.displayName] = member.tags end
    assert.same({ { text = "joined", highlight = true } }, tags.Eve)
    assert.same({ { text = "left", highlight = false } }, tags.Cid)
    assert.same({}, tags.Ann)
  end)
end)
