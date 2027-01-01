#!/usr/bin/env node
/* Remi put on a device: what comes along, starting without internet, a newer version, the ways back, and that nobody else notices any of it.
     node web/remi/tests/device.cjs <page folder> <folder for pictures>          Needs playwright with chromium. The page is copied, for the test changes it. */
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), http = require('http'), { createHash } = require('crypto'), { chromium } = require('playwright');
const [FROM, SHOTS] = process.argv.slice(2).map((a) => path.resolve(a)), PAGE = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'remi-device-')), 'page');
const TYPES = { html: 'text/html', js: 'text/javascript', css: 'text/css', svg: 'image/svg+xml', jpg: 'image/jpeg', png: 'image/png', woff2: 'font/woff2', txt: 'text/plain', webmanifest: 'application/manifest+json' };
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
let red = 0, net = true, asked = []; const check = (ok, what) => { console.log((ok ? 'PASS: ' : 'FAIL: ') + what); if (!ok) red++; };
const server = http.createServer((q, a) => {
  const name = decodeURIComponent(q.url.split('?')[0]).slice(1) || 'index.html', f = path.join(PAGE, name); if (!net) { q.socket.destroy(); return; }
  if (name === 'around') { a.writeHead(200, { 'content-type': 'text/html' }); a.end('<title>around</title><iframe src="/index.html" style="width:1000px;height:700px"></iframe>'); return; }
  asked.push(name); if (!f.startsWith(PAGE) || !fs.existsSync(f)) { a.writeHead(404); a.end(); return; }
  a.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] || 'application/octet-stream', 'cache-control': 'public, max-age=0, must-revalidate' }); fs.createReadStream(f).pipe(a);
});
const ready = (page) => page.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 });
const says = (page, words) => page.waitForFunction((w) => document.getElementById('says').textContent.includes(w), words, { timeout: 60000 });
const workers = (page) => page.evaluate(() => navigator.serviceWorker.getRegistrations().then((l) => l.length));
const store = (page) => page.evaluate(async () => { if (!await caches.has('remi-studio')) return null; const s = await caches.open('remi-studio'); let bytes = 0; const keys = await s.keys(); for (const k of keys) bytes += (await (await s.match(k)).arrayBuffer()).byteLength; return { files: keys.length, bytes }; });
/** The page as the next build would make it: some files changed, and their sums in sw.js. */
function change(files, sums) {
  const sw = path.join(PAGE, 'sw.js'), text = fs.readFileSync(sw, 'utf8'), m = /const PARTS = (\{.*?\}|null)/.exec(text), parts = JSON.parse(m[1]);
  for (const [f, to] of Object.entries(files)) { fs.writeFileSync(path.join(PAGE, f), to(fs.readFileSync(path.join(PAGE, f), 'utf8'))); parts[f] = sums || createHash('sha256').update(fs.readFileSync(path.join(PAGE, f))).digest('hex').slice(0, 20); }
  fs.writeFileSync(sw, text.replace(m[0], () => 'const PARTS = ' + JSON.stringify(parts)));
}
const until = async (page, ask, arg, ms = 60000) => { for (const end = Date.now() + ms; Date.now() < end; await wait(200)) if (await page.evaluate(ask, arg).catch(() => false)) return; throw new Error('waited in vain: ' + ask); };      // evaluate waits for promises, waitForFunction does not
const waiting = (page, what) => until(page, (w) => navigator.serviceWorker.getRegistrations().then((l) => !!(l[0] && l[0][w])), what);

(async () => {
  fs.cpSync(FROM, PAGE, { recursive: true }); fs.mkdirSync(SHOTS, { recursive: true }); await new Promise((r) => server.listen(0, '127.0.0.1', r)); const url = `http://127.0.0.1:${server.address().port}/`;
  // With the games on the first page (tools/games.js) the studio is studio.html; the frame around and ?fresh still use the old address.
  const studio = url + (fs.existsSync(path.join(PAGE, 'studio.html')) ? 'studio.html' : '');
  const args = ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'], browser = await chromium.launch({ args }), errors = [];
  const open = async (how, at = studio) => { const context = await browser.newContext({ viewport: { width: 1280, height: 800 }, ...how }); await context.addInitScript({ path: path.join(__dirname, 'seen.js') }); const page = await context.newPage(); page.on('pageerror', (e) => errors.push(String(e))); await page.goto(at); return page; };
  try {
    console.log('\n--- somebody passing by'); let page = await open(); await ready(page); await wait(7000);
    check(await workers(page) === 0 && await store(page) === null && !asked.includes('sw.js'), 'nothing is put on the device'); check(await page.locator('#device').isHidden(), 'where the browser offers nothing, there is no button');

    console.log('\n--- in the frame of somebody else'); let other = await open({}, url + 'around'); await wait(5000);
    check(await workers(other) === 0 && await other.frameLocator('iframe').locator('#device').isHidden(), 'neither a button nor a worker'); await other.context().close();

    console.log('\n--- an iPhone'); const phone = { userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 19_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1', viewport: { width: 393, height: 760 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 };
    other = await open(phone); await ready(other); await other.locator('#menu').tap(); await wait(400); await other.screenshot({ path: path.join(SHOTS, 'device-phone-menu.png') }); await other.locator('#device').tap(); await wait(500);
    check(/Add to Home Screen/.test(await other.locator('.steps').textContent()) && await other.locator('.steps li').count() === 4, 'it is told how, in four steps'); await other.locator('.steps').scrollIntoViewIfNeeded(); await other.screenshot({ path: path.join(SHOTS, 'device-phone-steps.png') });
    await other.locator('.tabs [data-tool=keep]').tap(); await wait(300); check(await other.locator('.steps').count() === 0 && await other.locator('#zipIt').count() === 1, 'and Keep is Keep again'); await other.context().close();
    other = await open({ userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.1 Safari/605.1.15' }); await ready(other); await other.locator('#device').click(); check(/Add to Dock/.test(await other.locator('.steps').textContent()), 'Safari on a Mac: Add to Dock'); await other.context().close();

    console.log('\n--- put on the device');
    await page.evaluate(() => { const e = new Event('beforeinstallprompt', { cancelable: true }); e.prompt = () => { window.prompted = true; }; dispatchEvent(e); window.held = e.defaultPrevented; });
    check(await page.evaluate(() => held) && await page.locator('#device').isVisible(), 'the browser offers it: a button in the menu, no banner'); await page.screenshot({ path: path.join(SHOTS, 'device-desk.png') });
    await page.locator('#device').click(); check(await page.evaluate(() => window.prompted === true), 'the button asks the browser'); asked = []; await page.evaluate(() => dispatchEvent(new Event('appinstalled')));
    await says(page, 'I pack my things'); await says(page, 'All of me is here now'); let s = await store(page), size = await page.evaluate(() => Remi.sizes.device);
    check(s.files === Object.keys(JSON.parse(/const PARTS = (\{.*?\})/.exec(fs.readFileSync(path.join(PAGE, 'sw.js'), 'utf8'))[1])).length && Math.abs(s.bytes / 1e6 - size) < 1, `each file is here once: ${s.files} files, ${(s.bytes / 1e6).toFixed(1)} MB, as he said`);
    check(await page.locator('#device').isHidden(), 'the button is gone'); await page.evaluate(() => Remi.app.set({ name: 'Moss Bell' })); await wait(700);

    console.log('\n--- without internet'); net = false; await page.reload(); await ready(page); check(await page.evaluate(() => Remi.app.now().name) === 'Moss Bell', 'it starts, and the game is there');
    await page.locator('#nav [data-tool=keep]').click(); for (const id of ['zipIt', 'projectIt']) { const [d] = await Promise.all([page.waitForEvent('download', { timeout: 120000 }), page.locator('#' + id).click()]); const p = await d.path(); check(fs.statSync(p).size > 1e7, `${id} packs ${(fs.statSync(p).size / 1e6).toFixed(0)} MB`); }

    console.log('\n--- a newer version'); net = true; change({ 'words.js': (t) => t + '\nRemi.newer = 2;\n' }); asked = []; await page.reload(); await ready(page); await waiting(page, 'waiting');
    check(await page.evaluate(() => Remi.newer) === undefined, 'the first start still shows the old one, whole'); check(asked.filter((f) => f !== 'sw.js').join() === 'words.js', 'only the changed file came down: ' + asked);
    await page.reload(); await page.waitForFunction(() => window.Remi && Remi.newer === 2, null, { timeout: 30000 }); await ready(page); const t = await store(page); check(t.files === s.files, 'the second start shows the new one, and the old file is gone'); check(await page.evaluate(() => Remi.app.now().name) === 'Moss Bell', 'the game stayed');
    const second = await page.context().newPage(); await second.goto(studio); await ready(second); change({ 'words.js': (x) => x.replace('newer = 2', 'newer = 3') }); await page.reload(); await ready(page); await waiting(page, 'waiting'); await page.reload(); await ready(page); await wait(1500);
    check(await page.evaluate(() => Remi.newer) === 2, 'open twice: nobody loses the page under his feet'); await second.close(); await page.reload(); await page.waitForFunction(() => window.Remi && Remi.newer === 3, null, { timeout: 30000 }); await ready(page); check(true, 'open once: the new one comes');

    console.log('\n--- things go wrong'); change({ 'icons.js': (x) => x }, 'ffffffffffffffffffff'); await page.reload(); await ready(page); await wait(2500); check(await page.evaluate(() => navigator.serviceWorker.getRegistrations().then((l) => !l[0].waiting && !!l[0].active)), 'a new version that is not whole is not taken'); await page.reload(); await ready(page); check(await page.evaluate(() => Remi.newer) === 3, 'and the one that is here goes on');
    change({ 'icons.js': (x) => x }); await page.evaluate(async () => { const c = await caches.open('remi-studio'), k = (await c.keys()).filter((r) => /game\/game\.bin/.test(r.url))[0]; await c.put(k, new Response('torn')); }); await page.reload(); await page.waitForSelector('body.broken', { timeout: 120000 }); await page.locator('#again').click(); await ready(page);
    check(true, 'a torn copy: "Try again" fetches Remi anew'); check(await page.evaluate(() => Remi.app.now().name) === 'Moss Bell', 'and the game stayed');
    await page.evaluate(() => dispatchEvent(new Event('appinstalled'))); await says(page, 'All of me is here now'); await page.goto(url + '?fresh'); await ready(page); check(await workers(page) === 0 && await store(page) === null, '?fresh throws the copy away');
    await page.goto(studio); await ready(page); await page.evaluate(() => dispatchEvent(new Event('appinstalled'))); await says(page, 'All of me is here now'); fs.writeFileSync(path.join(PAGE, 'sw.js'), fs.readFileSync(path.join(PAGE, 'sw.js'), 'utf8').replace(/const PARTS = \{.*?\}/, 'const PARTS = null')); await page.reload(); await until(page, () => navigator.serviceWorker.getRegistrations().then((l) => !l.length));
    check(await store(page) === null, 'switched off by the owner: it takes itself away'); check(!errors.length, 'no error ' + errors.slice(0, 3).join(' | '));
  } catch (e) { console.error(e); red++; }
  await browser.close(); server.close(); fs.rmSync(path.dirname(PAGE), { recursive: true, force: true }); console.log(red ? `\n${red} RED` : '\nALL GREEN'); process.exit(red ? 1 : 0);
})();
