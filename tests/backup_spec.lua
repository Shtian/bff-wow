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

local KEPT = { "code", "label", "ruleset", "diary", "goals", "removed", "spareItems", "questMarks", "givenNames" }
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
        for _, read in ipairs({ "rows", "feed", "trophies", "spares", "catches", "crews", "camp", "professions", "goals", "removed", "story" }) do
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
