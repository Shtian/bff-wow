// PROTOTYPE, throwaway. Vendor and auction animations, drawn with the helpers of
// scripts/camp-art.mjs (build.mjs pastes this file into a copy of it). Columns 0 to 11 are the
// figure, the fire is beyond 11; rows count up from the ground, the figure standing on row 3.
const JUNK = [
  ["..W", ".Z.", "A.."],
  [".N.", "EXE", "XXX"],
  ["MM.", "MM.", "MMM"],
];
const LOTS = [
  ["..W..", "..F..", "..F..", "..F..", ".GGG.", "..a.."],
  ["..I..", ".IWI.", "IVIVI", ".VIV.", "..V.."],
];
const COIN = ["GY", "OG"];
const COIN_EDGE = ["Y", "O"];
const tradeNames = {};
const say = (prefix, l) => (tradeNames[prefix] ||= named(prefix))(l);
const junk = (i, u, r) => layer().art(JUNK[i % JUNK.length], u, r).outline();
const coinAt = (u, r, spin = 0) => layer().art(spin % 2 ? COIN_EDGE : COIN, u, r).outline();
const within = (p, from, to) => p >= from && p < to;

// A. At their feet: today's bag and gold, on the log, now moving.
const BAG_FILL = ["..A.A..", "...a...", "..AAA..", ".AAAAA.", "AAAGAAa", "AAGGGAa", "AAAGAAa", ".AAAAa."];
const BAG_SQUASHED = [".A...A.", "..aaa..", ".AAAAA.", "AAAGAAa", "AAGGGAa", "AAAGAAa", "AAAAAAa"];
function vendorA(t) {
  const p = t % 12, item = Math.floor(t / 12);
  const gulp = p === 5 || p === 6;
  const frame = { body: "seated", node: say("vaBag", layer().art(gulp ? BAG_SQUASHED : BAG_FILL, 8, 3).outline()) };
  if (p < 5) frame.find = say("vaItem", junk(item, ...arc(p, [8, 8], [10, 10], 5, 5)));
  if (within(p, 6, 10)) frame.find = say("vaCoin", coinAt(11, 11 + (p - 6) * 2, p));
  if (within(p, 10, 12)) frame.find = say("vaTwinkle", twinkle(11, 18, p));
  return frame;
}
const STACK = 5;
function coinStack(u, count, glint) {
  const l = layer();
  for (let i = 0; i < count; i++) {
    l.art(["GYYG"], u, 4 + i * 2).art(["OGGO"], u, 3 + i * 2);
    if (glint === i) l.art(["WWWW"], u, 4 + i * 2);
  }
  return l;
}
function auctionA(t) {
  const p = t % 36, growing = p < 20;
  const landed = growing ? Math.floor(p / 4) + (p % 4 === 3 ? 1 : 0) : p < 28 ? STACK : Math.max(0, STACK - (p - 27));
  const glint = growing && p % 4 === 3 ? landed - 1 : within(p, 21, 26) ? p - 21 : null;
  const frame = { body: "seated" };
  if (landed) frame.node = say("aaStack", coinStack(9, landed, glint).outline());
  if (growing && p % 4 < 3) frame.find = say("aaCoin", coinAt(10, 3 + landed * 2 + (3 - (p % 4)) * 3, p));
  if (within(p, 26, 28)) frame.find = say("aaTwinkle", twinkle(11, 16, p));
  if (within(p, 28, 33)) frame.find = say("aaCoin", coinAt(...arc(p - 28, [11, 11], [8, 6], 4, 5), p));
  return frame;
}

// B. At the counter: standing at a stall, and at an auctioneer's table.
const STALL = [
  "EENNEENNEE",
  "EENNEENNEE",
  "X.ZX.ZX.ZX",
  "a........a",
  "a........a",
  "a........a",
  "a........a",
  "a........a",
  "a........a",
  "UUUUUUUUUU",
  "AAaAAaAAaA",
  "AAaAAaAAaA",
  "AAaAAaAAaA",
  "aaaaaaaaaa",
];
function vendorB(t) {
  const p = t % 24, item = Math.floor(t / 24);
  const stall = layer().art(STALL, 13, 3).outline().art([".N.", "LhL"], 19, 8).art(["i"], 20, 10);
  const frame = { body: within(p, 4, 7) || within(p, 16, 18) ? "strike" : "stand", back: ["vbStall", stall] };
  if (p < 4) frame.held = say("vbItem", junk(item, 9, 6));
  if (within(p, 4, 7)) frame.held = say("vbItem", junk(item, 12, 8));
  if (within(p, 7, 11)) frame.node = say("vbItem", junk(item, 14, 8));
  if (within(p, 11, 13)) frame.find = say("vbFlash", star(15, 10, "W", "Y"));
  if (within(p, 13, 18)) frame.node = say("vbCoins", layer().art(["GY..", "OGGY", "GYOG"], 14, 8).outline());
  if (within(p, 18, 22)) frame.find = say("vbPaid", coinAt(...arc(p - 18, [14, 9], [9, 7], 5, 4), p));
  if (p >= 22) frame.find = say("vbTwinkle", twinkle(10, 8, p));
  return frame;
}
const TABLE = ["UUUUUUUUUUU", ".AAaAAAaAA.", ".AA.....AA.", ".aa.....aa."];
const GAVEL_UP = ["NZZt.", "NZZt.", ".aa..", "..a..", "..Aa."];
const GAVEL_DOWN = ["NZt..", "NZtAA", "NZt.a"];
const PADDLE = ["NNN", "NEN", "NNN", ".a.", ".a."];
function auctionB(t) {
  const p = t % 36, lot = LOTS[Math.floor(t / 36) % LOTS.length];
  const bidding = within(p, 2, 6) || within(p, 9, 13), hit = p === 18 || p === 21;
  const raised = within(p, 16, 18) || p === 20;
  const frame = { body: bidding ? "raise" : "stand" };
  const table = layer().art(TABLE, 13, 3).art(["BBB"], 20, 7).outline();
  table.art(raised ? GAVEL_UP : GAVEL_DOWN, 20, raised ? 11 : 8);
  frame.back = say("abTable", table);
  if (p < 24) frame.node = say("abLot", layer().art(lot, 14, 8 + ((t >> 2) % 2)).outline());
  frame.held = say("abPaddle", layer().art(PADDLE, bidding ? 9 : 10, bidding ? 13 : 5).outline());
  if (p === 3 || p === 10) frame.fleck = say("abBid", layer().set(8, 19, "Y").set(10, 20, "W").set(12, 19, "Y"));
  if (hit) frame.fleck = say("abBang", layer().set(18, 9, "W").set(18, 11, "Y").set(25, 9, "W").set(25, 11, "Y"));
  if (within(p, 24, 30)) frame.find = say("abLot", layer().art(lot, ...arc(p - 24, [14, 9], [4, 17], 5, 6)).outline());
  if (within(p, 30, 34)) frame.find = say("abLot", layer().art(lot, 4, 17).outline());
  if (p >= 34) frame.find = say("abTwinkle", twinkle(6, 20, p));
  return frame;
}

// C. Weigh and browse: a merchant's scales, and the auction house's listings on a board.
function scales(tilt, load, coins, flash) {
  const l = layer(), brass = flash ? "W" : "G", shade = flash ? "Y" : "O";
  l.art(["OGGGO"], 14, 3).line(16, 4, 16, 13, shade).set(16, 14, brass);
  l.line(12, 13 + tilt, 16, 13, brass).line(16, 13, 20, 13 - tilt, brass);
  const pans = [[12, 8 + tilt], [20, 8 - tilt]];
  for (const [u, r] of pans) {
    l.set(u, r + 4, "Z").set(u - 1, r + 2, "Z").set(u + 1, r + 2, "Z").line(u - 2, r, u + 2, r, shade);
  }
  if (load != null) l.art(JUNK[load % JUNK.length], 11, pans[0][1] + 1);
  const pile = [[19, 1], [20, 1], [21, 1], [20, 2]];
  for (let i = 0; i < coins; i++) l.set(pile[i][0], pans[1][1] + pile[i][1], i % 2 ? "Y" : "G");
  return l.outline();
}
function vendorC(t) {
  const p = t % 24, item = Math.floor(t / 24);
  const loaded = within(p, 4, 20), coins = p < 7 || p >= 20 ? 0 : Math.min(4, Math.floor((p - 7) / 2) + 1);
  const tilt = !loaded ? 0 : coins < 2 ? -2 : coins < 4 ? -1 : 0;
  const frame = { body: "crouch", node: say("vcScales", scales(tilt, loaded ? item : null, coins, p === 16 || p === 17)) };
  if (p < 4) frame.find = say("vcItem", junk(item, ...arc(p, [9, 5], [11, 9], 5, 4)));
  if (within(p, 6, 13) && p % 2 === 0) frame.find = say("vcCoin", coinAt(20, 14, p));
  if (within(p, 17, 20)) frame.find = say("vcTwinkle", twinkle(16, 18, p));
  if (within(p, 20, 24)) frame.find = say("vcCoin", coinAt(...arc(p - 20, [19, 9], [9, 6], 7, 4), p));
  return frame;
}
const LISTINGS = [["F", 3], ["L", 4], ["V", 3], ["E", 4], ["F", 4], ["Z", 3]];
const LIST_ROWS = 4;
function auctionC(t) {
  const p = t % 12, page = Math.floor(t / 12), picked = 3;
  const cursor = Math.min(picked, Math.floor(p / 2)), bought = p >= 7;
  const board = layer();
  for (const u of [13, 23]) board.line(u, 3, u, 17, "a");
  for (let r = 6; r <= 16; r++) board.line(13, r, 23, r, "D");
  board.line(13, 17, 23, 17, "A").line(13, 5, 23, 5, "A").outline();
  for (let i = 0; i < LIST_ROWS; i++) {
    const [colour, width] = LISTINGS[(i + page) % LISTINGS.length], r = 15 - i * 3 + (p >= 11 ? 1 : 0);
    const here = i === cursor && p < 11;
    if (here) for (let k = 0; k < 2; k++) board.line(14, r - k, 22, r - k, bought ? (p % 2 ? "W" : "G") : "Y");
    board.art([colour + colour, colour + colour], 14, r - 1).line(17, r, 16 + width, r, "B").set(22, r, bought && here ? "R" : "O");
  }
  const frame = { body: within(p, 6, 10) ? "strike" : "stand", back: say("acBoard", board) };
  if (within(p, 7, 11)) frame.find = say("acCoin", coinAt(...arc(p - 7, [11, 9], [18, 7], 3, 4), p));
  return frame;
}
// Round 2: vendor A was picked. Auctions that stay on the log and keep to about its room.
// SIT_RAISED and SIT_STRIKE are the seated figure with the smith's near arm.
const SIT_RAISED = [...STAND_RAISED.slice(0, 10), ...SIT.slice(10)];
const SIT_STRIKE = [...STAND_STRIKE.slice(0, 10), ...SIT.slice(10)];
const SEATED_LOTS = [...LOTS, [".GGG.", "GRRRG", "GRYRG", "GRRRG", ".GRG.", "..G.."]];

// 1. Gavel: going once, going twice, sold.
const BLOCK = ["UUUUU", "aAAAa", ".aaa."];
const HAND_GAVEL_UP = ["NZZZt", "NZZZt", "..a..", "..a..", "..A.."];
const HAND_GAVEL_DOWN = ["..NZ", "aaZZ", "..ZZ", "..Zt"];
function auction1(t) {
  const p = t % 24, bangs = [4, 10, 16], since = Math.min(...bangs.map((b) => (p >= b ? p - b : 99)));
  const down = since < 3, up = bangs.some((b) => p === b - 1 || p === b - 2), sold = p >= 16;
  const frame = { body: down ? "sitStrike" : up ? "sitRaise" : "seated", node: say("a1Block", layer().art(BLOCK, 11, 3).outline()) };
  frame.held = say("a1Gavel", layer().art(down ? HAND_GAVEL_DOWN : HAND_GAVEL_UP, down ? 11 : up ? 8 : 9, down ? 6 : up ? 14 : 7).outline());
  if (since === 0) frame.fleck = say("a1Bang", layer().set(10, 7, "W").set(16, 7, "W").set(16, 9, "Y").set(15, 11, sold ? "W" : "Y"));
  if (since === 1) frame.fleck = say("a1Bang", layer().set(16, 8, "Y").set(16, 11, sold ? "W" : "O"));
  if (within(p, 17, 22)) frame.find = say("a1Coin", coinAt(...arc(p - 17, [13, 9], [7, 6], 9, 5), p));
  if (p >= 22) frame.find = say("a1Twinkle", twinkle(8, 8, p));
  return frame;
}

// 2. Bidding paddle: two bids, and the lot on the crate is theirs.
const LOT_CRATE = ["AAAAA", "aAaAa", "AAAAA"];
function auction2(t) {
  const p = t % 24, lot = SEATED_LOTS[Math.floor(t / 24) % SEATED_LOTS.length];
  const bidding = within(p, 3, 6) || within(p, 8, 12);
  const frame = { body: bidding ? "sitRaise" : "seated", back: say("a2Crate", layer().art(LOT_CRATE, 11, 3).outline()) };
  if (p < 14) frame.node = say("a2Lot", layer().art(lot, 11, p === 0 ? 8 : 7).outline());
  frame.held = say("a2Paddle", layer().art(PADDLE, bidding ? 9 : 7, bidding ? 14 : 5).outline());
  if (p === 3 || p === 8) frame.fleck = say("a2Bid", layer().set(7, 18, "Y").set(10, 21, "W").set(13, 18, "Y"));
  if (within(p, 12, 14)) frame.find = say("a2Flash", star(13, 14, "W", "Y"));
  if (within(p, 14, 20)) frame.find = say("a2Lot", layer().art(lot, ...arc(p - 14, [11, 7], [4, 6], 9, 6)).outline());
  if (within(p, 20, 23)) frame.find = say("a2Twinkle", twinkle(6, 9, p));
  return frame;
}

// 3. Small board: C's listings on a board small enough for the seat.
function auction3(t) {
  const p = t % 12, page = Math.floor(t / 12), cursor = Math.min(2, p >> 1), bought = p >= 6;
  const board = layer();
  for (let r = 5; r <= 14; r++) board.line(11, r, 16, r, "D");
  board.line(11, 15, 16, 15, "A").line(11, 4, 16, 4, "A").set(11, 3, "a").set(16, 3, "a").outline();
  for (let i = 0; i < 3; i++) {
    const r = 14 - i * 3, colour = LISTINGS[(i + page) % LISTINGS.length][0], here = i === cursor;
    if (here) for (let k = 0; k < 2; k++) board.line(11, r - k, 16, r - k, bought ? (p % 2 ? "W" : "G") : "W");
    if (!(here && bought)) board.art([colour + colour, colour + colour], 11, r - 1);
    board.line(14, r, 15, r, "B").set(16, r, "O");
  }
  const frame = { body: within(p, 5, 8) ? "sitStrike" : "seated", back: say("a3Board", board) };
  const icon = LISTINGS[(2 + page) % LISTINGS.length][0];
  if (within(p, 6, 11)) frame.find = say("a3Icon", layer().art([icon + icon, icon + icon], ...arc(p - 6, [11, 7], [6, 7], 4, 5)).outline());
  if (p === 11) frame.find = say("a3Twinkle", twinkle(7, 8, p));
  return frame;
}
const TRADE_POSES = {
  vendorA: [vendorA, 36], auctionA: [auctionA, 36],
  auction1: [auction1, 24], auction2: [auction2, 72], auction3: [auction3, 72],
};
