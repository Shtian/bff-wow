// Renders the slides' shots from the addon's own code, to ../shots/rendered/<id>.png (gitignored).
//   node docs/gallery/panel/render.mjs            every scene
//   node docs/gallery/panel/render.mjs roster     only the scenes whose id starts with that
//   node docs/gallery/panel/render.mjs --draft    render with a stand-in for a missing Friz Quadrata
// scenes.lua loads the whole addon against a WoW client emulator (wow.lua, api.lua),
// starts the simulated Crew from Dev/Sim.lua, opens each scene and records what it draws;
// page.html draws that with the game's fonts and art. Needs luajit (brew install luajit).
import { chromium } from "playwright";
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "..", "..", "..");
const build = join(here, "build");
const shots = join(here, "..", "shots");
const args = process.argv.slice(2);
const draft = args.includes("--draft");
const only = args.find((a) => !a.startsWith("--"));

const FONT_SOURCES = {
  friz: [join(here, "fonts", "FRIZQT__.TTF")],
  narrow: [join(here, "fonts", "ARIALN.TTF"), "/System/Library/Fonts/Supplemental/Arial Narrow.ttf"],
  tiny5: [join(root, "Media", "Tiny5.ttf")],
};
const STAND_INS = { friz: "/System/Library/Fonts/Supplemental/Georgia.ttf" };

const fonts = {};
const stoodIn = [];
for (const [family, paths] of Object.entries(FONT_SOURCES)) {
  const found = paths.find((p) => existsSync(p));
  if (found) { fonts[family] = found; continue; }
  if (draft && STAND_INS[family]) { fonts[family] = STAND_INS[family]; stoodIn.push(family); continue; }
  console.error(`Missing font for ${family}: put it at ${paths[0]}${STAND_INS[family] ? " (or pass --draft)" : ""}.`);
  process.exit(1);
}

mkdirSync(build, { recursive: true });
mkdirSync(join(shots, "rendered"), { recursive: true });
const fontFaces = Object.entries(fonts).map(([family, path]) =>
  `@font-face { font-family: "bff-${family}"; src: url("data:font/ttf;base64,${readFileSync(path).toString("base64")}"); }`).join("\n");
writeFileSync(join(build, "fonts.css"), fontFaces);

// Item names, qualities and icons, looked up once on Wowhead and kept in items.lua.
async function addItems(ids) {
  const file = join(here, "items.lua");
  const known = existsSync(file) ? readFileSync(file, "utf8") : "return {\n}\n";
  const lines = known.trim().split("\n").slice(1, -1);
  for (const id of ids) {
    const res = await fetch(`https://nether.wowhead.com/tooltip/item/${id}?dataEnv=4&locale=0`);
    if (!res.ok) { console.warn(`no Wowhead entry for item ${id} (${res.status})`); continue; }
    const item = await res.json();
    lines.push(`  [${id}] = { name = ${JSON.stringify(item.name)}, quality = ${item.quality}, icon = ${JSON.stringify(item.icon)} },`);
    console.log(`items.lua: added ${id} ${item.name}`);
  }
  lines.sort((a, b) => Number(a.match(/\[(\d+)\]/)[1]) - Number(b.match(/\[(\d+)\]/)[1]));
  writeFileSync(file, ["return {", ...lines, "}", ""].join("\n"));
}

async function gatherArt(data) {
  const art = {};
  const artDir = join(build, "art"), iconDir = join(build, "icons");
  mkdirSync(artDir, { recursive: true });
  mkdirSync(iconDir, { recursive: true });
  const keys = new Set();
  const add = (file, atlas) => {
    if (atlas) { const cls = atlas.match(/^classicon-(\w+)$/); if (cls) keys.add("icon:classicon_" + cls[1]); return; }
    if (!file) return;
    const path = String(file).replace(/\//g, "\\");
    const media = path.match(/AddOns\\BFF\\Media\\([^\\.]+)/i);
    if (media) keys.add("media:" + media[1]);
    const icon = path.match(/^Interface\\Icons\\(.+)$/i);
    if (icon) keys.add("icon:" + icon[1].toLowerCase());
  };
  for (const scene of data.scenes) for (const op of scene.draw) {
    add(op.file, op.atlas);
    for (const line of op.lines || []) for (const run of line) add(run.icon, run.atlas);
  }
  for (const key of keys) {
    const [kind, name] = key.split(/:(.+)/);
    if (kind === "media") {
      const png = join(artDir, `${name}.png`);
      execFileSync("ffmpeg", ["-loglevel", "error", "-y", "-i", join(root, "Media", `${name}.tga`), png]);
      art[key] = "data:image/png;base64," + readFileSync(png).toString("base64");
    } else {
      const jpg = join(iconDir, `${name}.jpg`);
      if (!existsSync(jpg)) {
        const res = await fetch(`https://wow.zamimg.com/images/wow/icons/large/${name}.jpg`);
        if (!res.ok) { console.warn(`no icon ${name} (${res.status})`); continue; }
        writeFileSync(jpg, Buffer.from(await res.arrayBuffer()));
      }
      art[key] = "data:image/jpeg;base64," + readFileSync(jpg).toString("base64");
    }
  }
  return art;
}

const browser = await chromium.launch();
try {
  const metricsPage = await browser.newPage();
  await metricsPage.setContent(`<style>${fontFaces}</style><body></body>`);
  const metrics = await metricsPage.evaluate(async (families) => {
    const out = {};
    const ctx = document.createElement("canvas").getContext("2d");
    ctx.fontKerning = "none";
    const ranges = [[32, 0x24f], [0x2000, 0x206f], [0x2190, 0x21ff], [0x2500, 0x25ff], [0x2600, 0x26ff]];
    for (const family of families) {
      await document.fonts.load(`100px "bff-${family}"`);
      ctx.font = `1000px "bff-${family}"`;
      const widths = {};
      for (const [lo, hi] of ranges) for (let cp = lo; cp <= hi; cp++) {
        widths[cp] = Math.round(ctx.measureText(String.fromCodePoint(cp)).width) / 1000;
      }
      widths.fallback = widths[63];
      out[family] = widths;
    }
    return out;
  }, Object.keys(fonts));
  const lua = ["return {"];
  for (const [family, widths] of Object.entries(metrics)) {
    const entries = Object.entries(widths).map(([k, v]) => (k === "fallback" ? `fallback=${v}` : `[${k}]=${v}`));
    lua.push(`  ${family} = {${entries.join(",")}},`);
  }
  lua.push("}");
  writeFileSync(join(build, "metrics.lua"), lua.join("\n") + "\n");
  await metricsPage.close();

  const runScenes = () => {
    execFileSync("luajit", [join(here, "scenes.lua"), join(build, "scenes.json")], { cwd: root, stdio: "inherit" });
    return JSON.parse(readFileSync(join(build, "scenes.json"), "utf8"));
  };
  let data = runScenes();
  if (data.wantedItems.length) {
    await addItems(data.wantedItems);
    data = runScenes();
    if (data.wantedItems.length) console.warn(`items still without art: ${data.wantedItems.join(", ")}`);
  }

  const art = await gatherArt(data);
  writeFileSync(join(build, "art.js"), `const ART = ${JSON.stringify(art)};\nconst SCREEN = ${JSON.stringify(data.screen)};\n`);

  const SCENERY_W = 1920, OUTPUT_SCALE = 2;
  const dpr = (SCENERY_W / data.screen.w) * OUTPUT_SCALE;
  const page = await browser.newPage({ viewport: { width: data.screen.w, height: data.screen.h }, deviceScaleFactor: dpr });
  page.on("pageerror", (e) => console.error("page error:", e.message));
  page.on("console", (m) => { if (m.type() === "warning" || m.type() === "error") console.warn(m.text()); });
  await page.goto(pathToFileURL(join(here, "page.html")).href);
  await page.evaluate(() => window.ready);
  for (const scene of data.scenes.filter((s) => !only || s.id.startsWith(only))) {
    const scenery = scene.scenery && pathToFileURL(join(shots, scene.scenery)).href;
    await page.evaluate(([s, bg]) => window.drawScene(s, bg), [scene, scenery]);
    const file = join(shots, "rendered", `${scene.id}.png`);
    await page.screenshot({ path: file, omitBackground: !scenery });
    const px = (v) => Math.round(v * (SCENERY_W / data.screen.w) * OUTPUT_SCALE);
    const b = scene.box;
    console.log(`${scene.id}.png  at [${[b.x, b.y, b.w, b.h].map(px).join(", ")}]${stoodIn.length ? `  (DRAFT: stand-in font for ${stoodIn.join(", ")})` : ""}`);
  }
} finally {
  await browser.close();
}
