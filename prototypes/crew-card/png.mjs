// PROTOTYPE. A PNG from RGBA pixels, and the pixels of the addon's uncompressed 32-bit TGAs.
import { deflateSync } from "node:zlib";
import { readFileSync } from "node:fs";
const crcs = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (const v of b) c = crcs[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => {
  const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length); body.copy(out, 4); out.writeUInt32BE(crc(body), body.length + 4); return out;
};
export function png(w, h, data) {
  const head = Buffer.alloc(13); head.writeUInt32BE(w); head.writeUInt32BE(h, 4); head.set([8, 6, 0, 0, 0], 8);
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) data.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]);
}
export function tga(file) {
  const b = readFileSync(file), w = b.readUInt16LE(12), h = b.readUInt16LE(14), top = b[17] & 32, data = Buffer.alloc(w * h * 4);
  if (b[2] !== 2 || b[16] !== 32) throw new Error("not an uncompressed 32-bit TGA: " + file);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const from = 18 + b[0] + ((top ? y : h - 1 - y) * w + x) * 4, to = (y * w + x) * 4;
    data[to] = b[from + 2]; data[to + 1] = b[from + 1]; data[to + 2] = b[from]; data[to + 3] = b[from + 3];
  }
  return { w, h, data };
}
