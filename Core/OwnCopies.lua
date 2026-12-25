local _, ns = ...

local Rules = ns.SpareRules
local Reactions = ns.Reactions
local PlayTimes = ns.PlayTimes
local copied = ns.Ledger.copied

local OwnCopies = {}
ns.OwnCopies = OwnCopies

local DAY = 24 * 60 * 60
OwnCopies.KEEP_GAPS_FOR = 30 * DAY
OwnCopies.MAX_GAPS = 30

local CHOSEN_FIELDS = { "displayName", "main", "look", "quests" }

local function same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do
    if not same(v, b[k]) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end

local function timed(list)
  local result = {}
  for key, entry in pairs(type(list) == "table" and list or {}) do
    if type(entry) == "table" and type(entry.t) == "number" then result[key] = entry end
  end
  return result
end

local function orNil(list)
  return next(list) ~= nil and list or nil
end

local function best(pick, a, b)
  if type(a) ~= "number" then return type(b) == "number" and b or nil end
  if type(b) ~= "number" then return a end
  return pick(a, b)
end

local function counted(versions, base, mine, theirs)
  if versions.continues and type(mine) == "number" and type(theirs) == "number" then
    return theirs + math.max(0, mine - (type(base) == "number" and base or 0))
  end
  return best(math.max, mine, theirs)
end

local function mergedList(versions, base, mine, theirs, merge)
  local result = {}
  for key, entry in pairs(mine) do
    local deletedThere = versions.continues and base[key] ~= nil and theirs[key] == nil and same(entry, base[key])
    if not deletedThere then
      result[key] = theirs[key] ~= nil and merge(entry, theirs[key], base[key], key) or copied(entry)
    end
  end
  for key, entry in pairs(theirs) do
    local deletedHere = base[key] ~= nil and mine[key] == nil
    if mine[key] == nil and not deletedHere then result[key] = copied(entry) end
  end
  return result
end

local function earliest(mine, theirs)
  return copied(theirs.t < mine.t and theirs or mine)
end

local function firsts(mine, theirs)
  return orNil(mergedList({}, {}, timed(mine), timed(theirs), earliest))
end

local function crediting(clear, party)
  if type(clear.m) ~= "table" then clear.m = {} end
  local had = {}
  for _, id in ipairs(clear.m) do had[id] = true end
  for _, id in ipairs(type(party) == "table" and party or {}) do
    if not had[id] then clear.m[#clear.m + 1] = id end
  end
  return clear
end

local function mergedClears(mine, theirs)
  return orNil(mergedList({}, {}, timed(mine), timed(theirs), function(a, b)
    return crediting(crediting(earliest(a, b), a.m), b.m)
  end))
end

local function mergedCatches(versions, base, mine, theirs)
  local had = timed(base)
  return orNil(mergedList({}, {}, timed(mine), timed(theirs), function(a, b, _, key)
    local entry = earliest(a, b)
    entry.n = counted(versions, had[key] and had[key].n, a.n, b.n)
    return entry
  end))
end

local function mergedCharacters(versions, base, mine, theirs)
  return mergedList(versions, base or {}, mine or {}, theirs or {}, function(a, b, was)
    local character = copied(b.lastPlayed > a.lastPlayed and b or a)
    character.deaths = counted(versions, was and was.deaths, a.deaths, b.deaths)
    return character
  end)
end

local function inOrder(byKey)
  local list = {}
  for _, item in pairs(byKey) do list[#list + 1] = item end
  table.sort(list, function(a, b)
    if a.t ~= b.t then return a.t < b.t end
    return tostring(a.i or a.n or "") < tostring(b.i or b.n or "")
  end)
  return orNil(list)
end

local function mergedReactions(mine, theirs)
  local byId = {}
  for _, record in ipairs({ mine, theirs }) do
    for _, reaction in ipairs(Reactions.inRecord(record)) do
      local id = Reactions.id(reaction.key)
      if not byId[id] or reaction.time < byId[id].t then byId[id] = Reactions.item(reaction.key, reaction.time) end
    end
  end
  return inOrder(byId)
end

local function sparesById(record)
  local byId = {}
  for _, spare in ipairs(Rules.inRecord(record)) do
    local item = Rules.item(spare.id, spare.item, spare.level, spare.time)
    item.r, item.c = spare.to, spare.guid
    byId[spare.id] = item
  end
  return byId
end

local function sameSpare(a, b)
  return a.t == b.t and a.s == b.s
end

local function highestId(...)
  local highest = 0
  for _, byId in ipairs({ ... }) do
    for id in pairs(byId) do highest = math.max(highest, id) end
  end
  return highest
end

local function heldUnderAnotherId(spare, spares, taken)
  for id, other in pairs(spares) do
    if not taken[id] and sameSpare(spare, other) then return id end
  end
  return nil
end

local function renumberTaken(mine, theirs)
  local renumbered, result, taken = {}, {}, {}
  local nextId = highestId(mine, theirs) + 1
  for id, spare in pairs(mine) do
    if theirs[id] and not sameSpare(spare, theirs[id]) then
      local held = heldUnderAnotherId(spare, theirs, taken)
      renumbered[id], spare.i = held or nextId, held or nextId
      if held then taken[held] = true else nextId = nextId + 1 end
    end
    result[spare.i] = spare
  end
  return result, renumbered
end

local function mergedSpares(versions, base, mine, theirs)
  local theirSpares = sparesById(theirs)
  local mySpares, renumbered = renumberTaken(sparesById(mine), theirSpares)
  local merged = mergedList(versions, sparesById(base), mySpares, theirSpares, function(a, b)
    return copied(b.r and b or a)
  end)
  return inOrder(merged), renumbered
end

local function claimsByKey(record)
  local byKey = {}
  for _, claim in ipairs(Rules.claimsIn(record)) do
    byKey[claim.owner .. "|" .. claim.id] = Rules.claim(claim.owner, claim.id, claim.guid, claim.time)
  end
  return byKey
end

local function mergedClaims(versions, base, mine, theirs)
  return inOrder(mergedList(versions, claimsByKey(base), claimsByKey(mine), claimsByKey(theirs), earliest))
end

local function newestCrewChat(mine, theirs)
  if not mine or not theirs then return copied(mine or theirs) end
  return copied(theirs.setAt > mine.setAt and theirs or mine)
end

function OwnCopies.merge(mine, theirs, base, continues)
  local versions = { continues = continues and base ~= nil }
  local was = base or {}
  local merged = copied(theirs)
  for field, value in pairs(mine) do merged[field] = copied(value) end
  for _, field in ipairs(CHOSEN_FIELDS) do
    local unchangedHere = base ~= nil and same(mine[field], base[field])
    local clearedHere = mine[field] == nil and not unchangedHere and base ~= nil
    if clearedHere then
      merged[field] = nil
    elseif theirs[field] ~= nil and (mine[field] == nil or unchangedHere) then
      merged[field] = copied(theirs[field])
    elseif versions.continues and theirs[field] == nil and unchangedHere then
      merged[field] = nil
    end
  end
  merged.catches = mergedCatches(versions, was.catches, mine.catches, theirs.catches)
  merged.rares = firsts(mine.rares, theirs.rares)
  merged.clears = mergedClears(mine.clears, theirs.clears)
  merged.reactions = mergedReactions(mine, theirs)
  merged.legacyPoints = best(math.max, mine.legacyPoints, theirs.legacyPoints)
  merged.generation = best(math.max, mine.generation, theirs.generation)
  merged.joinedAt = best(math.min, mine.joinedAt, theirs.joinedAt)
  merged.playTimes = PlayTimes.combined(mine.playTimes, theirs.playTimes)
  merged.crewChat = newestCrewChat(mine.crewChat, theirs.crewChat)
  merged.characters = mergedCharacters(versions, was.characters, mine.characters, theirs.characters)
  merged.claims = mergedClaims(versions, base, mine, theirs)
  local renumbered
  merged.spares, renumbered = mergedSpares(versions, base, mine, theirs)
  merged.after = theirs.version
  return merged, renumbered
end

local function renamedClears(clears, from, to)
  for _, clear in pairs(clears or {}) do
    if type(clear.m) == "table" then
      local ids, had = {}, {}
      for _, id in ipairs(clear.m) do
        local renamed = id == from and to or id
        if not had[renamed] then
          had[renamed] = true
          ids[#ids + 1] = renamed
        end
      end
      clear.m = ids
    end
  end
  return clears
end

local function claimsOnOthers(claims, ...)
  local kept = {}
  for _, claim in ipairs(claims or {}) do
    local onOwnSpare = false
    for _, id in ipairs({ ... }) do onOwnSpare = onOwnSpare or claim.m == id end
    if not onOwnSpare then kept[#kept + 1] = claim end
  end
  return orNil(kept)
end

function OwnCopies.joinedFirst(a, b)
  local x, y = a.joinedAt or 0, b.joinedAt or 0
  if x ~= y then return x < y end
  return a.id < b.id
end

function OwnCopies.fold(stays, goes, here)
  local other = here == stays and goes or stays
  local merged, renumbered = OwnCopies.merge(goes, stays)
  for _, field in ipairs({ "displayName", "look", "quests" }) do
    merged[field] = copied(here[field] == nil and other[field] or here[field])
  end
  merged.id, merged.left, merged.now = stays.id, nil, nil
  merged.main = stays.main or goes.main
  merged.bff = here.bff
  merged.joinedAt = stays.joinedAt
  merged.after = here == goes and stays.version or stays.after
  merged.version = math.max(stays.version, goes.version)
  merged.clears = renamedClears(merged.clears, goes.id, stays.id)
  merged.claims = claimsOnOthers(merged.claims, stays.id, goes.id)
  return merged, renumbered
end

function OwnCopies.noteGap(gaps, after, before, sent)
  if after >= before then return gaps end
  local kept = {}
  for _, gap in ipairs(gaps) do
    if before - gap.before <= OwnCopies.KEEP_GAPS_FOR then kept[#kept + 1] = gap end
  end
  kept[#kept + 1] = { after = after, before = before, sent = sent or after }
  while #kept > OwnCopies.MAX_GAPS do table.remove(kept, 1) end
  return kept
end

function OwnCopies.gapAt(gaps, version)
  for index, gap in ipairs(gaps) do
    if version > gap.after and version < gap.before then return gap, index == #gaps end
  end
  return nil
end
