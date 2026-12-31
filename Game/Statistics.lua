local _, ns = ...

local Statistics = {}
ns.Statistics = Statistics

local NEVER = "--"
local SETTLE = 1
local AFTER_LOGIN = 5

local ELITES = { elite = true, rareelite = true, worldboss = true }

local ready = false
local moment

local function ask(name, ...)
  local fn = _G[name]
  if not fn then return nil end
  local ok, value = pcall(fn, ...)
  if not ok or (issecretvalue and issecretvalue(value)) then return nil end
  return value
end

local function targetNow()
  if not ask("UnitExists", "target") or ask("UnitPlayerControlled", "target") ~= false then return nil end
  if ask("UnitIsDead", "target") then return ask("UnitIsTapDenied", "target") == false and "kill" or nil end
  local isFoe = ask("UnitCanAttack", "player", "target")
  return isFoe and ELITES[ask("UnitClassification", "target") or ""] and "elite" or nil
end

local function momentNow()
  local _, instanceType = GetInstanceInfo()
  if issecretvalue and issecretvalue(instanceType) then instanceType = nil end
  return { target = targetNow(), instanceType = instanceType }
end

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
      local seen = moment
      due, ready, moment = false, true, nil
      core:statisticsChanged(seen)
    end)
  end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("CRITERIA_UPDATE")
  frame:RegisterEvent("PLAYER_REGEN_ENABLED")
  frame:SetScript("OnEvent", function(_, event)
    if event == "CRITERIA_UPDATE" then moment = momentNow() end
    readSoon(SETTLE)
  end)
  readSoon(AFTER_LOGIN)
end
