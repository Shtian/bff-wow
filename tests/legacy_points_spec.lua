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

  it("reads nothing from a secret value", function()
    reading(23, true)
    assert.is_nil(snapshot.legacyPoints())
  end)

  it("reads nothing from 0, before the track is unlocked or loaded", function()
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

  it("show on the Member's row whichever Character they play", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann.core:legacyPoints(23)
    ann.character = {
      guid = "Player-0-Annalt", name = "Annalt", classFilename = "MAGE",
      level = 5, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
    }
    ann:play()
    net:run(5)
    local row = bob:rowFor(ann)
    assert.equal("Annalt", row.name)
    assert.equal(23, row.legacyPoints)
  end)

  it("send a change alone only with the next \"later\" send", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    net:run(120)
    ann.core:legacyPoints(23)
    net:run(30)
    assert.is_nil(bob:rowFor(ann).legacyPoints)
    net:run(40)
    assert.equal(23, bob:rowFor(ann).legacyPoints)
  end)

  it("reach another Member's rows", function()
    local net, clients = crew({ "Ann", "Bob" })
    local ann, bob = clients[1], clients[2]
    ann.core:legacyPoints(23)
    ann:play({ level = 11 })
    net:run(5)
    local row = bob:rowFor(ann)
    assert.equal(23, row.legacyPoints)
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

  it("are taken when a count", function()
    assert.equal(23, receive(23).legacyPoints)
  end)

  it("may be missing, from an older BFF", function()
    local row = receive(nil)
    assert.is_not_nil(row)
    assert.is_nil(row.legacyPoints)
  end)

  it("reject the record when not a number", function()
    assert.is_nil(receive("23"))
  end)

  it("reject the record when negative", function()
    assert.is_nil(receive(-1))
  end)
end)

describe("Character tooltip Legacy Points", function()
  local previous = {}
  local GLOBALS = { "GameTooltip", "LOCALIZED_CLASS_NAMES_MALE" }
  local tooltip, lines

  before_each(function()
    for _, name in ipairs(GLOBALS) do previous[name] = _G[name] end
    lines = {}
    _G.GameTooltip = {
      AddLine = function(_, text) lines[#lines + 1] = text end,
      AddDoubleLine = function(_, left) lines[#lines + 1] = left end,
    }
    _G.LOCALIZED_CLASS_NAMES_MALE = {}
    local colour = { 1, 1, 1 }
    local ns = {
      Skin = {
        GOLD = colour, MUTED = colour, DIM = colour, TEXT = colour, ONLINE = colour,
        classColor = function() return 1, 1, 1 end,
      },
      Core = { goldText = function() return nil end, CAN_PLAY_LEVELS = 3 },
    }
    assert(loadfile("UI/CharacterTooltip.lua"))("BFF", ns)
    tooltip = ns.CharacterTooltip
  end)

  after_each(function()
    for _, name in ipairs(GLOBALS) do _G[name] = previous[name] end
  end)

  local function row(extra)
    local r = { fullName = "Kari", level = 10, classFilename = "MAGE", displayName = "Kari", lastSeenText = "1h" }
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
  end

  local function has(text)
    for _, line in ipairs(lines) do
      if line == text then return true end
    end
    return false
  end

  it("names the Member's total", function()
    local r = row({ legacyPoints = 23 })
    tooltip.add(r, r)
    assert.is_true(has("Kari's Legacy Points: 23"))
  end)

  it("calls your own total yours", function()
    local r = row({ legacyPoints = 23, own = true })
    tooltip.add(r, r)
    assert.is_true(has("Your Legacy Points: 23"))
  end)

  it("shows no line without a total", function()
    local r = row()
    tooltip.add(r, r)
    for _, line in ipairs(lines) do assert.is_nil(line:find("Legacy")) end
  end)
end)
