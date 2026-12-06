local _, ns = ...

local MemProbe = {}
ns.MemProbe = MemProbe

MemProbe.SECONDS = 30
MemProbe.MIN_SECONDS = 5
MemProbe.MAX_SECONDS = 300
MemProbe.ROWS = 120
MemProbe.SKIPPED = { MemProbe = true, Sim = true, FakeNet = true, Console = true }
MemProbe.LIBRARIES = {
  "LibDeflate", "LibSerialize", "AceComm-3.0", "CallbackHandler-1.0", "HereBeDragons-2.0", "HereBeDragons-Pins-2.0",
  "LibDBIcon-1.0", "LibDataBroker-1.1",
}

local WIDTH = 760
local HEIGHT = 520
local INSET = 14
local INTRO = "Press Ctrl+C to copy the whole report, then paste it to whoever asked for it."

local Sampler = {}
Sampler.__index = Sampler

function MemProbe.sampler(count)
  return setmetatable({ count = count, wrapped = {}, stats = {}, childAt = {}, depth = 0, seen = {} }, Sampler)
end

local function statFor(sampler, label)
  local stat = sampler.stats[label]
  if not stat then
    stat = { label = label, own = 0, total = 0, calls = 0 }
    sampler.stats[label] = stat
  end
  return stat
end

local function finish(sampler, stat, start, d, ...)
  local total = sampler.count() - start
  stat.own = stat.own + total - sampler.childAt[d]
  stat.calls = stat.calls + 1
  if stat.outer == d then
    stat.total = stat.total + total
    stat.outer = nil
  end
  sampler.depth = d - 1
  if d > 1 then sampler.childAt[d - 1] = sampler.childAt[d - 1] + total end
  return ...
end

local function wrap(sampler, holder, key, label)
  local original = holder[key]
  local stat = statFor(sampler, label)
  sampler.wrapped[#sampler.wrapped + 1] = { holder, key, original }
  holder[key] = function(...)
    local d = sampler.depth + 1
    sampler.depth = d
    sampler.childAt[d] = 0
    if not stat.outer or stat.outer >= d then stat.outer = d end
    return finish(sampler, stat, sampler.count(), d, original(...))
  end
end

function Sampler:wrapTable(holder, prefix, levels)
  if self.seen[holder] then return end
  self.seen[holder] = true
  for key, value in pairs(holder) do
    if type(key) == "string" and not key:find("^__") then
      if type(value) == "function" then
        wrap(self, holder, key, prefix .. "." .. key)
      elseif type(value) == "table" and levels > 1 then
        self:wrapTable(value, prefix .. "." .. key, levels - 1)
      end
    end
  end
end

function Sampler:wrapModules(modules)
  local names = {}
  for name, module in pairs(modules) do
    if type(name) == "string" and name:find("^%u") and type(module) == "table" and not MemProbe.SKIPPED[name] then
      names[#names + 1] = name
    end
  end
  table.sort(names)
  for _, name in ipairs(names) do self:wrapTable(modules[name], name, 2) end
end

function Sampler:unwrap()
  for i = #self.wrapped, 1, -1 do
    local entry = self.wrapped[i]
    entry[1][entry[2]] = entry[3]
  end
  self.wrapped = {}
end

function Sampler:rows()
  local rows = {}
  for _, stat in pairs(self.stats) do
    if stat.calls > 0 then rows[#rows + 1] = stat end
  end
  table.sort(rows, function(a, b)
    if a.own ~= b.own then return a.own > b.own end
    return a.label < b.label
  end)
  return rows
end

local function moduleOf(label)
  return label:match("^([^.]+)")
end

local function byModule(rows)
  local modules, list = {}, {}
  for _, row in ipairs(rows) do
    local name = moduleOf(row.label)
    local entry = modules[name]
    if not entry then
      entry = { name = name, own = 0, calls = 0 }
      modules[name] = entry
      list[#list + 1] = entry
    end
    entry.own = entry.own + row.own
    entry.calls = entry.calls + row.calls
  end
  table.sort(list, function(a, b)
    if a.own ~= b.own then return a.own > b.own end
    return a.name < b.name
  end)
  return list
end

local function perSecond(value, seconds)
  return value / seconds
end

local function rate(value, seconds)
  return ("%.1f"):format(perSecond(value, seconds))
end

local function setupLine(setup)
  local parts = {}
  for _, field in ipairs(setup) do parts[#parts + 1] = field[1] .. " " .. tostring(field[2]) end
  return table.concat(parts, " · ")
end

local function setupChanges(before, after)
  local changes = {}
  for i, field in ipairs(before) do
    local later = after[i]
    if later and tostring(later[2]) ~= tostring(field[2]) then
      changes[#changes + 1] = ("%s %s -> %s"):format(field[1], tostring(field[2]), tostring(later[2]))
    end
  end
  return changes
end

function MemProbe.format(result)
  local seconds = result.seconds
  local rows = result.rows
  local wrapped = 0
  for _, row in ipairs(rows) do wrapped = wrapped + row.own end
  local lines = {
    "BFF memory profile · " .. result.when,
    result.build,
    ("Sampled %.1f s · GC %s"):format(seconds, result.gcStopped and "stopped (exact)" or "running (rough: GC steps make deltas noisy)"),
    "Setup: " .. setupLine(result.before),
  }
  local changes = setupChanges(result.before, result.after or result.before)
  if #changes > 0 then lines[#lines + 1] = "Changed during the sample: " .. table.concat(changes, " · ") end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Allocated, KB/s:"
  lines[#lines + 1] = ("  all Lua            %8s"):format(rate(result.allLua, seconds))
  if result.addon then
    lines[#lines + 1] = ("  BFF                %8s   charged to BFF's files, its bundled libraries too"):format(
      rate(result.addon, seconds))
  end
  lines[#lines + 1] = ("  wrapped functions  %8s"):format(rate(wrapped, seconds))
  if result.addon then
    lines[#lines + 1] = ("  BFF not wrapped    %8s   frame scripts (OnUpdate, OnEvent), timers and local functions called from them"):format(
      rate(result.addon - wrapped, seconds))
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "By module, self KB/s · calls/s:"
  for _, entry in ipairs(byModule(rows)) do
    lines[#lines + 1] = ("  %8s %9s  %s"):format(rate(entry.own, seconds), rate(entry.calls, seconds), entry.name)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "By function, self KB/s · incl KB/s · calls/s · self B/call:"
  local shown = math.min(#rows, result.maxRows or MemProbe.ROWS)
  for i = 1, shown do
    local row = rows[i]
    lines[#lines + 1] = ("  %8s %8s %9s %8d  %s"):format(rate(row.own, seconds), rate(row.total, seconds),
      rate(row.calls, seconds), math.floor(row.own * 1024 / row.calls + 0.5), row.label)
  end
  if #rows > shown then
    local rest = 0
    for i = shown + 1, #rows do rest = rest + rows[i].own end
    lines[#lines + 1] = ("  %8s  in %d more functions"):format(rate(rest, seconds), #rows - shown)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "self: allocated in the function's own body, including local helpers and game API calls it makes."
  lines[#lines + 1] = "incl: self plus the wrapped functions it calls. lib: rows count calls from every addon using that library copy."
  return table.concat(lines, "\n")
end

local function shown(name)
  local frame = _G[name]
  return frame ~= nil and frame:IsShown() or false
end

local function yesNo(value)
  return value and "yes" or "no"
end

local function setup()
  local core = ns.core
  local crew = core:crew()
  local counts = crew and core:rosterCounts()
  local _, instance = IsInInstance()
  return {
    { "Crew", yesNo(crew) },
    { "Members", counts and counts.members or 0 },
    { "online", counts and counts.online or 0 },
    { "sim", ns.Sim and ns.Sim.isRunning() and ("running, %d members"):format(#ns.Sim.members()) or "off" },
    { "Pocket Camp", core:pocketCamp() and "shown" or "hidden" },
    { "panel", shown("BFFPanel") and "shown" or "hidden" },
    { "dev console", shown("BFFDevConsole") and "shown" or "hidden" },
    { "world map", WorldMapFrame and WorldMapFrame:IsShown() and "shown" or "hidden" },
    { "instance", instance or "none" },
    { "combat", yesNo(InCombatLockdown()) },
    { "fps", math.floor(GetFramerate() + 0.5) },
  }
end

local function addonMemory()
  UpdateAddOnMemoryUsage()
  return GetAddOnMemoryUsage("BFF")
end

local function buildLine()
  local gameVersion, build, _, interface = GetBuildInfo()
  return ("BFF %s · game %s (build %s) · interface %s"):format(
    tostring(ns.VERSION), tostring(gameVersion), tostring(build), tostring(interface))
end

local window
local last
local running

local function createWindow()
  local Skin = ns.Skin
  window = Skin.window("BFFMemProbe", WIDTH, "BFF memory profile")
  window:SetHeight(HEIGHT)
  window:SetPoint("CENTER")

  local intro = Skin.label(window, "small", Skin.MUTED)
  intro:SetPoint("TOPLEFT", INSET, -Skin.HEADER_HEIGHT - 10)
  intro:SetPoint("RIGHT", -INSET, 0)
  intro:SetJustifyH("LEFT")
  intro:SetText(INTRO)

  local close = Skin.button(window, CLOSE, function() window:Hide() end, true)
  close:SetPoint("BOTTOMRIGHT", -INSET, INSET)

  window.plate = Skin.copyBox(window)
  window.plate:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -10)
  window.plate:SetPoint("RIGHT", -INSET, 0)
  window.plate:SetPoint("BOTTOM", close, "TOP", 0, 10)
end

local function show()
  if not last then return print("BFF mem: no report yet. /bffdev mem [seconds] takes one.") end
  if not window then createWindow() end
  window:Show()
  window.plate:ShowText(last)
end

local function finishRun()
  local run = running
  running = nil
  run.timer:Cancel()
  local addonAfter, allAfter = addonMemory(), collectgarbage("count")
  local seconds = GetTime() - run.started
  run.sampler:unwrap()
  if run.gcStopped then collectgarbage("restart") end
  last = MemProbe.format({
    when = run.when,
    build = buildLine(),
    seconds = seconds,
    gcStopped = run.gcStopped,
    before = run.before,
    after = setup(),
    allLua = allAfter - run.allBefore,
    addon = addonAfter - run.addonBefore,
    rows = run.sampler:rows(),
  })
  print("BFF mem: done. Copy the report from the window; /bffdev mem show opens it again.")
  show()
end

local function start(seconds)
  if running then return print("BFF mem: already sampling. /bffdev mem stop ends it now.") end
  seconds = math.max(MemProbe.MIN_SECONDS, math.min(MemProbe.MAX_SECONDS, seconds or MemProbe.SECONDS))
  local before = setup()
  local sampler = MemProbe.sampler(function() return collectgarbage("count") end)
  sampler:wrapModules(ns)
  for _, name in ipairs(MemProbe.LIBRARIES) do
    local library = LibStub(name, true)
    if library then sampler:wrapTable(library, "lib:" .. name, 1) end
  end
  if ChatThrottleLib then sampler:wrapTable(ChatThrottleLib, "lib:ChatThrottleLib", 1) end
  local gcStopped = pcall(collectgarbage, "stop")
  running = {
    sampler = sampler,
    when = date("%Y-%m-%d %H:%M:%S"),
    before = before,
    gcStopped = gcStopped,
    started = GetTime(),
    addonBefore = addonMemory(),
    allBefore = collectgarbage("count"),
  }
  running.timer = C_Timer.NewTimer(seconds, finishRun)
  print(("BFF mem: sampling for %d s. Play as usual; /bffdev mem stop ends it early."):format(seconds))
end

function MemProbe.command(input)
  local word = (input or ""):match("^%s*(%S*)")
  if word == "show" then return show() end
  if word == "stop" then
    if not running then return print("BFF mem: not sampling.") end
    return finishRun()
  end
  if word ~= "" and not tonumber(word) then
    return print("BFF mem: /bffdev mem [seconds] · /bffdev mem stop · /bffdev mem show")
  end
  start(tonumber(word))
end
