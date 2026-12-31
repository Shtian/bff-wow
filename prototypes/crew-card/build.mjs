// PROTOTYPE. node build.mjs [state.js] [out.html]: writes ../crew-card.html, and ../crew-card-rewards.html (icons and rewards) and ../crew-card-weekly.html (three layouts for the tab) and ../crew-card-quilt.html (five looks for the quilt) beside it.
import { readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { png, tga } from "./png.mjs";
const at = (p) => new URL(p, import.meta.url), text = (p) => readFileSync(at(p), "utf8");
const Card = createRequire(import.meta.url)("./rules.js");
const week = Card.weekOf(Date.UTC(2026, 11, 30) / 1000), code = process.env.CODE || "EMBER-FOX";
const url = (bytes) => "data:image/png;base64," + bytes.toString("base64");
const [state, out] = process.argv.slice(2);
const html = text("page.html")
  .replace("/*RULES*/", () => text("rules.js") + text("glyphs.js"))
  .replace("/*ASSETS*/{}", () => JSON.stringify({ band: url(readFileSync(at("band.png"))) }))
  .replace("/*CODE*/", code)
  .replace("/*START*/", () => (state ? readFileSync(state, "utf8") : ""));
writeFileSync(out || at("../crew-card.html"), html);

const media = (name) => { const { w, h, data } = tga(at(`../../Media/${name}.tga`)); return url(png(w, h, data)); };
const wanted = /^(seat|seated|seatedCloth|hop|hopCloth|asleep|asleepCloth|asleep2|asleepCloth2|logs|fire[1-3]|bonfire[1-3]|flare[1-3])$/;
const sprites = {};
for (const [, name, box] of text("../../UI/CampSheet.lua").matchAll(/^ {4}(\w+) = \{ (\d+, \d+, \d+, \d+) \},$/gm)) if (wanted.test(name)) sprites[name] ??= box.split(", ").map(Number);
const page = (name) => text(name)
  .replace("/*CODE*/", () => text("rules.js") + text("glyphs.js") + text("camp.js"))
  .replace("/*SPRITES*/{}", () => JSON.stringify(sprites))
  .replace("/*ASSETS*/{}", () => JSON.stringify({ sheet: media("CampSprites"), backdrop: media("CampBackdrop") }));
const rewards = page("rewards.html"), weekly = page("weekly.html");
writeFileSync(at("../crew-card-rewards.html"), rewards);
writeFileSync(at("../crew-card-weekly.html"), weekly);
writeFileSync(at("../crew-card-quilt.html"), text("quilt.html").replace("/*PATTERN*/", () => text("weekly.html").match(/^const PATTERN=.*$/m)[0]));
console.log(code, Card.draw(code, week).join(" "), [html, rewards, weekly].map((h) => Math.round(h.length / 1024) + " KB").join(", "));
