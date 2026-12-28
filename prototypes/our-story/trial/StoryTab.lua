local _, ns = ...

local SITES = { dev = "http://localhost:5180", live = "https://bffcamp.com" }
local site = "dev"
local kit = { live = true }
local page
local drawnAs

local function counted(number, one, many)
  return ("%d %s"):format(number, number == 1 and one or many)
end

local function size(set)
  local count = 0
  for _ in pairs(set) do count = count + 1 end
  return count
end

local function facts()
  local diary = ns.core:diary()
  local days, zones = {}, {}
  for _, byDay in pairs(diary.zones) do
    for day, text in pairs(byDay) do
      days[day] = true
      for zone in text:gmatch("(%d+):") do zones[zone] = true end
    end
  end
  for _, byDay in pairs(diary.milestones) do
    for day in pairs(byDay) do days[day] = true end
  end
  local friends = 0
  local ledger = ns.core.session.ledger
  for id, record in ledger:records() do
    if id ~= ledger:memberId() and not record.left then friends = friends + 1 end
  end
  kit.title = counted(math.max(1, size(days)), "day together", "days together")
  kit.facts = ("%s, %s and %s"):format(counted(size(zones), "zone", "zones"),
    counted(#diary.clears, "dungeon clear", "dungeon clears"), counted(friends, "friend", "friends"))
end

local function activeFirst(crews, code)
  for i, crew in ipairs(crews) do
    if crew.code == code then return table.insert(crews, 1, table.remove(crews, i)) end
  end
end

local function makeLink()
  local version = C_AddOns.GetAddOnMetadata("BFF", "Version")
  local content = ns.StoryExport.table(BFF_DB, GetServerTime(), version and version:match("%d+%.%d+%.%d+"))
  activeFirst(content.crews.list, ns.core:crew().code)
  kit.link = ns.StoryExport.link(content):gsub("^https?://[^/]+", SITES[site])
end

local function keepsDiary()
  for _, section in ipairs(ns.core:settings()) do
    for _, setting in ipairs(section.settings) do
      if setting.key == "diary" then return setting.value end
    end
  end
end

local function selectLink()
  kit.box:SetCursorPosition(0)
  kit.box:SetFocus()
  kit.box:HighlightText()
end

local function listen(box, link, hint)
  box:SetScript("OnKeyDown", function(_, key)
    if key == "C" and (IsControlKeyDown() or IsMetaKeyDown()) then
      hint:SetText("Copied. Now paste it into your browser.")
      hint:SetTextColor(unpack(ns.Skin.ONLINE))
    end
  end)
  box:SetScript("OnTextChanged", function(self, byUser)
    if byUser then
      self:SetText(link)
      self:HighlightText()
    end
  end)
  box:SetScript("OnEditFocusGained", box.HighlightText)
end

local Tab = {}
ns.StoryTab = Tab

function Tab.draw(shownPage)
  local isKept = keepsDiary()
  local wanted = table.concat({ shownPage.width, shownPage.height, ns.core:crew().code, tostring(isKept), site }, "|")
  if drawnAs == wanted then return end
  page = shownPage
  if not ns.StoryPage then
    ns.makeStoryPage(ns, kit)
    page.frame:HookScript("OnHide", function() drawnAs = nil end)
  end
  facts()
  makeLink()
  kit.spins = drawnAs == nil
  kit.state = isKept and "ready" or "off"
  ns.StoryPage.draw(page)
  listen(kit.box, kit.link, kit.hint)
  selectLink()
  drawnAs = wanted
end

kit.keepDiary = function()
  ns.core:setSetting("diary", true)
  ns.Panel.refresh()
end

SLASH_BFFSITE1 = "/bffsite"
SlashCmdList.BFFSITE = function(input)
  site = SITES[input:lower()] and input:lower() or site
  print(("BFF trial: the link goes to %s. Change it with /bffsite dev or /bffsite live."):format(SITES[site]))
  if ns.core and ns.core:crew() then ns.Panel.show("story") end
end
