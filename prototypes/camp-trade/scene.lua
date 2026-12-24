-- PROTOTYPE, throwaway. Runs the addon's Camp.pocket and CampScene on each variant and records every tick.
local build, outPath = arg[1], arg[2]
package.path = "docs/gallery/pocket/?.lua;" .. package.path
local Stub = require("wow-stub")

local ns = {}
for line in io.lines("BFF.toc") do
  local path = line:match("^%s*(Core/[^%s]+%.lua)%s*$")
  if path and path ~= "Core/Codec.lua" and path ~= "Core/Core.lua" then
    assert(loadfile(path))("BFF", ns)
  end
  if path == "Core/Camp.lua" then break end
end
ns.Core = { CAMP_LAYOUT = ns.Camp.LAYOUT }
ns.Skin = {
  classColor = function(class)
    local c = RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
  end,
  label = function(parent) return parent:CreateFontString() end,
  snapToPixels = function() end, screenPixel = function() return 1 end, color = function() end,
  MUTED = { 0.6, 0.6, 0.6 }, GOLD = { 1, 0.8, 0 }, ONLINE = { 0, 1, 0 },
}

local source = assert(io.open("UI/CampScene.lua")):read("*a")
local patched, count = source:gsub("POSE%[pose%] = { standing = true }",
  "POSE[pose] = { standing = not frames.seated }")
assert(count == 1, "CampScene changed: the seated patch no longer applies")

local TICKS, FPS, START = 72, 6, 1999999992
local CREW = {
  { "you", "You", "WARRIOR" }, { "ann", "Ann", "MAGE" }, { "bob", "Bob", "PALADIN" }, { "cleo", "Cleo", "DRUID" },
  { "dax", "Dax", "ROGUE" },
}
local textures, seen, scenes = {}, {}, {}

local function intern(t)
  local key = Stub.encode({ t.file or "", t.tc or {}, t.x or "-", t.y or "-", t.w or "-", t.h or "-", t.a, t.vc or {}, t.blend or "" })
  if not seen[key] then
    textures[#textures + 1] = t
    seen[key] = #textures - 1
  end
  return seen[key]
end

local function record(variant, swap, look)
  Stub.textures = {}
  ns.CampSheet, ns.CampScene = nil, nil
  assert(loadfile(build .. "/UI/CampSheet.lua"))("BFF", ns)
  local working = ns.CampSheet.working
  for _, pose in ipairs({ "vendor", "auction" }) do
    local frames = working[pose .. variant] or (variant ~= "Today" and working[pose .. "A"]) or nil
    if frames then
      frames.seated = true
      working[pose] = frames
    end
    ns.Camp.LAYOUT.working[pose] = frames and frames.reach or nil
  end
  for _, key in ipairs({ "vendorA", "auctionA", "auction1", "auction2", "auction3" }) do working[key] = nil end
  assert(loadfile("UI/CampCave.lua"))("BFF", ns)
  assert(loadstring(patched, "CampScene"))("BFF", ns)
  local band = ns.CampScene.new(CreateFrame("Frame"),
    { target = 1, shadow = true, names = false, backdrop = ns.CampSheet.pocketBackdrop })
  local rows = {}
  for i, m in ipairs(CREW) do
    rows[i] = { memberId = m[1], own = i == 1 or nil, online = i > 1 or nil, displayName = m[2], name = m[2],
      classFilename = m[3], lastSeen = START }
  end
  local said = swap and { you = "auction", ann = "vendor", bob = "auction", cleo = "vendor" }
    or { you = "vendor", ann = "auction", bob = "vendor", cleo = "auction" }
  Stub.now = START
  local view = ns.Camp.pocket(rows, {}, START, { said = said, fishing = {}, working = {}, form = {}, since = {} }, {},
    240, {}, { phase = look == "day" and "day" or "night", season = look == "winter" and "winter" or nil, alts = true })
  band:Fit(view.columns, view.rows)
  band:Draw(view)
  local frames = {}
  for tick = 0, TICKS - 1 do
    Stub.now = START + (tick + 0.5) / FPS
    band:GetScript("OnUpdate")(band)
    local ids = {}
    for i, t in ipairs(Stub.dump()) do ids[i] = intern(t) end
    frames[tick + 1] = ids
  end
  local reach = {}
  for _, pose in ipairs({ "vendor", "auction" }) do reach[pose] = ns.Camp.LAYOUT.working[pose] or { fore = 0, aft = 0 } end
  local actors = {}
  for i, a in ipairs(view.actors) do actors[i] = { name = a.label, pose = a.pose, x = a.x } end
  scenes[#scenes + 1] = { variant = variant, swap = swap, look = look, columns = view.columns, rows = view.rows,
    more = view.moreText, reach = reach, actors = actors, frames = frames }
end

for _, variant in ipairs({ "Today", "A", "1", "2", "3" }) do
  for _, swap in ipairs({ false, true }) do
    for _, look in ipairs({ "night", "day", "winter" }) do record(variant, swap, look) end
  end
end
local out = assert(io.open(outPath, "w"))
out:write(Stub.encode({ textures = textures, scenes = scenes }))
out:close()
print(#scenes .. " scenes, " .. #textures .. " textures")
