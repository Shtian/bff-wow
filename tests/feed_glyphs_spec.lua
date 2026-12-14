local function sheetGlyphs()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet.glyphs.art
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
end)
