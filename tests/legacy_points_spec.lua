local load = require("tests.load")

local LEGACY_TRACK = 2802

describe("Snapshot Legacy Points", function()
  local previous = {}
  local GLOBALS = { "C_MajorFactions", "issecretvalue" }
  local snapshot, asked

  local function reading(value, secret)
    asked = {}
    _G.C_MajorFactions = {
      GetCurrentRenownLevel = function(id)
        asked[#asked + 1] = id
        return value
      end,
    }
    _G.issecretvalue = function(v) return secret == true and v == value end
    local ns = {}
    assert(loadfile("Game/Snapshot.lua"))("BFF", ns)
    snapshot = ns.Snapshot
  end

  before_each(function()
    for _, name in ipairs(GLOBALS) do previous[name] = _G[name] end
  end)

  after_each(function()
    for _, name in ipairs(GLOBALS) do _G[name] = previous[name] end
  end)

  it("reads the Legacy Track's renown level", function()
    reading(23)
    assert.equal(23, snapshot.legacyPoints())
    assert.same({ LEGACY_TRACK }, asked)
  end)

  it("reads nothing from a secret value or 0, before the track is unlocked or loaded", function()
    reading(23, true)
    assert.is_nil(snapshot.legacyPoints())
    reading(0)
    assert.is_nil(snapshot.legacyPoints())
  end)

  it("reads nothing without the API", function()
    reading(23)
    _G.C_MajorFactions = nil
    assert.is_nil(snapshot.legacyPoints())
  end)
end)

local function crew(names)
  local ns = load()
  local net = ns.FakeNet.new()
  local clients = {}
  for i, name in ipairs(names) do clients[i] = net:add(name):login() end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(20)
  return net, clients, ns
end

describe("Legacy Points on the own record", function()
  it("show on your own row", function()
    local _, clients = crew({ "Ann" })
    local ann = clients[1]
    ann.core:legacyPoints(23)
    assert.equal(23, ann.core:rows()[1].legacyPoints)
  end)

  it("reach another Member's row with the next \"later\" send, not at once", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    net:run(120)
    ann.core:legacyPoints(23)
    net:run(30)
    assert.is_nil(bob:rowFor(ann).legacyPoints)
    net:run(40)
    assert.equal(23, bob:rowFor(ann).legacyPoints)
  end)

  it("are kept when a record is relayed", function()
    local net, clients = crew({ "Ann", "Bob", "Cid" })
    local ann, cid = clients[1], clients[3]
    cid:logout()
    ann.core:legacyPoints(23)
    ann:play({ level = 11 })
    net:run(5)
    ann:logout()
    net:run(2)
    cid:login()
    net:run(20)
    local row = cid:rowFor(ann)
    assert.equal("Bob", row.via)
    assert.equal(23, row.legacyPoints)
  end)

  it("follow the own record into another Crew", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann = clients[1]
    ann.core:legacyPoints(23)
    assert.is_true(ann.core:startAnother())
    net:run(5)
    assert.equal(23, ann.core:rows()[1].legacyPoints)
  end)
end)

describe("A received record's Legacy Points", function()
  local ns, core, net

  local function receive(points)
    local record = {
      id = "member01", version = net:now(), displayName = "Kari",
      characters = {
        ["Player-0-Kari"] = {
          guid = "Player-0-Kari", name = "Kari", level = 10, lastPlayed = net:now(),
        },
      },
      legacyPoints = points,
    }
    core:received(ns.Codec.encode({ type = "DATA", from = "member01", records = { record } }))
    for _, row in ipairs(core:rows()) do
      if row.memberId == "member01" then return row end
    end
    return nil
  end

  before_each(function()
    local clients
    net, clients, ns = crew({ "Ann" })
    core = clients[1].core
  end)

  it("may be missing, from an older BFF", function()
    local row = receive(nil)
    assert.is_not_nil(row)
    assert.is_nil(row.legacyPoints)
  end)

  it("reject the record when not a number or negative", function()
    assert.is_nil(receive("23"))
    assert.is_nil(receive(-1))
  end)
end)
