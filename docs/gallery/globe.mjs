// Captures the globe on bffcamp.com, without the page around it, to out/listing-globe.png.
//   node docs/gallery/globe.mjs
import { chromium } from "playwright";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const out = join(dirname(fileURLToPath(import.meta.url)), "out", "listing-globe.png");
const settle = 7000;

const browser = await chromium.launch({ args: ["--enable-gpu"] });
try {
  const page = await browser.newPage({ viewport: { width: 1800, height: 900 } });
  await page.goto("https://bffcamp.com");
  await page.waitForSelector("canvas");
  await page.waitForTimeout(settle);
  await page.evaluate(() => {
    for (const element of document.body.querySelectorAll("*")) {
      element.style.setProperty("visibility", element.tagName === "CANVAS" ? "visible" : "hidden", "important");
    }
  });
  await page.screenshot({ path: out, clip: { x: 400, y: 0, width: 1400, height: 900 } });
  console.log("listing-globe.png");
} finally {
  await browser.close();
}
