// PROTOTYPE, throw away. Draws the ember icon's textures and puts the test addon in an AddOns folder.
//   node prototypes/campfire-icon-test/build.mjs <AddOns folder>
// Still.tga is the icon at rest. Embers.tga is 8 x 4 frames of the lit icon, which Button.lua fades in on hover.
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url)), addOns = process.argv[2];
if (!addOns || !existsSync(addOns)) throw new Error("Give an AddOns folder that exists");
const art = readFileSync(join(here, "../../scripts/camp-art.mjs"), "utf8");
const grid = (name) => {
  const from = art.indexOf(`const ${name} = [`);
  return new Function(`${art.slice(from, art.indexOf(";\n", from) + 1)} return ${name};`)();
};
const FIRE = grid("FIRE")[0], LOGS = grid("LOGS");
const PAL = { W: "#fff3c4", Y: "#ffe9a0", G: "#ffd14a", O: "#f0a21c", R: "#c9481c", B: "#5a3a24", b: "#3a2518", A: "#c89a5a", a: "#8f6a3a", H: "#86562f" };
const NIGHT = ["#0b1a4a", "#16205a", "#2c2359", "#4d2a55", "#7c3a3c", "#a84e24"];
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
const N = 18, CELL = 64, COLUMNS = 8, ROWS = 4;

function icon(heat, t) {
  const px = [];
  const set = (x, y, c) => { if (c && x >= 0 && y >= 0 && x < N && y < N) px[y * N + x] = [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16)); };
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const near = 1 - Math.hypot(x - 8.5, y - 12) / 12;
    const f = Math.max(0, Math.min(4.99, near * (3.6 + 1.4 * heat) + 0.4 * heat));
    set(x, y, NIGHT[Math.floor(f) + ((f % 1 - 0.25) * 2 > (BAYER[y % 4][x % 4] + 0.5) / 16 ? 1 : 0)]);
  }
  for (const [rows, left, top] of [[LOGS, 1, 13], [FIRE, 3, 3]]) rows.forEach((row, j) => [...row].forEach((ch, i) => set(left + i, top + j, PAL[ch])));
  if (t !== undefined) for (const [dx, offset] of [[-3, 0], [2, 0.37], [0, 0.7], [4, 0.55]]) {
    const p = (t + offset) % 1;
    set(Math.round(8 + dx + Math.sin(p * 7 + offset * 9)), Math.round(7 - p * 7), p < 0.4 ? PAL.Y : p < 0.75 ? PAL.O : PAL.R);
  }
  return px;
}
function draw(sheet, width, px, left, top) {
  const step = N / CELL;
  const shares = Array.from({ length: CELL }, (_, i) => {
    const a = i * step, b = a + step, first = Math.floor(a), last = Math.min(N - 1, Math.floor(b - 1e-9));
    return first === last ? [[first, 1]] : [[first, (last - a) / step], [last, (b - last) / step]];
  });
  for (let y = 0; y < CELL; y++) for (let x = 0; x < CELL; x++) {
    const c = [0, 0, 0];
    for (const [j, v] of shares[y]) for (const [i, h] of shares[x]) px[j * N + i].forEach((n, k) => { c[k] += n * v * h; });
    sheet.set([c[2], c[1], c[0], 255].map(Math.round), ((top + y) * width + left + x) * 4);
  }
}
function tga(path, width, height, pixels) {
  const head = Buffer.alloc(18);
  head[2] = 2; head.writeUInt16LE(width, 12); head.writeUInt16LE(height, 14); head[16] = 32; head[17] = 8;
  const rows = Array.from({ length: height }, (_, y) => pixels.subarray((height - 1 - y) * width * 4, (height - y) * width * 4));
  writeFileSync(path, Buffer.concat([head, ...rows]));
}

const out = join(addOns, "BFFEmberTest");
mkdirSync(out, { recursive: true });
const still = new Uint8Array(CELL * CELL * 4);
draw(still, CELL, icon(0), 0, 0);
tga(join(out, "Still.tga"), CELL, CELL, still);
const width = CELL * COLUMNS, sheet = new Uint8Array(width * CELL * ROWS * 4);
for (let i = 0; i < COLUMNS * ROWS; i++) draw(sheet, width, icon(1, i / (COLUMNS * ROWS)), (i % COLUMNS) * CELL, Math.floor(i / COLUMNS) * CELL);
tga(join(out, "Embers.tga"), width, CELL * ROWS, sheet);
for (const file of ["BFFEmberTest.toc", "Button.lua"]) copyFileSync(join(here, file), join(out, file));
console.log("wrote " + out);
