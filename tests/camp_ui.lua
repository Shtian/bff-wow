local CampUi = {}

local function zero() return 0 end
local function noop() end

CampUi.GETTERS = {
  GetEffectiveScale = function() return 1 end,
  GetWidth = function() return 300 end,
  GetHeight = function() return 80 end,
  GetUnboundedStringWidth = function() return 30 end,
  GetStringWidth = function() return 30 end,
  GetStringHeight = function() return 10 end,
  GetFont = function() return "font", 10, "" end,
  GetFrameLevel = function() return 1 end,
  IsShown = function(self) return rawget(self, "shown") ~= false end,
}

function CampUi.methods(own)
  local methods = own or {}
  return {
    __index = function(_, key)
      local method = methods[key]
      if method == nil then
        method = CampUi.GETTERS[key] or ((key:match("^Get") or key:match("^Is")) and zero) or noop
        methods[key] = method
      end
      return method
    end,
  }
end

function CampUi.env(clock, widget)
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
  return env
end

function CampUi.loadScene(ns, env)
  for _, path in ipairs({ "UI/Skin.lua", "UI/CampSheet.lua", "UI/CampCave.lua", "UI/CampPrizes.lua",
    "UI/CampScene.lua" }) do
    local chunk = assert(loadfile(path))
    setfenv(chunk, env)
    chunk("BFF", ns)
  end
end

return CampUi
