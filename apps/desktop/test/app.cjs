#!/usr/bin/env node
/* Somebody uses the finished Linux app: makes a game, plays, saves, opens, closes, starts again, and no net is there.
     xvfb-run -a node apps/desktop/test/app.cjs <program remi-studio> <folder for pictures>          Needs playwright, not its browser.
   With the net really cut, on Linux: python3 -I apps/desktop/test/no_net.py xvfb-run -a -s "-screen 0 1440x900x24" node apps/desktop/test/app.cjs ...
   The app has no door for tests: this speaks with it as a browser's own tools do. The system's window for saving can not be pressed from here, so files go to a folder that is
   set through that same door, and the picture of the window is all that is seen of it. As root the sandbox is off (--no-sandbox); everybody else has it on. */
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), { spawn, spawnSync } = require('child_process'), { chromium } = require('playwright');
const [PROGRAM, SHOTS] = process.argv.slice(2).map((a) => path.resolve(a)), HOME = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-app-')), PORT = 9333 + process.pid % 500;
const wait = (ms) => new Promise((r) => setTimeout(r, ms)); let red = 0; const check = (ok, what) => { console.log((ok ? 'PASS: ' : 'FAIL: ') + what); if (!ok) red++; };
const args = [...(process.getuid() === 0 ? ['--no-sandbox'] : []), `--user-data-dir=${path.join(HOME, 'data')}`, `--remote-debugging-port=${PORT}`];
const cut = Object.keys(os.networkInterfaces()).every((n) => n === 'lo');
let app = null, browser = null; const errors = [];
async function start() {
  app = spawn(PROGRAM, args, { stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, HOME, XDG_CONFIG_HOME: path.join(HOME, 'config'), ELECTRON_RUN_AS_NODE: '1', http_proxy: '', https_proxy: '', HTTPS_PROXY: '', HTTP_PROXY: '' } }); let said = ''; app.stderr.on('data', (d) => { said += d; });
  for (let i = 0; i < 100 && !browser; i++) { await wait(300); browser = await chromium.connectOverCDP(`http://127.0.0.1:${PORT}`).catch(() => null); }
  if (!browser) throw new Error('the app did not start:\n' + said.slice(-1500));
  let page; for (let i = 0; i < 50 && !page; i++) { page = browser.contexts()[0].pages().find((p) => p.url().startsWith('remi://')); await wait(200); }
  page.on('pageerror', (e) => errors.push(String(e))); page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  await page.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 180000 }); return page;
}
async function stop(page) { const over = new Promise((r) => app.on('exit', r)); await page.evaluate(() => window.close()).catch(() => {}); const code = await Promise.race([over, wait(15000).then(() => 'still there')]); await browser.close().catch(() => {}); browser = null; return code; }
const shot = (page, name) => page.screenshot({ path: path.join(SHOTS, `desktop-${name}.png`) });

(async () => {
  fs.mkdirSync(SHOTS, { recursive: true }); const down = path.join(HOME, 'files'); fs.mkdirSync(down);
  try {
    const from = Date.now(); let page = await start(); check(true, `the game runs after ${((Date.now() - from) / 1000).toFixed(1)} s, from ${page.url()}`); await wait(1500); await shot(page, '1-start'); spawnSync('import', ['-window', 'root', path.join(SHOTS, 'desktop-0-screen.png')]);
    const about = await page.evaluate(() => ({ node: typeof require + typeof process + typeof module, safe: isSecureContext, title: document.title, button: document.getElementById('device').hidden, sw: navigator.serviceWorker ? navigator.serviceWorker.controller : null, worklet: !!window.AudioWorkletNode }));
    check(about.node === 'undefined'.repeat(3) && about.safe && about.worklet, 'the page has no Node, but sound'); check(about.button && !about.sw, 'and no "Put Remi on this device"');
    const out = await page.evaluate(async () => { const t = {}; for (const u of ['https://example.com/', 'http://127.0.0.1:1/', 'file:///etc/hostname', 'remi://studio/../main.js', 'remi://studio/%2e%2e/main.js', 'remi://studio/%2e%2e%2fmain.js', 'remi://other/index.html']) t[u] = await fetch(u).then((r) => r.status, () => 'no'); return t; });
    check(Object.values(out).every((v) => v === 'no' || v === 404), 'it reaches neither the net nor files beside the page ' + JSON.stringify(out));

    await page.locator('#wish').fill('make it night and call it Moss Bell'); await page.locator('#wish').press('Enter'); await wait(900); const made = await page.evaluate(() => Remi.app.now()); check(made.name === 'Moss Bell' && made.world.time === 'night', 'a game is made'); check(/^Moss Bell/.test(await page.title()), 'the window bears its name');
    await page.locator('#nav [data-tool=hero]').click(); await page.locator('[role=radio]').nth(2).click(); await wait(800); await shot(page, '2-made');
    await page.evaluate(() => { const O = Remi.game.send; window.modes = []; const h = RemiPage.heard; RemiPage.heard = (l) => { const w = JSON.parse(l); if (w.e === 'jump') modes.push('jump'); h(l); }; });
    await page.locator('#play').click(); await wait(1200); check(await page.evaluate(() => !!document.fullscreenElement), 'Play fills the screen'); await page.keyboard.down('ArrowRight'); await wait(500); await page.keyboard.press('KeyZ', { delay: 200 }); await wait(500); await shot(page, '3-play'); await page.keyboard.up('ArrowRight');
    check(await page.evaluate(() => modes.includes('jump')), 'he runs and jumps'); await page.evaluate(() => document.exitFullscreen()); await wait(800); check(!await page.evaluate(() => document.body.classList.contains('playing')), 'and back');

    const cdp = await browser.newBrowserCDPSession(); await cdp.send('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: down });
    const file = async (id, end) => { await page.locator(id).click(); for (let i = 0; i < 300; i++) { await wait(200); const f = fs.readdirSync(down).find((n) => n.endsWith(end) && !fs.existsSync(path.join(down, n + '.crdownload'))); if (f && fs.statSync(path.join(down, f)).size) return path.join(down, f); } return ''; };
    await page.locator('#nav [data-tool=keep]').click(); await wait(300); const json = await file('button:has-text("Save the file")', '.remi.json'); check(json && JSON.parse(fs.readFileSync(json, 'utf8')).name === 'Moss Bell', 'Save the file: ' + path.basename(json || '-'));
    const zip = await file('#zipIt', 'moss-bell.zip'); check(zip && spawnSync('unzip', ['-tqq', zip]).status === 0, `the game as a page: ${zip ? (fs.statSync(zip).size / 1e6).toFixed(0) : 0} MB`);
    await page.locator('#new').click(); await wait(500); check(await page.evaluate(() => Remi.app.now().name) !== 'Moss Bell', 'a new game'); await page.locator('#nav [data-tool=keep]').click(); await page.locator('input[type=file]').setInputFiles(json); await wait(700); check(await page.evaluate(() => Remi.app.now().name) === 'Moss Bell', 'and the file is open again');

    const twin = spawnSync(PROGRAM, args.filter((a) => !/debugging/.test(a)), { timeout: 20000, env: { ...process.env, HOME, XDG_CONFIG_HOME: path.join(HOME, 'config') } }); check(twin.status === 0, 'started twice: the second one leaves, one window stays');
    await page.locator('#wish').fill('jump 80'); await page.locator('#wish').press('Enter'); await wait(300); check(await stop(page) === 0, 'closed'); const place = path.join(HOME, 'data/window.json'); const was = JSON.parse(fs.readFileSync(place, 'utf8')); check(was.bounds.width >= 380, 'the size of the window is kept ' + JSON.stringify(was));
    fs.writeFileSync(place, JSON.stringify({ bounds: { x: 40, y: 30, width: 1010, height: 720 }, large: false })); page = await start(); await wait(500); const now = await page.evaluate(() => ({ w: outerWidth, h: outerHeight, name: Remi.app.now().name, jump: Remi.app.now().feel.jump, games: document.querySelectorAll('.game').length }));
    check(Math.abs(now.w - 1010) < 30 && Math.abs(now.h - 720) < 60, 'and it opens as it was ' + now.w + ' x ' + now.h); check(now.name === 'Moss Bell' && now.jump === 80, 'the last change, a moment before closing, is there'); await shot(page, '4-again'); check(await stop(page) === 0, 'closed again');
    fs.writeFileSync(place, JSON.stringify({ bounds: { x: 9000, y: 9000, width: 700, height: 600 } })); page = await start(); check(await page.evaluate(() => screenX) < 3000, 'a window from a screen that is gone comes back');
    await page.evaluate(() => { location.href = 'https://example.com/'; }).catch(() => {}); await wait(1500); const list = await fetch(`http://127.0.0.1:${PORT}/json`).then((r) => r.json()); check(list.some((t) => t.url.startsWith('remi://studio/')) && !list.some((t) => /example/.test(t.url)), 'nothing foreign opens in the window'); const over = new Promise((r) => app.on('exit', r)); app.kill(); await Promise.race([over, wait(10000)]);
    check(!errors.filter((e) => !/example\.com|127\.0\.0\.1:1|file:|remi:\/\/|ERR_|Failed to load resource|Content Security/.test(e)).length, 'no error ' + errors.slice(0, 6).join(' | '));
  } catch (e) { console.error(e); red++; if (app) app.kill(); }
  fs.rmSync(HOME, { recursive: true, force: true, maxRetries: 10, retryDelay: 300 });      // its helpers write a moment longer
  console.log((red ? `\n${red} RED` : '\nALL GREEN') + (cut ? '' : '  (this computer had a net meanwhile)')); process.exit(red ? 1 : 0);
})();
