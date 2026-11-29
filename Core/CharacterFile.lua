local _, ns = ...

local CharacterFile = {}
ns.CharacterFile = CharacterFile

function CharacterFile.claim(file, guid)
  if type(file) ~= "table" then file = {} end
  if type(guid) ~= "string" then return file end
  if file.guid ~= nil and file.guid ~= guid then file = {} end
  file.guid = guid
  return file
end
