local _, ns = ...

local MemProbe = {}
ns.MemProbe = MemProbe

MemProbe.SECONDS = 30
MemProbe.MIN_SECONDS = 5
MemProbe.MAX_SECONDS = 300
MemProbe.ROWS = 120
MemProbe.SKIPPED = { MemProbe = true, StatsWatch = true, Sim = true, FakeNet = true, Console = true }
MemProbe.LIBRARIES = {
  "LibDeflate", "LibSerialize", "CallbackHandler-1.0", "HereBeDragons-2.0", "HereBeDragons-Pins-2.0",
  "LibDBIcon-1.0", "LibDataBroker-1.1", "ChatThrottleLib",
}
MemProbe.SHORTEST = 1
MemProbe.SMALLEST = 0.05

local WIDTH = 760
local HEIGHT = 520
local INTRO = "Press Ctrl+C to copy the whole report, then paste it to whoever asked for it."

local Sampler = {}
Sampler.__index = Sampler

function MemProbe.sampler(count)
  return setmetatable({
    count = count, wrapped = {}, stats = {}, childAt = {}, collectedAt = {}, frames = {}, depth = 0, seen = {},
  }, Sampler)
end

local function statFor(sampler, label)
  local stat = sampler.stats[label]
  if not stat then
    stat = { label = label, own = 0, total = 0, calls = 0, dropped = 0 }
    sampler.stats[label] = stat
  end
  return stat
end

local function outermost(sampler, stat, d)
  local frames = sampler.frames
  for i = 1, d - 1 do
    if frames[i] == stat then return false end
  end
  return true
end

local function tally(sampler, stat, total, d)
  stat.own = stat.own + total - sampler.childAt[d]
  stat.calls = stat.calls + 1
  if outermost(sampler, stat, d) then stat.total = stat.total + total end
  if d > 1 then sampler.childAt[d - 1] = sampler.childAt[d - 1] + total end
end

local function drop(sampler, stat, d)
  stat.dropped = stat.dropped + 1
  if d > 1 then sampler.collectedAt[d - 1] = true end
end

local function finish(sampler, stat, start, d, ...)
  local total = sampler.count() - start
  if total < 0 or sampler.collectedAt[d] then
    drop(sampler, stat, d)
  else
    tally(sampler, stat, total, d)
  end
  sampler.frames[d] = nil
  sampler.depth = d - 1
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
    sampler.collectedAt[d] = false
    sampler.frames[d] = stat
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

function Sampler:resync()
  for i = self.depth, 1, -1 do self.frames[i] = nil end
  self.depth = 0
end

function Sampler:unwrap()
  for i = #self.wrapped, 1, -1 do
    local entry = self.wrapped[i]
    entry[1][entry[2]] = entry[3]
  end
  self.wrapped = {}
end

local function mostFirst(a, b)
  if a.own ~= b.own then return a.own > b.own end
  return a.label < b.label
end

function Sampler:rows()
  local rows = {}
  for _, stat in pairs(self.stats) do
    if stat.calls + stat.dropped > 0 then rows[#rows + 1] = stat end
  end
  table.sort(rows, mostFirst)
  return rows
end

local HeapWatch = {}
HeapWatch.__index = HeapWatch

function MemProbe.heapWatch(count)
  return setmetatable({ count = count, last = count(), grown = 0, freed = 0, collections = 0 }, HeapWatch)
end

function HeapWatch:frame()
  local now = self.count()
  if now < self.last then
    self.freed = self.freed + self.last - now
    self.collections = self.collections + 1
  else
    self.grown = self.grown + now - self.last
  end
  self.last = now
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
      entry = { label = name, own = 0, calls = 0 }
      modules[name] = entry
      list[#list + 1] = entry
    end
    entry.own = entry.own + row.own
    entry.calls = entry.calls + row.calls
  end
  table.sort(list, mostFirst)
  return list
end

local function rate(value, seconds)
  return ("%.1f"):format(value / math.max(seconds, MemProbe.SHORTEST))
end

local function setupLine(setup)
  local parts = {}
  for _, field in ipairs(setup) do parts[#parts + 1] = field[1] .. " " .. tostring(field[2]) end
  return table.concat(parts, " · ")
end

local function setupChanges(before, after)
  local later = {}
  for _, field in ipairs(after) do later[field[1]] = tostring(field[2]) end
  local changes = {}
  for _, field in ipairs(before) do
    local was, now = tostring(field[2]), later[field[1]]
    if now and now ~= was then changes[#changes + 1] = ("%s %s -> %s"):format(field[1], was, now) end
  end
  return changes
end

local function dropShare(rows)
  local calls, dropped = 0, 0
  for _, row in ipairs(rows) do
    calls = calls + row.calls
    dropped = dropped + row.dropped
  end
  return dropped, dropped * 100 / math.max(calls + dropped, 1)
end

local function gcLine(result, exact)
  if exact then return "GC stopped (exact)" end
  if result.gcStopped then
    return ("GC stopped, but it still ran: the heap shrank in %d frames, %.0f KB freed"):format(
      result.collections, result.freed)
  end
  return "GC running"
end

function MemProbe.format(result)
  local seconds = result.seconds
  local rows = result.rows
  local exact = result.gcStopped and result.collections == 0
  local wrapped = 0
  for _, row in ipairs(rows) do wrapped = wrapped + row.own end
  local dropped, droppedShare = dropShare(rows)
  local lines = {
    "BFF memory profile · " .. result.when,
    result.build,
    ("Sampled %.1f s · %s"):format(seconds, gcLine(result, exact)),
    "Setup: " .. setupLine(result.before),
  }
  local changes = setupChanges(result.before, result.after or result.before)
  if #changes > 0 then lines[#lines + 1] = "Changed during the sample: " .. table.concat(changes, " · ") end
  if result.simRunning then
    lines[#lines + 1] = "Warning: the sim was running. Its simulated Members run the same functions, so every number includes them."
  end
  if exact then
    lines[#lines + 1] = "The GC was stopped for every addon during the sample, so all Lua is exact too."
  else
    lines[#lines + 1] = ("Rough: %d calls (%.1f%%) had a GC step inside them and are left out. Other rows are lower bounds."):format(
      dropped, droppedShare)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Allocated, KB/s:"
  if exact then
    lines[#lines + 1] = ("  all Lua            %8s"):format(rate(result.allLua, seconds))
  else
    lines[#lines + 1] = ("  all Lua, at least  %8s   growth between frames; frames the GC shrank count as 0"):format(
      rate(result.grown, seconds))
  end
  if exact and result.addon then
    lines[#lines + 1] = ("  BFF                %8s   charged to BFF's files, its bundled libraries too"):format(
      rate(result.addon, seconds))
  end
  lines[#lines + 1] = ("  wrapped functions  %8s"):format(rate(wrapped, seconds))
  if exact and result.addon then
    lines[#lines + 1] = ("  BFF not wrapped    %8s   frame scripts (OnUpdate, OnEvent), timers and local functions called from them"):format(
      rate(result.addon - wrapped, seconds))
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "By module, self KB/s · calls/s:"
  for _, entry in ipairs(byModule(rows)) do
    lines[#lines + 1] = ("  %8s %9s  %s"):format(rate(entry.own, seconds), rate(entry.calls, seconds), entry.label)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "By function, self KB/s · incl KB/s · calls/s · self B/call · calls left out:"
  local shown = 0
  local most = math.min(#rows, result.maxRows or MemProbe.ROWS)
  while shown < most and rows[shown + 1].own / math.max(seconds, MemProbe.SHORTEST) >= MemProbe.SMALLEST do
    shown = shown + 1
  end
  for i = 1, shown do
    local row = rows[i]
    lines[#lines + 1] = ("  %8s %8s %9s %8d %6d  %s"):format(rate(row.own, seconds), rate(row.total, seconds),
      rate(row.calls, seconds), math.floor(row.own * 1024 / math.max(row.calls, 1) + 0.5), row.dropped, row.label)
  end
  if #rows > shown then
    local rest = 0
    for i = shown + 1, #rows do rest = rest + rows[i].own end
    lines[#lines + 1] = ("  %8s  in %d more functions, each under %.2f KB/s or past the first %d"):format(
      rate(rest, seconds), #rows - shown, MemProbe.SMALLEST, most)
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "self: allocated in the function's own body, including local helpers and game API calls it makes."
  lines[#lines + 1] = "incl: self plus the wrapped functions it calls. lib: rows count calls from every addon using that library copy."
  lines[#lines + 1] = "Not seen: functions saved in locals or as callbacks before the sample (they run unwrapped), and frame scripts."
  return table.concat(lines, "\n")
end

local function shown(name)
  local frame = _G[name]
  return frame ~= nil and frame:IsShown() or false
end

local function yesNo(value)
  return value and "yes" or "no"
end

local function simRunning()
  return ns.Sim ~= nil and ns.Sim.isRunning()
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
    { "sim", simRunning() and ("running, %d members"):format(#ns.Sim.members()) or "off" },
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

local function show()
  if not last then return print("BFF mem: no report yet. /bffdev mem [seconds] takes one.") end
  window = window or ns.Skin.copyWindow("BFFMemProbe", WIDTH, HEIGHT, "BFF memory profile", INTRO)
  window:ShowText(last)
end

local function finishRun()
  local run = running
  running = nil
  run.timer:Cancel()
  run.driver:SetScript("OnUpdate", nil)
  run.heap:frame()
  local addonAfter, allAfter = addonMemory(), collectgarbage("count")
  local seconds = GetTime() - run.started
  run.sampler:unwrap()
  if run.gcStopped then collectgarbage("restart") end
  last = MemProbe.format({
    when = run.when,
    build = buildLine(),
    seconds = seconds,
    gcStopped = run.gcStopped,
    collections = run.heap.collections,
    grown = run.heap.grown,
    freed = run.heap.freed,
    simRunning = run.simRunning or simRunning(),
    before = run.before,
    after = setup(),
    allLua = allAfter - run.allBefore,
    addon = addonAfter - run.addonBefore,
    rows = run.sampler:rows(),
  })
  print("BFF mem: done. Copy the report from the window; /bffdev mem show opens it again.")
  show()
end

local function heapCount()
  return collectgarbage("count")
end

local function wrapAll(sampler)
  sampler:wrapModules(ns)
  for _, name in ipairs(MemProbe.LIBRARIES) do
    local library = LibStub(name, true) or _G[name]
    if type(library) == "table" then sampler:wrapTable(library, "lib:" .. name, 1) end
  end
end

local function begin(seconds, run)
  wrapAll(run.sampler)
  pcall(collectgarbage, "collect")
  run.gcStopped = pcall(collectgarbage, "stop")
  run.started = GetTime()
  run.addonBefore = addonMemory()
  run.allBefore = collectgarbage("count")
  run.heap = MemProbe.heapWatch(heapCount)
  run.driver = run.driver or CreateFrame("Frame")
  run.driver:SetScript("OnUpdate", function()
    run.sampler:resync()
    if run.gcStopped then collectgarbage("stop") end
    run.heap:frame()
  end)
  run.timer = C_Timer.NewTimer(seconds, finishRun)
end

local function start(seconds)
  if running then return print("BFF mem: already sampling. /bffdev mem stop ends it now.") end
  seconds = math.max(MemProbe.MIN_SECONDS, math.min(MemProbe.MAX_SECONDS, seconds or MemProbe.SECONDS))
  local run = {
    sampler = MemProbe.sampler(heapCount),
    when = date("%Y-%m-%d %H:%M:%S"),
    before = setup(),
    simRunning = simRunning(),
  }
  local ok, problem = pcall(begin, seconds, run)
  if not ok then
    run.sampler:unwrap()
    collectgarbage("restart")
    if run.driver then run.driver:SetScript("OnUpdate", nil) end
    return print("BFF mem: couldn't start: " .. tostring(problem))
  end
  running = run
  print(("BFF mem: sampling for %d s after a full collection, with the GC stopped for every addon. Play as usual; /bffdev mem stop ends it early.")
    :format(seconds))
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
