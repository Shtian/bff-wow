local load = require("tests.load")

local function sheet()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet
end

local SLOTS = { "back", "node", "held", "fleck", "find" }
local POSES = {
  "mining", "herbalism", "skinning", "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking",
  "tailoring", "cooking", "firstAid", "vendor", "auction",
}

describe("The Camp's profession and trading art", function()
  it("animates every profession but fishing, a vendor and the auction house", function()
    local Sheet, poses = sheet(), {}
    for pose in pairs(Sheet.working) do poses[#poses + 1] = pose end
    local named = { "vendor", "auction" }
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

  it("keeps what a trader handles under ALT, over the head or the raised paddle", function()
    local Sheet = sheet()
    local head = 4 + Sheet.sprites.seated[4]
    for _, pose in ipairs({ "vendor", "auction" }) do
      local held, highest = 0, 0
      for _, frame in ipairs(Sheet.working[pose]) do
        for _, slot in ipairs(SLOTS) do
          local part = frame[slot]
          local top = part and part[3] + Sheet.sprites[part[1]][4] or 0
          highest = math.max(highest, top)
          if slot == "held" then held = math.max(held, top) end
        end
      end
      assert.is_true(highest <= math.max(head + 1, held), pose)
    end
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

  it("never holds one frame for more than 4 ticks in a row, round the loop's end too", function()
    local function same(a, b)
      if a.body ~= b.body or a.dx ~= b.dx or a.lift ~= b.lift or a.alpha ~= b.alpha then return false end
      for _, slot in ipairs(FIGHT_SLOTS) do
        local x, y = a[slot], b[slot]
        if (x == nil) ~= (y == nil) then return false end
        if x and (x[1] ~= y[1] or x[2] ~= y[2] or x[3] ~= y[3]) then return false end
      end
      return true
    end
    local Sheet = sheet()
    for _, class in ipairs(CLASSES) do
      local frames, run, longest = Sheet.fighting[class], 1, 1
      for i = 2, 2 * #frames do
        local here, before = frames[(i - 1) % #frames + 1], frames[(i - 2) % #frames + 1]
        run = same(here, before) and run + 1 or 1
        longest = math.max(longest, run)
      end
      assert.is_true(longest <= 4, class .. " holds a frame for " .. longest .. " ticks")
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
end)
