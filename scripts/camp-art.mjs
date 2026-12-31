// Builds the Camp's art from pixel grids: Media/CampSprites.tga (every
// sprite, a 1-pixel transparent gutter round each cell),
// Media/Dither50.tga and Media/Dither25.tga (the Dungeons tab's bar fills),
// Media/CampBackdrop.tga (the static night sky, hills, pines and the fire's
// glow on the ground), Media/CampPocketBackdrop.tga (the Pocket Camp's
// soft-edged piece of it), the same two by day (…Day) and in winter
// (…Winter, …DayWinter), Media/CampLight.tga (the fire's light on the
// window under the band), Media/EmptyStates.tga (the empty states'
// vignettes) and UI/CampSheet.lua (where each sprite sits, plus the
// firelight rim and each look's blink colour). The
// grids come from the prototype (prototype/ui-personality). Run it after
// changing a grid: node scripts/camp-art.mjs. See docs/design/camp.md.
//
// Figures come as two layers with the same rectangle: cloth, in greys so a
// class colour tint multiplies to the prototype's tones (CLOTH), and skin
// and outline, drawn untinted over it.

import { writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");

const PAL = {
  K: "#0b0a12", S: "#e8b890", s: "#b98465", W: "#fff3c4", Y: "#ffe9a0", G: "#ffd14a", O: "#f0a21c",
  R: "#c9481c", B: "#5a3a24", b: "#3a2518", T: "#8c8796", t: "#5d5966", L: "#70e370", P: "#f2b8d0",
  Z: "#adabb8", F: "#7fc4ee", f: "#3f7fb8", N: "#ece8d8", A: "#c89a5a", a: "#8f6a3a", r: "#5a1620",
  p: "#e98f80", h: "#5e3b22", H: "#86562f",
};
// Cloth tones, lit from above-left: 1 white, 2 at 80%, 3 at 60% and 4 at
// 42%, tinted by the class colour in game. A sleeper's hood is full tone
// and their quilt (5 to 8) is those at 55%, as the prototype shaded
// bedrolls.
const CLOTH = { 1: "#ffffff", 2: "#cccccc", 3: "#999999", 4: "#6b6b6b" };
const BED_CLOTH = { 1: "#ffffff", 2: "#cccccc", 3: "#999999", 5: "#8c8c8c", 6: "#707070", 7: "#545454", 8: "#3b3b3b" };

// The Tailored figure (#340, prototypes/refined-avatars.html on the
// prototype/refined-avatars branch): a hair fringe (h, H) under the hood,
// blush (p), a gold clasp over a dark placket, a belt with a buckle and
// leather boots.
const SIT = [
  "....KKKK....", "...K1112K...", "..K111223K..", "..K2hHhh3K..", "..KSKSSKsK..", "..KpSSSspK..", "...K2332K...",
  "..K12YG23K..", ".K11244233K.", ".KSHBYBBBsK.", ".KK124423KK.", "..KHbKKBbK..", "..KKK..KKK..",
];
const DUNGEON_HEAD = [
  "....KKKK....", "...K1112K...", "..K112223K..", "..K1hHhh3K..", ".K2SKSSKs3K.", ".K2pSSSsp4K.", "..K122233K..",
];
const HOP = [
  "..K.KKKK.K..", ".KSK1112KsK.", ".K11111233K.", ...SIT.slice(3, 8),
  "..K124423K..", "..KHBYBBBK..", "..K124423K..", ...SIT.slice(11),
];
// Asleep under a quilt, the head in side profile looking up (#340,
// prototypes/sleep-poses.html, B7): a round hood round the back of the
// head, the quilt rising over the hip and the feet. Two breathing frames,
// the hip down in the second.
const BED = [
  ["...KKKKK..KKKK.KK.", "..K1SSSSKK5556K56K", ".K12SKSSK56556556K", ".K12SpSSK65667567K", "..K3SSSsK77877878K", "...KKKKKKKKKKKKKK."],
  ["...KKKKK.......KK.", "..K1SSSSKKKKKKK56K", ".K12SKSSK56555566K", ".K12SpSSK65676567K", "..K3SSSsK77877878K", "...KKKKKKKKKKKKKK."],
];
const GRAVE = ["..ZZZT..", ".ZTTTTt.", "ZTTTTTTt", "ZTTttTTt", "TTttttTt", "ZTTttTTt", "TTTTTTtt", "ttttttt."];
const FLOWER = [".P.", "PGP", ".P.", ".L."];
const SPARK = ["..W..", ".WGW.", "WGYGW", ".WGW.", "..W.."];
const FIRE = [
  [".....R.....", "....RO.....", "....ROR....", "....ROOR.R.", "..R..ROR.R.", "..OR.OGROO.", ".ROOROGGOR.", ".ROGGYGGOR.", "ROGGYYWYGOR", "ROGYYWWYGOR", ".OGYWWWYGO.", "..ROGGGGR.."],
  ["....R......", "....R......", ".....O...R.", "..R..OR.RO.", ".RO..OO.RO.", ".ROOROGGOR.", "..OGGYYGOR.", "R.OGGYWGO.R", "ROGYYYWYGOR", "ROGYWWWYGOR", ".OGYWWWYGO.", "..ROGGGGR.."],
  [".........R.", "..R.....R..", "..OR...RO..", "..RO...OO..", "..ROOROGO..", "R.OOGOGOR..", "ROOGGYYGO.R", ".OGYYWYGORO", ".OGYWWYYGO.", "ROGYWWWYGOR", ".OGYYWWYGO.", "..ROGGGGR.."],
  ["..R........", "...R...R...", "...OR..OR..", "...OO.RO...", ".R.OGROO.R.", ".OROGOOR.O.", ".OGGYGGOOR.", ".OGYWYYGGO.", "ROGYYWWYGOR", "ROGYYWWYGOR", ".OGYWWWYGO.", "..ROGGGGR.."],
  [".......R...", "....R......", ".R..OR.....", ".O..OOR..R.", ".RO.OGO.RO.", "..OROGGROO.", "..OGGYYGO..", "R.OGGYWYGO.", "ROGYYWWYGOR", "ROGYWWYYGOR", ".OGYWWWYGO.", "..ROGGGGR.."],
  ["....R......", ".....O.....", "....RO...R.", "....OO..RO.", "..RROGO.O..", "..OOGYGOOR.", ".ROGGYYGGO.", ".OGYYWYYGO.", "ROGYWWWYGOR", "ROGYYWWYGOR", ".OGYYWWYGO.", "..ROGGGGR.."],
];
const LOGS = ["..Ha.......aH..", ".aAHHR...RHHAa.", "bHBbHOROROHbBHb", "..bbBBBbBBBbb.."];
const SEAT = [".aHHHBBHHHHHa.", "aBBbBBBBbbBBHa", ".bbbbbbbbbbbb."];
// Sleep marks: three z's, small to normal, rising from the sleeper's head.
const SLEEP = [
  ["ZZZ", ".Z.", "Z..", "ZZZ"],
  ["ZZZZ", "..Z.", ".Z..", "ZZZZ"],
  ["ZZZZZ", "...Z.", "..Z..", ".Z...", "ZZZZZ"],
];
// The sky's lights (docs/design/camp.md, Day and night; chosen in #267):
// the sun, its rays pulsing between two frames, and the moon on
// each of 28 nights from one new moon to the next, drawn as bffcamp.com draws
// it (src/camp/moon.ts in bff-wow-web): it grows from the right, and the dark
// side shows a little, but for the new moon, nearly as dark as the sky.
// Light sources, so not outlined. The stars are single pixels in the
// backdrop's star tones, the brightest the glint.
const SUN_PAL = { W: "#fff3c4", Y: "#ffe9a0", G: "#ffd14a" };
const SUN = [
  ["....G....", ".G..G..G.", "...YYY...", "..YWWWY..", "GGYWWWYGG", "..YWWWY..", "...YYY...", ".G..G..G.", "....G...."],
  [".........", "....G....", "..GYYYG..", "..YWWWY..", ".GYWWWYG.", "..YWWWY..", "..GYYYG..", "....G....", "........."],
];
const MOON_NIGHTS = 28, MOON_RADIUS = 4;
const MOON_PAL = { M: "#f1ead0", W: "#fffbe8", s: "#d3cbb0", d: "#4a5486", e: "#424b7a", n: "#141b40" };
const MOON_SEAS = [[-0.32, -0.2, 0.34], [0.3, 0.12, 0.24], [-0.1, 0.52, 0.2]];
function moon(night) {
  const phase = night / MOON_NIGHTS, edge = Math.cos(phase * 2 * Math.PI), reach = MOON_RADIUS + 0.35;
  const across = Array.from({ length: 2 * MOON_RADIUS + 1 }, (_, i) => (i - MOON_RADIUS) / reach);
  const tone = (u, v) => {
    if (u * u + v * v > 1) return ".";
    if (night === 0) return "n";
    const limb = edge * Math.sqrt(1 - v * v);
    const lit = phase < 0.5 ? u > limb : u < -limb;
    const sea = MOON_SEAS.some(([x, y, size]) => Math.hypot(u - x, v - y) < size);
    if (!lit) return sea ? "e" : "d";
    return sea ? "s" : u + v < -0.7 ? "W" : "M";
  };
  return paint(across.map((v) => across.map((u) => tone(u, v)).join("")), MOON_PAL);
}
const STAR_TONES = { dim: "#4a4c6e", mid: "#7d7f9e" };
// The Pocket Camp's poses and one-off animations (docs/design/pocket-camp.md).
// Fishing (chosen in round 3 of prototypes/camp-fishing.html, on the
// prototype/fishing-visuals branch): a rod arcing out from a seated
// figure's hand towards the fire, in runs of 2, 2, 1, 1 then flat with the
// tip drooping a pixel, outlined so it reads on the ground behind it. Its
// line hangs straight down from the tip (FISH_LINE_X, in the figure's
// columns, with CampScene placing the rod at 7) to a bobber in a pond on
// the ground rows under the seat, with rings round the bobber. All of it
// is drawn mirrored on the fire's right. The line's two frames bob the
// bobber; a fish leaps along a path CampScene holds and lands in a splash.
// CampSheet.fishing carries the pond's and line's geometry.
const ROD = outlined(["....AA.", "...A..N", "..A....", "..A....", ".A.....", ".A.....", "a......"]);
const FISH_LINE_X = 14;
const FISH_LINE = [
  ["Z", "Z", "Z", "Z", "Z", "Z", "Z", "N", "R", "."],
  ["Z", "Z", "Z", "Z", "Z", "Z", "Z", "Z", "N", "R"],
];
const LEAP_FISH = outlined([".NF", "Fff"]);
const LEAP_RISE = outlined(["NF.", ".ff"]);
const LEAP_DIVE = outlined(["..F", "NFf"]);
const POND_PAL = { w: "#0e2238", d: "#1d4a7a", m: "#2f6fae", l: "#6fb3e6", g: "#d8f0ff" };
const SPLASH = ["g.N.g", ".lgl."];
// The pond's core is open water across the figure's columns 0 to 14; each
// row reaches past it at both ends, its outermost columns in the listed end
// tones (outermost first), so the whole pond is 21 columns from -3. Rows
// top first: the lip, the middle (with the glints), the deep bottom. Two
// neighbours' ponds would overlap, so CampScene cuts the ends that face
// each other and joins the cores with POND_WATER, one column of the rows'
// fills. A glint shows on the middle row for 5 ticks at a time, at columns
// 0, 8, none, 4 and 12 in turn, as the prototype twinkled them.
const POND_CORE = [0, 14];
const POND_ROWS = [
  { fill: "l", ends: ["w"] },
  { fill: "m", ends: ["w", "d", "m"] },
  { fill: "d", ends: ["w"] },
];
const POND_REACH = Math.max(...POND_ROWS.map((row) => row.ends.length));
const POND_GLINTS = [0, 8, null, 4, 12];
const POND_WATER = POND_ROWS.map((row) => row.fill);
// The rings round the bobber on the pond's middle row: a step out, two
// steps out, then none.
const RIPPLES = [".g.g.", "l...l"];
function pond(glint) {
  const from = POND_CORE[0] - POND_REACH, to = POND_CORE[1] + POND_REACH;
  return paint(POND_ROWS.map((row, i) => {
    let line = "";
    for (let u = from; u <= to; u++) {
      const out = Math.max(POND_CORE[0] - u, u - POND_CORE[1], 0);
      const end = out > 0 ? row.ends.length - out : -1;
      if (out > row.ends.length) line += ".";
      else if (end >= 0) line += row.ends[end];
      else line += i === 1 && u === glint ? "g" : row.fill;
    }
    return line;
  }), POND_PAL);
}
// A ding's gold star, a rare find's fish held up, and a death's smoke.
const STAR = ["..G..", "GGYGG", ".GYG.", ".G.G.", "G...G"];
const FISH = [".NNF...F", "FFKFFFfF", "FfFFfffF", ".NNf...f"];
const SMOKE = [
  ["..TT...", ".TTTT..", "TTtTTT.", ".TTTtT.", "..tt..."],
  [".T..TT.", "T.TT..T", ".T..T..", "T..T..T", "..T.T.."],
];
// A figure as a skeleton, for a while after a death: the seated figure's
// outline in bone: a skull, a spine, ribs and a pelvis. One layer, untinted.
const SKELETON = ["....KKKK....", "...KNNNNK...", "..KNNNNNNK..", "..KNKNNKNK..", "..KNKNNKNK..", "..KNNNNNNK..", "...KNNNNK...", "...KKNNKK...", ".KNNNNNNNNK.", ".KNKKNNKKNK.", ".KKNNNNNNKK.", "..KNKKKKNK..", "..KKK..KKK.."];
// A dark outline round a grid's shape, one pixel on every side (corners
// too), so a tool still reads with the game world behind it.
function outlined(rows) {
  if (rows.some((row) => row.length !== rows[0].length)) throw new Error(`Uneven sprite rows: ${rows.join("/")}`);
  const w = rows[0].length + 2, h = rows.length + 2;
  const at = (x, y) => (rows[y - 1] && rows[y - 1][x - 1] && rows[y - 1][x - 1] !== "." ? rows[y - 1][x - 1] : null);
  const out = [];
  for (let y = 0; y < h; y++) {
    let line = "";
    for (let x = 0; x < w; x++) {
      const own = at(x, y);
      if (own) { line += own; continue; }
      let near = false;
      for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) if (at(x + i, y + j)) near = true;
      line += near ? "K" : ".";
    }
    out.push(line);
  }
  return out;
}

// Head pieces (docs/design/camp.md, Head pieces), from the prototype
// (prototypes/look-hats.html on the prototype/241-head-pieces branch):
// fill-only grids, outlined like the tools, in PAL plus HAT_PAL, an _ a
// hole the outline leaves open (the helmets' eye slits on the face's eye
// row, #438, so the face and its blink show through). Untinted,
// drawn over a figure's head. brow is the fill row whose underside sits on
// the seated figure's forehead (its row 2), so CampScene can place each one
// on any pose; CampSheet.hats carries it.
const HAT_PAL = {
  x: "#1d1b26", X: "#34303f", q: "#55506a",
  g: "#2c5a33", h: "#468a46", i: "#6db35e",
  v: "#2c1d4f", V: "#45307e", u: "#6f55b5",
  d: "#1c2440", e: "#2c3a66", E: "#4a5d94",
};
const HATS = [
  { key: "templar", brow: 3, rows: [
    "....GO....",
    "...ZGOT...",
    "..ZNGOTt..",
    ".ZNZGOTTt.",
    ".ZZZGOTTt.",
    "GGGGGGGGGO",
    "ZK______Kt",
    "GGGGGGGGOO",
    ".TKTGOKTt.",
  ] },
  { key: "centurion", brow: 3, rows: [
    "...RRRR...",
    "....rR....",
    "...ZZZT...",
    "..ZNZZTt..",
    ".ZNZZZTTt.",
    ".ZZZZZTTt.",
    "ZK______Kt",
    "ZZZTKKZTTt",
    ".ZZTKKTTt.",
    ".ZT.KK.Tt.",
  ] },
  { key: "dwarf", brow: 2, rows: [
    "...TZZT...",
    "..TZNZTt..",
    ".TZZZTTTt.",
    "GGGGGGGGGO",
    "T...GO...t",
    "TK______Kt",
    "aAaaaaaaAa",
    ".aaAaaAaa.",
    "...aaaa...",
  ] },
  { key: "wolfskin", brow: 4, rows: [
    ".Tt....tT.",
    "..TTTTTT..",
    ".TYTTTTYT.",
    ".tTTZZTTt.",
    "TtTNZZNTtT",
    "Tt......tT",
    "t........t",
  ] },
  { key: "coonskin", brow: 3, rows: [
    ".aAAAAAAa.",
    ".AAaAAaAA.",
    ".AaAAaAAAB",
    ".BBBBBBBBA",
    ".........b",
    ".........A",
    ".........b",
  ] },
  { key: "cowboy", brow: 4, rows: [
    "....AAAA....",
    "...AaAAAA...",
    "...bbbbbb...",
    "a..AAAAAA..a",
    "aAAAAAAAAAAa",
  ] },
  { key: "straw", brow: 4, rows: [
    "....GYYG....",
    "...GYWYYGO..",
    "...RRRRRR...",
    ".OGYYYYYYGO.",
    "aOGGGGGGGGOa",
  ] },
  { key: "fez", brow: 3, rows: [
    "...RRRRr..",
    "...RORRrG.",
    "...RORRrG.",
    "..RRRRRRr.",
  ] },
  { key: "beret", brow: 3, rows: [
    ".....d....",
    "..dEeeed..",
    ".dEeeeeeed",
    "..dddddddd",
  ] },
  { key: "circlet", brow: 1, rows: [
    "....YG....",
    ".GOGFfGOG.",
  ] },
  { key: "bandana", brow: 2, rows: [
    "...RRRR...",
    "..ROORRR..",
    ".rRRRRRRrR",
    "........rR",
    ".........r",
  ] },
  { key: "cap", brow: 4, rows: [
    ".........R",
    "...hhh..RO",
    "..hiihhRO.",
    ".ghhhhhRhg",
    "gggggggggg",
  ] },
  { key: "wizard", brow: 4, rows: [
    "......vv..",
    ".....uV...",
    "...vuVVv..",
    "..vuVGVVv.",
    "vvuuVVVVvv",
  ] },
  { key: "horns", brow: 3, rows: [
    "N........N",
    "N..TZZT..N",
    "NNTZZTTTNN",
    ".tTTTTTTt.",
  ] },
  { key: "tophat", brow: 4, rows: [
    "..XXXXXX..",
    "..XqXXXx..",
    "..XqXXXx..",
    "..rrrrrr..",
    "xXXXXXXXXx",
  ] },
];

// Pets (docs/design/camp.md, Pets), from the prototype
// (prototypes/camp-pets.html on the prototype/242-pets branch), its large
// size: fill-only grids facing right, outlined like the tools, in PAL plus
// PET_PAL. Each has an awake sprite, its idle's second frame (a blink, a
// wag, an ear twitch or a tail flick) and a curled-up asleep one, no wider
// than Core's LAYOUT.pet outlined. CampScene mirrors them on the fire's
// right, so they face their Member.
const PET_PAL = { g: "#2c5a33", h: "#468a46", i: "#9bd47a", c: "#b8501c" };
const PETS = {
  cat: {
    sit: [".....Z..Z", ".....TtTt", "Z....YTYT", "T....ZPZN", ".t..ZTTNt", ".tZTTtTNT", "..TtTTtNt", "..TtTtTZZ"],
    idle: [".....Z..Z", ".....TtTt", ".....tTtT", "Z....ZPZN", "T...ZTTNt", ".tZTTtTNT", "..TtTTtNt", "..TtTtTZZ"],
    asleep: [".......Z.Z", "...ZZTTTtT", "..TtTtTtTt", ".ZTTtTTZZP", "TTTtttTZNN", ".ZZTTttttt"],
  },
  dog: {
    sit: ["....AAAA..", "...HANKAAA", "...HAAAANK", "N..BAAAN..", "a..AAANN..", ".aAAAANZ..", ".AaAaAAN..", ".aaAaaNN.."],
    idle: ["....AAAA..", "N..HANKAAA", "a..HAAAANK", ".a.BAAAN..", "..AAAANN..", ".aAAAANZ..", ".AaAaAAN..", ".aaAaaNN.."],
    asleep: [".....AAA...", "....HAAaAA.", "..AAHAAaANK", ".aAAaAAAZNN", "NaaaaaaANNN"],
  },
  owl: {
    sit: ["Aa.....aA", ".HAAAAAH.", "HNNHHHNNH", "NYKNANKYN", "BZNHOHNZB", "aBHaOaHBa", ".BHANAHB.", ".bBaAaBb.", "..O...O.."],
    idle: [".a.....a.", ".HAAAAAH.", "HNNHHHNNH", "NbbNANbbN", "BZNHOHNZB", "aBHaOaHBa", ".BHANAHB.", ".bBaAaBb.", "..O...O.."],
    asleep: [".aAAAAAa.", "HNNHHHNNH", "NbbNANbbN", "BZNHOHNZB", "aBHAAAHBa", ".BHaAaHB.", "..bBBBb.."],
  },
  frog: {
    sit: [".WW...WW.", "WKWihiWKW", "ihhhhihhi", "hgggggggh", "ghiiiiihg", "hghiNihgh", "ihg...ghi"],
    idle: [".hh...hh.", "hggihiggh", "ihhhhihhi", "hgggggggh", "ghiiNiihg", "hgiiNiigh", "ihg...ghi"],
    asleep: [".gg...gg.", "ihhhhihhi", "hgggggggh", "ghiiiiihg", "ihg...ghi"],
  },
  rabbit: {
    sit: ["...NP.NP.", "....NPNP.", "....ZNZN.", "....NNNN.", "....NKNNP", "N..ZNNNN.", "ZNNNNZNZ.", ".NNNZNZ..", ".ZNNtNN.."],
    idle: ["......NP.", "..NP.NP..", "....ZNZN.", "....NNNN.", "....NKNNP", "N..ZNNNN.", "ZNNNNZNZ.", ".NNNZNZ..", ".ZNNtNN.."],
    asleep: ["...ZNNPPN..", "..NNNNNNNN.", ".NNZNZNNtNP", "NNNNNZNNNN.", ".ZZZNNZZZ.."],
  },
  fox: {
    sit: ["......R.R..", "......OAO..", "N.....OKOOK", "NO....OANN.", "AO...OOON..", "cO..OAcON..", ".cOOOccNZ..", "..cbOcbNN.."],
    idle: ["......R.R..", "......OAO..", "......OcOOK", "NN....OANN.", "AO...OOON..", ".cO.OAcON..", ".cOOOccNZ..", "..cbOcbNN.."],
    asleep: [".......R.R.", "....AOOOAO.", "..OOOAcOcOK", ".AOOcccOANN", "OOOOAcccNNN", "NNNccccccZ."],
  },
};
const PET_WIDTH = 13;
const petSprite = (key, frame) => "pet" + key[0].toUpperCase() + key.slice(1) + (frame || "");
for (const [key, pet] of Object.entries(PETS)) {
  for (const rows of Object.values(pet)) {
    if (outlined(rows)[0].length > PET_WIDTH) throw new Error(`${key} is wider than LAYOUT.pet`);
  }
}

// What a Member is doing, for the Pocket Camp (docs/design/pocket-camp.md).
// Held in a standing figure's raised hand: a blade (fighting) and a hammer
// (crafting). A torch (in a dungeon or raid) is the held pose further on.
const BLADE = outlined(["..W..", ".WZt.", ".WZt.", ".WZt.", ".WZt.", ".WZt.", ".WZt.", "GGGGG", "..B..", "..G.."]);
const HAMMER = outlined(["ZZZZZt", "ZNZZZt", "ZZZZZt", "..Aa..", "..Aa..", "..Aa..", "..Aa..", "..Aa.."]);
// Gathering (set B of prototypes/camp-gathering.html, on the
// t3/prototype-animated-gathering-sprites branch), one looping animation
// per profession. Mining swings a straight pick with pale points down onto
// an ore node; chips fly on each hit and every 4th swing a piece of ore
// arcs up and twinkles. Herbalism kneels by three flowers, picks them one
// at a time into a basket behind it, then the patch grows back from buds.
// Skinning kneels by a boar, head toward the fire, and cuts it with a
// short knife, a drop of blood on each hit and a stain under it.
// The art is drawn as the prototype drew it, in a figure's columns (0 to
// 11, the fire beyond 11) and rows up from the ground, its figure standing
// on row 3. Every tick of each cycle becomes a frame: the figure's body
// and the sprite in each of CampScene's slots (back, behind the figure;
// node, held, fleck and find over it, each over the one before), each
// sprite at the column and row of its bottom-left pixel. Sprites that
// differ only in where they are drawn share a name. CampSheet.working
// carries the frames and how far each animation reaches past the figure,
// toward the fire and away; Core's LAYOUT gives each that much room.
const CROUCH = [...SIT.slice(0, 10), "KBBBbKKBBBbK", "KKKKK..KKKKK"];
// The wheel and the boar sit on the ground, so their fills are light
// enough to read at 3:1 on the night's ground and the day's grass (#437),
// the dark outline doing the rest: a pale wood (rim U, spokes D, hub and
// stand Q) and a sandy boar (k, l and o lit), its dark lines drawn in the
// outline's tone.
const LIGHT_WOOD = { U: "#e0b880", D: "#ecd09c", Q: "#dcb47e" };
const PALE_BOAR = { k: "#dab28a", l: "#e6c39a", o: "#f4dfbe", y: "#f2b8c4", z: "#eeacba" };
const BOAR_SKIN = { j: "K", n: "k", m: "l", M: "o", v: "y", u: "z" };
const WORK_PAL = {
  ...PAL, h: "#468a46", g: "#2c5a33", i: "#9bd47a", c: "#c8682c", e: "#f2a868", p: "#e7e1f0",
  m: "#7a3e24", M: "#a8643a", n: "#4e2818", j: "#2a1410", u: "#c46a78", v: "#e89aa8", q: "#4a1c24",
  X: "#b8141e", E: "#d42a2a", V: "#9a5ce0", I: "#d6b4ff",
  ...LIGHT_WOOD, ...PALE_BOAR,
};
const FIGURE_COLUMNS = 12;
const ORE = ["..ZTTt..", ".ZTeTct.", "ZTcTTTtt", "TTTTeTct", "ttTttttt"];
const ORE_FIND = ["We", "ec"];
const ORE_CHIPS = ["W", "Y", "t"];
const ORE_U = 7;
const PICK_UP = [[0, 0, "a"], [0, 1, "A"], [0, 2, "A"], [0, 3, "A"], [-3, 4, "N"], [-2, 4, "Z"], [-1, 4, "Z"], [0, 4, "t"], [1, 4, "Z"], [2, 4, "Z"], [3, 4, "N"], [-1, 5, "Z"], [0, 5, "Z"], [1, 5, "Z"]];
const PICK_DIAG = [[0, 0, "a"], [1, 1, "A"], [2, 2, "A"], [3, 3, "A"], [4, 4, "t"], [3, 5, "Z"], [2, 6, "N"], [5, 3, "Z"], [6, 2, "N"], [5, 5, "Z"]];
const RAISED = { body: "hop", hand: [9, 14] };
const STRIKE = [9, 9];
const SWING = [
  { ...RAISED, dir: [-1, 1], pick: "pickBack" }, { ...RAISED, dir: [-1, 1], pick: "pickBack" },
  { ...RAISED, dir: [0, 1], pick: "pickUp" }, { ...RAISED, dir: [1, 1], pick: "pickFore" },
  { body: "seated", hand: STRIKE, dir: [1, 0], pick: "pickStrike", hit: 0 },
  { body: "seated", hand: STRIKE, dir: [1, 0], pick: "pickStrike", hit: 1 },
  { body: "seated", hand: STRIKE, dir: [1, 0], pick: "pickStrike", hit: 2 },
  { ...RAISED, dir: [1, 1], pick: "pickFore" },
];
const FIND_EVERY = 4;
const BASKET = [".AAA.", "A...a", "UQAUQ", "aAaAa", ".aAa."];
const FLOWERS = [{ u: 1, h: 4, c: "P" }, { u: 4, h: 5, c: "p" }, { u: 7, h: 4, c: "F" }];
const PATCH_U = 8;
const BASKET_U = -4;
const PER_FLOWER = 10;
const BOAR = [".....j.j.jj.....", "...jjjjjjjnj....", "..jMMMMmjMnmj...", ".jMMmnnmjMmmmj.N", "jmmmnmmmjmjNvvvN", "jmmnnmmjmmmNquqN", ".jnnnnnjnnnjuuuj", "..jnjjnjjnjjjjj."];
const BOAR_U = 6;
const CUT = [[1, 1], [1, 1], [1, 1], [1, 0], [1, 0], [1, 0]];
const KNIFE_HAND = [9, 4];

function layer() {
  const px = new Map();
  return {
    px,
    set(u, r, ch) { px.set(u + "," + r, ch); return this; },
    line(u0, r0, u1, r1, ch) {
      const n = Math.max(Math.abs(u1 - u0), Math.abs(r1 - r0));
      for (let k = 0; k <= n; k++) this.set(Math.round(u0 + ((u1 - u0) * k) / (n || 1)), Math.round(r0 + ((r1 - r0) * k) / (n || 1)), ch);
      return this;
    },
    art(rows, u0, r0, swap = {}) {
      rows.forEach((line, i) => [...line].forEach((ch, j) => {
        if (ch !== ".") this.set(u0 + j, r0 + rows.length - 1 - i, swap[ch] || ch);
      }));
      return this;
    },
    shift(du) {
      const moved = [...px];
      px.clear();
      for (const [key, ch] of moved) {
        const [u, r] = key.split(",").map(Number);
        px.set(u + du + "," + r, ch);
      }
      return this;
    },
    outline() {
      const add = [];
      for (const key of px.keys()) {
        const [u, r] = key.split(",").map(Number);
        for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) if (!px.has(u + i + "," + (r + j))) add.push(u + i + "," + (r + j));
      }
      for (const k of add) px.set(k, "K");
      return this;
    },
  };
}

// A layer as a sprite grid, top row first, and where its bottom-left sits.
function asSprite(l, pal = WORK_PAL) {
  const cells = [...l.px].map(([k, ch]) => [...k.split(",").map(Number), ch]);
  const us = cells.map((c) => c[0]), rs = cells.map((c) => c[1]);
  const u = Math.min(...us), row = Math.min(...rs);
  const w = Math.max(...us) - u + 1, h = Math.max(...rs) - row + 1;
  const grid = Array.from({ length: h }, () => Array(w).fill(null));
  for (const [cu, cr, ch] of cells) {
    if (!pal[ch]) throw new Error(`Unknown sprite colour ${ch} at ${cu},${cr}`);
    grid[h - 1 - (cr - row)][cu - u] = pal[ch];
  }
  return { grid, u, row };
}

function pick(hand, dir) {
  const l = layer(), [hu, hr] = hand, [dx, dy] = dir;
  if (dx !== 0 && dy !== 0) {
    const flip = dx < 0 ? -1 : 1;
    for (const [x, y, c] of PICK_DIAG) l.set(hu + x * flip, hr + y, c);
  } else {
    for (const [j, k, c] of PICK_UP) l.set(hu + dx * k - dy * j, hr + dy * k + dx * j, c);
  }
  return l.outline();
}
function knife(hand, dir) {
  const l = layer(), [hu, hr] = hand, [dx, dy] = dir;
  ["a", "a", "Z", "N", "W"].forEach((c, k) => l.set(hu + dx * k, hr + dy * k, c));
  return l.outline();
}
function chips(at, hit) {
  const l = layer(), [u, r] = at, [c1, c2, c3] = ORE_CHIPS;
  if (hit === 0) l.set(u + 1, r + 1, c1).set(u + 2, r + 2, c2).set(u - 1, r + 2, c1);
  if (hit === 1) l.set(u + 2, r + 3, c2).set(u + 3, r + 2, c1).set(u - 1, r + 4, c3);
  if (hit === 2) l.set(u + 3, r + 1, c3).set(u - 2, r + 3, c3);
  return l;
}
function arc(p, from, to, peak, steps) {
  const k = p / (steps - 1);
  return [Math.round(from[0] + (to[0] - from[0]) * k), Math.round(from[1] + (to[1] - from[1]) * k + peak * 4 * k * (1 - k))];
}
function twinkle(u, r, n) {
  const c = n % 2 ? "Y" : "W";
  return layer().set(u, r + 1, c).set(u, r - 1, c).set(u - 1, r, c).set(u + 1, r, c);
}
function flower(l, u, r, c) { return l.set(u, r, "Y").set(u - 1, r, c).set(u + 1, r, c).set(u, r + 1, c).set(u, r - 1, c); }
function patch(u0, r0, looks) {
  const l = layer();
  for (let x = 0; x < 9; x++) l.set(u0 + x, r0, x % 3 === 1 ? "g" : "h");
  for (const x of [0, 2, 6, 8]) l.set(u0 + x, r0 + 1, "h");
  FLOWERS.forEach((f, k) => {
    const look = looks[k], u = u0 + f.u;
    if (look === "gone") return;
    if (look === "bud") {
      for (let r = r0 + 1; r <= r0 + f.h - 3; r++) l.set(u, r, "i");
      l.set(u, r0 + f.h - 2, "h");
      return;
    }
    const top = r0 + f.h - 1 + (look === "lift" ? 1 : 0);
    for (let r = r0 + 1; r <= top - 2; r++) l.set(u, r, "i");
    flower(l, u, top, f.c);
  });
  return l.outline();
}

function mining(t) {
  const f = SWING[t % SWING.length];
  const frame = { body: f.body, node: ["ore", layer().art(ORE, ORE_U, 3).outline()], held: [f.pick, pick(f.hand, f.dir)] };
  if (f.hit != null) frame.fleck = [`oreChips${f.hit + 1}`, chips([12, STRIKE[1] + 1], f.hit)];
  const p = t % (SWING.length * FIND_EVERY) - 4;
  if (p >= 0 && p < 6) frame.find = ["oreFind", layer().art(ORE_FIND, ...arc(p, [10, 7], [9, 19], 3, 6)).outline()];
  else if (p >= 6 && p < 9) frame.find = [`oreTwinkle${p % 2 + 1}`, twinkle(10, 20, p)];
  return frame;
}
const LOOK_KEY = { full: "F", lift: "L", gone: "G", bud: "B" };
function herbalism(t) {
  const p = t % (PER_FLOWER * 3 + 6);
  const k = Math.min(3, Math.floor(p / PER_FLOWER)), q = p % PER_FLOWER, done = p >= PER_FLOWER * 3;
  const looks = FLOWERS.map((_, i) => done ? (p - PER_FLOWER * 3 < 3 ? "gone" : "bud") : i < k ? "gone" : i > k ? "full" : q < 4 ? "full" : q === 4 ? "lift" : "gone");
  const landed = done ? 3 : k + (q >= 9 ? 1 : 0);
  const basket = layer().art(BASKET, BASKET_U, 3).outline();
  for (let i = 0; i < landed; i++) basket.set(BASKET_U + 1 + i, 6, FLOWERS[i].c);
  const frame = {
    body: "crouch",
    back: [`basket${landed}`, basket],
    node: ["patch" + looks.map((look) => LOOK_KEY[look]).join(""), patch(PATCH_U, 3, looks)],
  };
  if (!done && q >= 5 && q < 9) {
    const at = arc(q - 5, [PATCH_U + FLOWERS[k].u, 7], [BASKET_U + 2, 8], 7, 4);
    frame.find = [`herb${k + 1}`, flower(layer(), ...at, FLOWERS[k].c).outline()];
  }
  return frame;
}
function skinning(t) {
  const n = t % CUT.length, dir = CUT[n], hit = n - 3;
  const boar = layer().art(BOAR, BOAR_U, 3, BOAR_SKIN).outline();
  boar.set(BOAR_U + 7, 2, "X").set(BOAR_U + 8, 2, "X");
  const frame = { body: "crouch", back: ["boar", boar], held: [dir[1] ? "knifeDown" : "knifeLevel", knife(KNIFE_HAND, dir)] };
  const tip = [KNIFE_HAND[0] + dir[0] * 4, KNIFE_HAND[1] + dir[1] * 4];
  const drop = [[tip[0] + 1, tip[1] + 1], [tip[0] + 1, tip[1]], [tip[0] + 2, tip[1] - 1]][hit];
  if (drop) frame.fleck = ["blood", layer().set(...drop, "X")];
  return frame;
}

// Crafting ("at the bench" in prototypes/camp-crafting.html, on the
// prototype/animated-crafting branch), one looping animation per
// profession, drawn and framed exactly as gathering is. Alchemy kneels at
// a flask bubbling on a burner that flashes, puffs and changes colour.
// Blacksmithing stands at an anvil and swings a hammer with its near arm
// only, the hot bar cooling a step each swing. Enchanting stands, a rod in
// its near hand, at a gem floating over a rune until it glows. Engineering
// ratchets a wrench on a gadget until it bangs, the figure jumps and it
// smokes. Leatherworking scrapes a hide on a frame, tailoring kneels at a
// spinning wheel, cooking stirs a pot over its own fire, and first aid
// winds a bandage up off the ground, a green + when it's done, a kit
// behind. A hop hides the held and fleck slots, so fleck is only ever
// what the tool throws off. Their sprites are named by what they are and
// numbered by look, so one drawn in several places is one sprite.
const STAND = [...SIT.slice(0, 10), ...HOP.slice(10)];
const STAND_RAISED = [STAND[0], STAND[1], "..K111223KK.", "..K2hHhh3KSK", "..KSKSSKsK3K", "..KpSSSspK3K", "...K2332K3K.", "..K12YG233K.", ".K1124423K..", ".KSHBYBBBK..", ...STAND.slice(10)];
const STAND_STRIKE = [...STAND.slice(0, 5), "..KpSSSspKK.", "...K233233SK", "..K12YG23KK.", ".K1124423K..", ".KSHBYBBBK..", ...STAND.slice(10)];
const STAND_JUMP = [...STAND, "............"];
// The held torch (#416): one arm hangs and one is raised, the left half of
// the standing figure and the right half of the hop, the fist over a light
// wooden handle with the torch's cup on top. The live flame is TORCH_FLAMES
// in turn, unoutlined like the fire, with embers and a wisp of smoke over it.
const HOLD = STAND.map((row, y) => row.slice(0, FIGURE_COLUMNS / 2) + HOP[y].slice(FIGURE_COLUMNS / 2));
const TORCH_HANDLE = ["AGH", ".H.", ".A.", ".a.", ".B."];
const TORCH_FLAMES = [
  ["..O..", "..OR.", ".OGO.", ".GYGO", "OGWGO", ".OYO."],
  ["...R.", "..OO.", "..GO.", ".OYG.", "OGWGR", ".GYO."],
  ["..R..", ".OG..", ".GYOR", "OGWGO", ".OYO."],
  [".O...", ".OR..", ".GO..", ".GYO.", "RGWGO", ".OYG."],
  ["...O.", "..GO.", "ROYG.", "OGWGO", ".GYO."],
  [".O...", ".GYOR", "OGWGO", ".OYO."],
];
const WISP = { near: "#777081", far: "#494554" };

const CLOUD = [
  [[0, 0], [1, 0]],
  [[0, 0], [1, 0], [0, 1], [1, 1]],
  [[-1, 0], [0, 0], [1, 0], [2, 0], [0, 1], [1, 1]],
  [[-1, 0], [1, 0], [2, 0], [0, 1], [1, 1], [0, 2]],
  [[-1, 1], [2, 0], [1, 2], [0, 1]],
  [[-1, 2], [2, 1]],
];
const HAMMER_AXIS = [[0, 0, "a"], [0, 1, "A"], [0, 2, "A"], [0, 3, "A"], [-1, 4, "Z"], [0, 4, "Z"], [1, 4, "t"], [-1, 5, "N"], [0, 5, "Z"], [1, 5, "Z"]];
const HAMMER_DIAG = [[0, 0, "a"], [1, 1, "A"], [2, 2, "A"], [3, 3, "A"], [3, 5, "N"], [4, 4, "Z"], [5, 3, "Z"], [4, 5, "Z"], [5, 4, "Z"], [4, 6, "Z"], [5, 5, "Z"], [6, 4, "t"]];
const WRENCH = [[0, 0, "t"], [0, 1, "T"], [0, 2, "T"], [0, 3, "Z"], [-1, 4, "Z"], [1, 4, "Z"]];
const FLASK = ["..N..", "..Z..", ".NxZ.", "NxxxZ", "NxxxT", ".ZZZ."];
const BURNER = ["T.f.T", "TTTTT"];
const BREWS = ["L", "E", "F", "V"];
const BREW_FOR = 24;
const ANVIL_SMALL = ["NZZZZZT", "tTTTTtt", "..ZTt..", ".ZTTTt."];
const SMITH_RAISED = { body: "raise", hand: [10, 12] };
const SMITH_STRIKE = { body: "strike", hand: [10, 9], dir: [1, 0] };
const SMITH_SWING = [
  { ...SMITH_RAISED, dir: [0, 1] }, { ...SMITH_RAISED, dir: [0, 1] }, { ...SMITH_RAISED, dir: [1, 1] },
  { ...SMITH_STRIKE, hit: 0 }, { ...SMITH_STRIKE, hit: 1 }, { ...SMITH_RAISED, dir: [1, 1] },
];
const HEAT = ["YWY", "OYO", "ROR", "rRr"];
const RUNE = [".VVIVV.", "I.....I", ".VVIVV."];
const GEM = [".I.", "IWI", ".I."];
const ENCHANT_FOR = 18;
const GADGET = ["NZZZT", "ZggTt", "TggtZ", "tTttT"];
const TINKER_FOR = 24;
const HIDE_FRAME = ["AAaAaAa", "A.....a", "a.....a", "A.....b", "a.....b", "a.....b", "a.....b", "a.....b", "aaaaabb", "a.....b", "b.....b"];
const HIDE = [".UeA.", "UAAAa", "AAAAa", "aAAAa", "AAaaA", "eAAaa", ".Aaa."];
const SCRAPE_FOR = 10;
const WHEEL = ["..DDD..", ".D...B.", "D.....B", "B.....Q", "B.....Q", ".B...Q.", "..QQQ.."];
const SPOKES = [[0, 1], [1, 1], [1, 0], [1, -1]];
const POT = ["ZceccOcZ", "ZZTTTTTt", "TZTTTTtt", ".TTTTtt.", "..tttt.."];
const STIR = [0, 1, 2, 1];
const KIT = [".T.t.", "NNENZ", "NEEEZ", "ZZEZZ"];
const BANDAGE_FOR = 24;

function merge(...layers) {
  const l = layer();
  for (const part of layers) for (const [k, ch] of part.px) l.px.set(k, ch);
  return l;
}
function named(prefix, pal = WORK_PAL) {
  const looks = new Map();
  return (l) => {
    const look = JSON.stringify(asSprite(l, pal).grid);
    if (!looks.has(look)) looks.set(look, prefix + (looks.size + 1));
    return [looks.get(look), l];
  };
}
function tool(axis, diag, hand, dir) {
  const l = layer(), [hu, hr] = hand, [dx, dy] = dir;
  if (dx !== 0 && dy !== 0) for (const [x, y, c] of diag) l.set(hu + x * dx, hr + y * dy, c);
  else for (const [j, k, c] of axis) l.set(hu + dx * k - dy * j, hr + dy * k + dx * j, c);
  return l.outline();
}
function star(u, r, c1, c2) { return layer().set(u, r, c1).set(u + 1, r, c2).set(u - 1, r, c2).set(u, r + 1, c2).set(u, r - 1, c2); }
function puff(u, r, k, c, fade) {
  const l = layer();
  for (const [du, dr] of CLOUD[k]) l.set(u + du, r + k + dr, k < 3 ? c : fade);
  return l;
}

const ALCHEMY = { node: named("brewNode"), held: named("brewVial"), find: named("brewPuff") };
function alchemy(t) {
  const p = t % BREW_FOR, brew = Math.floor(t / BREW_FOR), now = BREWS[(brew + (p >= 14 ? 1 : 0)) % BREWS.length];
  const frame = {
    body: "crouch",
    node: ALCHEMY.node(layer().art(BURNER, 11, 3, { f: t % 2 ? "Y" : "O" }).art(FLASK, 11, 5, { x: p === 14 || p === 15 ? "W" : now }).outline()),
    held: ALCHEMY.held(layer().art(["N", "x", "x"], 10, 5, { x: BREWS[(brew + 1) % BREWS.length] }).outline()),
  };
  if (p < 14) {
    const bubbles = layer().set(12 + (t % 3), 6 + (t % 2), "W");
    for (const k of [0, 2]) {
      const r = 12 + ((p + k) % 4);
      if (r < 15) bubbles.set(13 + (k ? 0 : (p >> 1) % 2), r, r === 14 ? "Z" : "N");
    }
    frame.find = ALCHEMY.find(bubbles);
  }
  if (p === 14 || p === 15) frame.find = ALCHEMY.find(star(13, 13, "W", "Y"));
  if (p >= 16 && p < 16 + CLOUD.length) frame.find = ALCHEMY.find(puff(12, 12, p - 16, now, "Z"));
  return frame;
}

const SMITHING = { held: named("smithHammer"), fleck: named("smithSparks"), find: named("smithBar") };
function blacksmithing(t) {
  const f = SMITH_SWING[t % SMITH_SWING.length], heat = HEAT[Math.floor(t / SMITH_SWING.length) % HEAT.length];
  const frame = {
    body: f.body,
    node: ["anvilSmall", layer().art(ANVIL_SMALL, 9, 3).outline()],
    held: SMITHING.held(tool(HAMMER_AXIS, HAMMER_DIAG, f.hand, f.dir)),
    find: SMITHING.find(merge(...[...heat].map((c, i) => layer().set(13 + i, 7, c)))),
  };
  if (f.hit === 0) frame.fleck = SMITHING.fleck(layer().set(16, 9, "W").set(17, 10, "Y").set(12, 9, "O").set(13, 9, "W"));
  if (f.hit === 1) frame.fleck = SMITHING.fleck(layer().set(17, 11, "O").set(12, 11, "Y").set(17, 8, "R"));
  return frame;
}

const ENCHANTING = { back: named("rune"), node: named("enchantGem"), held: named("enchantRod"), find: named("enchantSparkles") };
function enchanting(t) {
  const p = t % ENCHANT_FOR, glow = p >= 12, flash = p === 12 || p === 13;
  const gem = flash ? { I: "W", W: "W" } : glow ? { I: "V", W: "I" } : { I: "f", W: "F" };
  const frame = {
    body: "stand",
    back: ENCHANTING.back(layer().art(RUNE, 11, 1, { V: (t >> 1) % 2 ? "V" : "I" })),
    node: ENCHANTING.node(layer().art(GEM, 13, 9 + ((t >> 1) % 2), gem).outline()),
    held: ENCHANTING.held(layer().set(10, 7, "c").set(11, 8, "O").set(12, 9, p % 2 ? "W" : "I").outline()),
  };
  const sparkles = layer();
  if (!glow) {
    if (p % 2 === 0) sparkles.set(13, 8, "I");
    for (const [u, k] of [[12, 0], [15, 3], [17, 5]]) sparkles.set(u, 3 + ((p + k) % 6), (p + k) % 2 ? "I" : "W");
  }
  if (flash) sparkles.set(12, 12, "W").set(16, 12, "W").set(12, 8, "W").set(16, 8, "W");
  if (sparkles.px.size) frame.find = ENCHANTING.find(sparkles);
  return frame;
}

const TINKERING = { node: named("gadget"), find: named("gadgetBang") };
function engineering(t) {
  const p = t % TINKER_FOR, bang = p === 14 || p === 15, shake = bang ? 1 : 0;
  const turned = (t >> 1) % 2;
  const gadget = layer().art(GADGET, 12 + shake, 3, { g: turned ? "G" : "O" })
    .set(13 + shake, 5, turned ? "O" : "G").set(14 + shake, 4, turned ? "O" : "G")
    .set(15 + shake, 7, "t").set(15 + shake, 8, "t").set(15 + shake, 9, p % 6 < 3 ? "R" : "L").outline();
  const frame = { body: p === 14 ? "jump" : bang ? "stand" : "crouch", node: TINKERING.node(gadget) };
  if (!bang) frame.held = ["wrench", tool(WRENCH, [], [8, 5 + ((p >> 1) % 2)], [1, 0])];
  if (bang) frame.find = TINKERING.find(star(14, 11, "W", "Y"));
  if (p >= 16 && p < 16 + CLOUD.length) frame.find = TINKERING.find(puff(13, 9, p - 16, "T", "t"));
  return frame;
}

const SCRAPING = { node: named("hide") };
function leatherworking(t) {
  const p = t % SCRAPE_FOR, down = p < 5 ? p : null;
  const hide = layer().art(HIDE_FRAME, 11, 3).art(HIDE, 12, 6);
  if (down !== null) for (let k = 0; k <= down; k++) hide.set(14, 12 - k, "e");
  const frame = { body: "crouch", node: SCRAPING.node(hide.outline()) };
  if (down !== null) {
    const r = 12 - down;
    frame.held = ["scraper", layer().set(10, r, "a").set(11, r, "a").set(12, r, "a").set(13, r, "Z").set(14, r, "N").set(15, r, "Z").outline()];
    if (down > 1) frame.fleck = ["shaving", layer().set(16 + (t % 2), r - 1, "e")];
  }
  return frame;
}

function tailoring(t) {
  const [cu, cr] = [14, 9], [dx, dy] = SPOKES[t % SPOKES.length];
  const wheel = layer().art(WHEEL, cu - 3, cr - 3, { B: "U" })
    .set(cu, cr, "Q").set(cu + dx, cr + dy, "D").set(cu - dx, cr - dy, "D").set(cu + 2 * dx, cr + 2 * dy, "D").set(cu - 2 * dx, cr - 2 * dy, "D")
    .set(12, 4, "Q").set(12, 5, "Q").set(16, 4, "Q").set(16, 5, "Q");
  for (let u = 11; u <= 17; u++) wheel.set(u, 3, "Q");
  return {
    body: "crouch",
    node: [`wheel${t % SPOKES.length + 1}`, wheel.outline()],
    held: ["wool", layer().set(9, 6, "N").set(10, 6, "N").set(10, 5, "Z").outline().set(11, 7, "N").set(12, 8, "N")],
  };
}

const COOKING = { back: named("ladle"), node: named("pot"), find: named("potSteam") };
function cooking(t) {
  const s = STIR[(t >> 1) % STIR.length];
  const flames = t % 2 ? "ROYOR" : "OYROY";
  const pot = layer();
  [...flames].forEach((c, i) => pot.set(12 + i, 3, c));
  pot.art(POT, 10, 4).set(12 + ((t >> 1) % 4), 8, "e");
  const steam = layer().set(13 + s, 8, "A");
  for (const [u, k] of [[13, 0], [15, 3]]) {
    const q = (t + k) % 6;
    const x = u + ((q >> 1) % 2);
    steam.set(x, 8 + q, q < 3 ? "N" : q < 5 ? "Z" : "T");
    if (q > 1 && q < 5) steam.set(u + (((q - 1) >> 1) % 2), 7 + q, "Z");
  }
  return {
    body: "crouch",
    back: COOKING.back(layer().set(11 + s, 10, "a").set(12 + s, 9, "A").set(13 + s, 8, "A").outline()),
    node: COOKING.node(pot.outline()),
    find: COOKING.find(steam),
  };
}

const BANDAGING = { node: named("bandage") };
function firstAid(t) {
  const p = t % BANDAGE_FOR, left = p < 18 ? 6 - Math.floor(p / 3) : 0;
  const frame = {
    body: "crouch",
    back: ["kit", layer().art(KIT, -5, 3).outline()],
    held: [`roll${t % 2 + 1}`, layer().art(t % 2 ? ["NZ", "ZN"] : ["ZN", "NZ"], 10, 5).outline()],
  };
  if (left) {
    const strip = layer().set(11, 4, "N");
    for (let i = 0; i < left; i++) strip.set(12 + i, 3, i % 3 === 2 ? "Z" : "N");
    frame.node = BANDAGING.node(strip.outline());
  }
  if (p >= 18) {
    const r = 17 + ((p - 18) >> 1);
    frame.find = ["heal", layer().set(5, r, "L").set(4, r, "L").set(6, r, "L").set(5, r + 1, "L").set(5, r - 1, "L").outline()];
  }
  return frame;
}

// Trading (vendor A and auction 2 of prototypes/camp-trade.html, on the
// prototype/camp-trade branch), drawn and framed as the professions are,
// but on the seat. At a vendor, junk hops from the lap into a coin bag at
// the feet, the bag gulps and a coin spins up out of it and twinkles. At
// the auction house, a paddle goes up twice for the lot on a crate, which
// flashes and arcs into the lap. Everything stays under where ALT sits over
// the head, or over the raised paddle. SIT_RAISED raises the arm on the lit
// side, which a seated figure turns to the fire.
const SIT_RAISED = [
  SIT[0], SIT[1], ".KK111223K..", "KSK2hHhh3K..", "K1KSKSSKsK..", "K1KpSSSspK..", ".K1K2332K...", ".K112YG23K..",
  "..K1244233K.", "..KHBYBBBsK.", ...SIT.slice(10),
];
const BAG = ["..A.A..", "...a...", "..AAA..", ".AAAAA.", "AAAGAAa", "AAGGGAa", "AAAGAAa", ".AAAAa."];
const BAG_GULP = [".A...A.", "..aaa..", ".AAAAA.", "AAAGAAa", "AAGGGAa", "AAAGAAa", "AAAAAAa"];
const JUNK = [["..W", ".Z.", "A.."], [".N.", "EXE", "XXX"], ["MM.", "MM.", "MMM"]];
const COIN_SPIN = [["GY", "OG"], ["Y", "O"]];
const SELL_FOR = 12;
const SELLING = { node: named("coinBag"), junk: named("junk"), coin: named("coin"), twinkle: named("coinTwinkle") };
function vendor(t) {
  const p = t % SELL_FOR, gulp = p === 5 || p === 6;
  const frame = { body: "seated", node: SELLING.node(layer().art(gulp ? BAG_GULP : BAG, 8, 3).outline()) };
  if (p < 5) frame.find = SELLING.junk(layer().art(JUNK[Math.floor(t / SELL_FOR) % JUNK.length], ...arc(p, [8, 8], [10, 10], 5, 5)).outline());
  else if (p >= 6 && p < 10) frame.find = SELLING.coin(layer().art(COIN_SPIN[p % 2], 11, 9 + (p - 6) * 2).outline());
  else if (p >= 10) frame.find = SELLING.twinkle(twinkle(11, 16, p));
  return frame;
}
const LOTS = [
  ["..W..", "..F..", "..F..", "..F..", ".GGG.", "..a.."],
  ["..I..", ".IWI.", "IVIVI", ".VIV.", "..V.."],
  [".GGG.", "GRRRG", "GRYRG", "GRRRG", ".GRG.", "..G.."],
];
const LOT_CRATE = ["AAAAA", "aAaAa", "AAAAA"];
const PADDLE = ["NNN", "NEN", "NNN", ".a.", ".a."];
const BID_FOR = 24;
const BIDDING = { lot: named("lot"), twinkle: named("lotTwinkle") };
function auction(t) {
  const p = t % BID_FOR, lot = LOTS[Math.floor(t / BID_FOR) % LOTS.length];
  const bid = (p >= 3 && p < 6) || (p >= 8 && p < 12);
  const frame = {
    body: bid ? "sitRaise" : "seated",
    back: ["lotCrate", layer().art(LOT_CRATE, 11, 3).outline()],
    held: ["paddle", layer().art(PADDLE, ...(bid ? [9, 14] : [7, 5])).outline()],
  };
  if (p < 14) frame.node = BIDDING.lot(layer().art(lot, 11, p === 0 ? 8 : 7).outline());
  if (p === 3 || p === 8) frame.fleck = ["bidSparks", layer().set(7, 18, "Y").set(6, 16, "W").set(13, 18, "Y").set(14, 16, "W")];
  if (p === 12 || p === 13) frame.find = ["lotFlash", star(13, 14, "W", "Y")];
  else if (p >= 14 && p < 20) frame.find = BIDDING.lot(layer().art(lot, ...arc(p - 14, [11, 7], [4, 6], 7, 6)).outline());
  else if (p >= 20 && p < 23) frame.find = BIDDING.twinkle(twinkle(6, 9, p));
  return frame;
}

const WORK_SLOTS = ["back", "node", "held", "fleck", "find"];
const WORK_POSES = {
  mining: [mining, SWING.length * FIND_EVERY], herbalism: [herbalism, PER_FLOWER * 3 + 6], skinning: [skinning, CUT.length],
  alchemy: [alchemy, BREW_FOR * BREWS.length], blacksmithing: [blacksmithing, SMITH_SWING.length * HEAT.length],
  enchanting: [enchanting, ENCHANT_FOR], engineering: [engineering, TINKER_FOR], leatherworking: [leatherworking, SCRAPE_FOR],
  tailoring: [tailoring, SPOKES.length], cooking: [cooking, STIR.length * 2 * 3], firstAid: [firstAid, BANDAGE_FOR],
  vendor: [vendor, SELL_FOR * JUNK.length], auction: [auction, BID_FOR * LOTS.length],
};
// Every tick of each animation as a frame: its body, how the body moves
// (dx, lift and alpha, set only when a draw says so) and each slot's
// sprite at the column and row of its bottom-left pixel, with how far the
// animation reaches past the figure, toward the fire and away. nameOf
// turns what a draw put in a slot into [name, layer].
const FRAME_MOVES = { dx: 0, lift: 0, alpha: 1 };
function frameTables(animations, slots, pal, nameOf) {
  const sprites = new Map(), reach = {};
  const frames = Object.fromEntries(Object.entries(animations).map(([key, [draw, ticks]]) => {
    let min = 0, max = FIGURE_COLUMNS - 1;
    const list = [];
    for (let t = 0; t < ticks; t++) {
      const drawn = draw(t), frame = { body: drawn.body };
      for (const move in FRAME_MOVES) if (drawn[move] != null && drawn[move] !== FRAME_MOVES[move]) frame[move] = drawn[move];
      max = Math.max(max, FIGURE_COLUMNS - 1 + (frame.dx || 0));
      min = Math.min(min, frame.dx || 0);
      for (const slot of slots) {
        if (!drawn[slot]) continue;
        const [name, l] = nameOf(key, slot, drawn[slot]);
        if (!l.px.size) continue;
        const { grid, u, row } = asSprite(l, pal);
        const known = sprites.get(name);
        if (known && JSON.stringify(known) !== JSON.stringify(grid)) throw new Error(`${name} has two looks`);
        sprites.set(name, grid);
        frame[slot] = [name, u, row];
        min = Math.min(min, u);
        max = Math.max(max, u + grid[0].length - 1);
      }
      list.push(frame);
    }
    reach[key] = { fore: max - (FIGURE_COLUMNS - 1), aft: -min };
    return [key, list];
  }));
  return { frames, reach, sprites };
}
function luaFrames(tables, slots) {
  return Object.entries(tables.frames).map(([key, frames]) => `    ${key} = {
      reach = { fore = ${tables.reach[key].fore}, aft = ${tables.reach[key].aft} },
${frames.map((frame) => `      { body = "${frame.body}"${Object.keys(FRAME_MOVES).filter((move) => frame[move] != null).map((move) => `, ${move} = ${frame[move]}`).join("")}${slots.filter((slot) => frame[slot]).map((slot) => {
    const [name, u, row] = frame[slot];
    return `, ${slot} = { "${name}", ${u}, ${row} }`;
  }).join("")} },`).join("\n")}
    },`).join("\n");
}
const WORK = frameTables(WORK_POSES, WORK_SLOTS, WORK_PAL, (pose, slot, named) => named);
// The Pocket Camp's widths and rows: Core's pocketColumns,
// pocketMaxColumns, pocketStep and pocketRows (Core/Camp.lua).
const POCKET_W = 112, POCKET_MAX_W = 304, POCKET_STEP = 32, POCKET_H = 34;

// Fighting, one animation per class (#343), chosen in a prototype
// (prototypes/camp-combat.html on the t3/prototype-class-combat-animations
// branch) over one per kind of fighter. Drawn as the prototype drew it, at
// its range of 8 (the foe is FIGHT_TARGET, a column the fire's way), in a
// figure's columns and rows as the professions are, and written to
// CampSheet.fighting by class in the same frames, with three more things a
// frame can say: dx, how many columns toward the fire the body stands
// (the rogue's ambush, the warrior's lunge, -1 for the hunter's recoil);
// lift, how many rows up it is (the warrior's jump); and
// alpha, the figure's, its head piece's, its pet's and ALT's (0 for the
// 3 ticks the rogue has vanished, 0.5 on the 2 before and the 1 after). And two more slots: fill,
// over the figure at partial alpha (the ice block's fill, which the
// prototype drew behind it to imitate that), and crown, where a head
// mark goes, so it rises over a head piece as they do.
const FIGHT_PAL = {
  ...PAL, c: "#d8f0ff", i: "#b6e38a", g: "#2c7a3a", V: "#d0aaff", I: "#d6b4ff", q: "#4a2470", E: "#d42a2a",
  e: "#f2a868", j: "#b4c0f7", J: "#8e9be6", k: "#7480d6", n: "#5a62b8",
};
const FIGHT_RANGE = 8;
const FIGHT_TARGET = FIGURE_COLUMNS - 1 + FIGHT_RANGE;
const FIGHT_TOP = POCKET_H - 1;
const FIGHT_SLOTS = ["back", "node", "held", "fleck", "find", "fill", "crown"];
const WEAPONS = {
  sword: [
    [[0, 0, "a"], [-1, 1, "G"], [0, 1, "G"], [1, 1, "G"], [0, 2, "Z"], [0, 3, "Z"], [0, 4, "N"], [0, 5, "N"], [0, 6, "W"]],
    [[0, 0, "a"], [1, 1, "G"], [2, 0, "G"], [0, 2, "G"], [2, 2, "Z"], [3, 3, "Z"], [4, 4, "N"], [5, 5, "W"]],
  ],
  hammer: [
    [[0, 0, "a"], [0, 1, "A"], [0, 2, "A"], [0, 3, "A"], [-1, 4, "G"], [0, 4, "Z"], [1, 4, "Z"], [2, 4, "t"], [-1, 5, "N"], [0, 5, "Z"], [1, 5, "Z"], [2, 5, "G"]],
    [[0, 0, "a"], [1, 1, "A"], [2, 2, "A"], [3, 3, "A"], [3, 5, "N"], [4, 4, "Z"], [5, 3, "G"], [4, 5, "Z"], [5, 4, "Z"], [4, 6, "G"], [5, 5, "Z"], [6, 4, "t"]],
  ],
  dagger: [
    [[0, 0, "a"], [-1, 1, "G"], [0, 1, "G"], [1, 1, "G"], [0, 2, "Z"], [0, 3, "N"]],
    [[0, 0, "a"], [1, 1, "G"], [2, 0, "G"], [0, 2, "G"], [2, 2, "Z"], [3, 3, "N"]],
  ],
};
const weapon = (name, hand, dir) => tool(WEAPONS[name][0], WEAPONS[name][1], hand, dir);
function fight(body, extra) { return { body, ...extra }; }
// The standing figure's near hand, where its arms hang (STAND's row 9).
const STAND_HAND = [9, 6];
// After a hit a fighter recovers standing, the blade's point down, then
// level: each a direction the held weapon points from the hanging hand.
const RECOVER_DOWN = [1, -1], RECOVER_LEVEL = [1, 0];
const recovery = (name, dir, extra) => fight("stand", { held: weapon(name, STAND_HAND, dir), ...extra });
function smoke(u, r, k, c, fade = "t") {
  const l = layer();
  for (const [du, dr] of CLOUD[Math.min(k, CLOUD.length - 1)]) l.set(u + du, r + k + dr, k < 3 ? c : fade);
  return l;
}
function burst(u, r, k, c1, c2, c3) {
  const l = layer();
  if (k === 0) l.set(u, r, c1).set(u + 1, r, c2).set(u - 1, r, c2).set(u, r + 1, c2).set(u, r - 1, c2);
  if (k === 1) {
    l.set(u, r, c1);
    for (const [a, b] of [[2, 0], [-2, 0], [0, 2], [0, -2]]) l.set(u + a, r + b, c2);
    for (const [a, b] of [[1, 1], [-1, 1], [1, -1], [-1, -1]]) l.set(u + a, r + b, c1);
  }
  if (k === 2) for (const [a, b] of [[3, 0], [-3, 0], [0, 3], [0, -3], [2, 2], [-2, 2], [2, -2], [-2, -2]]) {
    l.set(u + a, r + b, c3);
    if (!a || !b) l.set(u + a - Math.sign(a), r + b - Math.sign(b), c2);
  }
  return l;
}
const SLASH = () => layer().art(["NN....", "..WW..", "...W..", "....W.", "....YY", ".....Y", ".....G"], 12, 11);
const SHADOW = ["W", "V", "q"];
const NATURE = ["W", "L", "g"];
function orb(p, u, r, [c1, c2, c3]) {
  const l = layer();
  if (p < 2) l.set(u, r, c1);
  else if (p < 4) l.set(u, r, c1).set(u + 1, r, c2).set(u - 1, r, c2).set(u, r + 1, c2).set(u, r - 1, c2);
  else {
    for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) l.set(u + i, r + j, c2);
    l.set(u, r, c1).set(u - 1, r + 1, c1).set(u + 1, r - 1, c3);
    if (p % 2) l.set(u + 2, r + 1, c3).set(u - 2, r - 1, c3);
    else l.set(u - 2, r + 1, c3).set(u + 2, r - 1, c3);
  }
  return l;
}

const SHIELD = ["NZZZT", "ZrGrT", "ZGYGT", "TrOrT", ".TrT.", "..t.."];
const shield = (r0) => layer().art(SHIELD, -1, r0).outline();
const WARRIOR_FOR = 16;
// The slam lunges a column toward the fire on its 4 strike ticks, then the
// warrior recovers over 4: the sword's tip on the ground, then level,
// standing, before the guard.
const LUNGE = 1;
const STRIKE_END = 8;
const RECOVER = [RECOVER_DOWN, RECOVER_DOWN, RECOVER_LEVEL, RECOVER_LEVEL];
function warrior(t) {
  const p = t % WARRIOR_FOR, shout = Math.floor(t / WARRIOR_FOR) % 3 === 2;
  let f;
  if (p < 3) f = fight("raise", { held: weapon("sword", [10, 12], [p < 2 ? -1 : 0, 1]) });
  else if (p === 3) f = fight("raise", { lift: 1, held: weapon("sword", [10, 12], [1, 1]) });
  else if (p === 4) f = fight("strike", { dx: LUNGE, held: weapon("sword", [10 + LUNGE, 9], [1, 0]), fleck: SLASH().shift(LUNGE) });
  else if (p < STRIKE_END) {
    const k = p - 5;
    f = fight("strike", { dx: LUNGE, held: weapon("sword", [10 + LUNGE, 9], [1, -1]), find: merge(smoke(15, 3, k, "T"), smoke(18, 3, k, "T")) });
    if (k === 0) f.find = merge(f.find, burst(17, 5, 0, "W", "Y"));
  } else if (shout && p < STRIKE_END + 5) {
    const arcs = layer();
    for (let k = 0; k <= (p - STRIKE_END) % 3; k++) {
      const u = 13 + 2 * k, c = k ? "Y" : "W";
      arcs.set(u + 1, 12, c);
      for (let d = 1; d <= k + 1; d++) arcs.set(u, 12 + d, c).set(u, 12 - d, c);
    }
    return fight("hop", { node: shield(12), held: weapon("sword", [9, 15], [1, 1]), find: arcs });
  } else if (!shout && p < STRIKE_END + RECOVER.length) f = recovery("sword", RECOVER[p - STRIKE_END]);
  else f = fight("strike", { held: weapon("sword", [10, 9], [1, 1]) });
  f.node = shield(5).shift(f.dx || 0);
  return f;
}

// Two pairs of stabs a cycle, each followed by a 2-tick recovery: standing,
// the dagger's point down, then level.
const GUARD = { dir: [1, 1] };
const STAB = [
  GUARD, GUARD, { dir: [1, 0], dx: 1, hit: 0 }, { dir: [1, 0] }, { dir: [1, 0], dx: 1, hit: 1 }, { dir: [1, 0] },
  { recover: RECOVER_DOWN }, { recover: RECOVER_DOWN }, { recover: RECOVER_LEVEL }, GUARD, GUARD, GUARD,
  { dir: [1, 0], dx: 1, hit: 0 }, { dir: [1, 0] }, { dir: [1, 0], dx: 1, hit: 1 }, { dir: [1, 0] },
  { recover: RECOVER_DOWN }, { recover: RECOVER_LEVEL },
];
const ROGUE_FOR = STAB.length;
const offhand = (dx = 0) => weapon("dagger", [2 + dx, 6], [-1, 0]);
const CRIT = ["W", "Y", "G", ".", "Y"];
function stabs(t) {
  const s = STAB[t % ROGUE_FOR], dx = s.dx || 0;
  if (s.recover) return recovery("dagger", s.recover, { node: offhand() });
  const f = fight("strike", { dx, held: weapon("dagger", [10 + dx, 9], s.dir), node: offhand() });
  if (s.hit === 0) f.find = burst(16, 9, 0, "W", "Y");
  if (s.hit === 1) f.find = burst(16, 8, 0, "W", "Y");
  return f;
}
function rogue(t) {
  const p = t % ROGUE_FOR;
  if (Math.floor(t / ROGUE_FOR) % 2 === 0) return stabs(t);
  if (p < 2) return fight("strike", { held: weapon("dagger", [10, 9], [1, 1]), node: offhand() });
  if (p < 5) return fight("stand", { alpha: p > 2 ? 0.5 : 1, find: merge(smoke(4, 4, p - 2, "Z", "T"), smoke(8, 6, p - 2, "Z", "T")) });
  if (p < 8) return fight("stand", { alpha: 0, find: smoke(6, 7, p - 2, "Z", "T") });
  if (p < 11) {
    const f = fight("strike", { dx: 4, alpha: p === 8 ? 0.5 : 1, held: weapon("dagger", [14, 9], [1, 0]), node: weapon("dagger", [6, 6], [-1, 0]) });
    if (p >= 9) f.find = merge(burst(20, 9, p - 9, "W", "Y", "O"), layer().art(CRIT, 21, 13));
    return f;
  }
  const dx = Math.max(0, 4 - Math.min(4, Math.floor((p - 11) / 2) + 1));
  return fight("strike", { dx, held: weapon("dagger", [10 + dx, 9], [1, 1]), node: offhand(dx) });
}

const HAMMER_SWING = [
  { body: "raise", hand: [10, 12], dir: [0, 1] }, { body: "raise", hand: [10, 12], dir: [0, 1] },
  { body: "raise", hand: [10, 12], dir: [1, 1] }, { body: "strike", hand: [10, 9], dir: [1, 0], slash: true },
  { body: "strike", hand: [10, 9], dir: [1, -1], hit: 0 }, { body: "strike", hand: [10, 9], dir: [1, -1], hit: 1 },
  { body: "raise", hand: [10, 12], dir: [1, 1] },
  ...Array(5).fill({ body: "strike", hand: [10, 9], dir: [1, 1] }),
];
const CROWN = ["Y.G.Y", "GYGYG", "GEYFG", "OGGGO"];
const CROWNED_FOR = HAMMER_SWING.length * 2;
const CROWN_EVERY = HAMMER_SWING.length * 3;
const PULSE = [0, 1, 2, 3, 4, 3, 2, 1];
const PULSE_FOR = PULSE.length * 2;
const VEIN_RAMP = ["r", "R", "O", "G", "Y", "W"];
const STONE_SEEDS = [];
for (let r = -0.5, row = 0; r <= 5; r += 1.8, row++) {
  for (let u = -4 + (row % 2) * 1.7; u <= 15; u += 3.4) STONE_SEEDS.push([u + ((row * 7 + u * 3) % 3) * 0.3, r]);
}
const VEINS = (() => {
  const cells = [], cu = 5.5, cr = 2.2, ru = 9.5, rr = 3;
  for (let u = -5; u <= 16; u++) for (let r = 0; r <= 5; r++) {
    const e = ((u + 0.5 - cu) / ru) ** 2 + ((r + 0.5 - cr) / rr) ** 2;
    if (e > 1) continue;
    const d = STONE_SEEDS.map(([su, sr]) => Math.hypot(u + 0.5 - su, (r + 0.5 - sr) * 1.9)).sort((a, b) => a - b);
    if (d[1] - d[0] < 0.95) cells.push([u, r, e]);
  }
  return cells;
})();
// The consecration's glints repeat with its pulse, so it is PULSE_FOR
// sprites and not one a tick.
function consecration(t) {
  const l = layer(), q = t % PULSE_FOR, beat = PULSE[Math.floor(q / 2)];
  for (const [u, r, e] of VEINS) {
    const level = beat + 1 - Math.round(e * 3) + ((u * 7 + r * 3 + q) % 11 === 0 ? 1 : 0);
    if (level >= 0) l.set(u, r, VEIN_RAMP[Math.min(VEIN_RAMP.length - 1, level)]);
  }
  return l;
}
function paladin(t) {
  const s = HAMMER_SWING[t % HAMMER_SWING.length];
  const f = fight(s.body, { held: weapon("hammer", s.hand, s.dir), back: consecration(t) });
  if (s.slash) f.fleck = SLASH();
  if (s.hit === 0) f.find = burst(18, 8, 0, "W", "G");
  if (s.hit === 1) f.find = layer().set(20, 10, "G").set(19, 5, "O").set(21, 7, "G");
  const k = t % CROWN_EVERY;
  if (k < CROWNED_FOR) {
    const bob = (t >> 2) % 2, crown = layer().art(CROWN, 4, 17 + bob).outline();
    if (k < 3) {
      for (const [du, dr] of [[-1, 1], [0, 1], [1, 1], [-1, 0], [1, 0]]) crown.set(6 + du * (4 + k), 19 + bob + dr * (3 + k), k % 2 ? "Y" : "W");
      for (const du of [-1, 1]) crown.set(6 + du * 5, 19 + bob, "I");
    }
    f.crown = crown;
  }
  return f;
}

// A shot: rest, nock for 2 ticks, draw for 3, loose (the body recoiling a
// column), the arrow in flight for 2, the hit for 2, the string twanging
// for 2, then rest.
const BOW_FOR = 15;
const SHOT = { nock: 1, draw: 3, loose: 6, fly: 7, hit: 9, twang: 11, rest: 13 };
const RECOIL = -1;
const RELEASE = 15;
const FLIGHT = [FIGHT_TARGET - 2, FIGHT_TARGET];
function bow(string) {
  const l = layer().set(13, 8, "a").set(13, 9, "a").set(13, 10, "a").set(13, 11, "A").set(12, 12, "A").set(11, 13, "A")
    .set(13, 7, "A").set(12, 6, "A").set(11, 5, "A").outline();
  if (string === "drawn") l.line(11, 13, 8, 9, "N").line(8, 9, 11, 5, "N");
  else if (string === "twang") l.line(11, 12, 10, 9, "N").line(10, 9, 11, 6, "N");
  else l.line(11, 12, 11, 6, "N");
  return l.set(11, 9, "S").set(12, 9, "S");
}
function arrow(head, row, slope) {
  const l = layer();
  for (let k = 0; k < 5; k++) l.set(head - k, row - Math.round((k * slope) / 3), k === 0 ? "Z" : k === 4 ? "E" : "A");
  return l.outline();
}
function volley(head, multi) {
  const d = Math.round((head - RELEASE) / 4);
  return multi ? merge(arrow(head, 9, 0), arrow(head - 1, 9 + d + 1, -1), arrow(head - 1, 9 - d - 1, 1)) : arrow(head, 9, 0);
}
function hunter(t) {
  const p = t % BOW_FOR, multi = Math.floor(t / BOW_FOR) % 3 === 2;
  if (p === SHOT.loose) return fight("strike", { dx: RECOIL, held: bow("twang").shift(RECOIL), find: volley(RELEASE, multi) });
  const string = p >= SHOT.draw && p < SHOT.loose ? "drawn" : p >= SHOT.twang && p < SHOT.rest && p % 2 ? "twang" : "rest";
  const f = fight("strike", { held: bow(string) });
  if (p >= SHOT.nock && p < SHOT.draw) f.fleck = arrow(12, 9, 0);
  if (p >= SHOT.draw && p < SHOT.loose) f.fleck = arrow(14, 9, 0);
  if (p >= SHOT.fly && p < SHOT.hit) f.find = volley(FLIGHT[p - SHOT.fly], multi);
  if (p >= SHOT.hit && p < SHOT.twang) {
    const k = p - SHOT.hit;
    f.find = burst(FIGHT_TARGET, 9, k, "W", "Y", "O");
    if (multi) f.find = merge(f.find, burst(FIGHT_TARGET - 1, 13, k, "W", "Y"), burst(FIGHT_TARGET - 1, 5, k, "W", "Y"));
  }
  return f;
}

const MAGE_FOR = 20;
// The fireball's blast by tick: it grows over 3, holds its widest for a
// second tick, then smoke rises and thins over 3.
const BLAST = [0, 1, 2, 2, 3, 4, 5];
function inPoly(u, r, pts) {
  let inside = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [ui, ri] = pts[i], [uj, rj] = pts[j];
    if ((ri > r) !== (rj > r) && u < ((uj - ui) * (r - ri)) / (rj - ri) + ui) inside = !inside;
  }
  return inside;
}
const CRYSTAL = [[-1.5, 1.5], [12.5, 1.5], [13.5, 11], [11.5, 18], [6.5, 22.5], [0.5, 19], [-1.5, 12]];
const SHARDS = [[[-4.5, 1.5], [-0.5, 1.5], [-1, 7], [-3.5, 10]], [[11.5, 1.5], [15.5, 1.5], [15.5, 6], [14.5, 10.5]]];
const FACETS = [[3, 3, 1, 18], [6, 3, 7, 22], [10, 3, 12, 17]];
const FACES = ["j", "J", "k", "n"];
function faceOf(u, r) {
  let face = 0;
  for (const [u0, r0, u1, r1] of FACETS) if (u > u0 + ((u1 - u0) * (r - r0)) / (r1 - r0)) face++;
  return face;
}
function crystal(fill, rim, pts, top, keep, faces) {
  const cells = [];
  for (let u = -6; u <= 17; u++) for (let r = 2; r <= top; r++) if (inPoly(u + 0.5, r + 0.5, pts) && keep(u, r)) cells.push([u, r]);
  const has = new Set(cells.map(([u, r]) => u + "," + r));
  for (const [u, r] of cells) {
    const face = faces ? faceOf(u, r) : (u + r) % 2 + 1;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => !has.has(u + a + "," + (r + b)))) rim.set(u, r, face < 2 ? "c" : "F");
    else {
      fill.set(u, r, FACES[face]);
      if ((u * 2 + r) % 9 === 0) rim.set(u, r, face < 2 ? "c" : "j");
    }
  }
  for (const [u, r] of cells) for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
    const ice = [CRYSTAL, ...SHARDS].some((q) => inPoly(u + a + 0.5, r + b + 0.5, q));
    if (!has.has(u + a + "," + (r + b)) && !ice && r + b >= 2) rim.set(u + a, r + b, "K");
  }
  return has;
}
function iceBlock(p) {
  const fill = layer(), rim = layer();
  if (p >= 18) {
    const k = p - 17;
    for (const [du, dr] of [[-1, 1], [1, 1], [-1, 0], [1, 0], [-1, -1], [1, -1], [0, 1], [0.5, 1.4]]) {
      const u = Math.round(5 + du * (8 + 2 * k)), r = Math.round(10 + dr * (6 + 2 * k));
      rim.set(u, r, k % 2 ? "F" : "c").set(u + 1, r, "J");
    }
    return fight("stand", { find: rim });
  }
  const top = p === 0 ? 9 : 23, broken = p >= 16;
  const keep = (u, r) => !broken || (u * 3 + r * 5) % (p === 16 ? 9 : 4) !== 0;
  for (const pts of SHARDS) crystal(fill, rim, pts, top, keep, false);
  const inside = crystal(fill, rim, CRYSTAL, top, keep, true);
  if (p > 0) for (const [u0, r0, u1, r1] of FACETS) {
    const n = Math.max(Math.abs(u1 - u0), Math.abs(r1 - r0));
    for (let k = 0; k <= n; k++) {
      const u = Math.round(u0 + ((u1 - u0) * k) / n), r = Math.round(r0 + ((r1 - r0) * k) / n);
      if (inside.has(u + "," + r) && (k % 3 || r > 15)) rim.set(u, r, "c");
    }
  }
  const g = ((p - 1) % 8) * 2;
  if (!broken && p > 0) for (let k = 0; k < 3; k++) if (inside.has(g + k + "," + (20 - g - k))) rim.set(g + k, 20 - g - k, "W");
  if (broken) rim.line(3, 15, 6, 10, "W").line(6, 10, 4, 6, "W").line(6, 10, 10, 8, "W");
  return fight("stand", { fill, find: rim });
}
function mage(t) {
  const p = t % MAGE_FOR;
  if (Math.floor(t / MAGE_FOR) % 3 === 2) return iceBlock(p);
  const f = fight(p < 7 ? "hop" : p < 15 ? "strike" : "stand");
  if (p < 7) {
    const s = Math.min(3, Math.floor(p / 2) + 1), l = layer(), [cu, cr] = [6, 18];
    for (let i = 0; i < s; i++) for (let j = 0; j < s; j++) l.set(cu + i - (s >> 1), cr + j - (s >> 1), (i + j + p) % 3 ? "O" : "Y");
    l.set(cu, cr, "W").outline();
    f.find = p % 2 ? l.set(cu - 1, cr + s, "R") : l.set(cu + 1, cr + s, "R");
  }
  const steps = Math.max(1, Math.ceil((FIGHT_TARGET - 13) / 3)), fly = p - 7;
  if (fly >= 0 && fly < steps) {
    const head = 13 + 3 * fly, l = layer();
    for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) l.set(head + i - 1, 9 + j - 1, (i + j) % 2 ? "O" : "Y");
    f.find = l.set(head, 9, "W").outline().set(head - 2, 9, "O").set(head - 3, 10, "R").set(head - 4, 9, "R").set(head - 5, 10 + (head % 2), "t");
  }
  if (fly >= steps && fly < steps + BLAST.length) {
    const k = BLAST[fly - steps];
    f.find = k < 3
      ? merge(burst(FIGHT_TARGET, 9, k, "W", "O", "R"), burst(FIGHT_TARGET, 9, Math.max(0, k - 1), "Y", "O", "R"))
      : merge(smoke(FIGHT_TARGET - 1, 9, k, "T"), smoke(FIGHT_TARGET + 1, 10, k + 1, "T"));
  }
  return f;
}

const WARLOCK_FOR = 20;
const DOT_FOR = 6;
// The bolt and the orb it grows from are outlined whole on every tick, so
// the bolt keeps its weight as it travels (#437).
function boltHead(head, r, [c1, c2]) {
  const w = head % 2 ? 1 : 0;
  return layer().set(head, r, c1).set(head + 1, r, c1).set(head, r + 1, c1).set(head + 1, r + 1, c1)
    .set(head - 1, r + w, c2).set(head - 2, r + 1 - w, c2).set(head - 3, r + w, c2).outline();
}
function warlock(t) {
  const p = t % WARLOCK_FOR, f = fight(p < 12 ? "strike" : "stand");
  if (p < 6) {
    const a = p % 4;
    f.fleck = orb(p, 12, 9, SHADOW).set(12 + [2, 0, -2, 0][a], 9 + [0, 2, 0, -2][a], "V").outline();
  }
  const steps = Math.max(1, Math.ceil((FIGHT_TARGET - 13) / 2)), fly = p - 6;
  if (fly >= 0 && fly < steps) f.find = boltHead(13 + 2 * fly, 9, SHADOW);
  if (fly >= steps && fly < steps + 3) f.find = burst(FIGHT_TARGET, 9, fly - steps, "I", "V", "q");
  const dot = (p + WARLOCK_FOR - (6 + steps + 2)) % WARLOCK_FOR;
  if ((dot < 12 && p >= 6 + steps + 1) || p < 4) {
    const motes = layer();
    for (const [du, k] of [[-1, 0], [1, 3], [0, 6]]) motes.set(FIGHT_TARGET + du, 7 + ((t + k) % DOT_FOR), (t + k) % 3 ? "V" : "q");
    f.node = motes;
  }
  return f;
}

const PRIEST_FOR = 20;
// After the smite, motes of light rise off the target for 6 ticks; the
// shield bubble swells and breaks up over its last 2.
const MOTES_FOR = 6;
const BUBBLE_POP = 14;
function priest(t) {
  const p = t % PRIEST_FOR;
  if (Math.floor(t / PRIEST_FOR) % 3 === 2) {
    const f = fight(p < 4 ? "raise" : "stand");
    if (p >= 2 && p < BUBBLE_POP + 2) {
      const bubble = layer(), pop = p - BUBBLE_POP + 1;
      for (let a = 0; a < 40; a++) {
        const th = (a / 40) * Math.PI * 2, reach = pop > 0 ? 1 + pop : 0;
        const u = Math.round(5.5 + 8 * Math.cos(th)), r = Math.round(9.5 + (9 + reach) * Math.sin(th));
        if (r < 3) continue;
        if (pop > 0) { if ((a + p) % (3 + pop) === 0) bubble.set(u, r, pop > 1 ? "c" : "F"); }
        else if ((a + p * 2) % 20 < 3) bubble.set(u, r, "W");
        else if (a % 5 !== 0) bubble.set(u, r, r > 14 ? "c" : "F");
      }
      f.back = bubble;
    }
    return f;
  }
  const f = fight(p < 8 ? "raise" : "stand");
  if (p < 6) f.fleck = layer().set(10, 14, p % 2 ? "W" : "Y").set(9 + (p % 3), 15 + (p % 2), "Y").set(11, 13 + (p % 2), "G");
  if (p === 6 || p === 7) {
    const beam = layer();
    for (let r = 3; r <= FIGHT_TOP; r++) {
      beam.set(FIGHT_TARGET, r, "W").set(FIGHT_TARGET + 1, r, p === 6 ? "W" : "Y");
      if (r % 3 === p % 3) beam.set(FIGHT_TARGET - 1, r, "Y");
      else beam.set(FIGHT_TARGET + 2, r, "G");
    }
    f.find = beam;
  }
  if (p >= 7 && p < 10) f.node = burst(FIGHT_TARGET, 4, p - 7, "W", "Y", "G").line(FIGHT_TARGET - 3, 3, FIGHT_TARGET + 3, 3, "G");
  if (p >= 10 && p < 10 + MOTES_FOR) {
    const k = p - 10, motes = layer();
    for (const [du, at] of [[-2, 0], [1, 1], [-1, 3], [2, 2]]) if (k >= at) motes.set(FIGHT_TARGET + du, 4 + 2 * (k - at), k - at > 2 ? "G" : "Y");
    f.node = motes;
  }
  return f;
}

const SHAMAN_FOR = 18;
const TOTEM = ["N.....N", ".Z...Z.", ".NaAaZ.", "..eBe..", "..BaB..", "eAAaAaA", ".AaBaa.", "..BaB..", "..aAa..", ".aBBbB."];
function zigzag(from, to, seed) {
  const l = layer(), pts = [[from, 9]];
  for (let u = from + 2; u < to; u += 2) pts.push([u, 9 + (((u + seed) >> 1) % 3) - 1 + ((u + seed) % 4 === 0 ? 1 : 0)]);
  pts.push([to, 9]);
  for (let k = 1; k < pts.length; k++) {
    const [a, b] = pts[k - 1], [c, d] = pts[k];
    l.line(a, b + 1, c, d + 1, "c").line(a, b - 1, c, d - 1, "F");
  }
  for (let k = 1; k < pts.length; k++) {
    const [a, b] = pts[k - 1], [c, d] = pts[k];
    l.line(a, b, c, d, "W");
  }
  return l;
}
function shaman(t) {
  const p = t % SHAMAN_FOR, f = fight(p >= 10 ? "stand" : "strike");
  f.back = layer().art(TOTEM, -8, 3, { e: t % 3 ? "Y" : "O" }).outline()
    .set(-5, 13, t % 2 ? "Y" : "O").set(-5, 14 + (t % 2), t % 3 ? "O" : "R");
  if (p < 4) {
    const k = p % 2;
    f.fleck = layer().set(12, 9 + k, "W").set(13 - k, 11, "F").set(12 + k, 7, "F").set(14, 9 - k, "c");
  }
  if (p === 4 || p === 5) f.find = zigzag(12, FIGHT_TARGET, p);
  if (p === 6) f.find = layer().line(12, 9, FIGHT_TARGET, 9, "F");
  if (p >= 5 && p < 8) f.node = burst(FIGHT_TARGET, 9, p - 5, "W", "c", "F");
  return f;
}

const DRUID_FOR = 20;
// The wrath's leaves scatter for 4 ticks, then drift down and settle on the
// ground for 3 more, darkening; the druid lowers the hand for the last 2.
const LEAF_FALL = 7;
function druid(t) {
  const p = t % DRUID_FOR;
  if (Math.floor(t / DRUID_FOR) % 2 === 1) {
    const f = fight(p < 8 ? "raise" : "stand");
    if (p < 5) f.fleck = layer().set(10, 14, p % 2 ? "c" : "F").set(11, 15, "c");
    if (p === 5 || p === 6) {
      const beam = layer();
      for (let r = 4; r <= FIGHT_TOP; r++) beam.set(FIGHT_TARGET, r, (r + p) % 3 ? "c" : "F");
      f.find = beam;
    }
    if (p >= 6) {
      const motes = layer();
      for (const [du, k] of [[-1, 0], [1, 2], [0, 4]]) motes.set(FIGHT_TARGET + du, 6 + ((p + k) % 5), (p + k) % 2 ? "F" : "c");
      f.node = motes;
    }
    return f;
  }
  const steps = Math.max(1, Math.ceil((FIGHT_TARGET - 13) / 2)), fly = p - 6;
  const f = fight(fly >= steps + LEAF_FALL - 2 ? "stand" : "strike");
  if (p < 6) f.fleck = orb(p, 12, 9, NATURE);
  if (fly >= 0 && fly < steps) {
    const head = 13 + 2 * fly;
    f.find = layer().set(head, 9, "i").set(head + 1, 9, "L").set(head, 10, "L").set(head + 1, 10, "i").outline()
      .set(head - 2, 9 + (fly % 2), "g").set(head - 4, 10 - (fly % 2), "i");
  }
  if (fly >= steps && fly < steps + LEAF_FALL) {
    const k = fly - steps, leaves = layer();
    for (const [du, dr] of [[-2, 2], [2, 1], [-1, -1], [1, 3], [3, -2]]) {
      const row = Math.max(3, 9 + dr - k), c = k < 4 ? ((du + k) % 2 ? "i" : "L") : "g";
      leaves.set(FIGHT_TARGET + du + (k > 1 ? Math.sign(du) : 0), row, c);
    }
    f.find = leaves;
  }
  return f;
}

const FIGHTS = {
  WARRIOR: [warrior, WARRIOR_FOR * 3], ROGUE: [rogue, ROGUE_FOR * 2], PALADIN: [paladin, CROWN_EVERY * 4],
  HUNTER: [hunter, BOW_FOR * 3], MAGE: [mage, MAGE_FOR * 3], WARLOCK: [warlock, WARLOCK_FOR * 3],
  PRIEST: [priest, PRIEST_FOR * 3], SHAMAN: [shaman, SHAMAN_FOR], DRUID: [druid, DRUID_FOR * 2],
};
const FIGHT_NAMES = {};
const FIGHT = frameTables(FIGHTS, FIGHT_SLOTS, FIGHT_PAL, (cls, slot, l) => {
  const prefix = "fight" + cls[0] + cls.slice(1).toLowerCase() + slot[0].toUpperCase() + slot.slice(1);
  FIGHT_NAMES[prefix] ||= named(prefix, FIGHT_PAL);
  return FIGHT_NAMES[prefix](l);
});

// An anvil at a crafter's feet.
const ANVIL = outlined(["ZZZZZZZZZ", "TZZZZZZZt", ".TTTTTtt.", "...TTt...", "..TTTTt..", ".TTTTTTt."]);
// The Pocket Camp's crate by the fire, there while Spare notices wait
// unseen: a wooden crate, its lid lifted on something gold. Outlined.
const CRATE = outlined([".GYG..", "AAAAAA", "aAaaAa", "aAaaAa", "AAAAAA"]);
// The Pocket Camp's trophy cup, floating over the fire while a Trophy
// reached this session is under an hour old: a gold cup with handles on a
// stepped foot. Outlined. Two sparkle frames twinkle round it.
const TROPHY_CUP = outlined(["G.GWYYYYG.G", "YGGYWGGOGGO", ".G.GYGGO.O.", "....GYO....", ".....O.....", "....YGO....", "...GGGOO..."]);
const CUP_SPARKLE = [["..W..", ".WGW.", "..W.."], ["W...W", "..G..", "W...W"]];
// An inn's sign over a resting figure's head: a post on the side away from
// the fire (mirrored on its right), and a tankard on a board hung by chains.
const INN_SIGN = [
  "aAAAAAAAAAAA", "Aa...Z...Z..", "Aa...Z...Z..", "Aa.TTTTTTTTT", "Aa.TbNNNNbbt", "Aa.TbGGGGZbt", "Aa.TbGOGGbZt", "Aa.TbGOGGbZt",
  "Aa.TbGOGGZbt", "Aa.TbGGGGbbt", "Aa.Ttttttttt", ...Array(15).fill("Aa.........."),
];
// A quest handed in: the gold question mark, over the head.
const QUEST = outlined([".GGG.", "GYYGG", "G..GG", "...GG", "..GG.", "..GG.", ".....", "..GG.", "..GG."]);
// "ALT" over the head of a Member on an Alt, in the same letters as AFK
// but pale blue, so it reads as a label and not an alert. Outlined.
const ALT = outlined([".F..F...FFF", "F.F.F....F.", "FFF.F....F.", "F.F.F....F.", "F.F.FFF..F."]);
// "AFK" over an away figure's head, in 3 by 5 letters, outlined.
const AFK = outlined([".W..WWW.W.W", "W.W.W...W.W", "WWW.WW..WW.", "W.W.W...W.W", "W.W.W...W.W"]);
// A Member coming online walks in (two frames, facing right, mirrored
// when walking left) and waves (two frames, one arm raised) with a "hi!"
// speech bubble over their head.
const WALK = [
  [...SIT.slice(0, 8), ".KS124423K..", "..KHBYBBBsK.", HOP[10], ".KBbK..KBbK.", ".KKK....KKK."],
  [...SIT.slice(0, 8), HOP[8], "..KSBGBBsK..", HOP[10], "...KBbBbK...", "...KKKKKK..."],
];
const WAVE_BODY = [...SIT.slice(4, 8), ".KS124423K..", ...HOP.slice(9)];
const WAVE = [
  ["....KKKK..K.", "...K1112KsK.", "..K1112233K.", SIT[3], ...WAVE_BODY],
  ["....KKKK...K", "...K1112K.Ks", "..K111223K3K", "..K2hHhh33K.", ...WAVE_BODY],
];
// "hi!" in 3 by 5 letters on a white bubble with a dark rim, its tail
// pointing down to the head.
const HI = ["K...K.K", "K.....K", "KKK.K.K", "K.K.K..", "K.K.K.K"];
function bubble(text) {
  const inner = text[0].length + 2;
  const edge = "." + "K".repeat(inner) + ".";
  const blank = "K" + "W".repeat(inner) + "K";
  const lines = text.map((row) => "KW" + row.replaceAll(".", "W") + "WK");
  const tail = ["...KWK", "....K."].map((row) => row.padEnd(inner + 2, "."));
  return [edge, blank, ...lines, blank, edge, ...tail];
}
const HI_BUBBLE = bubble(HI);
// A griffin under a flying figure, facing the fire (mirrored on its right).
// The rider sits on its columns 3 to 14, their bottom row on its sixth. The
// wing is drawn over the rider's legs, its right end on the griffin's
// column 14 and its top two rows above the back; the raised one is its
// other frame, a row taller.
const GRIFFIN = outlined([
  "...............NNNNN..", "................NKNOO.", "................NNNOR.", "...............NNNNN..", "................NNNN..",
  "......AAAAAAaaaANNNZ..", ".aaa.AAAaaaaAAAAaNZA..", "a...aAAaAAAAAAAaAAAa..", "a....AAAaaaaaaAAaaa...", ".a..aAAa.....aAAAa....",
  "..aa.AAa......OO......", ".....AaaA.....ORO.....",
]);
const GRIFFIN_WING = outlined(["WWWWNNNNNNNNNNNNN", "...ZNNNZNNNZNNNZN", "......TZZNNNZNNNZ", ".........TZZNNZZN", "............TZZZZ"]);
const GRIFFIN_WING_UP = outlined([
  "NNNN.............", "ZNNNNNNNN........", "...ZNNNZNNNZNNNZN", "......TZZNNNZNNNZ", ".........TZZNNZZN", "............TZZZZ",
]);
// The full wingbeat's other two frames (#352, B in prototypes/griffin-flaps.html
// on the t3/griffin-wing-flap-animation branch): high keeps the glide's root
// at the shoulder and swings the outer wing up behind the rider; down pushes
// the tip under the belly, 3 rows lower than the others (CampScene's
// POSE.flying places it).
const GRIFFIN_WING_HIGH = outlined([
  "N................", "ZN...............", ".ZNN.............", ".ZNNNN...........", "..ZNNNNN.........", "..ZNNNNNNN.......",
  "...TNNZNNNZNNNNNN", ".....TZZNZNNNZZNN", ".......TZZNNZNNNZ", ".........TZZNNZZN", "............TZZZZ",
]);
const GRIFFIN_WING_DOWN = outlined([
  ".......NNNNNNNNNN", "....NNNNZNNNZNNNZ", ".NNNZZNNNNZNNNZZ.", "NNZZNNZNNNZZZ....", "NZZTNNZZZ........",
  ".ZNNZ............", "..Z..............",
]);
// The Horde's wind rider, drawn in the griffin's place when the viewer is
// Horde (chosen as C2 in prototypes/windrider-mounts.html on the
// prototype/windrider-mounts branch): a tawny lion with a dark mane, swept
// horns and a fang, its plated scorpion tail arched up behind the rider and
// the stinger hooking down at their back. The rider sits on its columns 5 to
// 16, their bottom row on its eleventh, so it keeps to the griffin's room (8
// columns towards the fire, 6 away) with the tail in the 6, and its top stays
// below the rider's head. Its wing is a bat's: tawny arm and finger bones,
// a wrist claw, and a grey-rose membrane. It sits a row lower than the
// griffin's so the rider's lap shows, and the raised frame, 3 rows taller,
// lifts its tips up behind the rider.
const WIND_RIDER_PAL = {
  ...PAL, A: "#d39a48", a: "#9a6428", N: "#f0d398", B: "#7a4a26", b: "#4a2c16", E: "#ffd14a", H: "#ece8d8",
  W: "#fff3c4", t: "#6e3626", u: "#a8644c", p: "#d8a08a", M: "#c4aab0", m: "#866a72",
};
const WIND_RIDER = outlined([
  "..uttu..................", ".ut..tu.................", "ut...pp.................", "tu...pp.................",
  "ut....W...........H..H..", "tu...............bHBBH..", "ut..............bBBBBAA.", ".tu............bBBAaAEAN",
  ".ut............bBBaBAANN", "..tu..........bBBaBbBNWK", "...ut.AAANAAAAbBBaBbBNN.", "....tAAAAAAAAAAbBBBBb...",
  "....aAAaAAAAaaaAAa......", "...aaAAANNNNNNAAAAA.....", ".aaAAa.aNNNNNa.AAA......", "aWa...........aAW.......",
  "W...............W.......",
]);
const WIND_RIDER_WING = outlined(["aNNNAAAAANAAANH", ".pMMMpMMMAMmAm.", "...mmMMmAMmAMm.", ".....m.mA.mA.m."]);
const WIND_RIDER_WING_UP = outlined([
  "M..............", "MA.............", "mMA............", ".mMAA..........", "..mMpANAAANAANH", "....mmMAMmAMm..",
  "......m.mA.m...",
]);
// The wind rider's high and down frames, as the griffin's: down sits 2 rows
// lower than the others.
const WIND_RIDER_WING_HIGH = outlined([
  "a..............", "MA.............", "mMA............", ".mMAA..........", "..mMMAA........", "...mMAMAA......",
  "....mMpMANAAANH", ".....mmMMAMmAm.", ".......mMAMMAM.", "........mA.mAm.",
]);
const WIND_RIDER_WING_DOWN = outlined([
  "........mMpANAH", ".....mMmAMANA..", "...mMmAMANA....", ".mMMAAA........", "mMAA...........", "AA.............",
]);
// The goal flare curls out beside the floating trophy. Its foot follows
// the six fire frames so it lands on the same coals when the goal ends.
const FLARE_TOP = [
  [".....R.....", "....RO.....", "....OR.....", "....OR...R.", "....ROR....", "..R..OO....",
    "..O..OGO.R.", "..OR.ROO.RO", "..OOROGO.O.", ".ROGROGGOO.", ".ROGGYYGOR.", "..OGYYYGGO.",
    ".ROGYYYGOR.", "R.OGGYWGGO.", "ROOGYYWYGO.", ".OGYYWWYGOR"],
  ["....O......", "....R......", ".........R.", "..R..R..RO.", ".RO..OR.RO.", ".RO..OO.O..",
    "..OR.RGRO..", "..OO.ROGO..", "R.OGOOGGO..", ".ROGGGYYOR.", ".ROGYWYGGO.", "..OGYYYGOR.",
    ".ROGYYYGOR.", ".OGYYWYGO.R", ".OGYWWYYGOR", "ROGYWWYYGO."],
  [".........R.", "..R.....O..", "..O........", "..OR...R...", "...O..RO...", "...OR.ROO..",
    ".R.OOROGO..", ".O.ROGGOOR.", ".OROGYGO.R.", ".ROGYYGO.OR", ".ROGYWYGRO.", ".OGYYWYYGO.",
    ".OGYYWYGGO.", "ROOGYYYGGO.", ".ROGGYWYGOR", ".OGYYWWYGOR"],
  ["..R........", "...O.......", ".......R...", "...R...O...", "..RO..RO...", ".R.OO.RO.R.",
    ".OROGOOR.O.", ".OOGYGO.RO.", "..OGYGO.OO.", "..OGYYGGO..", ".ROGYWYGO..", ".OGYYWYYGOR",
    ".ROGYYWYGOR", "..OGYYYGOR.", ".ROGYYYGGO.", "ROGYYWWYGO."],
  [".......O...", "....R......", ".R..O......", "....OR.....", ".O..RO...R.", ".OR..OO.RO.",
    "..O.ROGO.O.", "..O.OGGOOR.", ".ROOGYYGOR.", ".ROGGYGGOR.", "..OGYYYGGO.", ".ROGYYWYGO.",
    ".ROGYWYYGOR", "ROGYYWYGGO.", "ROGYYWYGOR.", ".OGYWWYYGO."],
  ["....R......", ".....O.....", ".....O...R.", "....RO.....", "..R.OO..RO.", "....OGO.O..",
    "..ROOGOROR.", ".ROOGYGOOR.", ".ROGGYGGOR.", "..OGYYYGGO.", "..OGYWYYGOR", ".ROGYYWYGO.",
    ".OGYYWYYGOR", ".OGYYWYGGO.", "ROGYWWYGOR.", "ROGYWWYYGOR"],
];
const FLARE = FIRE.map((rows, i) => [...FLARE_TOP[i], ...rows.slice(8)]);
const FLARE_PAL = { R: "#5b2a9e", O: "#8a45d6", G: "#b77bf2", Y: "#dcc0ff", W: "#f6ecff" };
const EMBER = ["G"];
const EMBER_COOL = ["R"];
// Between the two, for an ember drifting down from the fire into the panel.
const EMBER_WARM = ["O"];
// A Cheer's burst over the hopping figure: pixels white, then pale gold,
// then the ember's gold and warm orange (docs/design/camp.md, Reactions).
const GLINT = ["W"];
const GLINT_PALE = ["Y"];
// A petal drifting up from a Grave's flower as it blooms.
const PETAL = ["P"];

// The tent: a pavilion after the game's own, cone roof laced down the
// middle over a scalloped valance and walls that flare a little, the front
// flaps tied back round the centre pole, a gold knob on top. Its canvas is
// lit on the right, the fire's side; CampScene mirrors it on the fire's
// right. A 1-pixel outline goes round it last.
const CANVAS = ["#c2b394", "#958974", "#695f52", "#4a433b"]; // lit to deepest
function tent() {
  const [lit, mid, shade, deep] = CANVAS;
  const darker = { [lit]: mid, [mid]: shade, [shade]: deep, [deep]: deep };
  // Across the canvas, -1 (the far side) to 1 (the fire's side).
  const tone = (u) => (u < -0.6 ? deep : u < -0.12 ? shade : u < 0.08 ? mid : u < 0.78 ? lit : mid);
  const width = 33, cx = 16;
  const grid = Array.from({ length: 23 }, () => Array(width).fill(null));
  const set = (i, y, c) => { grid[y][cx + i] = c; };
  set(0, 0, PAL.G); set(0, 1, PAL.a);
  // The roof: two darker gores, laced down the middle.
  for (let j = 0; j < 9; j++) {
    const hw = Math.round(1 + j * 1.6);
    for (let i = -hw; i <= hw; i++) {
      const u = i / hw;
      let c = tone(u * 0.9 + 0.05);
      if (Math.abs(Math.abs(u) - 0.55) < 0.09 && hw > 3) c = darker[c];
      if (i === 0) c = j % 2 ? PAL.A : PAL.a;
      set(i, 2 + j, c);
    }
  }
  // The valance: laced, with a scalloped hem.
  for (let i = -15; i <= 15; i++) {
    set(i, 11, i % 2 === 0 ? PAL.A : tone(i / 15));
    if ((i + 15) % 3 !== 2) set(i, 12, darker[tone(i / 15)]);
  }
  // The walls: two seams, the doorway between the folds of the tied-back
  // flaps, the pole in it, and the ties.
  const door = [2, 3, 4, 4, 5, 5, 5, 6, 6, 6];
  for (let j = 0; j < 10; j++) {
    const y = 13 + j, hw = j < 3 ? 13 : j < 7 ? 14 : 15, d = door[j];
    for (let i = -hw; i <= hw; i++) {
      let c = tone(i / hw);
      if (Math.abs(i) === 10) c = darker[c];
      if (Math.abs(i) < d) c = j >= 8 ? "#1f1820" : "#120e14";
      else if (Math.abs(i) === d) c = i > 0 ? lit : mid;
      else if (Math.abs(i) === d + 1) c = darker[tone(i / hw)];
      if (i === 0 && j >= 1) c = PAL.B;
      set(i, y, c);
    }
    if (j === 4) { set(-6, y, PAL.A); set(-7, y, PAL.a); set(6, y, PAL.A); set(7, y, PAL.A); }
  }
  // The outline, on the four sides only, so the roof's slopes stay thin.
  const out = Array.from({ length: grid.length + 2 }, (_, y) =>
    Array.from({ length: width + 2 }, (_, x) => (grid[y - 1] && grid[y - 1][x - 1]) || null));
  const filled = (x, y) => out[y] && out[y][x] && out[y][x] !== PAL.K;
  for (let y = 0; y < out.length; y++) for (let x = 0; x < width + 2; x++) {
    if (!out[y][x] && (filled(x - 1, y) || filled(x + 1, y) || filled(x, y - 1) || filled(x, y + 1))) out[y][x] = PAL.K;
  }
  return out;
}

// Winter (docs/design/camp.md, Seasons), from the prototype
// (prototypes/camp-winter.html on PR #260's branch): snow on the tent's
// roof and each bedroll, a small pine with baubles, coloured lights on the
// tent's roof, falling flakes, and the ground away from the fire's glow
// under snow, in its own copy of each backdrop.
const SNOW = { cap: PAL.N, shade: PAL.Z, far: "#8c8a9e", ground: "#262838", dusk: "#3e4058" };
const TREE_PAL = { g: "#2c5a33", h: "#468a46", i: "#6db35e", j: "#9bd47a" };
// Lit on the right, the fire's side when left of it; CampScene mirrors it on the fire's right.
const PINE = [
  "....Y....",
  "...YWY...",
  "....h....",
  "...ghi...",
  "..gRhhi..",
  "...ghj...",
  "..gFhhi..",
  ".gghhhGi.",
  "..ghhhj..",
  ".gPhhhhi.",
  "gghhhRhhj",
  "....B....",
];
const LIGHTS = ["#ff5a44", "#ffd14a", "#70e370", "#7fc4ee", "#f2b8d0"];
// A sleeper's snow, one for each breathing frame: on the quilt's top
// edge, a pixel above the outline of each column of the quilt, so it rises
// over the hip and the feet and dips between them. Shaded at the ends. Two
// rows, the bottom one level with the bedroll's top row, from the quilt's
// first column (x).
const QUILT = /[5-8]/;
const BED_SNOW = (() => {
  const columns = [...BED[0][0]].map((_, i) => i).filter((i) => BED[0].some((row) => QUILT.test(row[i])));
  const x = columns[0];
  const frames = BED.map((rows) => {
    const snow = [[], []];
    columns.forEach((i, n) => {
      const top = rows.findIndex((row) => row[i] !== ".");
      const ch = n === 0 || n === columns.length - 1 ? "Z" : "N";
      snow[0][i - x] = top === 0 ? ch : ".";
      snow[1][i - x] = top === 1 ? ch : ".";
    });
    return snow.map((row) => row.join(""));
  });
  return { x, frames };
})();
// The roof's snow, over the tent: the top pixel of each column of the
// roof that isn't outline, and the one under it in every other column, so
// it reads on the pale canvas.
function tentSnow(grid) {
  const out = grid.map((row) => row.map(() => null));
  for (let x = 0; x < grid[0].length; x++) {
    for (let y = 3; y <= 13; y++) {
      const c = grid[y][x];
      if (c && c !== PAL.K) {
        out[y][x] = SNOW.cap;
        if (y < 12) out[y + 1][x] = x % 2 ? SNOW.cap : SNOW.shade;
        break;
      }
    }
  }
  return out;
}
// The tent's lights, on its outline just outside the roof's slopes, three
// a side, as x from the sprite's left and y from its top.
const TENT_CX = 17;
const TENT_LIGHTS = [[8, -1], [5, -1], [2, -1], [2, 1], [5, 1], [8, 1]].map(([j, side]) => {
  const hw = Math.round(1 + j * 1.6);
  return [TENT_CX + side * (hw + 1), 3 + j];
});

// Autumn, the lunar new year and Midsummer (docs/design/camp.md, Seasons),
// from the prototype (prototypes/camp-seasons.html on PR #261's branch).
// Autumn: a carved pumpkin by the fire, outlined and lit on the right like
// the tree, its face glowing (1 bright, 2 dim, swapped on the other
// flicker frame); bats crossing the sky in two wing frames, not outlined;
// the fire's frames tinted a touch more orange.
const PUMPKIN_PAL = { p: "#cc621a", q: "#8a3c14", u: "#ee8a32", s: "#5a7a2a", v: "#3a5420" };
const PUMPKIN_GLOW = ["#ffe9a0", "#f0a21c"];
const PUMPKIN = [
  ".....sv....",
  "...qpspuu..",
  ".qqpppppuu.",
  "qqp1ppp1ppu",
  "qp111p111pu",
  "qppppp2pppu",
  "qp1p1p1p1pu",
  "qpp21212ppu",
  ".qqpppppuu.",
  "..qqpppuu..",
];
const pumpkin = (k) => paint(outlined(PUMPKIN), { ...PAL, ...PUMPKIN_PAL, 1: PUMPKIN_GLOW[k], 2: PUMPKIN_GLOW[1 - k] });
const BAT_PAL = { T: "#77708a", t: "#4f4960", e: "#c9481c" };
const BAT = [
  ["t.....t", "tt.T.tt", ".ttTtt.", "...T..."],
  ["..tTt..", ".tTeTt.", "tt...tt", "t.....t"],
];
const AUTUMN_FIRE_PAL = { R: "#b8381a", O: "#e8701c", G: "#f6922a", Y: "#ffbe62", W: "#ffe0a4" };
// The lunar new year: red and gold paper lanterns on a string (one pixel
// of the string's colour, stretched), and the max-level burst's spark in
// red for the firework, beside the gold one it already has.
const LANTERN = ["..s..", ".ccc.", "reeef", "reyef", "ryyyf", "reeef", ".ccc.", "..x.."];
const LANTERN_PALS = {
  lanternRed: { c: "#ffd14a", x: "#f0a21c", e: "#d0302a", r: "#7a1a1c", f: "#ff6a4a", y: "#ffb060", s: "#6a4a2e" },
  lanternGold: { c: "#c9481c", x: "#c9481c", e: "#f0a21c", r: "#8a5a18", f: "#ffd14a", y: "#fff3c4", s: "#6a4a2e" },
};
const LANTERN_STRING = "#6a4a2e";
// A lantern seat while you're alone in the Crew (#279): a post with an arm
// reaching toward the fire and the gold lantern hung from it. CampScene
// draws it beside a seat log, mirrored on the right of the fire.
const LANTERN_POST = ["BBBBB..", "B...Z..", ...LANTERN.map((row) => "B." + row), "B......", "B......", "B......", "B......"];
const SPARK_RED = { K: PAL.K, W: "#ffb08a", G: "#e0482c", Y: "#ff8a5a" };
// Midsummer: a bonfire, new frames wider and taller than the fire's in its
// palette; the Midsummer pole, a leafy mast with a crossbar, two arms from
// the top to its ends and a wreath hung from each, not outlined (an outline
// fills the triangle in), lit on the right; and fireflies, lit and dim.
const BONFIRE = [
  ["......R......", "......RR.....", ".....RORR....", "..R..ROOR..R.", "..RR.ROOOR.R.", ".RORRROGORRR.", ".ROORROGGOOR.", ".ROOOOGGGOOR.",
    "RROGOGGYGGORR", "ROOGGGYYYGOOR", "ROGGYYYYYGGOR", "ROGYYYWYYYGOR", "ROGYYWWWYYGOR", ".ROGYYWYYGOR.", ".ROGYYYYYGOR.", "..ROGGGGGOR..", "...ROOOOOR..."],
  ["..........R..", "...R......R..", "...RR.R..RR..", "..RORRR..ROR.", "..ROORORRROR.", ".RROOOOORROR.", ".ROOGOOOOGOR.", ".ROGGOGGOGOR.",
    "RROGGGGYGGORR", "ROOGGYYYGGOOR", "ROGGYYYYYYGOR", "ROGYYWYYYYGOR", "ROGYWWWYYYGOR", ".ROGYYWYYGOR.", ".ROGYYYYYGOR.", "..ROGGGGGOR..", "...ROOOOOR..."],
  ["....R........", "....RR....R..", "...RORR...RR.", "...ROORR.ROR.", ".R.ROOOR.ROR.", ".RRROGOORROR.", "RROOOGGOOOOR.", "ROOGGGGGGOOR.",
    "RROGGYGGGGORR", "ROOGYYYYGGOOR", "ROGGYYYYYGGOR", "ROGYYYYWYYGOR", "ROGYYYWWWYGOR", ".ROGYYYWYGOR.", ".ROGYYYYYGOR.", "..ROGGGGGOR..", "...ROOOOOR..."],
];
const POLE_PAL = { g: "#2c5a33", h: "#468a46", i: "#6db35e" };
const MIDSUMMER_POLE = [
  ".......Y.......",
  "......hih......",
  ".....h.h.i.....",
  "....h..h..i....",
  "...h...h...i...",
  "..h....h....i..",
  ".h.....h.....i.",
  "ghhihhiPhihhihi",
  ".hg....h....gi.",
  "h..W...i...P..i",
  "g..h...h...h..i",
  ".hg....h....gi.",
  ".......h.......",
  "......gh.......",
  ".......h.......",
  ".......hi......",
  ".......h.......",
  ".......h.......",
  "......gh.......",
  ".......h.......",
  ".......hi......",
  ".......h.......",
  ".......h.......",
  "......ghi......",
];
const FIREFLY = { on: "#d8f070", dim: "#6a8a30" };

// Shapeshift forms (docs/design/pocket-camp.md), from the prototype
// (prototypes/shapeshift-sprites.html on PR #217's branch): fill-only grids facing right, the
// way a figure left of the fire faces it, outlined like the tools. Each
// form has its own palette, K being the outline's. Ghost Wolf trots (four
// frames); the bear stands breathing (two frames), rears up and swipes,
// with claw marks in front of its paw; the night elf's cat (Alliance) and
// the tauren's lion (Horde) prowl and swish their tails; the travel form,
// a sabre-toothed cheetah, trots; the seal waves a flipper and the moonkin
// blinks.
const FORM_PAL = {
  wolf: { d: "#2f4a6e", F: "#5f86b8", V: "#a9d4f5", W: "#e2f6ff", E: "#e2f6ff" },
  catElf: { d: "#241c36", m: "#5566a8", M: "#4f3f6b", n: "#8a76b0", E: "#ffd14a", W: "#ece8d8" },
  catLion: { M: "#d9a03c", A: "#d9a03c", a: "#9e6a24", N: "#f3d590", B: "#7a4a26", b: "#4a2c16", H: "#ece8d8", E: "#3a2518", W: "#ece8d8" },
  bear: { B: "#8a4f26", b: "#5a3018", A: "#b8743c", a: "#d8a86a", E: "#0b0a12", W: "#ece8d8" },
  claws: { W: "#fff3c4" },
  travel: { A: "#cf9238", a: "#94591f", N: "#ecd3a0", s: "#3f2412", W: "#fffaf0", E: "#0b0a12" },
  seal: { T: "#7d8794", t: "#4f5866", N: "#c9d0d6", E: "#0b0a12" },
  moonkin: { B: "#6b4f38", b: "#3f2c1e", N: "#ece8d8", G: "#ffd14a", a: "#c89a5a", E: "#ffe9a0" },
  leaves: { L: "#70e370", g: "#ffd14a" },
  spirit: { V: "#bfe8ff", F: "#5fb4ef" },
};
for (const palette of Object.values(FORM_PAL)) palette.K = PAL.K;
const WOLF_BODY = [
  "..........d.d.", ".........dFdF.", ".....V.VVFVFF.", "VV..VFVFFFEFFV", ".F..VFFFFdFFWK", "..dFFFFdFFVWW.",
  "..dFVVVddFV...",
];
const WOLF_RUN = [
  [...WOLF_BODY, "..dFF...FFd...", ".ddF....F.d...", ".ddVV...VVdd.."],
  [...WOLF_BODY, "..FFd...dFF...", ".FFd....d.F...", ".VVdd...ddVV.."],
];
const WOLF_PASS = [
  [...WOLF_BODY, "..dFF...FFd...", "..dF.....Vd...", "...VV.....dd.."],
  [...WOLF_BODY, "..FFd...dFF...", "..Vd.....dF...", "...dd.....VV.."],
];
const BEAR_STAND = [
  ["........AAA.b.b.", "....AAAABBBBbBb.", "..AAAAABBAABABB.", ".ABBBBBAABBbBEaa", ".BBBbBBABBBbBAaK", ".BBbbBBBBBBbbaa.",
    ".bBBbBBBBbbBBb..", ".bBBb.bbbbbBBb..", "..BBb.....bBBb..", "..BBb.....bBBb..", "..bbb.....bbbb.."],
  ["............b.b.", "....AAAAAAAAbBb.", "..AAAAABBAABABB.", ".ABBBBBAABBbBEaa", ".BBBbBBABBBbBAaK", ".BBbbBBBBBBbbaa.",
    ".bBBbBBBBbbBBb..", ".bBBb.bbbbbBBb..", "..BBb.....bBBb..", "..BBb.....bBBb..", "..bbb.....bbbb.."],
];
const BEAR_REAR = [
  "......b.b.......", "......bBBBB.....", "......BBBEaa....", "......BBBBaK..WW", ".....ABBBBB..BBW", "....AABBBBBBBBB.",
  "....ABBBBBBAA...", "....BBBBBBBb....", "....ABBaAabb....", "....ABBaAabb....", "...bBBBBAAbb....", "...bBBBBAAbb....",
  "...bBBb.bBBb....", "...bBBb.bBBb....", "..bbbb..bbbbb...",
];
const BEAR_SWIPE = [
  "......b.b.......", "......bBBBB.....", "......BBBEaa....", "......BBBBaK....", ".....ABBBBB.....", "....AABBBBBB....",
  "....ABBBBBBBBB..", "....BBBBBBBbBBBW", "....BBBBaaBb..WW", "....ABBaAabb....", "...bBBBBAAbb....", "...bBBBBAAbb....",
  "...bBBb.bBBb....", "...bBBb.bBBb....", "..bbbb..bbbbb...",
];
// The swipe's claw marks, not outlined: drawn in front of the paw, at
// column 16 and row 4 of the outlined swipe frame (CampScene's CLAWS).
const BEAR_CLAWS = ["....W..W", "...W..W.", "..W..W..", ".W..W...", "W..W...."];
const CAT_ELF = [
  ["d.............", "d.............", ".d....m.m..d.d", ".d...mmmmmMMMM", "..nMMmMmMdnMEM", "..MmMMmMMdMMnK",
    "..MnnnMMMmnWW.", "..dM...dM.....", "..dM...dM.....", "..nn...nnn...."],
  ["..............", "d.............", "dd....m.m..d.d", ".d...mmmmmMMMM", "..nMMmMmMdnMdM", "..MmMMmMMdMMnK",
    "..MnnnMMMmnWW.", "..dM...dM.....", "..dM...dM.....", "..nn...nnn...."],
];
const CAT_LION = [
  ["b..............", "b.............H", ".a....bBbB.HHHH", ".a...bBBBBAAAA.", "..NAABaBBBAAEA.", "..AAaABbBbAANNK",
    "..AaNNNabbANWW.", "..aA...aA......", "..aA...aA......", "..aa...aaa....."],
  ["...............", "b.............H", "ba....bBbB.HHHH", ".a...bBBBBAAAA.", "..NAABaBBBAAaA.", "..AAaABbBbAANNK",
    "..AaNNNabbANWW.", "..aA...aA......", "..aA...aA......", "..aa...aaa....."],
];
const TRAVEL_BODY = [
  "...........a.a.", "..........AAAA.", "..........AAAEA", "N..NsAAsAAsAANK", ".s.AAAsAAsAaNa.", "..aAsAAasAsN.W.",
  "..aANNNNNAN..W.",
];
const TRAVEL_RUN = [
  [...TRAVEL_BODY, "..aAA....AAa...", ".aaA.....A.a...", ".aaAN....ANaa.."],
  [...TRAVEL_BODY, "..AAa....aAA...", ".AAa.....a.A...", ".ANaa....aaAN.."],
];
const TRAVEL_PASS = [
  [...TRAVEL_BODY, "..aAA....AAa...", "..aA......Na...", "...AN......aa.."],
  [...TRAVEL_BODY, "..AAa....aAA...", "..Na......aA...", "...aa......AN.."],
];
const SEAL = [
  ["..........TTT..", ".........TTTET.", ".........TTTNNK", ".........tTNN..", "........TTNNN..", "......NNTTNNN..",
    "...NNNTTtTNNt..", ".tTTTTttttTNt..", "ttNNNNNNNNTtt..", "t.t........tttt"],
  ["..........TTT..", ".........TTTET.", ".........TTTNNK", ".........tTNN..", "........TTNNN..", "......NNTTNNNtt",
    "...NNNTTtTNNttt", ".tTTTTttttTNt..", "ttNNNNNNNNTt...", ".t............."],
];
const MOONKIN = [
  ["..a......a..", "..aa....aa..", "...aBBBBa...", "..BaBBBBaB..", "..BEbGGbEB..", "..BbbAAbbB..", ".aBBaNNaBBa.",
    "BaBNNaaNNBaB", "BaBNNaaNNBaB", ".bBaNNNNaBb.", "..BaBBBBaB..", "..BaB..BaB..", "..bbb..bbb.."],
  ["..a......a..", "..aa....aa..", "...aBBBBa...", "..BaBBBBaB..", "..BbbAAbbB..", "..BbbAAbbB..", ".aBBaNNaBBa.",
    "BaBNNaaNNBaB", "BaBNNaaNNBaB", ".bBaNNNNaBb.", "..BaBBBBaB..", "..BaB..BaB..", "..bbb..bbb.."],
];
// Shifting puffs leaves (a druid) or spirit wisps (Ghost Wolf), two
// frames each, not outlined.
const LEAVES = [
  ["..L.......L..", ".LL..g....LL.", "......L......", "L...........g", "..g.......L..", "......L......", ".L.........L."],
  ["L....L....g.L", "..g.......L..", ".............", "g...........L", ".............", "..L.......g..", "L.....L.....L"],
];
const SPIRIT = [
  ["....V..V.....", "..V.......V..", ".V...F.F...V.", "V..F.....F..V", ".V...F.F...V.", "..V.......V..", "....V..V....."],
  [".V....V....V.", "V...........V", "....F...F....", "V...........V", "....F...F....", "V...........V", ".V....V....V."],
];
// Ghost Wolf's glow: a pale ring one pixel out from the outlined sprite,
// all round it (corners too), so it's 2 wider and 2 taller. CampScene
// draws it faintly behind the see-through wolf.
const GLOW = "#8cd2ff";
function glow(rows) {
  const sprite = outlined(rows);
  return outlined(sprite).map((row, y) => [...row].map((ch, x) => {
    const own = sprite[y - 1] && sprite[y - 1][x - 1];
    return ch === "K" && (!own || own === ".") ? "g" : ".";
  }).join(""));
}
// An outlined form sprite in its palette.
const form = (rows, palette) => paint(outlined(rows), FORM_PAL[palette]);

// A grid of characters as colours; chars the palette lacks are clear.
function paint(rows, palette) {
  return rows.map((row) => [...row].map((ch) => palette[ch] || null));
}

// The skin-and-outline layer: everything but cloth.
const skin = (rows) => paint(rows, PAL);

// The Crew card's prizes (docs/design/crew-card.md), from the prototype
// (prototypes/crew-card/camp.js): a laid table, a small green dragon and
// its golden twin, a striped tent in red and in blue, balloons, the bard's
// lute and notes, a party hat, and the goal flare's frames in fel green.
const PRIZE_TABLE = ["....RR...........N....", "...RrRR..GG..Y..NNN...", "..RRRRRR.GGN.Y.NAAAN..", "AAAAAAAAAAAAAAAAAAAAAA", "aNNaNNaNNaNNaNNaNNaNNa", ".BB................BB.", ".BB................BB.", ".BB................BB."];
const WHELP = ["........N.N...", "........LLLL..", "..ll....LKLLL.", ".llll...LLLLNN", ".lllll..LLL...", "..lllll.LLl...", "...lllLLLLl...", "L...LLLNNLl...", "LL..LLLNNNl...", ".LLLLLLNNLl...", "..LLLLL.LLL..."];
const WHELP_PAL = { ...PAL, l: "#3f9b48" };
const WHELP_GOLD_PAL = { ...PAL, L: PAL.G, l: PAL.O, N: PAL.W };
const FAIR_TENT = ["..........G..........", "..........R..........", ".........RNR.........", "........RRNRR........", ".......RRNNNRR.......", ".....RRRNNNNNRRR.....", "...RRRRNNNRNNNRRRR...", ".RRRRRNNNRRRNNNRRRRR.", "RRRRNNNNRRRRRNNNNRRRR", "R.RRN.NNR.RRN.NNR.RRR", ".RRNNRRNNbbbNNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR.", ".RRNNRRNbKKKbNRRNNRR."];
const BALLOON = [".RRR.", "RPRRR", "RRRRR", ".RRR.", "..r.."];
const LUTE = [".......BB", "......AB.", ".AA..A...", "AAAAA....", "AAKAA....", "AAAAA....", ".AAA....."];
const NOTE = ["..GG", "..G.", "GGG.", "GG.."];
const PARTY_HAT = ["..G..", "..P..", ".PPF.", ".PFP.", "PFPPF", "FPPFP"];
const FEL_PAL = { R: "#1f7a34", O: "#3fb04a", G: "#70e370", Y: "#b8f7a0", W: "#f0ffdc" };
const prizeSprites = () => [
  ["prizeTable", skin(outlined(PRIZE_TABLE))],
  ["whelp", paint(outlined(WHELP), WHELP_PAL)], ["whelpGold", paint(outlined(WHELP), WHELP_GOLD_PAL)],
  ["fairRed", skin(outlined(FAIR_TENT))], ["fairBlue", paint(outlined(FAIR_TENT), { ...PAL, R: PAL.f })],
  ["balloonRed", skin(outlined(BALLOON))],
  ["balloonGold", paint(outlined(BALLOON), { ...PAL, R: PAL.G, r: PAL.O })],
  ["lute", skin(outlined(LUTE))], ["note", skin(NOTE)], ["partyHat", skin(outlined(PARTY_HAT))],
  ...FLARE.map((rows, i) => [`fel${i + 1}`, paint(rows, FEL_PAL)]),
];

// Northern lights: three dithered curtains, a period wide so the texture
// repeats across any band, in frames that loop.
const AURORA = { period: 128, rows: 24, frames: 8, bands: ["#70e370", "#c799ff", "#7fc4ee"] };
function aurora() {
  const { period, rows, frames, bands } = AURORA;
  const img = image(period, 256);
  for (let k = 0; k < frames; k++) for (let x = 0; x < period; x++) bands.forEach((color, i) => {
    const across = (2 * Math.PI * x) / period, turn = (2 * Math.PI * k) / frames;
    const y = 3 + i * 4 + Math.round(2.5 * Math.sin(across + turn + i) + 1.5 * Math.sin(3 * across - turn));
    const tall = 5 + Math.round(2 * Math.sin(5 * across + i * 2 + turn));
    for (let j = 0; j < tall; j++) {
      if ((x + y + j) % 2 || y + j < 0 || y + j >= rows) continue;
      set(img, x, k * rows + y + j, color);
      img.pixels[((k * rows + y + j) * period + x) * 4 + 3] = Math.round(255 * 0.6 * (1 - j / tall));
    }
  });
  return img;
}
const cloth = (rows, tones) => rows.map((row) => [...row].map((ch) => tones[ch] || null));

const hatSprite = (key) => "hat" + key[0].toUpperCase() + key.slice(1);

// Race heads (#399), chosen over 9 rounds in prototypes/race-heads.html on
// the prototype/race-heads branch: the hood down, with each race's hair,
// skin and features. Head grids replace the seated figure's rows 0 to 3
// (the hood's outline, so they cover it); features are [x, y, tone] in
// figure columns and rows from the top, negative or past 11 sticking out,
// each outlined in K where it borders empty space. A look with m and f
// has separate male and female heads. skin names the look's recoloured
// skin layers (the body's sprite name plus it), "" for the Human's, which
// are today's.
const RACE_FEATURE_PAL = { m: "#c9a27a", n: "#b8ae94", x: "#1d1b26" };
const mirrored = (pts) => pts.flatMap(([x, y, c]) => [[x, y, c], [FIGURE_COLUMNS - 1 - x, y, c]]);
const EARS = [[1, 3, "s"], [1, 2, "S"], [0, 1, "S"]];
const TROLL_EARS = [[1, 3, "S"], [1, 4, "s"], [0, 2, "S"], [0, 3, "S"], [0, 4, "s"]];
const HORNS = [[1, 2, "N"], [1, 3, "n"], [0, 2, "N"], [0, 3, "n"], [-1, 1, "N"], [-1, 2, "n"], [-1, 0, "N"]];
const MUZZLE = [[4, 5, "m"], [5, 5, "m"], [6, 5, "m"], [7, 5, "m"], [4, 6, "m"], [5, 6, "m"], [6, 6, "m"], [7, 6, "m"],
  [4, 7, "K"], [5, 7, "K"], [6, 7, "K"], [7, 7, "K"]];
const BEARD = [[3, 5, "H"], [8, 5, "H"], [3, 6, "h"], [4, 6, "H"], [5, 6, "h"], [6, 6, "H"], [7, 6, "h"], [8, 6, "h"],
  [4, 7, "h"], [5, 7, "H"], [6, 7, "h"], [7, 7, "h"], [5, 8, "h"], [6, 8, "h"]];
const HANDLEBAR = [[5, 5, "H"], [4, 5, "H"], [3, 5, "H"], [2, 5, "H"], [1, 5, "H"], [0, 4, "h"]];
const POINTED = [[3, 6, "h"], [4, 6, "H"], [5, 6, "h"], [4, 7, "h"], [5, 7, "H"], [5, 8, "h"], [5, 9, "H"]];
const GOGGLES = [[3, 3, "O"], [4, 3, "O"], [2, 4, "a"], [3, 4, "F"], [4, 4, "W"], [5, 4, "a"]];
const GNOME_BUNS = [[1, 2, "H"], [0, 2, "H"], [0, 1, "h"], [1, 1, "h"]];
const LONG_SIDES = [[2, 4, "h"], [2, 5, "h"], [2, 6, "h"], [1, 5, "h"], [1, 6, "h"]];
const DWARF_HAIR = ["....KKKK....", "...KHHHhK...", "..KhHHHHhK..", "..KhSSSShK.."];
const GNOME_HAIR = ["....KKKK....", "...KHHHHK...", "..KHHhHHhK..", "..KhSSSShK.."];
const RACE_LOOKS = {
  human: { name: "Human", skin: "", pal: { S: PAL.S, s: PAL.s, p: PAL.p, h: PAL.h, H: PAL.H },
    m: { head: ["....KKKK....", "...KhHHhK...", "..KhHHHhhK..", "..KhSSShhK.."], features: [] },
    f: { head: ["....KKKK....", "...KhHHhK...", "..KhHHHHhK..", "..KhHSShhK.."], features: mirrored(LONG_SIDES) } },
  dwarf: { name: "Dwarf", skin: "Dwarf", pal: { S: "#eaa27e", s: "#b86f55", p: "#d9634f", h: "#8a3414", H: "#c2581f" },
    m: { head: DWARF_HAIR, features: BEARD },
    f: { head: DWARF_HAIR, features: mirrored([[1, 4, "H"], [0, 4, "h"], [1, 5, "h"], [0, 5, "H"], [1, 6, "G"]]) } },
  gnome: { name: "Gnome", skin: "Gnome", pal: { S: "#f3d6c6", s: "#c9a08f", p: "#e8a09a", h: "#9a4a6a", H: "#cc7c9c" },
    m: { head: GNOME_HAIR, features: mirrored([...HANDLEBAR, ...POINTED, ...GOGGLES]) },
    f: { head: GNOME_HAIR, features: mirrored([...GNOME_BUNS, ...GOGGLES]) } },
  nightelf: { name: "NightElf", skin: "NightElf", eyes: "#e8f6ff",
    pal: { S: "#a88fd0", s: "#7b65a6", p: "#9278c0", h: "#2f7d72", H: "#55b3a0" },
    head: ["....KKKK....", "...KhHHhK...", "..KhHHHHhK..", "..KHSSSSHK.."], features: mirrored([...EARS, [1, 5, "H"], [1, 6, "h"]]) },
  skyborne: { name: "Skyborne", skin: "Skyborne", pal: { S: "#a9d6f2", s: "#78a8cc", p: "#94c2e6", h: "#c9bff0", H: "#ece6fb" },
    head: ["....KKKK....", "...KHHHHK...", "..KHHhHHHK..", "..KhSSSShK.."], features: mirrored(EARS) },
  troll: { name: "Troll", skin: "Troll", pal: { S: "#4f93a6", s: "#356a7a", p: "#4a8597", h: "#a8322a", H: "#e0553d" },
    head: ["....KHHK....", "...KShHSK...", "..KSSHhSsK..", "..KSSSSSsK.."],
    features: [...mirrored([...TROLL_EARS, [2, 6, "N"], [3, 5, "N"]]), [5, -1, "H"], [6, -1, "h"], [5, -2, "H"], [6, -2, "H"]] },
  orc: { name: "Orc", skin: "Orc", pal: { S: "#6e9c45", s: "#4c7230", p: "#5e8a3a", h: "#1d1b26", H: "#3a3545" },
    head: ["...KKKKKK...", "..KhhhhhhK..", ".KhSSSSSShK.", ".KSsssssssK."],
    features: mirrored([[1, 4, "S"], [1, 5, "s"], [3, 4, "N"], [3, 5, "N"], [4, 5, "s"], [5, 5, "K"]]) },
  undead: { name: "Undead", skin: "Undead", eyes: "#f2e85a",
    pal: { S: "#a3ada6", s: "#727d77", p: "#727d77", h: "#3b3a33", H: "#5a5848" },
    head: ["....KKKK....", "...KhSShK...", "..KhSSSShK..", "..KSSSSSsK.."],
    features: mirrored([[4, 5, "x"], [5, 5, "x"], [4, 6, "S"], [5, 6, "s"]]) },
  tauren: { name: "Tauren", skin: "Tauren", pal: { S: "#8a5c3a", s: "#64412a", p: "#a87850", h: "#3a2518", H: "#5a3a24" },
    head: ["....KKKK....", "...KhHHhK...", "..KHhHHhHK..", "..KSShhSsK.."],
    features: [...mirrored([...HORNS, [1, 4, "S"], [0, 5, "s"]]), ...MUZZLE, [5, 7, "G"], [6, 7, "G"], [5, 8, "K"], [6, 8, "K"]] },
};
const RACE_EYES = [[4, 4], [7, 4]];
const RACE_SEXES = { m: "M", f: "F" };
// Every body a figure with a race wears: the seated head's poses, the
// hop's own, and the sleeper's, whose face takes the race's skin.
const RACE_BODIES = {
  seated: SIT, hop: HOP, asleep: BED[0], asleep2: BED[1], crouch: CROUCH, stand: STAND, raise: STAND_RAISED,
  strike: STAND_STRIKE, jump: STAND_JUMP, sitRaise: SIT_RAISED, hold: HOLD, walk1: WALK[0], walk2: WALK[1], wave1: WAVE[0], wave2: WAVE[1],
};
const raceSkin = (rows, look) => paint(rows, { ...PAL, S: look.pal.S, s: look.pal.s, p: look.pal.p });
// The head over a body's top rows. Where the body moved an arm next to
// the head (the hop's), the arm stays over the head's outline.
function withHead(body, head) {
  return body.map((row, y) => y >= head.length ? row : [...row].map((ch, x) => {
    const own = head[y][x];
    if (own === ".") return ch;
    const arm = ch !== "." && ch !== SIT[y][x];
    return own === "K" && arm ? ch : own;
  }).join(""));
}
function raceFigure(body, look, head) {
  const px = new Map();
  const put = (x, y, c) => px.set(`${x},${y}`, c);
  const rows = head ? withHead(body, head.head) : body;
  rows.forEach((row, y) => [...row].forEach((ch, x) => {
    if (ch !== ".") put(x, y, CLOTH[ch] ? "cloth" + ch : look.pal[ch] || PAL[ch]);
  }));
  if (!head) return px;
  if (look.eyes) for (const [x, y] of RACE_EYES) put(x, y, look.eyes);
  for (const [x, y, c] of head.features) put(x, y, look.pal[c] || RACE_FEATURE_PAL[c] || PAL[c]);
  for (const [x, y] of head.features) {
    for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
      if (!px.has(`${x + i},${y + j}`)) put(x + i, y + j, PAL.K);
    }
  }
  return px;
}
// The head as one untinted sprite: what the head changes on the body's
// recoloured skin and cloth, cropped, with where its top-left sits.
function raceHead(body, look, head) {
  const under = raceFigure(body, look, null), over = raceFigure(body, look, head);
  const changed = [...over].filter(([key, color]) => under.get(key) !== color && !color.startsWith("cloth"))
    .map(([key, color]) => [...key.split(",").map(Number), color]);
  const xs = changed.map(([x]) => x), ys = changed.map(([, y]) => y);
  const left = Math.min(...xs), top = Math.min(...ys);
  const grid = Array.from({ length: Math.max(...ys) - top + 1 }, () => Array(Math.max(...xs) - left + 1).fill(null));
  for (const [x, y, color] of changed) grid[y - top][x - left] = color;
  return { grid, x: left, bottom: body.length - top - grid.length };
}
const RACE_HEAD_BODIES = { seated: SIT, hop: HOP, hold: HOLD, sitRaise: SIT_RAISED };
const RACES = Object.entries(RACE_LOOKS).map(([key, look]) => {
  const sexes = look.m ? Object.keys(RACE_SEXES) : [null];
  const heads = sexes.map((sex) => {
    const head = sex ? look[sex] : look;
    const placed = Object.entries(RACE_HEAD_BODIES).map(([body, rows]) => {
      const art = raceHead(rows, look, head);
      return { body, sprite: `race${look.name}${sex ? RACE_SEXES[sex] : ""}${body === "seated" ? "" : body[0].toUpperCase() + body.slice(1)}`, ...art };
    });
    return { sex, placed };
  });
  const skins = look.skin ? Object.entries(RACE_BODIES).map(([body, rows]) => [body + look.skin, raceSkin(rows, look)]) : [];
  return { key, look, heads, skins };
});
const raceHeadLua = (head) => head.placed.map((p) => `${p.body} = { sprite = "${p.sprite}", x = ${p.x}, bottom = ${p.bottom} }`).join(", ");

// Warm rim on the fire-facing edge of a seated or hopping figure: for each
// row, the first pixel inward of the outline (PAL.K). A row whose outline
// run ends in a gap is left out, so a hole in the silhouette stays dark.
// The bob drops the head rows (0 to 5) and the race head by one and drops
// the chin row (6); the torso from row 7 stays. CampScene mirrors a point
// with (seated - 1 - col). Gnome has no lid: the goggles sit on the eyes.
const RIM_HEAD_ROWS = 6;
const RIM_TORSO_FROM = 7;
const RIM_FACE = [5, 4];
function rimPoints(px) {
  return rimPointsToward(px, 1);
}
function headOverlay(body, look, head) {
  const art = raceHead(body, look, head);
  const top = body.length - art.bottom - art.grid.length;
  const px = new Map();
  art.grid.forEach((row, gy) => row.forEach((color, gx) => {
    if (color) px.set(`${art.x + gx},${top + gy}`, color);
  }));
  return px;
}
function bobComposite(body, look, head) {
  const out = new Map();
  for (const [key, color] of raceFigure(body, look, null)) {
    const [x, y] = key.split(",").map(Number);
    if (y < RIM_HEAD_ROWS) out.set(`${x},${y + 1}`, color);
    else if (y >= RIM_TORSO_FROM) out.set(key, color);
  }
  if (!head) return out;
  for (const [key, color] of headOverlay(body, look, head)) {
    const [x, y] = key.split(",").map(Number);
    out.set(`${x},${y + 1}`, color);
  }
  return out;
}
function samePoints(a, b) {
  return a.length === b.length && a.every((p, i) => p[0] === b[i][0] && p[1] === b[i][1]);
}
function rimPointsToward(px, inward) {
  const byRow = new Map();
  for (const [key, color] of px) {
    const [x, y] = key.split(",").map(Number);
    let cells = byRow.get(y);
    if (!cells) {
      cells = [];
      byRow.set(y, cells);
    }
    cells.push({ x, color });
  }
  const points = [];
  for (const [y, cells] of byRow) {
    cells.sort((a, b) => inward * (a.x - b.x));
    let i = 0;
    while (i + 1 < cells.length && cells[i].color === PAL.K && cells[i + 1].x === cells[i].x + inward && cells[i + 1].color === PAL.K) i++;
    if (cells[i].color !== PAL.K) points.push([cells[i].x, y]);
    else if (i + 1 < cells.length && cells[i + 1].x === cells[i].x + inward) points.push([cells[i + 1].x, y]);
  }
  points.sort((a, b) => a[1] - b[1] || a[0] - b[0]);
  return points;
}
function assertRimMirrors(px, points, label) {
  const flipped = points.map(([x, y]) => [FIGURE_COLUMNS - 1 - x, y]).sort((p, q) => p[1] - q[1] || p[0] - q[0]);
  const fromRight = rimPointsToward(px, -1);
  if (!samePoints(fromRight, flipped)) throw new Error(`rim does not mirror: ${label}`);
}
function lookHead(look, sex) {
  return sex ? look[sex] : look;
}
function faceLid(px, label) {
  const color = px.get(`${RIM_FACE[0]},${RIM_FACE[1]}`);
  if (!color || String(color).startsWith("cloth")) throw new Error(`no face colour for ${label}`);
  return color;
}
function buildFirelight() {
  const rim = { seated: {}, hop: {}, sitRaise: {} };
  const lids = {};
  const bodies = [["seated", SIT, true, true], ["hop", HOP, false, true], ["sitRaise", SIT_RAISED, false, false]];
  for (const [bodyName, rows, withBob, symmetric] of bodies) {
    const table = rim[bodyName];
    const plain = raceFigure(rows, RACE_LOOKS.human, null);
    table.default = { rest: rimPoints(plain) };
    if (symmetric) assertRimMirrors(plain, table.default.rest, `${bodyName} default rest`);
    if (withBob) {
      const bobbed = bobComposite(rows, RACE_LOOKS.human, null);
      table.default.bob = rimPoints(bobbed);
      assertRimMirrors(bobbed, table.default.bob, `${bodyName} default bob`);
    }
    for (const [key, look] of Object.entries(RACE_LOOKS)) {
      const sexes = look.m ? ["m", "f"] : [null];
      for (const sex of sexes) {
        const head = lookHead(look, sex);
        const name = sex ? `${key}_${sex}` : key;
        const posed = raceFigure(rows, look, head);
        table[name] = { rest: rimPoints(posed) };
        if (symmetric) assertRimMirrors(posed, table[name].rest, `${bodyName} ${name} rest`);
        if (withBob) {
          const bobbed = bobComposite(rows, look, head);
          table[name].bob = rimPoints(bobbed);
          assertRimMirrors(bobbed, table[name].bob, `${bodyName} ${name} bob`);
        }
        if (!table[name].rest.length) throw new Error(`empty rim: ${bodyName} ${name}`);
      }
      if (bodyName === "seated" && key !== "gnome") {
        const primary = look.m ? "m" : null;
        const color = faceLid(raceFigure(rows, look, lookHead(look, primary)), key);
        if (look.f) {
          const other = faceLid(raceFigure(rows, look, look.f), key + " f");
          if (other !== color) throw new Error(`${key} face colours differ`);
        }
        lids[key] = color;
      }
    }
  }
  return { rim, lids, lidDefault: faceLid(raceFigure(SIT, RACE_LOOKS.human, null), "default") };
}
const FIRELIGHT = buildFirelight();

// The cave mouth Members in an instance stand in (#416, chosen in
// prototypes/pocket-camp-instances.html on the prototype/pocket-camp-cave
// branch): a boulder hill with moss along its ragged top, one sprite per
// group size, drawn CAVE.reach columns past the figures each side. Its
// mouth is a squarish ellipse (CAVE.squareness), the same either side and
// tall enough for the held torch over the last figure; the hill rises
// steeply over CAVE.shoulder columns so the mouth never breaks its top.
// The mouth's floor row is the figures' (ROW.standing in
// UI/CampScene.lua); the rows under
// it are the hill's stone. Core's doorway (LAYOUT.doorway, 8) reaches a
// column past the hill, for the props at its foot. Water drips from the
// roof, eyes blink in the dark and a bat flaps out; a raid lays bone horns
// and a skull on the same hill and pulses a red glow deep inside.
// CampSheet.caves carries where those go, in the sprite's columns and rows.
const CAVE_PAL = {
  K: "#0b0a12", inner: "#211e2b", sd: "#3d3a48", sm: "#5d5966", sl: "#8c8796", sh: "#b3aebb",
  moss: "#405a36", mossL: "#8da958", mossD: "#23322a", floor: "#252132", recess: "#151421",
  blood: "#9e2921", redD: "#5a1620", ember: "#dc562c",
};
const CAVE = {
  members: 5, gap: 3, reach: 7, mouthReach: 2, floor: 3, mouth: 24, squareness: [4, 5, 6, 7, 8], height: 28, shoulder: 10,
  top: POCKET_H - 2,
  eyesRow: 20, glowRows: 5, glowReach: 0.75, glowPulses: [0.6, 0.8, 1],
};
const CAVE_BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
const caveBayer = (x, y) => (CAVE_BAYER[y & 3][x & 3] + 0.5) / 16;
function seeded(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const HORN = ["..b", ".bb", "bbd", "bdt", "dt."];
const CAVE_SKULL = [".bbb.", "bKbKd", "bdKdt", ".d.d."];
const BONE_PAL = { b: "#fff3d2", d: "#c3b294", t: "#816853", K: CAVE_PAL.K };
const CAVE_EYES = { normal: ["e.e"], raid: ["e.e", "d.d"] };
const CAVE_BAT = [
  ["KK...KK", ".bKbKb.", "..KeK..", "...K..."],
  [".......", "..KbK..", ".KKeKK.", "Kb.K.bK"],
  [".......", "K.KbK.K", ".KKeKK.", "...K..."],
];
const DRIP = "#b9dafa";

function caveShape(n) {
  const figures = n * FIGURE_COLUMNS + (n - 1) * CAVE.gap;
  const width = figures + 2 * CAVE.reach;
  const cx = width / 2, half = width / 2, mouthHalf = figures / 2 + CAVE.mouthReach;
  const r = seeded(n * 7919 + 17);
  const bumps = [];
  for (let i = 0; i < 4; i++) bumps.push({ u: (i < 2 ? -1 : 1) * (0.45 + 0.4 * r()), h: 1 + r() * 2.5, w: 0.12 + r() * 0.1 });
  const noise = [];
  for (let i = 0; i <= width; i++) noise.push(r() * 2 - 1);
  const sites = [];
  for (let x = 0; x < width; x += 5 + Math.floor(r() * 3))
    for (let row = 1; row < CAVE.height + 2; row += 4 + Math.floor(r() * 2)) sites.push({ x: x + r() * 4, row: row + r() * 3 });
  const p = CAVE.squareness[n - 1];
  const open = (x, row) => {
    const u = Math.abs(x + 0.5 - cx) / mouthHalf;
    if (u >= 1) return false;
    return row >= CAVE.floor && row < CAVE.floor + Math.round(CAVE.mouth * Math.pow(1 - Math.pow(u, p), 1 / p));
  };
  const topOf = (x) => {
    if (x < 0 || x >= width) return -1;
    const u = (x + 0.5 - cx) / half;
    const shoulder = Math.min(1, Math.min(x + 0.5, width - x - 0.5) / CAVE.shoulder);
    let h = 1 + CAVE.height * (1 - (1 - shoulder) * (1 - shoulder));
    for (const b of bumps) h += b.h * Math.max(0, 1 - Math.abs(u - b.u) / b.w);
    const n0 = noise[x] * 0.7 + noise[x + 1] * 0.5;
    return Math.min(CAVE.top, Math.round(h + n0 * (Math.abs(u) > 0.12 ? 1 : 0.3)));
  };
  const roofOf = (x) => {
    let row = CAVE.floor;
    while (open(x, row)) row++;
    return row;
  };
  return { n, width, cx, half, mouthHalf, open, topOf, roofOf, sites };
}

function caveGrid(width, height) {
  return Array.from({ length: height }, () => Array(width).fill(null));
}

function caveHill(s) {
  const height = CAVE.top + 2;
  const grid = caveGrid(s.width, height);
  const put = (x, row, color) => { if (x >= 0 && x < s.width && row >= 0 && row < height) grid[height - 1 - row][x] = color; };
  const rock = (x, row) => row >= 0 && row <= s.topOf(x) && !s.open(x, row);
  for (let x = 0; x < s.width; x++) {
    const top = s.topOf(x), roof = s.roofOf(x);
    for (let row = 0; row <= top; row++) {
      if (s.open(x, row)) {
        const u = Math.abs(x + 0.5 - s.cx) / s.mouthHalf;
        const k = (1 - u / CAVE.glowReach) * (1 - (row - CAVE.floor) / CAVE.glowRows);
        const inset = Math.min(s.mouthHalf * (1 - u), roof - row);
        const shadow = inset <= 1.5 + caveBayer(x, row) ? CAVE_PAL.recess : CAVE_PAL.K;
        put(x, row, u < CAVE.glowReach && k > caveBayer(x, row) * 1.4 ? CAVE_PAL.floor : shadow);
        continue;
      }
      let near = Infinity, second = Infinity, site = null;
      for (const st of s.sites) {
        const d = Math.hypot(x - st.x, (row - st.row) * 1.3);
        if (d < near) { second = near; near = d; site = st; } else if (d < second) second = d;
      }
      let c = CAVE_PAL.sm;
      if (second - near < 0.55) c = CAVE_PAL.inner;
      else if (second - near < 1) c = CAVE_PAL.sd;
      else if (x - site.x < -0.5 && row - site.row > 0.5) c = CAVE_PAL.sl;
      else if (x - site.x > 1.5 && row - site.row < -0.5) c = CAVE_PAL.sd;
      const byMouth = s.open(x - 1, row) || s.open(x + 1, row) || s.open(x, row - 1);
      const nearMouth = s.open(x - 2, row) || s.open(x + 2, row) || s.open(x, row - 2);
      if (byMouth) c = CAVE_PAL.inner;
      else if (nearMouth) c = c === CAVE_PAL.sl ? CAVE_PAL.sm : CAVE_PAL.sd;
      if (row < CAVE.floor) {
        const seam = (x + Math.floor(x / 6) + row * 3) % 7 === 0;
        c = seam || row === 0 ? CAVE_PAL.inner : row === 2 && x < site.x ? CAVE_PAL.sm : CAVE_PAL.sd;
      }
      const edge = !rock(x - 1, row) && !s.open(x - 1, row) || !rock(x + 1, row) && !s.open(x + 1, row);
      if (row === top && x < s.cx) c = CAVE_PAL.sh;
      if (edge && row !== top) c = CAVE_PAL.K;
      put(x, row, c);
    }
    put(x, top + 1, CAVE_PAL.K);
  }
  const r = seeded(s.n * 7919 + 3);
  for (let x = 2; x < s.width - 2; x++) {
    const top = s.topOf(x), u = (x + 0.5 - s.cx) / s.half;
    const tuft = Math.sin(x * 0.61 + s.n) + 0.6 * Math.sin(x * 1.17) + r();
    if (Math.abs(u) > 0.89 || tuft < 0.05) continue;
    put(x, top, tuft > 1 ? CAVE_PAL.mossL : CAVE_PAL.moss);
    if (tuft > 1.7) put(x, top + 1, CAVE_PAL.mossL);
    if (top - 1 >= s.roofOf(x)) put(x, top - 1, tuft > 1 ? CAVE_PAL.moss : CAVE_PAL.mossD);
  }
  for (const side of [-1, 1]) {
    const vx = Math.round(s.cx + side * s.mouthHalf * (0.35 + 0.15 * r()) - 0.5);
    const roof = s.roofOf(vx), long = 2 + Math.floor(r() * 3);
    put(vx, roof, CAVE_PAL.mossD);
    for (let i = 1; i <= long; i++) {
      put(vx, roof - i, i === long ? CAVE_PAL.moss : CAVE_PAL.mossD);
      if (i % 2 === 1) put(vx + side, roof - i, CAVE_PAL.moss);
    }
  }
  const st = seeded(s.n * 7919 + 11);
  for (let x = Math.ceil(s.cx - s.mouthHalf + 2); x < s.cx + s.mouthHalf - 2; x++) {
    if (st() < 0.22) {
      const roof = s.roofOf(x), long = 1 + Math.floor(st() * 2);
      put(x + 1, roof - 1, CAVE_PAL.inner);
      for (let i = 1; i <= long; i++) put(x, roof - i, i === 1 ? CAVE_PAL.sd : CAVE_PAL.inner);
    }
  }
  return grid;
}

function caveGlows(s) {
  const from = Math.ceil(s.cx - s.mouthHalf * CAVE.glowReach), to = Math.floor(s.cx + s.mouthHalf * CAVE.glowReach);
  const frames = CAVE.glowPulses.map((pulse) => {
    const grid = caveGrid(to - from + 1, CAVE.glowRows);
    for (let x = from; x <= to; x++) for (let row = CAVE.floor; row < CAVE.floor + CAVE.glowRows; row++) {
      const u = Math.abs(x + 0.5 - s.cx) / s.mouthHalf;
      if (!s.open(x, row) || u >= CAVE.glowReach) continue;
      const k = (1 - u / CAVE.glowReach) * (1 - (row - CAVE.floor) / CAVE.glowRows) * pulse;
      const heat = k > 0.8 ? CAVE_PAL.ember : k > 0.39 ? CAVE_PAL.blood : CAVE_PAL.redD;
      grid[CAVE.floor + CAVE.glowRows - 1 - row][x - from] = k > caveBayer(x, row) * 0.82 ? heat : null;
    }
    return grid;
  });
  return { frames, x: from, row: CAVE.floor };
}

function cavePlaces(s) {
  const r = seeded(s.n * 7919 + 5);
  const drips = [];
  while (drips.length < 2 + Math.floor(s.n / 2)) {
    const x = Math.round(s.cx + (r() * 2 - 1) * (s.mouthHalf - 4) - 0.5);
    if (!drips.some(([taken]) => Math.abs(taken - x) < 2)) drips.push([x, s.roofOf(x) - 1]);
  }
  const horns = [-1, 1].map((side) => {
    const x = Math.round(s.cx + side * s.half * 0.45 - 0.5);
    return [x - 1, Math.min(s.topOf(x) + 1, POCKET_H - HORN.length)];
  });
  const middle = Math.floor(s.cx);
  return {
    drips, horns,
    skull: [Math.round(s.cx - CAVE_SKULL[0].length / 2), s.roofOf(middle) + 1],
    eyes: [CAVE.reach + (s.n > 1 ? FIGURE_COLUMNS + CAVE.gap : 1), CAVE.floor + CAVE.eyesRow],
    bat: [Math.round(s.cx - CAVE_BAT[0][0].length / 2), CAVE.floor + 12],
  };
}

const CAVES = Array.from({ length: CAVE.members }, (_, i) => {
  const s = caveShape(i + 1);
  return { n: i + 1, hill: caveHill(s), glow: caveGlows(s), ...cavePlaces(s) };
});
const caveSprite = (n) => `cave${n}`;
const caveGlowSprite = (n, k) => `caveGlow${n}${"abc"[k]}`;

// A prop either side of the cave's mouth (#416), picked by Core from the
// instance's name. Each is drawn for the left side, its outer edge at
// column 0, and mirrored on the right; at most PROP_WIDTH wide, so it fits
// the doorway's reach past the figures and sticks out a column past the
// hill. A raid's version swaps its palette or adds a piece. CampScene
// animates them with the 1-pixel parts below.
const PROP_WIDTH = 10;
const SKULL_ROWS = [".KbbbK.", "KbbbbtK", "KkkbkkK", "KbtKttK", ".KbKtK."];
const SKULL_TOP = { normal: ["..KKK.."], raid: [".K...K.", "KNK.KNK", "KNKKKNK"] };
function skullAndCandles(raid) {
  const skull = [...SKULL_TOP[raid ? "raid" : "normal"], ...SKULL_ROWS];
  const tall = ["K", "c", "c", "C", "c", "C"], short = ["K", "c", "c", "C"];
  return skull.map((row, i) => {
    const fromBottom = skull.length - 1 - i;
    const left = tall[tall.length - 1 - fromBottom] || ".";
    const right = short[short.length - 1 - fromBottom] || ".";
    return left + row + right;
  });
}
const SKULL_PAL = { normal: { b: "#ece8d8", t: "#b9b2a0", k: "#1a1622", c: "#ece0c0", C: "#bba98a", N: "#ece8d8" },
  raid: { b: "#ece8d8", t: "#b9b2a0", k: "#1a1622", c: "#c9481c", C: "#7a1a1c", N: "#ece8d8" } };
const CHEST_PAL = { w: "#86562f", v: "#5e3b22", g: "#ffd14a", o: "#f0a21c", k: "#4a2e1a", t: "#ece8d8", e: "#ffe9a0",
  s: "#b3aebb", m: "#5d5966", r: "#2a1a10" };
const CHEST_BODY = ["KwgwewgwK", "KvoKokovK", "KvgvvvovK", "KKKKKKKKK"];
const CHEST_OPEN = [".KKKKKKK.", "KegggggoK", "KgwvvvwoK", "KokkkkkoK", "KwekgekwK", "KgoegegoK", ...CHEST_BODY];
const CHEST_LID = [".KKKKKKK.", "KgwgwegwK", "KovovvovK"];
const CHEST_SHUT = [...CHEST_LID, "KteKtKetK", ...CHEST_BODY];
const CHEST_BLINK = [...CHEST_LID, "KtKKtKKtK", ...CHEST_BODY];
const CHEST_CHAINED = [...CHEST_LID, "KKKKKKKKK", "KwgwmwgwK", "KvgvKvgvK", "KvgvvvgvK", "KKKKKKKKK"];
function chained(rows) {
  const out = rows.map((row) => [...row]);
  const h = out.length, w = out[0].length;
  for (let i = 0; i < w; i++) {
    const y = h - 2 - Math.round((i * (h - 3)) / (w - 1));
    for (const x of [i, w - 1 - i]) if (out[y][x] !== "K" || y === h - 2) out[y][x] = (x + y) % 2 ? "s" : "m";
  }
  return out.map((row) => row.join(""));
}
const CHEST_LEAK = ["rRrrRrr"];
const MARKER_PAL = { normal: { p: "#3d4a8a", q: "#5d6cc0", u: "#c9a23a", l: "#e0dce8", d: "#9d98a8", h: "#5e3b22",
  s: "#5d5966", L: "#8c8796", m: "#3d3a48", b: "#ece8d8", B: "#3d4a8a", c: "#4f5fa8" },
  raid: { p: "#7a1a1c", q: "#a5301c", u: "#c9a23a", l: "#e0dce8", d: "#9d98a8", h: "#5e3b22",
    s: "#5d5966", L: "#8c8796", m: "#3d3a48", b: "#ece8d8", B: "#7a1a1c", c: "#a5301c" } };
function marker(raid) {
  const l = layer();
  l.art(["KKKKKKK", "KqpppqK", "KqpupqK", "KquuuqK", "KqpuppK", ".KpppK.", "..KpK..", "...K..."], 3, 1);
  l.art(["...KKKK..", ".KKLLssK.", "KLsmsLsmK"], 0, 0);
  for (let row = 3; row <= 7; row++) l.set(3, row, "K").set(4, row, "l").set(5, row, "d").set(6, row, "K");
  l.art(["KYuuuOuK"], 1, 8);
  l.art([".KahK.", ".KhhK.", "..Yu..", "..KK.."], 2, 9);
  if (raid) l.art(["b.....b", "bKKKKKb", ".KsLsK.", ".KKKKK."], 1, 12);
  return l;
}
const BANNER = [["ucc", "ccB", ".cB", "..B"], ["ucc", "cBB", "ccB", "c.B"], [".uc", "ccB", "cBB", ".cB"]];
const CRYSTAL_PAL = { normal: { l: "#c9b8ff", m: "#8f78e8", d: "#4a3a9a" }, raid: { l: "#ffd14a", m: "#e0602a", d: "#7a1a1c" } };
const CAVE_SHARDS = [{ x: 4, rows: 10, lean: -1 }, { x: 2, rows: 5, lean: -1 }, { x: 6, rows: 6, lean: 0 }];
function shard(l, x0, rows, lean, glints) {
  const path = [];
  for (let i = 0; i < rows; i++) {
    const x = x0 + Math.round((i * lean) / (rows - 1));
    if (i === rows - 1) { l.set(x + 1, i, "K"); continue; }
    if (i === rows - 2) { l.set(x, i, "K").set(x + 1, i, "l").set(x + 2, i, "K"); path.push([x + 1, i]); continue; }
    const tip = i >= rows - 4;
    l.set(x - 1, i, "K").set(x + 3, i, "K").set(x, i, i < 2 ? "m" : "l")
      .set(x + 1, i, tip ? "l" : i === 0 ? "d" : "m").set(x + 2, i, tip ? "m" : "d");
    path.push([x, i]);
  }
  glints.push(path);
}
function crystals() {
  const l = layer(), glints = [];
  for (const s of [CAVE_SHARDS[1], CAVE_SHARDS[2], CAVE_SHARDS[0]]) shard(l, s.x, s.rows, s.lean, glints);
  return { l, glints };
}
const SHROOM_PAL = { normal: { a: "#6650c0", c: "#8f78e8", h: "#b9a6ff", p: "#e5dcff", u: "#2b2266", s: "#d8d0c0" },
  raid: { a: "#a5301c", c: "#e0602a", h: "#f0a21c", p: "#ffe9a0", u: "#5a1620", s: "#d8c8b0" } };
const SHROOM_BIG = ["..KKK..", ".KphcK.", "KhccpcK", "KucucuK", ".KKsKK.", "..KsK..", "..KsK.."];
const SHROOM_SMALL = [".KK.", "KpcK", ".KsK"];
function shrooms(dim) {
  const l = layer();
  l.art(SHROOM_BIG, 3, 0, dim ? { c: "a", p: "h", h: "c" } : {});
  l.art(SHROOM_SMALL, 0, 0, dim ? { c: "a", p: "h", h: "c" } : {});
  return l;
}
const PROP_BITS = { rat: "#8c8796", nose: "#e98f80", wax: "#bba98a", waxRaid: "#7a1a1c", red: "#ff4a3a", spore: "#e5dcff",
  sporeDim: "#b9a6ff", white: "#ffffff" };

function layerGrid(l, pal) {
  const cells = [...l.px].map(([k, ch]) => [...k.split(",").map(Number), ch]);
  const w = Math.max(...cells.map(([u]) => u)) + 1, h = Math.max(...cells.map(([, r]) => r)) + 1;
  const grid = caveGrid(w, h);
  for (const [u, r, ch] of cells) if (u >= 0 && r >= 0) grid[h - 1 - r][u] = pal[ch] || PAL[ch] || null;
  return grid;
}
const paintProp = (rows, pal) => paint(rows, { ...PAL, ...pal });
const PROP_SPRITES = (() => {
  const list = [];
  for (const look of ["normal", "raid"]) {
    const raid = look === "raid", tag = raid ? "Raid" : "";
    list.push([`propSkull${tag}`, paintProp(skullAndCandles(raid), SKULL_PAL[look])]);
    list.push([`propMarker${tag}`, layerGrid(marker(raid), MARKER_PAL[look])]);
    BANNER.forEach((rows, i) => list.push([`propBanner${tag}${i + 1}`, paintProp(rows, MARKER_PAL[look])]));
    list.push([`propCrystals${tag}`, layerGrid(crystals().l, CRYSTAL_PAL[look])]);
    list.push([`propShrooms${tag}1`, layerGrid(shrooms(false), SHROOM_PAL[look])]);
    list.push([`propShrooms${tag}2`, layerGrid(shrooms(true), SHROOM_PAL[look])]);
  }
  list.push(["propChest", paintProp(CHEST_OPEN, CHEST_PAL)], ["propChestShut", paintProp(CHEST_SHUT, CHEST_PAL)],
    ["propChestBlink", paintProp(CHEST_BLINK, CHEST_PAL)], ["propChestChained", paintProp(chained(CHEST_CHAINED), CHEST_PAL)],
    ["propChestLeak", paintProp(CHEST_LEAK, { r: "#a5301c", R: "#e0602a" })], ["propChestLeakHot", paintProp(CHEST_LEAK, { r: "#e0602a", R: "#ffbe62" })]);
  for (const [name, color] of Object.entries(PROP_BITS)) list.push([`bit${name[0].toUpperCase()}${name.slice(1)}`, paint(["x"], { x: color })]);
  for (const [name, grid] of list) {
    if (grid[0].length > PROP_WIDTH && name.startsWith("prop") && !name.startsWith("propBanner")) {
      throw new Error(`${name} is ${grid[0].length} wide, past PROP_WIDTH`);
    }
  }
  return list;
})();
const CRYSTAL_GLINTS = crystals().glints;

const CAVE_SPRITES = [
  ...CAVES.flatMap((cave) => [
    [caveSprite(cave.n), cave.hill],
    ...cave.glow.frames.map((grid, k) => [caveGlowSprite(cave.n, k), grid]),
  ]),
  ["caveHorn", paint(HORN, BONE_PAL)], ["caveSkull", paint(CAVE_SKULL, BONE_PAL)],
  ["caveEyes", paint(CAVE_EYES.normal, { e: "#ffcf65" })], ["caveEyesRaid", paint(CAVE_EYES.raid, { e: "#ff4a3a", d: CAVE_PAL.redD })],
  ...CAVE_BAT.map((rows, i) => [`caveBat${i + 1}`, paint(rows, { K: PAL.K, b: "#645775", e: "#c9481c" })]),
  ["caveDrip", paint(["d"], { d: DRIP })],
  ["caveDrop", paint(["t", "d"], { t: "#687894", d: DRIP })],
  ["holdCloth", cloth(HOLD, CLOTH)], ["hold", skin(HOLD)], ["torchHandle", skin(TORCH_HANDLE)],
  ...TORCH_FLAMES.map((rows, i) => [`torchFlame${i + 1}`, skin(rows)]),
  ["wisp", paint(["w"], { w: WISP.near })], ["wispFar", paint(["w"], { w: WISP.far })],
  ...PROP_SPRITES,
];
const luaPoint = ([x, row]) => `{ ${x}, ${row} }`;
const caveLua = (cave) => `    { sprite = "${caveSprite(cave.n)}", glow = { ${cave.glow.frames.map((_, k) => `"${caveGlowSprite(cave.n, k)}"`).join(", ")} }, glowAt = ${luaPoint([cave.glow.x, cave.glow.row])},
      drips = { ${cave.drips.map(luaPoint).join(", ")} }, eyes = ${luaPoint(cave.eyes)}, bat = ${luaPoint(cave.bat)},
      horns = { ${cave.horns.map(luaPoint).join(", ")} }, skull = ${luaPoint(cave.skull)} },`;

const SPRITES = [
  ["seatedCloth", cloth(SIT, CLOTH)], ["seated", skin(SIT)],
  ["hopCloth", cloth(HOP, CLOTH)], ["hop", skin(HOP)],
  ["asleepCloth", cloth(BED[0], BED_CLOTH)], ["asleep", skin(BED[0])],
  ["asleepCloth2", cloth(BED[1], BED_CLOTH)], ["asleep2", skin(BED[1])],
  ["grave", skin(GRAVE)], ["flower", skin(FLOWER)], ["spark", skin(SPARK)],
  ["fire1", skin(FIRE[0])], ["fire2", skin(FIRE[1])], ["fire3", skin(FIRE[2])],
  ["logs", skin(LOGS)], ["seat", skin(SEAT)], ["sleep1", skin(SLEEP[0])], ["sleep2", skin(SLEEP[1])], ["sleep3", skin(SLEEP[2])],
  ["ember", skin(EMBER)], ["emberCool", skin(EMBER_COOL)], ["emberWarm", skin(EMBER_WARM)],
  ["glint", skin(GLINT)], ["glintPale", skin(GLINT_PALE)], ["petal", skin(PETAL)],
  ["tent", tent()], ["tentSnow", tentSnow(tent())], ["bedSnow", skin(BED_SNOW.frames[0])], ["bedSnow2", skin(BED_SNOW.frames[1])],
  ["treePine", paint(outlined(PINE), { ...PAL, ...TREE_PAL })],
  ["sun1", paint(SUN[0], SUN_PAL)], ["sun2", paint(SUN[1], SUN_PAL)],
  ...Array.from({ length: MOON_NIGHTS }, (_, night) => [`moon${night + 1}`, moon(night)]),
  ["starDim", paint(["S"], { S: STAR_TONES.dim })], ["starMid", paint(["S"], { S: STAR_TONES.mid })],
  ["snowflake", paint(["N"], { N: SNOW.cap })], ["snowflakeFar", paint(["N"], { N: SNOW.far })],
  ...LIGHTS.map((color, i) => [`light${i + 1}`, paint(["L"], { L: color })]),
  ["pumpkin1", pumpkin(0)], ["pumpkin2", pumpkin(1)],
  ["bat1", paint(BAT[0], BAT_PAL)], ["bat2", paint(BAT[1], BAT_PAL)],
  ["fireAutumn1", paint(FIRE[0], AUTUMN_FIRE_PAL)], ["fireAutumn2", paint(FIRE[1], AUTUMN_FIRE_PAL)],
  ["fireAutumn3", paint(FIRE[2], AUTUMN_FIRE_PAL)],
  ...Object.entries(LANTERN_PALS).map(([name, palette]) => [name, paint(LANTERN, palette)]),
  ["lanternString", paint(["s"], { s: LANTERN_STRING })], ["sparkRed", paint(SPARK, SPARK_RED)],
  ["bonfire1", skin(BONFIRE[0])], ["bonfire2", skin(BONFIRE[1])], ["bonfire3", skin(BONFIRE[2])],
  ["midsummerPole", paint(MIDSUMMER_POLE, { ...PAL, ...POLE_PAL })],
  ["firefly", paint(["F"], { F: FIREFLY.on })], ["fireflyDim", paint(["F"], { F: FIREFLY.dim })],
  ["rod", skin(ROD)], ["star", skin(STAR)], ["fish", skin(FISH)],
  ["smoke1", skin(SMOKE[0])], ["smoke2", skin(SMOKE[1])], ["skeleton", skin(SKELETON)],
  ["flare1", paint(FLARE[0], FLARE_PAL)], ["flare2", paint(FLARE[1], FLARE_PAL)],
  ["flare3", paint(FLARE[2], FLARE_PAL)],
  ["blade", skin(BLADE)], ["hammer", skin(HAMMER)], ["anvil", skin(ANVIL)],
  ["innSign", skin(INN_SIGN)], ["quest", skin(QUEST)], ["crate", skin(CRATE)], ["trophyCup", skin(TROPHY_CUP)], ["cupSparkle1", skin(CUP_SPARKLE[0])], ["cupSparkle2", skin(CUP_SPARKLE[1])],
  ["griffin", skin(GRIFFIN)], ["griffinWing", skin(GRIFFIN_WING)], ["griffinWingUp", skin(GRIFFIN_WING_UP)],
  ["windRider", paint(WIND_RIDER, WIND_RIDER_PAL)], ["windRiderWing", paint(WIND_RIDER_WING, WIND_RIDER_PAL)],
  ["griffinWingHigh", skin(GRIFFIN_WING_HIGH)], ["griffinWingDown", skin(GRIFFIN_WING_DOWN)],
  ["windRiderWingUp", paint(WIND_RIDER_WING_UP, WIND_RIDER_PAL)],
  ["windRiderWingHigh", paint(WIND_RIDER_WING_HIGH, WIND_RIDER_PAL)],
  ["windRiderWingDown", paint(WIND_RIDER_WING_DOWN, WIND_RIDER_PAL)],
  ["afk", skin(AFK)],
  ["walkCloth1", cloth(WALK[0], CLOTH)], ["walk1", skin(WALK[0])],
  ["walkCloth2", cloth(WALK[1], CLOTH)], ["walk2", skin(WALK[1])],
  ["waveCloth1", cloth(WAVE[0], CLOTH)], ["wave1", skin(WAVE[0])],
  ["waveCloth2", cloth(WAVE[1], CLOTH)], ["wave2", skin(WAVE[1])],
  ["hi", skin(HI_BUBBLE)], ["alt", skin(ALT)],
  ["wolfRun1", form(WOLF_RUN[0], "wolf")], ["wolfRun2", form(WOLF_RUN[1], "wolf")],
  ["wolfGlow1", paint(glow(WOLF_RUN[0]), { g: GLOW })], ["wolfGlow2", paint(glow(WOLF_RUN[1]), { g: GLOW })],
  ["bearStand1", form(BEAR_STAND[0], "bear")], ["bearStand2", form(BEAR_STAND[1], "bear")],
  ["bearRear", form(BEAR_REAR, "bear")], ["bearSwipe", form(BEAR_SWIPE, "bear")],
  ["bearClaws", paint(BEAR_CLAWS, FORM_PAL.claws)],
  ["catElf1", form(CAT_ELF[0], "catElf")], ["catElf2", form(CAT_ELF[1], "catElf")],
  ["catLion1", form(CAT_LION[0], "catLion")], ["catLion2", form(CAT_LION[1], "catLion")],
  ["travelRun1", form(TRAVEL_RUN[0], "travel")], ["travelRun2", form(TRAVEL_RUN[1], "travel")],
  ["seal1", form(SEAL[0], "seal")], ["seal2", form(SEAL[1], "seal")],
  ["moonkin1", form(MOONKIN[0], "moonkin")], ["moonkin2", form(MOONKIN[1], "moonkin")],
  ["leaves1", paint(LEAVES[0], FORM_PAL.leaves)], ["leaves2", paint(LEAVES[1], FORM_PAL.leaves)],
  ["spirit1", paint(SPIRIT[0], FORM_PAL.spirit)], ["spirit2", paint(SPIRIT[1], FORM_PAL.spirit)],
  ...HATS.map((hat) => [hatSprite(hat.key), paint(outlined(hat.rows), { ...PAL, ...HAT_PAL })]),
  ...Object.entries(PETS).flatMap(([key, pet]) => [
    [petSprite(key), paint(outlined(pet.sit), { ...PAL, ...PET_PAL })],
    [petSprite(key, "Idle"), paint(outlined(pet.idle), { ...PAL, ...PET_PAL })],
    [petSprite(key, "Asleep"), paint(outlined(pet.asleep), { ...PAL, ...PET_PAL })],
  ]),
  ["lanternPost", paint(LANTERN_POST, { ...PAL, ...LANTERN_PALS.lanternGold })],
  ...POND_GLINTS.map((glint, i) => [`pond${i + 1}`, pond(glint)]),
  ["pondWater", paint(POND_WATER, POND_PAL)],
  ...RIPPLES.map((ripple, i) => [`ripple${i + 1}`, paint([ripple], POND_PAL)]),
  ["fishLine1", skin(FISH_LINE[0])], ["fishLine2", skin(FISH_LINE[1])],
  ["leapFish", skin(LEAP_FISH)], ["splash", paint(SPLASH, { ...PAL, ...POND_PAL })],
  ["crouchCloth", cloth(CROUCH, CLOTH)], ["crouch", skin(CROUCH)],
  ["standCloth", cloth(STAND, CLOTH)], ["stand", skin(STAND)],
  ["raiseCloth", cloth(STAND_RAISED, CLOTH)], ["raise", skin(STAND_RAISED)],
  ["strikeCloth", cloth(STAND_STRIKE, CLOTH)], ["strike", skin(STAND_STRIKE)],
  ["sitRaiseCloth", cloth(SIT_RAISED, CLOTH)], ["sitRaise", skin(SIT_RAISED)],
  ["jumpCloth", cloth(STAND_JUMP, CLOTH)], ["jump", skin(STAND_JUMP)],
  ...WORK.sprites,
  ...FIGHT.sprites,
  ...CAVE_SPRITES,
  ...RACES.flatMap((race) => [...race.heads.flatMap((head) => head.placed.map((p) => [p.sprite, p.grid])), ...race.skins]),
  ["leapRise", skin(LEAP_RISE)], ["leapDive", skin(LEAP_DIVE)],
  ...WOLF_PASS.flatMap((rows, i) => [
    [`wolfPass${i + 1}`, form(rows, "wolf")],
    [`wolfPassGlow${i + 1}`, paint(glow(rows), { g: GLOW })],
    [`travelPass${i + 1}`, form(TRAVEL_PASS[i], "travel")],
  ]),
  ["dungeonHeadCloth", cloth(DUNGEON_HEAD, CLOTH)], ["dungeonHead", skin(DUNGEON_HEAD)],
  ...FIRE.slice(3).flatMap((rows, i) => [
    [`fire${i + 4}`, skin(rows)],
    [`fireAutumn${i + 4}`, paint(rows, AUTUMN_FIRE_PAL)],
    [`flare${i + 4}`, paint(FLARE[i + 3], FLARE_PAL)],
  ]),
  ...prizeSprites(),
];

function hex(color) {
  const n = parseInt(color.slice(1), 16);
  return [n >> 16, (n >> 8) & 255, n & 255];
}

// A width x height RGBA image, top row first.
function image(width, height) {
  return { width, height, pixels: new Uint8Array(width * height * 4) };
}

function set(img, x, y, color) {
  if (x < 0 || y < 0 || x >= img.width || y >= img.height || !color) return;
  const [r, g, b] = hex(color);
  const at = (y * img.width + x) * 4;
  img.pixels.set([r, g, b, 255], at);
}

// 32-bit uncompressed TGA, bottom-left origin, as BFF's icon is.
function tga(img) {
  const header = Buffer.alloc(18);
  header[2] = 2;
  header.writeUInt16LE(img.width, 12);
  header.writeUInt16LE(img.height, 14);
  header[16] = 32;
  header[17] = 8;
  const body = Buffer.alloc(img.width * img.height * 4);
  for (let y = 0; y < img.height; y++) {
    const row = img.height - 1 - y;
    for (let x = 0; x < img.width; x++) {
      const from = (y * img.width + x) * 4, to = (row * img.width + x) * 4;
      body[to] = img.pixels[from + 2];
      body[to + 1] = img.pixels[from + 1];
      body[to + 2] = img.pixels[from];
      body[to + 3] = img.pixels[from + 3];
    }
  }
  return Buffer.concat([header, body]);
}

// Packs the sprites in rows across a 128-wide sheet, each cell with a
// 1-pixel gutter on every side.
function sheet() {
  const width = 128;
  const placed = [];
  let x = 0, y = 0, rowHeight = 0;
  for (const [name, grid] of SPRITES) {
    const w = grid[0].length, h = grid.length;
    if (grid.some((row) => row.length !== w)) throw new Error(`Uneven sprite rows: ${name}`);
    if (x + w + 2 > width) {
      x = 0;
      y += rowHeight;
      rowHeight = 0;
    }
    placed.push({ name, grid, x: x + 1, y: y + 1, w, h });
    x += w + 2;
    rowHeight = Math.max(rowHeight, h + 2);
  }
  let height = 1;
  while (height < y + rowHeight) height *= 2;
  const img = image(width, height);
  for (const sprite of placed) {
    sprite.grid.forEach((row, j) => row.forEach((color, i) => set(img, sprite.x + i, sprite.y + j, color)));
  }
  return { img, placed };
}

// The prototype's backdrop at 384 x 52, drawn into a 512 x 64 file with
// its bottom on the file's and its centre on column 256, where the fire is.
const BACK_W = 384, BACK_H = 52, FILE_W = 512, FILE_H = 64;
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]].map((r) => r.map((v) => (v + 0.5) / 16));
const rnd = (s) => { const x = Math.sin(s * 127.1) * 43758.5453; return x - Math.floor(x); };
// The backdrops by night and by day (docs/design/camp.md, Day and night;
// chosen in #267 from prototypes/camp-day-night.html on the
// prototype/267-day-night branch). Night is the sky as it always was;
// day is look A, Clear: a blue sky dithered to a pale horizon, a few
// clouds, blue-grey hills with a lit crest, grass, and the fire's glow
// reaching half as far. Each look's snow is winter's ground. UI fills the
// band above the art with the sky's top colour.
const NIGHT = {
  sky: ["#070a1e", "#0a0d26", "#0e1030", "#141335", "#1c1636"], hills: "#0e0f26",
  snow: { ground: SNOW.ground, dusk: SNOW.dusk, far: "#222437" },
};
const DAY = {
  sky: ["#3b62a8", "#4a74b6", "#5c86c2", "#7299cc", "#8fb0d8"], clouds: { c: "#eef0f4", s: "#c4cede" },
  hills: "#6a7f9a", crest: "#7d92aa", pines: "#2f4a3a",
  ground: ["#4f6b3a", "#3e5730"], glow: ["#6a6a34", "#86743a"], glowReach: 0.5,
  snow: { ground: "#d4dae4", dusk: "#b4bece", far: "#9aa6b8" },
};
const CLOUDS = [
  ["....cccc.....", "..ccccccccc..", ".cccccccccccc", "..sssssssss.."],
  ["..ccc...", ".cccccc.", "cccccccc", ".ssssss."],
];
// [x in the 384-wide art, y from its top, shape]; the fire is on x 192.
const CLOUD_SPOTS = [[38, 14, 0], [112, 18, 1], [226, 13, 0], [298, 17, 1], [350, 14, 1], [160, 14, 1]];
const mix = (a, b, t) => "#" + hex(a).map((v, i) => Math.round(v + (hex(b)[i] - v) * t).toString(16).padStart(2, "0")).join("");
// Day pines: a shadow side, a side lit by the sun from the right, a dark
// band under each tier, a lit tip on each tier's right, a trunk, and a
// hazier far tree line along the hills' crest.
function dayTrees(L) {
  const far = mix(L.pines, L.hills, 0.55);
  return { mid: L.pines, deep: mix(L.pines, "#0b0a12", 0.42), lit: mix(L.pines, "#e8f0a0", 0.2),
    tip: mix(L.pines, "#f0f4c0", 0.38), far, farLit: mix(far, L.crest, 0.6), trunk: mix("#3a2518", L.hills, 0.2),
    snowLit: L.snow.ground, snowShade: L.snow.dusk };
}
// Night pines: the old silhouette colour, a darker shadow side and under
// each tier, a faint cool rim of moonlight on the right, the fire's warmth
// on the lower branches facing it (fading out 80 columns away), and a far
// tree line barely lighter than the hills.
const NIGHT_TREES = { mid: "#090a18", deep: "#05060e", lit: "#11142c", tip: "#181c38", far: "#0c0d22", farLit: "#101230",
  trunk: "#120c10", warm: "#2c1b17", snowLit: "#3e4058", snowShade: "#262838" };

// [column, height above the horizon]. The fire sits in the saddle near
// column 192. The slopes on the right catch the light, as the pines do.
const RIDGE = [
  [0, 11], [18, 20], [24, 17], [30, 19], [49, 10], [69, 18], [80, 13], [101, 9], [125, 17],
  [137, 12], [145, 14], [168, 8], [183, 14], [189, 12], [204, 20], [212, 15], [216, 16], [235, 8],
  [259, 18], [270, 12], [278, 15], [299, 8], [327, 17], [359, 10], [374, 17], [384, 12],
];
function drawRidge(put, rect, horizon, night, winter) {
  const rock = night ? "#191b3c" : "#788fb3", face = night ? "#202349" : "#91a7c6";
  const cap = night ? (winter ? "#363a5b" : "#292c50") : (winter ? "#d4deec" : "#b9cbe0");
  for (let i = 1; i < RIDGE.length; i++) {
    const [left, start] = RIDGE[i - 1], [right, end] = RIDGE[i];
    for (let x = left; x < right; x++) {
      const dx = x - left;
      const height = Math.round(start + (end - start) * dx / (right - left) + 0.65 * Math.sin(x * 1.6));
      const top = horizon - height;
      rect(x, top, 1, height, rock);
      const edge = start > end ? Math.ceil(dx * 0.8 + 1.8 * Math.sin(dx * 0.68) + rnd(x)) : 0;
      for (let j = 0; j < Math.min(height, edge); j++) {
        if (j < edge - 1 || rnd(x) < 0.55) put(x, top + j, face);
      }
      const snow = height - (winter ? 14 : 17) + Math.floor(rnd(x) * 3) - 1;
      for (let j = 0; j < Math.min(snow, edge + 1); j++) put(x, top + j, cap);
    }
  }
}

function backdrop(look, winter) {
  const night = look === NIGHT, L = look;
  const img = image(FILE_W, FILE_H);
  const ox = (FILE_W - BACK_W) / 2, oy = FILE_H - BACK_H;
  const W = BACK_W, H = BACK_H;
  const put = (x, y, color) => set(img, ox + x, oy + y, color);
  const rect = (x, y, w, h, color) => { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) put(x + i, y + j, color); };
  const cx = W / 2, horizon = H - 13;
  const sky = L.sky;
  // The file's rows above the art carry on the top colour.
  for (let y = 0; y < oy; y++) for (let x = 0; x < FILE_W; x++) set(img, x, y, sky[0]);
  for (let y = 0; y < horizon; y++) for (let x = 0; x < W; x++) {
    const f = (y / horizon) * (sky.length - 1), i = Math.floor(f), d = f - i;
    put(x, y, sky[Math.min(sky.length - 1, i + (d > BAYER[y % 4][x % 4] ? 1 : 0))]);
  }
  if (night) {
    for (let i = 0; i < W * 0.28; i++) {
      const x = Math.floor(rnd(i + 1) * W), y = Math.floor(rnd(i + 50) * (horizon - 8));
      put(x, y, rnd(i + 9) > 0.8 ? "#fff3c4" : rnd(i + 3) > 0.5 ? "#7d7f9e" : "#4a4c6e");
    }
    for (const [dx, dy, w] of [[2, 0, 4], [1, 1, 3], [0, 2, 3], [0, 3, 3], [0, 4, 3], [1, 5, 3], [2, 6, 4]]) {
      rect(Math.floor(W * 0.83) + dx, 4 + dy, w, 1, "#d8d4c4");
    }
  }
  if (L.clouds) {
    for (const [x, y, k] of CLOUD_SPOTS) {
      CLOUDS[k].forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== ".") put(x + i, y + j, L.clouds[ch]); }));
    }
  }
  drawRidge(put, rect, horizon, night, winter);
  const hill = (x) => 6 + Math.round(2.5 * Math.sin(x * 0.05) + 1.6 * Math.sin(x * 0.13 + 1));
  for (let x = 0; x < W; x++) {
    const h = hill(x);
    rect(x, horizon - h, 1, h, L.hills);
    if (L.crest) put(x, horizon - h, L.crest);
  }
  const T = night ? NIGHT_TREES : dayTrees(L);
  const b = (x, y) => BAYER[(y + 64) % 4][(x + 64) % 4];
  for (let x = 2, i = 0; x < W; x += 3 + Math.floor(rnd(i + 300) * 3), i++) {
    const h = 3 + Math.floor(rnd(i + 310) * 4), base = horizon - hill(x) + 2;
    for (let y = 0; y < h; y++) {
      const w = Math.floor((y + 1) * 0.6);
      for (let k = -w; k <= w; k++) put(x + k, base - h + y, k > 0 && b(x + k, y) < 0.6 ? T.farLit : T.far);
    }
  }
  const pine = (x, h, seed) => {
    const top = horizon - h, tier = 4 + Math.floor(rnd(seed) * 2);
    put(x, top - 1, winter ? T.snowLit : T.mid);
    const warmth = T.warm ? Math.max(0, 1 - Math.abs(x - cx) / 80) : 0, toFire = Math.sign(cx - x);
    let aboveL = 0, aboveR = 0;
    for (let y = 0; y < h; y++) {
      const inTier = y % tier, row = top + y;
      const w = Math.floor((inTier + y * 0.55) * 0.62) + 1;
      const wl = w - (inTier === tier - 1 || rnd(seed + y * 1.3) > 0.7 ? 0 : 1);
      const wr = w - (inTier === tier - 1 || rnd(seed + y * 2.1) > 0.75 ? 0 : 1);
      for (let k = -wl; k <= wr; k++) {
        const u = k / Math.max(1, w), d = b(x + k, row);
        let c = T.mid;
        if (u > 0.3 && (u - 0.3) / 0.7 > d * 0.85) c = T.lit;
        else if (u < -0.25 && (-u - 0.25) / 0.75 > d * 0.8) c = T.deep;
        if (inTier <= 1 && y > 2 && Math.abs(k) < w - 1 && !(u > 0.5 && d < 0.4)) c = T.deep;
        if (inTier === tier - 1 && k === wr && w > 1) c = T.tip;
        if (warmth && Math.sign(k) === toFire && Math.abs(u) > 0.45 && y > h * 0.35 && d < warmth * 0.9) c = T.warm;
        const exposed = y === 0 || k < -aboveL || k > aboveR;
        if (winter && exposed && d < 0.8) c = k >= 0 ? T.snowLit : T.snowShade;
        put(x + k, row, c);
      }
      aboveL = wl; aboveR = wr;
      if (inTier === tier - 1 && w > 2 && rnd(seed + y * 3.7) > 0.5) put(x - wl - 1, row + 1, T.deep);
    }
    rect(x, horizon - 1, 1, 3, T.trunk);
  };
  for (let i = 0; i < W / 9; i++) {
    const x = Math.floor(i * 9 + rnd(i + 20) * 7), distance = Math.abs(x - cx);
    if (distance < 15 || (distance < 30 && rnd(i) > 0.55)) continue;
    pine(x, 12 + Math.floor(rnd(i + 70) * (distance < 30 ? 5 : 11)), i * 13.7 + 5);
  }
  const glow = ["#141019", "#201619", "#35231a", "#573518", "#7a4c18"];
  for (let y = horizon; y < H; y++) for (let x = 0; x < W; x++) {
    const dx = (x - cx) / 52, dy = (y - (H - 5)) / 9, d = Math.sqrt(dx * dx + dy * dy), bayer = BAYER[y % 4][x % 4];
    if (night) {
      const v = Math.max(0, 1 - d) * (glow.length - 1), i = Math.floor(v);
      put(x, y, glow[Math.min(glow.length - 1, i + (v - i > bayer ? 1 : 0))]);
      continue;
    }
    const f = (y - horizon) / (H - horizon - 1);
    let c = L.ground[f > bayer ? 1 : 0];
    const g = 1 - d / L.glowReach;
    if (g > 0) {
      const v = g * L.glow.length, i = Math.floor(v), k = i + (v - i > bayer ? 1 : 0);
      if (k > 0) c = L.glow[Math.min(L.glow.length - 1, k - 1)];
    }
    put(x, y, c);
  }
  if (winter) return withSnow(img, L.snow);
  for (let x = 0; x < W; x++) {
    const depth = 1 + Math.round(0.7 * Math.sin(x * 0.18) + 0.5 * Math.sin(x * 0.47) + rnd(x + 91));
    for (let j = 0; j < depth; j++) {
      if (j === depth - 1 && rnd(x + 54) < 0.46) continue;
      put(x, horizon + j, night ? "#0a0a14" : "#33472c");
    }
    if (Math.abs(x - cx) < 28 || rnd(x + 212) >= 0.075) continue;
    const y = horizon + 3 + Math.floor(rnd(x + 18) * 9);
    const blade = night ? "#252032" : "#6b853e";
    put(x, y, blade);
    put(x + 1, y - 1, blade);
    put(x - 1, y - 1, night ? "#1d1927" : "#58763c");
  }
  return img;
}

// Dither the snow into the firelight and vary the depth of the bank at
// the tree line so the far edge never reads as a rail behind the figures.
const HORIZON_ROW = 12;
function withSnow(back, snow) {
  const img = { width: back.width, height: back.height, pixels: Uint8Array.from(back.pixels) };
  const fire = FILE_W / 2;
  const clear = (x, row) => {
    const dx = (x - fire) / 52, dy = (row - 4) / 9;
    return Math.min(1, Math.max(0, (Math.sqrt(dx * dx + dy * dy) - 0.55) / 0.45));
  };
  const lit = (x, y) => img.pixels[(y * img.width + x) * 4 + 3] > 0;
  for (let x = 0; x < img.width; x++) {
    const bayer = (y) => BAYER[y % 4][x % 4];
    const drift = Math.round(1.2 * Math.sin(x * 0.12) + 0.7 * Math.sin(x * 0.32));
    for (let row = 0; row <= HORIZON_ROW; row++) {
      const y = FILE_H - 1 - row;
      if (!lit(x, y) || bayer(y) >= clear(x, row)) continue;
      const edge = HORIZON_ROW - row;
      const bank = edge < 2 + drift * 0.5 || (edge < 4 + drift && bayer(y) < 0.32);
      const shade = bank ? snow.dusk : snow.ground;
      set(img, x, y, edge === 0 && rnd(x) < 0.28 ? snow.far : shade);
    }
  }
  return img;
}

// The Pocket Camp's backdrop: the backdrop's bottom POCKET_H rows round
// the fire, with soft edges so it doesn't sit on the game world as a hard
// rectangle. A rounded shape, solid in the middle and dithered away towards
// its rim. The Pocket Camp grows wider with the Crew online, so the file
// holds one band per width, POCKET_W, POCKET_W + POCKET_STEP and so on up
// to POCKET_MAX_W, top to bottom, each POCKET_BAND rows high with its art
// at the band's bottom and the fire on column POCKET_FILE_W / 2. A wider
// band is the narrowest's ends with a stretch of solid middle between
// them. POCKET_W and the rest are with the fights, which need POCKET_H.
const POCKET_BAND = 36, POCKET_FILE_W = 512, POCKET_FILE_H = 256;
const POCKET_WIDTHS = [];
for (let w = POCKET_W; w <= POCKET_MAX_W; w += POCKET_STEP) POCKET_WIDTHS.push(w);
if (POCKET_WIDTHS.length * POCKET_BAND > POCKET_FILE_H || POCKET_MAX_W > BACK_W) throw new Error("pocket bands don't fit");
function pocketBackdrop(back) {
  const img = image(POCKET_FILE_W, POCKET_FILE_H);
  // How round the ends are (2 is an ellipse, higher is squarer), how much
  // of the way in from an end the fade takes (of the narrowest's half
  // width), the row its middle is on, and how far out the bottom row
  // counts: the ground under the figures stays mostly solid.
  const round = 4, fade = 0.22, middle = 20, bottom = 0.86, half = POCKET_W / 2;
  POCKET_WIDTHS.forEach((width, band) => {
    const fromX = FILE_W / 2 - width / 2, fromY = FILE_H - POCKET_H;
    const toX = POCKET_FILE_W / 2 - width / 2, toY = (band + 1) * POCKET_BAND - POCKET_H;
    for (let j = 0; j < POCKET_H; j++) for (let i = 0; i < width; i++) {
      const end = Math.min(i + 0.5, width - i - 0.5);
      const u = Math.max(0, 1 - end / half), y = j + 0.5;
      const v = y < middle ? (middle - y) / middle : (y - middle) / (POCKET_H - middle) * bottom;
      const d = Math.pow(Math.pow(u, round) + Math.pow(v, round), 1 / round);
      if ((1 - d) / fade <= BAYER[j % 4][i % 4]) continue;
      const from = ((fromY + j) * back.width + fromX + i) * 4, to = ((toY + j) * img.width + toX + i) * 4;
      img.pixels.set(back.pixels.subarray(from, from + 4), to);
    }
  });
  return img;
}

// The fire's light on the panel under the band (docs/design/camp.md,
// Firelight): the fire's orange, strongest at the middle of the top edge,
// where the fire is, and fading out in a half ellipse. Smooth, not
// dithered: it's light falling on the window, not art. UI draws it added
// to what's under it, at a low alpha.
const LIGHT_W = 256, LIGHT_H = 128, LIGHT_FALLOFF = 1.6;
function light() {
  const img = image(LIGHT_W, LIGHT_H);
  const [r, g, b] = hex(PAL.O);
  for (let y = 0; y < LIGHT_H; y++) for (let x = 0; x < LIGHT_W; x++) {
    const u = (x + 0.5) / (LIGHT_W / 2) - 1, v = (y + 0.5) / LIGHT_H;
    const d = Math.min(1, Math.hypot(u, v));
    img.pixels.set([r, g, b, Math.round(255 * Math.pow(1 - d, LIGHT_FALLOFF))], (y * LIGHT_W + x) * 4);
  }
  return img;
}

// The Dungeons tab's dithered bar fills, in the Camp's pixel language:
// white, tiled and tinted. Dither50 is a checker (a bar ahead of you),
// Dither25 one pixel in four on staggered rows (one you've outlevelled). A texel is one art
// pixel; the tab tiles them at the Camp's art unit.
const DITHER = 8;
function dither(on) {
  const img = image(DITHER, DITHER);
  for (let y = 0; y < DITHER; y++)
    for (let x = 0; x < DITHER; x++)
      if (on(x, y)) img.pixels.set([255, 255, 255, 255], (y * DITHER + x) * 4);
  return img;
}

// An 8 x 8 tile the game repeats.
function tile(colorAt) {
  const img = image(8, 8);
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) set(img, x, y, colorAt(x, y));
  return img;
}

function blend(img, x, y, [r, g, b, a]) {
  img.pixels.set([r, g, b, Math.round(a * 255)], (y * img.width + x) * 4);
}

// The empty states' vignettes (DESIGN.md, Empty states; chosen in #239):
// one small scene per empty tab, and the alone state's. Every one is the
// same VIGNETTE_W x VIGNETTE_H, its subject inside a ~24 x 14 box standing
// on one ground line (VIGNETTE_BASE), outlined like the Pocket Camp's tools
// (light sources, fire and moon, aren't), lit from the left, on a dithered
// patch of ground: cool everywhere, warm only under a fire. Each is a list
// of frames and how many ticks of the band's 6 a second each holds; one
// frame is still. Packed into Media/EmptyStates.tga.
const VIGNETTE_W = 40, VIGNETTE_H = 22, VIGNETTE_BASE = 19;
// The ground's tones, on top of PAL: v w x a firelit glow, g h a cool
// unlit ground. The outline (K) and both grounds sit at 1.3:1 or more on
// the window's darkest (#0e0d14, #439), the ground a step lighter than the
// outline so outlines still read on it.
const VIGNETTE_PAL = { ...PAL, K: "#2c2836", v: "#3a281e", w: "#4a321f", x: "#62401e", g: "#34303f", h: "#3a3646" };
const COOL = ["h", "g"], WARM = ["x", "w", "v"];

// A small painter: everything ends as row strings.
function canvas(w, h) {
  const px = Array.from({ length: h }, () => Array(w).fill("."));
  const c = {
    set(x, y, ch) {
      x = Math.round(x); y = Math.round(y);
      if (x >= 0 && y >= 0 && x < w && y < h && ch && ch !== ".") px[y][x] = ch;
      return c;
    },
    stamp(rows, x, y) { rows.forEach((r, j) => [...r].forEach((ch, i) => c.set(x + i, y + j, ch))); return c; },
    line(x0, y0, x1, y1, ch) {
      const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
      for (let k = 0; k <= n; k++) c.set(x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n, ch);
      return c;
    },
    // A patch of ground: an ellipse, dithered from the first tone (middle)
    // to the last (edge).
    ground(cx, cy, rx, ry, tones) {
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
        const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, d = Math.sqrt(dx * dx + dy * dy);
        if (d > 1) continue;
        const v = (1 - d) * tones.length, i = Math.floor(v), f = v - i;
        const k = Math.min(tones.length - 1, i + (f > BAYER[y % 4][x % 4] ? 1 : 0));
        if (k <= 0 && d > 0.92 && BAYER[y % 4][x % 4] > 0.5) continue;
        c.set(x, y, tones[tones.length - 1 - Math.min(tones.length - 1, k)]);
      }
      return c;
    },
    rows() { return px.map((r) => r.join("")); },
  };
  return c;
}
// Every scene has a small warm pool of firelight under its subject, as
// #239 meant the empty states to be warm; a fire's own scene is warm all
// over.
const POOL = ["w", "v"];
const scene = (tones, cx = 20, rx = 15) => {
  const c = canvas(VIGNETTE_W, VIGNETTE_H).ground(cx, VIGNETTE_BASE + 0.6, rx, 2.6, tones);
  return tones === COOL ? c.ground(cx, VIGNETTE_BASE + 0.6, rx * 0.5, 1.8, POOL) : c;
};
// An outlined sprite standing on the ground line, centred on cx; drop
// sinks it that many rows.
// The row a sprite's top lands on when its bottom row (its outline) sits
// just under the ground line; drop sinks it that many rows.
const groundTop = (rows, drop = 0) => VIGNETTE_BASE + 1 + drop - rows.length + 1;
const stand = (c, rows, cx, drop = 0) => c.stamp(rows, Math.round(cx - rows[0].length / 2), groundTop(rows, drop));
const STONE = outlined([".ZT.", "ZTTt", "Tttt"]);
const STONE_S = outlined(["ZT", "Tt"]);
const EMBER_HEAP = [
  ["....R..O....", "..RROGOGRR..", ".ROOGYGOOOR.", "RROGOOGORORR"],
  ["......R.....", "..RRGOOORR..", ".ROGOGYGOOR.", "RROOGOOGORRR"],
  [".....O..R...", "..RROOGORR..", ".ROOGOGYOOR.", "RRGOOGOORORR"],
];

const VIGNETTES = {
  // The Feed: a fire burned down, charred logs with their cracks still
  // glowing in a ring of stones, one thread of smoke going up.
  feed() {
    const charred = outlined(["..Ha.......aB..", ".aBRBb...bBRHB.", "HBbBbbRbbBbBbBb", ".bbbBbbRbbbBbb."]);
    const frames = [0, 1, 2, 3, 4, 5].map((f) => {
      const c = scene(WARM, 20, 18);
      stand(c, STONE, 8); stand(c, STONE, 32); stand(c, STONE_S, 11, 1); stand(c, STONE_S, 29, 1);
      stand(c, STONE, 3); stand(c, STONE, 37);
      stand(c, charred, 20);
      c.stamp(EMBER_HEAP[f % 3], 14, 13);
      // A pixel on every row so it reads as a line, swaying more as it
      // rises, thinning out at the top.
      for (let y = 12; y >= 2; y--) {
        const k = 12 - y, x = 20 + Math.round(Math.sin(k * 0.55 - f * Math.PI / 3) * (0.3 + k * 0.16));
        if (y <= 4 && (y + f) % 2) continue;
        c.set(x, y, k < 3 ? "Z" : k < 7 ? "T" : "t");
      }
      if (f < 4) c.set(22 + Math.floor(f / 2), 12 - f, ["G", "O", "R", "R"][f]);
      return c.rows();
    });
    return { frames, hold: 1 };
  },
  // Trophies: a wooden stand with the Pocket Camp's cup missing from it,
  // only its outline in dim brass where it will stand.
  trophies() {
    const stand_ = outlined([
      "AAAAaaaAAAAAAAaaaAAa", "aZaaHHaaaaaaHHaaZaHH", ".aHB............BaB.", ".Aa..............aB.",
      ".AaHHHHaaaaaaHHHHaB.", ".Aa..............aB.", ".aB..............HB.",
    ]);
    const ghost = TROPHY_CUP.map((r) => [...r].map((ch) => (ch === "K" ? "a" : ".")).join(""));
    const c = scene(COOL);
    stand(c, stand_, 20);
    c.stamp(ghost, 14, 12 - ghost.length + 2);
    return { frames: [c.rows()], hold: 1 };
  },
  // Play times: an hourglass under a crescent moon, the top bulb still
  // full, a grain falling, a small pile below.
  playTimes() {
    const glass = (grain) => outlined([
      "AAAAAaaaAAAAa", "aZaaHHHHHaaTa", ".Z.NYGGGGf.t.", ".T.FGGGOOf.t.", ".Z..NOOOf..t.", ".T...FGf...t.", ".T....O....t.",
      grain === 0 ? ".Z...FGf...t." : ".Z...F.f...t.", grain === 1 ? ".Z..F.G.f..t." : ".Z..F...f..t.",
      ".T.N..G..f.t.", ".Z.F.GGO.f.t.", "aZAAAAAAAAaTa", "aaHHHaaHHHHHB",
    ]);
    const moon = [".NNN.", "NNW..", "NW...", "NW...", "NNW..", ".NNN."];
    const frames = [0, 1, 2].map((grain) => {
      const c = scene(COOL);
      c.stamp(moon, 7, 3);
      stand(c, glass(grain), 20);
      c.set(31, 4, "Z").set(28, 1, "t").set(34, 9, grain === 0 ? "W" : "Z");
      return c.rows();
    });
    return { frames, hold: 2 };
  },
  // Spare Items: the Pocket Camp's crate, emptied: open, dark inside, its
  // lid leaning against its side.
  spares() {
    const crate = outlined([
      ".AAaaaaaaaaaa.", "AbbbbbbbbbbbbH", "abBBbbbbbbbBbH", "AAAAaaaaAAAAAa",
      "AZHHaaAZaaHHaT", "AaHaHHAAHaHBaH", "AaBBHBAaBBHBaB", "aZaaaaaZaaaaaT",
    ]);
    const lid = outlined(["AAa....", "AZaB...", ".AaH...", ".AaHB..", "..AaB..", "..AaHB.", "...AaB.", "...AZaB", "....aaB"]);
    const c = scene(COOL);
    stand(c, crate, 18);
    c.stamp(lid, 24, groundTop(lid));
    return { frames: [c.rows()], hold: 1 };
  },
  // Professions: an anvil on a stump, a hammer propped by it. Cold:
  // nobody's working it.
  professions() {
    const raw = canvas(16, 12).stamp([
      "....NNNNZZZZZZZT", "NZZZZZZZZZTTTTTt", "..ZTTTTTTTTTTttt", "....tTTTttttttt.",
      ".......ZTtt.....", ".......TTtt.....", ".....ZZTTTTTt...", "....Tttttttttt..",
    ], 0, 0).stamp([".AAAaaaAAAaaaaH.", "aHHBbHHBHHBbBBBb", "HBbHBHBbBBbBbBbb", ".bbbbbbbbbbbbbb."], 0, 8);
    const c = scene(COOL, 20, 12);
    stand(c, outlined(raw.rows()), 18);
    stand(c, HAMMER, 30);
    return { frames: [c.rows()], hold: 1 };
  },
  // Catches: a rod propped on a forked stick on the bank, its line down to
  // a bobber in a pond that fades out at its edges, a ring spreading.
  catches() {
    const rod = canvas(VIGNETTE_W, VIGNETTE_H);
    rod.line(2, 18, 24, 6, "a").line(13, 12, 24, 6, "A");
    rod.line(2, 18, 6, 16, "H").set(6, 16, "Z").set(7, 17, "T").set(8, 17, "Z");
    rod.line(9, 19, 9, 16, "a").set(8, 15, "a").set(10, 15, "a");
    const rodRows = outlined(rod.rows()).slice(1, VIGNETTE_H + 1).map((r) => r.slice(1, VIGNETTE_W + 1));
    const frames = [0, 1, 2].map((r) => {
      const c = scene(COOL, 18, 17);
      c.ground(27, VIGNETTE_BASE + 0.2, 12, 2.4, ["f", "f", "h"]);
      [[22, 18], [31, 19], [26, 20]].forEach(([x, y], i) => c.set(x + ((r + i) % 3) - 1, y, "F"));
      c.line(15, 19, 15, 16, "A").line(17, 19, 17, 17, "a").line(37, 19, 37, 17, "a");
      c.stamp(rodRows, 0, 0);
      const bob = r === 2 ? 1 : 0;
      c.line(24, 6, 28, 17 + bob, "Z");
      c.set(28, 17 + bob, "R").set(28, 16 + bob, "W");
      const rim = r === 0 ? "N" : "F";
      c.set(28 - 2 - r, 18, rim).set(28 + 2 + r, 18, rim);
      if (r === 1) c.line(27, 19, 29, 19, "F");
      return c.rows();
    });
    return { frames, hold: 2 };
  },
  // Quests' Flagged tab: a notice board, its pins bare but for one torn
  // scrap that stirs. A small bird sits on the roof, hops along it to the
  // right in steps, pecking at each stop, flies off to the right and lands
  // back at the left end. It only ever moves forward, the way it faces.
  flagged() {
    const face = (stir) => [
      "bbbbbbbbbbbb", "HHZBHHBBHZBB", "BBBBbBBB" + (stir ? "NN" : "NW") + "BB",
      "HHBBZBHB" + (stir ? "BN" : "NB") + "BB", "BBBbBBbBBBbb",
    ];
    const board = (stir) => outlined([
      "AAAAAaaAAAAaaAAAAa", "aZaaHHaaaaaaHHaaTH",
      ...face(stir).map((r) => ".Aa" + r + "aH."), ...Array(2).fill(".aH............HB."),
    ]);
    const bird = {
      sit: ["..ZZ.", "TTtKO", ".tZN.", "..a.."],
      peck: [".....", "TZt..", ".tNZK", "..a.O"],
      fly: ["Z..Z.", ".TtKO", ".tN..", "....."],
      glide: ["...Z.", "TTtKO", "..NT.", "...t."],
    };
    // Its feet stand on the roof's outline, so its own bottom outline goes.
    const roof = groundTop(board(false));
    const path = [];
    [11, 15, 19, 23].forEach((x, i) => {
      if (i > 0) path.push(["sit", x - 2, 1]);
      path.push(["sit", x, 0], ["sit", x, 0], ["peck", x, 0], ["sit", x, 0]);
    });
    path.push(["fly", 27, 2], ["glide", 30, 5], ["fly", 33, 8], null, null, null, null, null, null, ["fly", 5, 5], ["glide", 8, 2]);
    const frames = path.map((step, i) => {
      const c = scene(COOL, 20, 14);
      stand(c, board(i % 9 === 6), 20);
      stand(c, STONE, 5); stand(c, STONE_S, 33, 1); stand(c, outlined(["t"]), 37, 1);
      if (step) {
        const [pose, x, lift] = step, rows = outlined(bird[pose]).slice(0, -1);
        c.stamp(rows, x, roof + 1 - rows.length - lift);
      }
      return c.rows();
    });
    return { frames, hold: 3 };
  },
  // The alone state: a log by the fire with nobody on it.
  alone() {
    const log = outlined([".BBBBBBBBBBBBBAAa.", "BBBbBBBBBbBBBAaaAa", "BbBBBBBbBBBBBAaAaA", ".bbbbbbbbbbbbbaaa."]);
    const frames = FIRE.map((flame, f) => {
      const c = scene(WARM, 16, 18);
      c.stamp(LOGS, 4, 17).stamp(flame, 6, 6);
      stand(c, log, 30); stand(c, STONE_S, 2, 1); stand(c, STONE_S, 20, 1);
      c.set(11 + Math.floor(f / 2), 5 - f, f < 2 ? "G" : f < 4 ? "O" : "R");
      return c.rows();
    });
    return { frames, hold: 1 };
  },
};

// Packs every vignette's frames in rows across a 256-wide file, each cell
// with a 1-pixel gutter on every side. A frame drawn before, in this
// vignette or another, isn't drawn again: its cell points at the first.
const VIGNETTE_FILE_W = 256;
function vignetteSheet() {
  const cellW = VIGNETTE_W + 2, cellH = VIGNETTE_H + 2, across = Math.floor(VIGNETTE_FILE_W / cellW);
  const art = [], drawn = new Map();
  let n = 0;
  for (const [name, make] of Object.entries(VIGNETTES)) {
    const { frames, hold } = make();
    const cells = frames.map((rows) => {
      const key = rows.join("\n");
      if (drawn.has(key)) return { ...drawn.get(key), drawnBefore: true };
      const x = (n % across) * cellW + 1, y = Math.floor(n / across) * cellH + 1;
      n++;
      drawn.set(key, { rows, x, y });
      return { rows, x, y };
    });
    art.push({ name, hold, cells });
  }
  let height = 1;
  while (height < Math.ceil(n / across) * cellH) height *= 2;
  const img = image(VIGNETTE_FILE_W, height);
  for (const { cells } of art) for (const { rows, x, y, drawnBefore } of cells) {
    if (drawnBefore) continue;
    rows.forEach((row, j) => [...row].forEach((ch, i) => set(img, x + i, y + j, VIGNETTE_PAL[ch])));
  }
  return { img, art };
}

// The Feed's glyphs (DESIGN.md, Feed picture): one small outlined pixel
// mark per kind of news, and one per Reaction, in the Camp's palette, so the
// Feed reads as part of the scene above it rather than a row of spell icons.
// A kind's mark fills at most 9 x 9 (11 x 11 outlined), a Reaction's 7 x 7.
// Rare finds keep the item's own icon. Packed into Media/FeedGlyphs.tga.
const GLYPH_PAL = { ...PAL, l: "#3fa84a", n: "#b9b3a0", V: "#c799ff", p: "#c97a9a" };
const GLYPHS = {
  ding: ["....L....", "...LLl...", "..LLLLl..", ".LLLLLLl.", "LLLLLLLLl", "..LLLLl..", "..LLLLl..", "..LLLLl..", "..LLLLl.."],
  maxLevel: ["....W....", "....Y....", "...GYG...", "GGGYYYGGO", ".GYYYYYO.", "..GYYYO..", "..GYOYO..", ".GO...GO.", ".O.....O."],
  death: ["..NNNNN..", ".NNNNNNn.", "NNNNNNNNn", "NKKNNNKKn", "NKKNNNKKn", "NNNNKNNNn", ".nNNNNNn.", "..NnNnN..", "..n.n.n.."],
  newCharacter: [".......G.", "..FFF.GYG", ".FFFFf.G.", ".FhHhf...", ".SKSKs...", ".fSSSf...", "..FGf....", ".FFGFf...", "FFFFFFf.."],
  joined: [".FF...GG.", "FFFf.GGGO", "FhHf.GhHO", "FSSf.GSSO", ".fs...sO.", "FFFf.GGGO", "FFFFfGGGO", "FFFFfGGGO"],
  left: ["...ZZZ...", "..ZZZZZ..", "..ZZZSS..", "..ZZSSs..", ".AaZZZZ..", ".AAZZZZZ.", ".aAZZZT..", "...Z..Z..", "..Z....Z."],
  goal: ["GYYYYYYYO", "GYWYYYYYO", "OGYYYYYOO", ".GYYYYYO.", "..GYYYO..", "...GYO...", "....O....", "...GGO...", "..OOOOO.."],
  spare: ["..AA.AA..", "..AAAAA..", "...AAA...", "..RRRRR..", "..AAAAa..", ".AWAAAAa.", "AAAAAAAAa", "AAAAAAAAa", ".aaaaaaa."],
  given: ["NNNNNNNNn", "NnNNNNNnn", "NNnNNNnNn", "NNNnVnNNn", "NNNNVNNNn", "nnnnnnnnn"],
  profession: [".NNN.NNN.", "NNnNaNnNN", "NNNNaNNNN", "NNnNaNnNN", "NNNNaNNNN", "aaaaaaaaa", "...aaa..."],
  professionMaxed: ["....W....", "...GYG...", "....G....", ".NNN.NNN.", "NNnNaNnNN", "NNNNaNNNN", "NNnNaNnNN", "aaaaaaaaa", "...aaa..."],
  cheer: ["......P..F.", "...Y....O..", "....R...Y..", "...GGR....P", "...GGGR...O", "..RGGGGR..Y", "..GRRGGGR..", ".GGGGRRGGR.", ".RRGGGG....", ".GRR.......", "G.........."],
  respects: ["..PP.PP..", ".PPPpPPP.", "..pPYPp..", ".PPPpPPP.", "..PP.PP..", "....L....", ".LL.L....", "..LLL....", "....L...."],
  welcome: ["...Z....S....", "..Z...S.S.S..", "..Z..S.S.S...", ".....S.S.S.S.", ".S..S.S.S.S..", ".S..SsSsSsS..", ".SS.SSSSSSS..", "..SSSSSSSSs.Z", "...SSSSSSs..Z", "....SSSSs..Z.", ".....sss....."],
  welcomeHand: ["........S....", "......S.S.S..", ".....S.S.S...", ".....S.S.S.S.", ".S..S.S.S.S..", ".S..SsSsSsS..", ".SS.SSSSSSS..", "..SSSSSSSSs..", "...SSSSSSs...", "....SSSSs....", ".....sss....."],
  welcomeMarksLeft: ["...Z.........", "..Z..........", "..Z..........", ".............", ".............", ".............", ".............", ".............", ".............", ".............", "............."],
  welcomeMarksRight: [".............", ".............", ".............", ".............", ".............", ".............", ".............", "............Z", "............Z", "...........Z.", "............."],
  // The Crew card (docs/design/crew-card.md, Icons): a finished card, then one mark per type of mission.
  patch: ["RRRAAAFFF", "RrRAaAFfF", "RRRAAAFFF", "LLLGGGVVV", "LlLGWGVVV", "LLLGGGVVV", "FFFRRRAAA", "FfFRrRAaA", "FFFRRRAAA"],
  levelUp: ["....G....", "...GGG...", "..GGOGG..", ".GGO.OGG.", "GGO.G.OGG", "GO.GGG.OG", "..GGOGG..", ".GGO.OGG.", "GGO...OGG"],
  turnIn: ["..GGGGG..", ".GYYGGGO.", ".GGO.GGO.", ".OO..GGO.", "....GGO..", "...GGO...", "...GGO...", ".........", "...GGO..."],
  quest: ["AAAAAAAAA", "aNNNRNNNa", ".NNNRNNN.", ".NNNRNNN.", ".NNNRNNN.", ".NNNNNNN.", ".NNNRNNN.", "aNNNNNNNa", "AAAAAAAAA"],
  boot: [".NNNNN...", ".HHHHA...", ".HHHHA...", ".HHHHA...", ".HHHHHA..", ".HHHHHHHA", ".HHHHHHHH", ".BBBBBBBB", ".BBB....."],
  gryphon: ["A..NNN..A", "AA.NNKGAA", "AAANNNAAA", "AAAHHHAAA", "aAAHHHAAa", ".aAHHHAa.", "..aHHHa..", "...HHH...", "..N.N.N.."],
  hearth: ["..NNNNN..", ".NfffffN.", "NNfNNNfNn", "NNfNfNfNn", "NNfNfffNn", "NNfNNNNNn", ".NfffffNn", ".nNNNNNn.", "..nnnnn.."],
  legacy: ["FF.....FF", "fFF...FFf", ".fFF.FFf.", "..fFFFf..", "...GGG...", "..GWYGO..", "..GYGGO..", "..GGGOO..", "...OOO..."],
  banner: ["aaaaaaaaa", ".FFFFFFf.", ".FFFGFFf.", ".FFGGGFf.", ".FGGWGGf.", ".FFGGGFf.", ".FFFGFFf.", ".FFF.FFf.", ".FF...Ff."],
  gavel: ["....AA...", "...AAAa..", "..AAAa...", ".AAAaA...", "AAAa.AA..", ".Aa...AA.", ".......AA", ".........", "AAAAA...."],
  door: ["...NNN...", ".ZZNNNZZ.", "ZZfffffTT", "ZffFFFffT", "ZfFKKKFfT", "ZfFKKKFfT", "ZfFKKKFfT", "ZfFKKKFfT", "ZfFKKKFfT"],
  boss: ["N.......N", "NN.....NN", "NNNNNNNNN", ".NNNNNNn.", ".KKNNNKK.", ".NRRNRRn.", ".NNNKNNn.", "..NKNKn..", "..N.N.n.."],
  wolf: ["Z.......Z", "ZZ.....ZZ", "ZTZZZZZTZ", "ZZZZZZZZZ", "ZGKZZZKGZ", ".ZZZNZZZ.", ".TZNNNZT.", "..TNKNT..", "...NNN..."],
  elite: ["..LLLLL..", ".LLLLLLL.", "LLLLlLLLL", "LKKLLLKKL", ".LRKlKRL.", ".WLlllLW.", ".WKKKKKW.", ".lWlllWl.", "..lllll.."],
  sword: [".......NN", "......NNn", ".....NNn.", "....NNn..", "A..NNn...", "AANNn....", ".AAA.....", ".BAAA....", "BB......."],
  shield: ["ZZZZZZZZZ", "ZNNNNNNNT", "ZNRRNRRNT", "ZNRRRRRNT", "ZNRRRRRNT", ".ZNRRRNT.", ".ZNNRNNT.", "..ZNNNT..", "...TTT..."],
  potion: ["...AAA...", "...ZZZ...", "...ZNZ...", "..ZRRRZ..", ".ZRRRRRZ.", ".ZRWRRRZ.", ".ZRRRRrZ.", ".ZRRRrrZ.", "..ZZZZZ.."],
  flag: ["A........", "aRRRR....", "aRRRRRRRR", "aRRWWRRRr", "aRRWWRRr.", "aRRRRRRRR", "a....rrrr", "a........", "a........"],
  helmet: ["...RRR...", "..RRRRR..", ".ZZZRZZT.", "ZNZZZZZTT", "ZNZZZZZTT", "ZKKKZKKKT", "ZZZKZKZTT", ".ZZK.KTT.", ".ZZ...TT."],
  duel: ["N.......N", "NN.....NN", ".Nn...NN.", "..Nn.NN..", "...NNn...", "A..NNn..A", ".AN...nA.", ".BAA.AAB.", "BB.....BB"],
  pot: ["..Z...Z..", "...Z...Z.", "..Z...Z..", "TAAAAAAAT", "tTTTTTTTt", ".TZTTTTt.", ".TTTTTTt.", "..Ttttt..", ".RO.RO.R."],
  fish: ["...ff....", "..FFFFf.f", ".FFFFFFFf", "FKFFFFFFf", "FFFFfFFFf", ".NNNNNF.f", "..NN....."],
  hook: ["......RR.", "......ZZ.", "......ZT.", ".N....ZT.", ".NN...ZT.", ".NNN..ZT.", ".N....ZT.", ".ZZ..ZZT.", "..ZZZZT.."],
  leaf: ["...L.....", "..LLl..P.", "..LlL.PYP", "L.Ll...P.", "LLLl..l..", ".LLL.ll..", "..Lll....", "...l.....", "...l....."],
  scroll: [".AAAAAAA.", "ANNNNNNNA", ".NttttNN.", ".NNNNNNN.", ".NtttNNN.", ".NNNNFFN.", ".NttNFfN.", "ANNNNfNNA", ".AAAAAAA."],
  bandage: [".....NNN.", "....NtNtN", "...NNNNtN", "..NNRNNNN", ".NNRRRNN.", "NNNNRNN..", "NtNNNN...", "NtNtN....", ".NNN....."],
  elixir: ["...A...", "..ZZZ..", "..ZNZ..", "..ZLZ..", ".ZLLLZ.", ".ZWLLZ.", ".ZLLLZ.", ".ZLLlZ.", ".ZZZZZ."],
  hat: ["....VV...", "...VVVV..", "...VVV.V.", "..VVVVV..", "..VVYVV..", ".VVVVVVV.", ".GGGGGGO.", "VVVVVVVVV"],
  campfire: ["....O....", "...OO....", "..OOGO...", "..OGGOO..", ".OGYYGO..", ".OGYWYGO.", "..OGYGO..", "BBaBBBaBB", ".BB...BB."],
  bed: [".....FFFF", ".......F.", "B.....F..", "B....FFFF", "BNN......", "BNNRRRRRB", "BRRRRRRRB", "BBBBBBBBB", "B.......B"],
  mug: [".NN.NNN..", "NNNNNNNN.", "ANNANNA..", "AGGAGGAAA", "AGGAGGA.A", "AGGAGGA.A", "AGGAGGAAA", "AGGAGGA..", "aaaaaaa.."],
  heart: [".RR...RR.", "RPPR.RRRR", "RPRRRRRRR", "RRRRRRRRr", ".RRRRRRr.", "..RRRRr..", "...RRr...", "....r...."],
  sweat: ["..GGGGG.F", ".GGGGGGFF", "GGGGGGGFF", "GKKKGKKKO", "GGGGGGGGO", "GGGGGGGGO", "GGKKKKKGO", ".GGGGGGO.", "..OOOOO.."],
  notes: ["..GGGGGGG", "..GGGGGGG", "..G.....G", "..G.....G", "..G...GGG", "..G...GGG", "GGG......", "GGG......"],
  laugh: ["..GGGGG..", ".GGGGGGG.", "GGKGGGKGG", "GKGKGKGKG", "GGGGGGGGO", "GKKKKKKKO", "GGKRRRKGO", ".GGKKKGO.", "..OOOOO.."],
  wave: ["..S.S.S..", "..S.S.S.S", "..S.S.S.S", "..SSSSSSS", "S.SSSSSSS", "SSSSSSSSs", ".SSSSSSs.", "..SSSSs..", "...sss..."],
  rabbit: ["..N..N...", "..NP.NP..", "..NP.NP..", "..NNNNN..", ".NKNNKNn.", ".NNPPNNn.", "..NNNNn..", ".NNNNNNn.", ".NNNNNnn."],
  meal: ["....AAAA.", "...AAAAAA", "..AAWAAAa", "..AAAAAAa", "..AAAAAa.", "...AAaa..", "..NNaa...", "NNN......", ".NN......"],
  fall: ["LLL..G...", "ZT...G...", "Zt...G...", "ZT.G.G.G.", "Zt.GGGGG.", "ZT..GGG..", "Zt...G...", "ZT.......", "Zt......."],
  drown: ["..S.S.S..", "..S.S.S..", "S.SSSSS..", "SSSSSSs..", "..SSSs...", "FF.SSs.FF", "FFFFFFFFF", "fFFfffFFf", "fffffffff"],
  dragon: ["N...N....", "NN.NN....", ".VVVVV...", "VVVGKVVVV", "VVVVVVVKV", "VV.N..N..", "VV...ROGG", "VVV.N..RR", "VVVVV...."],
  firelord: ["...R..R..", "R..RR.RR.", "RR.ROORR.", "RRROOOORR", "RKKOGGKKR", "RKKKGKKKR", "RRGOYOGRR", ".ROKKKOR.", "..RRRRR.."],
  tiger: ["OO.....OO", "OKOOKOOKO", "OOOKKKOOO", "KOOOKOOOK", "OOLOOOLOO", "KOONNNOOK", ".ONNKNNO.", "..NNNNN..", "..N...N.."],
  barrow: ["...lLLl..", "..LLLLLL.", ".LLlLLlLL", "LLAAAAALL", "LAaKKKaAL", "AaKKKKKaA", "AaKKVKKaA", "AaKVVVKaA", "aaKVVVKaa"],
  tick: [".......L.", "......LLl", ".L...LLl.", "LLL.LLl..", ".LLLLl...", "..LLl....", "...l....."],
  tree: ["...LLL...", ".LLLLLLL.", "LLLlLLLLl", "LLLLLLlLL", ".lLLBLLl.", "...lBl...", "....B....", "...BBb...", "..BB.Bb.."],
};
const GLYPH_FILE_W = 128;
function glyphSheet() {
  const placed = [];
  let x = 0, y = 0, rowHeight = 0;
  for (const [name, fill] of Object.entries(GLYPHS)) {
    const rows = outlined(fill);
    const w = rows[0].length, h = rows.length;
    if (x + w + 2 > GLYPH_FILE_W) {
      x = 0;
      y += rowHeight;
      rowHeight = 0;
    }
    placed.push({ name, rows, x: x + 1, y: y + 1, w, h });
    x += w + 2;
    rowHeight = Math.max(rowHeight, h + 2);
  }
  let height = 1;
  while (height < y + rowHeight) height *= 2;
  const img = image(GLYPH_FILE_W, height);
  for (const g of placed) g.rows.forEach((row, j) => [...row].forEach((ch, i) => set(img, g.x + i, g.y + j, GLYPH_PAL[ch])));
  return { img, placed };
}

// The Crew card's cloth (docs/design/crew-card.md): one 8 x 8 weave per group of
// missions, grey so the addon tints it by class; the fire, the epic's gold, and the
// plain linen keep their own colours. Then the quilt: the light on a patch's puffy
// squares, the two calicos where patches will go, and this week's needle.
const WEAVES = {
  adventure: ["00011222", "00112220", "01122200", "11222001", "12220011", "22200112", "22001122", "20011222"],
  danger: ["01111110", "10122101", "11011011", "12100121", "12100121", "11011011", "10122101", "01111110"],
  craft: ["22200222", "22011022", "20111102", "01122110", "01122110", "20111102", "22011022", "22200222"],
  camp: ["22222222", "20022002", "01100110", "01111110", "01111110", "20111102", "22011022", "22200222"],
  silly: ["12100121", "21011012", "10011001", "01111110", "01011010", "10100101", "21000012", "12111121"],
  epic: ["11033011", "10311301", "03100130", "31000013", "31000013", "03100130", "10311301", "11033011"],
  fire: ["33333333", "33343333", "33344333", "33455433", "34455443", "34566543", "33466433", "33777733"],
};
const TONES = ["#d9d9d9", "#adadad", "#828282", "#5b5b5b"];
const GOLD_TONES = ["#fff3bf", "#ffd14a", "#f0a21c", "#a8640f"];
const EMBER_TONES = { 3: "#231a17", 4: "#c8501e", 5: "#f0a21c", 6: "#ffe08a", 7: "#6b4a30" };
const PATCH = 28;
function clothSheet() {
  const img = image(128, 64);
  const art = {};
  let x = 1;
  const weave = (name, colorAt) => {
    for (let r = 0; r < 8; r++) for (let c = 0; c < 8; c++) set(img, x + c, 1 + r, colorAt(r, c));
    art[name] = [x, 1, 8, 8];
    x += 10;
  };
  for (const [name, rows] of Object.entries(WEAVES)) {
    const tones = name === "fire" ? EMBER_TONES : name === "epic" ? GOLD_TONES : TONES;
    weave(name, (r, c) => tones[rows[r][c]]);
  }
  weave("linen", (r, c) => ["#6e6453", "#645b4c", "#5b5243"][(r % 2 + c % 2 * (1 + r % 2)) % 3]);
  let left = 1;
  const block = (name, w, h, colorAt) => {
    for (let r = 0; r < h; r++) for (let c = 0; c < w; c++) {
      const color = colorAt(r, c);
      if (color) blend(img, left + c, 12 + r, color);
    }
    art[name] = [left, 12, w, h];
    left += w + 2;
  };
  const rim = (r, c) => (!r || !c ? [20, 8, 12, 0.45] : r === PATCH - 1 || c === PATCH - 1 ? [255, 225, 200, 0.22] : null);
  const puffed = (r, c, size) => (r === size - 1 || c === size - 1 ? [20, 10, 20, 0.38] : !r || !c ? [255, 240, 214, 0.2] : null);
  block("puff", PATCH, PATCH, (r, c) => {
    if (rim(r, c)) return rim(r, c);
    const y = r - 1, x = c - 1, isMiddle = y > 8 && y < 17 && x > 8 && x < 17;
    return y % 9 === 8 || x % 9 === 8 || isMiddle ? null : puffed(y % 9, x % 9, 8);
  });
  [["calico", [90, 74, 68]], ["calicoTwo", [77, 67, 80]]].forEach(([name, cloth]) => block(name, PATCH, PATCH, (r, c) => {
    if (rim(r, c)) return rim(r, c);
    const y = r - 1, x = c - 1, fromMiddle = Math.abs(x - 12.5) + Math.abs(y - 12.5);
    if (Math.abs(fromMiddle - 10) < 0.6 && x % 3) return [160, 140, 120, 1];
    const lit = (x + y * 2) % 5 === 0 && y % 2 === 0 ? 1.28 : 1;
    const edge = puffed(y, x, 26), k = edge ? edge[3] : 0;
    return [...cloth.map((v, i) => Math.round(Math.min(255, v * lit) * (1 - k) + (edge ? edge[i] : 0) * k)), 1];
  }));
  const NEEDLE = [
    ".....tt..tt...", "...tt..tt..t..", "..t.........t.", ".t.........wt.", "t.........w.k.", ".........w.k..", "........s.k...",
    ".......s.k....", "......s.k.....", ".....s.k......", "....s.k.......", "...s.k........", "....k.........",
  ];
  const NEEDLE_PAL = { t: [255, 209, 74, 1], w: [255, 255, 255, 1], s: [213, 210, 226, 1], k: [10, 5, 10, 0.6] };
  block("needle", 14, 13, (r, c) => NEEDLE_PAL[NEEDLE[r][c]]);
  return { img, art };
}

const { img, placed } = sheet();
writeFileSync(join(root, "Media", "CampSprites.tga"), tga(img));
for (const [name, look, winter] of [
  ["", NIGHT, false], ["Winter", NIGHT, true], ["Day", DAY, false], ["DayWinter", DAY, true],
]) {
  const back = backdrop(look, winter);
  writeFileSync(join(root, "Media", `CampBackdrop${name}.tga`), tga(back));
  writeFileSync(join(root, "Media", `CampPocketBackdrop${name}.tga`), tga(pocketBackdrop(back)));
}
writeFileSync(join(root, "Media", "CampLight.tga"), tga(light()));
writeFileSync(join(root, "Media", "Dither50.tga"), tga(dither((x, y) => (x + y) % 2 === 0)));
// The quilt's edge cloth, which repeats both ways, and its tassels, which repeat downwards.
writeFileSync(join(root, "Media", "QuiltCloth.tga"), tga(tile((x, y) => ((x + y) % 8 < 4 ? "#8c3b2c" : "#7a3127"))));
const TASSEL = ["###.....", ".###.##.", "..##oo#.", "..##oo##", "..##oo#.", ".###.##.", "###.....", "........"];
writeFileSync(join(root, "Media", "Tassel.tga"), tga(tile((x, y) => ({ "#": "#d5ab87", o: "#a18266" })[TASSEL[y][x]])));
// The stitches round a done mission: a tile that repeats along a line, 5 on and 3 off.
writeFileSync(join(root, "Media", "Stitch.tga"), tga(dither((x) => x % 8 < 5)));
writeFileSync(join(root, "Media", "Dither25.tga"), tga(dither((x, y) => y % 2 === 0 && (x + y / 2) % 2 === 0)));
const vignettes = vignetteSheet();
writeFileSync(join(root, "Media", "EmptyStates.tga"), tga(vignettes.img));
const glyphs = glyphSheet();
writeFileSync(join(root, "Media", "FeedGlyphs.tga"), tga(glyphs.img));
const lights = aurora();
writeFileSync(join(root, "Media", "CampAurora.tga"), tga(lights));
const cardCloth = clothSheet();
writeFileSync(join(root, "Media", "CardCloth.tga"), tga(cardCloth.img));

const luaColor = (color) => hex(color).map((v) => +(v / 255).toFixed(3)).join(", ");
const skyColor = (look) => luaColor(look.sky[0]);
// A Camp name sits on a tag in the outline's black, with a lighter lip along its top.
const NAME_TAG = { fill: PAL.K, lip: "#1d1a26" };
const PRIZE = { green: PAL.L, gold: PAL.G, pale: PAL.W, pink: PAL.P, blue: PAL.F, grey: PAL.Z, bardCloth: "#70b861" };
const lines = placed.map((s) => `    ${s.name} = { ${s.x}, ${s.y}, ${s.w}, ${s.h} },`);
const flameNames = (prefix) => FIRE.map((_, i) => `"${prefix}${i + 1}"`).join(", ");
const vignetteLines = vignettes.art.map((v) =>
  `      ${v.name} = { hold = ${v.hold}, ${v.cells.map((c) => `{ ${c.x}, ${c.y} }`).join(", ")} },`);
const luaPoints = (points) => points.map(([x, y]) => `{ ${x}, ${y} }`).join(", ");
const rimLines = Object.entries(FIRELIGHT.rim).map(([body, variants]) => {
  const rows = Object.entries(variants).map(([name, frames]) => {
    const poses = [`rest = { ${luaPoints(frames.rest)} }`];
    if (frames.bob) poses.push(`bob = { ${luaPoints(frames.bob)} }`);
    return `      ${name} = { ${poses.join(", ")} },`;
  });
  return `    ${body} = {\n${rows.join("\n")}\n    },`;
}).join("\n");
const raceLines = RACES.map(({ key, look, heads }) => {
  const lid = FIRELIGHT.lids[key] ? `lid = { ${luaColor(FIRELIGHT.lids[key])} }, ` : "";
  const headsLua = heads.map((head) => head.sex ? `${head.sex} = { ${raceHeadLua(head)} }` : raceHeadLua(head)).join(", ");
  return `    ${key} = { skin = "${look.skin}", ${lid}${headsLua} },`;
});
writeFileSync(join(root, "UI", "CampSheet.lua"), `local _, ns = ...

ns.CampSheet = {
  file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampSprites",
  width = ${img.width},
  height = ${img.height},
  sprites = {
${lines.join("\n")}
  },
  flames = {
    normal = { ${flameNames("fire")} },
    autumn = { ${flameNames("fireAutumn")} },
    goal = { ${flameNames("flare")} },
    fel = { ${flameNames("fel")} },
    bonfire = { "bonfire1", "bonfire2", "bonfire3", "bonfire2", "bonfire1", "bonfire3" },
  },
  aurora = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampAurora",
    width = ${lights.width},
    height = ${lights.height},
    rows = ${AURORA.rows},
    frames = ${AURORA.frames},
  },
  backdrop = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampBackdrop",
    seasons = { winter = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampBackdropWinter" },
    day = {
      file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampBackdropDay",
      seasons = { winter = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampBackdropDayWinter" },
    },
    width = ${FILE_W},
    height = ${FILE_H},
    fire = ${FILE_W / 2},
  },
  pocketBackdrop = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampPocketBackdrop",
    seasons = { winter = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampPocketBackdropWinter" },
    day = {
      file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampPocketBackdropDay",
      seasons = { winter = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampPocketBackdropDayWinter" },
    },
    width = ${POCKET_FILE_W},
    height = ${POCKET_FILE_H},
    fire = ${POCKET_FILE_W / 2},
    band = ${POCKET_BAND},
    columns = ${POCKET_W},
    step = ${POCKET_STEP},
  },
  light = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CampLight",
    width = ${LIGHT_W},
    height = ${LIGHT_H},
  },
  dither = {
    half = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\Dither50",
    quarter = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\Dither25",
    size = ${DITHER},
  },
  vignettes = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\EmptyStates",
    width = ${vignettes.img.width},
    height = ${vignettes.img.height},
    columns = ${VIGNETTE_W},
    rows = ${VIGNETTE_H},
    art = {
${vignetteLines.join("\n")}
    },
  },
  glyphs = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\FeedGlyphs",
    width = ${glyphs.img.width},
    height = ${glyphs.img.height},
    art = {
${glyphs.placed.map((g) => `      ${g.name} = { ${g.x}, ${g.y}, ${g.w}, ${g.h} },`).join("\n")}
    },
  },
  cloth = {
    file = "Interface\\\\AddOns\\\\BFF\\\\Media\\\\CardCloth",
    width = ${cardCloth.img.width},
    height = ${cardCloth.img.height},
    art = {
${Object.entries(cardCloth.art).map(([name, box]) => `      ${name} = { ${box.join(", ")} },`).join("\n")}
    },
  },
  hats = {
${HATS.map((hat) => `    ${hat.key} = { sprite = "${hatSprite(hat.key)}", brow = ${hat.brow} },`).join("\n")}
  },
  races = {
${raceLines.join("\n")}
  },
  rim = {
${rimLines}
  },
  pets = {
${Object.keys(PETS).map((key) => `    ${key} = { awake = "${petSprite(key)}", idle = "${petSprite(key, "Idle")}", asleep = "${petSprite(key, "Asleep")}" },`).join("\n")}
  },
  fishing = {
    core = { ${POND_CORE[0]}, ${POND_CORE[1]} },
    reach = ${POND_REACH},
    ponds = ${POND_GLINTS.length},
    line = ${FISH_LINE_X},
    ripple = { x = ${FISH_LINE_X - (RIPPLES[0].length - 1) / 2}, row = 1 },
    ripples = ${RIPPLES.length},
  },
  caves = {
${CAVES.map(caveLua).join("\n")}
  },
  crystalGlints = { ${CRYSTAL_GLINTS.map((path) => `{ ${path.map(luaPoint).join(", ")} }`).join(", ")} },
  working = {
${luaFrames(WORK, WORK_SLOTS)}
  },
  fighting = {
${luaFrames(FIGHT, FIGHT_SLOTS)}
  },
  winter = {
    bedSnow = ${BED_SNOW.x},
    tentLights = { ${TENT_LIGHTS.map(([x, y]) => `{ ${x}, ${tent().length - 1 - y} }`).join(", ")} },
    lights = ${LIGHTS.length},
  },
  sky = { night = { ${skyColor(NIGHT)} }, day = { ${skyColor(DAY)} } },
  prize = {
${Object.entries(PRIZE).map(([name, color]) => `    ${name} = { ${luaColor(color)} },`).join("\n")}
  },
  nameTag = { fill = { ${luaColor(NAME_TAG.fill)} }, lip = { ${luaColor(NAME_TAG.lip)} } },
  lidDefault = { ${luaColor(FIRELIGHT.lidDefault)} },
}
`);
console.log(`CampSprites ${img.width}x${img.height}, ${placed.length} sprites; CampBackdrop ${FILE_W}x${FILE_H}; EmptyStates ${vignettes.img.width}x${vignettes.img.height}; FeedGlyphs ${glyphs.img.width}x${glyphs.img.height}`);
