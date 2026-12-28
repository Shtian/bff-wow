// PROTOTYPE, throw away. The installed BFF with the Our story page added, to try with a real Crew. It saves nothing of its own.
//   node prototypes/our-story/trial/trial.mjs build   <_forever_ folder>   puts it in build-addon/BFF
//   node prototypes/our-story/trial/trial.mjs install <_forever_ folder>   backs up BFF and its saved data, then swaps BFF for the trial
//   node prototypes/our-story/trial/trial.mjs restore <_forever_ folder>   puts the real BFF back, and leaves the saved data alone
import { execFileSync } from "node:child_process";
import { cpSync, existsSync, lstatSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const [, , action, game] = process.argv, here = dirname(fileURLToPath(import.meta.url)), story = join(here, "..");
const live = join(game ?? "", "Interface/AddOns/BFF"), kept = join(game ?? "", "BFF-before-trial"), out = join(story, "build-addon/BFF"), mark = "StoryTrial";
const next = join(game ?? "", "BFF-trial-next"), old = join(game ?? "", "BFF-trial-old");
if (!["build", "install", "restore"].includes(action) || !existsSync(join(action === "restore" ? join(kept, "BFF") : live, "BFF.toc"))) throw new Error("Use: trial.mjs build|install|restore <_forever_ folder with BFF in it>. If BFF is gone from AddOns, restore puts it back from BFF-before-trial.");
const isTrial = (folder) => existsSync(join(folder, mark));

function refuseLinks(folder) {
  const links = [folder, ...readdirSync(folder, { recursive: true }).map((name) => join(folder, name))].filter((path) => lstatSync(path).isSymbolicLink());
  if (links.length) throw new Error(`${links[0]} is a link to somewhere else, such as a checkout, so nothing was changed.`);
}
/** Puts `from` where BFF is loaded from, and what was there in `to`. If the second step fails, the first is undone. */
function trade(from, to) {
  const had = existsSync(live);
  if (had) renameSync(live, to);
  try { renameSync(from, live); } catch (error) { if (had) renameSync(to, live); throw error; }
}
const clear = (folder) => { if (!existsSync(folder)) return; if (!isTrial(folder)) throw new Error(`${folder} isn't the trial. Look in it and move it away first.`); rmSync(folder, { recursive: true }); };

function swap(file, from, to) {
  const path = join(out, file), text = readFileSync(path, "utf8");
  if (text.split(from).length !== 2) throw new Error(`${file} no longer has one: ${from}`);
  writeFileSync(path, text.replace(from, () => to));
}
function globe(to) {
  const side = 1024, raw = execFileSync("ffmpeg", ["-loglevel", "error", "-i", join(story, "art/StoryGlobeSpin.png"), "-vf", `format=bgra,vflip`, "-f", "rawvideo", "-pix_fmt", "bgra", "-"], { maxBuffer: 1e7 });
  const head = Buffer.alloc(18); head[2] = 2; head.writeUInt16LE(side, 12); head.writeUInt16LE(side, 14); head[16] = 32; head[17] = 8;
  writeFileSync(to, Buffer.concat([head, raw]));
}
function build() {
  const from = isTrial(live) ? join(kept, "BFF") : live;
  if (existsSync(live)) refuseLinks(live);
  refuseLinks(from);
  rmSync(out, { recursive: true, force: true });
  cpSync(from, out, { recursive: true });
  mkdirSync(join(out, mark));
  writeFileSync(join(out, mark, "Export.lua"), `local _, ns = ...\nns.StoryExport = (function()\n${readFileSync(join(story, "export.lua"), "utf8")}\nend)()\n`);
  writeFileSync(join(out, mark, "Page.lua"), `local _, ns = ...\nns.makeStoryPage = (function()\n${readFileSync(join(story, "story.lua"), "utf8")}\nend)()\n`);
  cpSync(join(here, "StoryTab.lua"), join(out, mark, "StoryTab.lua"));
  globe(join(out, "Media/StoryGlobeSpin.tga"));
  const line = readFileSync(join(out, "BFF.toc"), "utf8").includes("UI/Panel.lua\r\n") ? "\r\n" : "\n";
  swap("BFF.toc", `UI/Panel.lua${line}`, [...["Export", "Page", "StoryTab"].map((file) => `${mark}/${file}.lua`), "UI/Panel.lua", ""].join(line));
  swap("BFF.toc", "## Title: BFF", "## Title: BFF (Our story trial)");
  swap("UI/Panel.lua", '  { key = "trophies", startsGroup = true,', '  { key = "story", label = "Our story", module = ns.StoryTab },\n  { key = "trophies", startsGroup = true,');
}

if (action === "build") { build(); console.log("wrote " + out); }
if (action === "install") {
  build();
  clear(next);
  clear(old);
  cpSync(out, next, { recursive: true });
  if (!isTrial(live)) {
    if (existsSync(kept)) throw new Error(`${kept} is already there. Look in it and move it away first.`);
    mkdirSync(kept);
    const accounts = join(game, "WTF/Account");
    for (const account of existsSync(accounts) ? readdirSync(accounts) : []) {
      const saved = join(accounts, account, "SavedVariables");
      for (const file of existsSync(saved) ? readdirSync(saved).filter((name) => /^BFF\.lua(\.bak)?$/.test(name)) : []) cpSync(join(saved, file), join(kept, "SavedVariables", account, file));
    }
    trade(next, join(kept, "BFF"));
  } else {
    trade(next, old);
    clear(old);
  }
  console.log(`The trial is in. The real BFF and a copy of its saved data are in ${kept}`);
}
if (action === "restore") {
  if (existsSync(live) && !isTrial(live)) throw new Error("The BFF that is installed isn't the trial, so nothing was changed.");
  if (!existsSync(join(kept, "BFF/BFF.toc"))) throw new Error(`There is no real BFF in ${kept}. Install it again from CurseForge.`);
  clear(old);
  trade(join(kept, "BFF"), old);
  clear(old);
  clear(next);
  console.log(`The real BFF is back. ${kept} still has the copy of your saved data from before the trial. Delete it when you're sure.`);
}
