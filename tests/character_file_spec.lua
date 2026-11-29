local load = require("tests.load")

describe("The per-Character file", function()
  local CharacterFile
  before_each(function() CharacterFile = load().CharacterFile end)

  it("starts empty with no file yet", function()
    assert.same({ guid = "Player-1-0000AAAA" }, CharacterFile.claim(nil, "Player-1-0000AAAA"))
  end)

  it("keeps a file written for this Character", function()
    local file = { guid = "Player-1-0000AAAA", deaths = 4, syncLog = { "a" } }
    assert.same({ guid = "Player-1-0000AAAA", deaths = 4, syncLog = { "a" } },
      CharacterFile.claim(file, "Player-1-0000AAAA"))
  end)

  it("starts over when a new Character took a deleted Character's name", function()
    local file = { guid = "Player-1-0000AAAA", deaths = 4, deathCounted = true, syncLog = { "a" } }
    assert.same({ guid = "Player-1-0000BBBB" }, CharacterFile.claim(file, "Player-1-0000BBBB"))
  end)

  it("takes over a file from before it knew its Character", function()
    local file = { deaths = 4, syncLog = { "a" } }
    assert.same({ guid = "Player-1-0000AAAA", deaths = 4, syncLog = { "a" } },
      CharacterFile.claim(file, "Player-1-0000AAAA"))
  end)

  it("keeps the file when the GUID can't be read", function()
    local file = { guid = "Player-1-0000AAAA", deaths = 4 }
    assert.same({ guid = "Player-1-0000AAAA", deaths = 4 }, CharacterFile.claim(file, nil))
  end)
end)
