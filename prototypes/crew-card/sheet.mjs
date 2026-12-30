// PROTOTYPE. node sheet.mjs out.png: every mission glyph, big and at the card's size, and checks that each mission has one.
import { createRequire } from "node:module";
import { writeFileSync } from "node:fs";
import { png } from "./png.mjs";
const require = createRequire(import.meta.url), G = require("./glyphs.js"), Card = require("./rules.js");
for (const [name, rows] of Object.entries(G.GLYPHS)) {
  if (rows.length > 9 || rows.some((r) => r.length > 9 || r.length !== rows[0].length)) throw new Error("size: " + name + " " + rows.map((r) => r.length));
  for (const ch of rows.join("")) if (ch !== "." && !G.PAL[ch]) throw new Error("colour: " + name + " " + ch);
}
for (const id of Object.keys(Card.SQUARES)) if (!G.GLYPHS[G.OF[id]]) throw new Error("no glyph: " + id);
const used = new Set(Object.values(G.OF)), names = Object.keys(G.GLYPHS);
console.log(names.length, "glyphs,", G.FEED.length, "from the Feed; unused:", names.filter((n) => !used.has(n)).join(" ") || "none", "; missions", Object.keys(Card.SQUARES).length);
const cols = 9, S = 8, cell = 11 * S + 30, W = cols * cell, H = Math.ceil(names.length / cols) * (cell + 6), data = Buffer.alloc(W * H * 4);
for (let i = 0; i < W * H; i++) data.set([14, 13, 20, 255], i * 4);
const draw = (rows, x0, y0, s) => rows.forEach((row, y) => [...row].forEach((ch, x) => { if (ch === ".") return; const n = parseInt(G.PAL[ch].slice(1), 16);
  for (let j = 0; j < s; j++) for (let i = 0; i < s; i++) data.set([n >> 16, n >> 8 & 255, n & 255], ((y0 + y * s + j) * W + x0 + x * s + i) * 4); }));
names.forEach((name, i) => { const x = (i % cols) * cell, y = Math.floor(i / cols) * (cell + 6), rows = G.outlined(G.GLYPHS[name]); draw(rows, x + 4, y + 4, S); draw(rows, x + 11 * S + 6, y + 4, 2); });
writeFileSync(process.argv[2], png(W, H, data));
