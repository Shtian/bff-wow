local _, ns = ...

local WIDTH, LINE, COLUMNS = 440, 15, 2
local DONE, OPEN = "|cff70e370", "|cffadabb8"

ns.VERSION = "stats test"
ns.Skin = {}

local function panel(name, width, height, title)
  local frame = CreateFrame("Frame", name, UIParent)
  frame:SetSize(width, height)
  frame:SetFrameStrata("HIGH")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  local back = frame:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints()
  back:SetColorTexture(0.055, 0.051, 0.078, 0.92)
  local heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  heading:SetPoint("TOPLEFT", 10, -9)
  heading:SetText(title)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT")
  frame.heading = heading
  return frame
end

function ns.Skin.copyWindow(name, width, height, title, intro)
  local window = panel(name, width, height, title .. ". " .. intro)
  window:SetPoint("CENTER")
  local scroller = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
  scroller:SetPoint("TOPLEFT", 10, -32)
  scroller:SetPoint("BOTTOMRIGHT", -30, 10)
  local box = CreateFrame("EditBox", nil, scroller)
  box:SetMultiLine(true)
  box:SetMaxLetters(0)
  box:SetAutoFocus(false)
  box:SetFontObject("ChatFontSmall")
  box:SetWidth(width - 50)
  box:SetScript("OnEscapePressed", function() window:Hide() end)
  scroller:SetScrollChild(box)
  function window.ShowText(self, text)
    self:Show()
    box:SetText(text)
    box:SetFocus()
    box:HighlightText()
  end
  return window
end

local missions, missionOf = {}, {}
for _, stat in ipairs(ns.StatsWatch.CARD) do
  local mission = missionOf[stat.mission]
  if not mission then
    mission = { name = stat.mission, ids = {} }
    missionOf[stat.mission] = mission
    missions[#missions + 1] = mission
  end
  mission.ids[stat.id] = true
end

local list

local function refresh()
  local latest, done = {}, 0
  for _, change in ipairs(BFFStatsTest_DB.devStats and BFFStatsTest_DB.devStats.log or {}) do latest[change.id] = change end
  for i, mission in ipairs(missions) do
    local change
    for id in pairs(mission.ids) do change = change or latest[id] end
    if change then done = done + 1 end
    list.lines[i]:SetText(change and ("%s%s  %s|r"):format(DONE, mission.name, change.to) or OPEN .. mission.name .. "|r")
  end
  list.heading:SetText(("What counts? %d of %d"):format(done, #missions))
end

local function build()
  local rows = math.ceil(#missions / COLUMNS)
  list = panel("BFFStatsTestList", WIDTH, rows * LINE + 60, "What counts?")
  list:SetPoint("RIGHT", -40, 0)
  list.lines = {}
  for i = 1, #missions do
    local line = list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    line:SetPoint("TOPLEFT", 10 + math.floor((i - 1) / rows) * (WIDTH / COLUMNS), -32 - ((i - 1) % rows) * LINE)
    line:SetWidth(WIDTH / COLUMNS - 14)
    line:SetJustifyH("LEFT")
    line:SetWordWrap(false)
    list.lines[i] = line
  end
  local foot = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  foot:SetPoint("BOTTOMLEFT", 10, 9)
  foot:SetText("Green counts. /reload when done. /bffstats hides this.")
  refresh()
  C_Timer.NewTicker(1, refresh)
end

local function readable(value)
  return not (issecretvalue and issecretvalue(value))
end

local function keepEmote(text, author, guid)
  if not (readable(text) and readable(author) and readable(guid)) then text = "<secret>"
  elseif guid ~= UnitGUID("player") then return end
  local emotes = BFFStatsTest_DB.emotes or {}
  BFFStatsTest_DB.emotes = emotes
  if #emotes < 300 then emotes[#emotes + 1] = { when = date("%Y-%m-%d %H:%M:%S"), text = text } end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CHAT_MSG_TEXT_EMOTE")
events:SetScript("OnEvent", function(_, event, text, author, _, _, _, _, _, _, _, _, _, guid)
  if event == "CHAT_MSG_TEXT_EMOTE" then return keepEmote(text, author, guid) end
  BFFStatsTest_DB = BFFStatsTest_DB or {}
  C_Timer.After(5, function()
    ns.StatsWatch.command("")
    build()
  end)
end)

SLASH_BFFSTATS1 = "/bffstats"
SlashCmdList.BFFSTATS = function(word)
  if word ~= "" then return ns.StatsWatch.command(word) end
  if list then list:SetShown(not list:IsShown()) end
end
