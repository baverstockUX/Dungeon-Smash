// Frame time of the web build in headless Chromium (SwiftShader WebGL 2).
// Usage (web export served over HTTP): node perf_web.mjs <url> <label> <outdir>
// Title for 8 s, Enter (New night), walk right, tavern for 8 s; prints mean,
// p50 and p95 frame times from requestAnimationFrame.
import { createRequire } from "node:module";
const { chromium } = createRequire("/opt/node-tools/node_modules/")("playwright");
const [url, label, outdir] = process.argv.slice(2);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 } })).newPage();
const errors = [];
page.on("console", (m) => { if (m.type() === "error" && !/GPU stall|ReadPixels/.test(m.text())) errors.push(m.text()); });
page.on("pageerror", (e) => errors.push(String(e)));
await page.goto(url);
await page.waitForSelector("canvas");
await sleep(10000);
async function measure(seconds) {
  return page.evaluate(async (s) => {
    const d = [];
    let last = performance.now();
    const end = last + s * 1000;
    await new Promise((res) => {
      const f = (t) => { d.push(t - last); last = t; if (t < end) requestAnimationFrame(f); else res(); };
      requestAnimationFrame(f);
    });
    d.shift();
    d.sort((a, b) => a - b);
    const mean = d.reduce((a, b) => a + b, 0) / d.length;
    return { frames: d.length, mean_ms: +mean.toFixed(2), p50_ms: +d[Math.floor(d.length * 0.5)].toFixed(2), p95_ms: +d[Math.floor(d.length * 0.95)].toFixed(2), fps: +(1000 / mean).toFixed(1) };
  }, seconds);
}
const title = await measure(8);
await page.screenshot({ path: `${outdir}/${label}_title.png` });
await page.keyboard.press("Enter");
await sleep(6000);
// Walk right towards the hearth so it is on screen.
await page.keyboard.down("d"); await sleep(1600); await page.keyboard.up("d");
await sleep(1500);
const tavern = await measure(8);
await page.screenshot({ path: `${outdir}/${label}_tavern.png` });
console.log(JSON.stringify({ label, title, tavern, errors: errors.slice(0, 5) }));
await browser.close();
