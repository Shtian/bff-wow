// Draws BFF's Discord icon (docs/assets/discord-icon.png, 576 x 576) from the
// Camp's own sprites: two seated friends by a fire under a night sky.
// It reads Media/CampSprites.tga and UI/CampSheet.lua, so the figures are
// whatever the Camp draws today. Run it after changing the sprites or the
// scene below: node scripts/discord-icon.mjs
//
// Discord crops the icon to a circle, so everything sits inside the one
// centred in the square. Drawn at 48 x 48 and scaled up 12 times, so every
// pixel stays square, as in game, and the friends still read at small sizes.

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync } from "node:zlib";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const SIZE = 48, SCALE = 12;

// The sprite sheet: 32-bit TGA, bottom-left origin, BGRA.
function readTga(path) {
  const buf = readFileSync(path);
  const w = buf.readUInt16LE(12), h = buf.readUInt16LE(14);
  const pixels = new Uint8Array(w * h * 4);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const from = 18 + ((h - 1 - y) * w + x) * 4, to = (y * w + x) * 4;
      pixels.set([buf[from + 2], buf[from + 1], buf[from], buf[from + 3]], to);
    }
  }
  return { w, h, pixels };
}

const sheet = readTga(join(root, "Media", "CampSprites.tga"));
const rects = {};
for (const m of readFileSync(join(root, "UI", "CampSheet.lua"), "utf8").matchAll(/(\w+) = \{ (\d+), (\d+), (\d+), (\d+) \},/g)) {
  rects[m[1]] = m.slice(2).map(Number);
}

const canvas = new Uint8Array(SIZE * SIZE * 3);
const put = (x, y, [r, g, b]) => {
  x = Math.round(x); y = Math.round(y);
  if (x < 0 || y < 0 || x >= SIZE || y >= SIZE) return;
  canvas.set([r, g, b], (y * SIZE + x) * 3);
};
const hex = (c) => { const n = parseInt(c.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; };
const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));

// Draws a sprite with its top left at (x, y). A mirrored sprite faces the
// other way. `shade` recolours a pixel, given how far across the sprite it
// lands (0 to 1).
function sprite(name, x, y, { shade, mirror } = {}) {
  const [sx, sy, w, h] = rects[name];
  for (let j = 0; j < h; j++) {
    for (let i = 0; i < w; i++) {
      const at = ((sy + j) * sheet.w + sx + i) * 4;
      if (!sheet.pixels[at + 3]) continue;
      const across = mirror ? w - 1 - i : i;
      const c = [...sheet.pixels.slice(at, at + 3)];
      put(x + across, y + j, shade ? shade(c, across / (w - 1)) : c);
    }
  }
}
// A seated friend. The tint multiplies the cloth, as the Camp tints it by
// class colour; then the side by the fire is warmed and the far side cooled.
// Faces and outlines stay as the Camp draws them.
function figure(x, y, tint, { mirror } = {}) {
  const shade = (c, across) => {
    const cloth = c.map((v, k) => Math.round((v * tint[k]) / 255));
    const nearFire = mirror ? 1 - across : across;
    if (nearFire > 0.7) return mix(cloth, hex("#fff0b0"), 0.4);
    if (nearFire < 0.3) return mix(cloth, hex("#14285e"), 0.42);
    return cloth;
  };
  sprite("seatedCloth", x, y, { shade, mirror });
  sprite("seated", x, y, { mirror });
}

const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]].map((r) => r.map((v) => (v + 0.5) / 16));
// The colour at t (0 to 1) along a ramp. Only the middle `soft` share of each
// step is dithered, so the bands stay clean.
function ramp(colours, t, x, y, soft) {
  const f = Math.max(0, Math.min(0.9999, t)) * (colours.length - 1), i = Math.floor(f);
  const d = (f - i - (1 - soft) / 2) / soft;
  return colours[i + (d > BAYER[y % 4][x % 4] ? 1 : 0)];
}

const OUTLINE = "#0b0a12";
const centre = (SIZE - 1) / 2;

// Sky: the Camp's night, warming to violet around the fire.
const sky = ["#070a1e", "#0a1030", "#0d1842", "#141f56", "#251f5a", "#43265c", "#6b2f55"].map(hex);
const horizon = 32;
for (let y = 0; y < SIZE; y++) {
  for (let x = 0; x < SIZE; x++) {
    const dist = Math.hypot((x - centre) * 0.75, y - horizon) / (horizon + 2);
    put(x, y, ramp(sky, 1 - dist, x, y, 0.45));
  }
}

// Ground, lit in rings by the fire, with a pale edge where the light ends.
const ground = ["#14111f", "#1d1728", "#33202c", "#5a2c2a", "#8a3d26", "#b9551f"].map(hex);
const hillAt = (x) => Math.round(30 - 1.6 * Math.sin(x / 6 + 0.4));
for (let x = 0; x < SIZE; x++) {
  for (let y = hillAt(x); y < SIZE; y++) {
    const dist = Math.hypot((x - centre) / 1.55, (y - 36) * 1.25) / 17;
    put(x, y, y === hillAt(x) && dist > 0.75 ? hex("#2b2740") : ramp(ground, 1 - dist, x, y, 0.4));
  }
}

// Stars, placed by hand: bright ones first, then faint ones.
for (const [x, y] of [[15, 9], [38, 16]]) put(x, y, hex("#ffecc8"));
for (const [x, y] of [[24, 4], [9, 17], [31, 8], [34, 20], [13, 21]]) put(x, y, hex("#7f83a8"));

// A pine at each side, its inner edge catching a little light.
const pine = (x, base, h) => {
  for (let r = 0; r < h; r++) {
    const half = Math.floor(((r % 4) + Math.floor(r / 4) * 2) / 1.6);
    for (let dx = -half; dx <= half; dx++) {
      const inner = x < centre ? dx > 0 : dx < 0;
      put(x + dx, base - h + r, hex(inner ? "#171426" : OUTLINE));
    }
  }
  put(x, base, hex(OUTLINE));
};
pine(4, 31, 11);
pine(43, 31, 11);

// The seats, then the fire on its logs.
sprite("seat", 4, 39);
sprite("seat", 30, 39, { mirror: true });
sprite("logs", 16, 41);
sprite("fire1", 18, 31);
// The sparkle over the fire: a ding, a friend arriving. Two embers rise to it.
sprite("spark", 21, 17);
put(20, 26, hex("#ffd14a"));
put(27, 24, hex("#f0a21c"));

// Two friends by it, in the brand's teal and gold: the two rings of the
// first icon, now people.
figure(6, 26, hex("#3fd6e0"));
figure(30, 26, hex("#ffd14a"), { mirror: true });

// Scale up and write a PNG.
const W = SIZE * SCALE;
const raw = Buffer.alloc((W * 3 + 1) * W);
for (let y = 0; y < W; y++) {
  raw[y * (W * 3 + 1)] = 0;
  for (let x = 0; x < W; x++) {
    const from = (Math.floor(y / SCALE) * SIZE + Math.floor(x / SCALE)) * 3, to = y * (W * 3 + 1) + 1 + x * 3;
    raw[to] = canvas[from]; raw[to + 1] = canvas[from + 1]; raw[to + 2] = canvas[from + 2];
  }
}
const crcTable = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc = (buf) => {
  let c = 0xffffffff;
  for (const b of buf) c = crcTable[(c ^ b) & 255] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
};
const chunk = (type, data) => {
  const head = Buffer.alloc(8), tail = Buffer.alloc(4);
  head.writeUInt32BE(data.length, 0);
  head.write(type, 4, "ascii");
  tail.writeUInt32BE(crc(Buffer.concat([head.subarray(4), data])), 0);
  return Buffer.concat([head, data, tail]);
};
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(W, 4);
ihdr[8] = 8; ihdr[9] = 2;
const png = Buffer.concat([
  Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
  chunk("IHDR", ihdr), chunk("IDAT", deflateSync(raw)), chunk("IEND", Buffer.alloc(0)),
]);
const out = join(root, "docs", "assets", "discord-icon.png");
writeFileSync(out, png);
console.log(`${out} ${W}x${W}`);
