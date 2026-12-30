// PROTOTYPE. node blind.mjs <folder>: the used glyphs shuffled and without names (blind-*.png, 8 a row) and the answers (key.md).
import { createRequire } from "node:module";
import { writeFileSync } from "node:fs";
import { png } from "./png.mjs";
const require = createRequire(import.meta.url), G = require("./glyphs.js"), Card = require("./rules.js"), dir = process.argv[2];
const by = {};
for (const s of Object.values(Card.SQUARES)) (by[G.OF[s.id]] ??= []).push(s.text);
const names = Object.keys(by); let x = 41;
for (let i = names.length - 1; i > 0; i--) { x = (x * 16807) % 2147483647; const j = x % (i + 1); [names[i], names[j]] = [names[j], names[i]]; }
const sheet = (file, s, gap, open) => {
  const cell = 11 * s + gap, W = 8 * cell, H = Math.ceil(names.length / 8) * cell, data = Buffer.alloc(W * H * 4);
  for (let i = 0; i < W * H; i++) data.set([14, 13, 20, 255], i * 4);
  names.forEach((name, n) => { const rows = G.outlined(G.GLYPHS[name]), x0 = (n % 8) * cell + (cell - rows[0].length * s >> 1), y0 = Math.floor(n / 8) * cell + (cell - rows.length * s >> 1);
    rows.forEach((row, y) => [...row].forEach((ch, c) => { if (ch === ".") return; const v = parseInt(G.PAL[ch].slice(1), 16); let rgb = [v >> 16, v >> 8 & 255, v & 255];
      if (open) { const grey = rgb[0] * 0.213 + rgb[1] * 0.715 + rgb[2] * 0.072; rgb = rgb.map((p) => (grey + (p - grey) * 0.45) * 0.85); }
      for (let j = 0; j < s; j++) for (let i = 0; i < s; i++) data.set(rgb, ((y0 + y * s + j) * W + x0 + c * s + i) * 4); })); });
  writeFileSync(`${dir}/${file}`, png(W, H, data));
};
sheet("blind-card-size.png", 3, 27, false); sheet("blind-card-size-open.png", 3, 27, true); sheet("blind-large.png", 9, 27, false);
writeFileSync(`${dir}/key.md`, "| Row, column | Glyph | Missions |\n|---|---|---|\n" + names.map((n, i) => `| ${Math.floor(i / 8) + 1}, ${i % 8 + 1} | ${n} | ${by[n].join("; ")} |`).join("\n") + "\n");
console.log(names.length);
