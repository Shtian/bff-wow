local function sheet()
  local ns = {}
  assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
  return ns.CampSheet
end

local LOOKS = { "human", "dwarf", "nightelf", "skyborne", "troll", "orc", "undead", "tauren" }
local LIDS = {
  human = { 0.91, 0.722, 0.565 },
  dwarf = { 0.918, 0.635, 0.494 },
  nightelf = { 0.659, 0.561, 0.816 },
  skyborne = { 0.663, 0.839, 0.949 },
  troll = { 0.31, 0.576, 0.651 },
  orc = { 0.431, 0.612, 0.271 },
  undead = { 0.639, 0.678, 0.651 },
  tauren = { 0.541, 0.361, 0.227 },
}

describe("The Camp's firelight rim", function()
  it("gives every look but the gnome a face colour, and the hood the human's", function()
    local Sheet = sheet()
    assert.same(LIDS.human, Sheet.lidDefault)
    assert.is_nil(Sheet.races.gnome.lid)
    for _, look in ipairs(LOOKS) do
      assert.same(LIDS[look], Sheet.races[look].lid, look)
    end
  end)

  it("rims the hood from the fire, and lowers that edge with the head", function()
    local rim = sheet().rim.seated.default
    assert.same({
      { 4, 1 }, { 3, 2 }, { 3, 3 }, { 3, 4 }, { 3, 5 }, { 4, 6 }, { 3, 7 }, { 2, 8 }, { 2, 9 }, { 3, 10 }, { 3, 11 },
    }, rim.rest)
    assert.same({
      { 4, 2 }, { 3, 3 }, { 3, 4 }, { 3, 5 }, { 3, 6 }, { 3, 7 }, { 2, 8 }, { 2, 9 }, { 3, 10 }, { 3, 11 },
    }, rim.bob)
  end)

  it("follows wide hair, leaves the tauren's muzzle gap dark, and tracks the troll", function()
    local seated = sheet().rim.seated
    assert.same({
      { 4, 2 }, { 3, 3 }, { 3, 4 }, { 2, 5 }, { 1, 6 }, { 1, 7 }, { 2, 8 }, { 2, 9 }, { 3, 10 }, { 3, 11 },
    }, seated.human_f.bob)
    assert.same({
      { -1, 0 }, { -1, 1 }, { -1, 2 }, { 0, 3 }, { 1, 4 }, { 0, 5 }, { 3, 7 }, { 2, 8 }, { 2, 9 }, { 3, 10 }, { 3, 11 },
    }, seated.tauren.rest)
    assert.same({
      { 5, -2 }, { 5, -1 }, { 5, 0 }, { 0, 2 }, { 0, 3 }, { 0, 4 }, { 3, 5 }, { 2, 6 },
      { 3, 7 }, { 2, 8 }, { 2, 9 }, { 3, 10 }, { 3, 11 },
    }, seated.troll.rest)
    assert.same({
      { 5, -2 }, { 5, -1 }, { 2, 1 }, { 0, 2 }, { 0, 3 }, { 0, 4 }, { 3, 5 }, { 2, 6 },
      { 3, 7 }, { 3, 8 }, { 3, 9 }, { 3, 10 }, { 3, 11 },
    }, sheet().rim.hop.troll.rest)
    assert.is_nil(sheet().rim.hop.troll.bob)
  end)

  it("has rest and bob for every seated look, and rest alone for the hop", function()
    local rim = sheet().rim
    local seated, hop = 0, 0
    for _, variant in pairs(rim.seated) do
      seated = seated + 1
      assert.is_true(#variant.rest >= 10 and #variant.rest <= 14)
      assert.is_true(#variant.bob >= 10 and #variant.bob <= 14)
    end
    for _, variant in pairs(rim.hop) do
      hop = hop + 1
      assert.is_nil(variant.bob)
      assert.is_true(#variant.rest >= 10 and #variant.rest <= 14)
    end
    assert.equal(13, seated)
    assert.equal(13, hop)
  end)

  it("keeps the logs, the flame, the crate and the cup off the nearest seat", function()
    local sprites = sheet().sprites
    local seatLeft = 8
    local function endsBefore(x, name)
      assert.is_true(x + sprites[name][3] - 1 < seatLeft, name)
    end
    endsBefore(-7, "logs")
    endsBefore(-math.floor(sprites.fire1[3] / 2), "fire1")
    endsBefore(-math.floor(sprites.bonfire1[3] / 2), "bonfire1")
    endsBefore(-math.floor(sprites.fireAutumn1[3] / 2), "fireAutumn1")
    endsBefore(-1, "crate")
    endsBefore(-6, "trophyCup")
    assert.is_true(5 < seatLeft)
    assert.is_true(-7 > -21 + sprites.seated[3] - 1)
  end)
end)

local load = require("tests.load")
local CampUi = require("tests.camp_ui")

local function uiEnv(clock)
  local textures = {}
  local methods = {}
  local meta = CampUi.methods(methods)
  local function widget()
    local w = setmetatable({ shown = true, alpha = 1 }, meta)
    w.CreateTexture = function(_, _, layer, _, sublevel)
      local t = widget()
      t.layer = layer or "ARTWORK"
      t.sublevel = sublevel or 0
      textures[#textures + 1] = t
      return t
    end
    w.CreateFontString = function() return widget() end
    w.SetScript = function(self, name, fn) self[name] = fn end
    return w
  end
  meta.__call = function() return widget() end
  methods.SetTexCoord = function(self, left, right, top, bottom) self.tex = { left, right, top, bottom } end
  methods.SetSize = function(self, w, h) self.w, self.h = w, h end
  methods.SetWidth = function(self, w) self.w = w end
  methods.SetPoint = function(self, _, _, _, x, y) if x then self.px, self.py = x, y end end
  methods.SetAlpha = function(self, alpha) self.alpha = alpha end
  methods.Show = function(self) self.shown = true end
  methods.Hide = function(self) self.shown = false end
  methods.SetColorTexture = function(self, r, g, b, a) self.color = { r, g, b, a } end
  methods.SetText = function(self, text) self.text = text end
  return CampUi.env(clock, widget), widget, textures
end

local loadScene = CampUi.loadScene

local function mod(a, b)
  return a - math.floor(a / b) * b
end

local function bobbing(x, f)
  return mod(f + x * 5, 24) < 2
end

local function blinking(x, f)
  local seed = x * 7
  return mod(f + seed, 24 + mod(seed, 25)) < 1
end

describe("Seated figures around the fire", function()
  local ns, clock, band, view, textures

  setup(function()
    ns = load()
    clock = { now = 0 }
    local env, widget
    env, widget, textures = uiEnv(clock)
    loadScene(ns, env)
    local net = ns.FakeNet.new()
    local client = net:add("Ann", { character = { guid = "Player-0-Ann", name = "Ann",
      classFilename = "WARRIOR", level = 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0 } }):login()
    client:join()
    net:run(5)
    local core = client.core
    core:setSetting("pocketCampColumns", ns.Core.CAMP_LAYOUT.pocketMaxColumns)
    view = core:pocketCamp()
    assert.is_truthy(view, "pocket camp")
    view.actors = {
      { x = 9, pose = "seated", memberId = "right", classFilename = "WARRIOR", width = 12, label = "Right",
        race = "human", sex = "m" },
      { x = -21, pose = "seated", memberId = "left", classFilename = "MAGE", width = 12, label = "Left",
        race = "human", sex = "f" },
      { x = -37, pose = "seated", memberId = "gnome", classFilename = "WARRIOR", width = 12, label = "Gnome",
        race = "gnome", sex = "m" },
    }
    view.graves, view.doorways, view.decor, view.lanternSeats = {}, {}, {}, {}
    view.tent, view.mourner, view.stray, view.walkIn = nil, nil, nil, nil
    view.spares, view.trophies = false, false
    view.season, view.phase = "off", "night"
    band = ns.CampScene.new(widget(), { target = 2, names = true, crisp = false,
      backdrop = ns.CampSheet.pocketBackdrop })
    band:Fit(view.columns, ns.CampScene.BAND_ROWS)
    band:Draw(view)
  end)

  local function step(f)
    clock.now = f / 6
    band.OnUpdate(band)
  end

  local function place(x, row)
    local unit = band:Unit()
    local fire = band:FireX() / unit - 0.5
    return (fire + x) * unit, row * unit
  end

  local function roots()
    local list = {}
    local function walk(w)
      if type(w) ~= "table" or list[w] then return end
      list[w] = true
      list[#list + 1] = w
      for _, child in pairs(w) do
        if type(child) == "table" then walk(child) end
      end
    end
    walk(band)
    return list
  end

  local function snap()
    local unit = band:Unit()
    local cloths, rims, lids, heads, labels = {}, {}, {}, {}, {}
    for _, t in ipairs(roots()) do
      local tex, color, text = rawget(t, "tex"), rawget(t, "color"), rawget(t, "text")
      if t.shown and t.sublevel == 0 and t.w == 12 * unit and tex then
        cloths[#cloths + 1] = { x = t.px, y = t.py, h = t.h, mirrored = tex[1] > tex[2] }
      elseif t.shown and t.sublevel == 3 and tex and t.w == unit and t.h == unit then
        rims[#rims + 1] = { x = t.px, y = t.py, alpha = t.alpha }
      elseif t.shown and t.sublevel == 3 and color and not tex then
        lids[#lids + 1] = { x = t.px, y = t.py }
      elseif t.shown and t.sublevel == 2 and tex and t.h == 3 * unit then
        heads[#heads + 1] = { x = t.px, y = t.py }
      elseif t.shown and text and text ~= "" then
        labels[text] = t.py
      end
    end
    return { cloths = cloths, rims = rims, lids = lids, heads = heads, labels = labels }
  end

  local function near(list, x, reach)
    local n = 0
    local left = select(1, place(x - reach, 0))
    local rightEdge = select(1, place(x + 12 + reach, 0))
    for _, item in ipairs(list) do
      if item.x >= left and item.x <= rightEdge then n = n + 1 end
    end
    return n
  end

  it("mirrors only the fire's left, rims the facing edge, and blinks except the gnome", function()
    local restLabel, bobLabel, restHead, bobHead
    for f = 1, 48 do
      step(f)
      local shot = snap()
      local rightX = select(1, place(9, 0))
      local leftX = select(1, place(-21, 0))
      for _, cloth in ipairs(shot.cloths) do
        if cloth.x == rightX then assert.is_false(cloth.mirrored) end
        if cloth.x == leftX then assert.is_true(cloth.mirrored) end
      end
      local rightBob = bobbing(9, f)
      local cloths = 0
      for _, cloth in ipairs(shot.cloths) do
        if cloth.x == rightX then
          cloths = cloths + 1
          assert.equal((rightBob and 6 or 13) * band:Unit(), cloth.h)
        end
      end
      assert.equal(rightBob and 2 or 1, cloths)
      assert.equal(rightBob and 10 or 11, near(shot.rims, 9, 2))
      assert.equal(bobbing(-21, f) and 10 or 11, near(shot.rims, -21, 4))
      local sampleX, sampleY = place(9 + 4, 4 + 12 - (rightBob and 2 or 1))
      local found = false
      for _, rim in ipairs(shot.rims) do
        if rim.x == sampleX and rim.y == sampleY then
          found = true
          assert.equal(0.55, rim.alpha)
        end
      end
      assert.is_true(found)
      local gnomeLids = near(shot.lids, -37, 2)
      assert.equal(0, gnomeLids)
      assert.equal(blinking(9, f) and 2 or 0, near(shot.lids, 9, 2))
      if shot.labels.Right then
        if rightBob then bobLabel = shot.labels.Right else restLabel = shot.labels.Right end
      end
      local headX, headRest = place(9 + 3, rightBob and 12 or 13)
      for _, head in ipairs(shot.heads) do
        if head.x == headX then
          if rightBob then bobHead = head.y else restHead = head.y end
          assert.equal(headRest, head.y)
        end
      end
    end
    assert.equal(restLabel, bobLabel)
    assert.equal(restHead - band:Unit(), bobHead)
  end)

  it("drops the blink and the bob while a friend hops, and fades the rim by day", function()
    band:Hop("right")
    step(49)
    local shot = snap()
    local rightX = select(1, place(9, 0))
    for _, cloth in ipairs(shot.cloths) do
      if cloth.x == rightX then assert.equal(13 * band:Unit(), cloth.h) end
    end
    assert.equal(0, near(shot.lids, 9, 2))
    assert.equal(11, near(shot.rims, 9, 2))
    local hopX, hopY = place(9 + 2, 6 + 12 - 1)
    local found = false
    for _, rim in ipairs(shot.rims) do
      if rim.x == hopX and rim.y == hopY then found = true end
    end
    assert.is_true(found)
    view.phase = "day"
    band:Draw(view)
    step(50)
    shot = snap()
    local day = false
    for _, rim in ipairs(shot.rims) do
      if rim.x == hopX and rim.y == hopY then
        day = true
        assert.equal(0.3, rim.alpha)
      end
    end
    assert.is_true(day)
  end)

  it("keeps the head still and the eyes open between a ding's bounces", function()
    view.phase = "night"
    band:Draw(view)
    step(200)
    band:Animate("ding", "right")
    local rightX = select(1, place(9, 0))
    local idleFrames = 0
    for f = 201, 255 do
      step(f)
      if bobbing(9, f) or blinking(9, f) then idleFrames = idleFrames + 1 end
      local shot = snap()
      local cloths = 0
      for _, cloth in ipairs(shot.cloths) do
        if cloth.x == rightX then cloths = cloths + 1 end
      end
      assert.equal(1, cloths, f)
      assert.equal(0, near(shot.lids, 9, 2), f)
    end
    assert.is_true(idleFrames > 0)
  end)

  it("rims no one who stands", function()
    view.actors[1].pose = "fighting"
    band:Draw(view)
    step(400)
    assert.equal(0, near(snap().rims, 9, 2))
    view.actors[1].pose = "seated"
    band:Draw(view)
    step(401)
    assert.equal(11, near(snap().rims, 9, 2))
  end)

  local function facing(pattern)
    local turned = {}
    for _, t in ipairs(textures) do
      local sprite = rawget(t, "sprite")
      if t.shown and sprite and sprite:match(pattern) then
        turned[#turned + 1] = sprite:match(" mirrored$") ~= nil
      end
    end
    table.sort(turned, function(a, b) return not a and b end)
    return turned
  end

  local function workingPair(pose, fight)
    local seated = view.actors
    finally(function()
      view.actors = seated
      band:Draw(view)
    end)
    view.actors = {
      { x = 9, pose = pose, fight = fight, memberId = "right", classFilename = "WARRIOR", width = 12, label = "Right",
        race = "human", sex = "m" },
      { x = -21, pose = pose, fight = fight, memberId = "left", classFilename = "WARRIOR", width = 12, label = "Left",
        race = "human", sex = "f" },
    }
    band:Draw(view)
  end

  it("turns a fighter's body with the blade in its hand, toward the fire on both sides", function()
    workingPair("fighting", "WARRIOR")
    for f = 500, 547 do
      step(f)
      assert.same({ false, true }, facing("^%a+Cloth"), f)
      assert.same({ false, true }, facing("^fightWarriorHeld"), f)
    end
  end)

  it("turns a miner's body with the pick in its hand, toward the fire on both sides", function()
    workingPair("mining")
    for f = 600, 647 do
      step(f)
      assert.same({ false, true }, facing("^%a+Cloth"), f)
      assert.same({ false, true }, facing("^pick"), f)
    end
  end)

  it("keeps a trader on the log with the lit edge to the fire on both sides, bidding too", function()
    for _, pose in ipairs({ "vendor", "auction" }) do
      workingPair(pose)
      local leftX, rightX = place(-21, 0), place(9, 0)
      local half = 6 * band:Unit()
      for f = 700, 771 do
        step(f)
        local shot, lit = snap(), { left = 0, right = 0 }
        for _, rim in ipairs(shot.rims) do
          if rim.x >= leftX + half and rim.x < leftX + 2 * half then lit.left = lit.left + 1 end
          if rim.x >= rightX and rim.x < rightX + half then lit.right = lit.right + 1 end
        end
        assert.is_true(lit.left >= 10, pose .. " " .. f)
        assert.is_true(lit.right >= 10, pose .. " " .. f)
      end
    end
  end)

  it("draws the fire under every figure layer, so a lunge toward it stays in front", function()
    local fire = {}
    for _, t in ipairs(textures) do
      local sprite = rawget(t, "sprite")
      if t.shown and sprite and (sprite == "logs" or sprite:match("^fire%d")) then
        fire[sprite:match("^%a+")] = true
        assert.is_true(t.sublevel < -3, sprite)
      end
    end
    assert.same({ logs = true, fire = true }, fire)
  end)
end)
