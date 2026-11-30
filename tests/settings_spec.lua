local load = require("tests.load")

local function playing(name, level)
  return {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = level or 10, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
end

local function crew(names)
  local ns = load()
  local net = ns.FakeNet.new()
  local clients = {}
  for i, name in ipairs(names) do
    clients[i] = net:add(name, { character = playing(name) }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(40)
  return net, clients
end

describe("Settings", function()
  it("spreads a new display name to other Members, and redraws your own views", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    local before = a:count("changed")
    assert.is_true(a.core:setDisplayName("Annie"))
    assert.equal(before + 1, a:count("changed"))
    assert.equal("Annie", a.core:rows()[1].displayName)

    net:run(5)
    assert.equal("Annie", b:rowFor(a).displayName)
  end)

  it("fires nothing when the display name stays the same", function()
    local _, clients = crew({ "Ann" })
    local a = clients[1]
    local before = a:count("changed")
    assert.is_true(a.core:setDisplayName("  " .. a.core:displayName() .. " "))
    assert.equal(before, a:count("changed"))
  end)

  it("counts what's new in the Feed, for the minimap tooltip when the popup is off", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]
    b.core:setChatLines(false)
    b.core:setToasts(false)
    b.core:setAwayPopup(false)
    assert.equal(0, b.core:unseen())

    a:play({ level = 11 })
    net:run(3)
    a:play({ level = 12 })
    net:run(3)
    assert.equal(2, b.core:unseen())

    b.core:openFeed()
    assert.equal(0, b.core:unseen())
  end)
end)

local function newCore(db)
  local deps = {
    events = {},
    db = db or {},
    now = function() return 1000 end,
    random = function() return 0.5 end,
    initialLogin = true,
    maxLevel = 60,
  }
  deps.link = { send = function() end }
  deps.listener = function(...) deps.events[#deps.events + 1] = { ... } end
  return load().Core.new(deps), deps
end

local function fired(deps, name)
  local found = {}
  for _, event in ipairs(deps.events) do
    if event[1] == name then found[#found + 1] = event end
  end
  return found
end

local SETTINGS = {
  { key = "chatLines", default = true, other = false },
  { key = "awayPopup", default = true, other = false },
  { key = "toasts", default = true, other = false },
  { key = "minimap", default = true, other = false },
  { key = "camp", default = true, other = false },
  { key = "seasons", default = true, other = false },
  { key = "dayNight", default = true, other = false },
  { key = "mapPins", default = true, other = false },
  { key = "mapPinSize", default = "medium", other = "large" },
  { key = "pocketCamp", default = true, other = false },
  { key = "pocketCampOpacity", default = 60, other = 25 },
  { key = "pocketCampLocked", default = false, other = true },
  { key = "pocketCampCombat", default = "stay", other = "fade" },
  { key = "pocketCampCombatFade", default = 25, other = 40 },
  { key = "pocketCampAlts", default = true, other = false },
  { key = "pocketCampSpares", default = true, other = false },
  { key = "pocketCampPosition", default = nil, other = { x = 300, y = 200 } },
  { key = "pocketCampScale", default = 100, other = 150 },
  { key = "pocketCampColumns", default = 112, other = 176 },
  { key = "toastSound", default = "UI_BNET_TOAST", other = "none" },
  { key = "toastPosition", default = nil, other = { x = 400, y = 600 } },
  { key = "panelPlace", default = nil, other = { width = 600, height = 500, left = 100, top = 900 } },
  { key = "paused", default = false, other = true },
  { key = "crewChat", default = true, other = false },
  { key = "dungeonsOffline", default = true, other = false },
  { key = "dungeonsAlts", default = false, other = true },
  { key = "dungeonsNear", default = false, other = true },
  { key = "dungeonsAttunements", default = true, other = false },
  { key = "dungeonsRaids", default = false, other = true },
}

describe("Settings list", function()
  it("covers exactly the settings in the list, in order", function()
    local core = newCore()
    local keys = {}
    for _, section in ipairs(core:settings()) do
      for _, setting in ipairs(section.settings) do keys[#keys + 1] = setting.key end
    end
    assert.same({ "paused", "crewChat", "chatLines", "awayPopup", "minimap", "camp", "seasons", "dayNight", "mapPins", "mapPinSize", "panelPlace", "toasts",
      "toastSound", "toastPosition", "pocketCamp", "pocketCampOpacity", "pocketCampLocked", "pocketCampCombat",
      "pocketCampCombatFade", "pocketCampAlts", "pocketCampSpares" }, keys)
  end)

  it("gives the Settings page sections with finished labels and current values", function()
    local core = newCore()
    core:setSetting("chatLines", false)
    local sections = core:settings()
    assert.same({ "Sharing", "Crew chat", "Notifications and display", "Toasts", "Pocket Camp",
      "Shown in the Pocket Camp" },
      { sections[1].title, sections[2].title, sections[3].title, sections[4].title, sections[5].title,
        sections[6].title })
    assert.same({ key = "crewChat", kind = "toggle", label = "Join the Crew chat", value = true },
      sections[2].settings[1])
    assert.same({ "Show the Pocket Camp", "Backdrop opacity", "Lock its position and size", "In combat" },
      { sections[5].settings[1].label, sections[5].settings[2].label, sections[5].settings[3].label,
        sections[5].settings[4].label })
    assert.same({ key = "pocketCampAlts", kind = "toggle", label = "ALT over a Member playing an alt", value = true,
      needs = "pocketCamp" }, sections[6].settings[1])
    assert.same({ key = "pocketCampSpares", kind = "toggle", label = "A crate by the fire for unseen Spare notices",
      value = true, needs = "pocketCamp" }, sections[6].settings[2])
    local chat = sections[3].settings[1]
    assert.same({ key = "chatLines", kind = "toggle", label = "Chat message for live events", value = false }, chat)
    assert.equal("Appear offline: send nothing, so your Crew sees you as offline", sections[1].settings[1].label)
    assert.equal("sound", sections[4].settings[2].kind)
    assert.equal("position", sections[4].settings[3].kind)
    assert.same({ "Where toasts appear", "Move" }, { sections[4].settings[3].label, sections[4].settings[3].button })
  end)

  it("offers Seasonal decorations next to Show the Camp, needing it", function()
    local core = newCore()
    local list = core:settings()[3].settings
    assert.equal("camp", list[4].key)
    assert.same({ key = "seasons", kind = "toggle", label = "Seasonal decorations", value = true, needs = "camp" },
      list[5])
  end)

  it("offers Day and night next to Seasonal decorations, needing the Camp", function()
    local core = newCore()
    local list = core:settings()[3].settings
    assert.same({ key = "dayNight", kind = "toggle", label = "Day and night", value = true, needs = "camp" },
      list[6])
  end)

  it("offers map pin sizes as choices, needing the map setting, and keeps only a known size", function()
    local core = newCore()
    local size
    for _, section in ipairs(core:settings()) do
      for _, setting in ipairs(section.settings) do
        if setting.key == "mapPinSize" then size = setting end
      end
    end
    assert.same({
      key = "mapPinSize", kind = "choice", label = "Map pin size", value = "medium", needs = "mapPins",
      choices = { { key = "small", label = "Small" }, { key = "medium", label = "Medium" }, { key = "large", label = "Large" } },
    }, size)
    core:setSetting("mapPinSize", "huge")
    assert.equal("medium", core:setting("mapPinSize"))
  end)

  local function onPage(core, key)
    for _, section in ipairs(core:settings()) do
      for _, setting in ipairs(section.settings) do
        if setting.key == key then return setting end
      end
    end
  end

  it("offers Stay, Fade and Hide in combat, reading an old saved Hide in combat as Hide", function()
    assert.same({
      key = "pocketCampCombat", kind = "choice", label = "In combat", value = "stay",
      choices = { { key = "stay", label = "Stay" }, { key = "fade", label = "Fade" }, { key = "hide", label = "Hide" } },
    }, onPage(newCore(), "pocketCampCombat"))
    assert.equal("hide", newCore({ pocketCampCombatHide = true }):setting("pocketCampCombat"))
    assert.equal("stay", newCore({ pocketCampCombatHide = false }):setting("pocketCampCombat"))
    assert.equal("stay", newCore({}):setting("pocketCampCombat"))

    local core, deps = newCore()
    for _, choice in ipairs({ "hide", "fade", "stay", "hide" }) do
      core:setSetting("pocketCampCombat", choice)
      assert.equal(choice, newCore(deps.db):setting("pocketCampCombat"))
    end
    core:setSetting("pocketCampCombat", "loud")
    assert.equal("stay", core:setting("pocketCampCombat"))
    assert.equal("stay", newCore(deps.db):setting("pocketCampCombat"))
  end)

  it("shows Fade to on the Settings page only while Fade is picked", function()
    local core = newCore()
    assert.same({ key = "pocketCampCombatFade", kind = "percent", label = "Fade to", value = 25, hidden = true },
      onPage(core, "pocketCampCombatFade"))
    core:setSetting("pocketCampCombat", "fade")
    assert.same({ key = "pocketCampCombatFade", kind = "percent", label = "Fade to", value = 25 },
      onPage(core, "pocketCampCombatFade"))
    core:setSetting("pocketCampCombat", "hide")
    assert.is_true(onPage(core, "pocketCampCombatFade").hidden)
  end)

  it("refuses a key that isn't in the list", function()
    local core = newCore()
    assert.has_error(function() core:setting("nope") end)
    assert.has_error(function() core:setSetting("nope", true) end)
  end)

  for _, case in ipairs(SETTINGS) do
    describe(case.key, function()
      it("starts at its default", function()
        assert.same(case.default, (newCore():setting(case.key)))
      end)

      it("keeps a set value across a new Core over the same db", function()
        local core, deps = newCore()
        core:setSetting(case.key, case.other)
        assert.same(case.other, core:setting(case.key))
        assert.same(case.other, (newCore(deps.db):setting(case.key)))
      end)

      it("fires settingChanged once on a real change, nothing on a no-op, and never changed", function()
        local core, deps = newCore()
        core:setSetting(case.key, case.default)
        assert.same({}, deps.events)
        core:setSetting(case.key, case.other)
        core:setSetting(case.key, case.other)
        local events = fired(deps, "settingChanged")
        assert.equal(1, #events)
        assert.equal(case.key, events[1][2])
        assert.same(case.other, events[1][3])
        core:setSetting(case.key, case.default)
        assert.equal(2, #fired(deps, "settingChanged"))
        assert.equal(0, #fired(deps, "changed"))
      end)
    end)
  end

  it("loads a db saved before the list with every value unchanged", function()
    local db = {
      chatLinesOff = true,
      awayPopupOff = true,
      toastsOff = true,
      toastSound = "READY_CHECK",
      toastPosition = { x = 12, y = 34 },
      minimap = { hide = true, minimapPos = 200 },
    }
    local core = newCore(db)
    assert.is_false(core:setting("chatLines"))
    assert.is_false(core:setting("awayPopup"))
    assert.is_false(core:setting("toasts"))
    assert.is_false(core:setting("minimap"))
    assert.equal("READY_CHECK", core:setting("toastSound"))
    assert.same({ x = 12, y = 34 }, core:setting("toastPosition"))
    assert.equal(200, core:minimapIcon().minimapPos)
  end)

  it("reads the Dungeons tab's choices from where an older BFF saved them", function()
    local db = { together = { offlineOff = true, alts = true, near = true, attunementsOff = true, raids = true } }
    local core = newCore(db)
    assert.is_false(core:setting("dungeonsOffline"))
    assert.is_true(core:setting("dungeonsAlts"))
    assert.is_true(core:setting("dungeonsNear"))
    assert.is_false(core:setting("dungeonsAttunements"))
    assert.is_true(core:setting("dungeonsRaids"))
    core:setSetting("dungeonsRaids", false)
    assert.is_nil(db.together.raids)
  end)

  it("has named methods that agree with the generic ones", function()
    local core = newCore()
    local function agree()
      assert.equal(core:setting("chatLines"), core:isChatLinesOn())
      assert.equal(core:setting("awayPopup"), core:isAwayPopupOn())
      assert.equal(core:setting("toasts"), core:isToastsOn())
      assert.equal(core:setting("minimap"), core:isMinimapShown())
      assert.equal(core:setting("toastSound"), core:toastSound())
      assert.equal(core:setting("paused"), core:isPaused())
      local position = core:setting("toastPosition")
      local x, y = core:toastPosition()
      assert.equal(position and position.x, x)
      assert.equal(position and position.y, y)
    end
    agree()
    core:setChatLines(false)
    core:setAwayPopup(false)
    core:setToasts(false)
    core:setMinimapShown(false)
    core:setToastSound("none")
    core:setToastPosition(1, 2)
    core:setPaused(true)
    agree()
    for _, case in ipairs(SETTINGS) do core:setSetting(case.key, case.default) end
    agree()
    core:setToastSound(nil)
    assert.equal("UI_BNET_TOAST", core:toastSound())
  end)

  it("pauses sharing whichever interface changes Pause", function()
    local net, clients = crew({ "Ann", "Bob" })
    local a, b = clients[1], clients[2]

    a.core:setSetting("paused", true)
    a:play({ level = 11 })
    net:run(13 * 60)
    assert.equal(10, b:rowFor(a).level)
    a.core:setPaused(false)
    net:run(5)
    assert.equal(11, b:rowFor(a).level)

    a.core:setPaused(true)
    a:play({ level = 12 })
    net:run(13 * 60)
    assert.equal(11, b:rowFor(a).level)
    a.core:setSetting("paused", false)
    net:run(5)
    assert.equal(12, b:rowFor(a).level)
  end)

  local function liveEvents(client, name, mark)
    local found = {}
    for i = mark + 1, #client.events do
      local event = client.events[i]
      if event[1] == name then found[#found + 1] = { text = event[2].text, outlets = event[3] } end
    end
    return found
  end

  for _, chat in ipairs({ true, false }) do
    for _, toast in ipairs({ true, false }) do
      local announced = chat or toast
      it(("sends Live events to chat %s and toast %s, %s"):format(tostring(chat), tostring(toast),
        announced and "marking them seen" or "leaving them unseen"), function()
        local net, clients = crew({ "Ann", "Bob" })
        local a, b = clients[1], clients[2]
        b.core:setSetting("chatLines", chat)
        b.core:setSetting("toasts", toast)

        local mark = #b.events
        a:play({ level = 11 })
        net:run(3)
        local outlets = { chat = chat, toast = toast }
        if announced then
          assert.same({ { text = "Ann dinged 11", outlets = outlets } }, liveEvents(b, "feedEntry", mark))
          assert.equal(0, b.core:unseen())
        else
          assert.same({}, liveEvents(b, "feedEntry", mark))
          assert.equal(1, b.core:unseen())
        end

        b:play({ level = 11 })
        net:run(3)
        b.core:openFeed()
        mark = #b.events
        local key
        for _, day in ipairs(a.core:feed().days) do
          for _, entry in ipairs(day.entries) do
            if entry.text == "Bob dinged 11" then key = entry.key end
          end
        end
        assert.is_true(a.core:react(key))
        net:run(5)
        if announced then
          assert.same({ { text = "Ann cheered your ding to 11", outlets = outlets } },
            liveEvents(b, "reaction", mark))
          assert.equal(0, b.core:unseen())
        else
          assert.same({}, liveEvents(b, "reaction", mark))
          assert.equal(1, b.core:unseen())
        end
      end)
    end
  end
end)

describe("Settings: your look", function()
  it("reads your piece, and redraws your own views when it changes", function()
    local _, clients = crew({ "Ann" })
    local a = clients[1]
    assert.same({ hatLabel = "None", petLabel = "None" }, a.core:look())
    local before = a:count("changed")
    assert.is_true(a.core:setLook({ hat = "straw" }))
    assert.equal(before + 1, a:count("changed"))
    assert.same({ hat = "straw", hatLabel = "Straw hat", petLabel = "None" }, a.core:look())
    assert.is_true(a.core:setLook({ hat = "straw" }))
    assert.equal(before + 1, a:count("changed"))
    assert.is_true(a.core:setLook({ pet = "owl" }))
    assert.equal(before + 2, a:count("changed"))
    assert.same({ hat = "straw", hatLabel = "Straw hat", pet = "owl", petLabel = "Owl" }, a.core:look())
  end)
end)
