// PROTOTYPE, throw away. What the site gives back for a link: the owner's backup, by the site's own code.
//   node prototypes/our-story/site.mjs <a checkout of bff-wow-web> < link > backup
import { readFileSync } from "node:fs";
import { createRequire, registerHooks } from "node:module";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

registerHooks({ resolve: (name, context, next) => { try { return next(name, context); } catch (error) { if (name.startsWith(".")) return next(name + ".ts", context); throw error; } } });
const stack = resolve(process.argv[2], "prototypes/stack");
const { Effect } = await import(pathToFileURL(createRequire(join(stack, "package.json")).resolve("effect")).href);
const { readExport, restoreCopy, writeExport } = await import(pathToFileURL(join(stack, "src/logic/export.ts")).href);
const { raw, format } = await Effect.runPromise(readExport(readFileSync(0, "utf8")));
process.stdout.write(await Effect.runPromise(writeExport(restoreCopy(raw), format)));
