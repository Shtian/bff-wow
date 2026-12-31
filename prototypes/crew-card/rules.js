// PROTOTYPE. The Crew card's rules as a pure module: no DOM, no clock, no storage.
// A Member's record would carry: card = { w: week, d: { [squareId]: time } }
(function (root) {
  const HOUR = 3600, DAY = 24 * HOUR, WEEK = 7 * DAY;
  const EPOCH = 4 * DAY; // Monday 5 January 1970, 00:00 UTC, the same week start as Play times
  const CENTRE = 4;

  // take: how many squares a card gets from the group. Two of one kind never meet on a card.
  // from: "bff" = BFF already sees it, a number = the game's own statistic (GetStatistic), "new" = needs new watching.
  // Every square can be done alone, at any level. hours are guesses.
  const DECK = {
    adventure: { take: 2, squares: [
      { id: "level", text: "Gain a level", hours: 3, kind: "level", from: "bff" },
      { id: "altLevel", text: "Gain a level on an Alt", hours: 3.5, kind: "level", from: "bff" },
      { id: "quests", text: "Hand in 10 quests", hours: 2.5, kind: "quests", from: 98 },
      { id: "quests20", text: "Hand in 20 quests", hours: 4.5, kind: "quests", from: 98 },
      { id: "zones", text: "Set foot in 3 zones", hours: 1.5, kind: "travel", from: "new" },
      { id: "flights", text: "Take 5 flights", hours: 2.5, kind: "travel", from: 349 },
      { id: "hearth", text: "Hearth home 3 times", hours: 2.5, kind: "travel", from: 353 },
      { id: "legacy", text: "Earn a Legacy Point", hours: 4, kind: "legacy", from: "bff" },
      { id: "faction", text: "Meet a new faction", hours: 4, kind: "faction", from: 931 },
      { id: "auctions", text: "Post 5 auctions", hours: 2, kind: "trade", from: 329 },
      { id: "bought", text: "Buy something at auction", hours: 1.5, kind: "trade", from: 330 },
    ] },
    danger: { take: 2, squares: [
      { id: "dungeon", text: "Clear a dungeon", hours: 5, kind: "dungeon", from: "bff" },
      { id: "enter", text: "Set foot in 2 dungeons", hours: 4, kind: "dungeon", from: 932 },
      { id: "boss", text: "Beat a dungeon boss", hours: 3.5, kind: "dungeon", from: "new" },
      { id: "rare", text: "Slay a rare", hours: 4, kind: "hunt", from: "new" },
      { id: "elite", text: "Slay an elite", hours: 2.5, kind: "hunt", from: "new" },
      { id: "kills", text: "Kill 150 creatures", hours: 2.5, kind: "kills", from: 107 },
      { id: "deathless", text: "Gain a level without dying", hours: 4, kind: "level", from: "new" },
      { id: "potions", text: "Drink 5 health potions", hours: 3, kind: "potions", from: 345 },
      { id: "battleground", text: "Play a battleground", hours: 3, kind: "pvp", from: 839 },
      { id: "honor", text: "Get 5 honorable kills", hours: 3.5, kind: "pvp", from: 588 },
      { id: "duelWon", text: "Win a duel", hours: 2, kind: "duel", from: 319 },
      { id: "battleWon", text: "Win a battleground", hours: 5, kind: "pvp", from: 840 },
    ] },
    craft: { take: 2, squares: [
      { id: "skill", text: "Raise a profession by 5", hours: 1.5, kind: "skill", from: "bff" },
      { id: "skillTwo", text: "Raise 2 professions", hours: 2, kind: "skill", from: "bff" },
      { id: "secondary", text: "Raise cooking or first aid by 3", hours: 2, kind: "skill", from: "bff" },
      { id: "milestone", text: "Reach a profession milestone", hours: 5, kind: "skill", from: "bff" },
      { id: "fish", text: "Fish up 20 things", hours: 2.5, kind: "fish", from: 1456 },
      { id: "fishTypes", text: "Catch 3 types of fish", hours: 2.5, kind: "fish", from: "new" },
      { id: "gather", text: "Gather 15 herbs, ores or hides", hours: 2, kind: "gather", from: "new" },
      { id: "recipe", text: "Learn a new recipe", hours: 2.5, kind: "recipe", from: 1729 },
      { id: "bandages", text: "Use 10 bandages", hours: 3, kind: "bandages", from: 344 },
      { id: "elixir", text: "Drink an elixir", hours: 2.5, kind: "elixir", from: 923 },
      { id: "fish40", text: "Fish up 40 things", hours: 5, kind: "fish", from: 1456 },
    ] },
    camp: { take: 1, squares: [
      { id: "look", text: "Change your look for the Camp", hours: 1, kind: "look", from: "bff" },
      { id: "offer", text: "Offer a Spare", hours: 2, kind: "offer", from: "bff" },
      { id: "together", text: "Flag a quest to do together", hours: 1, kind: "together", from: "bff" },
      { id: "camped", text: "Set up camp", hours: 1.5, kind: "camped", from: 64222 },
      { id: "rest", text: "Rest at an inn for 10 minutes", hours: 1.5, kind: "rest", from: "new" },
      { id: "letter", text: "Send something by mail", hours: 1, kind: "letter", from: 1148 },
      { id: "drinks", text: "Have 20 drinks", hours: 2.5, kind: "drinks", from: 346 },
    ] },
    silly: { take: 1, squares: [
      { id: "hugElite", text: "Hug an elite, and live", hours: 0.5, kind: "hugs", from: 1042 },
      { id: "facepalmDeath", text: "Facepalm after you die", hours: 1, kind: "facepalm", from: 1047 },
      { id: "violinKill", text: "Play the violin for a fresh kill", hours: 0.5, kind: "violin", from: 1067 },
      { id: "lolDungeon", text: "LOL inside a dungeon", hours: 1, kind: "lol", from: 1066 },
      { id: "waveZones", text: "Wave in 3 different zones", hours: 1, kind: "waves", from: 1065 },
      { id: "critters", text: "Kill 25 innocent critters", hours: 1, kind: "critters", from: 108 },
      { id: "meals", text: "Eat 30 meals", hours: 3, kind: "meals", from: 347 },
      { id: "die", text: "Die. It happens", hours: 3, kind: "die", from: "bff" },
      { id: "fall", text: "Die from falling", hours: 1.5, kind: "fall", from: 114 },
      { id: "drown", text: "Drown", hours: 1.5, kind: "drown", from: 112 },
    ] },
  };
  // About one week in four, the middle is an epic goal instead of the fire. The card finishes without it.
  const EPICS = [
    { id: "epicDungeons", text: "Clear 3 different dungeons", hours: 18, from: "bff" },
    { id: "epicRares", text: "Slay 3 rares", hours: 14, from: "new" },
    { id: "epicRareElite", text: "Slay a rare elite", hours: 12, from: "new" },
    { id: "epicDeathless", text: "Gain 3 levels without dying", hours: 14, from: "new" },
    { id: "epicQuests", text: "Hand in 40 quests", hours: 11, from: 98 },
    { id: "epicKills", text: "Kill 1,000 creatures", hours: 14, from: 107 },
    { id: "epicFish", text: "Fish up 100 things", hours: 10, from: 1456 },
    { id: "epicPagle", text: "Catch one of Nat Pagle's fish", hours: 9, from: "new" },
    { id: "epicSkill", text: "Raise professions by 75", hours: 12, from: "bff" },
  ];
  // Instead of EPICS on every other epic week, once someone in the Crew is 60.
  const RAIDS = [
    { id: "raidAny", text: "Clear any raid", hours: 20, from: "bff" },
    { id: "raidMoltenCore", text: "Clear Molten Core", hours: 20, from: "bff" },
    { id: "raidOnyxia", text: "Clear Onyxia's Lair", hours: 20, from: "bff" },
    { id: "raidZulGurub", text: "Clear Zul'Gurub", hours: 20, from: "bff" },
    { id: "raidBarrow", text: "Clear The Barrow Deeps", hours: 20, from: "bff" },
    { id: "raidHyjal", text: "Clear Hyjal Summit", hours: 20, from: "bff" },
  ];
  const SQUARES = {};
  for (const [group, { squares }] of Object.entries(DECK)) for (const square of squares) SQUARES[square.id] = { ...square, group };
  for (const epic of EPICS) SQUARES[epic.id] = { ...epic, group: "epic" };
  for (const epic of RAIDS) SQUARES[epic.id] = { ...epic, group: "epic", raid: true };

  function hash(text) {
    let h = 5381;
    for (const c of text) h = (h * 33 + c.charCodeAt(0)) % 2147483647;
    return h;
  }
  function random(seed) {
    let x = seed % 2147483647 || 1;
    for (let i = 0; i < 4; i++) x = (x * 16807) % 2147483647;
    return (n) => { x = (x * 16807) % 2147483647; return x % n; };
  }
  function shuffled(list, rnd) {
    const out = [...list];
    for (let i = out.length - 1; i > 0; i--) { const j = rnd(i + 1); [out[i], out[j]] = [out[j], out[i]]; }
    return out;
  }

  const weekOf = (time) => Math.floor((time - EPOCH) / WEEK);
  const startOf = (week) => EPOCH + week * WEEK;

  // Each group is one shuffled ring per Crew, walked a few squares a week, so nothing returns until its ring is through.
  // The rings have different, mostly odd lengths, so the same card doesn't come round again for years.
  const rings = {};
  function ring(code, group) {
    const key = code + group;
    if (rings[key]) return rings[key];
    const { take, squares } = DECK[group], rnd = random(hash(key));
    const clash = (list) => take > 1 && list.some((s, i) => s.kind === list[(i + 1) % list.length].kind);
    let list = shuffled(squares, rnd);
    while (clash(list)) list = shuffled(squares, rnd);
    return (rings[key] = list);
  }

  // One epic in every four weeks, in a week you can't guess.
  function epicOf(code, week, has60) {
    const block = Math.floor(week / 4), rnd = random(hash(code + ":epic:" + block));
    if (rnd(4) !== week % 4) return null;
    const raid = has60 && block % 2 === 0, list = shuffled(raid ? RAIDS : EPICS, random(hash(code + (raid ? "raids" : "epics"))));
    return list[(raid ? Math.floor(block / 2) : block) % list.length].id;
  }

  // Same Crew code + same week = same card, with nothing sent.
  function draw(code, week, has60) {
    const picked = [];
    for (const [group, { take }] of Object.entries(DECK)) {
      const list = ring(code, group);
      for (let i = 0; i < take; i++) picked.push(list[(week * take + i) % list.length].id);
    }
    const order = shuffled(picked, random(hash(code + ":" + week)));
    order.splice(CENTRE, 0, epicOf(code, week, has60) || "fire");
    return order;
  }

  // The card from the records held: who did what, in the order they did it. One is enough to fill a square.
  function card(code, week, records, has60) {
    const held = records.filter((r) => r.card && r.card.w === week);
    const did = (id) => held.filter((r) => r.card.d[id])
      .sort((a, b) => r(a, id) - r(b, id) || (a.id < b.id ? -1 : 1)).map((x) => x.id);
    const r = (record, id) => record.card.d[id];
    const ids = draw(code, week, has60);
    const squares = ids.map((id) => {
      if (id !== "fire") { const by = did(id); return { ...SQUARES[id], by, filled: by.length > 0 }; }
      const by = held.filter((x) => ids.some((i) => x.card.d[i])).map((x) => x.id);
      return { id, by, filled: by.length > 0 };
    });
    const count = squares.filter((s, i) => s.filled && i !== CENTRE).length;
    const joined = held.filter((x) => ids.some((i) => x.card.d[i])).map((x) => x.id);
    return { week, squares, count, full: count === 8, joined, epic: ids[CENTRE] === "fire" ? null : squares[CENTRE] };
  }

  const api = { DECK, EPICS, RAIDS, SQUARES, CENTRE, HOUR, DAY, WEEK, weekOf, startOf, epicOf, draw, card };
  if (typeof module !== "undefined") module.exports = api; else root.Card = api;
})(this);
