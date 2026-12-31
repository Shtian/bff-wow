local CHANGELOG = [[
# Changelog

## 2.1.0-beta-a1b2c3d
<sub>2026-12-31</sub>

Beta: what's next.

- *(patch)*
  The window opens bigger.

  It stays where you left it.

  And as big.

- *(patch)* Fixed the icon.

- *(minor)*
  Weekly missions: small things to do.

  Eight a week.

## 2.0.0
<sub>2026-12-01</sub>

- *(major)* Internal: the protocol changed.
- *(patch)* Internal: a development command.
- *(patch)* Fixed the toast. It stays on screen.

## 1.0.1
<sub>2026-11-05</sub>

- *(patch)* Internal: tidied up.
]]

local function rewrite(releases)
  local path = os.tmpname()
  local file = assert(io.open(path, "w"))
  file:write(CHANGELOG)
  file:close()
  local pipe = assert(io.popen(("node scripts/curseforge-changelog.mjs %d < %s"):format(releases, path)))
  local text = pipe:read("*a")
  pipe:close()
  os.remove(path)
  return text
end

describe("The CurseForge changelog", function()
  it("groups entries under dated headings, without HTML or blank lines inside a list", function()
    assert.are.equal(table.concat({
      "## 2.1.0 beta (a1b2c3d) – 31 December 2026",
      "",
      "*Beta: what's next.*",
      "",
      "### New",
      "",
      "- **Weekly missions: small things to do**  ",
      "  Eight a week.",
      "",
      "### Improvements and fixes",
      "",
      "- **The window opens bigger**  ",
      "  It stays where you left it.  ",
      "  And as big.",
      "- **Fixed the icon**",
      "",
      "## 2.0.0 – 1 December 2026",
      "",
      "### Big update",
      "",
      "- **The protocol changed**",
      "",
      "### Improvements and fixes",
      "",
      "- **Fixed the toast**  ",
      "  It stays on screen.",
      "",
      "## 1.0.1 – 5 November 2026",
      "",
      "Work behind the scenes. Nothing changes in game.",
      "",
    }, "\n"), rewrite(3))
  end)

  it("links to the full changelog when it leaves releases out", function()
    local text = rewrite(1)
    assert.is_nil(text:find("2.0.0", 1, true))
    assert.is_truthy(text:find("[full changelog](https://github.com/", 1, true))
  end)
end)
