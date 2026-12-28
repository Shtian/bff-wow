arg[0] = "docs/gallery/panel/scenes.lua"
local kit = { state = "ready" }
local VARIANT = os.getenv("VARIANT")

local function build(env)
  local ns, Wow, TO_UI = env.ns, env.Wow, env.TO_UI
  local proto = assert(loadfile("prototypes/our-story/story.lua"))()(ns, kit)
  kit.drawPlate = proto.plate
  kit.drawBadge = function(button, text) proto.badge(button, "dot", text) end
  local function hotspot(find, to)
    return function()
      local b = Wow.boxOf(find())
      return { { x = b.x, y = b.y, w = b.w, h = b.h, to = to } }
    end
  end
  local scenes = {}
  local function popup(id, summary, draw, to)
    local button
    scenes[#scenes + 1] = {
      id = id, scenery = "away.jpg", cover = { 740, 228, 440, 384 },
      setup = function()
        ns.Panel.hide()
        ns.Away.show(summary)
        button = draw(_G.BFFAway)
        env.at(_G.BFFAway, 960, 440)
      end,
      frames = function() return { _G.BFFAway } end,
      hot = hotspot(function() return button end, to or "page"),
    }
  end
  if VARIANT == "W" then
    for _, line in ipairs({
      { "Wweek", "Our story has its first week in it" },
      { "Wclear", "Your first clear of The Deadmines is in Our story" },
      { "Whundred", "100 days together, all in Our story" },
      { "Wyear", "A year ago, Our story began" },
      { "Wnew", "Our story has 12 new days to read" },
    }) do
      popup(line[1], env.recorded.away, function(away) return proto.away.line(away, line[2]) end)
    end
    return scenes
  end
  if VARIANT == "B" then
    for _, style in ipairs({ "square", "solid", "soft", "line", "text", "dot", "spark" }) do
      scenes[#scenes + 1] = {
        id = "B" .. style, scenery = "roster.jpg",
        setup = function()
          kit.badge = "New"
          kit.drawBadge = function(button, text) proto.badge(button, style, text) end
          ns.core.unseen = function() return 3 end
          ns.core:setPanelPlace(895 * TO_UI, 583 * TO_UI, 602 * TO_UI, Wow.SCREEN_H - 78 * TO_UI)
          ns.Panel.show("roster")
          ns.Panel.refresh()
        end,
        frames = function() return { _G.BFFPanel } end,
        hot = function() return {} end,
      }
    end
    for _, state in ipairs({ { "rest" }, { "hover", hover = true }, { "selected", tab = "story" }, { "after", opened = true }, { "later", opened = true, dot = true } }) do
      scenes[#scenes + 1] = {
        id = "S" .. state[1], scenery = "roster.jpg",
        setup = function()
          kit.badge, kit.dot, kit.state = not state.opened and "New" or nil, state.dot, "ready"
          kit.drawBadge = function(button, text) proto.badge(button, "dot", text) end
          ns.core.unseen = function() return 3 end
          ns.Panel.show(state.tab or "roster")
          ns.Panel.refresh()
          local button = kit.storyButton
          button.hovered = button.hovered or ns.Skin.chip(button, ns.Skin.CHIP_HOVER, 6, 2, 2)
          button.hovered:SetShown(state.hover == true)
        end,
        frames = function() return { _G.BFFPanel } end,
        hot = function() return {} end,
      }
    end
    return scenes
  end
  if VARIANT == "N" then
    local update = { title = "BFF UPDATED TO 3.2.0", more = "4 more changes", lines = { proto.headline.title, proto.headline.short } }
    local alone = { date = "28 Dec", update = update, stories = { total = 0, cards = {}, rows = {}, pageSize = 4, updateScene = { scene = "quiet" } } }
    local both = setmetatable({ update = update }, { __index = env.recorded.away })
    popup("Nboth", both, function(away) return proto.away.withNews(away) end)
    popup("Nalone", alone, function(away) return proto.away.updateOnly(away) end)
    local function entries(...)
      local list = {}
      for i, each in ipairs({ ... }) do list[i] = { kind = each[1], kindName = each[1], title = each[2], detail = each[3] } end
      return list
    end
    local view = {
      headline = true, title = "Updated to 3.2.0", line = "5 changes since 3.1.0",
      releases = {
        { version = "3.2.0", date = "28 Dec", new = true, entries = entries(
          { "minor", "Import a backup", "Had BFF on another computer? Bring your Crews, your Diary and your settings back in Settings." },
          { "minor", "Sample change", "The other changes in the release are listed here, as today." },
          { "patch", "Sample fix", "A smaller one." }) },
        { version = "3.1.0", date = "21 Dec", entries = entries({ "minor", "An older change" }, { "patch", "An older fix" }) },
      },
    }
    local function panel(id, tab, badge, dot, find, to)
      scenes[#scenes + 1] = {
        id = id, scenery = "roster.jpg",
        setup = function()
          if _G.BFFAway then _G.BFFAway:Hide() end
          kit.badge, kit.dot = badge, dot
          ns.core.whatsNew = function() return view end
          ns.core.openWhatsNew = function() end
          ns.core.hasNewChanges = function() return tab ~= "whatsnew" and badge ~= nil end
          ns.core:setPanelPlace(895 * TO_UI, 583 * TO_UI, 602 * TO_UI, Wow.SCREEN_H - 78 * TO_UI)
          ns.Panel.show(tab)
          ns.Panel.versionLabel:SetText("3.2.0")
          ns.Panel.refresh()
        end,
        frames = function() return { _G.BFFPanel } end,
        hot = hotspot(find, to or "page"),
      }
    end
    panel("Nbadge", "roster", "New", false, function() return kit.storyButton end)
    panel("Npage", "whatsnew", "New", false, function() return kit.next end)
    panel("Ndot", "roster", nil, true, function() return kit.storyButton end)
    return scenes
  end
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
    local function noCrew(fresh)
      return function()
        ns.core.session.slot.crew = nil
        if fresh then
          ns.core.elsewhere = function() return {} end
          ns.core.crews = function() return {} end
        end
        kit.fresh, kit.lift = fresh, fresh and 38 or 0
        ns.Panel.show("roster")
        ns.Panel.refresh()
        kit.restore:SetShown(fresh)
        kit.firstImport:SetShown(not fresh)
        kit.next = fresh and kit.restoreButton or kit.firstImport
      end
    end
    add("Iother", noCrew(false), "Ipaste")
    add("Ifirst", noCrew(true), "Ipaste")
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
  if path == "UI/WhatsNewTab.lua" then
    return loadstring(patched(path, function(text)
      return swap(text, "  local y = -INSET\n", "  local y = -INSET\n  if data and data.headline then y = PROTO_KIT.drawPlate(view.content, y, inner) end\n")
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
  local restore = CreateFrame("Frame", nil, setup)
  restore:SetPoint("TOPLEFT", setup, "BOTTOMLEFT", 0, -2)
  restore:SetSize(SETUP_WIDTH, 84)
  Skin.edge(restore, "TOP", Skin.LINE)
  local restoreLabel = Skin.label(restore, "label", DIM)
  restoreLabel:SetPoint("TOPLEFT", 0, -14)
  restoreLabel:SetText("HAD BFF BEFORE?")
  local restoreButton = Skin.button(restore, "Import a backup", function() end)
  restoreButton:SetWidth(SETUP_WIDTH)
  restoreButton:SetPoint("TOPLEFT", restoreLabel, "BOTTOMLEFT", 0, -6)
  local restoreText = Skin.label(restore, "small", MUTED)
  restoreText:SetPoint("TOPLEFT", restoreButton, "BOTTOMLEFT", 0, -6)
  restoreText:SetText("Brings back your Crews, Diary and settings from bffcamp.com.")
  PROTO_KIT.restore, PROTO_KIT.restoreButton = restore, restoreButton
]])
    text = swap(text, "SETUP_Y - cardHeight / 2)", "SETUP_Y - cardHeight / 2 + (PROTO_KIT.lift or 0))")
    text = swap(text, "  version.label:SetText(ns.VERSION)\n", "  version.label:SetText(ns.VERSION)\n  Panel.versionLabel = version.label\n")
    text = swap(text, "      button.badge:SetShown(count > 0 and tab ~= entry.key)\n", [[
      button.badge:SetShown((count == "New" or count ~= "" and count > 0) and tab ~= entry.key)
      for _, tag in pairs(button.tags or {}) do tag:Hide() end
      if PROTO_KIT.drawBadge and button.badge:IsShown() then
        button.badge:Hide()
        PROTO_KIT.drawBadge(button, count)
      end
      if entry.key == "story" then
        PROTO_KIT.storyButton = button
        button.dot = button.dot or Skin.unreadDot(button)
        button.dot:SetPoint("RIGHT", -14, 0)
        button.dot:SetShown(PROTO_KIT.dot == true)
      end
]])
    return swap(text, '  { key = "trophies", startsGroup = true,',
      '  { key = "story", label = "Our story", module = PROTO_STORY, badge = function() return PROTO_KIT.badge or "" end },\n  { key = "trophies", startsGroup = true,')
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
