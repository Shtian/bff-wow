local load = require("tests.load")
local CampUi = require("tests.camp_ui")

local UI = { "UI/GatheringScene.lua", "UI/GreetingWindow.lua" }

describe("The greeting's window", function()
  local ns, window, nextFrame, opened, figures, pixel, isUiHidden, seen, greeting

  before_each(function()
    ns, nextFrame, opened, figures, pixel = load(), {}, 0, {}, 1
    isUiHidden, seen = false, 0
    local meta
    local function widget()
      local w = setmetatable({ shown = true }, meta)
      w.CreateTexture, w.CreateFontString = widget, widget
      w.SetScript = function(self, name, run) self[name] = run end
      return w
    end
    meta = CampUi.methods({
      Show = function(self)
        self.shown = true
        if not isUiHidden and rawget(self, "OnShow") then self.OnShow(self) end
      end,
      Hide = function(self)
        self.shown = false
        if rawget(self, "OnHide") then self.OnHide(self) end
      end,
    })
    local method = meta.__index
    meta.__index = function(self, key) return type(key) == "string" and key:match("^%u") and method(self, key) or nil end
    meta.__call = widget
    local env = CampUi.env({ now = 1000 }, widget)
    env.UISpecialFrames = {}
    env.C_Timer = { After = function(_, run) nextFrame[#nextFrame + 1] = run end }
    CampUi.loadScene(ns, env)
    ns.Skin.screenPixel = function() return pixel end
    local newFigure = ns.CampScene.figure
    ns.CampScene.figure = function(parent)
      figures[#figures + 1] = newFigure(parent)
      return figures[#figures]
    end
    local newWindow = ns.Skin.window
    ns.Skin.window = function(...)
      window = newWindow(...)
      return window
    end
    for _, path in ipairs(UI) do
      local chunk = assert(loadfile(path))
      setfenv(chunk, env)
      chunk("BFF", ns)
    end
    greeting = { place = "orgrimmar", members = ns.Greeting.gathering({ { memberId = "a", own = true, classFilename = "MAGE" } }) }
    for key, value in pairs(ns.Greeting.NEW_YEAR) do greeting[key] = value end
    ns.GreetingWindow.show(greeting, function() seen = seen + 1 end, function() opened = opened + 1 end)
  end)

  local function aFrameLater()
    local due = nextFrame
    nextFrame = {}
    for _, run in ipairs(due) do run() end
  end

  it("opens what waits a frame after it closes, out of reach of the same Escape", function()
    window:Hide()
    assert.equal(0, opened)
    aFrameLater()
    assert.equal(1, opened)
  end)

  it("keeps what waits while the whole UI is hidden", function()
    window.OnHide(window)
    aFrameLater()
    assert.equal(0, opened)
    window:Hide()
    aFrameLater()
    assert.equal(1, opened)
  end)

  it("says it's seen only once it's on screen", function()
    assert.equal(1, seen)
    window:Hide()
    isUiHidden = true
    ns.GreetingWindow.show(greeting, function() seen = seen + 1 end, function() end)
    assert.equal(1, seen)
    window.OnShow(window)
    assert.equal(2, seen)
  end)

  it("never draws a figure bigger than its seat, whatever the screen's pixel size", function()
    for _, size in ipairs({ 0.4, 0.55, 0.87, 1.1, 1.45 }) do
      pixel = size
      local members = ns.Greeting.gathering({ { memberId = "a", own = true, classFilename = "MAGE" } })
      ns.GreetingWindow.show({ place = "ironforge", members = members, title = "", text = "", invite = "", button = "" },
        function() end, function() end)
      assert.is_true(#figures > 0)
      for _, figure in ipairs(figures) do assert.is_true(figure.target <= members[1].seat.size) end
    end
  end)
end)
