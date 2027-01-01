local _, ns = ...

local WhatsNew = {}
WhatsNew.__index = WhatsNew
ns.WhatsNew = WhatsNew

local Changelog = ns.Changelog

WhatsNew.SHOWN = 5
WhatsNew.HEADLINES = {
  {
    change = "Our story:", title = "Your Crew has a story now",
    text = "Watch it unfold on a map, day by day, and light your Crew's fire on the globe.",
    button = "Open Our story", page = "story", picture = "globe",
  },
  {
    change = "Weekly missions:", title = "Your Crew has missions",
    text = "Eight small things to do each week. Anyone can do any of them, and every week becomes a patch on your Crew's quilt.",
    button = "Open Weekly missions", page = "card", picture = "quilt",
  },
}
local KIND_NAMES = { major = "Big change", minor = "New feature", patch = "Small change or fix" }
local OLDER = "Older updates are on BFF's CurseForge page."

local function plural(count, word)
  return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
end

local function forPlayers(release)
  local entries = {}
  for _, entry in ipairs(release.entries) do
    if not entry.internal or entry.kind == "major" then entries[#entries + 1] = entry end
  end
  return { version = release.version, date = release.date, entries = entries }
end

function WhatsNew.new(db, version, text, fresh)
  local self = setmetatable({ db = db, version = Changelog.version(version), releases = {} }, WhatsNew)
  if not self.version then return self end
  local installed = {}
  for _, release in ipairs(Changelog.parse(text)) do
    if not Changelog.newer(release.version, self.version) then
      installed[#installed + 1] = release
      local shown = forPlayers(release)
      if #shown.entries > 0 then self.releases[#self.releases + 1] = shown end
    end
  end
  if #self.releases == 0 then return self end
  self.date = installed[1].date
  self.oldest = installed[#installed].version
  if fresh then
    db.changesSeen = self.version
  elseif not Changelog.version(db.changesSeen) then
    local previous = installed[2]
    db.changesSeen = previous and previous.version or self.version
  end
  return self
end

function WhatsNew:available()
  return #self.releases > 0
end

local function unseen(self)
  local list = {}
  local seen = Changelog.version(self.db.changesSeen)
  for _, release in ipairs(self.releases) do
    if seen and Changelog.newer(release.version, seen) then list[#list + 1] = release end
  end
  return list
end

local function countChanges(releases)
  local count = 0
  for _, release in ipairs(releases) do count = count + #release.entries end
  return count
end

local function crewUpdate(releases)
  for _, release in ipairs(releases) do
    for _, entry in ipairs(release.entries) do
      if entry.kind == "major" and release.version ~= "3.0.0" then return release end
    end
  end
end

local function headlineOf(entry)
  for _, headline in ipairs(WhatsNew.HEADLINES) do
    if entry.title:sub(1, #headline.change) == headline.change then return headline end
  end
end

function WhatsNew.headlineFor(headline, version)
  return {
    over = "NEW IN BFF " .. version, title = headline.title, text = headline.text, button = headline.button,
    page = headline.page, picture = headline.picture,
  }
end

local function newestHeadline(releases)
  for _, release in ipairs(releases) do
    for _, entry in ipairs(release.entries) do
      local found = headlineOf(entry)
      if found then return WhatsNew.headlineFor(found, release.version), found.change end
    end
  end
end

function WhatsNew:hasNew()
  return #unseen(self) > 0
end

local function newVisit(self)
  local list, new = unseen(self), {}
  for _, release in ipairs(list) do new[release.version] = true end
  return { list = list, new = new, since = self.db.changesSeen }
end

function WhatsNew:open()
  if self.visit or not self:available() then return false end
  self.visit = newVisit(self)
  self.db.changesSeen = self.version
  return #self.visit.list > 0
end

function WhatsNew:leave()
  self.visit = nil
end

local function updateNotice(release, rows, versionOf)
  local behind, known, others = {}, 0, 0
  for _, row in ipairs(rows) do
    if not row.own then
      others = others + 1
      local version = Changelog.version(versionOf(row.memberId))
      if version then
        known = known + 1
        if Changelog.newer(release.version, version) then
          behind[#behind + 1] = { name = row.displayName, classFilename = row.classFilename, version = version }
        end
      end
    end
  end
  local everyone = others > 0 and known == others and #behind == 0
  return {
    version = release.version, behind = behind, everyone = everyone,
    text = ("Since %s, Members on an older BFF see an \"out of date\" notice and stop seeing you until they update.")
      :format(release.version),
    who = everyone and ("Everyone in your Crew is on %s or later."):format(release.version) or nil,
  }
end

function WhatsNew:view(rows, versionOf)
  if not self:available() then return nil end
  local visit = self.visit or newVisit(self)
  local view = { releases = {} }
  local missedOut = 0
  for i, release in ipairs(self.releases) do
    if i <= WhatsNew.SHOWN then
      local entries = {}
      for j, entry in ipairs(release.entries) do
        entries[j] = { kind = entry.kind, kindName = KIND_NAMES[entry.kind] or KIND_NAMES.patch, title = entry.title,
          detail = entry.detail }
      end
      view.releases[i] = { version = release.version, date = release.date, new = visit.new[release.version] == true,
        entries = entries }
    elseif visit.new[release.version] then
      missedOut = missedOut + 1
    end
  end
  if #visit.list > 0 then
    view.title = "Updated to " .. self.version
    view.line = plural(countChanges(visit.list), "change") .. " since " .. tostring(visit.since)
    if missedOut > 0 then view.line = view.line .. (" · the last %d updates are below"):format(WhatsNew.SHOWN) end
    local major = crewUpdate(visit.list)
    if major then view.updateNotice = updateNotice(major, rows, versionOf) end
    view.headline = newestHeadline(visit.list)
  else
    view.title = "What's new in BFF"
    view.line = ("You're on %s, from %s"):format(self.version, self.date)
  end
  local lastShown = view.releases[#view.releases]
  if Changelog.newer(lastShown.version, self.oldest) then
    view.older = missedOut > 0 and ("%s you missed %s shown here. %s"):format(plural(missedOut, "older update"),
      missedOut == 1 and "isn't" or "aren't", OLDER) or OLDER
  end
  return view
end

function WhatsNew:takeAwayLine()
  local new = unseen(self)
  if #new == 0 or self.db.changesTold == self.version then return nil end
  self.db.changesTold = self.version
  local headline, change = newestHeadline(new)
  if self.db.headlineTold == change then headline = nil end
  if headline then self.db.headlineTold = change end
  local lines = { headline and headline.title or new[1].entries[1].title }
  if crewUpdate(new) then lines[2] = "Make sure the whole Crew updates too" end
  local more = countChanges(new) - 1
  return {
    title = "BFF UPDATED TO " .. self.version,
    lines = lines,
    headline = headline,
    more = more > 0 and plural(more, "more change") or nil,
  }
end

local function newestAmong(rows, versionOf)
  local newest, members
  for _, row in ipairs(rows) do
    local version = not row.own and Changelog.version(versionOf(row.memberId))
    if version then
      if not newest or Changelog.newer(version, newest) then newest, members = version, {} end
      if version == newest then members[#members + 1] = row.displayName or row.name end
    end
  end
  return newest, members
end

function WhatsNew:takeNewerBffLine(rows, versionOf)
  if not self.version then return nil end
  local newest, members = newestAmong(rows, versionOf)
  if not newest or not Changelog.newer(newest, self.version) then return nil end
  local told = Changelog.version(self.db.newerBffTold)
  if told and not Changelog.newer(newest, told) then return nil end
  self.db.newerBffTold = newest
  local others = #members - 1
  local who = others == 0 and members[1] .. " has it" or ("%s and %s have it"):format(members[1], plural(others, "other"))
  return {
    version = newest,
    members = members,
    text = ("BFF %s is out: %s. Update on CurseForge to get what's new."):format(newest, who),
  }
end
