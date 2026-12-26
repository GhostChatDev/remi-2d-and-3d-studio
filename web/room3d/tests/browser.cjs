// node web/room3d/tests/browser.cjs <page folder> <pictures> [part]      opens the test as a phone does. Parts: normal, light, away, broken, dies, lost, slash, side. One after the other without a part.
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), assert = require('assert'), { chromium } = require('playwright');
const [root, shots, only] = [path.resolve(process.argv[2]), path.resolve(process.argv[3]), process.argv[4]];
fs.mkdirSync(shots, { recursive: true });
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.bin': 'application/octet-stream' };
const phone = { viewport: { width: 390, height: 800 }, deviceScaleFactor: 1, isMobile: true, hasTouch: true };      // a real phone has 3: here everything is painted by the processor

const PARTS = {
  /** The whole way: start, look, verdict, numbers, copy. And nothing but this folder is ever asked for. */
  async normal(p) {
    await p.goto(p.home + '?seconds=6'); await p.screenshot({ path: `${shots}/ask.png` });
    assert.match(await p.innerText('#ask'), /Nothing about you or your phone is sent/);
    await p.tap('#start'); await p.waitForSelector('[data-now=run]', { timeout: 60000 }); await p.waitForTimeout(2500); await p.screenshot({ path: `${shots}/run.png` });
    await p.waitForSelector('[data-now=done]', { timeout: 60000 }); await p.screenshot({ path: `${shots}/done.png` });
    const said = await p.innerText('#done'); console.log(said);
    assert.match(said, /^(Good|So-so|Too slow)\n/); assert.match(said, /half a minute/); assert.match(said, /Pictures a second: \d+/); assert.match(said, /Longest wait/);
    const [, draws, tris] = /(\d+) draw calls · ([\d,]+) triangles/.exec(said);
    assert.ok(+draws > 5 && +draws < 100, draws + ' draw calls'); assert.ok(+tris.replace(/,/g, '') > 30000 && +tris.replace(/,/g, '') < 60000, tris + ' triangles');
    await p.context().grantPermissions(['clipboard-read', 'clipboard-write']); await p.tap('#copy'); await p.waitForFunction(() => /Copied/.test(document.getElementById('copy').textContent));
    assert.match(await p.evaluate(() => navigator.clipboard.readText()), /^3D test: (Good|So-so|Too slow)\nPictures/);
    assert.deepStrictEqual(await p.evaluate(() => [Object.keys(localStorage).length, document.cookie]), [0, '']);
  },
  async light(p) {
    await p.goto(p.home + '?light&seconds=2'); await p.tap('#start'); await p.waitForSelector('[data-now=done]', { timeout: 60000 });
    const said = await p.innerText('#done'); assert.match(said, /^[^\n]+, (but only|even) the light version\n/); assert.strictEqual(await p.innerText('#other'), 'Try the usual version');
    assert.ok(+/([\d,]+) triangles/.exec(said)[1].replace(/,/g, '') < 45000, 'no shadow, fewer triangles: ' + said);
  },
  /** Somebody looks at a message in the middle: what was measured so far is thrown away, and the time away is no long wait. */
  async away(p) {
    await p.goto(p.home + '?seconds=3'); await p.tap('#start'); await p.waitForFunction(() => /\d/.test(document.getElementById('left').textContent), null, { timeout: 60000 });
    await p.evaluate(() => { Object.defineProperty(document, 'hidden', { get: () => window.gone, configurable: true }); window.gone = true; document.dispatchEvent(new Event('visibilitychange')); });
    await p.waitForTimeout(8000); assert.strictEqual(await p.getAttribute('body', 'data-now'), 'run', 'it does not end while nobody looks');
    await p.evaluate(() => { window.gone = false; document.dispatchEvent(new Event('visibilitychange')); });
    assert.match(await p.innerText('#left'), /counts anew/);
    await p.waitForSelector('[data-now=done]', { timeout: 60000 }); assert.ok(+/one picture: ([\d.]+)/.exec(await p.innerText('#done'))[1] < 3, 'the time away was counted');
  },
  async broken(p) {
    await p.route('**/yard.bin', (r) => r.abort()); await p.goto(p.home); await p.tap('#start'); await p.waitForSelector('[data-now=no]');
    assert.match(await p.innerText('#no'), /did not load/); await p.unroute('**/yard.bin'); await p.tap('#retry'); await p.waitForSelector('[data-now=ask]');
    await p.route('**/engine.bin', () => {}); await p.tap('#start'); await p.waitForSelector('[data-now=no]', { timeout: 30000 }); assert.match(await p.innerText('#no'), /too slow or gone/); await p.unroute('**/engine.bin');
    await p.addInitScript(() => { HTMLCanvasElement.prototype.getContext = () => null; }); await p.reload(); await p.tap('#start'); await p.waitForSelector('[data-now=no]'); assert.match(await p.innerText('#no'), /cannot paint in 3D/);
  },
  /** Nothing that breaks may end in a verdict: the engine dies, the shaders fail, there is no memory. */
  async dies(p) {
    await p.goto(p.home); await p.tap('#start'); await p.waitForSelector('[data-now=run]', { timeout: 60000 });
    await p.evaluate(() => { for (const f of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced']) WebGL2RenderingContext.prototype[f] = () => { throw new WebAssembly.RuntimeError('memory access out of bounds'); }; });
    await p.waitForSelector('[data-now=no]', { timeout: 15000 }); assert.match(await p.innerText('#no'), /no verdict/); p.expected(/memory access/);
    await p.goto(p.home); await p.evaluate(() => { const own = WebGL2RenderingContext.prototype.shaderSource; WebGL2RenderingContext.prototype.shaderSource = function (s, text) { return own.call(this, s, /shadow|light/i.test(text) ? text + '\nbroken' : text); }; });
    await p.tap('#start'); await p.waitForSelector('[data-now=no]', { timeout: 60000 }); assert.match(await p.innerText('#no'), /could not paint/);
    await p.goto(p.home); await p.evaluate(() => { WebAssembly.instantiateStreaming = WebAssembly.instantiate = () => Promise.reject(new RangeError('could not allocate memory')); });
    await p.tap('#start'); await p.waitForSelector('[data-now=no]', { timeout: 20000 }); assert.match(await p.innerText('#no'), /lack of memory/); p.expected(/allocate|undefined|unwind|Abort/i);
  },
  /** The phone takes the picture away: in the middle there is no verdict, and one that stands already stays. */
  async lost(p) {
    const lose = () => p.evaluate(() => document.getElementById('canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext());
    p.on('dialog', (d) => { p.asked = true; d.dismiss(); });
    await p.goto(p.home + '?seconds=2'); await p.tap('#start'); await p.waitForSelector('[data-now=done]', { timeout: 60000 }); const had = await p.innerText('#done');
    await lose(); await p.waitForTimeout(1000); assert.strictEqual(await p.innerText('#done'), had); assert.ok(await p.isVisible('#done'));
    await p.goto(p.home); await p.tap('#start'); await p.waitForSelector('[data-now=run]', { timeout: 60000 }); await lose(); await p.waitForSelector('[data-now=no]'); assert.match(await p.innerText('#no'), /no verdict/);
    assert.ok(!p.asked, 'the engine opened a window of its own');
  },
  /** The address without the slash at its end, as a person types it. */
  async slash(p) {
    await p.goto(p.home + '3d-test?seconds=2'); await p.waitForSelector('[data-now=ask]'); assert.match(p.url(), /3d-test\/\?seconds=2/); assert.match(await p.innerText('#mb'), /^\d/);
    await p.tap('#start'); await p.waitForSelector('[data-now=done]', { timeout: 60000 });
    await p.route('**/test.js', (r) => r.abort()); await p.goto(p.home); assert.match(await p.innerText('#dead'), /did not load/);
  },
  /** A phone on its side and a small one: every button can be reached. */
  async side(p) {
    for (const [width, height] of [[740, 360], [320, 568]]) {
      await p.setViewportSize({ width, height }); await p.goto(p.home + '?seconds=2'); await p.tap('#start'); await p.waitForSelector('[data-now=done]', { timeout: 60000 });
      await p.locator('#copy').scrollIntoViewIfNeeded(); assert.ok(await p.locator('#copy').isVisible()); await p.screenshot({ path: `${shots}/done-${width}.png` });
      const b = await p.locator('#done').boundingBox(); assert.ok(b.x >= 0 && b.y >= 0 && b.x + b.width <= width && b.y + b.height <= height, JSON.stringify(b));
    }
  },
};

(async () => {
  const server = http.createServer((q, a) => {
    const file = path.join(root, new URL(q.url, 'http://x').pathname.replace(/^\/3d-test$/, '/').replace('/3d-test/', '/').replace(/\/$/, '/index.html'));      // both addresses give the page, no word about the slash: so does Vercel, as far as we know
    if (!file.startsWith(root) || !fs.existsSync(file)) { a.writeHead(404); return a.end(); }
    a.writeHead(200, { 'content-type': TYPES[path.extname(file)] || 'text/plain' }); fs.createReadStream(file).pipe(a);
  }).listen(0);
  const home = `http://localhost:${server.address().port}/`, browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  let red = 0;
  for (const name of only ? [only] : Object.keys(PARTS)) {
    const page = await (await browser.newContext(phone)).newPage(), bad = [];
    page.home = home; page.expected = (what) => bad.splice(0, bad.length, ...bad.filter((b) => !what.test(b)));
    page.on('pageerror', (e) => bad.push('error: ' + e.message)); page.on('request', (r) => { if (!r.url().startsWith(home) && !/^(blob|data):/.test(r.url())) bad.push('asks for ' + r.url()); if (r.method() !== 'GET') bad.push('sends to ' + r.url()); });
    page.on('console', (m) => { if (/Content Security Policy|SCRIPT ERROR|USER ERROR/.test(m.text())) bad.push(m.text().slice(0, 300)); });
    try { await PARTS[name](page); assert.deepStrictEqual(bad, []); console.log('ok ' + name); } catch (e) { red++; console.log('RED ' + name + ': ' + e.message.slice(0, 1200)); await page.screenshot({ path: `${shots}/red-${name}.png` }).catch(() => {}); }
    await page.context().close();
  }
  await browser.close(); server.close(); process.exit(red ? 1 : 0);
})();
