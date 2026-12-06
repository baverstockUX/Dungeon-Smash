// Web check for closing every panel by touch (owner bug 2026-12-06: "can't
// close window / cancel" on a phone, first seen on Ysolde's Fortune panel).
// A phone-sized, touch-enabled viewport; real touches through CDP
// Input.dispatchTouchEvent, so the canvas gets genuine touchstart/touchend.
//
// Each tavern panel (Mara's background, the Tale board, Brenna's forge, Pip,
// Ysolde's Fortune Roll) is opened by tapping the patron and the service, and
// closed by tapping: the corner close button, a tap outside the frame, and
// the browser back button (the Android back gesture). The Fortune panel's
// close button must be disabled while the die tumbles. Then the pause menu,
// Settings, and (on a debug export routed to it) the Merchant.
//
// The game publishes the open modal as window.lastOrdersModal (BackRouter):
// {id, button, enabled, x, y}, the close button centre in view px.
//
// Usage (from the repository root):
//   $G --headless --path . --export-release "Web" /tmp/close-web-after/index.html
//   $G --headless --path . --export-debug "Web" /tmp/close-web-debug/index.html
//   (merchant.html: index.html with GODOT_CONFIG args ["--","--route=merchant"])
//   serve them on :8772 and :8773, then
//   NODE_PATH=$(npm root -g) node production/qa/evidence/touch/close/close_web.mjs
//
// Writes screenshots next to this file and exits non-zero on a failed check.
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import path from "node:path";

const { chromium } = createRequire(import.meta.url)("playwright");
const OUT = process.env.OUT ?? path.dirname(fileURLToPath(import.meta.url));
const URL = process.env.GAME_URL ?? "http://127.0.0.1:8772/index.html";
const MERCHANT_URL = process.env.MERCHANT_URL ?? "http://127.0.0.1:8773/merchant.html";
const VIEW = { width: 844, height: 390 };
const BASE = { width: 640, height: 360 };
const scale = Math.min(VIEW.width / BASE.width, VIEW.height / BASE.height);
const left = (VIEW.width - BASE.width * scale) / 2;
const top = (VIEW.height - BASE.height * scale) / 2;
const toPage = (x, y) => ({ x: left + x * scale, y: top + y * scale });
// Touch pad arrows (tavern touch controls) in page px at 844x390.
const PAD_LEFT = { x: 126, y: 328 };
const PAD_RIGHT = { x: 203, y: 328 };

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const fails = [];
const check = (ok, what) => {
  console.log(`${ok ? "PASS" : "FAIL"}: ${what}`);
  if (!ok) fails.push(what);
};

const browser = await chromium.launch({
  args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
});

async function open(url) {
  const context = await browser.newContext({ viewport: VIEW, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
  const page = await context.newPage();
  const errors = [];
  page.on("console", (m) => {
    if (m.type() === "error" && !/GPU stall|ReadPixels/.test(m.text())) errors.push(m.text());
  });
  page.on("pageerror", (e) => errors.push(String(e)));
  const cdp = await context.newCDPSession(page);
  await page.goto(url);
  await page.waitForSelector("canvas");
  await sleep(9000);
  return { context, page, cdp, errors };
}

async function touch(cdp, at, holdMs = 60) {
  const p = [{ x: at.x, y: at.y, radiusX: 8, radiusY: 8, force: 1, id: 1 }];
  await cdp.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: p });
  await sleep(holdMs);
  await cdp.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
}

const modal = (page) => page.evaluate(() => window.lastOrdersModal ?? { id: "" });

async function waitModal(page, pred, ms = 4000) {
  const end = Date.now() + ms;
  let m = await modal(page);
  while (!pred(m) && Date.now() < end) {
    await sleep(150);
    m = await modal(page);
  }
  return m;
}

// The first dialogue choice row, scanning a column of the canvas for the
// row fill (oak #5C3324); null when no choices show.
async function firstChoiceRow(page) {
  return page.evaluate(({ left, top, scale }) => {
    const c = document.querySelector("canvas");
    const k = c.width / c.clientWidth;
    const off = document.createElement("canvas");
    off.width = 1;
    off.height = c.height;
    const g = off.getContext("2d");
    const x = 720;
    g.drawImage(c, x * k, 0, 1, c.height, 0, 0, 1, c.height);
    const d = g.getImageData(0, 0, 1, c.height).data;
    let run = 0;
    const limit = Math.round((top + 240 * scale) * k);
    for (let y = Math.round((top + 18 * scale) * k); y < limit; y++) {
      const i = y * 4;
      const oak = Math.abs(d[i] - 92) < 10 && Math.abs(d[i + 1] - 51) < 10 && Math.abs(d[i + 2] - 36) < 10;
      run = oak ? run + 1 : 0;
      if (run >= 20 * k) return { x: 620, y: (y - run / 2) / k };
    }
    return null;
  }, { left, top, scale });
}

// Talks through a conversation, picking the first choice each time, until
// the panel [want] opens.
async function talkUntil(page, cdp, want) {
  for (let i = 0; i < 30; i++) {
    const m = await modal(page);
    if (m.id === want) return m;
    const row = await firstChoiceRow(page);
    await touch(cdp, row ?? toPage(320, 60));
    await sleep(row ? 1600 : 900);
  }
  return modal(page);
}

async function closeButton(page, cdp, m) {
  if (typeof m.x !== "number") return;
  await touch(cdp, toPage(m.x, m.y));
  await sleep(900);
}

async function walk(cdp, pad, ms) {
  await touch(cdp, pad, ms);
  await sleep(600);
}

// Taps the HUD's pause button until the pause menu shows (a tap right after
// another may land while the last one is still being released).
async function openPause(page, cdp) {
  let m = { id: "" };
  for (let i = 0; i < 3 && m.id !== "PauseMenu"; i++) {
    await touch(cdp, toPage(617, 22));
    m = await waitModal(page, (x) => x.id === "PauseMenu", 2000);
    if (process.env.DEBUG) console.log("pause try", i, JSON.stringify(m));
  }
  return m;
}

let shotNo = 0;
async function shot(page, name) {
  await page.screenshot({ path: path.join(OUT, `${String(shotNo++).padStart(2, "0")}_${name}_844x390.png`) });
}

// Opens [want] through [patron] (screen px with the camera at an end of the
// room), then closes it by [how]: "button", "outside" or "back".
async function panelCycle(page, cdp, { name, want, patron, how }) {
  await touch(cdp, patron);
  await sleep(2500);
  const m = await talkUntil(page, cdp, want);
  check(m.id === want, `${name}: opened by tapping (${m.id || "nothing"} open)`);
  if (m.id !== want) return;
  check(m.button && m.enabled, `${name}: close button shown and enabled`);
  await shot(page, `${name}_open`);
  if (how === "button") await closeButton(page, cdp, m);
  else if (how === "outside") {
    await touch(cdp, toPage(8, 190));
    await sleep(900);
  } else {
    await page.goBack().catch(() => {});
    await sleep(1200);
  }
  const after = await waitModal(page, (x) => x.id !== want, 2500);
  await shot(page, `${name}_closed_by_${how}`);
  check(after.id !== want, `${name}: closed by ${how === "back" ? "browser back" : how === "outside" ? "a tap outside" : "the close button"}`);
}

// ---------------------------------------------------------------- tavern

{
  const { context, page, cdp, errors } = await open(URL);
  await page.keyboard.press("Enter");
  await sleep(5000);
  // A first touch puts the game in touch mode (and arms the back guard).
  await touch(cdp, toPage(180, 300));
  await sleep(1500);

  // Left end of the room: the camera rests at its left limit.
  await walk(cdp, PAD_LEFT, 3000);
  await panelCycle(page, cdp, { name: "background_mara", want: "BackgroundPanel", patron: toPage(250, 274), how: "button" });
  await walk(cdp, PAD_LEFT, 3000);
  await panelCycle(page, cdp, { name: "tale_board", want: "TalePanel", patron: toPage(593, 240), how: "outside" });
  await walk(cdp, PAD_LEFT, 3000);
  await panelCycle(page, cdp, { name: "forge_brenna", want: "ForgePanel", patron: toPage(512, 274), how: "back" });

  // Right end: Ysolde at 1026 shows at 386; Pip walks 770 to 920 (130 to 280).
  await walk(cdp, PAD_RIGHT, 12000);
  await shot(page, "walked_right");
  // A tap that misses Pip walks the hero (and the camera) towards it, so
  // every try starts again from the right end. Pip's tap target is at least
  // the finger minimum wide (about 41 view px here), so 30 px steps cover it.
  let pipOpen = false;
  for (let sweep = 0; sweep < 2 && !pipOpen; sweep++) {
    for (let x = 130; x <= 280 && !pipOpen; x += 30) {
      await touch(cdp, toPage(x, 274));
      // The hero walks over before the talk starts.
      await waitModal(page, (m) => m.id !== "", 3000);
      const seen = await modal(page);
      if (process.env.DEBUG) console.log("sweep", x, JSON.stringify(seen));
      pipOpen = seen.id === "DialogueView";
      if (!pipOpen) {
        // A stray tap on another station: close what it opened and go on.
        if (seen.id !== "") await closeButton(page, cdp, seen);
        await walk(cdp, PAD_RIGHT, 2500);
      }
    }
  }
  if (pipOpen) {
    await sleep(1500);
    if (process.env.DEBUG) await shot(page, "debug_pip_talk");
    await panelCycle(page, cdp, { name: "pip", want: "PipPanel", patron: toPage(320, 60), how: "button" });
  } else {
    check(false, "pip: found Pip to talk to");
  }

  await walk(cdp, PAD_RIGHT, 4000);
  await touch(cdp, toPage(386, 274));
  await sleep(2500);
  let m = await talkUntil(page, cdp, "FortunePanel");
  check(m.id === "FortunePanel", "fortune: opened by tapping Ysolde");
  if (m.id === "FortunePanel") {
    await shot(page, "fortune_open");
    check(m.button && m.enabled, "fortune: close button shown and enabled before the throw");
    // "Throw the die", the first button on the right of the cloth.
    await touch(cdp, toPage(320, 248));
    await sleep(250);
    const busy = await modal(page);
    await shot(page, "fortune_tumbling_close_disabled");
    check(busy.id === "FortunePanel" && busy.button && !busy.enabled, "fortune: close button disabled while the die tumbles");
    await closeButton(page, cdp, busy);
    check((await modal(page)).id === "FortunePanel", "fortune: a tap on the disabled close button does not close mid-throw");
    const settled = await waitModal(page, (x) => x.enabled, 6000);
    await shot(page, "fortune_landed");
    check(settled.enabled, "fortune: close button enabled once the die lands");
    await closeButton(page, cdp, settled);
    const gone = await waitModal(page, (x) => x.id !== "FortunePanel", 2500);
    await shot(page, "fortune_closed_by_button");
    check(gone.id !== "FortunePanel", "fortune: closed by the close button after the throw");
  }

  // Pause (the HUD's top-right pause button), then Settings from it.
  m = await openPause(page, cdp);
  check(m.id === "PauseMenu", "pause: opened by its touch button");
  await shot(page, "pause_open");
  await closeButton(page, cdp, m);
  check((await waitModal(page, (x) => x.id !== "PauseMenu")).id !== "PauseMenu", "pause: closed by the close button");
  await shot(page, "pause_closed_by_button");
  m = await openPause(page, cdp);
  await touch(cdp, toPage(30, 300));
  await sleep(900);
  check((await waitModal(page, (x) => x.id !== "PauseMenu")).id !== "PauseMenu", "pause: closed by a tap outside");
  m = await openPause(page, cdp);
  await page.goBack().catch(() => {});
  await sleep(1200);
  check((await waitModal(page, (x) => x.id !== "PauseMenu")).id !== "PauseMenu", "pause: closed by browser back");
  m = await openPause(page, cdp);
  // Settings, the second item of the centred pause ledger.
  await touch(cdp, toPage(320, 208));
  m = await waitModal(page, (x) => x.id === "SettingsScreen");
  check(m.id === "SettingsScreen", "settings: opened from pause by tapping");
  await shot(page, "settings_open");
  if (m.id === "SettingsScreen") {
    await closeButton(page, cdp, m);
    const back = await waitModal(page, (x) => x.id === "PauseMenu");
    await shot(page, "settings_closed_by_button");
    check(back.id === "PauseMenu", "settings: closed by the close button, back on the pause menu");
    await closeButton(page, cdp, back);
  }
  check(errors.length === 0, `tavern: no console errors (${errors.length}${errors.length ? ": " + errors[0] : ""})`);
  await context.close();
}

// -------------------------------------------------------------- merchant

{
  const { context, page, cdp, errors } = await open(MERCHANT_URL);
  await touch(cdp, toPage(320, 250));
  await sleep(1500);
  const m = await waitModal(page, (x) => x.id !== "", 3000);
  await shot(page, "merchant_open");
  check(m.button && m.enabled, `merchant: close button shown (${m.id})`);
  const before = m.id;
  await closeButton(page, cdp, m);
  await sleep(2000);
  const after = await modal(page);
  await shot(page, "merchant_closed_by_button");
  check(after.id !== before, `merchant: the close button leaves the shop (${before} -> ${after.id || "nothing"})`);
  // A debug export prints warnings and their backtraces as console errors
  // (the routed shop has no run in progress, so leaving warns): count only
  // engine and script errors.
  const real = errors.filter((e) => /ERROR/.test(e));
  check(real.length === 0, `merchant: no console errors (${real.length}${real.length ? ": " + real[0] : ""})`);
  await context.close();
}

await browser.close();
console.log(fails.length ? `${fails.length} FAILED` : "ALL PASSED");
process.exit(fails.length ? 1 : 0);
