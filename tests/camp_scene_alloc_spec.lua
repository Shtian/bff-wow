local load = require("tests.load")
local CampUi = require("tests.camp_ui")

local SMALLFISH = 6291
local FPS = 6
local FRAMES = 6 * 70
local BUDGET = 64

local function uiEnv(clock)
  local widget
  local meta = CampUi.methods()
  meta.__call = function() return widget() end
  function widget()
    local w = setmetatable({}, meta)
    w.CreateTexture = function() return widget() end
    w.CreateFontString = function() return widget() end
    w.SetScript = function(self, name, fn) self[name] = fn end
    return w
  end
  return CampUi.env(clock, widget), widget
end

local loadScene = CampUi.loadScene

local function character(name)
  return { guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR", level = 10, xp = 0, maxXp = 1000,
    zone = "Elwynn Forest", deaths = 0 }
end

local function busyCamp(ns)
  local net = ns.FakeNet.new()
  local clients = {}
  for i, name in ipairs({ "Ann", "Bob", "Cat", "Dan", "Eve" }) do
    clients[i] = net:add(name, { character = character(name) }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  clients[1].core:setSetting("pocketCampColumns", ns.Core.CAMP_LAYOUT.pocketMaxColumns)
  clients[2].core:doing({ resting = true })
  clients[3].core:doing({ form = "bear" })
  clients[4].core:doing({ combat = true })
  clients[1].core:caught({ items = { { itemId = SMALLFISH, quantity = 1 } }, zone = "Westfall", mapId = 1436 })
  net:run(10)
  return clients
end

local function bytesPerFrame(band, clock)
  local onUpdate = band.OnUpdate
  for _ = 1, FPS * 5 do
    clock.now = clock.now + 1 / FPS
    onUpdate(band)
  end
  local jit = rawget(_G, "jit")
  if jit then jit.off() end
  collectgarbage("collect")
  collectgarbage("stop")
  local before = collectgarbage("count")
  for _ = 1, FRAMES do
    clock.now = clock.now + 1 / FPS
    onUpdate(band)
  end
  local used = collectgarbage("count") - before
  collectgarbage("restart")
  if jit then jit.on() end
  return used * 1024 / FRAMES
end

describe("The Camp band's animation", function()
  local ns, clock, widget, clients

  setup(function()
    ns = load()
    clock = { now = 1000 }
    local env
    env, widget = uiEnv(clock)
    loadScene(ns, env)
    clients = busyCamp(ns)
  end)

  local function drawn(season, phase, names)
    local core = clients[1].core
    core:forceSeason(season or "off")
    core:forcePhase(phase)
    local view = core:pocketCamp()
    local band = ns.CampScene.new(widget(), { target = 2, names = names == true,
      backdrop = ns.CampSheet.pocketBackdrop, crisp = false })
    band:Fit(view.columns or 60, ns.CampScene.BAND_ROWS)
    band:Draw(view)
    return band, view
  end

  for _, season in ipairs({ "off", "lunar", "midsummer", "autumn", "winter" }) do
    for _, phase in ipairs({ "day", "night" }) do
      it(("allocates next to nothing per frame: %s, %s"):format(season, phase), function()
        local band, view = drawn(season, phase)
        local poses = {}
        for _, actor in ipairs(view.actors) do poses[actor.pose] = true end
        assert.same({ true, true, true }, { poses.fishing, poses.fighting, poses.resting })
        local used = bytesPerFrame(band, clock)
        assert.is_true(used <= BUDGET, ("%.0f bytes a frame"):format(used))
      end)
    end
  end

  local CrewCard = load().CrewCard
  local prizes = { CrewCard.GOLD, unpack(CrewCard.PRIZES) }
  for _, prize in ipairs(prizes) do
    it("allocates next to nothing per frame with a prize: " .. prize, function()
      local core = clients[1].core
      core:forceSeason("off")
      core:forcePhase("night")
      core:forcePrize(prize)
      local view = core:camp(300)
      core:forcePrize("auto")
      local band = ns.CampScene.new(widget(), {})
      band:Fit(view.columns, ns.CampScene.BAND_ROWS)
      band:Draw(view)
      local used = bytesPerFrame(band, clock)
      assert.is_true(used <= BUDGET, ("%.0f bytes a frame"):format(used))
    end)
  end

  it("allocates next to nothing per frame with name tags, as in the BFF window", function()
    local band = drawn("winter", "night", true)
    local used = bytesPerFrame(band, clock)
    assert.is_true(used <= BUDGET, ("%.0f bytes a frame"):format(used))
  end)

  it("allocates next to nothing per frame while Members ding, hop and are welcomed", function()
    local band, view = drawn("off", "night")
    local onUpdate = band.OnUpdate
    local used = 0
    for round = 1, 3 do
      for _, actor in ipairs(view.actors) do
        band:Animate(round == 1 and "ding" or "welcome", actor.memberId)
        band:Hop(actor.memberId)
      end
      onUpdate(band)
      used = used + bytesPerFrame(band, clock)
    end
    assert.is_true(used / 3 <= BUDGET, ("%.0f bytes a frame"):format(used / 3))
  end)
end)
