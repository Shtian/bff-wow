// PROTOTYPE, throw away. Draws the art for the Our story page from the site's own map: art/*.png.
//   node prototypes/our-story/art.mjs <a checkout of bff-wow-web>
import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync } from "node:fs";
import { registerHooks } from "node:module";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

registerHooks({ resolve: (name, context, next) => { try { return next(name, context); } catch (error) { if (name.startsWith(".")) return next(name + ".ts", context); throw error; } } });
const site = resolve(process.argv[2], "prototypes/stack/src"), out = join(dirname(fileURLToPath(import.meta.url)), "art");
const load = (file) => import(pathToFileURL(join(site, file)).href);
const { lit, zoneAt } = await load("world/ground.ts"), { W, H } = await load("world/zones.ts");

class Sheet {
  constructor(w, h) { this.w = w; this.h = h; this.data = Buffer.alloc(w * h * 4); }
  put(x, y, [r, g, b], a = 255) { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; this.data.set([r, g, b, a].map((v) => Math.max(0, Math.min(255, Math.round(v)))), (y * this.w + x) * 4); }
  get(x, y) { return [...this.data.subarray((y * this.w + x) * 4, (y * this.w + x) * 4 + 4)]; }
  over(other, left, top, keep = () => true) { for (let y = 0; y < other.h; y++) for (let x = 0; x < other.w; x++) { const c = other.get(x, y); if (c[3] && keep(x, y)) this.put(left + x, top + y, c, c[3]); } }
  save(name) { const raw = join(mkdtempSync(join(tmpdir(), "story-")), "raw"); writeFileSync(raw, this.data); execFileSync("ffmpeg", ["-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", `${this.w}x${this.h}`, "-i", raw, join(out, name + ".png")]); }
}
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map((v) => (v + 0.5) / 16), bayer = (x, y) => BAYER[(y & 3) * 4 + (x & 3)];
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const isLand = (x, y) => x >= 0 && y >= 0 && x < W && y < H && zoneAt[y * W + x] >= 0;
const TURN = (0.41 * Math.PI) / 180, WHIRL = { x: 205, y: 128 };

function globe(R, air, faces = 0, sheet = new Sheet(2 * (R + air), 2 * (R + air)), left = 0, top = 0, whirled = 0) {
  const size = 2 * (R + air), mid = size / 2;
  for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
    const dx = (x + 0.5 - mid) / R, dy = (y + 0.5 - mid) / R, r = Math.hypot(dx, dy), b = bayer(x, y);
    if (r > 1) {
      const glow = (1 - ((r - 1) * R) / air) * (0.75 - 0.35 * ((dx * 0.6 + dy * 0.8) / r)), band = Math.floor(Math.max(0, glow) * 4 + b * 0.95);
      if (band > 0) sheet.put(left + x, top + y, band > 2 ? [74, 104, 176] : band > 1 ? [44, 66, 128] : [24, 36, 80]);
      continue;
    }
    const z = Math.sqrt(1 - r * r), turned = Math.atan2(dx, z) + faces, lon = Math.atan2(Math.sin(turned), Math.cos(turned)), lat = Math.asin(-dy), mx = Math.floor(W / 2 + lon / TURN), my = Math.floor(H / 2 - lat / TURN);
    const moon = -dx * 0.5 + -dy * 0.55 + z * 0.67, shade = Math.max(0.12, Math.min(1, Math.floor((moon * 0.75 + 0.35) * 5 + b * 0.95) / 5));
    const i = my * W + mx, land = isLand(mx, my);
    let c;
    if (land) c = [lit[i * 3], lit[i * 3 + 1], lit[i * 3 + 2]].map((v, k) => (v * [0.62, 0.66, 0.72][k] + [17, 22, 46][k]) * (0.5 + shade * 0.62));
    else {
      const near = [1, 2].find((d) => [[d, 0], [-d, 0], [0, d], [0, -d]].some(([ax, ay]) => isLand(mx + ax * 2, my + ay * 2)));
      c = (near === 1 ? [28, 48, 98] : near === 2 ? [17, 29, 68] : [10, 16, 44]).map((v) => v * (0.5 + shade));
      const hx = mx - WHIRL.x, hy = (my - WHIRL.y) * 1.25, far = Math.hypot(hx, hy);
      if (far < 24) { const arm = Math.sin(Math.atan2(hy, hx) * 3 + far * 0.5 + whirled); c = far < 3 ? [3, 4, 14] : arm > 0.35 ? (far < 13 ? [92, 132, 200] : [48, 76, 146]) : c; }
      else if (!near && ((mx >> 3) * 7 + my * 13) % 41 === 0) c = mix(c, [120, 142, 206], 0.35);
    }
    if (z < 0.34 && (1 - z / 0.34) * (0.35 + shade * 0.5) > b) c = mix(c, [70, 100, 176], 0.45);
    sheet.put(left + x, top + y, c);
  }
  return sheet;
}
globe(64, 9).save("StoryGlobe");

/** The globe turning into place: it starts at the open sea behind and slows down. The last frame is the still one. story.lua has the same numbers. */
const FRAMES = 48, ACROSS = 7, CELL = 146, FROM = (-200 * Math.PI) / 180, spin = new Sheet(1024, 1024);
for (let k = 0; k < FRAMES; k++) globe(64, 9, FROM * (1 - k / (FRAMES - 1)) ** 3, spin, (k % ACROSS) * CELL, Math.floor(k / ACROSS) * CELL);
/** The whirlpool turning, in the empty last cell. Its three arms look the same after a third of a turn, so that is one round. */
const WHIRLS = 24, POOL = 28, POOLS_ACROSS = 5, AT = { x: 62, y: 59 }, CORNER = 6 * CELL;
for (let k = 0; k < WHIRLS; k++) {
  const whole = globe(64, 9, 0, undefined, 0, 0, (k / WHIRLS) * 2 * Math.PI), left = CORNER + (k % POOLS_ACROSS) * POOL, top = CORNER + Math.floor(k / POOLS_ACROSS) * POOL;
  for (let y = 0; y < POOL; y++) for (let x = 0; x < POOL; x++) spin.put(left + x, top + y, whole.get(AT.x + x, AT.y + y));
}
spin.save("StoryGlobeSpin");

console.log("drew into " + out);
