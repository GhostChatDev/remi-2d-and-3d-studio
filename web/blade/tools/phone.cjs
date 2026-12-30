// Looks at the game in a real browser: a desktop picture of the title, a cut and the boss, then a phone upright and
// sideways with two fingers down. Needs Playwright with Chromium. It is a tool to look with, not a test.
//   node web/blade/tools/phone.cjs <folder for the pictures>
"use strict";
const { chromium, devices } = require("playwright");
const http = require("node:http"), fs = require("node:fs"), path = require("node:path");

const game = path.join(__dirname, ".."), out = path.resolve(process.argv[2] || "pictures");
const types = { ".html": "text/html", ".js": "text/javascript", ".json": "application/json", ".webp": "image/webp" };
const server = http.createServer((q, r) => {
  const name = q.url.split("?")[0], file = path.join(game, name === "/" ? "index.html" : path.normalize(name));
  if (!types[path.extname(file)] || !fs.existsSync(file)) { r.statusCode = 404; return r.end(); }
  r.setHeader("content-type", types[path.extname(file)]);
  r.end(fs.readFileSync(file));
});

async function open(browser, options, errors) {
  const context = await browser.newContext(options), page = await context.newPage();
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => m.type() === "error" && !m.text().includes("Failed to load resource") && errors.push(m.text()));
  await page.route(/googleapis|gstatic/, (r) => r.abort());
  await page.goto(`http://localhost:${server.address().port}/`);
  await page.waitForTimeout(900);
  return { context, page };
}

async function desktop(browser, errors) {
  const { context, page } = await open(browser, { viewport: { width: 1280, height: 800 } }, errors);
  const snap = (name) => page.locator("#stage").screenshot({ path: path.join(out, `public-${name}.png`) });
  await snap("title");
  await page.click("#go");
  await page.evaluate(() => { window.requestAnimationFrame = () => 0; });      // from here on the clock is ours
  await page.waitForTimeout(100);
  const run = (n, keys = {}) => page.evaluate(([n, keys]) => {
    Object.assign(G.keys, { left: false, right: false, up: false, jump: false, blade: false, dash: false, shot: false }, keys);
    for (let i = 0; i < n; i++) { step(); for (const e of G.ev) see(e); G.ev.length = 0; draw(); }
  }, [n, keys]);
  await run(30, { right: true });
  await page.evaluate(() => { const f = G.s.foes[0]; G.h.x = f.x - 95; G.h.y = f.y + f.h; G.h.face = 1; f.chill = 90; G.h.safe = 200; });
  await run(30);
  await run(1, { blade: true });
  await run(8);
  await snap("cut");
  await page.evaluate(() => { const b = G.s.boss; Object.assign(G.h, { x: b.x + 140, y: GROUND, vy: 0, safe: 0, hp: 8, atk: null }); });
  await run(12, { right: true });
  await run(175);
  await snap("boss");
  await context.close();
}

async function phone(browser, name, options, errors) {
  const { context, page } = await open(browser, options, errors);
  await page.tap("#go");
  await page.waitForTimeout(300);
  const middle = async (sel) => { const b = await page.locator(sel).boundingBox(); return { x: b.x + b.width / 2, y: b.y + b.height / 2 }; };
  const right = await middle("[data-k=right]"), blade = await middle("#b-blade");
  const touch = await context.newCDPSession(page), send = (type, points) => touch.send("Input.dispatchTouchEvent", { type, touchPoints: points });
  await send("touchStart", [{ ...right, id: 1 }]);
  await page.waitForTimeout(700);
  await send("touchStart", [{ ...right, id: 1 }, { ...blade, id: 2 }]);
  await page.waitForTimeout(90);
  const down = await page.evaluate(() => [G.h.st, !!G.keys.right, !!G.keys.blade]);
  await page.screenshot({ path: path.join(out, `public-phone-${name}.png`) });
  await send("touchEnd", []);
  await page.waitForTimeout(80);
  const after = await page.evaluate(() => ({ x: Math.round(G.h.x), held: [!!G.keys.right, !!G.keys.blade], wider: document.documentElement.scrollWidth > innerWidth }));
  console.log(name, "with two fingers", down, "after", after);
  await context.close();
}

server.listen(0, async () => {
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch(), errors = [];
  try {
    await desktop(browser, errors);
    await phone(browser, "upright", devices["Pixel 7"], errors);
    await phone(browser, "sideways", devices["Pixel 7 landscape"], errors);
  } finally {
    await browser.close();
    server.close();
  }
  console.log("errors", errors);
  process.exitCode = errors.length ? 1 : 0;
});
