// PROTOTYPE, throw away. Puts the test addon together in build-addon/BFFTextTest.
//   node prototypes/our-story/text-test/build.mjs [AddOns folder to copy it to]
import { copyFileSync, cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url)), root = join(here, "../../.."), out = join(here, "../build-addon/BFFTextTest"), addOns = process.argv[2];
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
for (const lib of ["LibStub", "LibDeflate"]) {
  const from = join(root, "Libs", lib, `${lib}.lua`);
  if (!existsSync(from)) throw new Error("Run scripts/fetch-libs.sh first: there is no " + from);
  copyFileSync(from, join(out, `${lib}.lua`));
}
for (const [name, file] of [["Export", "export.lua"], ["Import", "import.lua"]]) {
  writeFileSync(join(out, `${name}.lua`), `local _, ns = ...\nns.${name} = (function()\n${readFileSync(join(here, "..", file), "utf8")}\nend)()\n`);
}
for (const file of ["BFFTextTest.toc", "Window.lua"]) copyFileSync(join(here, file), join(out, file));
if (addOns) {
  if (!existsSync(addOns)) throw new Error("There is no " + addOns);
  cpSync(out, join(addOns, "BFFTextTest"), { recursive: true });
}
console.log("wrote " + (addOns ? join(addOns, "BFFTextTest") : out));
