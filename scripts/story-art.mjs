// Draws Media/StoryGlobe.tga, the globe on Our story, from the world map of bffcamp.com.
//   node scripts/story-art.mjs <a checkout of bff-wow-web>
// The sheet is 7 cells across: 48 frames of the globe turning into place, the last one still.
// The empty corner after them has the 24 frames of the whirlpool. UI/StoryGlobe.lua has the same numbers.
import { writeFileSync } from "node:fs";
import { registerHooks } from "node:module";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

if (!process.argv[2]) throw new Error("Usage: node scripts/story-art.mjs <a checkout of bff-wow-web>");
registerHooks({
  resolve(name, context, next) {
    try {
      return next(name, context);
    } catch (error) {
      if (name.startsWith(".")) return next(name + ".ts", context);
      throw error;
    }
  },
});
const site = resolve(process.argv[2], "prototypes/stack/src");
const load = (file) => import(pathToFileURL(join(site, file)).href);
const { lit, zoneAt } = await load("world/ground.ts");
const { W, H } = await load("world/zones.ts");

const SHEET = 1024, CELL = 146, ACROSS = 7, FRAMES = 48;
const RADIUS = 64, AIR = 9;
const DEGREES_A_STEP = 0.41, FROM = -200;
const POOL = { x: 62, y: 59, side: 28, across: 5, frames: 24, corner: 6 * CELL };
const WHIRL = { x: 205, y: 128, reach: 24 };
const radians = (degrees) => (degrees * Math.PI) / 180;
const TURN = radians(DEGREES_A_STEP);
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map((v) => (v + 0.5) / 16);
const NEAR_COAST = [28, 48, 98], OFF_COAST = [17, 29, 68], OPEN_SEA = [10, 16, 44], HAZE = [70, 100, 176];

const mix = (a, b, share) => a.map((v, i) => v + (b[i] - v) * share);
const isLand = (x, y) => x >= 0 && y >= 0 && x < W && y < H && zoneAt[y * W + x] >= 0;
const isCoast = (x, y, d) => [[d, 0], [-d, 0], [0, d], [0, -d]].some(([ax, ay]) => isLand(x + ax * 2, y + ay * 2));

function landColor(x, y, shade) {
  const i = (y * W + x) * 3;
  return [lit[i] * 0.62 + 17, lit[i + 1] * 0.66 + 22, lit[i + 2] * 0.72 + 46].map((v) => v * (0.5 + shade * 0.62));
}

function seaColor(x, y, shade, whirled) {
  const near = isCoast(x, y, 1) ? NEAR_COAST : isCoast(x, y, 2) ? OFF_COAST : null;
  const color = (near ?? OPEN_SEA).map((v) => v * (0.5 + shade));
  const dx = x - WHIRL.x, dy = (y - WHIRL.y) * 1.25, far = Math.hypot(dx, dy);
  if (far < 3) return [3, 4, 14];
  if (far < WHIRL.reach) {
    const isArm = Math.sin(Math.atan2(dy, dx) * 3 + far * 0.5 + whirled) > 0.35;
    return !isArm ? color : far < 13 ? [92, 132, 200] : [48, 76, 146];
  }
  const isGlint = !near && ((x >> 3) * 7 + y * 13) % 41 === 0;
  return isGlint ? mix(color, [120, 142, 206], 0.35) : color;
}

function airColor(dx, dy, r, dither) {
  const glow = (1 - ((r - 1) * RADIUS) / AIR) * (0.75 - 0.35 * ((dx * 0.6 + dy * 0.8) / r));
  const band = Math.floor(Math.max(0, glow) * 4 + dither * 0.95);
  return band > 2 ? [74, 104, 176] : band > 1 ? [44, 66, 128] : band > 0 ? [24, 36, 80] : null;
}

function globeColor(px, py, facing, whirled) {
  const dx = (px + 0.5 - CELL / 2) / RADIUS, dy = (py + 0.5 - CELL / 2) / RADIUS, r = Math.hypot(dx, dy);
  const dither = BAYER[(py & 3) * 4 + (px & 3)];
  if (r > 1) return airColor(dx, dy, r, dither);
  const z = Math.sqrt(1 - r * r), turned = Math.atan2(dx, z) + facing;
  const longitude = Math.atan2(Math.sin(turned), Math.cos(turned)), latitude = Math.asin(-dy);
  const x = Math.floor(W / 2 + longitude / TURN), y = Math.floor(H / 2 - latitude / TURN);
  const moonlight = -dx * 0.5 - dy * 0.55 + z * 0.67;
  const shade = Math.max(0.12, Math.min(1, Math.floor((moonlight * 0.75 + 0.35) * 5 + dither * 0.95) / 5));
  const color = isLand(x, y) ? landColor(x, y, shade) : seaColor(x, y, shade, whirled);
  const isHazy = z < 0.34 && (1 - z / 0.34) * (0.35 + shade * 0.5) > dither;
  return isHazy ? mix(color, HAZE, 0.45) : color;
}

const pixels = Buffer.alloc(SHEET * SHEET * 4);
function put(x, y, color) {
  if (!color) return;
  const [r, g, b] = color.map((v) => Math.max(0, Math.min(255, Math.round(v))));
  // A TGA starts at the bottom row, and has blue first.
  pixels.set([b, g, r, 255], ((SHEET - 1 - y) * SHEET + x) * 4);
}

for (let frame = 0; frame < FRAMES; frame++) {
  const facing = radians(FROM) * (1 - frame / (FRAMES - 1)) ** 3;
  const left = (frame % ACROSS) * CELL, top = Math.floor(frame / ACROSS) * CELL;
  for (let y = 0; y < CELL; y++) for (let x = 0; x < CELL; x++) put(left + x, top + y, globeColor(x, y, facing, 0));
}
for (let frame = 0; frame < POOL.frames; frame++) {
  const whirled = (frame / POOL.frames) * 2 * Math.PI;
  const left = POOL.corner + (frame % POOL.across) * POOL.side, top = POOL.corner + Math.floor(frame / POOL.across) * POOL.side;
  for (let y = 0; y < POOL.side; y++) {
    for (let x = 0; x < POOL.side; x++) put(left + x, top + y, globeColor(POOL.x + x, POOL.y + y, 0, whirled));
  }
}

const header = Buffer.alloc(18);
header[2] = 2;
header.writeUInt16LE(SHEET, 12);
header.writeUInt16LE(SHEET, 14);
header[16] = 32;
header[17] = 8;
writeFileSync("Media/StoryGlobe.tga", Buffer.concat([header, pixels]));
