// PROTOTYPE, throw away. Puts BFF's own minimap button in a test addon where /ember sets who is online.
//   node prototypes/campfire-icon-test/build.mjs <AddOns folder>
// Everything goes in one Button.lua, and the textures keep their names, so /reload is enough to see a rebuild.
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url)), root = join(here, "../.."), addOns = process.argv[2];
if (!addOns || !existsSync(addOns)) throw new Error("Give an AddOns folder that exists");
const swaps = {
  "UI/Skin.lua": [['"BFFFont', '"BFFEmberTestFont']],
  "UI/IconEmbers.lua": [["BFF\\\\Media\\\\BFFEmbers", "BFFEmberTest\\\\Embers"]],
  "UI/Minimap.lua": [["BFF\\\\Media\\\\BFF", "BFFEmberTest\\\\Still"], ['NAME = "BFF"', 'NAME = "BFFEmberTest"'], ['AddDoubleLine("BFF"', 'AddDoubleLine("BFF ember test"']],
};
let lua = "local _, ns = ...\n";
for (const [file, changes] of Object.entries(swaps)) {
  let code = readFileSync(join(root, file), "utf8");
  for (const [from, to] of changes) {
    if (!code.includes(from)) throw new Error(`${file} no longer has ${from}`);
    code = code.replaceAll(from, to);
  }
  lua += `\n;(function(...)\n${code}\nend)(...)\n`;
}
lua += "\n" + readFileSync(join(here, "Button.lua"), "utf8");

const out = join(addOns, "BFFEmberTest");
mkdirSync(out, { recursive: true });
writeFileSync(join(out, "Button.lua"), lua);
copyFileSync(join(here, "BFFEmberTest.toc"), join(out, "BFFEmberTest.toc"));
copyFileSync(join(root, "Media/BFF.tga"), join(out, "Still.tga"));
copyFileSync(join(root, "Media/BFFEmbers.tga"), join(out, "Embers.tga"));
console.log("wrote " + out);
