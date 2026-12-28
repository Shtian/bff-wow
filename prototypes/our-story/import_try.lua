local load = require("tests.load")
local Export = assert(loadfile("prototypes/our-story/export.lua"))()
local Import = assert(loadfile("prototypes/our-story/import.lua"))()
local SITE = os.getenv("BFF_WEB")
local SETTLED = 40
local RULESET = { realmName = "Forever Normal", recordId = 7, faction = "Alliance", serverId = "0", name = "Normal" }

local copied = load().Ledger.copied

local function throughTheSite(link)
  local from, to = os.tmpname(), os.tmpname()
  local file = assert(io.open(from, "w"))
  file:write(link)
  file:close()
  assert(os.execute(("node prototypes/our-story/site.mjs '%s' < %s > %s"):format(SITE, from, to)))
  file = assert(io.open(to))
  local text = file:read("*a")
  file:close()
  assert.truthy(text:find("^BFF1:"))
  return text
end

local function crew(friends, ruleset)
  local ns = load()
  local net = ns.FakeNet.new({ clock = 1790000000, finalBosses = { [9001] = "The Deadmines" } })
  local ann = net:add("Ann", { ruleset = ruleset or RULESET }):login()
  local code = ann:join()
  local others = {}
  for i = 1, friends or 1 do
    others[i] = net:add("Bob" .. string.char(96 + i), { ruleset = ruleset or RULESET }):login()
    others[i]:join(code)
  end
  net:run(SETTLED)
  return net, ann, others, ns
end

local function slay(net, client, npcId)
  client.core:rareKilled({ npcId = npcId, name = "Rare " .. npcId, zone = "Durotar" })
  client.core:caught({ itemId = 6289, name = "Longjaw", zone = "Durotar" })
  net:run(70)
end

local function backup(net, client)
  return throughTheSite((Export.link(Export.table(client.db, net.clock, "3.1.0", {}))))
end

local function import(net, client, text, ns, isWiped)
  client:logout()
  if isWiped then client.db = {} end
  net:run(60)
  local content = assert(Import.read(text))
  local result = Import.into(ns, client.db, content, net.clock, client.random)
  client.events = {}
  client:login()
  client.core.session:recogniseYou()
  client:relink()
  net:run(SETTLED + 70)
  client:noteMemberId()
  return result
end

local function own(client) return client.core.session.ledger:own() end
local function raresOf(record)
  local ids = {}
  for id in pairs(record.rares or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end
local function news(client)
  local count = 0
  for _, day in ipairs(client.core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if entry.kind == "joined" or entry.kind == "left" then count = count + 1 end
    end
  end
  return count
end

describe("Importing a backup", function()
  it("brings everything back with no friend online", function()
    local net, ann, others, ns = crew()
    slay(net, ann, 111)
    ann.core:setLook({ hat = "party", pet = "owl" })
    local slot = ann.core.session.slot
    slot.label = "Sunday"
    slot.diary = ns.Diary.merge(slot.diary, { zones = { ["Player-0-Ann"] = { [20700] = "1411:3" } } })
    local before = copied(slot)
    local id, code = ann.memberId, ann.core:crew().code
    local text = backup(net, ann)
    others[1]:logout()
    assert.same({ new = 1, merged = 0 }, import(net, ann, text, ns, true))
    local after = ann.core.session.slot
    assert.equal(id, ann.memberId)
    assert.equal(code, ann.core:crew().code)
    assert.equal("Sunday", after.label)
    assert.same(before.diary, after.diary)
    assert.same(before.goals and before.goals.reached, after.goals and after.goals.reached)
    local was, is = before.records[id], own(ann)
    for _, field in ipairs({ "rares", "catches", "clears", "joinedAt", "look", "main", "displayName", "spares", "claims" }) do
      assert.same(was[field], is[field], field)
    end
    assert.equal("Player-0-Ann", is.rares[111].c)
  end)

  it("is no news to friends, and keeps what they know from after it", function()
    local net, ann, others, ns = crew(2)
    slay(net, ann, 111)
    local text = backup(net, ann)
    slay(net, ann, 222)
    local id, lines = ann.memberId, news(others[1])
    import(net, ann, text, ns, true)
    assert.equal(id, ann.memberId)
    assert.same({ 111, 222 }, raresOf(own(ann)))
    assert.same({ 111, 222 }, raresOf(others[1].core.session.ledger:record(id)))
    assert.equal(lines, news(others[1]))
    assert.equal(3, #others[1].core:rows())
    assert.equal(3, #ann.core:rows())
  end)

  it("makes you one Member when you joined as someone new first", function()
    local net, ann, others, ns = crew()
    slay(net, ann, 111)
    local id, code = ann.memberId, ann.core:crew().code
    local text = backup(net, ann)
    slay(net, ann, 222)
    local lines = news(others[1])
    others[1]:logout()
    ann:logout()
    ann.db = {}
    net:run(60)
    ann:login()
    ann:join(code)
    net:run(SETTLED)
    slay(net, ann, 333)
    assert.is_not.equal(id, ann.memberId)
    assert.same({ new = 0, merged = 1 }, import(net, ann, text, ns))
    assert.equal(id, ann.memberId)
    assert.same({ 111, 333 }, raresOf(own(ann)))
    others[1]:login()
    net:run(SETTLED + 70)
    assert.same({ 111, 222, 333 }, raresOf(own(ann)))
    assert.same({ 111, 222, 333 }, raresOf(others[1].core.session.ledger:record(id)))
    assert.equal(lines, news(others[1]))
    assert.equal(2, #others[1].core:rows())
    assert.equal(2, #ann.core:rows())
  end)

  it("changes nothing the second time, or when nothing was lost", function()
    local net, ann, _, ns = crew()
    slay(net, ann, 111)
    local text = backup(net, ann)
    slay(net, ann, 222)
    local before = copied(own(ann))
    for _ = 1, 2 do assert.same({ new = 0, merged = 1 }, import(net, ann, text, ns)) end
    local after = own(ann)
    for _, field in ipairs({ "id", "rares", "catches", "joinedAt", "spares", "displayName" }) do
      assert.same(before[field], after[field], field)
    end
    assert.equal(2, #ann.core:rows())
  end)

  it("stays out of a Crew left after the backup, when a friend knows", function()
    local net, ann, others, ns = crew()
    local text = backup(net, ann)
    ann.core:leaveCrew()
    net:run(70)
    import(net, ann, text, ns, true)
    assert.is_nil(ann.core:crew())
    assert.equal(1, #ann.core:crews().left)
    assert.equal(1, #others[1].core:rows())
  end)

  it("puts a left Crew among those left, and other Rulesets where they belong", function()
    local net, ann, _, ns = crew()
    local content = assert(Import.read(backup(net, ann)))
    local other = copied(content.crews[1])
    other.code, other.left = ns.CrewCode.generate(function() return 0.4 end), true
    local pvp = copied(content.crews[1])
    pvp.code = ns.CrewCode.generate(function() return 0.7 end)
    pvp.ruleset = { name = "PvP", realm = "Forever PvP", id = 8, faction = "Alliance", servers = { "9" } }
    content.crews = { content.crews[1], other, pvp }
    local db = {}
    Import.into(ns, db, content, net.clock, ann.random)
    assert.equal(1, #db.rulesets["realm:Forever Normal:Alliance"].crews)
    assert.equal(1, #db.rulesets["realm:Forever Normal:Alliance"].left)
    assert.equal(1, #db.rulesets["realm:Forever PvP:Alliance"].crews)
  end)

  it("changes nothing at all when the second Crew is damaged", function()
    local net, ann, _, ns = crew()
    local content = assert(Import.read(backup(net, ann)))
    content.crews[2] = copied(content.crews[1])
    content.crews[2].me = { id = "x", characters = 7, rares = "no" }
    content.crews[2].code = "nonsense"
    local before = copied(ann.db)
    assert.same({ nil, "damaged" }, { Import.into(ns, ann.db, content, net.clock, ann.random) })
    assert.same(before, ann.db)
  end)

  it("keeps bag items with their Spares when both sides used the same number", function()
    local net, ann, _, ns = crew()
    local content = assert(Import.read(backup(net, ann)))
    local saved, slot, guid = content.crews[1], ann.core.session.slot, "Player-0-Ann"
    saved.me.spares = { ns.SpareRules.item(1, "19019", 20, net.clock - 50) }
    saved.spareItems = { [guid] = { ["1"] = "Item-old" } }
    slot.records[slot.memberId].spares = { ns.SpareRules.item(1, "18832", 20, net.clock - 20) }
    slot.spareItems = { [guid] = { [1] = "Item-new" } }
    assert(Import.into(ns, ann.db, content, net.clock, ann.random))
    local after = ann.db.crews[next(ann.db.crews)]
    assert.same({ "Item-old", "Item-new" }, after.spareItems[guid])
    assert.equal(net.clock - 50, after.records[after.memberId].spares[1].t)
    assert.equal(3, after.nextSpare)
  end)

  it("keeps a Member who was Removed in the backup but is back now", function()
    local net, ann, others, ns = crew()
    local content = assert(Import.read(backup(net, ann)))
    content.crews[1].removed = { [others[1].memberId] = { displayName = "Bob" }, gone = { displayName = "Cid" } }
    assert(Import.into(ns, ann.db, content, net.clock, ann.random))
    local after = ann.db.crews[next(ann.db.crews)]
    assert.is_nil(after.removed[others[1].memberId])
    assert.same({ displayName = "Cid" }, after.removed.gone)
  end)

  it("says what is wrong with a text it can't use", function()
    local net, ann = crew()
    local text = backup(net, ann)
    assert.same({ nil, "notABackup" }, { Import.read("7K2M-9QXA") })
    assert.same({ nil, "tooNew" }, { Import.read("BFF2:abcd") })
    for _, at in ipairs({ 20, 200, #text - 9 }) do assert.is_nil((Import.read(text:sub(1, at)))) end
    assert.truthy(Import.read(Export.SITE .. text:sub(6)))
  end)
end)
