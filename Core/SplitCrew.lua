local _, ns = ...

local SplitCrew = {}
SplitCrew.__index = SplitCrew
ns.SplitCrew = SplitCrew

local WAIT = 5 * 60
local WAIT_ALONE = 60
local ASK_AGAIN = 60
local EVERY = 10 * 60
local CHECK_EVERY = 10
local MOST_CHARACTERS = 4
local FIRST_VERSION = "2.41.0"
SplitCrew.FIRST_VERSION = FIRST_VERSION

function SplitCrew.new(slot, ledger, now, whisper, trace)
  return setmetatable({
    slot = slot, ledger = ledger, now = now, whisper = whisper, trace = trace, whisperedAt = {},
  }, SplitCrew)
end

local function canWhisper(record)
  local version = ns.Changelog.version(record.bff)
  return version ~= nil and not ns.Changelog.newer(FIRST_VERSION, version)
end

local function isWhisperer(ledger, now)
  local own = ledger:memberId()
  for id, presence in pairs(ns.Roster.online(ledger, now)) do
    if id < own and presence == "heard" and canWhisper(ledger:record(id)) then return false end
  end
  return true
end

local function withLastName(record)
  local characters = {}
  for _, character in pairs(record.characters) do
    if character.lastName ~= nil and character.lastName ~= "" then characters[#characters + 1] = character end
  end
  table.sort(characters, ns.Roster.mostRecentFirst)
  return characters
end

local function fullNames(missing, now, most)
  local names = {}
  for _, record in ipairs(missing) do
    for i, character in ipairs(withLastName(record)) do
      local isTooOld = i > 1 and now - character.lastPlayed >= ns.Roster.HIDE_AFTER
      if i > most or isTooOld then break end
      names[#names + 1] = character.name .. " " .. character.lastName
    end
  end
  return names
end

local function round(self, missing, names)
  local now = self.now()
  self.slot.missingCheckedAt = now
  self.trace(("split Crew check: %d missing, whispering %s"):format(#missing,
    #names > 0 and table.concat(names, ", ") or "no one (no full name known)"))
  if #names == 0 then return end
  for _, name in ipairs(names) do self.whisperedAt[name] = now end
  self.whisper(names)
end

function SplitCrew:ask()
  local missing = ns.Roster.missing(self.ledger, self.now())
  local names, due = fullNames(missing, self.now(), MOST_CHARACTERS), {}
  for _, name in ipairs(names) do
    local at = self.whisperedAt[name]
    if not at or self.now() - at >= ASK_AGAIN then due[#due + 1] = name end
  end
  if #due > 0 then round(self, missing, due) end
  return #names > 0
end

local function checkedRecently(self, now)
  local at = self.slot.missingCheckedAt
  return type(at) == "number" and now - at < EVERY
end

function SplitCrew:tick(open)
  local now, lastOpen = self.now(), self.lastOpen
  self.lastOpen = open and now or nil
  if not open then return end
  local passed = lastOpen and now - lastOpen or 0
  if self.waited then self.waited = self.waited + passed end
  if self.waitedAlone then self.waitedAlone = self.waitedAlone + passed end
  if self.checkDue and now < self.checkDue then return end
  self.checkDue = now + CHECK_EVERY
  local missing, others = ns.Roster.missing(self.ledger, now)
  if #missing == 0 or not isWhisperer(self.ledger, now) then
    self.waited, self.waitedAlone = nil, nil
    return
  end
  self.waited = self.waited or 0
  self.waitedAlone = #missing == others and (self.waitedAlone or 0) or nil
  if self.waited < WAIT and (self.waitedAlone or 0) < WAIT_ALONE then return end
  if checkedRecently(self, now) then return end
  local most = self.triedRecent and 1 or MOST_CHARACTERS
  self.triedRecent = true
  round(self, missing, fullNames(missing, now, most))
end
