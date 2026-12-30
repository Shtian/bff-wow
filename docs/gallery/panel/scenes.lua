local here = arg[0]:match("^(.*)/[^/]+$")
local out = arg[1]
package.path = here .. "/?.lua;" .. here .. "/build/?.lua;" .. package.path
math.randomseed(7)

local Wow = require("wow")
local Api = require("api")
local Icons = require("icons")
Api.install(nil)
local SCENERY_W = 1920
local TO_UI = Wow.SCREEN_W / SCENERY_W
Wow.serverTime = os.time({ year = 2026, month = 11, day = 27, hour = 20, min = 30 })

local function loadFile(path, ...)
  local chunk = assert(loadfile(path))
  return chunk(...)
end

for _, lib in ipairs({
  "Libs/LibStub/LibStub.lua",
  "Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua",
  "Libs/LibSerialize/LibSerialize.lua",
  "Libs/LibDeflate/LibDeflate.lua",
  "Libs/LibDataBroker-1.1/LibDataBroker-1.1.lua",
}) do loadFile(lib) end

local function noop() end
local dbIcon = LibStub:NewLibrary("LibDBIcon-1.0", 1)
for _, name in ipairs({ "Register", "Show", "Hide", "Refresh", "Lock", "Unlock" }) do dbIcon[name] = noop end
function dbIcon.GetMinimapButton() return nil end
function dbIcon.IsRegistered() return true end
local pins = LibStub:NewLibrary("HereBeDragons-Pins-2.0", 1)
for _, name in ipairs({ "AddWorldMapIconMap", "RemoveWorldMapIcon", "RemoveAllWorldMapIcons", "AddMinimapIconMap",
  "RemoveMinimapIcon", "RemoveAllMinimapIcons", "SetMinimapObject" }) do pins[name] = noop end
local hbd = LibStub:NewLibrary("HereBeDragons-2.0", 1)
function hbd.GetPlayerZonePosition() return 0.5, 0.5, Api.player.mapId end
function hbd.GetWorldCoordinatesFromZone() return 0, 0, 0 end
function hbd.GetZoneCoordinatesFromWorld() return 0.5, 0.5 end
hbd.RegisterCallback = noop

local ns = {}
for line in io.lines("BFF.toc") do
  local path = line:match("^%s*([%w/_%-]+%.lua)%s*$")
  if path and not path:match("^Libs/") then loadFile(path, "BFF", ns) end
end

local recorded = { away = nil, toasts = {} }
local showAway, showToast = ns.Away.show, ns.Toasts.show
function ns.Away.show(summary)
  if not recorded.away or (summary.count or 0) >= (recorded.away.count or 0) then recorded.away = summary end
  return showAway(summary)
end
function ns.Toasts.show(entry)
  recorded.toasts[#recorded.toasts + 1] = entry
  return showToast(entry)
end

Wow.fire("ADDON_LOADED", "BFF")
Wow.fire("PLAYER_LOGIN")
_G.BFF_CharacterDB = { devSim = {} }
Wow.fire("PLAYER_ENTERING_WORLD", false, true)
Wow.advance(2 * 60)

local Sim = ns.Sim
local core = ns.core

local function reactTo(count, wanted)
  local done = 0
  for _, day in ipairs(core:feed().days) do
    for _, entry in ipairs(day.entries) do
      if done < count and entry.canReact and not entry.reacted and (not wanted or entry.reaction == wanted) then
        core:react(entry.key)
        done = done + 1
      end
    end
  end
end

local function claimFirst()
  for _, row in ipairs(core:spares().crew) do
    if row.canClaim then return core:claimSpare(row.ownerId, row.id) end
  end
end

local STORY = {
  function() core:setLook({ hat = "wizard", pet = "owl" }) end,
  function() Sim.away(core) end,
  function() Sim.act(1, "offer") end,
  function() Sim.act(2, "offer") end,
  function() Sim.clear(core, "dungeon") end,
  function() Sim.rare(core) end,
  function() Sim.act(1, "fish") end,
  function() Sim.act(2, "ding") end,
  function() Sim.act(1, "die") end,
  function() Sim.goal(core) end,
  function() Sim.act(2, "skill") end,
  function() reactTo(2, "cheer") end,
  function() reactTo(1, "respects") end,
  function() claimFirst() end,
}
for _, step in ipairs(STORY) do
  step()
  Wow.advance(40)
end
Wow.advance(6 * 60)

local function showOnly(keep)
  local kept = {}
  for _, frame in ipairs(keep) do kept[frame] = true end
  for _, frame in ipairs(Wow.frames) do
    if frame.__parent == UIParent and not kept[frame] and frame:IsShown() then frame:Hide() end
  end
end

local function unionBox(frames)
  local box
  for _, frame in ipairs(frames) do
    local b = Wow.boxOf(frame)
    if b then
      if box then
        local x2, y2 = math.max(box.x + box.w, b.x + b.w), math.max(box.y + box.h, b.y + b.h)
        box.x, box.y = math.min(box.x, b.x), math.min(box.y, b.y)
        box.w, box.h = x2 - box.x, y2 - box.y
      else
        box = { x = b.x, y = b.y, w = b.w, h = b.h }
      end
    end
  end
  return box
end

local function coverBox(cover)
  if not cover then return nil end
  return { x = cover[1] * TO_UI, y = cover[2] * TO_UI, w = cover[3] * TO_UI, h = cover[4] * TO_UI }
end


local function placePanel(place)
  local x, y, w, h = place[1], place[2], place[3], place[4]
  ns.core:setPanelPlace(w * TO_UI, h * TO_UI, x * TO_UI, Wow.SCREEN_H - y * TO_UI)
end

local PANEL_SPOT = { 602, 78, 895, 583 }

local function tab(id, name, scenery)
  return {
    id = id, scenery = scenery,
    setup = function()
      placePanel(PANEL_SPOT)
      ns.Panel.show(name)
    end,
  }
end

local function at(frame, x, y)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * TO_UI, Wow.SCREEN_H - y * TO_UI)
end

local function firstToast(kind)
  for _, entry in ipairs(recorded.toasts) do
    if entry.kind == kind then return entry end
  end
end

local function toastFrames()
  local list = {}
  for _, frame in ipairs(Wow.frames) do
    if frame.__parent == UIParent and frame:IsShown() and frame:GetFrameStrata() == "HIGH"
      and frame.react and frame.text then
      list[#list + 1] = frame
    end
  end
  return list
end

local function reactToFirst(summary, wanted)
  local seen = {}
  local function walk(node)
    if type(node) ~= "table" or seen[node] then return false end
    seen[node] = true
    local data = node[wanted]
    if type(data) == "table" and data.key and not data.reacted then
      data.reacted = core:react(data.key) and true or false
      return data.reacted
    end
    for _, child in pairs(node) do
      if walk(child) then return true end
    end
    return false
  end
  walk(summary)
end

local awayScene = {
  id = "away", scenery = "away.jpg", cover = { 740, 228, 440, 384 },
  setup = function()
    reactToFirst(recorded.away, "cheer")
    reactToFirst(recorded.away, "respects")
    ns.Away.show(recorded.away)
    at(_G.BFFAway, 960, 420)
  end,
  frames = function() return { _G.BFFAway } end,
}

local toastScene = {
  id = "toast", scenery = "toast.jpg", cover = { 810, 140, 300, 86 },
  setup = function()
    core:setToastPosition(960 * TO_UI, Wow.SCREEN_H - 160 * TO_UI)
    showToast(firstToast("ding"))
    showToast(firstToast("death"))
  end,
  frames = toastFrames,
}

local function centrePocketCamp(x, y)
  local frame = _G.BFFPocketCamp
  local usualWidth = ns.Core.CAMP_LAYOUT.pocketColumns * frame.band:Unit()
  core:setPocketCampPosition(x * TO_UI - usualWidth / 2, Wow.SCREEN_H - y * TO_UI - frame:GetHeight() / 2)
end

local pocketScene = {
  id = "pocket", scenery = "away.jpg", cover = { 95, 920, 255, 80 },
  setup = function()
    Sim.act(3, "online")
    Sim.act(4, "online")
    Wow.advance(5)
    Sim.act(1, "fish")
    for _ = 1, 3 do Sim.act(2, "doing") end
    Sim.act(3, "inside")
    core:setPocketCampScale(1.5)
    Wow.advance(3)
    centrePocketCamp(1480, 790)
    Wow.advance(1)
  end,
  frames = function() return { _G.BFFPocketCamp } end,
}

local SCENES = {
  awayScene,
  toastScene,
  tab("roster", "roster", "roster.jpg"),
  tab("camp", "roster", "camp.jpg"),
  tab("feed", "feed", "feed.jpg"),
  tab("goals", "trophies", "goals.jpg"),
  tab("spares", "spares", "spares.jpg"),
  tab("when", "playtimes", "when.jpg"),
  tab("professions", "professions", "professions.jpg"),
  tab("together", "dungeons", "together.jpg"),
  pocketScene,
}

local function panelFrame()
  local best
  for _, frame in ipairs(Wow.frames) do
    if frame.__name == "BFFPanel" then return frame end
    if frame.__parent == UIParent and frame:IsVisible() and frame.panelMain then best = frame end
  end
  return best
end

local function encode(v)
  local kind = type(v)
  if kind == "table" then
    local parts = {}
    if #v > 0 or next(v) == nil then
      for i, e in ipairs(v) do parts[i] = encode(e) end
      return "[" .. table.concat(parts, ",") .. "]"
    end
    for k, e in pairs(v) do
      parts[#parts + 1] = string.format("%q", tostring(k)) .. ":" .. encode(e)
    end
    return "{" .. table.concat(parts, ",") .. "}"
  elseif kind == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    if math.floor(v) == v then return tostring(v) end
    return string.format("%.3f", v)
  elseif kind == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c)
      if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" end
      return string.format("\\u%04x", c:byte())
    end) .. '"'
  elseif kind == "boolean" then
    return tostring(v)
  end
  return "null"
end

local function iconPath(file)
  local id = tonumber(file)
  if not id then return Icons.standIn(file) or file end
  return "Interface\\Icons\\" .. (Icons.nameOf(id) or "inv_misc_questionmark")
end

local results = {}
for _, scene in ipairs(SCENES) do
  scene.setup()
  Wow.advance(1.5)
  local frames = scene.frames and scene.frames() or { panelFrame() }
  showOnly(frames)
  local draw = Wow.drawList()
  for _, op in ipairs(draw) do
    if op.file then op.file = iconPath(op.file) end
    for _, line in ipairs(op.lines or {}) do
      for _, run in ipairs(line) do
        if run.icon then run.icon = iconPath(run.icon) end
      end
    end
  end
  results[#results + 1] = { id = scene.id, scenery = scene.scenery, box = unionBox(frames),
    cover = coverBox(scene.cover), draw = draw }
end

local missing = {}
for key in pairs(Wow.missing) do missing[#missing + 1] = key end
table.sort(missing)
local wanted = {}
for id in pairs(Icons.wanted) do wanted[#wanted + 1] = id end
table.sort(wanted)

local file = assert(io.open(out, "w"))
file:write(encode({ screen = { w = Wow.SCREEN_W, h = Wow.SCREEN_H }, scenes = results, missing = missing,
  wantedItems = wanted }))
file:close()
if #missing > 0 then io.stderr:write("stubbed: " .. table.concat(missing, ", ") .. "\n") end
