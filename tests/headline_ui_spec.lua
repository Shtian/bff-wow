local load = require("tests.load")
local CampUi = require("tests.camp_ui")

local UI = { "UI/Cloth.lua", "UI/StoryGlobe.lua", "UI/QuiltPicture.lua", "UI/Headline.lua" }
local LETTER = 6

describe("A release's headline", function()
  local ns, parent

  local function newWidget(meta)
    local w = setmetatable({ shown = true }, meta)
    w.CreateTexture = function() return newWidget(meta) end
    w.CreateFontString = w.CreateTexture
    return w
  end

  before_each(function()
    ns = load()
    local meta = CampUi.methods({
      Show = function(self) self.shown = true end,
      Hide = function(self) self.shown = false end,
      SetShown = function(self, shown) self.shown = shown and true or false end,
      SetFontString = function(self, label) self.fontString = label end,
      SetText = function(self, text)
        self.text = text
        if rawget(self, "fontString") then self.fontString:SetText(text) end
      end,
      GetStringWidth = function(self) return #(rawget(self, "text") or "") * LETTER end,
      SetWidth = function(self, width) self.width = width end,
      SetSize = function(self, width, height) self.width, self.height = width, height end,
      GetWidth = function(self) return rawget(self, "width") or 300 end,
      CreateAnimationGroup = function() return parent end,
      CreateAnimation = function() return parent end,
    })
    local method = meta.__index
    meta.__index = function(self, key) return type(key) == "string" and key:match("^%u") and method(self, key) or nil end
    meta.__call = function() return parent end
    local function widget() return newWidget(meta) end
    parent = widget()
    local env = CampUi.env({ now = 1000 }, widget)
    CampUi.loadScene(ns, env)
    for _, path in ipairs(UI) do
      local chunk = assert(loadfile(path))
      setfenv(chunk, env)
      chunk("BFF", ns)
    end
  end)

  local function drawn(headline, width)
    local block = ns.Headline.new(parent, { left = 14, right = 10, hasButton = true })
    block:Draw(headline, width, 158)
    return block
  end

  it("has a picture beside every feature, and its button fits its words", function()
    for _, headline in ipairs(ns.WhatsNew.HEADLINES) do
      local block = drawn(headline, 600)
      assert.is_true(block.pictures[headline.picture]:IsShown(), headline.title)
      assert.is_true(block.open:GetWidth() >= #headline.button * LETTER + 16, headline.button)
    end
  end)

  it("drops the picture when the words would get too little room", function()
    for _, headline in ipairs(ns.WhatsNew.HEADLINES) do
      assert.is_false(drawn(headline, 320).pictures[headline.picture]:IsShown(), headline.title)
    end
  end)

  it("shows only its own picture when another headline takes its place", function()
    local block = drawn(ns.WhatsNew.HEADLINES[1], 600)
    block:Draw(ns.WhatsNew.HEADLINES[2], 600, 158)
    assert.is_false(block.pictures.globe:IsShown())
    assert.is_true(block.pictures.quilt:IsShown())
  end)
end)
