local here = arg[0]:match("^(.*)/[^/]+$")
package.path = here .. "/?.lua;" .. package.path
local Stub = require("wow-stub")
math.randomseed(4)

local NOT_NEEDED = { ["Core/Codec.lua"] = true, ["Core/Core.lua"] = true }
local ns = {}
for line in io.lines("BFF.toc") do
  local path = line:match("^%s*(Core/[^%s]+%.lua)%s*$")
  if path and not NOT_NEEDED[path] then
    local ok, err = pcall(assert(loadfile(path)), "BFF", ns)
    if not ok then io.stderr:write(path .. ": " .. tostring(err) .. "\n") end
  end
  if path == "Core/Camp.lua" then break end
end
ns.Core = { CAMP_LAYOUT = ns.Camp.LAYOUT }
ns.Skin = {
  classColor = function(classFilename)
    local color = classFilename and RAID_CLASS_COLORS[classFilename]
    if color then return color.r, color.g, color.b end
    return 1, 1, 1
  end,
  label = function(parent) return parent:CreateFontString() end,
  snapToPixels = function() end,
  screenPixel = function(frame) return 1 / frame:GetEffectiveScale() end,
  color = function() end,
  MUTED = { 0.6, 0.6, 0.6 }, GOLD = { 1, 0.8, 0 }, ONLINE = { 0, 1, 0 },
}
assert(loadfile("UI/CampSheet.lua"))("BFF", ns)
assert(loadfile("UI/CampCave.lua"))("BFF", ns)
assert(loadfile("UI/CampScene.lua"))("BFF", ns)

local band = ns.CampScene.new(CreateFrame("Frame"),
  { target = 1, shadow = true, names = false, backdrop = ns.CampSheet.pocketBackdrop })

local FPS = 12
local START = 2000000000
local WIDE = 176
local WIDEST = 208

local MEMBERS = {
  you = { displayName = "You", classFilename = "WARRIOR", own = true },
  ann = { displayName = "Ann", classFilename = "MAGE" },
  bob = { displayName = "Bob", classFilename = "PALADIN" },
  cleo = { displayName = "Cleo", classFilename = "DRUID" },
  dax = { displayName = "Dax", classFilename = "ROGUE" },
  eve = { displayName = "Eve", classFilename = "PRIEST" },
  finn = { displayName = "Finn", classFilename = "SHAMAN" },
  gus = { displayName = "Gus", classFilename = "HUNTER" },
  hel = { displayName = "Hel", classFilename = "WARLOCK" },
}
local ORDER = { "you", "ann", "bob", "cleo", "dax", "eve", "finn", "gus", "hel" }

local function rowsFor(spec, now)
  local rows = {}
  for _, id in ipairs(ORDER) do
    local member = MEMBERS[id]
    local online = member.own or spec.online[id]
    local asleepFor = spec.asleep and spec.asleep[id]
    if online or asleepFor then
      rows[#rows + 1] = {
        memberId = id, own = member.own, online = online and not member.own and true or nil,
        displayName = member.displayName, name = member.displayName, classFilename = member.classFilename,
        lastSeen = online and now or now - asleepFor,
        instance = spec.instance and spec.instance[id], onAlt = spec.onAlt and spec.onAlt[id],
      }
    end
  end
  return rows
end

local function viewOf(spec, now)
  local doing = {
    said = spec.said or {}, fishing = spec.fishing or {}, working = spec.working or {}, form = spec.form or {},
    since = {},
  }
  local bedrolls = {}
  for id, ago in pairs(spec.asleep or {}) do bedrolls[id] = now - ago end
  return ns.Camp.pocket(rowsFor(spec, now), {}, now, doing, bedrolls, spec.maxColumns or 112, spec.group or {},
    { season = spec.season, phase = spec.phase or "night", alts = true })
end

local frames = {}
local elapsed = 0
local current

local function show(spec, meta)
  local now = START + elapsed
  Stub.now = now
  local view = viewOf(spec, now)
  if not spec.keepAnimations then band.scene.animations = {} end
  band:Fit(view.columns, view.rows)
  band:Draw(view)
  current = { view = view, meta = meta }
  for kind, after in pairs(spec.nextAt or {}) do band.scene.nextAt[kind] = now + after end
end

local function hold(seconds, metaAt)
  local count = math.floor(seconds * FPS + 0.5)
  for i = 1, count do
    Stub.now = START + elapsed
    band:GetScript("OnUpdate")(band)
    local meta = {}
    for k, v in pairs(current.meta) do meta[k] = v end
    if metaAt then metaAt(meta, (i - 1) / count) end
    frames[#frames + 1] = {
      columns = current.view.columns, rows = current.view.rows, more = current.view.moreText,
      meta = meta, tex = Stub.dump(),
    }
    elapsed = elapsed + 1 / FPS
  end
end

local function animate(kind, id)
  Stub.now = START + elapsed
  band:Animate(kind, id)
end

local function merge(base, extra)
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(extra or {}) do out[k] = v end
  return out
end

local function smoothstep(keys, p)
  for i = 1, #keys - 1 do
    local a, b = keys[i], keys[i + 1]
    if p >= a[1] and p <= b[1] then
      local u = (p - a[1]) / (b[1] - a[1])
      u = u * u * (3 - 2 * u)
      return a[2] + (b[2] - a[2]) * u
    end
  end
  return keys[#keys][2]
end

local TWO = { online = { ann = true, bob = true } }
local THREE = { ann = true, bob = true, cleo = true }
local FOUR = { ann = true, bob = true, cleo = true, dax = true }

local function aFriendArrives()
  local meta = { scene = "intro", title = "Pocket Camp", sub = "Your Crew by the fire, on your screen" }
  show(TWO, meta)
  hold(0.8)
  show({ online = THREE, keepAnimations = true }, meta)
  animate("arrive", "cleo")
  hold(4.2)
end

local function whatTheyAreUpTo()
  local meta = { scene = "states", title = "See what they're up to" }
  show({ online = FOUR, fishing = { ann = true }, working = { bob = "mining", cleo = "herbalism", dax = "skinning" },
    maxColumns = WIDE }, meta)
  hold(2.8)
  show({ online = FOUR, working = { ann = "tailoring", bob = "blacksmithing", cleo = "alchemy", dax = "enchanting" },
    maxColumns = WIDE }, meta)
  hold(2.8)
  show({ online = FOUR, maxColumns = WIDEST,
    said = { you = "fighting", ann = "fighting", bob = "fighting", cleo = "fighting", dax = "fighting" } }, meta)
  hold(2.4)
  show({ online = { eve = true, finn = true, gus = true, hel = true }, maxColumns = WIDEST,
    said = { eve = "fighting", finn = "fighting", gus = "fighting", hel = "fighting" } }, meta)
  hold(2.4)
  show({ online = THREE, said = { ann = "flying", bob = "afk", cleo = "fighting" }, form = { cleo = "bear" },
    maxColumns = WIDE }, meta)
  hold(2.6)
  show({ online = { ann = true, cleo = true }, said = { ann = "auction", cleo = "resting" }, onAlt = { cleo = true },
    asleep = { bob = 30 }, maxColumns = WIDE }, meta)
  hold(2.8)
end

local function togetherInAnInstance()
  local meta = { scene = "instance", title = "Together in an instance" }
  show({ online = THREE, instance = { you = "The Deadmines", ann = "The Deadmines" }, maxColumns = WIDE }, meta)
  hold(2.8)
  show({ online = FOUR, instance = { bob = "Molten Core", cleo = "Molten Core", dax = "Molten Core" },
    maxColumns = WIDE }, meta)
  hold(2.8)
end

local SCALE_KEYS = { { 0.15, 3 }, { 0.35, 4 }, { 0.75, 5 }, { 0.9, 4 } }
local function scaleAt(p)
  for _, key in ipairs(SCALE_KEYS) do
    if p < key[1] then return key[2] end
  end
  return 3
end

local function makeItYours()
  local meta = { scene = "size", title = "Make it yours", scale = 3 }
  show({ online = THREE, maxColumns = WIDE }, meta)
  hold(2.2, function(m, p)
    m.scale = scaleAt(p)
    m.cursor = true
    m.percent = math.floor(m.scale / 3 * 100 + 0.5)
  end)
  local online = merge(THREE)
  for _, id in ipairs({ "dax", "eve", "finn", "gus", "hel" }) do
    online = merge(online, { [id] = true })
    show({ online = online, maxColumns = WIDE, keepAnimations = true }, meta)
    animate("arrive", id)
    hold(0.75)
  end
  hold(1.2)
end

local OPACITY_KEYS = { { 0, 100 }, { 0.15, 100 }, { 0.45, 25 }, { 0.6, 25 }, { 0.85, 60 }, { 1, 60 } }
local function fadeTheBackdrop()
  show({ online = THREE }, { scene = "opacity", title = "Fade the backdrop", scale = 3 })
  hold(3.2, function(m, p) m.opacity = math.floor(smoothstep(OPACITY_KEYS, p) + 0.5) end)
end

local SEASONS = {
  { phase = "day" },
  { season = "winter" },
  { season = "autumn", nextAt = { bats = 0.1 } },
  { season = "midsummer" },
  { season = "lunar", nextAt = { firework = 0.1 }, seconds = 3.4 },
}
local function dayNightAndSeasons()
  local meta = { scene = "seasons", title = "Day, night and the seasons", scale = 3 }
  for _, beat in ipairs(SEASONS) do
    show(merge(TWO, { season = beat.season, phase = beat.phase, nextAt = beat.nextAt }), meta)
    hold(beat.seconds or 2.2)
  end
end

aFriendArrives()
whatTheyAreUpTo()
togetherInAnInstance()
makeItYours()
fadeTheBackdrop()
dayNightAndSeasons()

local out = assert(io.open(arg[1], "w"))
out:write(Stub.encode({ fps = FPS, frames = frames }))
out:close()
print(#frames .. " frames")
