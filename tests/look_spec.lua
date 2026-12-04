local load = require("tests.load")

describe("Race looks", function()
  local Look = load().Look

  it("map each race's file token to its look, both Skyborne to one", function()
    local expected = {
      Human = "human", Dwarf = "dwarf", NightElf = "nightelf", Gnome = "gnome", Orc = "orc", Scourge = "undead",
      Tauren = "tauren", Troll = "troll", Skyborne = "skyborne",
    }
    for raceFile, look in pairs(expected) do
      assert.equal(look, Look.race({ raceFile = raceFile }), raceFile)
    end
  end)

  it("read an unknown, missing or malformed race as the Human look", function()
    for _, character in ipairs({ { raceFile = "Vulpera" }, {}, { raceFile = 7 }, { raceFile = { "Orc" } } }) do
      assert.equal("human", Look.race(character))
    end
    assert.equal("human", Look.race(nil))
    assert.equal("human", Look.race("Orc"))
  end)

  it("give a male or female head only to Humans, Dwarves and Gnomes", function()
    assert.equal("f", Look.sex({ raceFile = "Gnome", sex = 3 }))
    assert.equal("m", Look.sex({ raceFile = "Dwarf", sex = 2 }))
    assert.equal("f", Look.sex({ raceFile = "Vulpera", sex = 3 }))
    assert.is_nil(Look.sex({ raceFile = "Tauren", sex = 3 }))
  end)

  it("give the male head for a missing, unknown or malformed sex", function()
    for _, sex in ipairs({ 1, "f", 4 }) do
      assert.equal("m", Look.sex({ raceFile = "Human", sex = sex }), tostring(sex))
    end
    assert.equal("m", Look.sex({ raceFile = "Human" }))
    assert.equal("m", Look.sex(nil))
  end)
end)
