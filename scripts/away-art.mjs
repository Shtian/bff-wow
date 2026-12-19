// Run from the repository root after camp-art.mjs. Only backgrounds are baked in.
// The addon draws the Crew's own figures, reactions and captions over them.
import { chromium } from "playwright";
import { readFileSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";

const sprites = readFileSync("UI/CampSheet.lua", "utf8").split("  flames =")[0];
const atlas = Object.fromEntries(
  [...sprites.matchAll(/^    (\w+) = \{ (\d+), (\d+), (\d+), (\d+) \}/gm)].map(([_, k, ...v]) => [k, v.map(Number)]),
);
const png = execFileSync("ffmpeg", [
  "-loglevel",
  "error",
  "-i",
  "Media/CampSprites.tga",
  "-f",
  "image2pipe",
  "-vcodec",
  "png",
  "-",
]).toString("base64");
const browser = await chromium.launch();
try {
  const page = await browser.newPage();
  const { sheets, layout } = await page.evaluate(
    async ({ atlas, png }) => {
      const img = new Image();
      img.src = "data:image/png;base64," + png;
      await img.decode();
      let seed = 5,
        g,
        W,
        H,
        t = 0,
        phase = 0;
      const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647,
        R = (n) => Math.floor(rand() * n);
      const rect = (x, y, w, h, c) => {
        g.fillStyle = c;
        g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
      };
      const dot = (x, y, c) => rect(x, y, 1, 1, c);
      function grad(a, b, colors) {
        let q = g.createLinearGradient(0, a, 0, b);
        colors.forEach((c, i) => q.addColorStop(i / (colors.length - 1), c));
        rect(0, a, W, b - a, q);
      }
      function glow(x, y, r, c) {
        let q = g.createRadialGradient(x, y, 0, x, y, r);
        q.addColorStop(0, c);
        q.addColorStop(1, c.slice(0, 7) + "00");
        rect(x - r, y - r, 2 * r, 2 * r, q);
      }
      function line(x, y, u, v, c) {
        let d = Math.max(1, Math.abs(u - x), Math.abs(v - y));
        for (let i = 0; i <= d; i++) dot(x + ((u - x) * i) / d, y + ((v - y) * i) / d, c);
      }
      function disc(x, y, r, c) {
        for (let i = -r; i <= r; i++) {
          let a = Math.floor(Math.sqrt(r * r - i * i));
          rect(x - a, y + i, 2 * a + 1, 1, c);
        }
      }
      function star(x, y, c = "#ffecac", r = 2) {
        rect(x - r, y, 2 * r + 1, 1, c);
        rect(x, y - r, 1, 2 * r + 1, c);
        dot(x, y, "#fffef7");
      }
      function sprite(k, x, y, s = 1, flip = false) {
        const [u, v, w, h] = atlas[k];
        g.save();
        g.translate(Math.round(x), Math.round(y));
        g.scale(flip ? -s : s, s);
        g.drawImage(img, u, v, w, h, -Math.floor(w / 2), -h, w, h);
        g.restore();
      }
      function pine(x, y, h, c, l) {
        rect(x - 1, y - h, 2, h, c);
        for (let a = 0; a < h * 0.9; a++) {
          let r = Math.floor(a * 0.18 + (a % (h * 0.22)) * 0.36);
          rect(x - r, y - h + a, r * 2 + 1, 1, c);
          if (l && R(3)) rect(x - r, y - h + a, R(Math.max(1, r)), 1, l);
        }
      }
      function ridge(y, a, c, l) {
        let off = R(300);
        for (let x = 0; x < W; x++) {
          const z = x + off,
            level = Math.floor(
              y - a * (Math.sin(z * 0.093) + 0.55 * Math.sin(z * 0.214) + 0.31 * Math.sin(z * 0.46)) * 0.55 - R(2),
            );
          rect(x, level, 1, H, c);
          if (l && Math.cos(z * 0.093) > 0.1) rect(x, level, 1, R(4) + 1, l);
        }
      }
      function ahi(x, y, s = 1) {
        const colors = { "#": "#10172e", "+": "#0c617e", b: "#1d9ace", w: "#d6fbfc", c: "#69d3ee", g: "#f9bd47" };
        const pixels = [
          "    ###      ",
          "   #bg#    ##",
          "  ##ccb####c#",
          " #wwcccbbc+c#",
          "#w#wcb+++b+# ",
          "#ccbbwwwbb+c#",
          " #wwwwc####c#",
          "  ###+#    ##",
          "     #       ",
        ];
        pixels.forEach((row, j) => {
          for (let i = 0; i < row.length; i++)
            if (colors[row[i]]) rect(x + (i - 6) * s, y + (j - 4) * s, s, s, colors[row[i]]);
        });
      }
      function stars(n, y, angle = t * 0.4) {
        for (let i = 0; i < n; i++) {
          const x = R(W),
            b = R(y),
            alpha = 0.4 + 0.27 * Math.sin(i + angle);
          g.globalAlpha = x > 34 && x < 165 && b < 18 ? 0.18 : alpha + 0.2;
          if (i % 16 === 0) star(x, b, "#ffe4a9", 1);
          else dot(x, b, ["#c2edff", "#ffe5b4", "#ece0ff"][R(3)]);
        }
        g.globalAlpha = 1;
      }
      function fire(x, y, s) {
        glow(x, y - 6 * s, 17 * s, "#ff8c2bb5");
        sprite("logs", x, y, s);
        sprite("fire" + ((t % 6) + 1), x, y - 2 * s, s);
        for (let i = 0; i < 12; i++) {
          let v = (t + i * 7) % 23;
          dot(x + (Math.sin(i * 4 + v * 0.3) * 4 + v * 0.15) * s, y - (v + 5) * s, v < 12 ? "#ffce52" : "#ef8438");
        }
      }

      function lamp(x, y, l = 5) {
        rect(x, y - l, 1, l, "#38202a");
        sprite("lanternGold", x, y + 7);
        glow(x, y + 4, 13 + Math.sin(t * 0.37), "#ff9834aa");
      }
      function water(y, colors, ref, angle = t * 0.22) {
        grad(y, H, colors);
        for (let i = 0; i < W * 0.8; i++) {
          let x = R(W),
            yy = y + R(H - y);
          rect(
            x + Math.sin(angle + i) * 2,
            yy,
            1 + R(8),
            1,
            Math.abs(x - ref) < R(22) ? "#ffdd9d9e" : i % 3 ? "#94d9e836" : "#0a134447",
          );
        }
      }
      function clouds(n, y, col) {
        for (let j = 0; j < n; j++) {
          let x = R(W),
            a = R(y),
            l = 6 + R(20);
          rect(x, a, l, 1, col);
          rect(x + 3, a - 1, l * 0.52, 1, col);
          rect(x + 5, a - 2, l * 0.22, 1, col);
        }
      }
      function flecks(n, y, h, pal) {
        for (let i = 0; i < n; i++) rect(R(W), y + R(h), 1 + R(4), 1, pal[R(pal.length)]);
      }
      function sail(x, y, w, h, side = 1) {
        for (let j = 0; j < h; j++) {
          let width = w * (0.86 + 0.16 * Math.sin((j / h) * Math.PI)),
            a = x + side * 3 * Math.sin((j / h) * Math.PI);
          rect(a - width / 2, y + j, width, 1, "#712f37");
          rect(a - width / 2 + 1, y + j, width * 0.67, 1, "#a94336");
          if (j < 2 || j === h - 1) rect(a - width / 2, y + j, width, 1, "#de7643");
        }
        rect(x - w * 0.58, y - 1, w * 1.16, 1, "#302033");
      }
      function harbour() {
        grad(0, 53, ["#110e23", "#392040", "#9e4942", "#fca756"]);
        glow(158, 46, 53, "#ffac43bd");
        for (let i = 0; i < 70; i++) rect(R(W), 16 + R(34), R(16), 1, "#fcb5642e");
        for (let x = 0; x < W; x += 4) {
          let d = Math.round(4 + R(18) + Math.abs(x - 158) * 0.12);
          for (let j = 0; j < d; j++) rect(x + j * 0.14, j, 6 - j * 0.2, 1, "#2e1b30a6");
        }
        for (let side of [1, -1]) {
          let x = side === 1 ? 75 : 217;
          for (let i = 0; i < 10; i++) {
            const xx = x + side * i * 4;
            rect(xx, 36 + i, 3, 19, "#47202a");
            rect(xx, 36 + i, 2, 2, "#ffbf67");
            rect(xx, 39 + i, side * 5, 1, "#50252a");
          }
        }
        water(51, ["#da7547", "#753646", "#27243b", "#161b35"], 153);
        for (let [x, y, w, h] of [
          [121, 26, 18, 13],
          [146, 11, 25, 21],
          [172, 21, 17, 16],
        ]) {
          rect(x - 1, y - 6, 2, 51 - y, "#321926");
          line(x, y - 5, x + 15, 42, "#46202b");
          line(x, y - 5, x - 13, 42, "#331b28");
          sail(x, y, w, h);
          rect(x, y - 6, 8, 3, "#b2352c");
          rect(x + 8, y - 5, 3, 1, "#d45532");
        }
        for (let j = 0; j < 11; j++) {
          const left = 102 + j * 1.7;
          rect(left, 42 + j, 90 - j * 2.6, 1, j === 0 ? "#e39651" : j % 3 ? "#341925" : "#57242d");
        }
        rect(166, 36, 22, 8, "#361924");
        rect(164, 35, 25, 2, "#6b2b24");
        for (let i = 0; i < 5; i++) {
          rect(169 + i * 4, 38, 2, 3, "#ffc76c");
          glow(170 + i * 4, 39, 5, "#ff8f4996");
        }
        for (let x = 114; x < 169; x += 6) {
          dot(x, 46, "#ffe095");
          glow(x, 46, 3, "#ff712675");
        }
        for (let i = 0; i < 50; i++) {
          let x = R(W);
          rect(x, R(15), 4 + R(11), 4 + R(8), x > 93 && x < 183 ? "#190f2111" : "#190f2199");
        }
        for (let x of [96, 213, 227]) {
          rect(x, 0, 6, 65, "#221526");
          rect(x, 0, 1, 60, "#74352b");
        }
        for (let x of [86, 214]) for (let i = 0; i < 4; i++) rect(x, 3 + i * 15, 15, 3, "#251323");
        line(102, 0, 119, 0, "#351d25");
        for (let j = 0; j < 9; j++) line(196 + j, 0, 219 + j, 26, "#211528");
        lamp(202, 17, 19);
        lamp(110, 19, 20);
        for (let i = 0; i < 25; i++) {
          const x = 88 + i * 7,
            y = 60 + R(2);
          rect(x, y, 7, 23, "#201424");
          rect(x, y, 6, 9, "#673331");
          rect(x, y, 6, 1, "#d98445");
          rect(x, y + 3, 3 + R(3), 1, "#874737");
          rect(x, y + 10, 7, 1, "#aa6040");
        }
        for (let x of [119, 152, 185, 218]) {
          rect(x, 66, 6, 18, "#1b1221");
          rect(x - 1, 65, 8, 2, "#854435");
          rect(x - 1, 65, 8, 1, "#cb774b");
        }
        sprite("crate", 130, 64, 1.4);
        sprite("crate", 136, 64);
        sprite("propChest", 202, 64, 1.5);
        glow(202, 53, 15, "#ff98265c");
        star(202, 50, "#ffcb59", 1);

        for (let i = 0; i < 7; i++) {
          let x = R(W),
            y = 75 + R(9);
          rect(x, y, 3 + R(7), 1, "#fe905238");
        }
      }
      function oval(x, y, w, h, c) {
        for (let i = -h; i <= h; i++) {
          const d = Math.round(w * Math.sqrt(1 - (i * i) / (h * h)));
          rect(x - d, y + i, d * 2 + 1, 1, c);
        }
      }
      function fireflies(x, y, w, h, n, col) {
        for (let i = 0; i < n; i++) {
          const a = phase + i * 7.5,
            u = x + R(w) + Math.sin(a) * 2,
            v = y + R(h) + Math.cos(a);
          glow(u, v, 4, col + "60");
          dot(u, v, col);
          if (i % 7 === 0 && Math.sin(a) > 0.25) star(u, v, col, 1);
        }
      }
      function canopy(x, y, w, h, pal) {
        for (let i = 0; i < 60; i++) {
          const a = R(w * 2) - w,
            b = R(h * 2) - h;
          if ((a * a) / (w * w) + (b * b) / (h * h) > 1) continue;
          const d = 2 + R(6);
          oval(
            x + a,
            y + b,
            d,
            Math.round(d * 0.65),
            pal[Math.min(pal.length - 1, Math.floor((((h - b) * 0.5) / h) * pal.length))],
          );
        }
      }
      function moon(x, y, r, col, bg) {
        disc(x, y, r, col);
        disc(x - r * 0.45, y - r * 0.35, r - 1, bg);
        glow(x, y, r * 2 + 4, col + "42");
      }
      function lantern(x, y, red = false) {
        const rim = red ? "#d24738" : "#b7642c";
        rect(x - 2, y, 5, 9, "#2d1b35");
        rect(x - 3, y + 1, 7, 6, rim);
        rect(x - 2, y + 1, 5, 6, red ? "#ff7035" : "#ffbd42");
        rect(x - 1, y + 2, 3, 4, "#fff9a3");
        glow(x, y + 4, 12 + Math.sin(phase + x), "#ff8d438c");
      }
      function island(x, y, w, base, lit, edge) {
        for (let i = -w; i <= w; i++) {
          const d = Math.floor((i / w) ** 4 * 8),
            k = y + d + R(2);
          rect(x + i, k, 1, H, base);
          rect(x + i, k, 1, 3 + R(5), lit);
          rect(x + i, k, 1, 1 + R(3), edge);
        }
      }
      function moonfall() {
        grad(0, 59, ["#141a45", "#265484", "#54cdcc"]);
        stars(66, 27, phase);
        moon(184, 10, 7, "#fffad0", "#214271");
        ridge(40, 10, "#2a5680", "#5b9bb0");
        for (let i = 0; i < W; i += 3) pine(i, 54, 6 + R(17), "#1e4862", "#306173");
        for (const x of [0, 40, 84, 112, 125, 219, 234]) {
          rect(x - 12, 22 + R(8), 25, 35, "#112538");
          for (let k = 0; k < 10; k++) rect(x - 12 + R(23), 24 + R(10), 1 + R(4), 32, "#164155");
        }
        water(54, ["#43c8c4", "#166886", "#172945"], 177, phase);
        for (const [x, w, y] of [
          [116, 9, 28],
          [197, 15, 30],
          [213, 4, 30],
        ]) {
          rect(x - 1, y - 1, w + 2, 2, "#b0fff0");
          for (let j = 0; j < w; j++) {
            const col = ["#55bbce", "#6ce6e1", "#3baac7", "#8df2df"][R(4)];
            rect(x + j, y, 1, 54 - y, col);
            for (let k = 0; k < 2; k++) rect(x + j, y + ((t * 3 + R(24)) % 24), 1, 3, "#e1fff979");
          }
          glow(x + w / 2, 54, 14, "#7fffffb5");
          for (let i = 0; i < 24; i++)
            oval(
              x - 3 + R(w + 6),
              54 + R(3) + Math.round(Math.sin(phase + i)),
              1 + R(4),
              1,
              i % 2 ? "#baffed" : "#77dfdd",
            );
        }
        for (let u = -36; u <= 36; u++)
          for (let v = 0; v <= 36; v++) {
            const r = Math.sqrt(u ** 2 + v ** 2),
              a = (Math.atan2(v, u) * 15) / Math.PI;
            if (r < 28 || r > 36) continue;
            let color = Math.floor(a) % 2 ? "#2d5974" : "#35657b";
            if (a % 1 < 0.065 || r < 29) color = "#0d2139";
            else if (r > 34) color = "#69b5ad";
            else if (r < 31) color = "#1a3954";
            dot(163 + u, 50 - v, color);
          }
        for (let i = 0; i < 45; i++) {
          const a = R(315) / 100,
            x = 163 + 35 * Math.cos(a),
            y = 50 - 35 * Math.sin(a);
          if (x > 155 && x < 172) continue;
          rect(x, y, R(4) + 1, 1 + R(5), "#185152");
          dot(x, y, "#5bba9c");
        }
        for (let i = -5; i <= 5; i++) {
          rect(158 + Math.abs(i), 16 + i, 11 - Math.abs(i) * 2, 1, "#152943");
          dot(163 + Math.round((5 - Math.abs(i)) * 0.65), 16 + i, "#91fcea");
          dot(163 - Math.round((5 - Math.abs(i)) * 0.65), 16 + i, "#91fcea");
        }
        dot(163, 16, "#fffeb6");
        glow(163, 16, 12, "#54feff99");
        for (const x of [131, 195]) {
          rect(x - 4, 45, 9, 13, "#172a43");
          rect(x - 6, 47, 13, 2, "#417287");
          rect(x - 6, 56, 13, 2, "#4b909a");
          rect(x - 1, 45, 2, 8, "#5a96a3");
        }
        for (const x of [8, 45, 81, 103, 225, 233]) {
          rect(x - 3, 0, 8, 71, "#101931");
          for (let i = 0; i < 6; i++) line(x, 44 + i, x + (x > 130 ? -1 : 1) * 25, 9 + i, "#101931");
          canopy(x, 9, 31, 15, ["#131933", "#1b2245", "#343056", "#524078"]);
          for (let i = 0; i < 11; i++) {
            const u = x - 24 + R(50),
              d = 7 + R(27);
            rect(u, 9, 1, d, "#14223b");
            for (let j = 0; j < d; j += 2)
              rect(u + R(3) - 1, 10 + j, 2, 2, ["#342358", "#564091", "#9575de"][Math.floor((3 * j) / d)]);
          }
        }
        for (let i = 0; i < 18; i++) {
          const x = R(W),
            y = 59 + R(21);
          oval(x, y, 4, 1, "#318777");
          if (i % 3 === 0) {
            rect(x - 1, y - 2, 3, 2, "#ff8ac2");
            dot(x, y - 2, "#ffedd0");
          }
        }
        island(161, 63, 38, "#112039", "#1b4851", "#519879");
        flecks(50, 73, 9, ["#326062", "#1d5259", "#122633"]);
        for (const x of [124, 196]) {
          rect(x - 3, 57, 7, 13, "#132039");
          rect(x - 4, 57, 9, 2, "#59898a");
          lantern(x, 49);
        }
        fireflies(101, 23, 123, 48, 30, "#abfff0");
      }
      function glowcapGrove() {
        grad(0, H, ["#141637", "#38638b", "#62cdbd"]);
        for (let i = 0; i < 19; i++) {
          const x = R(W);
          rect(x, 0, 1 + R(5), 50, "#13244480");
          canopy(x, 0, 10, 8, ["#11213a", "#132b54"]);
        }
        for (const x of [0, 17, 104, 118]) rect(x - 3, 0, 8, 53, "#11152c");
        ridge(43, 4, "#132b40", "#63ad97");
        flecks(70, 45, 11, ["#214052", "#277273", "#424472"]);
        for (const [x, y, r] of [
          [18, 23, 13],
          [105, 16, 15],
          [34, 35, 8],
          [88, 32, 10],
          [9, 43, 8],
          [98, 44, 6],
          [80, 47, 4],
        ]) {
          rect(x - 2, y, 4, 48 - y, "#646099");
          rect(x - 1, y, 2, 47 - y, "#a7b4d6");
          glow(x, y, r + 9, "#a970ffaa");
          for (let i = 0; i < r; i++) {
            const w = Math.round(Math.sqrt(r * r - i * i));
            rect(
              x - w,
              y - i,
              2 * w,
              1,
              i < 2 ? "#ffd5fa" : i < r * 0.4 ? "#7133ad" : i < r * 0.8 ? "#b453d6" : "#ee94e6",
            );
          }
          for (let i = -1; i <= 1; i++) rect(x + i * Math.round(r * 0.5), y - r * 0.5 + Math.abs(i), 2, 2, "#ffe0e0");
          oval(x, y + 1, r, 1, "#ffe9b9");
        }
        island(61, 46, 22, "#1a1935", "#314464", "#50d2af");
        fireflies(0, 10, 120, 38, 37, "#ffe079");
      }
      function cottage(x, y, s, roof, wall) {
        rect(x - 6 * s, y - 7 * s, 12 * s, 7 * s, wall);
        for (let j = 0; j < 7 * s; j++)
          rect(x - 8 * s + j, y - 7 * s - j, 16 * s - 2 * j, 1, j === 0 ? "#683338" : roof);
        rect(x - s, y - 4 * s, 2 * s, 4 * s, "#503236");
        for (const u of [-4, 3]) rect(x + u * s, y - 5 * s, s * 1.5, s * 2, "#ffe293");
      }
      function harvestHill() {
        grad(0, 52, ["#317ca5", "#7fd3dd", "#ffecb6"]);
        for (const x of [18, 84, 131, 220]) {
          for (let j = 0; j < 16; j++) oval(x - 16 + R(38), 16 + R(10), 4 + R(11), 2 + R(5), "#fff5da");
          rect(x - 23, 24, 56, 4, "#ffeac5");
        }
        clouds(11, 25, "#ffffe567");
        ridge(36, 8, "#638f89", "#8daca0");
        ridge(43, 5, "#708944", "#b0bf5e");
        for (const x of [132, 143, 218, 233]) cottage(x, 46 + R(3), 1, "#b54c33", "#ffe6b2");
        ridge(47, 3, "#c09538", "#ffe48b");
        const x = 192,
          y = 23;
        for (let j = 0; j < 25; j++) {
          const w = 7 + Math.floor(j / 6);
          rect(x - w, 23 + j, 2 * w, 1, "#a86847");
          rect(x - w, 23 + j, w + 4, 1, "#ffdc96");
          rect(x - w, 23 + j, 2, 1, "#fff3bb");
        }
        rect(x - 2, 40, 4, 7, "#612e30");
        rect(x - 5, 32, 3, 4, "#754536");
        for (let j = 0; j < 11; j++) {
          rect(x - 11 + j, 24 - j, 22 - j * 2, 1, j < 2 ? "#653438" : "#a5382b");
          rect(x - 11 + j, 24 - j, 6 - j * 0.45, 1, "#ed7a39");
        }
        for (let i = 0; i < 4; i++) {
          const a = phase / 4 + 0.42 + (i * Math.PI) / 2,
            c = Math.cos(a),
            s = Math.sin(a);
          for (let u = -21; u <= 21; u++)
            for (let v = -21; v <= 21; v++) {
              const r = Math.round(u * c + v * s),
                w = Math.round(-u * s + v * c);
              if (r < 4 || r > 20 || w < 0 || w > 4) continue;
              dot(x + u, y + v, w === 0 || w === 4 || r % 5 === 0 ? "#914632" : "#fff7c3");
            }
          line(x, y, x + c * 21, y + s * 21, "#592e2b");
        }
        disc(x, y, 2, "#512738");
        dot(x, y, "#ffd679");
        for (let i = 0; i < 5; i++) {
          const u = 145 + i * 5,
            v = 14 + Math.sin(i * 1.8) * 3,
            k = Math.sin(phase + i) > 0 ? 1 : -1;
          line(u - 2, v - k, u, v, "#394963");
          line(u, v, u + 2, v - k, "#394963");
        }
        ridge(50, 3, "#b87327", "#ffd254");
        for (let i = 0; i < 500; i++) {
          const u = R(W),
            v = 52 + R(18);
          line(u, v, u + Math.sin(phase + u * 0.15), v - 4, ["#e59b29", "#ffcd45", "#ffdf81"][R(3)]);
        }
        for (const x of [0, 34, 93, 119, 228, 239]) {
          rect(x - 3, 9, 6, 60, "#513226");
          canopy(x, 13, 24, 22, ["#354425", "#657328", "#9ca22f", "#e6be35"]);
        }
        rect(0, 0, 114, H, "#17183355");
        const shade = g.createLinearGradient(114, 0, 150, 0);
        shade.addColorStop(0, "#17183355");
        shade.addColorStop(1, "#17183300");
        rect(114, 0, 36, H, shade);
        for (let x = 116; x < W; x += 18) {
          rect(x, 50, 4, 18, "#643933");
          rect(x, 50, 3, 2, "#ffdc93");
          for (let j = 0; j < 2; j++) {
            rect(x, 54 + j * 6, 18, 3, "#854831");
            rect(x, 54 + j * 6, 17, 1, "#ec994e");
          }
        }
        ridge(64, 2, "#6e7529", "#b9b847");
        flecks(220, 65, 18, ["#46582e", "#ada530", "#d5bd4b"]);
        oval(160, 68, 26, 4, "#b0833b");
        for (let i = 0; i < 95; i++) {
          const u = R(W),
            v = 66 + R(17);
          if (u > 141 && u < 182) continue;
          rect(u, v - 4, 1, 6, "#485d28");
          oval(u, v - 4, 2, 1, i % 3 ? "#f44e21" : "#fffdb9");
          dot(u, v - 4, "#ffb121");
        }
      }
      function amberBridge() {
        grad(0, 47, ["#408ab9", "#afe4d6", "#fff3b3"]);
        clouds(8, 14, "#fff8c9");
        ridge(26, 5, "#80af92", "#bfd88d");
        for (const x of [8, 19, 30, 84, 104, 119]) {
          rect(x - 2, 5, 4, 42, "#634137");
          canopy(x, 14, 14, 16, ["#a34026", "#ce5522", "#e68c23", "#ffca40"]);
        }
        water(36, ["#71d7d7", "#3289a9", "#185274"], 53, phase);
        for (let x = 0; x < W; x++) {
          const y = Math.round(46 + 4 * ((x - 60) / 60) ** 2);
          const h = 17 - Math.sqrt(Math.max(0, 11 ** 2 - (x - 60) ** 2 * 0.14));
          rect(x, y, 1, h, "#534043");
          rect(x, y, 1, h - 2, x % 9 === 0 ? "#715752" : "#bc9070");
          rect(x, y, 1, 2, "#ffe7a2");
        }
        for (const x of [0, 16, 32, 88, 104]) {
          rect(x, 40, 17, 2, "#88422d");
          rect(x, 39, 17, 1, "#ffc570");
        }
        for (const x of [13, 30, 46, 74, 90, 106]) {
          rect(x - 2, 36, 4, 12, "#6a4234");
          rect(x - 3, 36, 6, 2, "#d38a42");
        }
        glow(60, 33, 19, "#fff09550");
        star(61, 17, "#fffbce", 2);
        for (let i = 0; i < 27; i++) {
          const x = R(W);
          if (x < 38 || x > 80) rect(x, Math.sin(i + phase) * 2 + R(44), 2, 1, "#ffce48");
        }
      }
      function lanternQuay() {
        grad(0, 48, ["#17173c", "#5e3773", "#d36a79", "#ffb478"]);
        stars(83, 30, phase);
        disc(161, 24, 10, "#ffe8b2");
        glow(161, 24, 25, "#ff997054");
        clouds(17, 34, "#ffac773b");
        ridge(39, 8, "#774562", "#a85466");
        for (let i = 0; i < W; i += 9) {
          const y = 38 + R(9);
          rect(i, y, 10, 20, "#482e4b");
          for (let j = 0; j < 6; j++) rect(i + j - 1, y - j, 12 - 2 * j, 1, "#42233f");
          for (let j = 0; j < 3; j++) rect(i + 1 + j * 3, y + 1, 1, 2, j % 2 ? "#ffcf74" : "#df7755");
        }
        for (const x of [94, 190, 208]) {
          const n = x === 190 ? 3 : 2;
          rect(x - 6, 19 + (3 - n) * 9, 13, 27, "#412344");
          for (let k = 0; k < n; k++) {
            const y = 39 - k * 9,
              w = 14 - k * 2;
            rect(x - w + 4, y, w * 2 - 7, 7, "#331c39");
            for (let j = 0; j < 4; j++) rect(x - 6 + j * 4, y + 2, 2, 3, "#ffb24f");
            for (let j = -w; j <= w; j++) {
              const h = Math.round(5 * (1 - Math.abs(j / w)) ** 3 + 2 * (j / w) ** 6);
              rect(x + j, y - h, 1, h + 1, "#2c1932");
              dot(x + j, y - h, "#b3504c");
            }
          }
          rect(x, 36 - n * 9, 1, 10, "#2c1932");
        }
        water(46, ["#d3636b", "#512952", "#2b2444", "#191730"], 154, phase);
        for (let i = 0; i < 76; i++) {
          const x = R(W),
            y = 46 + R(19);
          rect(x + Math.sin(phase + i), y, 1 + R(5), 1, i % 3 ? "#fe955987" : "#ffce798c");
        }
        for (const x of [118, 210, 221, 226]) {
          rect(x - 2, 0, 5, 74, "#28172d");
          rect(x - 2, 0, 1, 67, "#853738");
        }
        for (let j = 0; j < 8; j++) {
          const x = j * 35 + 5,
            y = 2 + Math.sin((x - 18) / 64) * 9;
          if (j > 0) line(x - 35, 2 + Math.sin((x - 53) / 64) * 9, x, y, "#200f28");
          const l = j % 2 === 0 ? 6 : 2;
          rect(x, y, 1, l + 2, "#241127");
          lantern(x, y + l, j % 2 === 0);
        }
        for (let x = 85; x < W; x += 16) {
          const y = 60 + R(2);
          rect(x, y, 16, 24, "#211227");
          rect(x, y, 15, 9, "#884045");
          rect(x, y, 15, 1, "#ff9955");
          rect(x, y + 7, 15, 1, "#562236");
          rect(x + R(6), y + 3, 5, 1, "#ad5542");
          rect(x, y + 10, 15, 2, "#55263a");
        }
        for (const x of [100, 128, 204, 230]) {
          rect(x - 3, 56, 7, 26, "#211324");
          rect(x - 3, 57, 2, 12, "#913b3c");
          rect(x - 4, 56, 9, 2, "#e9864c");
          rect(x - 4, 59, 9, 3, "#5b3035");
        }
        oval(162, 67, 11, 1, "#411d2f");
        rect(192, 29, 20, 2, "#261028");
        rect(195, 30, 1, 5, "#261028");
        lantern(195, 34, true);
        glow(195, 38, 20, "#ff6d3670");
        for (let i = 0; i < 7; i++) {
          const x = R(88) + 105,
            y = 49 + R(8) + Math.sin(phase + i);
          rect(x - 3, y, 7, 1, "#ffb862");
          rect(x - 1, y - 2, 3, 2, "#ffdd79");
          dot(x, y - 3, "#fffde2");
          glow(x, y, 5, "#ff863992");
        }
      }
      function crystalMine() {
        grad(0, 55, ["#130d24", "#412151", "#c25a96"]);
        for (let i = 0; i < W; i += 3) {
          const h = 4 + R(17);
          for (let j = 0; j < h; j++) rect(i + j * 0.09, j, 5 * (1 - j / h), 1, "#251630");
        }
        for (const u of [11, 31, 89, 109]) {
          rect(u, 4, 5, 44, "#211326");
          rect(u, 4, 1, 40, "#9a4e47");
          for (let j = 0; j < 4; j++) line(u, 22 + j, u + (u < 50 ? 14 : -14), 6 + j, "#402039");
        }
        rect(0, 5, W, 4, "#30172a");
        rect(0, 9, W, 1, "#79424a");
        rect(73, 10, 1, 8, "#17142e");
        lantern(73, 16);
        rect(0, 44, W, 12, "#2d1632");
        flecks(86, 46, 10, ["#84395d", "#b06178", "#1d1231"]);
        for (const [u, y, h, lean] of [
          [15, 47, 25, -6],
          [22, 46, 34, 4],
          [30, 47, 15, 8],
          [89, 47, 17, -6],
          [97, 47, 22, 3],
          [102, 49, 11, 7],
        ]) {
          glow(u, y - h / 2, h * 0.78, "#2cf3ff81");
          for (let i = 0; i < h; i++) {
            const w = Math.round(Math.min(4, (h - i) * 0.65)),
              x = u + (lean * i) / h;
            rect(x - w, y - i, w * 2, 1, "#2185c6");
            rect(x - w, y - i, w, 1, "#47dae9");
            dot(x - w, y - i, "#b0fff5");
            if (i > h - 6) rect(x - w, y - i, w, 1, "#e4fff4");
          }
          star(u + lean, y - h, "#e9fff9", 1 + Math.round(Math.sin(phase + u)));
        }
        for (let i = 0; i < 6; i++) {
          const x = R(40) + 39;
          rect(x, 50, 5, 1, "#b67588");
        }
        fireflies(14, 17, 94, 32, 13, "#fff5c2");
      }
      function snowfall(n) {
        for (let i = 0; i < n; i++) {
          const age = (t + i) % 8;
          const y = (R(H) + age * 2) % H;
          const x = R(W) + Math.round(Math.sin(phase + i) * 2);
          g.globalAlpha = Math.min(1, age / 2, (7 - age) / 2);
          dot(x, y, i % 3 ? "#ddf8ff78" : "#fff");
        }
        g.globalAlpha = 1;
      }
      function peak(x, y, w, base, shadow, snow) {
        for (let i = -w; i <= w; i++) {
          const h = Math.round(y + Math.abs(i) * 1.1 + Math.sin(i * 0.6) * 1.1 + R(2));
          rect(x + i, h, 1, H, i < 0 ? base : shadow);
          if (h - y < 16)
            rect(x + i, h, 1, 1 + R(3) + Math.round(Math.abs(Math.sin(i / 4)) * 4), i < 0 ? snow : "#7b95b9");
        }
      }
      function spruce(x, y, h) {
        pine(x, y, h, "#142443", "#264263");
        for (let j = 5; j < h - 3; j += 5)
          for (let i = 0; i < 1 + j * 0.16; i++) {
            rect(x - i, y - h + j + i * 0.47, 2, 1, i % 3 ? "#b0d7ef" : "#779dc3");
            dot(x + i, y - h + j + i * 0.47, "#779dc3");
          }
      }
      function frostwatch() {
        grad(0, 54, ["#0e1643", "#166493", "#7ecbdb"]);
        for (let x = 0; x < W; x++) {
          const y = 20 + 9 * Math.sin(x / 36 + Math.sin(phase) * 0.12) + 3 * Math.cos(x / 9);
          for (let j = 0; j < 26; j++) {
            g.globalAlpha = 0.55 * (j / 26) ** 2 * (0.7 + 0.22 * Math.sin(x / 7));
            dot(x, y - 26 + j, "#5cfeca");
          }
        }
        g.globalAlpha = 1;
        stars(99, 27, phase);
        peak(120, 12, 50, "#6895b6", "#364e83", "#e1edff");
        peak(153, 27, 35, "#5581a8", "#304471", "#d8e7ff");
        peak(229, 15, 36, "#6c9fc1", "#3d568b", "#d9eeff");
        ridge(46, 6, "#283861", "#859dbf");
        for (const [x, y, w] of [
          [182, 29, 5],
          [195, 13, 6],
          [206, 24, 5],
          [216, 32, 3],
        ]) {
          rect(x - w, y, w * 2, 44 - y, "#3e5070");
          rect(x - w, y, w, 44 - y, "#7192ac");
          for (let j = 0; j < y - 2 && j < 2 * w; j++) {
            const k = w - Math.round(j * 0.55);
            rect(x - k - 1, y - j, 2 * k + 3, 1, "#1e2b53");
            rect(x - k - 1, y - j, 2, 1, "#d0e8f6");
          }
          for (let j = 0; j < 2; j++)
            for (const u of [-3, 1]) {
              rect(x + u, y + 4 + j * 6, 2, 3, "#162342");
              rect(x + u, y + 5 + j * 6, 1, 2, "#ffbb53");
            }
        }
        for (let x = 178; x < 222; x += 4) {
          rect(x, 39, 3, 3, "#364666");
          rect(x, 39, 3, 1, "#dae8ff");
        }
        rect(178, 42, 44, 4, "#364666");
        ridge(47, 3, "#203357", "#99bbdc");
        for (let i = 0; i < W; i += 4) pine(i, 61, 7 + R(14), "#172941", "#305074");
        for (const x of [12, 54, 89, 110, 124, 224, 236]) spruce(x, 68, 27 + R(47));
        ridge(63, 3, "#718bb0", "#c3dbe4");
        oval(161, 66, 35, 3, "#b7d1e7");
        flecks(78, 68, 14, ["#5a759d", "#d3e9fa", "#96aecd"]);
        for (const x of [129, 201]) {
          rect(x - 2, 53, 5, 15, "#321e2b");
          rect(x - 5, 51, 11, 5, "#482031");
          rect(x - 6, 54, 13, 1, "#915037");
          glow(x, 50, 18, "#ffa2399c");
          for (let i = -3; i <= 3; i++) {
            const h = 5 + Math.round(3 * Math.cos(phase * 2 + i)) + R(4);
            rect(x + i, 52 - h, 1, h, "#ff8633");
            rect(x + i, 51 - h * 0.6, 1, h * 0.6, "#ffed7c");
          }
        }
        snowfall(140);
      }
      function snowboundInn() {
        grad(0, 48, ["#4d406a", "#cc7b8a", "#ffe29e"]);
        disc(51, 20, 8, "#ffe5b0");
        clouds(6, 20, "#ffe39760");
        ridge(28, 7, "#705272", "#ffd8c2");
        for (let x = 0; x < W; x += 4) pine(x, 43, 9 + R(15), "#43314e", "#7c5370");
        for (const x of [3, 14, 29, 110, 119]) spruce(x, 50, 23 + R(22));
        ridge(44, 2, "#bba4be", "#ffddce");
        rect(94, 13, 4, 14, "#4c2d43");
        for (let i = 0; i < 6; i++) {
          const p = (i + (t / 8) * 6) % 6;
          oval(96 + p * 1.3 + Math.sin(p), 12 - p * 2, Math.round(1 + p * 0.45), 1, "#ffe0d659");
        }
        cottage(88, 43, 2, "#743644", "#78434a");
        for (let i = 0; i < 15; i++) {
          rect(72 + i, 29 - i, 33 - 2 * i, 1, i % 3 ? "#643949" : "#7e4750");
          rect(72 + i, 29 - i, 3, 2, "#ffe0d5");
          rect(103 - i, 29 - i, 3, 2, "#ffe0d5");
        }
        rect(86, 23, 5, 5, "#ffd486");
        rect(88, 22, 1, 6, "#713f38");
        rect(86, 25, 5, 1, "#713f38");
        rect(73, 29, 32, 2, "#f7d7df");
        rect(88, 35, 1, 8, "#ae7452");
        rect(85, 42, 7, 2, "#603848");
        rect(83, 44, 11, 1, "#764254");
        for (const x of [81, 95]) glow(x, 35, 10, "#ff9e44bc");
        flecks(38, 47, 9, ["#96799b", "#ffdfd0"]);
        snowfall(60);
      }
      function trail() {
        grad(0, 52, ["#242446", "#795178", "#f28b69", "#ffdb84"]);
        glow(186, 32, 48, "#ffad56c0");
        disc(186, 32, 12, "#fff2b3");
        clouds(21, 33, "#ffe0a93d");
        ridge(39, 9, "#ae636b", "#fa9a69");
        ridge(45, 7, "#744962", "#cf775d");
        for (let x = 0; x < W; x += 3) pine(x, 54, 6 + R(11), "#493a55");
        for (const x of [0, 12, 20, 41, 74, 93, 115, 128, 136, 213, 219, 234, 240]) {
          pine(x, 60, 26 + R(39), "#222439", "#443345");
        }
        ridge(55, 5, "#2c343c", "#916044");
        flecks(120, 56, 26, ["#976242", "#283540", "#58503d"]);
        for (let j = 0; j < 33; j++) {
          const x = 174 + 12 * Math.cos(j / 5) - j * 0.48;
          const w = 2 + j * 0.88;
          rect(x - w, 50 + j, 2 * w, 1, j < 9 ? "#f3ae63" : j < 19 ? "#c67949" : "#814544");
          rect(x - w + R(2 * w), 50 + j, 1 + R(4), 1, "#ffe68b75");
        }
        for (const x of [0, 21, 61, 95, 109, 225, 238]) pine(x, 80, 66 + R(39), "#151827", "#302334");
        for (let i = 0; i < 95; i++) {
          const x = R(W);
          if (x > 127 && x < 191) continue;
          const y = 61 + R(22);
          line(x, y, x - 1, y - R(5), "#797337");
          if (i % 3 === 0) dot(x - 1, y - 4, i % 2 ? "#ffbf59" : "#f39a85");
        }
        rect(202, 33, 4, 36, "#351e2c");
        rect(202, 33, 1, 35, "#a65d3e");
        for (let i = 0; i < 9; i++) {
          const tip = 4 - Math.abs(4 - i);
          rect(192, 36 + i, 23 + tip, 1, i === 0 ? "#ffb854" : i < 7 ? "#884034" : "#351e2c");
        }
        line(199, 39, 210, 39, "#f6c77b");
        line(208, 37, 210, 39, "#f6c77b");
        line(208, 41, 210, 39, "#f6c77b");
        lamp(196, 49);
        glow(162, 54, 28, "#ffcf604f");
        for (let i = 0; i < 24; i++) {
          const x = 120 + R(94),
            y = 29 + R(42);
          const a = (i + t) * Math.PI / 2;
          dot(x + Math.sin(a), y + Math.cos(a), i % 3 ? "#ffdc72" : "#ff9f4d");
        }
        for (const [x, y, offset] of [[144, 38, 0], [162, 21, 1], [178, 45, 2]]) {
          const phase = (t + offset) % 4;
          star(x, y, "#fff1a3", [1, 2, 1, 0][phase]);
        }
      }
      function forest() {
        grad(0, 38, ["#614065", "#dc7862", "#ffd890"]);
        glow(76, 19, 24, "#ffcf74af");
        disc(76, 19, 9, "#fff1b0");
        clouds(6, 25, "#ffeca94a");
        ridge(30, 6, "#ad6361", "#d67661");
        for (let j = 0; j < W; j += 3) pine(j, 40, 5 + R(10), "#794859");
        for (let x of [2, 9, 18, 30, 39, 91, 100, 109, 116, 121]) pine(x, 49, 16 + R(31), "#352942", "#65414b");
        ridge(44, 3, "#583238", "#97503c");
        flecks(110, 45, 11, ["#351f32", "#744035", "#c5713e"]);
        glow(60, 37, 30, "#ffb452a8");

        for (let i = 0; i < 15; i++) {
          let v = R(30);
          dot(35 + R(50), 45 - ((v + t * 0.26) % 32), "#ffdf76");
        }
        star(61, 12 + Math.sin(t * 0.3), "#ffe57d", 2);
      }
      function lake() {
        grad(0, 36, ["#163855", "#3d90a3", "#f6c98d"]);
        disc(82, 21, 7, "#ffe7ab");
        clouds(6, 24, "#ffeec649");
        ridge(27, 7, "#3f6572", "#769197");
        for (let i = 0; i < W; i += 3) pine(i, 34, 3 + R(6), "#194657");
        for (let x of [2, 8, 15, 20, 105, 112, 118]) pine(x, 34, 10 + R(23), "#102d44", "#1a4052");
        water(34, ["#4aadb7", "#277289", "#143251"], 80);
        for (let i = 0; i < 6; i++) {
          rect(i * 10, 42, 10, 5, "#351e2d");
          rect(i * 10, 42, 9, 3, "#955038");
          rect(i * 10, 42, 9, 1, "#eda966");
          if (i % 2 === 1) rect(i * 10 + 2, 47, 3, 10, "#3c2230");
        }
        sprite("crate", 19, 43, 1.3);
        line(47, 38, 67, 13, "#271930");
        line(48, 38, 67, 14, "#fcd775");
        line(67, 13, 83, 26, "#ffedb4");
        ahi(84, 28 + Math.round(Math.sin(t * 1.2)));
        star(74, 27, "#fff8c6", 1);
        sprite("petFrog", 8, 43);
        for (let x of [105, 112, 116, 120]) line(x, 55, x - 2, 38 + R(14), "#0b273c");
      }
      function camp(snow) {
        grad(0, 58, ["#09122f", "#172749", "#34507f", "#a78ab6"]);
        for (let x = 0; x < W; x++) {
          const y = 18 + Math.sin(x * 0.04 + t * 0.045) * 8 + Math.sin(x * 0.12) * 1.9;
          let a = g.createLinearGradient(0, y - 17, 0, y + 3);
          a.addColorStop(0, "#39d59a00");
          a.addColorStop(0.78, "#4cfed449");
          a.addColorStop(1, "#88ffe900");
          rect(x, y - 17, 1, 21, a);
        }
        stars(85, 36);
        disc(156, 18, 8, "#fff3c1");
        disc(153, 15, 7, "#20345d");
        glow(158, 18, 19, "#fff3cd45");
        ridge(45, 14, "#393866", "#b7b4d4");
        ridge(51, 9, "#34345e", "#888cb6");
        for (let x = 0; x < W; x += 3) pine(x, 60, 9 + R(18), "#222342", "#454568");
        for (let x of [0, 7, 21, 36, 42, 69, 175, 185, 204, 220, 236]) {
          let h = 28 + R(30);
          pine(x, 62, h, "#15172f", "#333658");
          if (snow)
            for (let j = 5; j < h - 4; j += 5)
              for (let i = 0; i < j * 0.23; i++) rect(x - i, 62 - h + j + i * 0.6, 2, 1, "#9b9ec5");
        }
        ridge(59, 3, "#737498", "#c1c5de");
        ridge(66, 3, "#38365f", "#6b6797");
        flecks(90, 68, 14, ["#41456d", "#5c5882", "#252544"]);
        glow(120, 66, 42, "#ff975873");
        sprite("tent", 78, 64, 1.4);
        if (snow) sprite("tentSnow", 78, 64, 1.4);
        lamp(94, 48, 8);
        sprite("petFoxAsleep", 101, 70, 1.25);
        sprite("petDogAsleep", 157, 70, 1.1);

        fire(120, 70, 1.28);
        if (snow)
          for (let i = 0; i < 120; i++) {
            dot(R(W), R(H) + Math.sin(t * 1.57 + i), i % 4 ? "#fffbe37a" : "#fffaff");
          }
      }
      function meadow() {
        grad(0, 58, ["#2e688e", "#80babc", "#ffe298"]);
        disc(146, 29, 11, "#fff2bc");
        glow(146, 29, 32, "#ffdc79ad");
        clouds(20, 30, "#ffedc181");
        ridge(42, 12, "#6d917f", "#afae73");
        ridge(47, 7, "#436c62", "#89a464");
        for (let i = 0; i < 9; i++) {
          const x = 98 + i * 10,
            y = 44 + R(6);
          rect(x, y - 5, 7, 8, "#ddae77");
          for (let j = 0; j < 5; j++) rect(x - 1 + j, y - 5 - j, 9 - 2 * j, 1, "#994b37");
          rect(x + 2, y - 3, 2, 4, "#733d3f");
        }
        ridge(52, 3, "#7f983d", "#c1bf58");
        for (let i = 0; i < 14; i++) rect(128 + i * 2, 52 + i, 11 + i * 2, 1, "#eec16f");
        for (let x of [10, 40, 79, 94, 113, 213, 228, 239]) {
          let y = 55 + R(8);
          rect(x, y - 30, 4, 30, "#563c34");
          for (let i = 0; i < 28; i++) {
            let a = x - 15 + R(30),
              b = y - 27 - R(18);
            disc(a, b, 4 + R(6), ["#485f33", "#718135", "#8e9c35", "#aab039"][Math.floor((y - b - 27) / 5)]);
          }
        }
        ridge(65, 3, "#374935", "#6b762f");
        flecks(125, 66, 18, ["#769038", "#526534", "#24382f"]);
        for (let i = 0; i < 35; i++) {
          let x = R(W),
            y = 65 + R(14);
          rect(x, y, 1, 3, "#79883e");
          dot(x, y, i % 2 ? "#faae41" : "#ffe6bc");
        }
        sprite("innSign", 204, 68, 1.45);

        for (let i = 0; i < 3; i++) {
          let x = 117 + i * 7,
            y = 18 - 3 * (i % 2);
          line(x - 2, y - 1, x, y, "#524b46");
          line(x, y, x + 2, y - 1, "#524b46");
        }
      }

      function forge() {
        grad(0, H, ["#271c34", "#703736", "#361e2b"]);
        for (let y = 0; y < 46; y += 6)
          for (let x = -(y % 12); x < W; x += 12) rect(x, y, 11, 5, ["#422031", "#542937", "#592f37"][R(3)]);
        for (let x of [8, 98, 113]) {
          rect(x, 0, 5, 48, "#2b1722");
          rect(x, 0, 1, 48, "#784031");
        }
        for (let x of [40, 88]) {
          rect(x, 3, 22, 2, "#221320");
          rect(x, 6, 2, 12, "#1f121e");
        }
        disc(27, 31, 18, "#251320");
        rect(9, 31, 36, 16, "#251320");
        disc(27, 33, 14, "#ae4231");
        rect(13, 33, 28, 14, "#db532a");
        glow(27, 35, 24, "#ff7c26bc");
        fire(27, 45, 1.8);
        lamp(94, 10, 12);
        rect(0, 45, W, 12, "#3a1f2c");
        flecks(34, 47, 9, ["#844337", "#2b1b2b"]);
        const hit = t === 1;

        sprite("anvilSmall", 69, 49, 1.7);
        sprite("smithBar1", 73, 40, 1.7);
        sprite(hit ? "smithHammer3" : "smithHammer1", hit ? 71 : 66, hit ? 40 : 34, 1.7);
        if (hit) sprite("smithSparks1", 74, 37, 1.5);
        sprite("crate", 101, 49, 1.4);
        sprite("crate", 110, 50);
      }
      function mail() {
        grad(0, 38, ["#4f4776", "#ec9178", "#ffdf91"]);
        clouds(9, 26, "#ffc79b88");
        ridge(27, 5, "#74526a");
        ridge(39, 6, "#493351");
        for (let i = 0; i < 16; i++) pine(R(W), 46, 11 + R(14), "#332546");
        rect(0, 42, W, 15, "#3c2735");
        flecks(55, 43, 13, ["#6d4042", "#322034"]);
        for (let x of [4, 15, 26, 37, 48, 100, 111]) {
          rect(x, 32, 3, 13, "#5c2c28");
          rect(x, 34, 12, 2, "#99513b");
        }
        rect(0, 0, 34, 43, "#462429");
        for (let y = 0; y < 44; y += 4) rect(0, y, 34, 2, "#623035");
        rect(0, 12, 20, 23, "#281a25");
        rect(0, 14, 18, 19, "#ffd582");
        rect(8, 13, 2, 21, "#502531");
        rect(0, 23, 20, 2, "#502531");
        lamp(31, 17, 20);
        sprite("petFox", 49, 48, 1.4);
        rect(78, 27, 4, 20, "#794033");
        rect(79, 29, 1, 17, "#bd7251");
        rect(68, 16, 23, 13, "#262237");
        rect(69, 15, 21, 12, "#634435");
        rect(70, 16, 19, 10, "#d49255");
        rect(70, 18, 19, 2, "#261e2d");
        rect(91, 9, 2, 15, "#271f24");
        rect(93, 10, 7, 5, "#c03738");
        rect(73, 20, 13, 9, "#fbdfa0");
        line(73, 20, 79, 25, "#a15b38");
        line(79, 25, 85, 20, "#a15b38");
        disc(79, 24, 1, "#be3824");
        sprite("bag", 91, 48, 1.4);
        sprite("crate", 105, 50, 1.4);
      }
      function rain() {
        grad(0, H, ["#152137", "#659699", "#7aafa2"]);
        for (let j = 0; j < 3; j++)
          for (let i = 0; i < 22; i++) pine(R(W), 59, 27 + R(24), ["#3e6772", "#2b505e", "#1c3645"][j]);
        for (let x of [0, 24, 51, 82, 177, 195, 218]) {
          rect(x, 0, 6, 63, "#162936");
          rect(x + 5, 0, 1, 60, "#273e4b");
          for (let j = 0; j < 14; j++) disc(x - 14 + R(30), R(18), 4 + R(8), "#162936");
        }
        for (let i = 0; i < 38; i++) rect(R(W), 35 + R(23), R(58) + 9, 1, "#a3ddd70f");
        ridge(52, 5, "#143238", "#376057");
        ridge(62, 4, "#263d41", "#4a675e");
        flecks(215, 55, 26, ["#152631", "#496452", "#203b43"]);
        glow(127, 52, 42, "#a7f4db55");
        sprite("grave", 128, 65, 3.25);
        sprite("petDog", 96, 68, 1.65);
        lamp(157, 51, 12);
        rect(164, 39, 2, 26, "#2d202a");
        rect(156, 39, 9, 2, "#301e23");
        for (let i = 0; i < 75; i++) {
          let x = R(W),
            y = 54 + R(26);
          if (x < 82 || x > 166) {
            rect(x, y, 1, 4, "#6b875c");
            dot(x, y, i % 2 ? "#aa9cc6" : "#cfbd81");
          }
        }
        for (let i = 0; i < 112; i++) {
          let x = R(W),
            y = R(H) + t * 2;
          line(x - y * 0.16, y, x - 1 - y * 0.16, y + 3, "#cff5ff37");
        }
      }
      function summit() {
        grad(0, 62, ["#332b61", "#814c84", "#fe9570", "#ffdc86"]);
        stars(23, 24);
        disc(163, 31, 15, "#ffe290");
        glow(163, 31, 30, "#ffb6619b");
        clouds(22, 36, "#ffc79455");
        ridge(47, 15, "#9a5361", "#ffa36a");
        ridge(57, 17, "#643e5a", "#d08874");
        for (let x of [2, 9, 18, 96, 104, 114, 194, 210, 225, 238]) pine(x, 72, 13 + R(32), "#362841", "#6a4050");
        ridge(69, 3, "#341f37", "#865036");
        for (let j = 0; j < 17; j++) {
          let w = 28 + j * 2;
          rect(163 - w, 59 + j, 2 * w, 1, j < 2 ? "#d2854d" : "#3c2436");
        }
        flecks(59, 71, 10, ["#2b1b30", "#713647"]);
        for (let i = 0; i < 24; i++) dot(132 + R(62), (R(58) + 58 - ((t * 0.24) % 58)) % 58, "#ffcc62");
        glow(163, 46, 26, "#ffcf6485");
        star(163, 19 + Math.sin(t * 0.25), "#fffba4", 3);
      }
      function dungeon() {
        grad(0, H, ["#151626", "#75405a", "#ba6345"]);
        ridge(36, 12, "#433046", "#694257");
        for (let x = 0; x < W; x += 4) pine(x, 63, 11 + R(33), "#271e31");
        ridge(60, 4, "#352130", "#683547");
        flecks(170, 62, 19, ["#734338", "#4d2931", "#201527"]);
        sprite("cave3", 167, 64, 1.7);
        for (let x of [119, 214]) {
          rect(x, 46, 2, 18, "#231422");
          fire(x, 50, 0.85);
        }
        sprite("propChest", 201, 69, 1.35);
        sprite("propSkull", 132, 68);
      }
      const canvas = document.createElement("canvas");
      canvas.width = 1024;
      g = canvas.getContext("2d");
      const layout = [];
      const sheets = [];
      function sheet(name, height, draw) {
        canvas.height = height;
        g.imageSmoothingEnabled = false;
        draw(strip.bind(null, name));
        sheets.push({ name, pixels: canvas.toDataURL().split(",")[1], height });
      }
      function figure(x, y, size, pose, pet = false) {
        return { x, y, size, pose, pet };
      }
      function strip(file, name, draw, x, y, count, { actor, companion, flower, small } = {}) {
        W = small ? 120 : 240;
        H = small ? 56 : 82;
        const columns = Math.floor((canvas.width - x) / W);
        // A 111 × 52 crop fills the card at the same 2× scale as the wide illustration.
        const w = small ? 111 : W, h = small ? 52 : H;
        const dx = Math.floor((W - w) / 2), dy = Math.floor((H - h) / 2);
        function slot(key, point) {
          if (!point) return "";
          const { x, y, size, pose, pet } = point;
          const body = pose ? `, size = ${size}, pose = "${pose}"${pet ? ", pet = true" : ""}` : "";
          return `, ${key} = { x = ${x - dx}, y = ${y - dy}${body} }`;
        }
        const slots = slot("actor", actor) + slot("companion", companion) + slot("flower", flower);
        const strike = draw === forge ? ", sequence = { 0, 0, 0, 0, 0, 1, 0 }, secondPose = \"strike\"" : "";
        layout.push(`  ${name} = { file = "${file}", w = ${w}, h = ${h}${slots}${strike}, frames = {`);
        for (t = 0; t < count; t++) {
          seed = 963;
          g.save();
          phase = (t * Math.PI * 2) / count;
          const left = x + (t % columns) * W;
          const top = y + Math.floor(t / columns) * (H + 2);
          if (!columns || left + W > canvas.width || top + H > canvas.height) throw new Error(name + " exceeds " + file);
          const uv = [
            (left + dx) / canvas.width, (left + dx + w) / canvas.width,
            (top + dy) / canvas.height, (top + dy + h) / canvas.height,
          ];
          layout.push(`    { ${uv.join(", ")} },`);
          g.translate(left, top);
          g.beginPath();
          g.rect(0, 0, W, H);
          g.clip();
          draw();
          g.restore();
        }
        layout.push("  } },");
      }
      sheet("AwayScenes", 512, (strip) => {
        const byFire = figure(140, 69, 3, "seated");
        const companion = figure(179, 66, 3, "seated");
        strip("harbour", harbour, 0, 0, 4, { actor: figure(155, 66, 3, "stand"), companion });
        strip("quiet", () => camp(false), 0, 84, 4, { actor: byFire });
        strip("winter", () => camp(true), 0, 168, 4, { actor: byFire });
        strip("rain", rain, 0, 252, 4, { flower: { x: 137, y: 69 } });
        strip("meadow", meadow, 0, 336, 1, { actor: figure(161, 69, 4, "stand", true) });
        strip("dungeon", dungeon, 240, 336, 1, { actor: figure(155, 67, 3, "stand"), companion });
        strip("summit", summit, 480, 336, 2, { actor: figure(163, 61, 4, "stand", true) });
        strip("forest", forest, 0, 420, 2, { actor: figure(61, 48, 3, "stand", true), small: true });
        strip("lake", lake, 240, 420, 2, { actor: figure(41, 43, 3, "seated"), small: true });
        strip("forge", forge, 480, 420, 2, { actor: figure(59, 49, 3, "raise"), small: true });
        strip("mail", mail, 720, 420, 2, { small: true });
      });
      sheet("AwayTrail", 1024, (strip) => {
        const lead = figure(162, 67, 4, "stand", true);
        const card = figure(61, 48, 3, "stand", true);
        strip("trail", trail, 0, 0, 4, { actor: lead });
        strip("moonfall", moonfall, 0, 84, 8, { actor: lead });
        strip("harvestHill", harvestHill, 0, 252, 8, { actor: lead });
        strip("lanternQuay", lanternQuay, 0, 420, 8, { actor: lead });
        strip("frostwatch", frostwatch, 0, 588, 8, { actor: lead });
        strip("glowcapGrove", glowcapGrove, 0, 756, 8, { actor: card, small: true });
        strip("amberBridge", amberBridge, 0, 814, 8, { actor: card, small: true });
        strip("crystalMine", crystalMine, 0, 872, 8, { actor: card, small: true });
        strip("snowboundInn", snowboundInn, 0, 930, 8, { actor: card, small: true });
      });
      return { sheets, layout };
    },
    { atlas, png },
  );
  // Match the bottom-left origin, uncompressed BGRA and 8 alpha bits of CampSprites.
  for (const { name, pixels, height } of sheets) {
    const tga = execFileSync(
      "ffmpeg",
      [
        "-loglevel",
        "error",
        "-i",
        "-",
        "-vf",
        "vflip",
        "-pix_fmt",
        "bgra",
        "-rle",
        "0",
        "-f",
        "image2pipe",
        "-vcodec",
        "targa",
        "-",
      ],
      { input: Buffer.from(pixels, "base64"), maxBuffer: 8 * 1024 * 1024 },
    );
    tga[17] = 8;
    writeFileSync(`Media/${name}.tga`, tga.subarray(0, 18 + 1024 * height * 4));
  }
  writeFileSync("UI/AwaySheet.lua", ["local _, ns = ...", "", "ns.AwaySheet = {", ...layout, "}", ""].join("\n"));
} finally {
  await browser.close();
}
