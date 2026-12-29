// node web/remi/tests/three.cjs <page folder> <pictures> [part]      somebody uses the 3D page. Parts: desk, phone, link, old, away. All at once without a part; about a minute.
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), assert = require('assert'), { chromium, devices } = require('playwright');
const [root, shots, only] = [path.resolve(process.argv[2]), path.resolve(process.argv[3]), process.argv[4]]; fs.mkdirSync(shots, { recursive: true });
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.png': 'image/png', '.webp': 'image/webp', '.jpg': 'image/jpeg', '.woff2': 'font/woff2' };
const DESK = { viewport: { width: 1000, height: 640 } }, PHONE = { ...devices['iPhone 13'], deviceScaleFactor: 1 };      // everything is painted by the processor here
const ready = (p) => p.waitForFunction(() => document.body.dataset.ready === '1', null, { timeout: 80000 });
const shelf = (p) => p.evaluate(() => JSON.parse(localStorage.getItem('remi-studio-3d')));

const PARTS = {
  desk: [DESK, async (p) => {
    await p.goto(p.home); await ready(p); await p.screenshot({ path: `${shots}/three_desk.png` });
    const looks = async () => (await p.locator('#canvas').screenshot()).toString('base64'); const before = await looks();
    await p.getByRole('radio', { name: /^Bram/ }).click(); assert.strictEqual((await shelf(p)).hero.who, 'bram');
    await p.getByRole('tab', { name: 'Colours' }).click(); await p.getByRole('radiogroup', { name: 'Hair' }).getByRole('radio', { name: 'Red' }).click(); assert.strictEqual((await shelf(p)).hero.hair, '#c83c44');
    await p.getByRole('tab', { name: 'World' }).click(); await p.getByRole('radio', { name: /village/ }).click(); await p.getByRole('radio', { name: 'Night' }).click();
    await p.waitForTimeout(700); const smooth = await looks(); await p.screenshot({ path: `${shots}/three_smooth.png` });
    await p.getByRole('radio', { name: /^Arcade/ }).click(); assert.strictEqual((await shelf(p)).look, 'arcade'); await p.waitForTimeout(1500); assert.notStrictEqual(await looks(), smooth); await p.screenshot({ path: `${shots}/three_arcade.png` });
    await p.getByRole('radio', { name: /^Dream/ }).click(); assert.strictEqual((await shelf(p)).look, 'dream'); await p.waitForTimeout(1500); assert.notStrictEqual(await looks(), smooth); await p.screenshot({ path: `${shots}/three_dream.png` });
    await p.getByRole('radio', { name: /^Smooth/ }).click(); assert.strictEqual((await shelf(p)).look, undefined); await p.getByRole('radio', { name: /^Arcade/ }).click();
    await p.waitForTimeout(700); assert.notStrictEqual(await looks(), before); await p.screenshot({ path: `${shots}/three_changed.png` });
    await p.getByRole('tab', { name: 'Feel' }).focus(); await p.keyboard.press('ArrowRight'); assert.strictEqual(await p.getByRole('tab', { name: 'Hero' }).getAttribute('aria-selected'), 'true');
    await p.locator('#play').click(); await p.waitForFunction(() => document.getElementById('canvas').dataset.mode === 'play'); await p.keyboard.down('ArrowUp'); await p.waitForTimeout(900); await p.keyboard.up('ArrowUp'); await p.screenshot({ path: `${shots}/three_play.png` });
    await p.keyboard.press('Escape'); assert.ok(await p.locator('#play').isVisible()); assert.ok(!(await p.locator('#leave').isVisible()));
    await p.reload(); await ready(p); assert.strictEqual((await shelf(p)).sky, 'night');
  }],
  phone: [PHONE, async (p) => {
    await p.goto(p.home); await ready(p); await p.screenshot({ path: `${shots}/three_phone.png` });
    for (const id of ['home', 'send', 'play']) { const b = await p.locator('#' + id).boundingBox(); assert.ok(b.width >= 40 && b.height >= 40 && b.x >= 0 && b.x + b.width <= 390, id); }
    assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'nothing to push sideways');
    await p.locator('#play').tap(); await p.waitForFunction(() => document.getElementById('canvas').dataset.mode === 'play'); await p.waitForTimeout(700); await p.screenshot({ path: `${shots}/three_phone_play.png` });
    const c = await p.locator('#canvas').boundingBox(); assert.ok(c.width >= 389 && c.height > 600, 'the game has the whole screen'); await p.locator('#leave').tap(); assert.ok(await p.locator('#play').isVisible());
  }],
  link: [DESK, async (p) => {
    const T = require('../page/three.js'), g = T.clean({ name: 'Two Lamps', hero: { who: 'ysa' }, isle: 'tower', sky: 'evening' });
    await p.goto(p.home + '#three=' + T.packed(g)); await ready(p); assert.deepStrictEqual(await shelf(p), g); assert.strictEqual(await p.locator('#name').inputValue(), 'Two Lamps'); assert.ok(!p.url().includes('#')); await p.screenshot({ path: `${shots}/three_link.png` });
  }],
  old: [DESK, async (p) => {      // a phone without WebGL 2: words instead of a black box, and not one byte of the engine
    await p.addInitScript(() => { const was = HTMLCanvasElement.prototype.getContext; HTMLCanvasElement.prototype.getContext = function (k, ...a) { return /webgl/.test(k) ? null : was.call(this, k, ...a); }; });
    await p.goto(p.home); await p.getByText('This browser is too old for 3D').waitFor(); assert.ok(await p.locator('#play').isDisabled()); assert.ok(!p.asked.some((u) => /engine\.bin/.test(u)));
  }],
  away: [DESK, async (p) => {
    let gone = true; await p.route('**/engine.bin', (r) => (gone ? r.abort() : r.continue()));
    await p.goto(p.home); await p.getByText('Is the internet there?').waitFor(); gone = false; await p.locator('#again').click(); await ready(p); assert.ok(await p.locator('#play').isEnabled());
  }]
};
(async () => {
  const server = http.createServer((q, r) => { const f = path.join(root, path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/\/$/, '/index.html')); fs.readFile(f, (e, b) => { if (e || !f.startsWith(root)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': TYPES[path.extname(f)] || 'application/octet-stream' }); r.end(b); }); });
  await new Promise((r) => server.listen(0, r)); const base = `http://localhost:${server.address().port}/`, browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] }); let red = 0;
  const one = async (name) => {
    const [how, go] = PARTS[name], c = await browser.newContext(how), p = await c.newPage(), bad = []; p.home = base + '3d.html'; p.asked = [];
    p.on('request', (r) => { p.asked.push(r.url()); if (!r.url().startsWith(base) && !/^(blob|data):/.test(r.url())) bad.push('asked for ' + r.url()); }); p.on('pageerror', (e) => bad.push(String(e)));
    try { await go(p); assert.deepStrictEqual(bad, []); console.log('PASS:', name); } catch (e) { red++; console.log('FAIL:', name, String(e.message).slice(0, 600)); await p.screenshot({ path: `${shots}/three_red_${name}.png` }).catch(() => {}); }
    await c.close();
  };
  for (const two of only ? [[only]] : [['desk', 'old'], ['phone', 'link'], ['away']]) await Promise.all(two.map(one));
  await browser.close(); server.close(); console.log(red ? 'RED' : 'GREEN'); process.exit(red ? 1 : 0);
})();
