local _, ns = ...

local SplitCrew = {}
SplitCrew.__index = SplitCrew
ns.SplitCrew = SplitCrew

local WAIT = 5 * 60
local WAIT_ALONE = 60
local ASK_AGAIN = 60
local EVERY = 10 * 60
local CHECK_EVERY = 10
local FIRST_VERSION = "2.41.0"
SplitCrew.FIRST_VERSION = FIRST_VERSION

function SplitCrew.new(slot, ledger, now, whisper, trace)
  return setmetatable({ slot = slot, ledger = ledger, now = now, whisper = whisper, trace = trace }, SplitCrew)
end

local function whisperedWithin(self, seconds)
  local at = self.slot.missingWhisperedAt
  return type(at) == "number" and self.now() - at < seconds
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

local function lastPlayedFullName(record)
  local latest
  for _, character in pairs(record.characters) do
    local hasLastName = character.lastName ~= nil and character.lastName ~= ""
    if hasLastName and (not latest or character.lastPlayed > latest.lastPlayed) then latest = character end
  end
  return latest and latest.name .. " " .. latest.lastName
end

local function round(self, missing)
  local names = {}
  for _, record in ipairs(missing) do names[#names + 1] = lastPlayedFullName(record) end
  table.sort(names)
  self.trace(("split Crew check: %d missing, whispering %s"):format(#missing,
    #names > 0 and table.concat(names, ", ") or "no one (no full name known)"))
  if #names == 0 then return false end
  self.slot.missingWhisperedAt = self.now()
  self.whisper(names)
  return true
end

function SplitCrew:ask()
  if whisperedWithin(self, ASK_AGAIN) then return true end
  local missing = ns.Roster.missing(self.ledger, self.now())
  if #missing == 0 or not round(self, missing) then return false end
  self.lastRound = self.now()
  return true
end

function SplitCrew:tick(open)
  local now, lastOpen = self.now(), self.lastOpen
  self.lastOpen = open and now or nil
  if not open then return end
  if self.waited and lastOpen then self.waited = self.waited + now - lastOpen end
  if self.checkDue and now < self.checkDue then return end
  self.checkDue = now + CHECK_EVERY
  local missing, alone = ns.Roster.missing(self.ledger, now)
  if #missing == 0 or not isWhisperer(self.ledger, now) then
    self.waited, self.lastRound = nil, nil
    return
  end
  self.waited = self.waited or 0
  if self.waited < (alone and not whisperedWithin(self, EVERY) and WAIT_ALONE or WAIT) then return end
  if self.lastRound and now - self.lastRound < EVERY then return end
  self.lastRound = now
  round(self, missing)
end
