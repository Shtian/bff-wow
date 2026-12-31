local _, ns = ...

local Missions = {}
ns.Missions = Missions

Missions.GROUPS = {
  { name = "adventure", take = 2, missions = {
    { key = "level", words = "Gain a level", glyph = "levelUp", kind = "level", need = 1, counts = "levels" },
    { key = "altLevel", words = "Gain a level on an Alt", glyph = "levelUp", kind = "level", need = 1, counts = "altLevels" },
    { key = "quests", words = "Hand in 10 quests", glyph = "turnIn", kind = "quests", need = 10, statistics = { 98 } },
    { key = "quests20", words = "Hand in 20 quests", glyph = "turnIn", kind = "quests", need = 20, statistics = { 98 } },
    { key = "zones", words = "Set foot in 3 zones", glyph = "boot", kind = "travel", need = 3, counts = "zones" },
    { key = "flights", words = "Take 5 flights", glyph = "gryphon", kind = "travel", need = 5, statistics = { 349 } },
    { key = "hearth", words = "Hearth home 3 times", glyph = "hearth", kind = "travel", need = 3, statistics = { 353 } },
    { key = "legacy", words = "Earn a Legacy Point", glyph = "legacy", kind = "legacy", need = 1, counts = "legacyPoints" },
    { key = "faction", words = "Meet a new faction", glyph = "banner", kind = "faction", need = 1, statistics = { 931 } },
    { key = "auctions", words = "Post 5 auctions", glyph = "gavel", kind = "trade", need = 5, statistics = { 329 } },
    { key = "bought", words = "Buy something at auction", glyph = "gavel", kind = "trade", need = 1, statistics = { 330 } },
  } },
  { name = "danger", take = 2, missions = {
    { key = "dungeon", words = "Clear a dungeon", glyph = "door", kind = "dungeon", need = 1, counts = "dungeonClears" },
    { key = "enter", words = "Set foot in 2 dungeons", glyph = "door", kind = "dungeon", need = 2, statistics = { 932 } },
    { key = "boss", words = "Beat a dungeon boss", glyph = "boss", kind = "dungeon", need = 1, counts = "dungeonBosses" },
    { key = "rare", words = "Slay a rare", glyph = "wolf", kind = "hunt", need = 1, counts = "rares" },
    { key = "elite", words = "Slay an elite", glyph = "elite", kind = "hunt", need = 1, counts = "elites" },
    { key = "kills", words = "Kill 150 creatures", glyph = "sword", kind = "kills", need = 150, statistics = { 107 } },
    { key = "deathless", words = "Gain a level without dying", glyph = "shield", kind = "level", need = 1, counts = "deathlessLevels" },
    { key = "potions", words = "Drink 5 health potions", glyph = "potion", kind = "potions", need = 5, statistics = { 345 } },
    { key = "battleground", words = "Play a battleground", glyph = "flag", kind = "pvp", need = 1, statistics = { 839 } },
    { key = "honor", words = "Get 5 honorable kills", glyph = "helmet", kind = "pvp", need = 5, statistics = { 588 } },
    { key = "duelWon", words = "Win a duel", glyph = "duel", kind = "duel", need = 1, statistics = { 319 } },
    { key = "battleWon", words = "Win a battleground", glyph = "flag", kind = "pvp", need = 1, statistics = { 840 } },
  } },
  { name = "craft", take = 2, missions = {
    { key = "skill", words = "Raise a profession by 5", glyph = "profession", kind = "skill", need = 5, counts = "bestProfession" },
    { key = "skillTwo", words = "Raise 2 professions", glyph = "profession", kind = "skill", need = 2, counts = "professionsRaised" },
    { key = "secondary", words = "Raise cooking or first aid by 3", glyph = "pot", kind = "skill", need = 3, counts = "bestSecondary" },
    { key = "milestone", words = "Reach a profession milestone", glyph = "profession", kind = "skill", need = 1, counts = "milestones" },
    { key = "fish", words = "Fish up 20 things", glyph = "fish", kind = "fish", need = 20, statistics = { 1456 } },
    { key = "fishTypes", words = "Catch 3 types of fish", glyph = "hook", kind = "fish", need = 3, counts = "catchTypes" },
    { key = "gather", words = "Gather 15 herbs, ores or hides", glyph = "leaf", kind = "gather", need = 15, counts = "gathered" },
    { key = "recipe", words = "Learn a new recipe", glyph = "scroll", kind = "recipe", need = 1, statistics = { 1729, 1730, 178, 1734, 1735, 1740, 3216, 1741, 1745, 1748 } },
    { key = "bandages", words = "Use 10 bandages", glyph = "bandage", kind = "bandages", need = 10, statistics = { 344 } },
    { key = "elixir", words = "Drink an elixir", glyph = "elixir", kind = "elixir", need = 1, statistics = { 923 } },
    { key = "fish40", words = "Fish up 40 things", glyph = "fish", kind = "fish", need = 40, statistics = { 1456 } },
  } },
  { name = "camp", take = 1, missions = {
    { key = "look", words = "Change your look for the Camp", glyph = "hat", kind = "look", need = 1, counts = "looks" },
    { key = "offer", words = "Offer a Spare", glyph = "spare", kind = "offer", need = 1, counts = "spares" },
    { key = "together", words = "Flag a quest to do together", glyph = "quest", kind = "together", need = 1, counts = "togetherMarks" },
    { key = "camped", words = "Set up camp", glyph = "campfire", kind = "camped", need = 1, statistics = { 64222 } },
    { key = "rest", words = "Rest at an inn for 10 minutes", glyph = "bed", kind = "rest", need = 10, counts = "minutesResting" },
    { key = "letter", words = "Send something by mail", glyph = "given", kind = "letter", need = 1, statistics = { 1148 }, anyChange = true },
    { key = "drinks", words = "Have 20 drinks", glyph = "mug", kind = "drinks", need = 20, statistics = { 346 } },
  } },
  { name = "silly", take = 1, missions = {
    { key = "hugElite", words = "Hug an elite, and live", glyph = "heart", kind = "hugs", need = 1, statistics = { 1042 }, moment = "elite", counts = "elitesHugged" },
    { key = "facepalmDeath", words = "Facepalm after you die", glyph = "sweat", kind = "facepalm", need = 1, statistics = { 1047 }, moment = "died", counts = "deathsRegretted", deadly = true },
    { key = "violinKill", words = "Play the violin for a fresh kill", glyph = "notes", kind = "violin", need = 1, statistics = { 1067 }, moment = "kill", counts = "killsMourned" },
    { key = "lolDungeon", words = "LOL inside a dungeon", glyph = "laugh", kind = "lol", need = 1, statistics = { 1066 }, moment = "dungeon", counts = "dungeonLaughs" },
    { key = "waveZones", words = "Wave in 3 different zones", glyph = "wave", kind = "waves", need = 3, statistics = { 1065 }, moment = "zone", counts = "zonesWavedIn" },
    { key = "critters", words = "Kill 25 innocent critters", glyph = "rabbit", kind = "critters", need = 25, statistics = { 108 } },
    { key = "meals", words = "Eat 30 meals", glyph = "meal", kind = "meals", need = 30, statistics = { 347 } },
    { key = "die", words = "Die. It happens", glyph = "death", kind = "die", need = 1, counts = "deaths", deadly = true },
    { key = "fall", words = "Die from falling", glyph = "fall", kind = "fall", need = 1, statistics = { 114 }, deadly = true },
    { key = "drown", words = "Drown", glyph = "drown", kind = "drown", need = 1, statistics = { 112 }, deadly = true },
  } },
}

Missions.EPICS = {
  { key = "epicDungeons", words = "Clear 3 different dungeons", done = "cleared 3 different dungeons", glyph = "door", need = 3, counts = "differentDungeons" },
  { key = "epicRares", words = "Slay 3 rares", done = "slew 3 rares", glyph = "wolf", need = 3, counts = "rares" },
  { key = "epicRareElite", words = "Slay a rare elite", done = "slew a rare elite", glyph = "elite", need = 1, counts = "rareElites" },
  { key = "epicDeathless", words = "Gain 3 levels without dying", done = "gained 3 levels without dying", glyph = "shield", need = 3, counts = "deathlessLevels" },
  { key = "epicQuests", words = "Hand in 40 quests", done = "handed in 40 quests", glyph = "turnIn", need = 40, statistics = { 98 } },
  { key = "epicKills", words = "Kill 1,000 creatures", done = "killed 1,000 creatures", glyph = "sword", need = 1000, statistics = { 107 } },
  { key = "epicFish", words = "Fish up 100 things", done = "fished up 100 things", glyph = "fish", need = 100, statistics = { 1456 } },
  { key = "epicPagle", words = "Catch one of Nat Pagle's fish", done = "caught one of Nat Pagle's fish", glyph = "hook", need = 1, counts = "pagleFish" },
  { key = "epicSkill", words = "Raise professions by 75", done = "raised professions by 75", glyph = "profession", need = 75, counts = "professionLevels" },
}

Missions.RAIDS = {
  { key = "raidAny", words = "Clear any raid", done = "cleared a raid", glyph = "boss", need = 1, counts = "raidClears" },
  { key = "raidMoltenCore", words = "Clear Molten Core", done = "cleared Molten Core", glyph = "firelord", need = 1, counts = "raid", raid = "Molten Core" },
  { key = "raidOnyxia", words = "Clear Onyxia's Lair", done = "cleared Onyxia's Lair", glyph = "dragon", need = 1, counts = "raid", raid = "Onyxia's Lair" },
  { key = "raidZulGurub", words = "Clear Zul'Gurub", done = "cleared Zul'Gurub", glyph = "tiger", need = 1, counts = "raid", raid = "Zul'Gurub" },
  { key = "raidBarrow", words = "Clear The Barrow Deeps", done = "cleared The Barrow Deeps", glyph = "barrow", need = 1, counts = "raid", raid = "The Barrow Deeps" },
  { key = "raidHyjal", words = "Clear Hyjal Summit", done = "cleared Hyjal Summit", glyph = "tree", need = 1, counts = "raid", raid = "Hyjal Summit" },
}

Missions.RETIRED = {
  { key = "hugs", words = "Hug 5 people", glyph = "heart", need = 5, statistics = { 1042 } },
  { key = "facepalm", words = "Facepalm 10 times", glyph = "sweat", need = 10, statistics = { 1047 } },
  { key = "violin", words = "Play the world's smallest violin", glyph = "notes", need = 1, statistics = { 1067 } },
  { key = "lol", words = "LOL 20 times", glyph = "laugh", need = 20, statistics = { 1066 } },
  { key = "waves", words = "Wave 10 times", glyph = "wave", need = 10, statistics = { 1065 } },
}

local BY_KEY = {}
local function keep(missions, group)
  for _, mission in ipairs(missions) do
    mission.group = group
    BY_KEY[mission.key] = mission
  end
end
for _, group in ipairs(Missions.GROUPS) do keep(group.missions, group.name) end
keep(Missions.EPICS, "epic")
keep(Missions.RAIDS, "epic")
keep(Missions.RETIRED, "silly")

function Missions.byKey(key)
  return BY_KEY[key]
end
