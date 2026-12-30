local _, ns = ...

local Statistics = {}
ns.Statistics = Statistics

local NEVER = "--"
local SETTLE = 1
local AFTER_LOGIN = 5

local ready = false

-- WoW: GetStatistic gives text: a number, "--" when it never happened, or money with coin textures.
local function valueOf(id)
  local ok, value = pcall(GetStatistic, id)
  if not ok or (issecretvalue and issecretvalue(value)) or type(value) ~= "string" then return nil end
  if value == NEVER then return 0 end
  return tonumber(value) or value
end

function Statistics.read(ids)
  if not ready or not GetStatistic then return nil end
  local values = {}
  for _, id in ipairs(ids) do values[id] = valueOf(id) end
  return values
end

function Statistics.start(core)
  if not GetStatistic then return end
  local due = false
  local function readSoon(delay)
    if due then return end
    due = true
    C_Timer.After(delay, function()
      due, ready = false, true
      core:statisticsChanged()
    end)
  end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("CRITERIA_UPDATE")
  frame:RegisterEvent("PLAYER_REGEN_ENABLED")
  frame:SetScript("OnEvent", function() readSoon(SETTLE) end)
  readSoon(AFTER_LOGIN)
end
