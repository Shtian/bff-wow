local _, ns = ...

local AwayStories = {}
ns.AwayStories = AwayStories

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
    news[#news + 1] = {
      kind = character.new and "newCharacter" or "ding", scene = "forest", name = name, detail = detail,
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

local function figures(stories, rows, goals)
  local lead = stories.lead
  local cast = {}
  for _, row in ipairs(rows) do
    local figure = { classFilename = row.classFilename, hat = row.hat, race = row.race, sex = row.sex, pet = row.pet }
    cast[row.memberId] = figure
    if lead and lead.kind == "goal" and goals:clearedWith(lead.title, row.memberId) then
      if not lead.figure then lead.figure = figure
      elseif not lead.companion then lead.companion = figure end
    end
  end
  if lead and lead.memberId then lead.figure = cast[lead.memberId] end
  for _, card in ipairs(stories.cards) do card.figure = cast[card.memberId] end
  for _, row in ipairs(stories.rows) do row.figure = cast[row.memberId] end
end

local function memberNews(news, members)
  for _, member in ipairs(members) do
    for _, tag in ipairs(member.tags) do
      local kind = (tag.text == "joined" or tag.text == "left") and tag.text or "legacyPoints"
      local text = member.displayName .. " " .. tag.text
      if kind == "joined" or kind == "left" then text = text .. " the Crew" end
      local item = { text = text, kind = kind, memberId = member.memberId }
      if kind == "joined" then
        item.scene, item.label, item.title, item.action = "meadow", "NEW MEMBER", text, member.welcome
      end
      news[#news + 1] = item
    end
    for _, character in ipairs(member.characters) do characterNews(news, member, character) end
  end
end

function AwayStories.build(summary, rows, goals)
  local news, stories = {}, { cards = {}, rows = {} }
  for _, goal in ipairs(summary.goals) do
    local item = { kind = "goal", text = goal.text }
    if summary.camp and goal.instance and not stories.lead then
      item.title, item.detail, item.label = goal.instance, "Your Crew's first clear", "CREW TROPHY"
      item.scene = goal.instance == "The Deadmines" and "harbour" or "dungeon"
      stories.lead = item
    else
      news[#news + 1] = item
    end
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
    news[#news + 1] = { text = notice.text, kind = notice.reaction, memberId = notice.memberId }
  end
  if summary.camp and #news == 1 and not stories.lead then
    if #summary.noticed == 1 then stories.backdrop = summary.camp.season == "winter" and "winter" or "quiet" end
    if news[1].kind == "death" then stories.backdrop = "rain" end
  end
  stories.total = #news + (stories.lead and 1 or 0)
  for _, item in ipairs(news) do
    if summary.camp and item.title and not stories.lead then
      stories.lead = item
    else
      local card = summary.camp and stories.total <= 5 and item.scene and not item.title and #stories.cards < 2
      local list = card and stories.cards or stories.rows
      list[#list + 1] = item
    end
  end
  if rows then figures(stories, rows, goals) end
  return stories
end
