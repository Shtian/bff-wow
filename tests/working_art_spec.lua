local load = require("tests.load")

local function sheet()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet
end

local SLOTS = { "back", "node", "held", "fleck", "find" }
local POSES = {
  "mining", "herbalism", "skinning", "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking",
  "tailoring", "cooking", "firstAid",
}

describe("The Camp's profession art", function()
  it("animates every profession but fishing", function()
    local Sheet, poses = sheet(), {}
    for pose in pairs(Sheet.working) do poses[#poses + 1] = pose end
    local named = {}
    for _, profession in ipairs(load().Professions.ALL) do named[#named + 1] = profession.work end
    table.sort(poses)
    table.sort(named)
    assert.same(named, poses)
    assert.equal(#POSES, #poses)
  end)

  it("has a figure, cloth and every slot's sprite for each frame of each animation", function()
    local Sheet = sheet()
    for _, pose in ipairs(POSES) do
      local frames = Sheet.working[pose]
      assert.is_true(#frames > 0, pose)
      for i, frame in ipairs(frames) do
        assert.is_truthy(Sheet.sprites[frame.body], pose .. " " .. i)
        assert.is_truthy(Sheet.sprites[frame.body .. "Cloth"], pose .. " " .. i)
        for _, slot in ipairs(SLOTS) do
          if frame[slot] then assert.is_truthy(Sheet.sprites[frame[slot][1]], pose .. " " .. i .. " " .. slot) end
        end
      end
    end
  end)

  it("gets as much room in the Camp as the art reaches past the figure", function()
    local Sheet, layout = sheet(), load().Core.CAMP_LAYOUT
    for _, pose in ipairs(POSES) do
      assert.same(Sheet.working[pose].reach, layout.working[pose], pose)
    end
  end)

  it("kneels a herbalist and a skinner on a figure a row shorter than the seated one", function()
    local Sheet = sheet()
    assert.equal(Sheet.sprites.seated[4] - 1, Sheet.sprites.crouch[4])
    assert.equal("crouch", Sheet.working.herbalism[1].body)
    assert.equal("crouch", Sheet.working.skinning[1].body)
  end)

  it("stands a smith and an enchanter as tall as the seated figure, and lifts a startled engineer a row", function()
    local Sheet = sheet()
    for _, body in ipairs({ "stand", "raise", "strike" }) do
      assert.equal(Sheet.sprites.seated[4], Sheet.sprites[body][4], body)
    end
    assert.equal(Sheet.sprites.seated[4] + 1, Sheet.sprites.jump[4])
    local bodies = {}
    for _, frame in ipairs(Sheet.working.blacksmithing) do bodies[frame.body] = true end
    assert.same({ raise = true, strike = true }, bodies)
    assert.equal("stand", Sheet.working.enchanting[1].body)
  end)
end)

describe("The Camp's fight art", function()
  local CLASSES = { "WARRIOR", "ROGUE", "PALADIN", "HUNTER", "MAGE", "WARLOCK", "PRIEST", "SHAMAN", "DRUID" }
  local FIGHT_SLOTS = { "back", "node", "held", "fleck", "find", "fill", "crown" }
  local BODIES = { stand = true, raise = true, strike = true, hop = true, jump = true }

  it("has a fight for every class but a death knight's", function()
    local Sheet, classes = sheet(), {}
    for class in pairs(Sheet.fighting) do classes[#classes + 1] = class end
    table.sort(classes)
    local wanted = { unpack(CLASSES) }
    table.sort(wanted)
    assert.same(wanted, classes)
  end)

  it("has a standing figure, its cloth and every slot's sprite for each frame of each fight", function()
    local Sheet = sheet()
    for _, class in ipairs(CLASSES) do
      local frames = Sheet.fighting[class]
      assert.is_true(#frames > 0, class)
      for i, frame in ipairs(frames) do
        local at = class .. " " .. i
        assert.is_true(BODIES[frame.body], at)
        assert.is_truthy(Sheet.sprites[frame.body], at)
        assert.is_truthy(Sheet.sprites[frame.body .. "Cloth"], at)
        assert.is_true((frame.alpha or 1) >= 0 and (frame.alpha or 1) <= 1, at)
        for _, slot in ipairs(FIGHT_SLOTS) do
          if frame[slot] then assert.is_truthy(Sheet.sprites[frame[slot][1]], at .. " " .. slot) end
        end
      end
    end
  end)

  it("gets as much room in the Pocket Camp as the art reaches past the figure", function()
    local Sheet, layout = sheet(), load().Core.CAMP_LAYOUT
    for _, class in ipairs(CLASSES) do
      assert.same(Sheet.fighting[class].reach, layout.fighting[class], class)
    end
  end)

  it("stays inside the Pocket Camp's rows, the beams reaching its top row", function()
    local Sheet, layout = sheet(), load().Core.CAMP_LAYOUT
    local top = 0
    for _, class in ipairs(CLASSES) do
      for _, frame in ipairs(Sheet.fighting[class]) do
        for _, slot in ipairs(FIGHT_SLOTS) do
          local part = frame[slot]
          if part then
            assert.is_true(part[3] >= 0, class)
            top = math.max(top, part[3] + Sheet.sprites[part[1]][4])
          end
        end
      end
    end
    assert.equal(layout.pocketRows, top)
  end)

  it("hides the rogue as it vanishes, fading it on the ticks around that, and moves it toward the fire to ambush", function()
    local alphas, furthest = {}, 0
    for _, frame in ipairs(sheet().fighting.ROGUE) do
      if frame.alpha then alphas[#alphas + 1] = frame.alpha end
      furthest = math.max(furthest, frame.dx or 0)
    end
    assert.same({ 0.5, 0.5, 0, 0, 0, 0.5 }, alphas)
    assert.equal(4, furthest)
  end)
end)
