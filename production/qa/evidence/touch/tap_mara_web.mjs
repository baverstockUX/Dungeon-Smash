// Web check for tap to use (owner playtest 2026-12-06): on a phone-sized,
// touch-enabled viewport, a real touch on Mara in the tavern opens her
// dialogue. Real touches go through CDP Input.dispatchTouchEvent, so the
// browser raises genuine touchstart and touchend events on the canvas.
//
// Usage (from the repository root, with the web export served on :8765):
//   $G --headless --path . --export-release "Web" /tmp/touch-web/index.html
//   (cd /tmp/touch-web && python3 -m http.server 8765) &
//   NODE_PATH=$(npm root -g) node production/qa/evidence/touch/tap_mara_web.mjs
//
// Writes screenshots next to this file and exits non-zero on a failed check.
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import path from "node:path";

// ES modules ignore NODE_PATH; require() honours it (global Playwright).
const { chromium } = createRequire(import.meta.url)("playwright");
const OUT = path.dirname(fileURLToPath(import.meta.url));
const URL = process.env.GAME_URL ?? "http://127.0.0.1:8765/index.html";
const VIEW = { width: 844, height: 390 };
// The game draws a 640 x 360 view, letterboxed with aspect "keep".
const BASE = { width: 640, height: 360 };
const scale = Math.min(VIEW.width / BASE.width, VIEW.height / BASE.height);
const left = (VIEW.width - BASE.width * scale) / 2;
const top = (VIEW.height - BASE.height * scale) / 2;
// World to page px. The tavern camera sits at the left wall on arrival.
const toPage = (x, y) => ({ x: left + x * scale, y: top + y * scale });
// Mara stands at x 250 on the floor at y 304 (tavern_view.gd STATIONS).
const MARA_CHEST = toPage(250, 304 - 30);
// The dialogue box (dialogue_view.gd BOX_RECT 16, 246, 608 x 106).
const BOX = { x: toPage(16, 0).x, y: toPage(0, 246).y, w: 608 * scale, h: 106 * scale };

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const fails = [];
const check = (ok, what) => {
  console.log(`${ok ? "PASS" : "FAIL"}: ${what}`);
  if (!ok) fails.push(what);
};

async function touch(cdp, at) {
  const p = [{ x: at.x, y: at.y, radiusX: 8, radiusY: 8, force: 1, id: 1 }];
  await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: p });
  await sleep(60);
  await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

// Mean luminance and the share of "panel" pixels (dialogue oak) in a region.
async function region(page, r) {
  return page.evaluate(({ r }) => {
    const c = document.querySelector("canvas");
    const off = document.createElement("canvas");
    off.width = Math.round(r.w);
    off.height = Math.round(r.h);
    const g = off.getContext("2d");
    const k = c.width / c.clientWidth;
    g.drawImage(c, r.x * k, r.y * k, r.w * k, r.h * k, 0, 0, off.width, off.height);
    const d = g.getImageData(0, 0, off.width, off.height).data;
    let sum = 0;
    for (let i = 0; i < d.length; i += 4) sum += 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
    return sum / (d.length / 4);
  }, { r });
}

const browser = await chromium.launch({
  args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
});
const context = await browser.newContext({ viewport: VIEW, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
const page = await context.newPage();
const errors = [];
page.on("console", (m) => {
  if (m.type() === "error" && !/GPU stall|ReadPixels/.test(m.text())) errors.push(m.text());
});
page.on("pageerror", (e) => errors.push(String(e)));
const cdp = await context.newCDPSession(page);

await page.goto(URL);
await page.waitForSelector("canvas");
// Boot and title.
await sleep(9000);
await page.screenshot({ path: path.join(OUT, "web_title_844x390.png") });
// New night has focus on a fresh profile: confirm it, then wait for the
// tavern's fade and the walking hint to settle.
await page.keyboard.press("Enter");
await sleep(5000);
// A first touch on bare floor, clear of the touch pad: the game switches to
// touch and the hero walks there (floor walk), 70 px short of Mara.
await touch(cdp, toPage(180, 300));
await sleep(2500);
await page.screenshot({ path: path.join(OUT, "web_tavern_touch_844x390.png") });
const boxBefore = await region(page, BOX);

// The check: one real touch on Mara.
await touch(cdp, MARA_CHEST);
await sleep(250);
await page.screenshot({ path: path.join(OUT, "web_tap_mara_pressed_844x390.png") });
await sleep(3500);
await page.screenshot({ path: path.join(OUT, "web_tap_mara_dialogue_844x390.png") });
const boxAfter = await region(page, BOX);
// The camera follows the hero: it must not drift while they talk.
const still = await region(page, { x: toPage(0, 0).x, y: toPage(0, 30).y, w: 640 * scale, h: 150 * scale });
await sleep(1500);
const still2 = await region(page, { x: toPage(0, 0).x, y: toPage(0, 30).y, w: 640 * scale, h: 150 * scale });
check(Math.abs(still2 - still) < 1.5, `the room holds still during the conversation (${still.toFixed(1)} vs ${still2.toFixed(1)})`);
check(Math.abs(boxAfter - boxBefore) > 6, `dialogue box drawn over the floor (luminance ${boxBefore.toFixed(1)} -> ${boxAfter.toFixed(1)})`);

// A tap anywhere (top centre, far from the box) advances the conversation.
await touch(cdp, toPage(320, 60));
await sleep(1200);
await page.screenshot({ path: path.join(OUT, "web_tap_advance_844x390.png") });
check(errors.length === 0, `no console errors (${errors.length}${errors.length ? ": " + errors[0] : ""})`);

await browser.close();
process.exit(fails.length ? 1 : 0);
