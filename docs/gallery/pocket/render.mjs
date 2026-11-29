// Renders the Pocket Camp animation to ../out/pocket-camp.webp and .gif.
//   node docs/gallery/pocket/render.mjs                 every frame, then both files
//   node docs/gallery/pocket/render.mjs --stills 30,90  only those frames, to build/stills/
// timeline.lua runs the addon's own Camp.pocket and CampScene against a WoW stub
// and records every texture; page.html draws them from Media/ onto the gallery
// background. Needs luajit, ffmpeg and img2webp (brew install luajit ffmpeg webp).
import { chromium } from "playwright";
import { execFileSync } from "node:child_process";
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, "..", "..", "..");
const build = join(here, "build");
const out = join(here, "..", "out");
const args = process.argv.slice(2);
const stillsAt = args.includes("--stills") ? args[args.indexOf("--stills") + 1].split(",").map(Number) : null;

const BACKDROPS = ["CampPocketBackdrop", "CampPocketBackdropDay", "CampPocketBackdropWinter", "CampPocketBackdropDayWinter"];
const SHEETS = ["CampSprites", ...BACKDROPS];
// A quiet stretch of the While you were away screenshot, softened so the camp reads.
const BACKGROUND = { shot: "away.jpg", filter: "crop=680:383:1240:360,scale=720:405,gblur=sigma=2.5" };
const FPS = 12;

const run = (cmd, cmdArgs, cwd = root) => execFileSync(cmd, cmdArgs, { cwd, stdio: ["ignore", "inherit", "inherit"] });
const ffmpeg = (...a) => run("ffmpeg", ["-loglevel", "error", "-y", ...a]);

mkdirSync(join(build, "art"), { recursive: true });
for (const name of SHEETS) ffmpeg("-i", join(root, "Media", `${name}.tga`), join(build, "art", `${name}.png`));
ffmpeg("-i", join(here, "..", "shots", BACKGROUND.shot), "-vf", BACKGROUND.filter, "-q:v", "2", join(build, "art", "bg.jpg"));

run("luajit", [join(here, "timeline.lua"), join(build, "frames.json")]);

const dataUri = (file, type) => `data:${type};base64,` + readFileSync(join(build, "art", file)).toString("base64");
const art = { bg: dataUri("bg.jpg", "image/jpeg") };
for (const name of SHEETS) art[name] = dataUri(`${name}.png`, "image/png");
writeFileSync(join(build, "data.js"),
  `const ART = ${JSON.stringify(art)};\nconst FRAMES = ${readFileSync(join(build, "frames.json"), "utf8")};\n`);

const framesDir = join(build, stillsAt ? "stills" : "frames");
rmSync(framesDir, { recursive: true, force: true });
mkdirSync(framesDir, { recursive: true });
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 720, height: 405 }, deviceScaleFactor: 1 });
page.on("pageerror", (e) => console.error("page error:", e.message));
await page.goto(pathToFileURL(join(here, "page.html")).href);
const count = await page.evaluate(() => window.setupDone);
const last = stillsAt ? Math.min(count - 1, Math.max(...stillsAt)) : count - 1;
const canvas = page.locator("#c");
// Frames render in order even when only some are saved: the page fades titles in by frame count.
for (let i = 0; i <= last; i++) {
  await page.evaluate((n) => render(n), i);
  if (!stillsAt || stillsAt.includes(i)) await canvas.screenshot({ path: join(framesDir, `${String(i).padStart(4, "0")}.png`) });
}
await browser.close();

if (stillsAt) {
  console.log(`${stillsAt.length} stills in ${framesDir}`);
  process.exit(0);
}

const gif = join(out, "pocket-camp.gif"), webp = join(out, "pocket-camp.webp");
ffmpeg("-framerate", String(FPS), "-i", join(framesDir, "%04d.png"), "-vf",
  "split[a][b];[a]palettegen=max_colors=256:stats_mode=full[p];[b][p]paletteuse=dither=bayer:bayer_scale=5", gif);
const frameFiles = readdirSync(framesDir).filter((f) => f.endsWith(".png")).sort().map((f) => join(framesDir, f));
run("img2webp", ["-loop", "0", "-min_size", "-mixed", "-q", "95", "-m", "6", "-d", String(Math.round(1000 / FPS)),
  ...frameFiles, "-o", webp], root);
console.log(`${count} frames: ${webp}, ${gif}`);
