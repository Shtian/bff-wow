arg[0] = "docs/gallery/panel/scenes.lua"
local kit = { state = "ready" }
local VARIANT = os.getenv("VARIANT")

local function build(env)
  local ns, Wow, TO_UI = env.ns, env.Wow, env.TO_UI
  local proto = assert(loadfile("prototypes/our-story/story.lua"))()(ns, kit)
  local function hotspot(find, to)
    return function()
      local b = Wow.boxOf(find())
      return { { x = b.x, y = b.y, w = b.w, h = b.h, to = to } }
    end
  end
  if VARIANT == "W" then
    local button
    return { {
      id = VARIANT, scenery = "away.jpg", cover = { 740, 228, 440, 384 },
      setup = function()
        ns.Panel.hide()
        ns.Away.show(env.recorded.away)
        button = proto.away(VARIANT)
        env.at(_G.BFFAway, 960, 440)
      end,
      frames = function() return { _G.BFFAway } end,
      hot = hotspot(function() return button end, "page"),
    } }
  end
  local scenes = {}
  if VARIANT == "I" then
    local function add(id, show, to, after)
      scenes[#scenes + 1] = {
        id = id, scenery = "roster.jpg",
        setup = function()
          ns.core:setPanelPlace(895 * TO_UI, 583 * TO_UI, 602 * TO_UI, Wow.SCREEN_H - 78 * TO_UI)
          if kit.dialog then kit.dialog:Hide() end
          kit.dialog = show()
          if kit.dialog then kit.dialog:Show() env.at(kit.dialog, 1090, 440) end
          if after then after() end
        end,
        frames = function() return kit.dialog and { _G.BFFPanel, kit.dialog } or { _G.BFFPanel } end,
        hot = hotspot(function() return kit.next end, to),
      }
    end
    local function settings()
      ns.Panel.show("settings")
      ns.Panel.refresh()
      kit.next = kit.importButton
      kit.importButton:GetParent():GetParent():GetParent():SetVerticalScroll(330)
    end
    add("Isettings", settings, "Ipaste")
    add("Ipaste", function() settings() return proto.import.paste() end, "Icheck")
    add("Ibroken", function() settings() return proto.import.paste(true) end, "Ipaste")
    add("Icheck", function() settings() return proto.import.check() end, "Idone")
    add("Idone", function() settings() return proto.import.done() end, "page")
    add("Ifirst", function()
      ns.core.session.slot.crew = nil
      ns.Panel.show("roster")
      ns.Panel.refresh()
      kit.next = kit.firstImport
    end, "Ipaste")
    return scenes
  end
  local SPOTS = { ready = { 602, 78, 895, 583 }, small = { 760, 78, 644, 644 } }
  local function add(id, state, spots)
    scenes[#scenes + 1] = {
      id = id, scenery = "roster.jpg",
      setup = function()
        local spot = SPOTS[state] or SPOTS.ready
        kit.state = state
        ns.core:setPanelPlace(spot[3] * TO_UI, spot[4] * TO_UI, spot[1] * TO_UI, Wow.SCREEN_H - spot[2] * TO_UI)
        ns.Panel.show("story")
        ns.Panel.refresh()
      end,
      frames = function() return { _G.BFFPanel } end,
      hot = function()
        local found = {}
        local function spotOn(item, to)
          local b = Wow.boxOf(item)
          found[#found + 1] = { x = b.x, y = b.y, w = b.w, h = b.h, to = to }
        end
        for _, spot in ipairs(spots()) do spotOn(spot[1], spot[2]) end
        return found
      end,
    }
  end
  for _, state in ipairs({ "ready", "copied", "off", "small" }) do
    add(VARIANT .. state, state, function()
      return { { kit.box, VARIANT .. (state == "copied" and "ready" or "copied") } }
    end)
  end
  return scenes
end

local function patched(path, change)
  local file = assert(io.open(path))
  local text = file:read("*a")
  file:close()
  return change(text)
end

local function swap(text, from, to)
  local a, b = text:find(from, 1, true)
  assert(a, "PROTOTYPE: the source no longer has: " .. from)
  return text:sub(1, a - 1) .. to .. text:sub(b + 1)
end

PROTO_KIT = kit
PROTO_LOAD = function(path)
  if path == "UI/SettingsTab.lua" then
    return loadstring(patched(path, function(text)
      return swap(text, "local extras = {", [[
local createDelete = createDeleteDiary
createDeleteDiary = function()
  local row = createRow("Import a backup from bffcamp.com")
  PROTO_KIT.importButton = smallButton(row, "Import a backup", function() end)
  placeControl(row, PROTO_KIT.importButton)
  return row, createDelete()
end
local extras = {]])
    end), "@" .. path)
  end
  if path ~= "UI/Panel.lua" then return loadfile(path) end
  return loadstring(patched(path, function(text)
    text = swap(text, "  setup.codeError:SetWidth(SETUP_COLUMN)\n", [[
  setup.codeError:SetWidth(SETUP_COLUMN)
  local import = CreateFrame("Button", nil, setup)
  import:SetPoint("TOP", setup, "BOTTOM", 0, -6)
  import.label = Skin.label(import, "text", MUTED)
  import.label:SetPoint("CENTER")
  import.label:SetText("Had BFF before? |cfffff2d1Import a backup|r")
  import:SetSize(import.label:GetStringWidth() + 16, 22)
  PROTO_KIT.firstImport = import
]])
    return swap(text, '  { key = "trophies", startsGroup = true,',
      '  { key = "story", label = "Our story", module = PROTO_STORY },\n  { key = "trophies", startsGroup = true,')
  end), "@" .. path)
end
local late = {}
PROTO_STORY = { draw = function(page) late.ns.StoryPage.draw(page) end }

local source = patched("docs/gallery/panel/scenes.lua", function(text)
  text = swap(text, "local chunk = assert(loadfile(path))", "local chunk = assert(PROTO_LOAD(path))")
  local a, b = text:find("local SCENES = %b{}")
  assert(a, "PROTOTYPE: no SCENES in the gallery's scenes.lua")
  text = text:sub(1, a - 1) .. "local SCENES = PROTO_BUILD({ ns = ns, core = core, Wow = Wow, TO_UI = TO_UI, Sim = Sim, recorded = recorded, at = at })" .. text:sub(b + 1)
  return swap(text, "cover = coverBox(scene.cover), draw = draw }", "cover = coverBox(scene.cover), draw = draw, hot = scene.hot and scene.hot() or nil }")
end)
PROTO_BUILD = function(env) late.ns = env.ns; return build(env) end
assert(loadstring(source, "@docs/gallery/panel/scenes.lua"))()
