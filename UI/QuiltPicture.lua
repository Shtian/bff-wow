local _, ns = ...

local QuiltPicture = {}
ns.QuiltPicture = QuiltPicture

local Cloth = ns.Cloth

local UNIT = 2
local ACROSS, DOWN = 2, 2
local SEWN = {
  {
    { "adventure", "MAGE" }, { "craft", "DRUID" }, { "camp", "PALADIN", "MAGE" },
    { "danger", "WARRIOR" }, { "epic" }, { "silly", "PRIEST" },
    { "craft", "HUNTER", "DRUID" }, { "adventure", "PALADIN" }, { "danger", "WARLOCK" },
  },
  {
    { "camp", "HUNTER" }, { "danger", "PALADIN" }, { "silly", "WARLOCK" },
    { "adventure", "DRUID", "PRIEST" }, { "fire" }, { "craft", "MAGE" },
    { "silly", "ROGUE" }, { "camp", "WARRIOR" }, { "adventure", "HUNTER" },
  },
  {
    { "danger", "ROGUE" }, { "camp", "WARLOCK" }, { "craft", "WARRIOR", "HUNTER" },
    { "silly", "PALADIN" }, { "adventure", "MAGE" }, { "danger", "DRUID" },
    { "camp", "PRIEST" }, { "craft", "ROGUE" }, { "silly", "MAGE" },
  },
}

local function squaresOf(patch)
  local squares = {}
  for i, threads in ipairs(patch) do
    local cloth = {}
    for n = 2, #threads do cloth[n - 1] = { class = threads[n], shade = 1 } end
    squares[i] = { group = threads[1], isDone = true, cloth = cloth }
  end
  return squares
end

local function draw(picture)
  local unit = ns.Skin.artUnit(picture, UNIT)
  local wide, tall = picture:Lay(ACROSS, DOWN, unit)
  for i, patch in ipairs(picture.patches) do
    patch:Draw({ squares = patch.squares, hasEpic = false }, unit)
    picture:Place(patch, (i - 1) % ACROSS, math.floor((i - 1) / ACROSS))
  end
  Cloth.cutCalico(picture.calico, ACROSS - 1, DOWN - 1, unit)
  picture:Place(picture.calico, ACROSS - 1, DOWN - 1)
  return wide, tall
end

function QuiltPicture.new(parent)
  local picture = Cloth.blanket(parent)
  picture.patches = {}
  for i, sewn in ipairs(SEWN) do
    picture.patches[i] = Cloth.patch(picture)
    picture.patches[i].squares = squaresOf(sewn)
  end
  picture.calico = Cloth.texture(picture, "ARTWORK", 1)
  picture.Draw = draw
  return picture
end
