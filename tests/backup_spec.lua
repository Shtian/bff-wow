local load = require("tests.load")
local json = require("dkjson")

local DAY = 24 * 60 * 60
local NOON = 20800 * DAY + DAY / 2
local ELWYNN, WESTFALL = 1429, 1436
local ZONES = { [ELWYNN] = ELWYNN, [WESTFALL] = WESTFALL }
local BOSSES = { [101] = "The Deadmines" }
local NORMAL = { realmName = "Forever Normal", recordId = 7, faction = "Alliance", serverId = "1", name = "Normal" }
local PVP = { realmName = "Forever PvP", recordId = 8, faction = "Alliance", serverId = "2", name = "PvP" }
local SITE = "https://bffcamp.com/crews#"
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local SETTLED = 40

local function playing(name)
  return {
    guid = "Player-1-" .. name, name = name, classFilename = "WARRIOR", raceFile = "Human", sex = 2, level = 10,
    xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
    professions = { { skillLine = 356, name = "Fishing", icon = 136245, skill = 40, max = 75, secondary = true } },
  }
end

local function crew(...)
  local ns = load()
  local net = ns.FakeNet.new({ clock = NOON, zones = ZONES, finalBosses = BOSSES })
  local clients = {}
  for i, name in ipairs({ ... }) do
    clients[i] = net:add(name, { character = playing(name), ruleset = NORMAL, version = "3.2.0" }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(SETTLED)
  return net, clients, ns
end

local function slay(net, client, npcId)
  client.core:rareKilled({ npcId = npcId, name = "Rare", zone = "Durotar" })
  net:run(70)
end

local function clear(net, clients)
  local party = {}
  for i, client in ipairs(clients) do party[i] = { guid = client.character.guid, name = client.name, isPlayer = true } end
  for _, client in ipairs(clients) do
    client.core:encounterEnded({ encounterId = 101, instanceType = "party", success = true, party = party })
  end
  net:run(SETTLED)
end

local function visit(net, client, mapId)
  client:move({ mapId = mapId, x = 0.5, y = 0.5 })
  net:run(3)
end

local function unpacked(link)
  local bytes, held, bits = {}, 0, 0
  for letter in link:sub(#SITE + #"BFF1:" + 1):gmatch(".") do
    held, bits = held * 64 + LETTERS:find(letter, 1, true) - 1, bits + 6
    if bits >= 8 then
      bits = bits - 8
      bytes[#bytes + 1] = string.char(math.floor(held / 2 ^ bits))
      held = held % 2 ^ bits
    end
  end
  return (assert(_G.LibStub("LibDeflate"):DecompressDeflate(table.concat(bytes))))
end

local function storyOf(client)
  return json.decode(unpacked(client.core:story().text))
end

local function packed(ns, content)
  return "BFF1:" .. ns.Payload.forAddress(json.encode(content))
end

local function contentOf(client)
  local content = storyOf(client)
  for _, saved in ipairs(content.crews) do saved.friends = nil end
  return content
end

local function backupOf(ns, client)
  return packed(ns, contentOf(client))
end

local function wipe(net, client)
  client:logout()
  client.db = {}
  net:run(60)
  client.events = {}
  client:login()
  net:run(3)
end

local function import(net, client, text)
  local backup = assert(client.core:readBackup(text))
  local result, reason = client.core:importBackup(backup)
  client:relink()
  net:run(SETTLED + 70)
  client:noteMemberId()
  return result, reason
end

local KEPT = { "code", "label", "ruleset", "diary", "goals", "quilt", "removed", "spareItems", "questMarks", "givenNames" }
local KEPT_OF_YOU = {
  "id", "displayName", "main", "look", "joinedAt", "legacyPoints", "catches", "rares", "clears", "spares", "claims",
  "reactions", "playTimes",
}

local function keptOf(content)
  local crews = {}
  for i, saved in ipairs(content.crews) do
    local kept = { me = {} }
    for _, field in ipairs(KEPT) do kept[field] = saved[field] end
    for _, field in ipairs(KEPT_OF_YOU) do kept.me[field] = saved.me[field] end
    crews[i] = kept
  end
  return crews
end

local function raresOf(client, id)
  local story, ids = storyOf(client), {}
  local people = { story.crews[1].me, unpack(story.crews[1].friends or {}) }
  for _, person in ipairs(people) do
    if person.id == id then
      for npcId in pairs(person.rares or {}) do ids[#ids + 1] = tonumber(npcId) end
    end
  end
  table.sort(ids)
  return ids
end

local function comingsAndGoings(client)
  local count = 0
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.kind == "joined" or entry.kind == "left" then count = count + 1 end
    end
  end
  return count
end

local function playedCrew()
  local net, clients, ns = crew("Ann", "Bob", "Cat")
  local ann, bob, cat = unpack(clients)
  visit(net, ann, ELWYNN)
  visit(net, ann, WESTFALL)
  visit(net, bob, ELWYNN)
  ann.core:caught({ items = { { itemId = 6289 } }, zone = "Elwynn Forest", mapId = ELWYNN })
  slay(net, ann, 1132)
  slay(net, bob, 1260)
  ann.core:setLook({ hat = "wizard", pet = "owl" })
  ann.core:renameCrew("Sunday")
  clear(net, clients)
  cat.core:leaveCrew()
  net:run(SETTLED)
  return net, clients, ns
end

local function offer(client, itemId, itemGuid)
  client:putItem(itemGuid, "bags")
  local link = ("|cff1eff00|Hitem:%d::::::::60:::::::|h[Item]|h|r"):format(itemId)
  return assert(client.core:postSpare(link, 20, { guid = itemGuid }))
end

describe("Import a backup", function()
  it("brings everything back after a wiped disk, with no friend online", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local before = contentOf(ann)
    clients[2]:logout()
    wipe(net, ann)
    assert.is_nil(ann.core:crew())
    assert.same({ inCrew = true }, import(net, ann, packed(ns, before)))
    assert.equal(before.crews[1].code, ann.core:crew().code)
    assert.same(keptOf(before), keptOf(contentOf(ann)))
    assert.is_nil(bob.core)
  end)

  it("lets friends' newer history win, and is no news to them", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local text, id = backupOf(ns, ann), ann.memberId
    slay(net, ann, 471)
    local lines = comingsAndGoings(bob)
    wipe(net, ann)
    import(net, ann, text)
    assert.equal(id, ann.memberId)
    assert.same({ 471, 1132 }, raresOf(ann, id))
    assert.same({ 471, 1132 }, raresOf(bob, id))
    assert.equal(lines, comingsAndGoings(bob))
    assert.equal(2, #ann.core:rows())
    assert.equal(2, #bob.core:rows())
  end)

  it("makes you one Member at once when you joined as someone new first", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local text, id, code = backupOf(ns, ann), ann.memberId, ann.core:crew().code
    local lines = comingsAndGoings(bob)
    bob:logout()
    wipe(net, ann)
    ann:join(code)
    net:run(SETTLED)
    ann:noteMemberId()
    slay(net, ann, 471)
    assert.is_not.equal(id, ann.memberId)
    ann.core:importBackup(assert(ann.core:readBackup(text)))
    ann:noteMemberId()
    assert.equal(id, ann.memberId)
    assert.same({ 471, 1132 }, raresOf(ann, id))
    ann:relink()
    bob:login()
    net:run(SETTLED + 70)
    assert.same({ 471, 1132 }, raresOf(bob, id))
    assert.equal(lines, comingsAndGoings(bob))
    assert.equal(2, #ann.core:rows())
    assert.equal(2, #bob.core:rows())
  end)

  it("stays the new Member when you had left the Crew as the old one", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local text, id, code = backupOf(ns, ann), ann.memberId, ann.core:crew().code
    ann.core:leaveCrew()
    net:run(SETTLED)
    wipe(net, ann)
    ann:join(code)
    net:run(SETTLED + 70)
    ann:noteMemberId()
    local newId = ann.memberId
    assert.is_not.equal(id, newId)
    import(net, ann, text)
    assert.equal(newId, ann.memberId)
    assert.equal(code, ann.core:crew().code)
    assert.same({ 1132 }, raresOf(ann, newId))
    assert.equal(2, #bob.core:rows())
  end)

  it("changes nothing the second time, or over newer data", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local text = backupOf(ns, ann)
    slay(net, ann, 471)
    local before = contentOf(ann)
    for _ = 1, 2 do import(net, ann, text) end
    assert.same(keptOf(before), keptOf(contentOf(ann)))
    assert.equal(2, #ann.core:rows())
  end)

  it("keeps a Crew left since the backup among those left", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local text = backupOf(ns, ann)
    ann.core:leaveCrew()
    net:run(SETTLED)
    assert.same({ inCrew = false }, import(net, ann, text))
    assert.is_nil(ann.core:crew())
    assert.equal(1, #ann.core:crews().left)
  end)

  it("follows a friend who knows you left after the backup", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local text = backupOf(ns, ann)
    ann.core:leaveCrew()
    net:run(SETTLED)
    wipe(net, ann)
    import(net, ann, text)
    assert.is_nil(ann.core:crew())
    assert.equal(1, #ann.core:crews().left)
    assert.equal(1, #bob.core:rows())
  end)

  it("puts a left Crew among those left, and one on another Ruleset there", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local content = contentOf(ann)
    local function another(at, changes)
      local saved = ns.Ledger.copied(json.decode(json.encode(content.crews[1])))
      saved.code, saved.label = ns.CrewCode.generate(function() return at end), nil
      for field, value in pairs(changes) do saved[field] = value end
      return saved
    end
    content.crews[2] = another(0.4, { left = true })
    content.crews[3] = another(0.7, {
      ruleset = { name = "PvP", realm = PVP.realmName, id = PVP.recordId, faction = PVP.faction, servers = { PVP.serverId } },
    })
    local text = packed(ns, content)
    wipe(net, ann)
    import(net, ann, text)
    assert.equal(content.crews[1].code, ann.core:crew().code)
    assert.equal(1, #ann.core:crews().list)
    assert.equal(1, #ann.core:crews().left)
    ann:logout()
    ann.ruleset = PVP
    ann:login()
    assert.equal(content.crews[3].code, ann.core:crew().code)
  end)

  it("changes nothing when one of the Crews is damaged", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local content = contentOf(ann)
    content.settings = { toasts = false }
    content.crews[2] = { code = "nonsense", me = { id = "x", characters = 7 } }
    slay(net, ann, 471)
    local before = contentOf(ann)
    local backup = assert(ann.core:readBackup(packed(ns, content)))
    assert.same({ nil, "damaged" }, { ann.core:importBackup(backup) })
    assert.same(before, contentOf(ann))
    assert.is_true(ann.core:setting("toasts"))
  end)

  it("changes nothing when one of the Crews is empty", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local text = json.encode(contentOf(ann))
    local first = text:find('"crews":[', 1, true) + #'"crews":['
    local withNull = text:sub(1, first - 1) .. "null," .. text:sub(first)
    assert.is_nil(ann.core:readBackup("BFF1:" .. ns.Payload.forAddress(withNull)))
    local crewJson = json.encode(contentOf(ann).crews[1])
    local atEnd = ('{"at":5,"crews":[%s,null]}'):format(crewJson)
    wipe(net, ann)
    local backup = assert(ann.core:readBackup("BFF1:" .. ns.Payload.forAddress(atEnd)))
    assert.same({ nil, "damaged" }, { ann.core:importBackup(backup) })
    assert.is_nil(ann.core:crew())
  end)

  it("says what is wrong with a text it can't use", function()
    local _, clients, ns = playedCrew()
    local core, text = clients[1].core, backupOf(ns, clients[1])
    local function reasonFor(pasted) return select(2, core:readBackup(pasted)) end
    assert.equal("notABackup", reasonFor("7K2M-9QXA"))
    assert.equal("notABackup", reasonFor(""))
    assert.equal("tooNew", reasonFor("BFF2:abcd"))
    assert.equal("damaged", reasonFor("BFF1:"))
    assert.equal("damaged", reasonFor("BFF1:" .. ns.Payload.forAddress("{}")))
    assert.equal("damaged", reasonFor("BFF1:" .. ns.Payload.forAddress('{"at":5,"crews":[')))
    for _, at in ipairs({ 20, 200, #text - 9 }) do assert.equal("damaged", reasonFor(text:sub(1, at))) end
  end)

  it("reads both kinds of base64, broken lines and the link itself", function()
    local _, clients, ns = playedCrew()
    local core, text = clients[1].core, backupOf(ns, clients[1])
    assert.truthy(core:readBackup(text:gsub("%-", "+"):gsub("_", "/") .. "=="))
    assert.truthy(core:readBackup(" " .. text:sub(1, 90) .. "\r\n" .. text:sub(91) .. "\n"))
    assert.truthy(core:readBackup(core:story().text))
  end)

  it("keeps what you've set yourself, and brings back the rest", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local content = contentOf(ann)
    content.settings = {
      toasts = false, mapPinSize = "small", camp = "no", pocketCampOpacity = 20, panelPlace = { width = 9 }, unheardOf = true,
    }
    local text = packed(ns, content)
    wipe(net, ann)
    ann.core:setSetting("mapPinSize", "large")
    import(net, ann, text)
    assert.is_false(ann.core:setting("toasts"))
    assert.equal("large", ann.core:setting("mapPinSize"))
    assert.is_true(ann.core:setting("camp"))
    assert.equal(20, ann.core:setting("pocketCampOpacity"))
    assert.is_nil(ann.core:setting("panelPlace"))
  end)

  it("asks first when the Character you're on isn't in it", function()
    local _, clients, ns = playedCrew()
    local text = backupOf(ns, clients[1])
    assert.is_nil(clients[1].core:readBackup(text).question)
    assert.equal("Bob isn't in this backup. Don't import it if this is another WoW account.",
      clients[2].core:readBackup(text).question)
  end)

  it("says what is in it", function()
    local _, clients, ns = playedCrew()
    local content = contentOf(clients[1])
    assert.same({ "Sunday, a Crew on Normal, with 1 day in its Diary" }, clients[1].core:readBackup(packed(ns, content)).lines)
    content.crews[1].label = nil
    content.settings = { toasts = false }
    content.crews[2] = json.decode(json.encode(content.crews[1]))
    content.crews[2].left, content.crews[2].label = true, "Old guild"
    local backup = clients[1].core:readBackup(packed(ns, content))
    assert.equal("Your backup from 13 December 2026 has:", backup.title)
    assert.same({
      "A Crew on Normal, with 1 day in its Diary", "Old guild, a Crew on Normal you left", "The settings you had changed",
    }, backup.lines)
  end)

  it("waits until you're out of combat", function()
    local _, clients, ns = playedCrew()
    local ann = clients[1]
    local backup = ann.core:readBackup(backupOf(ns, ann))
    ann.locked = true
    assert.same({ nil, "importLockdown" }, { ann.core:importBackup(backup) })
  end)

  local function sparesNow(client)
    local saved, items, winners = contentOf(client).crews[1], {}, {}
    for _, spare in ipairs(saved.me.spares) do
      items[spare.s] = saved.spareItems[client.character.guid][tostring(spare.i)]
      winners[spare.s] = saved.spareWinners[tostring(spare.i)]
    end
    return { items = items, winners = winners }
  end

  local function claimed(net, client, by, itemId, itemGuid)
    local id = offer(client, itemId, itemGuid)
    net:run(SETTLED)
    client:noteMemberId()
    assert(by.core:claimSpare(client.memberId, id))
    net:run(SETTLED)
  end

  local function claimedTwice()
    local net, clients, ns = playedCrew()
    local ann, bob, cat = unpack(clients)
    local code = ann.core:crew().code
    local older = backupOf(ns, ann)
    claimed(net, ann, bob, 19019, "Item-old")
    local text, oldId = backupOf(ns, ann), ann.memberId
    bob:logout()
    cat:logout()
    wipe(net, ann)
    ann:join(code)
    local dan = net:add("Dan", { character = playing("Dan"), ruleset = NORMAL }):login()
    dan:join(code)
    net:run(SETTLED)
    claimed(net, ann, dan, 18832, "Item-new")
    assert.is_not.equal(oldId, ann.memberId)
    dan:noteMemberId()
    return net, ann, text, {
      items = { ["19019"] = "Item-old", ["18832"] = "Item-new" },
      winners = { ["19019"] = bob.memberId, ["18832"] = dan.memberId },
    }, bob, older
  end

  it("keeps the bag item and the winner with their Spare when both sides used the same number", function()
    local net, ann, text, both, bob = claimedTwice()
    local backup = assert(ann.core:readBackup(text))
    assert(ann.core:importBackup(backup))
    assert.same(both, sparesNow(ann))
    ann:relink()
    bob:login()
    net:run(SETTLED + 70)
    assert.same(both, sparesNow(ann))
    import(net, ann, text)
    assert.same(both, sparesNow(ann))
  end)

  it("keeps them too in a Crew you aren't in at the moment", function()
    local net, ann, text, both, bob, older = claimedTwice()
    local first = ann.core:crews().list[1].id
    assert(ann.core:startCrew("Ann"))
    ann:relink()
    net:run(SETTLED)
    import(net, ann, text)
    import(net, ann, older)
    assert(ann.core:switchCrew(first))
    ann:relink()
    net:run(SETTLED + 70)
    assert.same(both.items, sparesNow(ann).items)
    bob:login()
    net:run(SETTLED + 70)
    assert.same(both, sparesNow(ann))
  end)

  it("stays in a Crew you left and rejoined on your other computer", function()
    local net, clients, ns = crew("Ann", "Bob", "Cat")
    local ann, bob, cat = unpack(clients)
    local text = backupOf(ns, ann)
    local desktop = ns.Ledger.copied(ann.db)
    bob:logout()
    ann.core:leaveCrew()
    net:run(SETTLED)
    cat:logout()
    bob:login()
    net:run(SETTLED)
    ann.core:rejoinCrew(ann.core:crews().left[1].id)
    ann:relink()
    net:run(SETTLED)
    bob:logout()
    ann:logout()
    ann.db = desktop
    net:run(60)
    cat:login()
    ann:login()
    net:run(5)
    assert.is_true(ann.core.session.ledger:mayHaveLeft())
    ann.core:importBackup(assert(ann.core:readBackup(text)))
    assert.is_truthy(ann.core:crew())
    ann:relink()
    bob:login()
    net:run(SETTLED + 70)
    assert.is_truthy(ann.core:crew())
    assert.equal(3, #bob.core:rows())
  end)

  it("finds the Crew it made before when the backup doesn't know its Ruleset", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local content = contentOf(ann)
    content.crews[1].ruleset = nil
    local text = packed(ns, content)
    wipe(net, ann)
    import(net, ann, text)
    slay(net, ann, 471)
    import(net, ann, text)
    assert.equal(1, #contentOf(ann).crews)
    assert.is_nil(ann.core:elsewhere().ask)
    assert.same({ 471, 1132 }, raresOf(ann, ann.memberId))
  end)

  it("keeps two Crews with one code apart when neither has a Ruleset", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local content = contentOf(ann)
    content.crews[1].ruleset = nil
    local other = json.decode(json.encode(content.crews[1]))
    other.me.id, other.me.main = "someoneelse", "Player-9-Ann"
    other.me.characters = { { guid = "Player-9-Ann", name = "Ann", level = 12 } }
    content.crews[2] = other
    wipe(net, ann)
    import(net, ann, packed(ns, content))
    assert.equal(2, #contentOf(ann).crews)
  end)

  it("finds a Crew here that isn't placed on a Ruleset yet", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local text = backupOf(ns, ann)
    slay(net, ann, 471)
    ann:logout()
    for _, slot in pairs(ann.db.crews) do slot.ruleset = nil end
    ann.db.rulesets = {}
    ann.ruleset = PVP
    ann:login()
    import(net, ann, text)
    ann:logout()
    ann.ruleset = NORMAL
    ann:login()
    net:run(SETTLED + 70)
    assert.equal(1, #contentOf(ann).crews)
    assert.same({ 471, 1132 }, raresOf(ann, ann.memberId))
  end)

  it("keeps a Member who was Removed in the backup but is here now", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local content = contentOf(ann)
    content.crews[1].removed = { [bob.memberId] = { displayName = "Bob" }, gone = { displayName = "Dan" } }
    import(net, ann, packed(ns, content))
    assert.equal(2, #ann.core:rows())
    assert.same({ { memberId = "gone", displayName = "Dan" } }, ann.core:removed())
  end)

  it("keeps the days of someone you Removed away", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local text = backupOf(ns, ann)
    assert.truthy(unpacked(ann.core:story().text):find("Player-1-Bob", 1, true))
    assert(ann.core:removeMember(bob.memberId))
    bob:logout()
    import(net, ann, text)
    local diary = json.encode(contentOf(ann).crews[1].diary)
    assert.is_nil(diary:find("Player-1-Bob", 1, true))
    assert.truthy(diary:find("Player-1-Ann", 1, true))
    assert.equal(1, #ann.core:rows())
  end)

  it("gives several Crews back, and lets you pick when BFF can't know", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    local content = contentOf(ann)
    content.crews[2] = json.decode(json.encode(content.crews[1]))
    content.crews[2].code = ns.CrewCode.generate(function() return 0.4 end)
    for _, saved in ipairs(content.crews) do saved.characters = nil end
    local text = packed(ns, content)
    wipe(net, ann)
    assert.same({ inCrew = false }, import(net, ann, text))
    assert.equal(2, #ann.core:crews().list)
    assert.truthy(ann.core:crews().picker)
  end)

  it("offers itself in full only when BFF has no Crew saved at all", function()
    local net, clients = playedCrew()
    local ann = clients[1]
    assert.equal("link", ann.core:importOffer())
    wipe(net, ann)
    assert.equal("section", ann.core:importOffer())
  end)

  it("is never an error, whatever a field holds", function()
    local net, clients, ns = playedCrew()
    local ann = clients[1]
    offer(ann, 19019, "Item-a")
    net:run(5)
    ann:slot().quilt.patches[2900] = {
      keys = { "fish", "zones", "quests", "boss", "epicFish", "letter", "rare", "skill", "camped" },
      done = { fish = 5, epicFish = 6 }, cloth = { fish = { { class = "MAGE", shade = 1, by = "catcat" }, { class = "MAGE", shade = 2 } } },
      finished = { time = 7, seen = 8, quiet = true }, epic = { key = "epicFish", time = 6, seen = 8 }, prize = "gold",
    }
    local content = contentOf(ann)
    local places = {}
    local function walk(value)
      for key, item in pairs(value) do
        places[#places + 1] = { value, key }
        if type(item) == "table" then walk(item) end
      end
    end
    walk(content)
    ann:logout()
    local text, tried = packed(ns, content), 0
    for i, place in ipairs(places) do
      local at, key = place[1], place[2]
      local was = at[key]
      at[key] = ({ "x", -1.5, true, { x = { "y" } }, { 7 } })[i % 5 + 1]
      ann.db, ann.events = {}, {}
      ann:login()
      local backup = ann.core:readBackup(packed(ns, content))
      if backup and ann.core:importBackup(backup) then
        ann.core:up()
        for _ = 1, 3 do ann.core:tick() end
        for _, read in ipairs({ "rows", "feed", "trophies", "spares", "catches", "crews", "camp", "professions", "goals", "removed", "story", "crewCard" }) do
          ann.core[read](ann.core, read == "camp" and 6 or nil)
        end
        tried = tried + 1
      end
      ann:logout()
      at[key] = was
    end
    assert.equal(text, packed(ns, content))
    assert.is_true(tried > #places / 2)
  end)
end)

describe("The quilt in a backup", function()
  local KEYS = { "fish", "zones", "quests", "boss", "fire", "letter", "rare", "skill", "camped" }
  local MIDDLE = 5
  local OLD = 2900

  local function threads(...)
    local cloth = {}
    for i, by in ipairs({ ... }) do cloth[i] = { class = "MAGE", shade = 1, by = by or nil } end
    return cloth
  end

  local function patchOf(done, cloth, extra)
    local patch = { keys = { unpack(KEYS) }, done = done or {}, cloth = cloth or {} }
    for field, value in pairs(extra or {}) do patch[field] = value end
    return patch
  end

  local function allDone(from, to)
    local done = {}
    for i = from, to do
      if i ~= MIDDLE then done[KEYS[i]] = 1000 + i end
    end
    return done
  end

  local function quiltOf(client)
    local quilt = contentOf(client).crews[1].quilt
    return quilt and quilt.patches or {}
  end

  local function importOver(here, from)
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    ann:slot().quilt.patches[OLD] = here
    local content = contentOf(ann)
    content.crews[1].quilt = { patches = { [tostring(OLD)] = from } }
    local text = packed(ns, content)
    import(net, ann, text)
    local once = quiltOf(ann)
    import(net, ann, text)
    assert.same(once, quiltOf(ann))
    return once[tostring(OLD)], ann, ns
  end

  local function doersIn(cloth)
    local ids = {}
    for i, thread in ipairs(cloth or {}) do ids[i] = thread.by or "nobody" end
    return ids
  end

  local function trophiesOn(client, track)
    for _, group in ipairs(client.core:trophies().cabinet) do
      if group.track == track then return group.trophies end
    end
    return {}
  end

  local function crewNewsOf(client)
    local texts = {}
    for _, day in ipairs(client.core:feed().days) do
      for _, entry in ipairs(day.entries) do
        if entry.kind == "card" or entry.kind == "epic" or entry.kind == "goal" then texts[#texts + 1] = entry.text end
      end
    end
    return texts
  end

  local function toldIn(client)
    local count = 0
    for _, event in ipairs(client.events) do
      local isCrewNews = event[1] == "feedEntry" and (event[2].kind == "card" or event[2].kind == "epic")
      if isCrewNews then count = count + 1 end
    end
    return count
  end

  it("comes back whole after a wiped disk, with its trophies and its Feed entries, and is no news", function()
    local net, clients, ns = playedCrew()
    local ann, bob = clients[1], clients[2]
    local slot = ann:slot()
    slot.quilt.patches[OLD] = patchOf(allDone(1, 9), { fish = threads(ann.memberId, bob.memberId, false) }, {
      finished = { time = 1009, seen = 1010 }, prize = "fair",
    })
    slot.quilt.patches[OLD + 1] = patchOf({ epicFish = 2000 }, { epicFish = threads(bob.memberId) }, {
      epic = { key = "epicFish", time = 2000, seen = 2001, quiet = true }, prize = "gold",
    })
    slot.quilt.patches[OLD + 2] = patchOf()
    slot.feed[#slot.feed + 1] = { kind = "card", time = net:now(), week = OLD, text = "All of them!" }
    slot.feed[#slot.feed + 1] = { kind = "epic", time = net:now(), week = OLD + 1, mission = "epicFish", text = "Epic!" }
    local before, news = contentOf(ann), crewNewsOf(ann)
    assert.truthy(before.crews[1].quilt.patches[tostring(OLD + 2)])
    bob:logout()
    wipe(net, ann)
    import(net, ann, packed(ns, before))
    assert.same(before.crews[1].quilt, contentOf(ann).crews[1].quilt)
    assert.same({ 1, 1 }, { #trophiesOn(ann, "cards"), #trophiesOn(ann, "epics") })
    assert.same(news, crewNewsOf(ann))
    local kept = contentOf(ann).crews[1].feed
    assert.same({ OLD + 1, "epicFish", true }, { kept[#kept].week, kept[#kept].mission, kept[#kept].seen })
    assert.equal(0, toldIn(ann))
    assert.equal(0, ann.core:unseen())
  end)

  it("takes the earliest time for each square, and everyone who did it, earliest first", function()
    local patch = importOver(
      patchOf({ fish = 50, zones = 10 }, { fish = threads("catcat"), zones = threads("catcat", "dandan") }),
      patchOf({ fish = 20, zones = 30, boss = 40 }, {
        fish = threads("eveeve", "catcat"), zones = threads("eveeve", "catcat"), boss = threads("eveeve"),
      }))
    assert.same({ fish = 20, zones = 10, boss = 40 }, patch.done)
    assert.same({ "eveeve", "catcat" }, doersIn(patch.cloth.fish))
    assert.same({ "catcat", "dandan", "eveeve" }, doersIn(patch.cloth.zones))
    assert.same({ "eveeve" }, doersIn(patch.cloth.boss))
  end)

  it("keeps no more threads without a name than the longer cloth needs", function()
    local patch = importOver(
      patchOf(allDone(1, 3), { fish = threads("catcat", false, false), zones = threads(false), quests = threads(false) }),
      patchOf(allDone(1, 3), { fish = threads(false, "dandan"), zones = threads("catcat", "dandan"), quests = threads(false) }))
    assert.same({ "catcat", "nobody", "dandan" }, doersIn(patch.cloth.fish))
    assert.same({ "catcat", "dandan" }, doersIn(patch.cloth.zones))
    assert.same({ "nobody" }, doersIn(patch.cloth.quests))
  end)

  it("keeps a finished week and an epic from either side, at the earliest time", function()
    local late, early = { time = 90, seen = 95 }, { time = 60, seen = 70, quiet = true }
    local epicLate, epicEarly = { key = "epicFish", time = 80, seen = 81 }, { key = "raidOnyxia", time = 40, seen = 41 }
    local both = importOver(patchOf(nil, nil, { finished = late, epic = epicEarly }), patchOf(nil, nil, { finished = early, epic = epicLate }))
    assert.same({ early, epicEarly }, { both.finished, both.epic })
    local theirs = importOver(patchOf(), patchOf(nil, nil, { finished = late, epic = epicLate }))
    assert.same({ late, epicLate }, { theirs.finished, theirs.epic })
    local yours = importOver(patchOf(nil, nil, { finished = late, epic = epicLate }), patchOf())
    assert.same({ late, epicLate }, { yours.finished, yours.epic })
  end)

  it("finishes a week that two halves make whole, without news", function()
    local patch, ann, ns = importOver(patchOf(allDone(1, 6)), patchOf(allDone(4, 9)))
    assert.same({ time = 1009, seen = 1009, quiet = true }, patch.finished)
    assert.equal(ns.CrewCard.prize(ann.core:crew().code, OLD), patch.prize)
    assert.same({}, crewNewsOf(ann))
    assert.is_true(trophiesOn(ann, "cards")[1].quiet)
    assert.is_nil(importOver(patchOf(allDone(1, 6)), patchOf(allDone(4, 8))).finished)
  end)

  it("keeps the prize here, unless the backup's is gold", function()
    local function prizeOf(here, from) return importOver(patchOf(nil, nil, { prize = here }), patchOf(nil, nil, { prize = from })).prize end
    assert.equal("fair", prizeOf("fair", "bard"))
    assert.equal("gold", prizeOf("fair", "gold"))
    assert.equal("gold", prizeOf("gold", "bard"))
    assert.equal("bard", prizeOf(nil, "bard"))
  end)

  it("keeps the missions of the finished patch, otherwise those here, and the epic as the one middle square", function()
    local function withMiddle(key, extra)
      local patch = patchOf({ [key] = 30 }, { [key] = threads(key == "epicFish" and "catcat" or "dandan") }, extra)
      patch.keys[MIDDLE] = key
      return patch
    end
    local open = importOver(withMiddle("epicFish"), withMiddle("raidOnyxia"))
    assert.equal("epicFish", open.keys[MIDDLE])
    assert.same({ epicFish = 30 }, open.done)
    assert.same({ "catcat", "dandan" }, doersIn(open.cloth.epicFish))
    local finished = importOver(withMiddle("epicFish"), withMiddle("raidOnyxia", { finished = { time = 5, seen = 6 } }))
    assert.equal("raidOnyxia", finished.keys[MIDDLE])
    assert.same({ raidOnyxia = 30 }, finished.done)
  end)

  it("takes the name of someone you Removed off their threads", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    local bobsId = bob.memberId
    local content = contentOf(ann)
    content.crews[1].quilt = { patches = {
      [tostring(OLD)] = patchOf(allDone(1, 1), { fish = threads(bobsId, ann.memberId) }),
      [tostring(OLD + 1)] = patchOf(allDone(1, 1), { fish = threads(bobsId) }),
    } }
    ann:slot().quilt.patches[OLD] = patchOf(allDone(1, 1), { fish = threads(bobsId, ann.memberId) })
    assert(ann.core:removeMember(bobsId))
    bob:logout()
    import(net, ann, packed(ns, content))
    local patches = ann:slot().quilt.patches
    assert.same({ "nobody", ann.memberId }, doersIn(patches[OLD].cloth.fish))
    assert.same({ "nobody" }, doersIn(patches[OLD + 1].cloth.fish))
  end)

  it("has you once in a square when you had joined as someone new", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    local id, code = ann.memberId, ann.core:crew().code
    ann:slot().quilt.patches[OLD] = patchOf(allDone(1, 2), { fish = threads(id), zones = threads(id) })
    local text = backupOf(ns, ann)
    bob:logout()
    wipe(net, ann)
    ann:join(code)
    net:run(SETTLED)
    ann:noteMemberId()
    assert.is_not.equal(id, ann.memberId)
    ann:slot().quilt.patches[OLD] = patchOf(allDone(1, 1), { fish = threads(ann.memberId, "catcat") })
    for _ = 1, 2 do
      import(net, ann, text)
      assert.equal(id, ann.memberId)
      local cloth = ann:slot().quilt.patches[OLD].cloth
      assert.same({ { id, "catcat" }, { id } }, { doersIn(cloth.fish), doersIn(cloth.zones) })
    end
  end)

  it("follows you to your new Member when you had left as the old one", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    local id, code = ann.memberId, ann.core:crew().code
    ann:slot().quilt.patches[OLD] = patchOf(allDone(1, 1), { fish = threads(id) })
    local text = backupOf(ns, ann)
    ann.core:leaveCrew()
    net:run(SETTLED)
    wipe(net, ann)
    ann:join(code)
    net:run(SETTLED + 70)
    ann:noteMemberId()
    import(net, ann, text)
    assert.is_not.equal(id, ann.memberId)
    assert.same({ ann.memberId }, doersIn(ann:slot().quilt.patches[OLD].cloth.fish))
  end)

  it("skips a damaged patch and keeps the rest", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    local content = contentOf(ann)
    local good = patchOf(allDone(1, 1), { fish = threads("catcat") }, { prize = "a pony", start = "ignored", card = {} })
    content.crews[1].quilt = { patches = {
      [tostring(OLD)] = good, last = good, ["2.5"] = good, ["123456"] = good,
      ["2901"] = patchOf({ fish = "early" }), ["2902"] = patchOf({ fish = -5 }), ["2903"] = { keys = { "fish" } },
      ["2904"] = patchOf(nil, { fish = { { class = "MAGE" } } }), ["2905"] = "torn", ["2906"] = patchOf(nil, nil, { epic = { time = 1, seen = 1 } }),
      ["2907"] = patchOf(nil, nil, { finished = { time = 1e12, seen = 1 } }), ["2908"] = patchOf(nil, nil, { done = false }),
    } }
    local text = packed(ns, content)
    ann:slot().quilt.patches = {}
    import(net, ann, text)
    local patches, weeks = quiltOf(ann), {}
    for week in pairs(patches) do weeks[#weeks + 1] = tonumber(week) < 2950 and tonumber(week) or nil end
    assert.same({ OLD }, weeks)
    local kept = patches[tostring(OLD)]
    assert.same({ { fish = 1001 }, { "catcat" } }, { kept.done, doersIn(kept.cloth.fish) })
    assert.is_nil(kept.prize)
  end)

  it("leaves the quilt here alone when the backup is from before there was one", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    local content = contentOf(ann)
    content.crews[1].quilt = nil
    ann:slot().quilt.patches[OLD] = patchOf(allDone(1, 3), { fish = threads("catcat") })
    local before = quiltOf(ann)
    import(net, ann, packed(ns, content))
    assert.same(before, quiltOf(ann))
    wipe(net, ann)
    assert.same({ inCrew = true }, import(net, ann, packed(ns, content)))
  end)

  it("isn't news when last week's patch is only full with what friends have", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    local text, week = backupOf(ns, ann), ann.core:crewCard().week
    local keys = ns.CrewCard.draw(ann.core:crew().code, week)
    bob.core.session.ledger:changeOwn(function(record)
      for i, key in ipairs(keys) do
        if i ~= MIDDLE then ns.CrewCard.markDone(record, week, key, net:now()) end
      end
      return true
    end)
    ann:logout()
    bob.core.session:sendOwnNow()
    local code = bob.core:crew().code
    net:step(ns.CardWeek.new():startOf(week + 1) + 60)
    ann.db = {}
    ann:login()
    ann:join(code)
    net:run(SETTLED + 70)
    ann.events = {}
    ann:slot().quilt.patches[week] = nil
    import(net, ann, text)
    assert.truthy(quiltOf(ann)[tostring(week)].finished)
    assert.equal(0, toldIn(ann))
    assert.same({}, crewNewsOf(ann))
  end)

  it("keeps this week's earlier times and everyone's threads beside what friends' records say", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    local week = ann.core:crewCard().week
    local key = ns.CrewCard.draw(ann.core:crew().code, week)[1]
    bob.core.session.ledger:changeOwn(function(record) return ns.CrewCard.markDone(record, week, key, net:now()) end)
    bob.core.session:ownChanged("card", "now")
    net:run(SETTLED)
    local content = contentOf(ann)
    local patch = content.crews[1].quilt.patches[tostring(week)]
    assert.same({ bob.memberId }, doersIn(patch.cloth[key]))
    local early = patch.done[key] - 30
    patch.done[key], patch.cloth[key] = early, threads("catcat", false, bob.memberId)
    local text = packed(ns, content)
    for _ = 1, 2 do
      import(net, ann, text)
      local kept = quiltOf(ann)[tostring(week)]
      assert.equal(early, kept.done[key])
      assert.same({ "catcat", "nobody", bob.memberId }, doersIn(kept.cloth[key]))
    end
  end)

  it("keeps a thread without a name when a friend does the same square after the import", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    local week = ann.core:crewCard().week
    local key = ns.CrewCard.draw(ann.core:crew().code, week)[1]
    local content = contentOf(ann)
    local patch = content.crews[1].quilt.patches[tostring(week)]
    patch.done, patch.cloth = { [key] = NOON }, { [key] = threads(false) }
    local text = packed(ns, content)
    import(net, ann, text)
    bob.core.session.ledger:changeOwn(function(record) return ns.CrewCard.markDone(record, week, key, net:now()) end)
    bob.core.session:ownChanged("card", "now")
    net:run(SETTLED)
    assert.same({ "nobody", bob.memberId }, doersIn(quiltOf(ann)[tostring(week)].cloth[key]))
    import(net, ann, text)
    assert.same({ "nobody", bob.memberId }, doersIn(quiltOf(ann)[tostring(week)].cloth[key]))
  end)

  it("has a Member once in a square when two of their ids became one", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann, bob = clients[1], clients[2]
    ann:slot().records.oldid = { id = "oldid", version = 5, left = true, now = bob.memberId, characters = {} }
    ann:slot().quilt.patches[OLD] = patchOf(allDone(1, 1), { fish = threads("oldid", bob.memberId) })
    local text = backupOf(ns, ann)
    wipe(net, ann)
    for _ = 1, 2 do
      import(net, ann, text)
      assert.same({ bob.memberId }, doersIn(quiltOf(ann)[tostring(OLD)].cloth.fish))
    end
  end)

  it("shows a finished week with a mission this BFF doesn't know", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    local content, week = contentOf(ann), ann.core:crewCard().week
    local patch = patchOf(allDone(1, 9), nil, { finished = { time = NOON, seen = NOON } })
    patch.keys[1], patch.done.tomorrows, patch.done.fish = "tomorrows", patch.done.fish, nil
    content.crews[1].quilt = { patches = { [tostring(week)] = patch } }
    import(net, ann, packed(ns, content))
    local card = ann.core:crewCard()
    assert.is_true(card.isFinished)
    assert.same({ "tomorrows", true }, { card.squares[1].key, card.squares[1].isDone })
    assert.is_nil(card.squares[1].note)
  end)

  it("isn't a new trophy to someone who has looked at theirs, and keeps quiet and seen for the next backup", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    ann:slot().goals.seen = NOON
    local content = contentOf(ann)
    local won = { time = NOON + 5, seen = NOON + 6 }
    content.crews[1].quilt = { patches = { [tostring(OLD)] = patchOf(allDone(1, 9), nil, { finished = won }) } }
    local text = packed(ns, content)
    for _ = 1, 2 do
      import(net, ann, text)
      local trophy = trophiesOn(ann, "cards")[1]
      assert.same({ false, false }, { trophy.fresh, trophy.unseen })
      assert.same(won, quiltOf(ann)[tostring(OLD)].finished)
    end
  end)

  it("isn't a new trophy either when an older week makes yours the third", function()
    local net, clients, ns = crew("Ann", "Bob")
    local ann = clients[1]
    ann:slot().goals.seen = NOON
    for i = 1, 2 do
      ann:slot().quilt.patches[OLD + i] = patchOf(allDone(1, 9), nil, { finished = { time = NOON + i, seen = NOON + i } })
    end
    local content = contentOf(ann)
    content.crews[1].quilt.patches[tostring(OLD)] = patchOf(allDone(1, 9), nil, { finished = { time = 1009, seen = 1010 } })
    import(net, ann, packed(ns, content))
    local cards = trophiesOn(ann, "cards")
    assert.same({ 3, false, false }, { cards[2].rung, cards[2].fresh, cards[2].unseen })
  end)
end)
