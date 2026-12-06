local _, ns = ...

local MemProbe = {}
ns.MemProbe = MemProbe

local SECONDS = 30
local SHOWN = 20
local SKIPPED = { MemProbe = true, Sim = true, FakeNet = true }
local LIBRARIES = {
  "LibDeflate", "LibSerialize", "AceComm-3.0", "CallbackHandler-1.0", "HereBeDragons-2.0", "HereBeDragons-Pins-2.0",
  "LibDBIcon-1.0", "LibDataBroker-1.1",
}

local count = collectgarbage
local wrapped = {}
local own, calls = {}, {}
local childAt = {}
local depth = 0
local running = false

local function finish(label, start, ok, ...)
  local total = count("count") - start
  local d = depth
  own[label] = (own[label] or 0) + total - childAt[d]
  calls[label] = (calls[label] or 0) + 1
  depth = d - 1
  if depth > 0 then childAt[depth] = childAt[depth] + total end
  if not ok then error((...), 0) end
  return ...
end

local function wrap(holder, key, label)
  local original = holder[key]
  wrapped[#wrapped + 1] = { holder, key, original }
  holder[key] = function(...)
    depth = depth + 1
    childAt[depth] = 0
    return finish(label, count("count"), pcall(original, ...))
  end
end

local function wrapTable(holder, prefix, seen, level)
  if seen[holder] then return end
  seen[holder] = true
  for key, value in pairs(holder) do
    if type(key) == "string" and not key:find("^__") then
      if type(value) == "function" then
        wrap(holder, key, prefix .. "." .. key)
      elseif type(value) == "table" and level < 2 then
        wrapTable(value, prefix .. "." .. key, seen, level + 1)
      end
    end
  end
end

local function install()
  local seen = {}
  for name, module in pairs(ns) do
    if type(name) == "string" and name:find("^%u") and type(module) == "table" and not SKIPPED[name] then
      wrapTable(module, name, seen, 1)
    end
  end
  for _, name in ipairs(LIBRARIES) do
    local library = LibStub and LibStub(name, true)
    if library then wrapTable(library, "lib:" .. name, seen, 2) end
  end
  if ChatThrottleLib then wrapTable(ChatThrottleLib, "lib:ChatThrottleLib", seen, 2) end
end

local function uninstall()
  for i = #wrapped, 1, -1 do
    local entry = wrapped[i]
    entry[1][entry[2]] = entry[3]
  end
  wrapped = {}
end

local function addonMemory()
  local update = UpdateAddOnMemoryUsage or (C_AddOns and C_AddOns.UpdateAddOnMemoryUsage)
  local read = GetAddOnMemoryUsage or (C_AddOns and C_AddOns.GetAddOnMemoryUsage)
  if not (update and read) then return nil end
  update()
  return read("BFF")
end

local function report(seconds, bffTotal, allTotal, stopped)
  local rows, attributed = {}, 0
  for label, kb in pairs(own) do
    rows[#rows + 1] = { label = label, kb = kb, calls = calls[label] }
    attributed = attributed + kb
  end
  table.sort(rows, function(a, b) return a.kb > b.kb end)
  print(("BFF mem: %d s, GC %s. All Lua %.1f KB/s, BFF %s KB/s, wrapped functions %.1f KB/s."):format(
    seconds, stopped and "stopped" or "running (numbers are rough)", allTotal / seconds,
    bffTotal and ("%.1f"):format(bffTotal / seconds) or "?", attributed / seconds))
  for i = 1, math.min(SHOWN, #rows) do
    local row = rows[i]
    print(("  %6.1f KB/s  %6.1f calls/s  %s"):format(row.kb / seconds, row.calls / seconds, row.label))
  end
end

function MemProbe.run(seconds)
  if running then return print("BFF mem: already sampling.") end
  seconds = tonumber(seconds) or SECONDS
  running = true
  own, calls, depth = {}, {}, 0
  install()
  local stopped = pcall(collectgarbage, "stop")
  local bffBefore, allBefore = addonMemory(), count("count")
  print(("BFF mem: sampling for %d s. Leave the game as it is."):format(seconds))
  C_Timer.After(seconds, function()
    local bffAfter, allAfter = addonMemory(), count("count")
    uninstall()
    if stopped then collectgarbage("restart") end
    running = false
    report(seconds, bffBefore and bffAfter and bffAfter - bffBefore, allAfter - allBefore, stopped)
  end)
end
