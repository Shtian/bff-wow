local _, ns = ...

local CrewChat = {}
ns.CrewChat = CrewChat

CrewChat.MAX_NAME = 31
CrewChat.MAX_PASSWORD = 16

local BUILT_IN = {
  general = true, trade = true, localdefense = true, lookingforgroup = true, world = true, services = true,
}

local function isName(value) return type(value) == "string" and value ~= "" end

function CrewChat.valid(write)
  return type(write) == "table" and type(write.setAt) == "number"
    and (write.name == nil or isName(write.name))
    and (write.password == nil or type(write.password) == "string")
end

function CrewChat.sameName(a, b)
  return a ~= nil and b ~= nil and a:lower() == b:lower()
end

local function trimmed(text)
  return type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
end

function CrewChat.check(name, password, current)
  name, password = trimmed(name), trimmed(password)
  if name == "" then return nil, "crewChatEmpty" end
  if name:find("%s") then return nil, "crewChatSpaces" end
  if #name > CrewChat.MAX_NAME then return nil, "crewChatTooLong" end
  if name:find("^%d+$") then return nil, "crewChatDigits" end
  if BUILT_IN[name:lower()] then return nil, "crewChatBuiltIn" end
  if ns.CrewCode.looksLikeChannel(name) then return nil, "crewChatBff" end
  if name ~= current and CrewChat.sameName(name, current) then return nil, "crewChatCase" end
  if #password > CrewChat.MAX_PASSWORD then return nil, "crewChatPassword" end
  return { name = name, password = password ~= "" and password or nil }
end

local function newer(write, id, best)
  if not best then return true end
  if write.setAt ~= best.setAt then return write.setAt > best.setAt end
  return id > best.by
end

function CrewChat.newest(ledger)
  local best
  for id, record in ledger:records() do
    local write = record.crewChat
    if not record.left and CrewChat.valid(write) and newer(write, id, best) then
      best = { name = write.name, password = write.password, setAt = write.setAt, by = id }
    end
  end
  return best
end

function CrewChat.same(a, b)
  if a == nil or b == nil then return a == b end
  return a.name == b.name and a.password == b.password and a.setAt == b.setAt and a.by == b.by
end
