local GLOBALS = {
  "C_Item", "C_UnitAuras", "GetItemInfo", "GetShapeshiftFormID", "InCombatLockdown",
  "IsFlying", "IsResting", "UnitClass", "UnitIsAFK", "UnitOnTaxi", "issecretvalue",
}

local previous = {}
local snapshot
local reads

local function playAs(class, formID, hasGhostWolf)
  _G.UnitClass = function() return class, class end
  _G.GetShapeshiftFormID = function()
    reads.form = reads.form + 1
    return formID
  end
  _G.C_UnitAuras = {
    GetPlayerAuraBySpellID = function()
      reads.aura = reads.aura + 1
      return hasGhostWolf and {} or nil
    end,
  }
  local ns = {}
  assert(loadfile("Game/Snapshot.lua"))("BFF", ns)
  snapshot = ns.Snapshot
end

local function fight()
  _G.InCombatLockdown = function() return true end
end

before_each(function()
  for _, name in ipairs(GLOBALS) do previous[name] = _G[name] end
  reads = { form = 0, aura = 0 }
  _G.C_Item = nil
  _G.GetItemInfo = nil
  _G.InCombatLockdown = function() return false end
  _G.IsFlying = function() return false end
  _G.IsResting = function() return false end
  _G.UnitIsAFK = function() return false end
  _G.UnitOnTaxi = function() return false end
  _G.issecretvalue = function() return false end
end)

after_each(function()
  for _, name in ipairs(GLOBALS) do _G[name] = previous[name] end
end)

describe("Snapshot doing form", function()
  it("reads a Druid's form", function()
    playAs("DRUID", 5)
    assert.equal("bear", snapshot.doing().form)
  end)

  it("keeps the last form in combat without reading it again", function()
    playAs("DRUID", 5)
    snapshot.doing()
    fight()
    local doing = snapshot.doing()
    assert.is_true(doing.combat)
    assert.equal("bear", doing.form)
    assert.same({ form = 1, aura = 0 }, reads)
  end)

  it("never reads forms or auras for classes without forms", function()
    playAs("HUNTER", 5, true)
    assert.is_nil(snapshot.doing().form)
    assert.same({ form = 0, aura = 0 }, reads)
  end)

  it("never reads the Ghost Wolf aura for a Druid", function()
    playAs("DRUID", nil, true)
    assert.is_nil(snapshot.doing().form)
    assert.equal(0, reads.aura)
  end)

  it("finds a Shaman's Ghost Wolf from its aura when the form reads none", function()
    playAs("SHAMAN", nil, true)
    assert.equal("wolf", snapshot.doing().form)
  end)
end)

describe("Snapshot character", function()
  local CHARACTER_GLOBALS = {
    "BFF_CharacterDB", "GetMoney", "GetRealZoneText", "UnitGUID", "UnitLevel", "UnitName", "UnitRace", "UnitSex",
    "UnitXP", "UnitXPMax",
  }
  local saved = {}

  before_each(function()
    for _, name in ipairs(CHARACTER_GLOBALS) do saved[name] = _G[name] end
    _G.BFF_CharacterDB = { deaths = 0 }
    _G.GetMoney = function() return 0 end
    _G.GetRealZoneText = function() return "Mulgore" end
    _G.UnitGUID = function() return "Player-1" end
    _G.UnitLevel = function() return 10 end
    _G.UnitName = function() return "Moo" end
    _G.UnitXP = function() return 0 end
    _G.UnitXPMax = function() return 1000 end
  end)

  after_each(function()
    for _, name in ipairs(CHARACTER_GLOBALS) do _G[name] = saved[name] end
  end)

  it("reads the race's file token and the sex", function()
    _G.UnitRace = function() return "Tauren", "Tauren", 6 end
    _G.UnitSex = function() return 3 end
    playAs("HUNTER")
    local character = snapshot.character()
    assert.equal("Tauren", character.raceFile)
    assert.equal(3, character.sex)
  end)
end)

describe("Snapshot zone", function()
  local MAPS = {
    [947] = { mapType = 1 },
    [1415] = { mapType = 2, parentMapID = 947 },
    [1429] = { mapType = 3, parentMapID = 1415 },
    [40] = { mapType = 5, parentMapID = 41 },
    [41] = { mapType = 4, parentMapID = 1429 },
    [70] = { mapType = 4, parentMapID = 71 },
    [71] = { mapType = 4, parentMapID = 70 },
  }
  local savedMap

  before_each(function()
    savedMap = _G.C_Map
    _G.C_Map = { GetMapInfo = function(mapId)
      if type(mapId) ~= "number" then error("bad argument") end
      return MAPS[mapId]
    end }
    playAs("HUNTER")
  end)

  after_each(function() _G.C_Map = savedMap end)

  it("is the zone a map belongs to", function()
    assert.equal(1429, snapshot.zoneOf(1429))
    assert.equal(1429, snapshot.zoneOf(41))
    assert.equal(1429, snapshot.zoneOf(40))
  end)

  it("is nil for a continent, the world, an unknown map and maps with no zone above them", function()
    for _, mapId in ipairs({ 1415, 947, 5, 70 }) do assert.is_nil(snapshot.zoneOf(mapId)) end
  end)
end)
