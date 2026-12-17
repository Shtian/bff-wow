local load = require("tests.load")

local function character(name, level, extra)
  local c = {
    guid = "Player-0-" .. name, name = name, classFilename = "WARRIOR",
    level = level, xp = 0, maxXp = 1000, zone = "Elwynn Forest", deaths = 0,
  }
  for k, v in pairs(extra or {}) do c[k] = v end
  return c
end

local function crew(members)
  local ns = load()
  local net = ns.FakeNet.new()
  local clients = {}
  for i, member in ipairs(members) do
    clients[i] = net:add(member[1], { character = character(member[1], member[2]) }):login()
  end
  local code = clients[1]:join()
  for i = 2, #clients do clients[i]:join(code) end
  net:run(20)
  return net, clients, ns
end

local function playAlt(net, client, name, level)
  assert(client.core:setMain(client.character.guid))
  client.character = character(name, level)
  client:play()
  net:run(10)
end

local function groupAt(view, level)
  for _, group in ipairs(view.groups) do
    if group.level == level then return group end
  end
  return nil
end

local function barFor(view, name)
  for _, bar in ipairs(view.bars) do
    if bar.name == name then return bar end
  end
  return nil
end

local function entries(view)
  local shown = {}
  for _, bar in ipairs(view.bars) do shown[bar.name] = bar end
  return shown
end

local function sorted(list)
  local out = {}
  for name in pairs(list) do out[#out + 1] = name end
  table.sort(out)
  return out
end

local function idOf(clients, i)
  return clients[1]:rowFor(clients[i]).memberId
end

describe("Dungeons", function()
  describe("the dungeon table", function()
    it("keeps every name a release has shipped, since Members' clears are kept by name", function()
      local shipped = {
        "Ragefire Chasm", "Hall of Thanes", "Ruins of Lordaeron", "Wailing Caverns",
        "The Deadmines", "Shadowfang Keep", "Blackfathom Deeps", "The Stockade", "Excavation Site",
        "SM Graveyard", "City of Dalaran", "Gnomeregan", "SM Library", "Razorfen Kraul",
        "SM Armory", "SM Cathedral", "The Drowned City", "Razorfen Downs", "Krol'dok Stronghold",
        "Uldaman", "Zul'Farrak", "Maraudon", "Alcaz Prison", "Sunken Temple", "Blackrock Depths",
        "Lower Blackrock Spire", "Blackmaw Hold", "Onyxia attunement", "Dire Maul", "Scholomance",
        "Stratholme", "Upper Blackrock Spire", "Shaper's Terrace", "Molten Core", "Onyxia's Lair",
        "Zul'Gurub", "The Barrow Deeps", "Hyjal Summit",
      }
      local names = {}
      for _, dungeon in ipairs(load().Core.DUNGEONS) do names[dungeon.name] = true end
      for _, name in ipairs(shipped) do assert.is_true(names[name], name) end
    end)

    it("gives every entry a name, a range inside 1-60, a kind and where it is", function()
      local ns = load()
      for _, dungeon in ipairs(ns.Core.DUNGEONS) do
        assert.is_string(dungeon.name)
        assert.is_string(dungeon.where)
        assert.truthy(dungeon.from >= 1 and dungeon.from <= dungeon.to and dungeon.to <= 60, dungeon.name)
        assert.truthy(dungeon.kind == "dungeon" or dungeon.kind == "attunement" or dungeon.kind == "raid")
        assert.is_boolean(dungeon.forever)
      end
    end)
  end)

  describe("the line", function()
    it("is centred on the Character you play, with the can-play band around it", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local view = clients[1].core:dungeons()
      assert.equal(24, view.as.level)
      assert.equal("Gahz", view.as.name)
      assert.is_false(view.as.alt)
      local x24
      for _, tick in ipairs(view.ticks) do
        if tick.level == 24 then x24 = tick.x end
      end
      assert.equal(x24, view.you)
      assert.truthy(view.band.left < x24 and view.band.right > x24)
      assert.equal("Can play · 21–27", view.band.text)
      assert.equal(60, #view.ticks)
    end)

    it("keeps the can-play caption inside the level limits", function()
      local _, clients = crew({ { "Gahz", 1 }, { "Ann", 60 } })
      assert.equal("Can play · 1–4", clients[1].core:dungeons().band.text)
      assert.equal("Can play · 57–60", clients[2].core:dungeons().band.text)
    end)

    it("numbers every 5 levels, level 1 and your level", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local numbered = {}
      for _, tick in ipairs(clients[1].core:dungeons().ticks) do
        if tick.number then numbered[#numbered + 1] = tick.level end
      end
      assert.same({ 1, 5, 10, 15, 20, 24, 25, 30, 35, 40, 45, 50, 55, 60 }, numbered)
    end)

    it("shades every other ten levels, edge to edge on the tenth levels' ticks", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local view = clients[1].core:dungeons()
      local spans = {}
      for i, decade in ipairs(view.decades) do
        spans[i] = ("%d-%d"):format(decade.from, decade.to)
      end
      assert.same({ "10-20", "30-40", "50-60" }, spans)
      local x10, x20
      for _, tick in ipairs(view.ticks) do
        if tick.level == 10 then x10 = tick.x end
        if tick.level == 20 then x20 = tick.x end
      end
      assert.equal(x10, view.decades[1].left)
      assert.equal(x20, view.decades[1].right)
    end)

    it("marks every tenth level for the overview", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local marked = {}
      for _, tick in ipairs(clients[1].core:dungeons().ticks) do
        if tick.decade then marked[#marked + 1] = tick.level end
      end
      assert.same({ 10, 20, 30, 40, 50, 60 }, marked)
    end)

    it("says how many dungeons shown fit each level, for hovering the line", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local view = clients[1].core:dungeons()
      local at24 = 0
      for _, bar in ipairs(view.bars) do
        if bar.from <= 24 and bar.to >= 24 then at24 = at24 + 1 end
      end
      assert.equal(("24 · %d dungeons"):format(at24), view.levels[24])
      assert.equal("1 · no dungeons", view.levels[1])
      assert.equal(60, #view.levels)
    end)

    it("is nil before you play a Character", function()
      local ns = load()
      local core = ns.Core.new({
        db = {}, now = function() return 1000 end, random = math.random,
        link = { send = function() end }, listener = function() end, maxLevel = 60,
      })
      assert.is_nil(core:dungeons())
    end)
  end)

  describe("Members", function()
    it("merge per level into one label, you first, then whoever is online", function()
      local net, clients = crew({ { "Gahz", 25 }, { "Simba", 25 }, { "Krogg", 25 } })
      clients[3]:logout()
      net:run(5)
      local view = clients[1].core:dungeons()
      local group = groupAt(view, 25)
      assert.equal("You", group.label)
      assert.is_true(group.own)
      assert.equal(2, group.more)
      assert.equal(3, #group.characters)
      assert.same({ "Gahz", "Simba", "Krogg" }, { group.characters[1].name, group.characters[2].name,
        group.characters[3].name })
      assert.is_true(group.characters[2].online)
      assert.is_false(group.characters[3].online)
    end)

    it("show Mains and played Characters, not other Alts", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simbad", 27 }, { "Simone", 41 } })
      playAlt(net, clients[2], "Simbalt", 22)
      playAlt(net, clients[3], "Simonette", 19)
      clients[3]:logout()
      net:run(5)
      local view = clients[1].core:dungeons()

      assert.equal("Simbad", groupAt(view, 22).label)
      assert.is_true(groupAt(view, 22).alt)
      assert.is_true(groupAt(view, 22).online)
      assert.equal("Simbad", groupAt(view, 27).label)
      assert.is_false(groupAt(view, 27).alt)
      assert.is_not_nil(groupAt(view, 41))
      assert.is_false(groupAt(view, 41).online)
      assert.is_nil(groupAt(view, 19))
      assert.equal("1 alt hidden", view.hidden)
    end)

    it("say how far each Character is from you", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Simba", 26 }, { "Simone", 41 }, { "Linn", 14 } })
      local view = clients[1].core:dungeons()
      assert.equal("can play", groupAt(view, 26).characters[1].apart)
      assert.is_true(groupAt(view, 26).characters[1].canPlay)
      assert.equal("17 ahead", groupAt(view, 41).characters[1].apart)
      assert.equal("10 behind", groupAt(view, 14).characters[1].apart)
      assert.is_false(groupAt(view, 14).characters[1].canPlay)
      assert.is_nil(groupAt(view, 24).characters[1].apart)
    end)

    it("leave out Characters the Roster hides", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simba", 30 } })
      clients[2]:logout()
      net:step(net:now() + 31 * 24 * 60 * 60)
      net:run(5)
      local view = clients[1].core:dungeons()
      assert.is_nil(groupAt(view, 30))
    end)
  end)

  describe("dungeons", function()
    it("say whether you fit, need levels or have outlevelled them", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local view = clients[1].core:dungeons()
      local function you(name) return barFor(view, name).tooltip.you end
      assert.equal("You fit", you("Shadowfang Keep"))
      assert.equal("You need 34 more levels", you("Scholomance"))
      assert.equal("You've outlevelled it", you("Ragefire Chasm"))
      assert.is_true(barFor(view, "Shadowfang Keep").fits)
    end)

    it("show a dot per Member who fits, their Character closest to your level", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simba", 25 }, { "Simbad", 29 }, { "Simone", 41 } })
      playAlt(net, clients[3], "Simbalt", 23)
      clients[2]:play({ lastName = "Stormgaard" })
      net:run(70)
      local bar = barFor(clients[1].core:dungeons(), "Shadowfang Keep")
      assert.equal(2, #bar.dots)
      local fitters = {}
      for i, fitter in ipairs(bar.tooltip.fitters) do
        fitters[i] = ("%s %s %d"):format(fitter.member, fitter.fullName, fitter.level)
      end
      table.sort(fitters)
      assert.same({ "Simba Simba Stormgaard 25", "Simbad Simbalt 23" }, fitters)
    end)

    it("say who fits but is far from you, and who is almost there", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Simba", 30 }, { "Simone", 20 } })
      local tooltip = barFor(clients[1].core:dungeons(), "Shadowfang Keep").tooltip
      assert.equal(1, #tooltip.fitters)
      assert.equal("fits, but 6 levels from you", tooltip.fitters[1].far)
      assert.equal("Almost: Simone (2 short)", tooltip.almost)
    end)

    it("mark the ones you've outlevelled", function()
      local _, clients = crew({ { "Gahz", 24 } })
      local view = clients[1].core:dungeons()
      assert.is_true(barFor(view, "Ragefire Chasm").past)
      assert.is_false(barFor(view, "Shadowfang Keep").past)
      assert.is_false(barFor(view, "Scholomance").past)
    end)

    it("link each bar and the Members on the line who fit it, both ways", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Mira", 20 }, { "Tor", 40 } })
      local view = clients[1].core:dungeons()
      local function index(list, item)
        for i, x in ipairs(list) do if x == item then return i end end
      end
      local sfk, you, mira, tor = barFor(view, "Shadowfang Keep"), groupAt(view, 24), groupAt(view, 20), groupAt(view, 40)
      local wc = barFor(view, "Wailing Caverns")
      assert.same({ index(view.groups, you) }, sfk.groups)
      assert.same(sorted({ index(view.groups, you), index(view.groups, mira) }), sorted(wc.groups))
      assert.truthy(index(you.bars, index(view.bars, sfk)))
      assert.truthy(index(mira.bars, index(view.bars, wc)))
      assert.is_nil(index(mira.bars, index(view.bars, sfk)))
      for _, b in ipairs(tor.bars) do
        local bar = view.bars[b]
        assert.truthy(bar.from <= 40 and bar.to >= 40, bar.name)
      end
    end)

    it("mark new Forever dungeons and the attunement, and hide raids", function()
      local _, clients = crew({ { "Gahz", 57 } })
      local view = clients[1].core:dungeons()
      assert.is_true(barFor(view, "Blackmaw Hold").forever)
      assert.equal("New in WoW: Forever", barFor(view, "Blackmaw Hold").tooltip.forever)
      local shown = entries(view)
      assert.equal("attunement", shown["Onyxia attunement"].kind)
      assert.is_nil(shown["Molten Core"])
      assert.is_nil(shown["Hyjal Summit"])
    end)

    it("keep dungeon labels inside their level cells and full names in the tooltip", function()
      local _, clients = crew({ { "Gahz", 58 }, { "Simba", 60 } })
      local view = clients[1].core:dungeons()
      local step = view.ticks[2].x - view.ticks[1].x
      for _, bar in ipairs(view.bars) do
        if bar.kind ~= "raids" then
          assert.equal(view.ticks[bar.from].x - step / 2, bar.x, bar.name)
          assert.equal((bar.to - bar.from + 1) * step, bar.width, bar.name)
          assert.equal(bar.name, bar.tooltip.title)
          assert.truthy(#bar.label * 6 + 12 <= bar.width, bar.name)
        end
      end
      assert.equal("UBRS", barFor(view, "Upper Blackrock Spire").label)
      assert.equal("Scholo", barFor(view, "Scholomance").label)
      local terrace = barFor(view, "Shaper's Terrace")
      assert.is_false(terrace.showForever)
      assert.is_true(terrace.forever)
      assert.equal("New in WoW: Forever", terrace.tooltip.forever)
      assert.equal("Blackrock Depths", barFor(view, "Blackrock Depths").label)
    end)

    it("give every dungeon shown a lane, as many as they need, the ones you fit first", function()
      local _, clients = crew({ { "Gahz", 58 } })
      local view = clients[1].core:dungeons()
      local shown = 0
      for _, dungeon in ipairs(load().Core.DUNGEONS) do
        if dungeon.kind ~= "raid" then shown = shown + 1 end
      end
      assert.equal(shown, #view.bars)
      assert.truthy(view.lanes > 5)
      local most = 0
      for _, bar in ipairs(view.bars) do
        assert.truthy(bar.lane >= 1 and bar.lane <= view.lanes, bar.name)
        most = math.max(most, bar.lane)
      end
      assert.equal(view.lanes, most)
      for i, a in ipairs(view.bars) do
        for j = i + 1, #view.bars do
          local b = view.bars[j]
          if a.lane == b.lane then
            assert.truthy(a.x + a.width <= b.x or b.x + b.width <= a.x, ("%s and %s overlap"):format(a.name, b.name))
          end
        end
      end
      for _, a in ipairs(view.bars) do
        for _, b in ipairs(view.bars) do
          if a.fits and not b.fits and a.x < b.x + b.width and b.x < a.x + a.width then
            assert.truthy(a.lane < b.lane, ("%s below %s"):format(a.name, b.name))
          end
        end
      end
    end)
  end)

  describe("a crowd around one level", function()
    it("keeps labels in at most 4 rows, merged per level", function()
      local members = { { "Gahz", 24 } }
      local names = { "Bartholomew", "Krogg", "Theodora", "Wilhelmina", "Ulfric", "Sven", "Mirabelle",
        "Annaliese", "Simba", "Simbad", "Simone" }
      local levels = { 24, 25, 25, 24, 23, 24, 26, 22, 25, 27, 21 }
      for i, name in ipairs(names) do members[#members + 1] = { name, levels[i] } end
      local _, clients = crew(members)
      local view = clients[1].core:dungeons(function(label) return #label * 7 end)

      local seen, rows = {}, {}
      for _, group in ipairs(view.groups) do
        assert.is_nil(seen[group.level], "one group per level")
        seen[group.level] = true
        if group.row then
          assert.truthy(group.row >= 1 and group.row <= 4)
          rows[group.row] = rows[group.row] or {}
          table.insert(rows[group.row], group)
        else
          assert.truthy(group.count >= 1)
        end
      end
      for _, row in pairs(rows) do
        for i, a in ipairs(row) do
          for j = i + 1, #row do
            local b = row[j]
            assert.truthy(a.labelX + a.labelWidth <= b.labelX or b.labelX + b.labelWidth <= a.labelX)
          end
        end
      end
      for _, bar in ipairs(view.bars) do assert.truthy(bar.lane >= 1 and bar.lane <= view.lanes) end
      assert.equal(1, groupAt(view, 24).row)
    end)

    it("says how many label rows are used, so the rest give their room to the lanes", function()
      local _, alone = crew({ { "Gahz", 24 } })
      assert.equal(1, alone[1].core:dungeons().rows)
      local members = { { "Gahz", 24 } }
      for i, name in ipairs({ "Bartholomew", "Theodora", "Wilhelmina", "Mirabelle" }) do
        members[#members + 1] = { name, 24 + i }
      end
      local _, clients = crew(members)
      local view = clients[1].core:dungeons(function(label) return #label * 7 end)
      local most = 0
      for _, group in ipairs(view.groups) do most = math.max(most, group.row or 0) end
      assert.equal(most, view.rows)
      assert.truthy(view.rows > 1)
    end)
  end)
  describe("selecting Members", function()
    it("outlines the dungeons you and the Member fit, and fades the rest", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Simba", 25 }, { "Simbad", 30 } })
      local view = clients[1].core:dungeons(nil, { idOf(clients, 2) })
      local shared = {}
      for name, entry in pairs(entries(view)) do
        assert.equal(not entry.shared, entry.faded, name)
        if entry.shared then shared[name] = true end
      end
      assert.same({ "Blackfathom Deeps", "Excavation Site", "Shadowfang Keep", "The Deadmines", "The Stockade" },
        sorted(shared))
      assert.is_false(groupAt(view, 24).faded)
      assert.is_false(groupAt(view, 25).faded)
      assert.is_true(groupAt(view, 30).faded)
      assert.same({ idOf(clients, 2) }, view.selected)
      assert.equal("Clear", view.clear)
    end)

    it("fades every dungeon when none fits you both", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Simone", 41 } })
      local view = clients[1].core:dungeons(nil, { idOf(clients, 2) })
      for name, entry in pairs(entries(view)) do assert.is_true(entry.faded, name) end
    end)

    it("counts any of a selected Member's Characters, and every selected Member", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simone", 41 }, { "Oskar", 60 } })
      playAlt(net, clients[2], "Simonette", 25)
      local view = clients[1].core:dungeons(nil, { idOf(clients, 2) })
      assert.is_true(entries(view)["Shadowfang Keep"].shared)

      local both = clients[1].core:dungeons(nil, { idOf(clients, 2), idOf(clients, 3) })
      for name, entry in pairs(entries(both)) do assert.is_false(entry.shared, name) end
    end)

    it("ignores Members it doesn't know, and is off with nothing selected", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Simba", 25 } })
      local view = clients[1].core:dungeons(nil, { "nobody" })
      assert.same({}, view.selected)
      assert.is_nil(view.clear)
      for name, entry in pairs(entries(view)) do
        assert.is_false(entry.faded, name)
        assert.is_false(entry.shared, name)
      end
      assert.is_false(groupAt(view, 25).faded)
    end)

    it("gives each label the Members a click selects: everyone merged in it, never you", function()
      local _, clients = crew({ { "Gahz", 24 }, { "Ann", 24 }, { "Simba", 25 }, { "Krogg", 25 } })
      local view = clients[1].core:dungeons()
      local merged = groupAt(view, 25).memberIds
      table.sort(merged)
      local expected = { idOf(clients, 3), idOf(clients, 4) }
      table.sort(expected)
      assert.same(expected, merged)
      assert.same({ idOf(clients, 2) }, groupAt(view, 24).memberIds)
    end)

    it("selects on click, adds on shift-click, and clears on the same click again", function()
      local ns = load()
      local select = ns.Core.selectDungeons
      assert.same({ "a" }, select({}, { "a" }))
      assert.same({ "b" }, select({ "a" }, { "b" }))
      assert.same({ "a", "b" }, select({ "a" }, { "b" }, true))
      assert.same({ "a", "b" }, select({ "a" }, { "a", "b" }, true))
      assert.same({}, select({ "a" }, { "a" }))
      assert.same({}, select({ "a", "b" }, { "b", "a" }))
      assert.same({ "a", "b" }, select({ "a", "b" }, { "a" }, true))
      assert.same({ "a" }, select({ "a" }, {}))
      assert.same({ "a" }, select({ "a" }, {}, true))
    end)
  end)

  describe("the Show menu", function()
    it("keeps its choices across a reload", function()
      local _, clients = crew({ { "Gahz", 24 } })
      clients[1].core:setSetting("dungeonsRaids", true)
      clients[1].core:setSetting("dungeonsOffline", false)
      clients[1]:reload()
      local view = clients[1].core:dungeons()
      assert.is_true(view.show.sections[2].options[3].value)
      assert.is_false(view.show.sections[1].options[1].value)
      assert.is_not_nil(entries(view)["Raids 5"])
    end)

    it("leaves its choices off the Settings page", function()
      local _, clients = crew({ { "Gahz", 24 } })
      for _, section in ipairs(clients[1].core:settings()) do
        for _, setting in ipairs(section.settings) do
          assert.is_nil(setting.key:match("^dungeons"), setting.key)
        end
      end
    end)
  end)

  describe("filters", function()
    it("hide offline Members' Characters, and say how many", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simba", 27 }, { "Simone", 41 }, { "Oskar", 50 } })
      clients[3]:logout()
      clients[4]:logout()
      net:run(5)
      clients[1].core:setSetting("dungeonsOffline", false)
      local view = clients[1].core:dungeons()
      assert.is_not_nil(groupAt(view, 27))
      assert.is_nil(groupAt(view, 41))
      assert.is_nil(groupAt(view, 50))
      assert.equal("2 offline hidden", view.hidden)
    end)

    it("show Alts when asked, yours too", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simbad", 27 } })
      playAlt(net, clients[2], "Simbalt", 22)
      clients[2].character = character("Simbonus", 10)
      clients[2]:play()
      playAlt(net, clients[1], "Gahzalt", 30)
      local hidden = clients[1].core:dungeons()
      assert.is_nil(groupAt(hidden, 22))
      assert.is_nil(groupAt(hidden, 24))
      assert.equal("1 alt hidden", hidden.hidden)

      clients[1].core:setSetting("dungeonsAlts", true)
      local view = clients[1].core:dungeons()
      assert.is_not_nil(groupAt(view, 22))
      assert.is_not_nil(groupAt(view, 10))
      assert.equal("You", groupAt(view, 24).label)
      assert.is_nil(view.hidden)
    end)

    it("word the hidden note for every combination", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simbad", 27 }, { "Simone", 41 } })
      playAlt(net, clients[2], "Simbalt", 22)
      clients[2].character = character("Simbonus", 10)
      clients[2]:play()
      playAlt(net, clients[3], "Simonette", 19)
      clients[3]:logout()
      net:run(5)
      local core = clients[1].core
      local function note(offline, alts)
        core:setSetting("dungeonsOffline", offline)
        core:setSetting("dungeonsAlts", alts)
        return core:dungeons().hidden
      end
      assert.equal("2 alts hidden", note(true, false))
      assert.equal("1 alt, 1 offline hidden", note(false, false))
      assert.equal("1 offline hidden", note(false, true))
      assert.is_nil(note(true, true))
    end)

    it("leave who fits counting everyone", function()
      local net, clients = crew({ { "Gahz", 24 }, { "Simba", 25 } })
      clients[2]:logout()
      net:run(5)
      clients[1].core:setSetting("dungeonsOffline", false)
      local view = clients[1].core:dungeons()
      assert.equal(1, entries(view)["Shadowfang Keep"].count)
    end)

    it("hide attunements when off", function()
      local _, clients = crew({ { "Gahz", 57 } })
      assert.is_not_nil(entries(clients[1].core:dungeons())["Onyxia attunement"])
      clients[1].core:setSetting("dungeonsAttunements", false)
      assert.is_nil(entries(clients[1].core:dungeons())["Onyxia attunement"])
    end)

    it("show raids as one entry at 60, listing each raid", function()
      local _, clients = crew({ { "Gahz", 60 }, { "Oskar", 60 } })
      assert.is_nil(entries(clients[1].core:dungeons())["Raids 5"])
      clients[1].core:setSetting("dungeonsRaids", true)
      local view = clients[1].core:dungeons()
      local raids = entries(view)["Raids 5"]
      assert.equal("raids", raids.kind)
      assert.equal(60, raids.from)
      assert.is_true(raids.fits)
      assert.equal(1, raids.count)
      assert.is_nil(entries(view)["Molten Core"])
      assert.equal("Raids at 60", raids.tooltip.title)
      local listed = {}
      for i, raid in ipairs(raids.tooltip.raids) do
        listed[i] = ("%s · %s%s"):format(raid.name, raid.detail, raid.forever and " forever" or "")
      end
      assert.same({
        "Molten Core · 40-player · Blackrock Mountain",
        "Onyxia's Lair · 40-player · Dustwallow Marsh",
        "Zul'Gurub · 20-player · Stranglethorn Vale",
        "The Barrow Deeps · 10-player · Mount Hyjal forever",
        "Hyjal Summit · 20-player · Mount Hyjal forever",
      }, listed)
    end)

    it("keep only dungeons near your level, and mark the stretches left empty", function()
      local _, clients = crew({ { "Gahz", 40 } })
      local core = clients[1].core
      assert.is_nil(core:dungeons().empty)
      core:setSetting("dungeonsNear", true)
      local view = core:dungeons()
      for name, entry in pairs(entries(view)) do
        assert.truthy(entry.to >= 30 and entry.from <= 50, name)
      end
      assert.is_not_nil(entries(view)["Shadowfang Keep"])
      assert.is_nil(entries(view)["Scholomance"])
      assert.is_nil(entries(view)["Ragefire Chasm"])

      assert.equal("No dungeons shown at these levels", view.empty.text)
      assert.equal("Show all levels", view.empty.action)
      assert.equal("dungeonsNear", view.empty.setting)
      local xOf = function(level) return view.ticks[level].x end
      local function inSpan(x)
        for _, span in ipairs(view.empty.spans) do
          if x >= span.left and x <= span.right then return true end
        end
        return false
      end
      assert.is_true(inSpan(xOf(5)))
      assert.is_true(inSpan(xOf(15)))
      assert.is_false(inSpan(xOf(40)))
      for _, span in ipairs(view.empty.spans) do
        for _, item in ipairs(view.bars) do
          assert.truthy(span.right <= item.x or span.left >= item.x + item.width)
        end
      end
    end)
  end)

  describe("Crew quests", function()
    local DEFIAS, CAPTAIN, SIGN, SCARLET, MOLTEN = 155, 214, 721, 1050, 7848
    local TITLES = {
      [DEFIAS] = "The Defias Brotherhood",
      [CAPTAIN] = "Red Silk Bandanas",
      [SIGN] = "A Sign of Hope",
      [SCARLET] = "Mythology of the Titans",
      [MOLTEN] = "Attunement to the Core",
    }

    local function questCrew(members)
      local ns = load()
      local net = ns.FakeNet.new({ questTitles = TITLES })
      local clients = {}
      for i, member in ipairs(members) do
        clients[i] = net:add(member[1], { character = character(member[1], member[2]) }):login()
      end
      local code = clients[1]:join()
      for i = 2, #clients do clients[i]:join(code) end
      net:run(20)
      return net, clients
    end

    local function log(...)
      local headers, quests, headerOf = {}, {}, {}
      for i = 1, select("#", ...) do
        local quest = select(i, ...)
        if not headerOf[quest[3]] then
          headers[#headers + 1] = quest[3]
          headerOf[quest[3]] = #headers
        end
        quests[#quests + 1] = { id = quest[1], level = quest[2], header = headerOf[quest[3]] }
      end
      return { headers = headers, quests = quests }
    end

    local function holders(quest)
      local names = {}
      for i, holder in ipairs(quest.holders) do names[i] = holder.name end
      return table.concat(names, ", ")
    end

    it("counts the quests in Crew logs filed under the dungeon, and names them and who has them", function()
      local net, c = questCrew({ { "Ann", 20 }, { "Bob", 21 }, { "Cat", 22 } })
      c[1]:quests(log({ CAPTAIN, 24, "The Deadmines" }, { DEFIAS, 18, "Westfall" }))
      c[2]:quests(log({ CAPTAIN, 24, "The Deadmines" }, { DEFIAS, 22, "The Deadmines" }))
      c[3]:quests(log({ SIGN, 42, "Uldaman" }))
      net:run(70)

      local view = c[1].core:dungeons()
      local deadmines = barFor(view, "The Deadmines")
      assert.equal("2 quests", deadmines.questsText)
      local tip = deadmines.tooltip.quests
      assert.equal("2 quests for it in the Crew", tip.title)
      assert.equal(2, #tip.list)
      assert.equal("The Defias Brotherhood", tip.list[1].title)
      assert.equal("Bob", holders(tip.list[1]))
      assert.equal("Red Silk Bandanas", tip.list[2].title)
      assert.equal("You, Bob", holders(tip.list[2]))
      assert.is_true(tip.list[2].holders[1].you)
      assert.equal("WARRIOR", tip.list[2].holders[2].classFilename)

      assert.equal("1 quest", barFor(view, "Uldaman").questsText)
      assert.equal("1 quest for it in the Crew", barFor(view, "Uldaman").tooltip.quests.title)
      assert.is_nil(barFor(view, "Wailing Caverns").questsText)
      assert.is_nil(barFor(view, "Wailing Caverns").tooltip.quests)
    end)

    it("shows a Scarlet Monastery quest on every wing", function()
      local net, c = questCrew({ { "Ann", 30 }, { "Bob", 31 } })
      c[2]:quests(log({ SCARLET, 38, "Scarlet Monastery" }))
      net:run(70)
      local view = c[1].core:dungeons()
      for _, wing in ipairs({ "SM Graveyard", "SM Library", "SM Armory", "SM Cathedral" }) do
        assert.equal("1 quest", barFor(view, wing).questsText, wing)
      end
    end)

    it("shows a Blackrock Spire quest on both Lower and Upper", function()
      local net, c = questCrew({ { "Ann", 56 }, { "Bob", 57 } })
      c[2]:quests(log({ SIGN, 57, "Blackrock Spire" }))
      net:run(70)
      local view = c[1].core:dungeons()
      assert.equal("1 quest", barFor(view, "Lower Blackrock Spire").questsText)
      assert.equal("1 quest", barFor(view, "Upper Blackrock Spire").questsText)
    end)

    it("collects raid quests on the Raids bar", function()
      local net, c = questCrew({ { "Ann", 60 }, { "Bob", 60 } })
      c[2]:quests(log({ MOLTEN, 60, "Molten Core" }))
      net:run(70)
      c[1].core:setSetting("dungeonsRaids", true)
      local raids
      for _, bar in ipairs(c[1].core:dungeons().bars) do
        if bar.kind == "raids" then raids = bar end
      end
      assert.equal("1 quest", raids.questsText)
      assert.equal("Attunement to the Core", raids.tooltip.quests.list[1].title)
    end)
  end)
end)
