local load = require("tests.load")
local CampUi = require("tests.camp_ui")

local function trackingEnv(clock)
  local methods = {}
  local meta = CampUi.methods(methods)
  local function widget()
    local w = setmetatable({ shown = true }, meta)
    w.CreateTexture = function() return widget() end
    w.CreateFontString = function() return widget() end
    w.SetScript = function(self, name, fn) self[name] = fn end
    return w
  end
  meta.__call = function() return widget() end
  methods.Show = function(self) self.shown = true end
  methods.Hide = function(self) self.shown = false end
  methods.SetPoint = function(self, _, _, _, x, y) if x then self.x, self.y = x, y end end
  return CampUi.env(clock, widget), widget
end

local function countShown(part)
  if part.Hide then return part.shown and 1 or 0 end
  local count = 0
  for _, inner in pairs(part) do count = count + countShown(inner) end
  return count
end

describe("A prize in the Camp band", function()
  local ns, core, band

  before_each(function()
    ns = load()
    local env, widget = trackingEnv({ now = 1000 })
    CampUi.loadScene(ns, env)
    local net = ns.FakeNet.new()
    local ann = net:add("Ann"):login()
    ann:join()
    net:run(5)
    core = ann.core
    core:forceSeason("off")
    core:forcePhase("night")
    band = ns.CampScene.new(widget(), {})
  end)

  local function draw(prize, change)
    core:forcePrize(prize)
    local view = core:camp(300)
    if change then change(view) end
    band:Fit(view.columns, ns.CampScene.BAND_ROWS)
    band:Draw(view)
    return band.scene.prizeParts
  end

  it("is cleared away when the next one, or none, takes over", function()
    for _, prize in ipairs({ "lights", "fireworks", "bard", "fair", "gold", "lights" }) do
      draw(prize)
      assert.is_true(countShown(draw("feast").stands) > 0, prize)
      assert.equal(2, countShown(band.scene.prizeParts), prize)
    end
    assert.equal(0, countShown(draw("off")))
    assert.is_true(countShown(draw("lights").lights) > 0)
  end)

  it("sends its guest off when there's no longer room", function()
    assert.is_true(countShown(draw("whelp").whelp) > 0)
    assert.equal(0, countShown(draw("whelp", function(view) view.guest = nil end)))
  end)

  it("puts a party hat on every shapeshift form, over the figure and inside its width", function()
    local hat = ns.CampSheet.sprites.partyHat
    for _, form in ipairs({ "bear", "cat", "travel", "seal", "moonkin", "wolf" }) do
      for _, x in ipairs({ -40, 30 }) do
        draw("hats", function(view) view.actors[1].form, view.actors[1].x = form, x end)
        local parts, unit = band.scene.actorParts[1], band.scene.unit
        assert.is_true(parts.party.shown, form)
        local column = (parts.party.x - parts.skin.x) / unit
        assert.is_true(column >= 0 and column + hat[3] <= 18, form)
        assert.is_true(parts.party.y > parts.skin.y, form)
        draw("off", function(view) view.actors[1].form = form end)
        assert.is_false(band.scene.actorParts[1].party.shown, form)
      end
    end
  end)
end)
