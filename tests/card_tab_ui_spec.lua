local load = require("tests.load")
local CampUi = require("tests.camp_ui")

local START = 1798416000 + 86400
local UI = { "UI/ScrollView.lua", "UI/Cloth.lua", "UI/PrizeBox.lua", "UI/Sewing.lua", "UI/CardTab.lua" }

local function trackedEnv(clock)
  local methods, widgets = {}, {}
  local meta = CampUi.methods(methods)
  local function widget()
    local w = setmetatable({ shown = true }, meta)
    w.CreateTexture = function() return widget() end
    w.CreateFontString = function() return widget() end
    w.SetScript = function(self, name, fn) self[name] = fn end
    widgets[#widgets + 1] = w
    return w
  end
  meta.__call = function() return widget() end
  local method = meta.__index
  meta.__index = function(self, key) return type(key) == "string" and key:match("^%u") and method(self, key) or nil end
  methods.CreateAnimationGroup = function() return widget() end
  methods.CreateAnimation = methods.CreateAnimationGroup
  methods.Show = function(self) self.shown = true end
  methods.Hide = function(self) self.shown = false end
  methods.SetShown = function(self, shown) self.shown = shown and true or false end
  methods.SetText = function(self, text) self.text = text end
  return CampUi.env(clock, widget), widget, widgets
end

describe("The Weekly missions tab", function()
  local ns, clock, widgets, net, ann, page

  local function frame(seconds)
    clock.now = clock.now + seconds
    for i = 1, #widgets do
      local w = widgets[i]
      if w.OnUpdate and w.shown then w.OnUpdate(w) end
    end
  end

  local function shows(text)
    for _, w in ipairs(widgets) do
      if w.shown and w.text == text then return true end
    end
    return false
  end

  local function isSewing()
    for _, w in ipairs(widgets) do
      if rawget(w, "OnMouseDown") and w.shown then return true end
    end
    return false
  end

  local function isMoving()
    return rawget(page.view.content, "OnUpdate") ~= nil
  end

  local function finish(index)
    local session, key = ann.core.session, ann.core:crewCard().squares[index].key
    session.ledger:changeOwn(function(record)
      return ns.CrewCard.markDone(record, ann.core:crewCard().week, key, net:now())
    end)
    session:checkCard()
  end

  before_each(function()
    ns, clock = load(), { now = 1000 }
    local env, widget
    env, widget, widgets = trackedEnv(clock)
    CampUi.loadScene(ns, env)
    for _, path in ipairs(UI) do
      local chunk = assert(loadfile(path))
      setfenv(chunk, env)
      chunk("BFF", ns)
    end
    net = ns.FakeNet.new({ clock = START })
    ann = net:add("Ann"):login()
    ann:join()
    net:run(5)
    page = { frame = widget(), core = ann.core, campShown = true, listWidth = 500 }
    function page:scrollView()
      self.view = self.view or ns.ScrollView.new(self.frame, self.listWidth)
      return self.view
    end
  end)

  it("counts what's new only once it's sewn on, and at once with the Camp off", function()
    finish(1)
    finish(2)
    ns.CardTab.draw(page)
    assert.is_true(shows("0 of 8"))
    frame(5)
    assert.is_true(shows("2 of 8"))
    finish(3)
    page.campShown = false
    ns.CardTab.draw(page)
    assert.is_true(shows("3 of 8"))
  end)

  it("goes on where it was when the panel redraws halfway", function()
    finish(1)
    finish(2)
    ns.CardTab.draw(page)
    frame(0.5)
    assert.is_true(shows("1 of 8"))
    ns.CardTab.draw(page)
    assert.is_true(shows("1 of 8"))
    frame(5)
    assert.is_true(shows("2 of 8"))
  end)

  it("settles when you leave the tab halfway", function()
    finish(1)
    ns.CardTab.draw(page)
    ns.CardTab.leave()
    ns.CardTab.draw(page)
    assert.is_true(shows("1 of 8"))
  end)

  it("starts over for another Crew in the middle of it", function()
    finish(1)
    ns.CardTab.draw(page)
    assert.is_true(isMoving())
    local card = ann.core:crewCard()
    card.crew, card.count = "another", 0
    for _, square in ipairs(card.squares) do square.isDone, square.isNew = false, false end
    page.core = { crewCard = function() return card end, crewCardSeen = function() end }
    ns.CardTab.draw(page)
    assert.is_false(isMoving())
    assert.is_true(shows("0 of 8"))
  end)

  it("says the prize is won only when the last mission is sewn on", function()
    for i = 1, 9 do
      if i ~= ns.CrewCard.MIDDLE then finish(i) end
    end
    ns.CardTab.draw(page)
    frame(1)
    assert.is_false(shows("The Crew did all 8!"))
    frame(9)
    assert.is_true(shows("The Crew did all 8!"))
  end)

  it("sews last week's patch on once", function()
    finish(1)
    ns.CardTab.draw(page)
    frame(5)
    net:step(ns.CardWeek.new():startOf(ann.core:crewCard().week + 1) + 60)
    net:run(5)
    ns.CardTab.draw(page)
    assert.is_true(isSewing())
    frame(2.3)
    frame(1)
    assert.is_false(isSewing())
    ns.CardTab.draw(page)
    assert.is_false(isSewing())
  end)
end)
