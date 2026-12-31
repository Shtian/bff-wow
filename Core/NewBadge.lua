local _, ns = ...

local NewBadge = {}
NewBadge.__index = NewBadge
ns.NewBadge = NewBadge

local FRESH_FOR = 14 * 24 * 60 * 60

local function savedIn(self)
  if type(self.db[self.key]) ~= "table" then self.db[self.key] = {} end
  return self.db[self.key]
end

function NewBadge.new(db, key, fresh)
  local self = setmetatable({ db = db, key = key }, NewBadge)
  if fresh then self:opened() end
  return self
end

function NewBadge:opened()
  savedIn(self).badgeDone = true
end

function NewBadge:isShown(now)
  local saved = savedIn(self)
  if saved.badgeDone then return false end
  saved.badgeAt = saved.badgeAt or now
  if type(saved.badgeAt) == "number" and now - saved.badgeAt < FRESH_FOR then return true end
  saved.badgeDone = true
  return false
end
