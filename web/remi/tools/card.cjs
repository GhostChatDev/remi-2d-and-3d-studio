#!/usr/bin/env node
/* Makes page/card.jpg, the picture that a chat shows under a link to Remi Game Studio: Remi, and the real game beside him.
     node web/remi/tools/card.cjs <page folder> [picture of the game]        without a picture he walks a little and is taken as he stands. Needs a built page and playwright with chromium; look at the picture afterwards */
'use strict';
const fs = require('fs'), path = require('path'), http = require('http'), { chromium } = require('playwright');
const PAGE = path.resolve(process.argv[2]), WEB = path.join(__dirname, '..'), wait = (ms) => new Promise((r) => setTimeout(r, ms));
const TYPES = { html: 'text/html', js: 'text/javascript', css: 'text/css', svg: 'image/svg+xml', woff2: 'font/woff2' };
const server = http.createServer((q, a) => { const f = path.join(PAGE, q.url === '/' ? 'index.html' : q.url.split('?')[0]); if (!f.startsWith(PAGE) || !fs.existsSync(f)) { a.writeHead(404); a.end(); return; } a.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] || 'application/octet-stream' }); fs.createReadStream(f).pipe(a); });
(async () => {
  await new Promise((r) => server.listen(0, '127.0.0.1', r)); const url = `http://127.0.0.1:${server.address().port}/`;
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
  await page.goto(url); await page.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 });
  await page.evaluate(() => { Remi.app.set({ world: { mood: 'ember', time: 'evening' }, hero: { look: 'remi' } }); Remi.app.open('hero'); document.getElementById('host').style.visibility = 'hidden'; Remi.game.send({ do: 'touch', on: true }); }); await wait(900);
  await page.locator('#canvas').focus(); await page.evaluate(() => document.addEventListener('keydown', () => setTimeout(() => Remi.game.send({ do: 'touch', on: true }), 0), true)); await page.keyboard.down('ArrowRight'); await wait(420); await page.keyboard.press('KeyZ', { delay: 260 }); await wait(60);
  const game = (process.argv[3] ? fs.readFileSync(process.argv[3]) : await page.locator('#canvas').screenshot()).toString('base64'); await page.keyboard.up('ArrowRight');
  const frog = await page.evaluate(() => { const f = document.querySelector('#mascot svg.remi').cloneNode(true); f.setAttribute('data-pose', 'cheer'); f.querySelectorAll('.remi-pupil').forEach((p) => p.removeAttribute('style')); return f.outerHTML; });
  await page.setViewportSize({ width: 1200, height: 630 });
  await page.setContent(`<!doctype html><base href="${url}"><link rel="stylesheet" href="tokens.css"><style>*{margin:0;box-sizing:border-box}body{width:1200px;height:630px;overflow:hidden;background:#fff6e4;color:#17352f;font-family:var(--font-sans)}
    .game{position:absolute;right:48px;top:96px;width:780px;aspect-ratio:16/9;border-radius:26px;background:url(data:image/png;base64,${game}) center/cover;box-shadow:0 0 0 4px #3fae78,0 0 0 13px #fffdf6,0 24px 60px rgba(16,36,31,.28)}
    .frog{position:absolute;left:34px;bottom:34px;width:330px}.frog svg{width:100%;height:auto;display:block;overflow:visible}h1{position:absolute;left:52px;top:62px;width:300px;font-size:54px;line-height:1.04;letter-spacing:-.03em}</style>
    <div class="game"></div><div class="frog">${frog}</div><h1>Play it.<br>Make<br>your own.</h1>`);
  await page.evaluate(() => document.fonts.ready); await wait(300); await page.screenshot({ path: path.join(WEB, 'page/card.jpg'), type: 'jpeg', quality: 86 }); await browser.close(); server.close();
  console.log(`page/card.jpg ${Math.round(fs.statSync(path.join(WEB, 'page/card.jpg')).size / 1024)} KB`);
})();
