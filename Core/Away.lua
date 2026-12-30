local _, ns = ...

local AwayStories = {}
ns.AwayStories = AwayStories

local BUSY = 5
local NOT_IN_FEED = { claimed = true, given = true, catches = true, squares = true }
local CARDS = 2
local LEVEL_LEADS = { "moonfall", "harvestHill", "lanternQuay", "frostwatch", "trail" }
local LEVEL_CARDS = { "glowcapGrove", "amberBridge", "crystalMine", "snowboundInn", "forest" }

local function nextScene(rotation, key, choices)
  local index = math.floor(tonumber(rotation[key]) or 0) % #choices + 1
  rotation[key] = index
  return choices[index]
end

local function characterNews(news, member, character)
  local name = member.displayName
  if character.label then name = name .. " (" .. character.label .. ")" end
  if character.maxLevel then
    local title = name .. " reached " .. character.level
    news[#news + 1] = { kind = "maxLevel", label = "MAX LEVEL", scene = "summit", title = title, text = title,
      action = character.cheer, memberId = member.memberId }
  elseif character.level then
    local detail = character.from and ("Level %d to %d"):format(character.from, character.level)
      or "New Character at level " .. character.level
    local levelDetail = character.new and "Level " .. character.level or detail
    if character.label then levelDetail = character.label .. " · " .. levelDetail end
    news[#news + 1] = {
      kind = character.new and "newCharacter" or "ding", name = name, detail = detail,
      displayName = member.displayName, levelDetail = levelDetail,
      levelsGained = character.from and character.level - character.from or 0,
      text = name .. " · " .. detail, action = character.cheer, memberId = member.memberId,
    }
  end
  if character.deaths then
    local count = character.deaths
    local times = count == 1 and "" or count == 2 and " twice" or (" %d times"):format(count)
    news[#news + 1] = {
      kind = "death", text = name .. " died" .. times, action = character.respects, memberId = member.memberId,
    }
  end
end

local function dressStories(stories, roster, goals)
  local lead = stories.lead
  local cast = {}
  for _, row in ipairs(roster) do
    local figure = { classFilename = row.classFilename, hat = row.hat, race = row.race, sex = row.sex, pet = row.pet }
    cast[row.memberId] = figure
    if stories.updateScene and row.own then stories.updateScene.figure = figure end
    if lead and lead.kind == "goal" and goals:clearedWith(lead.title, row.memberId) then
      if not lead.figure then lead.figure = figure
      elseif not lead.companion then lead.companion = figure end
    end
  end
  if lead and lead.memberId then lead.figure = cast[lead.memberId] end
  for _, card in ipairs(stories.cards) do card.figure = cast[card.memberId] end
  if stories.backdrop then stories.rows[1].figure = cast[stories.rows[1].memberId] end
end

local function memberNews(news, members)
  for _, member in ipairs(members) do
    for _, entry in ipairs(member.highlights) do
      if entry.kind == "joined" then
        news[#news + 1] = {
          kind = entry.kind, memberId = member.memberId, scene = "meadow", label = "NEW MEMBER",
          title = entry.text, text = entry.text, action = member.welcome,
        }
      elseif entry.kind == "left" then
        news[#news + 1] = { kind = entry.kind, text = entry.text }
      end
    end
    if member.legacyPoints then
      news[#news + 1] = { kind = "legacyPoints", text = member.displayName .. " reached " .. member.legacyPoints }
    end
    for _, character in ipairs(member.characters) do characterNews(news, member, character) end
  end
end

local function collect(summary)
  local news = {}
  for _, goal in ipairs(summary.goals) do
    local item = { kind = goal.kind, text = goal.text, glyph = goal.glyph }
    if goal.instance then
      item.title, item.detail, item.label = goal.instance, "Your Crew's first clear", "CREW TROPHY"
      item.scene = goal.instance == "The Deadmines" and "harbour" or "dungeon"
    end
    news[#news + 1] = item
  end
  for _, catch in ipairs(summary.catches) do
    news[#news + 1] = {
      scene = catch.fish and "lake" or nil, kind = catch.kind, text = catch.text, icon = catch.icon,
      name = catch.who, detail = catch.fish and "Caught " .. catch.fish, action = catch.cheer, memberId = catch.memberId,
    }
  end
  for _, entry in ipairs(summary.professions) do
    local key = entry.cheer and entry.cheer.key
    news[#news + 1] = {
      kind = entry.kind, text = entry.text, action = entry.cheer, memberId = key and key.memberId,
      scene = key and ns.Professions.workOf(key.skillLine) == "blacksmithing" and "forge" or nil,
    }
  end
  for _, spare in ipairs(summary.spares) do
    news[#news + 1] = { scene = spare.kind == "given" and "mail" or nil, kind = spare.kind, text = spare.text }
  end
  memberNews(news, summary.members)
  for _, notice in ipairs(summary.noticed) do
    news[#news + 1] = { text = notice.text, reaction = notice.reaction, memberId = notice.memberId }
  end
  if summary.squares then news[#news + 1] = { kind = "squares", text = summary.squares } end
  return news
end

local function leadStory(news, rotation)
  local first, gain
  for _, item in ipairs(news) do
    if item.kind == "maxLevel" and #news > BUSY then return item end
    if item.title and not first then first = item end
    if item.levelsGained and (not gain or item.levelsGained > gain.levelsGained) then gain = item end
  end
  if first or not gain then return first end
  gain.title, gain.detail = gain.displayName, gain.levelDetail
  if gain.kind == "newCharacter" then
    gain.scene, gain.label = "meadow", "NEW CHARACTER"
  else
    gain.scene, gain.label = nextScene(rotation, "lead", LEVEL_LEADS), "LEVEL UP"
  end
  return gain
end

local function arrange(summary, roster, goals, rotation)
  local news = collect(summary)
  local stories = { total = #news, cards = {}, rows = {} }
  if not summary.camp then
    stories.rows = news
    return stories
  end

  local fireside = summary.camp.season == "winter" and "winter" or "quiet"
  if #news == 0 and summary.update then stories.updateScene = { scene = fireside } end
  stories.lead = leadStory(news, rotation)
  if #news == 1 then
    if news[1].reaction then stories.backdrop = fireside end
    if news[1].kind == "death" then stories.backdrop = "rain" end
  end
  local illustrated = {}
  for _, item in ipairs(news) do
    if item ~= stories.lead then
      local room = #news <= BUSY and not item.title and #stories.cards < CARDS
      if room and item.levelsGained ~= nil then item.scene = nextScene(rotation, "card", LEVEL_CARDS) end
      if room and item.scene and not illustrated[item.scene] then
        illustrated[item.scene] = true
        stories.cards[#stories.cards + 1] = item
      else
        stories.rows[#stories.rows + 1] = item
      end
    end
  end
  dressStories(stories, roster, goals)
  return stories
end

function AwayStories.build(summary, roster, goals, rotation)
  local stories = arrange(summary, roster, goals, rotation)
  stories.pageSize = 4
  local extra = #stories.rows - stories.pageSize
  for i = stories.pageSize + 1, #stories.rows do
    if NOT_IN_FEED[stories.rows[i].kind] then stories.paged = true end
  end
  if extra > 0 and not stories.paged then stories.more = extra .. " more in Feed" end
  return stories
end
