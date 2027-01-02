#!/usr/bin/env node
/* Films somebody using Remi Game Studio, 20 seconds, each picture made in its own time, so the film is smooth on any machine.
     node web/remi/tests/film.cjs <page folder> <film.mp4> [desk.png phone.png]        needs playwright with chromium, and ffmpeg */
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), http = require('http'), { spawnSync } = require('child_process'), { chromium } = require('playwright');
const [PAGE, FILM, DESK, PHONE] = process.argv.slice(2).map((a) => path.resolve(a)), FPS = 25, dir = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-film-'));
const TYPES = { html: 'text/html', js: 'text/javascript', css: 'text/css', svg: 'image/svg+xml', png: 'image/png', woff2: 'font/woff2' };
const server = http.createServer((q, a) => { const f = path.join(PAGE, q.url === '/' ? 'index.html' : decodeURIComponent(q.url)); if (!f.startsWith(PAGE) || !fs.existsSync(f)) { a.writeHead(404); return a.end(); } a.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] || 'application/octet-stream' }); fs.createReadStream(f).pipe(a); });
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const up = (page) => page.waitForFunction(() => Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 });

/** From now on time only goes on when the camera says so. */
function slowTime() {
  let now = 0, on = false, id = 1e6; const real = { raf: requestAnimationFrame.bind(window), now: performance.now.bind(performance), date: Date.now, st: window.setTimeout.bind(window), si: window.setInterval.bind(window) }, frames = new Map(), later = new Map();
  window.requestAnimationFrame = (f) => { if (!on) return real.raf((t) => { if (on) frames.set(++id, f); else f(t); }); frames.set(++id, f); return id; };
  performance.now = () => (on ? now : real.now()); Date.now = () => (on ? 1.8e12 + now : real.date());
  window.setTimeout = (f, ms, ...a) => { if (!on) return real.st(f, ms, ...a); later.set(++id, { f, at: now + (ms || 0), a }); return id; };
  window.setInterval = (f, ms) => { let last = 0; return real.si(() => { if (!on) return f(); if (now - last >= ms) { last = now; f(); } }, 20); };
  const ct = window.clearTimeout.bind(window); window.clearTimeout = (i) => { later.delete(i); ct(i); };
  window.film = (ms) => {
    if (!on) { now = real.now(); on = true; }
    for (let k = 0; k < ms / 16.667 - 0.01; k++) { now += 16.667; for (const [i, l] of [...later]) if (l.at <= now) { later.delete(i); l.f(...l.a); } const f = [...frames.values()]; frames.clear(); f.forEach((g) => g(now)); }
    document.getAnimations().forEach((a) => { if (a.filmed === undefined) { a.pause(); a.filmed = +a.currentTime || 0; } a.filmed += ms; const end = a.effect.getComputedTiming().endTime; if (a.filmed >= end) a.finish(); else a.currentTime = a.filmed; });
  };
}

(async () => {
  await new Promise((r) => server.listen(0, '127.0.0.1', r)); const url = `http://127.0.0.1:${server.address().port}/`, browser = await chromium.launch({ channel: 'chrome', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const room = () => { let r = Remi.app.now().room; r = Remi.room.more(r, 'o', 3); Remi.app.set({ room: r, hero: { look: 'remi' } }); };
  if (DESK) { const p = await browser.newPage({ viewport: { width: 1440, height: 900 } }); await p.addInitScript({ path: require('path').join(__dirname, 'seen.js') }); await p.goto(url); await up(p); await wait(1500); await p.screenshot({ path: DESK }); await p.close(); }
  if (PHONE) { const c = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }), p = await c.newPage(); await p.addInitScript({ path: require('path').join(__dirname, 'seen.js') }); await p.goto(url); await up(p); await p.evaluate(room); await p.locator('.tabs [data-tool=world]').click(); await p.getByRole('radio', { name: 'Evening' }).click(); await wait(1500); await p.screenshot({ path: PHONE }); await c.close(); }

  const page = await browser.newPage({ viewport: { width: 1280, height: 800 } }); await page.addInitScript({ path: require('path').join(__dirname, 'seen.js') }); await page.addInitScript(slowTime); await page.goto(url); await up(page); await wait(800);
  await page.evaluate(() => { const c = document.createElement('div'); c.id = 'hand'; c.innerHTML = '<svg width="26" height="30" viewBox="0 0 26 30"><path d="M3 2l19 14-9 1.500 5 9-4 2-5-9-6 6z" fill="#17352f" stroke="#fff" stroke-width="2"/></svg>'; c.style.cssText = 'position:fixed;z-index:99;pointer-events:none;left:-3px;top:-2px'; document.body.append(c); addEventListener('pointermove', (e) => { c.style.transform = `translate(${e.clientX}px,${e.clientY}px)`; }, true); });
  let n = 0, x = 640, y = 500;
  const shoot = async () => { await page.evaluate((ms) => film(ms), 1000 / FPS); await page.screenshot({ path: path.join(dir, String(n++).padStart(4, '0') + '.jpg'), type: 'jpeg', quality: 92 }); };
  const roll = async (s) => { for (let i = 0; i < s * FPS; i++) await shoot(); };
  const go = async (tx, ty, s = 0.45) => { const m = Math.max(1, Math.round(s * FPS)), fx = x, fy = y; for (let i = 1; i <= m; i++) { const k = i / m, e = k * k * (3 - 2 * k); x = fx + (tx - fx) * e; y = fy + (ty - fy) * e; await page.mouse.move(x, y); await shoot(); } };
  const mid = async (l) => { const b = await l.boundingBox(); return [b.x + b.width / 2, b.y + b.height / 2]; };
  const tap = async (l) => { await go(...await mid(l)); await page.mouse.down(); await shoot(); await page.mouse.up(); }, nav = (t) => page.locator(`#nav [data-tool=${t}]`), radio = (name) => page.getByRole('radio', { name });

  await page.locator('#canvas').focus(); await page.keyboard.down('ArrowRight'); await roll(0.8); await page.keyboard.down('KeyZ'); await roll(0.5); await page.keyboard.up('KeyZ'); await page.keyboard.up('ArrowRight'); await roll(0.3); await page.keyboard.press('KeyX'); await roll(0.5);
  await tap(radio('Tin')); await roll(0.5); await tap(page.locator('.swatches').first().getByRole('radio', { name: 'Gold' })); await roll(0.6); await tap(radio('Remi')); await roll(0.4);
  await tap(nav('world')); await tap(radio('Night')); await roll(0.6); await tap(radio('Lilac')); await roll(0.6);
  await tap(nav('room')); await roll(0.4); const g = await page.locator('#grid').boundingBox(), at = await page.evaluate(() => [Remi.app.game().cx, Remi.app.game().cy]), cell = (i, j) => [g.x + (Math.ceil(at[0] / 24) + i + 0.5 - at[0] / 24) * g.width / 20, g.y + (Math.ceil(at[1] / 24) + j + 0.5 - at[1] / 24) * g.width / 20];
  await go(...cell(8, 6)); await page.mouse.down(); await go(...cell(13, 6), 0.7); await page.mouse.up(); await tap(page.locator('.sign[data-sign]').filter({ hasText: 'Coin' })); await go(...cell(8, 5)); await page.mouse.down(); await go(...cell(12, 5), 0.5); await page.mouse.up(); await roll(0.6);
  await tap(nav('feel')); const s = await page.locator('#s-jump').boundingBox(); await go(s.x + s.width / 2, s.y + 20); await page.mouse.down(); await go(s.x + s.width - 18, s.y + 20, 0.5); await page.mouse.up();
  await page.locator('#canvas').focus(); await page.keyboard.down('ArrowRight'); await page.keyboard.down('KeyZ'); await roll(1); await page.keyboard.up('KeyZ'); await page.keyboard.up('ArrowRight'); await roll(0.3);
  await tap(page.locator('#wish')); for (const c of 'make it evening and call it Moss Bell') { await page.keyboard.type(c); await shoot(); } await page.keyboard.press('Enter'); await roll(1.6);
  console.log(n / FPS + ' s'); await browser.close(); server.close();
  const r = spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-framerate', String(FPS), '-i', path.join(dir, '%04d.jpg'), '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20', '-movflags', '+faststart', FILM], { encoding: 'utf8' }); if (r.status) console.error(r.stderr || r.error);
  fs.rmSync(dir, { recursive: true, force: true });
})();
