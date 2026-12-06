local load = require("tests.load")

local SMALLFISH = 6291
local FPS = 6
local FRAMES = 6 * 70
local BUDGET = 64

local function noop() end
local function zero() return 0 end

local GETTERS = {
  GetEffectiveScale = function() return 1 end,
  GetWidth = function() return 300 end,
  GetHeight = function() return 80 end,
  GetUnboundedStringWidth = function() return 30 end,
  GetStringWidth = function() return 30 end,
  GetStringHeight = function() return 10 end,
  GetFont = function() return "font", 10, "" end,
  GetFrameLevel = function() return 1 end,
  IsShown = function() return true end,
}

local function uiEnv(clock)
  local widget
  local methods = {}
  local meta = {
    __call = function() return widget() end,
    __index = function(_, key)
      local method = methods[key]
      if method == nil then
        method = GETTERS[key] or ((key:match("^Get") or key:match("^Is")) and zero) or noop
        methods[key] = method
      end
      return method
    end,
  }
  function widget()
    local w = setmetatable({}, meta)
    w.CreateTexture = function() return widget() end
    w.CreateFontString = function() return widget() end
    w.SetScript = function(self, name, fn) self[name] = fn end
    return w
  end
  local color = { r = 1, g = 1, b = 1, colorStr = "ffffffff", GetRGB = function() return 1, 1, 1 end }
  local env = setmetatable({
    CreateFrame = function() return widget() end,
    GetTime = function() return clock.now end,
    GetLocale = function() return "enUS" end,
    UnitFactionGroup = function() return "Alliance" end,
    RAID_CLASS_COLORS = setmetatable({}, { __index = function() return color end }),
    PixelUtil = { GetPixelToUIUnitFactor = function() return 1 end },
  }, {
    __index = function(env, key)
      local value = _G[key]
      if value ~= nil then return value end
      if not key:match("^%u") then return nil end
      value = widget()
      rawset(env, key, value)
      return value
    end,
  })
  env._G = env
  return env, widget
end

local function loadScene(ns, env)
  for _, path in ipairs({ "UI/Skin.lua", "UI/CampSheet.lua", "UI/CampCave.lua", "UI/CampScene.lua" }) do
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk("BFF", ns)
  end
end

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
