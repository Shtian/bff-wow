// PROTOTYPE, throwaway. node prototypes/camp-trade/build.mjs  ->  prototypes/camp-trade.html
// Pastes art.js into a copy of scripts/camp-art.mjs, writes its art to a temp folder (never Media/ or UI/),
// runs the real CampScene on it and packs the recording into one page. Needs luajit and ffmpeg.
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url)), repo = join(here, "..", "..");
const build = mkdtempSync(join(tmpdir(), "camp-trade-"));
for (const dir of ["Media", "UI"]) mkdirSync(join(build, dir));
const run = (cmd, ...args) => execFileSync(cmd, args, { cwd: repo, stdio: "inherit" });
let art = readFileSync(join(repo, "scripts", "camp-art.mjs"), "utf8");
function swap(from, to) {
  if (art.split(from).length !== 2) throw new Error(`camp-art.mjs changed: ${from}`);
  art = art.replace(from, () => to);
}
swap(/^const root = .*$/m.exec(art)[0], `const root = ${JSON.stringify(build)};`);
swap("const WORK_SLOTS = ", readFileSync(join(here, "art.js"), "utf8") + "\nconst WORK_SLOTS = ");
swap("const WORK_POSES = {", "const WORK_POSES = { ...TRADE_POSES,");
swap("  ...WORK.sprites,", `  ["sitRaiseCloth", cloth(SIT_RAISED, CLOTH)], ["sitRaise", skin(SIT_RAISED)],
  ["sitStrikeCloth", cloth(SIT_STRIKE, CLOTH)], ["sitStrike", skin(SIT_STRIKE)],
  ...WORK.sprites,`);
writeFileSync(join(build, "camp-art.mjs"), art);
run("node", join(build, "camp-art.mjs"));
run("luajit", join(here, "scene.lua"), build, join(build, "scenes.json"));
const images = {};
for (const name of ["CampSprites", "CampPocketBackdrop", "CampPocketBackdropDay", "CampPocketBackdropWinter", "CampPocketBackdropDayWinter"]) {
  run("ffmpeg", "-loglevel", "error", "-y", "-i", join(build, "Media", `${name}.tga`), join(build, `${name}.png`));
  images[name] = "data:image/png;base64," + readFileSync(join(build, `${name}.png`)).toString("base64");
}
const page = readFileSync(join(here, "page.html"), "utf8")
  .replace("/*DATA*/", () => `const IMAGES = ${JSON.stringify(images)};\nconst DATA = ${readFileSync(join(build, "scenes.json"), "utf8")};`);
writeFileSync(join(here, "..", "camp-trade.html"), page);
console.log(`prototypes/camp-trade.html, ${(page.length / 1e6).toFixed(1)} MB`);
