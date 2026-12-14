local function sheet()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet
end

local LOOKS = { "human", "dwarf", "gnome", "nightelf", "skyborne", "troll", "orc", "undead", "tauren" }
local SEXED = { human = true, dwarf = true, gnome = true }
local BODIES = { "seated", "hop", "hold", "asleep", "asleep2", "walk1", "walk2", "wave1", "wave2" }

local function bodiesWorn(Sheet)
  local bodies = {}
  for _, body in ipairs(BODIES) do bodies[body] = true end
  for _, animations in ipairs({ Sheet.working, Sheet.fighting }) do
    for _, frames in pairs(animations) do
      for _, frame in ipairs(frames) do bodies[frame.body] = true end
    end
  end
  return bodies
end

describe("The Camp's race art", function()
  it("has every look, the human's on today's skin", function()
    local Sheet = sheet()
    local looks = {}
    for key in pairs(Sheet.races) do looks[#looks + 1] = key end
    local expected = { unpack(LOOKS) }
    table.sort(looks)
    table.sort(expected)
    assert.same(expected, looks)
    assert.equal("", Sheet.races.human.skin)
  end)

  it("recolours the skin of every body a figure wears, the same size as the body", function()
    local Sheet = sheet()
    for body in pairs(bodiesWorn(Sheet)) do
      local own = Sheet.sprites[body]
      for _, look in ipairs(LOOKS) do
        local skin = Sheet.sprites[body .. Sheet.races[look].skin]
        assert.is_truthy(skin, body .. " " .. look)
        assert.same({ own[3], own[4] }, { skin[3], skin[4] }, body .. " " .. look)
      end
    end
  end)

  it("has a seated, a hop and a held-torch head for each look, and for each sex where the look has both", function()
    local Sheet = sheet()
    for _, look in ipairs(LOOKS) do
      local art = Sheet.races[look]
      local sets = SEXED[look] and { art.m, art.f } or { art }
      assert.equal(SEXED[look] ~= nil, art.m ~= nil, look)
      for _, heads in ipairs(sets) do
        for _, pose in ipairs({ "seated", "hop", "hold" }) do
          assert.is_truthy(Sheet.sprites[heads[pose].sprite], look .. " " .. pose)
        end
      end
    end
  end)

  it("keeps the troll's head within 14 columns, centred on the 12-column figure", function()
    local Sheet = sheet()
    for _, pose in ipairs({ "seated", "hop", "hold" }) do
      local head = Sheet.races.troll[pose]
      local width = Sheet.sprites[head.sprite][3]
      assert.is_true(width <= 14, pose .. " is " .. width .. " wide")
      assert.equal(12, 2 * head.x + width, pose)
    end
  end)
end)
