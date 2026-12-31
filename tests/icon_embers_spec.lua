local function region()
  local r = { scripts = {}, shown = true, alpha = 1 }
  function r:SetScript(name, fn) self.scripts[name] = fn end
  function r:HookScript(name, fn) self.scripts[name] = fn end
  function r:Show() self.shown = true end
  function r:Hide() self.shown = false end
  function r:SetAlpha(alpha) self.alpha = alpha end
  function r:SetTexture() end
  function r:SetAllPoints() end
  function r:SetTexCoord(left, _, top) self.at = left .. "," .. top end
  return r
end

local function attached()
  local button, lit, highlight, driver = region(), region(), region(), region()
  function button:CreateTexture() return lit end
  function button:GetHighlightTexture() return highlight end
  local chunk = assert(loadfile("UI/IconEmbers.lua"))
  setfenv(chunk, setmetatable({ CreateFrame = function() return driver end }, { __index = _G }))
  local ns = {}
  chunk("BFF", ns)
  ns.IconEmbers.attach(button)
  local function play(seconds)
    for _ = 1, seconds * 60 do
      if driver.shown then driver.scripts.OnUpdate(driver, 1 / 60) end
    end
  end
  return button.scripts, lit, driver, play, highlight, button
end

describe("The minimap icon's embers", function()
  it("rests unlit, with nothing running and no highlight over it", function()
    local _, lit, driver, _, highlight = attached()
    assert.equal(0, lit.alpha)
    assert.is_false(driver.shown)
    assert.equal(0, highlight.alpha)
  end)

  it("lights up and plays every frame while hovered", function()
    local on, lit, _, play = attached()
    on.OnEnter()
    play(0.5)
    assert.equal(1, lit.alpha)
    local seen, count = {}, 0
    for _ = 1, 120 do
      play(1 / 60)
      if not seen[lit.at] then seen[lit.at], count = true, count + 1 end
    end
    assert.equal(32, count)
  end)

  it("shows the whole icon while pressed, as the icon under it does", function()
    local on, lit, _, play, _, button = attached()
    on.OnEnter()
    play(1 / 60)
    local cropped = lit.at
    button.isMouseDown = true
    play(1 / 60)
    assert.equal("0,0", lit.at)
    assert.is_not.equal(cropped, lit.at)
  end)

  it("fades out and stops when the mouse leaves", function()
    local on, lit, driver, play = attached()
    on.OnEnter()
    play(0.5)
    on.OnLeave()
    play(0.25)
    assert.is_true(lit.alpha > 0 and lit.alpha < 1)
    play(0.5)
    assert.equal(0, lit.alpha)
    assert.is_false(driver.shown)
  end)

  it("goes dark at once when the button hides under the mouse", function()
    local on, lit, driver, play = attached()
    on.OnEnter()
    play(0.5)
    on.OnHide()
    assert.equal(0, lit.alpha)
    assert.is_false(driver.shown)
  end)
end)
