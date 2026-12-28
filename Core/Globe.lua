local _, ns = ...

local Globe = {}
ns.Globe = Globe

local DEGREES_A_STEP = 0.41
local MIDDLE_X, MIDDLE_Y = 199.5, 127.5

local PLACES = {
  teldrassil = { 70, 28 }, moonglade = { 111, 49 }, winterspring = { 129, 64 }, darkshore = { 88, 65 },
  felwood = { 95, 77 }, azshara = { 140, 96 }, ashenvale = { 97, 104 }, stonetalon = { 76, 117 },
  durotar = { 131, 124 }, barrens = { 109, 142 }, desolace = { 68, 141 }, mulgore = { 89, 151 },
  dustwallow = { 120, 168 }, feralas = { 71, 174 }, needles = { 114, 186 }, tanaris = { 119, 212 },
  ungoro = { 97, 206 }, silithus = { 72, 213 }, tirisfal = { 270, 56 }, silverpine = { 261, 77 },
  westernPlaguelands = { 295, 57 }, easternPlaguelands = { 319, 52 }, alterac = { 280, 74 },
  hillsbrad = { 282, 86 }, hinterlands = { 312, 77 }, arathi = { 304, 93 }, wetlands = { 301, 118 },
  dunMorogh = { 274, 141 }, lochModan = { 317, 137 }, badlands = { 312, 151 }, searingGorge = { 289, 153 },
  burningSteppes = { 293, 164 }, elwynn = { 276, 175 }, redridge = { 305, 177 }, westfall = { 263, 195 },
  duskwood = { 282, 194 }, deadwind = { 296, 193 }, sorrows = { 310, 189 }, blastedLands = { 307, 204 },
  stranglethorn = { 285, 214 },
}

local PLACE_OF_MAP = {
  [1411] = "durotar", [1412] = "mulgore", [1413] = "barrens", [1416] = "alterac", [1417] = "arathi",
  [1418] = "badlands", [1419] = "blastedLands", [1420] = "tirisfal", [1421] = "silverpine",
  [1422] = "westernPlaguelands", [1423] = "easternPlaguelands", [1424] = "hillsbrad", [1425] = "hinterlands",
  [1426] = "dunMorogh", [1427] = "searingGorge", [1428] = "burningSteppes", [1429] = "elwynn",
  [1430] = "deadwind", [1431] = "duskwood", [1432] = "lochModan", [1433] = "redridge",
  [1434] = "stranglethorn", [1435] = "sorrows", [1436] = "westfall", [1437] = "wetlands",
  [1438] = "teldrassil", [1439] = "darkshore", [1440] = "ashenvale", [1441] = "needles",
  [1442] = "stonetalon", [1443] = "desolace", [1444] = "feralas", [1445] = "dustwallow",
  [1446] = "tanaris", [1447] = "azshara", [1448] = "felwood", [1449] = "ungoro", [1450] = "moonglade",
  [1451] = "silithus", [1452] = "winterspring", [1453] = "elwynn", [1454] = "durotar",
  [1455] = "dunMorogh", [1456] = "mulgore", [1457] = "teldrassil", [1458] = "tirisfal",
}

function Globe.place(mapId)
  return PLACE_OF_MAP[mapId]
end

function Globe.spot(place)
  local at = PLACES[place]
  if not at then return nil end
  local longitude = math.rad((at[1] - MIDDLE_X) * DEGREES_A_STEP)
  local latitude = math.rad((MIDDLE_Y - at[2]) * DEGREES_A_STEP)
  return { x = math.cos(latitude) * math.sin(longitude), y = -math.sin(latitude) }
end
