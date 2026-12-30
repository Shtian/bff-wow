local load = require("tests.load")

local function sheet()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet
end

local function sheetGlyphs()
  return sheet().glyphs.art
end

local function source(path)
  local file = assert(io.open(path))
  local text = file:read("*a")
  file:close()
  return text
end

local function quotedValuesIn(block)
  local names = {}
  for name in block:gmatch('=%s*"([%w_]+)"') do names[#names + 1] = name end
  return names
end

describe("feed glyphs", function()
  it("every glyph a Feed kind asks for is on the glyph sheet", function()
    local art = sheetGlyphs()
    local block = source("UI/Skin.lua"):match("Skin%.FEED_GLYPHS = (%b{})")
    local names = quotedValuesIn(block)
    assert.is_true(#names > 0, "found no Feed glyphs in UI/Skin.lua")
    for _, name in ipairs(names) do assert.is_table(art[name], "no glyph \"" .. name .. "\"") end
  end)

  it("every Reaction has a glyph", function()
    local art = sheetGlyphs()
    local block = source("Core/Reactions.lua"):match("local FOR_KIND = (%b{})")
    local names = quotedValuesIn(block)
    assert.is_true(#names > 0, "found no Reactions in Core/Reactions.lua")
    for _, name in ipairs(names) do assert.is_table(art[name], "no glyph for Reaction \"" .. name .. "\"") end
  end)

  it("every mission on the Crew card has a glyph, and every group of them a cloth", function()
    local glyphs, cloth = sheetGlyphs(), sheet().cloth.art
    local Missions = load().Missions
    local groups = { { name = "epic", missions = Missions.EPICS }, { name = "epic", missions = Missions.RAIDS } }
    for _, group in ipairs(Missions.GROUPS) do groups[#groups + 1] = group end
    for _, group in ipairs(groups) do
      assert.is_table(cloth[group.name], "no cloth for " .. group.name)
      for _, mission in ipairs(group.missions) do
        assert.is_table(glyphs[mission.glyph], "no glyph \"" .. mission.glyph .. "\" for " .. mission.key)
      end
    end
  end)
end)
