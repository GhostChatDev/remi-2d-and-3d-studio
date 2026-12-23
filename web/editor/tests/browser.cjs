#!/usr/bin/env node
/* A game goes into the big workshop, is saved there and comes home whole.
     node web/editor/tests/browser.cjs <built page with editor/> <folder for pictures> <a zip with a Godot game>      Needs playwright; about two minutes. */
'use strict';
const fs = require('fs'), path = require('path'), http = require('http'), { chromium } = require('playwright'), unpack = require('../../remi/page/zip.js');
const [PAGE, SHOTS, GAME] = process.argv.slice(2).map((a) => path.resolve(a)), TYPES = { html: 'text/html', js: 'text/javascript', css: 'text/css', svg: 'image/svg+xml', png: 'image/png', wasm: 'application/wasm' };
let red = 0; const check = (ok, what) => { console.log((ok ? 'PASS: ' : 'FAIL: ') + what); if (!ok) red++; }, wait = (ms) => new Promise((r) => setTimeout(r, ms));
const server = http.createServer((q, a) => {
  const f = path.join(PAGE, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html')); if (!f.startsWith(PAGE) || !fs.existsSync(f)) { a.writeHead(404); a.end(); return; }
  const safe = q.url.startsWith('/editor/') && !process.env.PLAIN ? { 'cross-origin-opener-policy': 'same-origin', 'cross-origin-embedder-policy': 'require-corp' } : {};
  a.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] || 'application/octet-stream', ...safe }); fs.createReadStream(f).pipe(a);
});
(async () => {
  fs.mkdirSync(SHOTS, { recursive: true }); await new Promise((r) => server.listen(0, r)); const url = `http://localhost:${server.address().port}/`;
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), context = await browser.newContext({ viewport: { width: 1440, height: 900 }, acceptDownloads: true }), page = await context.newPage(), errors = [], said = [];
  page.on('pageerror', (e) => errors.push(String(e))); page.on('console', (m) => said.push(m.type() + ': ' + m.text())); const shot = (n) => page.screenshot({ path: path.join(SHOTS, `editor-${n}.png`) });
  await page.goto(url + 'editor/'); await page.waitForSelector('body[data-ready]'); check(await page.getByRole('button').count() === 1, 'the first time: one button, a zip of one\'s own'); await shot('door');
  const zip = fs.readFileSync(GAME).toString('base64'); await page.evaluate(async (b) => { await Remi.box.put({ name: 'Little Lantern', folder: 'little-lantern', zip: Remi.zip.bytes(b) }); }, zip); await page.reload(); await page.waitForSelector('body[data-ready]');
  // From Remi himself: the button, a new tab, the game in it.
  const remi = await context.newPage(); await remi.goto(url); await remi.waitForFunction(() => Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 }); await wait(800);
  await remi.locator('#nav [data-tool=keep]').click(); const tab = context.waitForEvent('page'); await remi.getByRole('button', { name: 'Open in the big workshop' }).click(); const next = await tab; await next.waitForSelector('body[data-ready]', { timeout: 90000 });
  check(await next.getByRole('button', { name: /Open .Little Lantern. from Remi/ }).count() === 1, 'Remi carries the game over into a new tab'); await remi.screenshot({ path: path.join(SHOTS, 'editor-keep.png') }); await next.close(); await remi.close();
  await page.evaluate(async (b) => { await Remi.box.put({ name: 'Little Lantern', folder: 'little-lantern', zip: Remi.zip.bytes(b) }); }, zip); await page.reload(); await page.waitForSelector('body[data-ready]');
  const from = Date.now(); await page.getByRole('button', { name: /Little Lantern/ }).click(); await page.waitForSelector('#canvas:not([hidden])', { timeout: 120000 }); console.log(`      the editor starts after ${Date.now() - from} ms`);
  const inside = () => page.evaluate(() => Remi.files.games()); let g = []; for (let i = 0; i < 60 && !g.length; i++) { await wait(1000); g = await inside(); }
  check(g.length === 1 && g[0].folder === 'little-lantern', 'the game lies in this browser: ' + JSON.stringify(g));
  await wait(+(process.env.OPEN || 45) * 1000); await shot('open'); fs.writeFileSync(path.join(SHOTS, 'editor.log'), said.join('\n'));
  await page.keyboard.press('Control+Shift+S').catch(() => {}); await wait(500); await page.keyboard.press('Escape'); await wait(300); await page.keyboard.press('Control+s'); await wait(4000); await shot('saved');
  const down = page.waitForEvent('download'); await page.locator('#home').click(); const file = path.join(SHOTS, 'home.zip'); await (await down).saveAs(file);
  const names = unpack.list(new Uint8Array(fs.readFileSync(file))).map((f) => f.name), before = unpack.list(new Uint8Array(fs.readFileSync(GAME))).map((f) => f.name).filter((n) => !n.endsWith('/')), top = before.find((n) => n.endsWith('project.godot')).replace('project.godot', '');
  const lost = before.filter((n) => !names.includes('little-lantern/' + n.slice(top.length))); check(!lost.length && !names.some((n) => n.includes('/.godot/')), `it comes home whole: ${names.length} files, lost ${lost.slice(0, 5)}`);
  page.on('dialog', (d) => d.accept()); await page.goto(url + 'editor/'); await page.waitForSelector('body[data-ready]'); check(await page.getByRole('button', { name: 'Go on with little-lantern' }).count() === 1, 'after a reload it can be gone on with'); await shot('again');
  check(!errors.length, 'no error on the page ' + errors.slice(0, 3).join(' | ')); await browser.close(); server.close(); console.log(red ? 'RED: ' + red : 'GREEN'); process.exit(red ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
