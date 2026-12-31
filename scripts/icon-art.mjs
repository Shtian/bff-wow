// Draws the in-game icon from the Camp's own sprites: its fire on its logs,
// under a night sky the fire lights. Run it after changing the fire or the
// logs in scripts/camp-art.mjs: node scripts/icon-art.mjs
//
// Media/BFF.tga is the icon at rest (the minimap button and the game's
// AddOns list). Media/BFFEmbers.tga is 8 x 4 frames of it lit, with embers
// rising, which UI/IconEmbers.lua fades in over it on hover. Both are drawn
// on an 18 x 18 grid and scaled to 64 x 64 cells by area.

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const GRID = 18, CELL = 64, COLUMNS = 8, ROWS = 4;
const NIGHT = ["#0b1a4a", "#16205a", "#2c2359", "#4d2a55", "#7c3a3c", "#a84e24"].map(hex);
const EMBER = { hot: hex("#ffe9a0"), warm: hex("#f0a21c"), cool: hex("#c9481c") };
// Each ember's column from the fire's middle, and when in the loop it leaves.
const EMBERS = [[-3, 0], [2, 0.37], [0, 0.7], [4, 0.55]];
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];

function hex(c) { const n = parseInt(c.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; }

// The sprite sheet: 32-bit TGA, bottom-left origin, BGRA.
const sheet = readFileSync(join(root, "Media", "CampSprites.tga"));
const sheetWidth = sheet.readUInt16LE(12), sheetHeight = sheet.readUInt16LE(14);
const camp = readFileSync(join(root, "UI", "CampSheet.lua"), "utf8");
function sprite(set, name, left, top) {
  const [x, y, w, h] = camp.match(new RegExp(`\\b${name} = \\{ (\\d+), (\\d+), (\\d+), (\\d+) \\}`)).slice(1).map(Number);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const at = 18 + ((sheetHeight - 1 - y - j) * sheetWidth + x + i) * 4;
    if (sheet[at + 3]) set(left + i, top + j, [sheet[at + 2], sheet[at + 1], sheet[at]]);
  }
}

// heat, 0 to 1, is how far the fire's light reaches; time, 0 to 1, is where
// the embers are in their loop (none without it).
function icon(heat, time) {
  const pixels = [];
  const set = (x, y, c) => { if (x >= 0 && y >= 0 && x < GRID && y < GRID) pixels[y * GRID + x] = c; };
  for (let y = 0; y < GRID; y++) for (let x = 0; x < GRID; x++) {
    const near = 1 - Math.hypot(x - 8.5, y - 12) / 12;
    const step = Math.max(0, Math.min(4.99, near * (3.6 + 1.4 * heat) + 0.4 * heat));
    const dithered = (step % 1 - 0.25) * 2 > (BAYER[y % 4][x % 4] + 0.5) / 16;
    set(x, y, NIGHT[Math.floor(step) + (dithered ? 1 : 0)]);
  }
  sprite(set, "logs", 1, 13);
  sprite(set, "fire1", 3, 3);
  if (time !== undefined) for (const [column, offset] of EMBERS) {
    const life = (time + offset) % 1;
    set(Math.round(8 + column + Math.sin(life * 7 + offset * 9)), Math.round(7 - life * 7),
      life < 0.4 ? EMBER.hot : life < 0.75 ? EMBER.warm : EMBER.cool);
  }
  return pixels;
}

// Which grid pixels each cell pixel covers, and how much of it each fills.
const shares = Array.from({ length: CELL }, (_, i) => {
  const step = GRID / CELL, from = i * step, to = from + step;
  const first = Math.floor(from), last = Math.min(GRID - 1, Math.floor(to - 1e-9));
  return first === last ? [[first, 1]] : [[first, (last - from) / step], [last, (to - last) / step]];
});
function writeTga(name, columns, rows, icons) {
  const width = columns * CELL, height = rows * CELL, out = Buffer.alloc(18 + width * height * 4);
  out[2] = 2; out.writeUInt16LE(width, 12); out.writeUInt16LE(height, 14); out[16] = 32; out[17] = 8;
  icons.forEach((pixels, n) => {
    const left = (n % columns) * CELL, top = Math.floor(n / columns) * CELL;
    for (let y = 0; y < CELL; y++) for (let x = 0; x < CELL; x++) {
      const c = [0, 0, 0];
      for (const [j, v] of shares[y]) for (const [i, h] of shares[x]) pixels[j * GRID + i].forEach((n, k) => { c[k] += n * v * h; });
      out.set([c[2], c[1], c[0], 255].map(Math.round), 18 + ((height - 1 - top - y) * width + left + x) * 4);
    }
  });
  writeFileSync(join(root, "Media", name), out);
}

const FRAMES = COLUMNS * ROWS;
writeTga("BFF.tga", 1, 1, [icon(0)]);
writeTga("BFFEmbers.tga", COLUMNS, ROWS, Array.from({ length: FRAMES }, (_, i) => icon(1, i / FRAMES)));
console.log(`BFF ${CELL}x${CELL}; BFFEmbers ${COLUMNS * CELL}x${ROWS * CELL}, ${FRAMES} frames`);
