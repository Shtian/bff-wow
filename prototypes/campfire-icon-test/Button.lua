local MOST = 40
local count = 3

local function setCount(wanted)
  count = math.max(0, math.min(MOST, math.floor(wanted)))
  BFFEmberTest_DB.online = count
  ns.Minimap.refresh()
end

ns.VERSION = "test"
ns.MESSAGES = { minimapHidden = "Hidden. Type /ember to show it again." }
ns.say = function(text) print("BFF ember test: " .. text) end
ns.Panel = {
  toggle = function() setCount(count + 1) end,
  show = function() ns.say("this is only a test button.") end,
}

local core = {
  crew = function() return true end,
  rosterCounts = function() return { online = count, members = MOST, canPlay = math.min(count, 2) } end,
  unseen = function() return 0 end,
  isAwayPopupOn = function() return true end,
  isPaused = function() return false end,
  setPaused = function() end,
  isMinimapShown = function() return not BFFEmberTest_DB.hide end,
  minimapIcon = function() return BFFEmberTest_DB end,
}
function core:setMinimapShown(shown)
  BFFEmberTest_DB.hide = not shown or nil
  ns.Minimap.refresh()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
  BFFEmberTest_DB = BFFEmberTest_DB or { minimapPos = 200 }
  count = BFFEmberTest_DB.online or count
  ns.Minimap.start(core)
end)

SLASH_BFFEMBERTEST1 = "/ember"
SlashCmdList.BFFEMBERTEST = function(text)
  local wanted = tonumber(text)
  core:setMinimapShown(true)
  if wanted then setCount(wanted) end
  ns.say(("%d online. Type /ember and a number from 0 to %d, or click the button to add one."):format(count, MOST))
end
