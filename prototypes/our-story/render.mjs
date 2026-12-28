// PROTOTYPE, throw away. Draws the variants of Our story with the gallery's renderer into build/index.html.
//   node prototypes/our-story/render.mjs
//   node prototypes/our-story/render.mjs badges   the menu badge in seven styles, into build/badges.html
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const badges = process.argv[2] === "badges";
const here = dirname(fileURLToPath(import.meta.url)), root = join(here, "..", ".."), panel = join(root, "docs/gallery/panel"), out = join(here, "build");
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
const swap = (text, from, to) => { if (!text.includes(from)) throw new Error("render.mjs of the gallery no longer has: " + from); return text.replace(from, () => to); };
let source = readFileSync(join(panel, "render.mjs"), "utf8");
source = swap(source, `import { execFileSync } from "node:child_process";`, `import { execFileSync, execFile } from "node:child_process";\nimport { promisify } from "node:util";`);
source = source.replace(/const runScenes = \(\) => \{[\s\S]*?\n {2}\};\n {2}let data = runScenes\(\);/, () => `const runScenes = async () => {
    const all = await Promise.all(${badges ? '["B"]' : '["G", "N", "W", "I"]'}.map(async (v) => {
      const file = join(build, "story-" + v + ".json");
      await promisify(execFile)("luajit", ["prototypes/our-story/scenes.lua", file], { cwd: root, env: { ...process.env, VARIANT: v }, maxBuffer: 1e8 });
      return JSON.parse(readFileSync(file, "utf8"));
    }));
    return { ...all[0], scenes: all.flatMap((each) => each.scenes), wantedItems: [...new Set(all.flatMap((each) => each.wantedItems))] };
  };
  const meta = [];
  let data = await runScenes();`);
source = swap(source, "    data = runScenes();", "    data = await runScenes();");
source = swap(source, 'const png = join(artDir, `${name}.png`);', 'const png = join(artDir, `${name}.png`), own = join(root, "prototypes/our-story/art", `${name}.png`);\n      if (existsSync(own)) { art[key] = "data:image/png;base64," + readFileSync(own).toString("base64"); continue; }');
source = swap(source, "OUTPUT_SCALE = 2", badges ? "OUTPUT_SCALE = 3" : "OUTPUT_SCALE = 1.5");
source = swap(source, `const file = join(shots, "rendered", \`\${scene.id}.png\`);`, `const file = join(root, "prototypes/our-story/build", \`\${scene.id}.jpg\`);
    const pad = 26, bx = scene.box, clip = { x: Math.max(0, bx.x - pad), y: Math.max(0, bx.y - pad), width: bx.w + 2 * pad, height: bx.h + 2 * pad };
    meta.push({ id: scene.id, w: clip.width, h: clip.height, hot: (scene.hot || []).map((h) => ({ to: h.to, x: (h.x - clip.x) / clip.width, y: (h.y - clip.y) / clip.height, w: h.w / clip.width, h: h.h / clip.height })) });`);
source = swap(source, "await page.screenshot({ path: file, omitBackground: !scenery });", `await page.screenshot({ path: file, type: "jpeg", quality: 92, clip });`);
source = swap(source, "} finally {", `  writeFileSync(join(root, "prototypes/our-story/build/meta.json"), JSON.stringify(meta));\n} finally {`);
const patched = join(panel, "render-story.tmp.mjs");
writeFileSync(patched, source);
try { execFileSync("node", [patched], { cwd: root, stdio: "inherit" }); } finally { rmSync(patched); }

const shots = JSON.parse(readFileSync(join(out, "meta.json"), "utf8"));
if (badges) {
  const names = { Bsquare: "Now", Bsolid: "A. Gold pill", Bsoft: "B. Soft pill", Bline: "C. Outline", Btext: "D. Just the word", Bdot: "E. Dot and word", Bspark: "F. Spark, no word", Srest: "New", Shover: "Mouse over it", Sselected: "Page open", Safter: "After that", Slater: "Later, with a reminder" };
  const { chromium } = await import("playwright");
  const browser = await chromium.launch(), page = await browser.newPage();
  const cells = { B: [], S: [] };
  for (const shot of shots) {
    const src = "data:image/jpeg;base64," + readFileSync(join(out, `${shot.id}.jpg`)).toString("base64");
    const crop = await page.evaluate(async ([src, w]) => {
      const img = new Image(); img.src = src; await img.decode();
      const k = img.width / w, c = document.createElement("canvas");
      c.width = 126 * k; c.height = 214 * k;
      c.getContext("2d").drawImage(img, 27 * k, 172 * k, c.width, c.height, 0, 0, c.width, c.height);
      return c.toDataURL("image/png");
    }, [src, shot.w]);
    cells[shot.id[0]].push(`<figure><figcaption>${names[shot.id]}</figcaption><img alt="${names[shot.id]}" src="${crop}"></figure>`);
  }
  await browser.close();
  for (const [key, name] of [["B", "badges"], ["S", "badge-states"]]) writeFileSync(join(out, `${name}.html`), `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>PROTOTYPE: the New badge</title><style>body{margin:0;font:15px/1.4 system-ui,sans-serif;color:var(--foreground,#e8e6e3)}main{display:grid;grid-template-columns:repeat(auto-fill,minmax(166px,1fr));gap:20px 14px}figure{margin:0}figcaption{margin:0 0 6px;font-weight:600}img{display:block;width:100%;border-radius:6px}</style></head><body><main>${cells[key].join("")}</main></body></html>`);
  console.log("wrote " + join(out, "badges.html"));
  process.exit();
}
for (const shot of shots) shot.src = "data:image/jpeg;base64," + readFileSync(join(out, `${shot.id}.jpg`)).toString("base64");
writeFileSync(join(out, "index.html"), swap(readFileSync(join(here, "template.html"), "utf8"), "/*SHOTS*/[]", JSON.stringify(Object.fromEntries(shots.map((shot) => [shot.id, shot])))));
console.log("wrote " + join(out, "index.html"));
