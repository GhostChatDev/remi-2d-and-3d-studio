#!/usr/bin/env node
/* Somebody uses Remi Studio, on a desk and on a phone; every tool has to change the running game.
     node web/remi/tests/browser.cjs <page folder> <folder for pictures> [desk|phone|odd|moves|moves-desk|moves-phone|friend|friend-desk|friend-phone|project|project-desk|project-phone|shelf|shelf-desk|shelf-phone|sound|picture|kinds|kinds-desk|kinds-phone|roofs|roofs-desk|roofs-phone|roofs-side|inside|small|small-508 (one height)|nobody|keyboard|tabs|named|thumbs|eyes|ask|ask-desk|ask-phone]
   Needs playwright with chromium; for the end of project-desk also Godot 4.7 (GODOT, or godot on the path). */
'use strict';
const fs = require('fs'), path = require('path'), http = require('http'), { spawnSync } = require('child_process'), { chromium } = require('playwright');
const [PAGE, SHOTS, ONLY] = process.argv.slice(2).map((a, i) => (i < 2 ? path.resolve(a) : a));
const TYPES = { html: 'text/html', js: 'text/javascript', css: 'text/css', svg: 'image/svg+xml', jpg: 'image/jpeg', png: 'image/png', woff2: 'font/woff2', bin: 'application/octet-stream', txt: 'text/plain' };
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
let red = 0; const check = (ok, what) => { console.log((ok ? 'PASS: ' : 'FAIL: ') + what); if (!ok) red++; };
let broken = false;
/* Stands for Ghost Chat's page /remi: the same frame and the same answers as components/remi/RemiFrame.tsx there. With ?change it offers changes too: pretend.js answers, nothing thinks
   and nothing is paid. hold: the answers wait in `held` until let() is called; pace: ms between the pieces of an answer. */
const AROUND = `<!doctype html><title>around</title><meta name="viewport" content="width=device-width, initial-scale=1"><link rel="icon" href="/icon_32.png"><style>*{margin:0}iframe{border:0;width:100vw;height:100vh;display:block}</style><iframe src="/index.html" allow="autoplay; fullscreen; clipboard-write"></iframe>
<script src="/pretend.js"></script><script>window.asks = []; window.stops = []; window.held = []; window.hold = false; window.pace = 120; const offer = /change/.test(location.search) ? { agents: ['gamer', 'slash'], price: 'about 60 credits a try', tries: 3 } : undefined;
const reply = (d) => pretend.reply(d).forEach((m, i) => setTimeout(() => frames[0].postMessage(m, location.origin), pace * (i + 1))); window.let_ = () => { hold = false; held.splice(0).forEach(reply); };
window.got = []; window.signedIn = false; addEventListener('message', (e) => { const d = e.data; if (e.source !== frames[0]) return; if (d.type === 'remi:ready') e.source.postMessage({ type: 'ghostchat:remi', agents: ['gamer', 'slash', 'architect', 'duo'], change: offer }, e.origin);
  if (d.type === 'remi:change') { asks.push(d); if (hold) held.push(d); else reply(d); } if (d.type === 'remi:stop') stops.push(d.id);
  if (d.type === 'remi:build') { got.push(d); e.source.postMessage({ type: 'ghostchat:remi-build', id: d.id, ok: signedIn, error: signedIn ? undefined : 'sign_in' }, e.origin); } });</script>`;
const server = http.createServer((q, a) => {
  const packed = q.url.startsWith('/packed/'), from = packed ? SHOTS : PAGE, f = path.join(from, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html'));      // packed: games that named() has packed
  if (q.url === '/pretend.js') { a.writeHead(200, { 'content-type': 'text/javascript' }); a.end(fs.readFileSync(path.join(__dirname, 'pretend.js'))); return; }
  if (q.url.split('?')[0] === '/ghost-chat') { a.writeHead(200, { 'content-type': 'text/html' }); a.end(AROUND); return; }
  if (!f.startsWith(from) || !fs.existsSync(f) || (broken && f.endsWith('game.bin'))) { a.writeHead(404); a.end(); return; }
  a.writeHead(200, { 'content-type': TYPES[f.split('.').pop()] || 'application/octet-stream' }); fs.createReadStream(f).pipe(a);
});

async function open(browser, how, errors, url, before) {
  const context = await browser.newContext({ acceptDownloads: true, permissions: ['clipboard-read', 'clipboard-write'], ...how }); if (before) await context.addInitScript(before);
  const page = await context.newPage();
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text() + ' ' + m.location().url); }); page.on('pageerror', (e) => errors.push(String(e)));
  await page.goto(url); return page;
}
const ready = (page) => page.waitForFunction(() => Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 });
/** The middle of the picture as numbers, small: enough to say whether it changed. */
const look = async (page) => { const png = await page.locator('#frame').screenshot(); return page.evaluate(async (b) => { const i = new Image(); i.src = 'data:image/png;base64,' + b; await i.decode(); const c = document.createElement('canvas'); c.width = 48; c.height = 27; const g = c.getContext('2d'); g.drawImage(i, 0, 0, 48, 27); return Array.from(g.getImageData(0, 0, 48, 27).data); }, png.toString('base64')); };
const apart = (a, b) => a.reduce((n, v, i) => n + Math.abs(v - b[i]), 0) / a.length;
const now = (page) => page.evaluate(() => Remi.app.now());

/** Pulls at a joint of the hero, with the mouse or with a finger. dx, dy: how far, in points of the screen. */
async function pull(page, phone, joint, dx, dy, halfway) {
  const r = await page.locator(`[data-hold=${joint}]`).boundingBox(), x = r.x + r.width / 2, y = r.y + r.height / 2;
  if (!phone) { await page.mouse.move(x, y); await page.mouse.down(); await page.mouse.move(x + dx, y + dy, { steps: 5 }); await wait(120); if (halfway) await halfway(); await page.mouse.up(); return; }
  const cdp = await page.context().newCDPSession(page), send = (type, n) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x: x + dx * n, y: y + dy * n }] });
  await send('touchStart', 0); for (const n of [0.2, 0.5, 0.8, 1]) { await send('touchMove', n); await wait(30); } await wait(120); if (halfway) await halfway(); await send('touchEnd', 1);
}

/** The tool Moves: posing with hands and with keys, a line of time, the way back, and what the running game makes of it. */
async function puppet(browser, name, how, url) {
  console.log('\n--- moves, ' + name); const errors = [], phone = name === 'phone', page = await open(browser, how, errors, url); page.setDefaultTimeout(12000); await ready(page); await wait(600);
  await page.evaluate(() => { const h = RemiPage.heard; window.heard = []; RemiPage.heard = (l) => { const w = JSON.parse(l); if (w.e !== 'cell') heard.push(w); h(l); }; });
  const says = () => page.locator('.puppetSays').textContent(), done = () => page.waitForFunction(() => document.querySelector('.puppetSays').textContent === '' && heard.some((w) => w.e === 'painted'), null, { timeout: 60000 }), moves = async () => (await now(page)).moves, shot = (what) => page.screenshot({ path: path.join(SHOTS, `moves-${name}-${what}.png`) });
  const stage = () => page.locator('.puppet canvas').evaluate((c) => { const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data, out = []; for (let i = 0; i < d.length; i += 4 * 97) out.push(d[i]); return out; });
  await page.locator((phone ? '.tabs ' : '#nav ') + '[data-tool=moves]').click(); await wait(700); await shot('run'); const wide = await page.evaluate(() => [document.documentElement.scrollWidth, innerWidth]); check(wide[0] <= wide[1], 'nothing hangs over the edge ' + wide);
  if (phone) { const p = await page.locator('.puppet').boundingBox(), c = await page.locator('.composer').boundingBox(); check(p.y + p.height < c.y, 'the whole stage is on the picture'); check(await page.locator('.tabs').evaluate((t) => t.scrollWidth > t.clientWidth), 'the tools can be moved along'); }
  await page.locator('#movePick').selectOption('sword_1'); await wait(700); let a = await stage(), scroll = await page.locator('#panel').evaluate((p) => p.scrollTop);
  await pull(page, phone, 'hand_n', -26, -48, async () => { await shot('pull'); check(apart(a, await stage()) > 1, 'while somebody pulls, he follows'); }); await wait(250);
  const own = (await moves()).sword_1, tested = await page.evaluate(() => Remi.all.moves.sword_1.keys); check(own.length === tested.length && own[3].pose.hand_n[1] < tested[3].pose.hand_n[1] - 0.5, 'the hand is where it was pulled to'); check(JSON.stringify(own.filter((k, i) => i !== 3)) === JSON.stringify(tested.filter((k, i) => i !== 3)), 'the other poses stay');
  check(await page.locator('#panel').evaluate((p) => p.scrollTop) === scroll, 'and the page did not move along'); await done(); await shot('own'); check(await page.evaluate(() => heard.filter((w) => w.e === 'painted').length) >= 1, 'the game has painted the move and wears it');
  await page.evaluate(() => { const t = RemiPage.tell; window.sent = []; RemiPage.tell = function (l) { sent.push(JSON.parse(l)); return t.apply(this, arguments); }; }); const see = page.getByRole('button', { name: 'See it in the game' });
  await page.locator('#movePick').selectOption('run'); await see.click(); await wait(300); await page.locator('#movePick').selectOption('jump'); await see.click(); await wait(200); await page.locator('#movePick').selectOption('sword_1'); await wait(900);
  check(await page.evaluate(() => { const d = {}; sent.filter((w) => w.do === 'press').forEach((w) => { d[w.act] = w.down; }); return Object.keys(d).length === 2 && !Object.values(d).some(Boolean); }), 'shown twice in a row: no key stays down');
  check(await page.evaluate(() => { const s = document.querySelector('.puppetSays'); return !s.closest('[role=status], [aria-live]'); }), 'nobody is read a number for each picture');
  a = await stage(); await page.getByRole('button', { name: 'Play the move' }).click(); await wait(500); const b = await stage(); await wait(160); const c = await stage(); check(apart(a, b) + apart(b, c) > 0.5, 'it plays'); await page.getByRole('button', { name: 'Stop the move' }).click();
  await page.locator('.time').fill('12'); await wait(200); check(/Between two poses/.test(await page.locator('.place').textContent()), 'between two poses he says so'); await page.getByRole('button', { name: 'Add a pose here' }).click(); await wait(200); check((await moves()).sword_1.length === tested.length + 1 && /^Pose 7 of 9/.test(await page.locator('.place').textContent()), 'a pose more');
  await page.getByRole('button', { name: 'Later' }).click(); await wait(150); check((await moves()).sword_1[6].at === 13, 'and one step later'); await page.locator('[data-hold=head]').focus(); for (let i = 0; i < 4; i++) await page.keyboard.press('Shift+ArrowLeft'); await wait(200); check((await moves()).sword_1[6].pose.neck < -10, 'keys move him too, without a mouse');
  await page.getByRole('button', { name: 'Copy the pose' }).click(); await page.getByRole('button', { name: 'The pose before' }).click(); await wait(150); await page.getByRole('button', { name: 'Put it here' }).click(); await wait(200); let m = (await moves()).sword_1; check(JSON.stringify(m[5].pose) === JSON.stringify({ ...m[5].pose, ...m[6].pose }), 'a pose is copied to another place');
  await page.getByRole('radio', { name: 'Too far and back' }).click(); await wait(150); check((await moves()).sword_1[5].ease === 'over', 'how he gets there'); await page.getByRole('button', { name: 'More of it' }).click(); await wait(150); check(JSON.stringify((await moves()).sword_1) !== JSON.stringify(m), 'more of the whole move');
  await page.locator('.fine summary').click(); await page.locator('#s-m-curl').fill('90'); await wait(200); check((await moves()).sword_1[5].pose.curl > 40, 'the finer sliders'); const deep = await now(page); await page.locator('#undo').click(); await wait(250); check(JSON.stringify(await moves()) !== JSON.stringify(deep.moves), 'undo takes the last thing back'); await page.locator('#redo').click(); await wait(250); check(JSON.stringify(await moves()) === JSON.stringify(deep.moves), 'and redo brings it again');
  await page.evaluate(() => { heard.length = 0; }); await page.locator('.composer input').fill('play as Tin'); await page.locator('.composer input').press('Enter'); await done(); check((await now(page)).hero.look === 'tin', 'another hero learns the move'); await page.locator('.puppet').scrollIntoViewIfNeeded(); await wait(200); await shot('tin');
  await wait(600); await page.reload(); await ready(page); check(JSON.stringify(await moves()) === JSON.stringify(deep.moves), 'after a reload the move is still there');
  await page.locator((phone ? '.tabs ' : '#nav ') + '[data-tool=moves]').click(); await wait(500); await page.locator('#movePick').selectOption('sword_1'); await page.getByRole('button', { name: 'Back to the tested move' }).click(); await wait(300); check(!Object.keys(await moves()).length && !await page.getByRole('button', { name: 'Back to the tested move' }).isVisible(), 'and the way back to the tested move');
  await page.locator('.composer input').fill('make him dance'); await page.locator('.composer input').press('Enter'); await wait(400); check(await page.locator('#movePick').inputValue() === 'cheer', 'his dance at the light is a move too'); await page.getByRole('button', { name: 'See it in the game' }).click(); await wait(400); check(await page.evaluate(() => Remi.app.game().mode) === 'play', 'and is shown in the game'); await shot('dance');
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

async function person(browser, name, how, url) {
  console.log('\n--- ' + name); const errors = [], page = await open(browser, how, errors, url), phone = name === 'phone', from = Date.now();
  const tool = async (id) => { await page.locator((phone ? '.tabs ' : '#nav ') + `[data-tool=${id}]`).click(); await wait(250); };
  const shot = (what) => page.screenshot({ path: path.join(SHOTS, `${name}-${what}.png`) });
  await wait(250); await shot('0-load'); await ready(page); check(Date.now() - from < 60000, `the game runs after ${((Date.now() - from) / 1000).toFixed(1)} s`);
  await wait(1200); await shot('1-start');
  const wide = await page.evaluate(() => [document.documentElement.scrollWidth, innerWidth, document.documentElement.scrollHeight, innerHeight]); check(wide[0] <= wide[1] && wide[2] <= wide[3], 'nothing hangs over the edge ' + wide);
  const small = await page.evaluate(() => [...document.querySelectorAll('button')].filter((b) => { const r = b.getBoundingClientRect(); return r.width && r.height && (r.width < 36 || r.height < 36); }).map((b) => b.id || b.textContent.trim())); check(!small.length, 'every button is big enough for a finger ' + small);

  await tool('name'); await page.locator('#nameField').fill('Moss Bell'); await wait(400); check((await now(page)).name === 'Moss Bell' && await page.locator('#gameName').textContent() === 'Moss Bell', 'NAME'); await wait(500); await shot('2-name');
  await tool('hero'); await wait(500); let a = await look(page); await page.getByRole('radio', { name: 'Tin' }).click(); await wait(700); let b = await look(page); check((await now(page)).hero.look === 'tin' && apart(a, b) > 0.05, 'HERO changes the running game ' + apart(a, b).toFixed(2));
  await page.locator('.swatches').first().getByRole('radio', { name: 'Rose' }).click(); await wait(300); check((await now(page)).hero.main === 'rose', 'his colour by a tap'); await shot('3-hero');
  await tool('moves'); await wait(400); await pull(page, phone, 'hand_n', -30, -45); await wait(300); check(Object.keys((await now(page)).moves).join() === 'run', 'MOVES: a hand is pulled and the move is his own'); await shot('3-moves');
  await tool('world'); a = await look(page); await page.getByRole('radio', { name: 'Night' }).click(); await wait(500); b = await look(page); check(apart(a, b) > 3, 'WORLD changes the running game ' + apart(a, b).toFixed(1)); await page.getByRole('radio', { name: /Ember/ }).click(); await wait(500); check(apart(b, await look(page)) > 1, 'its mood too'); await shot('4-world');

  await tool('room'); await wait(500); check(await page.evaluate(() => Remi.app.game().mode) === 'draw', 'ROOM: the world stands still for drawing');
  await page.locator('#grid').scrollIntoViewIfNeeded(); await wait(200); const grid = await page.locator('#grid').boundingBox(), one = grid.width / 20, before = await now(page), at = await page.evaluate(() => [Remi.app.game().cx, Remi.app.game().cy]);
  const cell = (cx, cy) => [grid.x + ((cx + 0.5) * 24 - at[0]) * grid.width / 480, grid.y + ((cy + 0.5) * 24 - at[1]) * grid.width / 480], cx = Math.ceil(at[0] / 24) + 9, cy = Math.ceil(at[1] / 24) + 2;
  a = await look(page);
  if (phone) await page.touchscreen.tap(...cell(cx, cy)); else { await page.mouse.move(...cell(cx, cy)); await page.mouse.down(); await page.mouse.move(...cell(cx + 4, cy), { steps: 2 }); await page.mouse.up(); }
  await wait(600); let r = (await now(page)).room; check(r[cy][cx] === '#' && (phone || r[cy].slice(cx, cx + 5) === '#####'), 'blocks stand where one drew, without holes'); check(apart(a, await look(page)) > 0.2, 'and stand in the running game'); await shot('5-room');
  await page.locator('#undo').click(); await wait(300); check(JSON.stringify((await now(page)).room) === JSON.stringify(before.room), 'undo takes the whole stroke back'); await page.locator('#redo').click(); await wait(200);
  await page.waitForFunction(() => Remi.app.way().done, null, { timeout: 60000 }); check(await page.evaluate(() => !!Remi.app.way().way), 'he found the way to the light');
  await page.evaluate(() => { let r = Remi.app.now().room; const g = r.map((l) => l.indexOf('G')).find((x) => x > 0), p = r.map((l) => l.indexOf('P')).find((x) => x > 0), m = Math.round((g + p) / 2); for (let y = 1; y < 23; y++) r = Remi.room.put(r, m, y, '#').room; Remi.app.set({ room: r }); });
  await page.waitForFunction(() => Remi.app.way().done, null, { timeout: 60000 }); check(/nobody can reach the light|light/.test(await page.locator('#says').textContent()) && await page.evaluate(() => !Remi.app.way().way), 'a wall in the way: Remi says so: ' + await page.locator('#says').textContent()); await wait(200); await shot('6-wall');
  check(!/Draw/.test(await page.locator('#bubbleActs').textContent()), 'who draws already is not sent to drawing');
  await page.evaluate(async () => { const r = Remi.app.now().room, m = r[5].indexOf('#', 1); let q = r; for (let y = 1; y < 22; y++) { q = Remi.room.put(q, m, y, '.').room; Remi.app.set({ room: q }); await new Promise((go) => setTimeout(go, 45)); } });
  await page.waitForFunction(() => Remi.app.way().done && Remi.app.way().way, null, { timeout: 60000 }); await wait(150); check(/^Now it works/.test(await page.locator('#says').textContent()) && /Show me/.test(await page.locator('#bubbleActs').textContent()), 'rubbed open bit by bit: he takes it back: ' + await page.locator('#says').textContent());
  check(/past 1 foe\./.test(await page.locator('.wayState').textContent()), 'and the box beside it names the foe: ' + await page.locator('.wayState').textContent());
  await page.locator('.wayState').getByRole('button', { name: 'Show me' }).click(); await wait(400); check(await page.evaluate(() => Remi.app.game().mode) === 'play' && /foe is yours/.test(await page.locator('#says').textContent()), 'Show me the way begins: ' + await page.locator('#says').textContent());
  await page.waitForFunction(() => Remi.app.game().mode === 'won', null, { timeout: 90000 }).then(() => check(true, 'and reaches the light in the real game'), () => check(false, 'and reaches the light')); await wait(400); await shot('7-won');

  await tool('feel'); await page.locator('#s-jump').fill('90'); await page.locator('#s-air').fill('10'); await wait(300); check((await now(page)).feel.jump === 90, 'FEEL'); await shot('8-feel'); await page.getByRole('button', { name: 'The feel of the great ones' }).click(); await wait(200); check(Object.values((await now(page)).feel).every((v) => v === 50), 'the feel of the great ones');
  await tool('sound'); await page.getByRole('radio', { name: /pond/i }).click(); await page.locator('#s-music').fill('3'); await wait(200); const s = (await now(page)).sound; check(s.tune === 'pond' && s.music === 3, 'SOUND'); await shot('9-sound');
  await page.getByRole('radio', { name: 'Every sound' }).click(); await page.getByRole('radio', { name: 'A hit' }).click(); await page.getByRole('radio', { name: 'Bell' }).click(); await page.locator('#s-n-high').fill('90'); await wait(700); const line = () => page.locator('.noise').evaluate((c) => { const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; let n = 0; for (let i = 3; i < d.length; i += 4) n += d[i] > 0; return n; });
  const drawn = await line(); check(JSON.stringify((await now(page)).noises) === '{"hit":{"kind":"bell","high":90,"long":50,"slide":50,"rough":50}}' && drawn > 400, 'EVERY SOUND: a blow rings like a bell, and its line is drawn');
  await page.locator('#panel').getByRole('button', { name: 'Surprise me' }).click(); await wait(400); const dice = await line(); check((await now(page)).noises.hit && dice !== drawn, 'dice make another one'); await shot('9-noises'); await page.getByRole('radio', { name: 'As tested' }).click(); await wait(300); check(!Object.keys((await now(page)).noises).length, 'and the tested one comes back'); await page.locator('#undo').click(); await wait(500); check((await now(page)).noises.hit && await line() === dice, 'Undo brings back his own, and its line');
  const say = async (t) => { await page.locator('#wish').fill(t); await page.locator('#wish').press('Enter'); await wait(350); return page.locator('#says').textContent(); };
  await say('make it evening and jump higher'); let n = await now(page); check(n.world.time === 'evening' && n.feel.jump > 50, 'words change the game'); await say('play as Remi'); check((await now(page)).hero.look === 'remi', 'play as Remi');
  const under = page.locator('#bubbleActs'); check(/Get to the light/.test(await say('how do i win')) && /^Show me/.test(await under.textContent()), 'QUESTIONS get an answer, with a button'); await shot('a-answer');
  check(new RegExp(phone ? '^Tap Jump' : 'space bar').test(await say('how do i jump')), 'and it speaks of ' + (phone ? 'thumbs' : 'keys')); check(/make it night/.test(await say('maak het nacht')) && (await now(page)).world.time === 'night', 'he hears Dutch, and says what he heard');
  n = await now(page); check(/^20 now, 4\.4 blocks high/.test(await say('jump 20')) && (await now(page)).feel.jump === 20 && /^Jump \d+ to 20Undo$/.test(await under.textContent()), 'EXACT numbers: "jump 20" is 20, and what changed stands below with Undo'); await shot('a-receipt');
  await under.getByRole('button', { name: 'Undo' }).click(); await wait(200); check((await now(page)).feel.jump === n.feel.jump && /^Jump 20 to \d+$/.test(await under.textContent()), 'that Undo takes it back');
  await say('jump 30'); await page.evaluate(() => Remi.app.set({ feel: { speed: 41 } })); await wait(150); check(await under.textContent() === '', 'an Undo that would take back something else is gone'); await page.locator('#undo').click(); await page.locator('#undo').click(); await wait(150);
  check(/foes are I can't change/.test(await say('make the foes slower')) && (await now(page)).feel.speed === n.feel.speed && /faster hero/.test(await under.textContent()), 'slower FOES do not make the hero slow'); check(/^A link holds/.test(await say('share my game')) && await page.locator('[data-tool=keep][aria-selected=true]:visible').count() > 0, '"share" opens Keep and shakes nothing');
  n = await now(page); await page.locator('#dice').click(); await wait(400); const rolled = await now(page); check(rolled.hero.look !== n.hero.look && rolled.world.time !== n.world.time && /Ta-da/.test(await page.locator('#says').textContent()), 'DICE: one tap, a whole new look'); await shot('a-dice');
  await under.getByRole('button', { name: 'Undo' }).click(); await wait(300); check(JSON.stringify(await now(page)) === JSON.stringify(n), 'and one tap takes it back');
  check(/one kind of foe/.test(await say('give him a dragon to ride')) && /^Two more foes/.test(await under.textContent()), 'what he cannot do he says, with the nearest thing first'); await shot('a-words');
  check(await page.evaluate(() => { const b = document.getElementById('bubble').getBoundingClientRect(), p = document.getElementById('play').getBoundingClientRect(); return b.bottom <= p.top || b.top >= p.bottom - 1 || b.right <= p.left; }), 'and his words cover no button');
  await tool('build'); check(await page.locator('#asks').inputValue() === '', 'and nothing is written down for a builder unasked'); await say('give him a dragon to ride');
  await under.getByRole('button', { name: 'Let Ghost Gamer build it' }).click(); await wait(300);
  check(await page.locator('#asks').inputValue() === 'give him a dragon to ride', 'BUILD: the wish stands there'); await page.locator('#asks').fill('give him a dragon to ride\nmake it 3D'); await wait(200);
  check(/Ghost Slash/.test(await page.locator('.builders [aria-checked=true]').textContent()), 'who fits is chosen by itself'); await page.getByRole('radio', { name: /Ghost Duo/ }).click();
  await page.locator('.builders').scrollIntoViewIfNeeded(); await wait(250); await shot('a-build'); await page.getByRole('button', { name: 'Copy the order for Ghost Duo' }).click(); await wait(500);
  const order = await page.evaluate(() => navigator.clipboard.readText()); check(/make it 3D/.test(order) && /For Ghost Duo:/.test(order) && order.includes('remi.json:') && /Ghost Duo/.test(await page.locator('#says').textContent()), 'the order for the one who was tapped is copied');

  await tool('keep'); await shot('b-keep');
  const take = page.getByRole('button', { name: 'Take a picture', exact: true });
  const [picture] = await Promise.all([page.waitForEvent('download', { timeout: 10000 }), phone ? take.tap() : take.click()]);
  check(picture.suggestedFilename() === 'moss-bell.png', 'PICTURE: the file is named after Moss Bell');
  const picturePath = path.join(SHOTS, `${name}-moss-bell.png`);
  await picture.saveAs(picturePath);
  const png = fs.readFileSync(picturePath);
  check(png.subarray(0, 8).equals(Buffer.from('89504e470d0a1a0a', 'hex')), 'PICTURE: the download has a PNG header');
  const visible = await page.evaluate(async (data) => {
    const bitmap = await createImageBitmap(new Blob([Uint8Array.from(atob(data), (c) => c.charCodeAt(0))], { type: 'image/png' }));
    const canvas = document.createElement('canvas'); canvas.width = bitmap.width; canvas.height = bitmap.height;
    const g = canvas.getContext('2d'); g.drawImage(bitmap, 0, 0); bitmap.close();
    const pixels = g.getImageData(0, 0, canvas.width, canvas.height).data;
    let light = 0; for (let i = 0; i < pixels.length; i += 4) if (pixels[i + 3] > 0 && Math.max(pixels[i], pixels[i + 1], pixels[i + 2]) > 24) light++;
    return canvas.width > 0 && canvas.width <= 1280 && canvas.height > 0 && light > canvas.width * canvas.height / 100;
  }, png.toString('base64'));
  check(visible, 'PICTURE: the PNG decodes as a nonblank game image');
  await page.getByText('Picture saved.', { exact: true }).waitFor();
  const [file] = await Promise.all([page.waitForEvent('download'), page.getByRole('button', { name: 'Save the file' }).click()]), saved = path.join(SHOTS, name + '.remi.json'); await file.saveAs(saved);
  n = await now(page); check(JSON.stringify(JSON.parse(fs.readFileSync(saved))) === JSON.stringify(n) && n.way.length > 0, 'KEEP: the file holds everything, with the way');
  await page.locator('.box').fill('{"hello": 1}'); await page.getByRole('button', { name: 'Open the text' }).click(); check(/none of my games/.test(await page.locator('#says').textContent()), 'a wrong text is refused in plain words');
  await page.evaluate(() => Remi.app.wish('new game')); await wait(500); check((await now(page)).name !== n.name || (await now(page)).hero.look === 'remi', 'a new game'); await tool('keep');
  await page.locator('input[type=file]').setInputFiles(saved); await wait(600); check(JSON.stringify(await now(page)) === JSON.stringify(n), 'the file opened again is the same game');
  const [zip] = await Promise.all([page.waitForEvent('download', { timeout: 120000 }), page.getByRole('button', { name: 'My game as a page' }).click()]); const zipFile = path.join(SHOTS, name + '.zip'); await zip.saveAs(zipFile);
  await wait(800); await page.reload(); await ready(page); check((await now(page)).name === n.name, 'after a reload the game is still there'); await wait(600);

  if (phone) await page.touchscreen.tap(...Object.values(await page.locator('#play').boundingBox().then((q) => ({ x: q.x + q.width / 2, y: q.y + q.height / 2 })))); else await page.locator('#play').click();
  await wait(900); await shot('c-play'); const x = await page.evaluate(() => Remi.app.game().x);
  if (phone) {
    await page.locator('#anew').tap(); await page.waitForFunction(() => document.querySelector('.thumb.want'), null, { timeout: 8000 }).catch(() => {}); check(await page.locator('.thumb.want').count() > 0, 'THUMBS: the button that is wanted glows: ' + await page.locator('.thumb.want').evaluateAll((e) => e.map((b) => b.dataset.act))); await shot('c-glow');
    const apart = await page.evaluate(() => { const r = (e) => e.getBoundingClientRect(), b = r(document.getElementById('bubble')), f = r(document.getElementById('frame')), m = r(document.getElementById('mascot')); const hits = (q) => !(b.right <= q.left || b.left >= q.right || b.bottom <= q.top || b.top >= q.bottom); return { below: m.top >= f.bottom - 14 && getComputedStyle(document.getElementById('host')).visibility === 'visible', free: ![...document.querySelectorAll('.thumb')].some((t) => hits(r(t))) }; }); check(apart.below && apart.free, 'held upright he stands below the picture and covers no button ' + JSON.stringify(apart));
  }
  if (phone) { const t = await page.locator('.thumb[aria-label=Right]').boundingBox(), cdp = await page.context().newCDPSession(page), p = [{ x: t.x + 20, y: t.y + 20 }]; await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: p }); await wait(700); await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); }
  else { await page.keyboard.down('ArrowRight'); await wait(700); await page.keyboard.up('ArrowRight'); }
  await wait(200); check(await page.evaluate(() => Remi.app.game().x) > x + 20, 'PLAY: he walks'); { const far = await page.evaluate(() => Remi.app.game().x); await page.locator('#anew').click(); await wait(300); check(await page.evaluate(() => Remi.app.game().x) < far - 20, 'AGAIN: from the start'); } await page.locator('#leave').click(); await wait(500); check(!await page.evaluate(() => document.body.classList.contains('playing')), 'and back to the studio');
  if (!phone) { await page.locator('#theme').click(); await wait(500); await shot('d-dark'); await page.locator('#theme').click(); }
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
  return { zipFile, n };
}

async function outOfTheZip(browser, zipFile, n) {
  console.log('\n--- the zip'); const dir = path.join(SHOTS, 'zip'); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir);
  check(spawnSync('python3', ['-I', '-m', 'zipfile', '-e', zipFile, dir]).status === 0, `another program opens it, ${(fs.statSync(zipFile).size / 1e6).toFixed(1)} MB`);
  check(fs.readdirSync(dir).includes('index.html') && fs.readdirSync(dir).filter((f) => /html$/.test(f)).length === 1, 'index.html lies on top, where game sites look for it'); const top = dir, errors = [], page = await open(browser, { viewport: { width: 1280, height: 720 } }, errors, 'file://' + encodeURI(path.join(top, 'index.html')));
  await page.evaluate(() => { const t = setInterval(() => { if (window.RemiPage) { clearInterval(t); const h = RemiPage.heard; window.said = []; RemiPage.heard = (l) => { said.push(JSON.parse(l)); h(l); }; } }, 5); });
  await page.waitForFunction(() => document.getElementById('wait').hidden, null, { timeout: 120000 }); await wait(1500); await page.screenshot({ path: path.join(SHOTS, 'zip-title.png') });
  await page.keyboard.press('KeyZ', { delay: 90 }); await wait(900); await page.keyboard.down('ArrowRight'); await wait(800); await page.keyboard.up('ArrowRight'); await page.keyboard.press('KeyX'); await wait(150); await page.screenshot({ path: path.join(SHOTS, 'zip-play.png') });
  const said = await page.evaluate(() => window.said), mine = JSON.parse(fs.readFileSync(path.join(top, 'remi.json')));
  check(said.some((w) => w.mode === 'play') && said.filter((w) => w.x).length > 3, 'the game out of the zip is played, straight from the disk'); check(mine.name === n.name && await page.title() === n.name, 'with the name it was given');
  await page.waitForFunction(() => said.some((w) => w.e === 'painted'), null, { timeout: 60000 }).then(() => check(!!mine.moves.run, 'and with his own way to run'), () => check(false, 'and with his own way to run'));
  await page.context().close();
  const hand = await open(browser, { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true }, errors, 'file://' + encodeURI(path.join(top, 'index.html')));
  await hand.waitForFunction(() => document.getElementById('wait').hidden, null, { timeout: 120000 }); await hand.evaluate(() => { const h = RemiPage.heard; window.mode = 'title'; RemiPage.heard = (l) => { const w = JSON.parse(l); if (w.mode) window.mode = w.mode; h(l); }; }); await wait(1200); await hand.screenshot({ path: path.join(SHOTS, 'zip-phone.png') });
  const c = await hand.locator('#canvas').boundingBox(); await hand.touchscreen.tap(c.x + c.width / 2, c.y + c.height / 2); await wait(500); check(await hand.evaluate(() => window.mode) === 'play', 'on a phone a tap in the middle begins'); await hand.locator('#anew').tap(); await wait(300); check(await hand.evaluate(() => window.mode) === 'play', 'and there is a button for the start'); await hand.context().close();
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | '));
}

/** The whole Godot project, made in the browser out of a game with something of everything. On the desk Godot itself then opens it and runs all its tests. */
async function godotProject(browser, name, how, url) {
  console.log('\n--- as a Godot project, ' + name); const errors = [], page = await open(browser, how, errors, url), dir = path.join(SHOTS, 'project-' + name); await ready(page); await wait(600);
  await page.evaluate(() => { const run = JSON.parse(JSON.stringify(Remi.all.moves.run.keys)); run[0].pose.lean += 14; Remi.app.set({ name: "Zoe's Harbour", hero: { look: 'nettle', main: 'sky' }, world: { mood: 'ember', time: 'night' }, moves: { run }, noises: { hit: { kind: 'bell', high: 70, long: 40, slide: 50, rough: 10 } }, sound: { tune: 'clock' } }); });
  await page.evaluate(() => Remi.app.wish('can I open it in Godot?')); await wait(500); check(await page.evaluate(() => Remi.tools.which()) === 'keep' && await page.locator('#projectIt').isVisible(), 'asked about Godot he opens Keep'); await page.screenshot({ path: path.join(SHOTS, `project-${name}.png`) });
  const from = Date.now(), [got] = await Promise.all([page.waitForEvent('download', { timeout: 240000 }), page.locator('#bubbleActs').getByRole('button', { name: 'As a Godot project' }).click()]), file = path.join(SHOTS, `project-${name}.zip`); await got.saveAs(file); const took = (Date.now() - from) / 1000;
  await wait(300); await page.screenshot({ path: path.join(SHOTS, `project-${name}-done.png`) }); check(got.suggestedFilename() === 'zoe-s-harbour-godot.zip' && took < 60, `one tap, and it comes down: ${(fs.statSync(file).size / 1e6).toFixed(1)} MB in ${took.toFixed(1)} s`);
  const before = await page.evaluate(() => Remi.app.game().x); await page.locator('#canvas').focus(); await page.keyboard.down('ArrowRight'); await wait(700); await page.keyboard.up('ArrowRight'); check(await page.evaluate(() => Remi.app.game().x) > before + 20 && await page.locator('#projectIt').isEnabled(), 'the game goes on, and it can be made again');
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); const mine = await now(page); await page.context().close();
  fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir); check(spawnSync('python3', ['-I', '-m', 'zipfile', '-e', file, dir]).status === 0, 'another program opens it'); const top = path.join(dir, 'zoe-s-harbour'), has = (f) => fs.existsSync(path.join(top, f));
  check(fs.readdirSync(dir).length === 1 && ['project.godot', 'README.md', 'AGENTS.md', 'game/hero.gd', 'art/hero.png', 'kit/action/act_hero.gd', 'tools/studio.gd', 'tests/way.json'].every(has) && !has('studio'), 'one folder with all of it, and nothing that was only lent'); const inside = JSON.parse(fs.readFileSync(path.join(top, 'remi.json'))), sorted = (v) => JSON.stringify(v, (_, x) => (x && typeof x === 'object' && !Array.isArray(x) ? Object.fromEntries(Object.entries(x).sort()) : x)); check(sorted(inside) === sorted(mine) && Object.keys(inside)[1] === 'name', 'with the very game in it');
  if (name !== 'desk') return;
  const godot = process.env.GODOT || 'godot', run = spawnSync(godot, ['--headless', '-s', 'tools/studio.gd', '--', 'check'], { cwd: top, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 });
  if (run.error) { console.log('NOT CHECKED: Godot is not here, so nobody opened the project'); return; }
  fs.writeFileSync(path.join(SHOTS, 'project-check.txt'), (run.stdout || '') + (run.stderr || '')); check(run.status === 0 && /^CHECK: PASS/m.test(run.stdout), 'Godot opens it, and all its tests are green: ' + (run.stdout.match(/^CHECK.*$/m) || ['no CHECK line'])[0].slice(0, 160));
}

async function inGhostChat(browser, url) {
  console.log('\n--- inside Ghost Chat'); const errors = [], page = await open(browser, { viewport: { width: 1280, height: 860 } }, errors, url + 'ghost-chat'), remi = page.frames()[1];
  await remi.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 });
  await remi.locator('#nav [data-tool=build]').click(); await remi.locator('#asks').fill('ten levels and saving'); const go = remi.getByRole('button', { name: 'Build with Ghost Architect' }); check(await go.count() === 1, 'the button hands it over instead of copying');
  await go.click(); await wait(400); check(/Sign in/.test(await remi.locator('#says').textContent()), 'signed out: he says so'); await wait(500); await page.reload(); const again = page.frames()[1];
  await again.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 }); await again.locator('#nav [data-tool=build]').click();
  check(await again.locator('#asks').inputValue() === 'ten levels and saving', 'after the sign-in the wishes are still there'); await page.evaluate(() => { signedIn = true; });
  await again.getByRole('button', { name: 'Build with Ghost Architect' }).click(); await wait(400); const got = await page.evaluate(() => window.got);
  await again.locator('#asks').fill('one\ntwo'); await again.locator('#asks').press('End'); await again.evaluate(() => { const a = document.getElementById('asks'); a.setSelectionRange(3, 3); }); await page.evaluate(() => frames[0].postMessage({ type: 'ghostchat:remi', agents: ['gamer', 'duo'] }, '*')); await wait(300);
  check(await again.evaluate(() => { const a = document.activeElement; return a.id === 'asks' && a.selectionStart === 3 && a.value === 'one\ntwo'; }) && await again.locator('.builders [role=radio]').count() === 2, 'Ghost Chat says who is there while one writes: the pen stays where it was');
  check(got.length === 1 && got[0].agent === 'architect' && /ten levels and saving/.test(got[0].order) && got[0].order.length < 20000, 'Ghost Chat gets the order, once, for the right one'); check(/in the box/.test(await again.locator('#says').textContent()), 'and he says what comes next');
  await page.screenshot({ path: path.join(SHOTS, 'inside.png') }); check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Two people: one makes a link of a game, the other one opens it, wins, and makes it their own. No game of theirs is touched by it. */
async function friend(browser, name, how, url) {
  console.log('\n--- a friend, ' + name); const phone = name === 'phone', errors = [], shot = (page, what) => page.screenshot({ path: path.join(SHOTS, `friend-${name}-${what}.png`) }), said = (page) => page.locator('#says').textContent();
  const maker = await open(browser, how, errors, url, phone ? () => { navigator.share = (d) => { window.shared = d; return Promise.resolve(); }; } : undefined); await ready(maker);
  await maker.evaluate(() => { Remi.app.wish('first steps'); Remi.app.wish('call it Moss & Bell'); Remi.app.wish('play as Tin'); Remi.app.set({ moves: { run: Remi.all.moves.run.keys } }); }); await wait(300);
  await maker.locator((phone ? '.tabs ' : '#nav ') + '[data-tool=keep]').click(); await wait(400); await shot(maker, '0-keep'); await maker.getByRole('button', { name: 'Send to a friend' }).click(); await wait(400);
  const link = phone ? await maker.evaluate(() => window.shared && window.shared.url) : await maker.evaluate(() => navigator.clipboard.readText()), game = await now(maker);
  check(link && link.startsWith(url + '#game=1') && !/\s/.test(link), 'one tap makes the link: ' + String(link).slice(0, 60) + ' ... ' + String(link).length + ' letters'); if (phone) check(/Moss and Bell/.test(await maker.evaluate(() => window.shared.text)), 'the phone\'s own way to share gets it, with a line of words'); else check(/^Copied/.test(await said(maker)), 'and he says so: ' + await said(maker));
  await maker.context().close();

  const mine = () => { if (!localStorage.getItem('remi.games')) { localStorage.setItem('remi.games', JSON.stringify({ g1: { at: 5, game: { remi: 1, name: 'Mine' }, wishes: ['a boat'] } })); localStorage.setItem('remi.now', '"g1"'); } };
  const page = await open(browser, how, errors, link, mine), kept = () => page.evaluate(() => JSON.parse(localStorage.getItem('remi.games'))); const first = await said(page); check(/^Somebody made/.test(first), 'he knows at once that it is a present: ' + first); await shot(page, '1-load');
  await ready(page); await wait(1500); await shot(page, '2-there'); const got = await now(page); check(JSON.stringify({ ...got, way: 0 }) === JSON.stringify({ ...game, way: 0 }) && await page.locator('#gameName').textContent() === game.name && await page.evaluate(() => Remi.app.game().mode) === 'title', 'the same game, on its title');
  check(!await page.locator('#panel').isVisible() && !await page.locator('#composer').isVisible() && !await page.locator('#nav').isVisible() && await page.locator('#tap').isVisible() && await page.locator('#own').isVisible(), 'only the game, Remi and one way on');
  const over = await page.evaluate(() => { const r = (id) => document.getElementById(id).getBoundingClientRect(), t = r('tap'), f = r('frame'), o = r('own'); return t.left >= f.left && t.right <= f.right && t.top >= f.top && t.bottom <= f.bottom && o.top >= f.bottom && o.bottom <= innerHeight && document.documentElement.scrollHeight <= innerHeight; }); check(over, 'Play lies in the picture, the rest below, nothing over the edge');
  if (phone) { await page.setViewportSize({ width: 844, height: 390 }); await wait(500); await shot(page, '2-across'); await page.setViewportSize({ width: 390, height: 844 }); await wait(400); }
  await page.waitForFunction(() => Remi.app.way().done, null, { timeout: 60000 }); check(Object.keys(await kept()).join() === 'g1' && (await kept()).g1.game.name === 'Mine', 'nothing of it is kept in the friend\'s browser');
  if (phone) await page.locator('#tap').tap(); else await page.locator('#tap').click(); await wait(900); check(await page.evaluate(() => Remi.app.game().mode === 'play' && document.body.classList.contains('playing')) && !await page.locator('#tap').isVisible(), 'Play plays');
  await page.evaluate(() => Remi.game.send({ do: 'way', way: Remi.app.way().way })); await page.waitForFunction(() => Remi.app.game().mode === 'won', null, { timeout: 90000 }).catch(() => {}); await wait(700); await shot(page, '3-won'); check(await page.locator('#endAgain').isVisible() && await page.locator('#endOwn').isVisible(), 'at the light: Again, or make your own');
  await page.locator('#endAgain').click(); await wait(500); check(await page.evaluate(() => Remi.app.game().mode) === 'play' && !await page.locator('#endOwn').isVisible(), 'Again plays again'); await page.locator('#leave').click(); await wait(500);
  await page.locator('#own').click(); await wait(900); await shot(page, '4-own'); const all = await kept(), ids = Object.keys(all);
  check(ids.length === 2 && all.g1.game.name === 'Mine' && all.g1.wishes[0] === 'a boat' && ids.some((k) => all[k].game.name === game.name) && !/#/.test(page.url()), 'their own copy beside their own game: ' + ids.map((k) => all[k].game.name)); check(await page.locator('#composer').isVisible() && /yours too/.test(await said(page)), 'and the whole workshop is open: ' + await said(page));
  await page.evaluate(() => Remi.app.wish('make it night')); await wait(700); check(Object.values(await kept()).filter((g) => g.game.world.time === 'night').length === 1, 'what they change is kept from now on');
  if (!phone) {      // two links, one after the other in the same tab, and Back
    await page.goto(url + '#game=' + link.split('#game=')[1]); await wait(300); await ready(page); check(!await page.locator('.skip').isVisible() && await page.evaluate(() => { document.activeElement.blur(); return getComputedStyle(document.querySelector('.skip')).display; }) === 'none', 'no way to skip to a box that is not there');
    await page.goBack(); await wait(500); await ready(page); await wait(300); check(!/#/.test(page.url()) && await page.locator('#composer').isVisible() && !await page.evaluate(() => document.body.classList.contains('guest')), 'Back from a link: his own workshop again');
  }
  await page.goto(url + '#game=1abc'); await wait(300); await ready(page); check(/torn/.test(await said(page)) && !/#/.test(page.url()) && (await now(page)).name === game.name && await page.locator('#composer').isVisible(), 'a torn link: ' + await said(page)); await shot(page, '5-torn');
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

async function badDay(browser, url) {
  console.log('\n--- a bad day'); let errors = [], page; broken = true;
  page = await open(browser, { viewport: { width: 1280, height: 800 } }, errors, url); await page.locator('#again').waitFor({ timeout: 60000 }); await wait(400); await page.screenshot({ path: path.join(SHOTS, 'bad.png') }); check(/Oops/.test(await page.locator('#says').textContent()), 'a part is missing: ' + await page.locator('#says').textContent());
  broken = false; await page.locator('#again').click(); await ready(page); check(true, 'Try again brings it to life'); await page.context().close();
  errors = []; page = await open(browser, { viewport: { width: 1280, height: 800 }, reducedMotion: 'reduce' }, errors, url, () => { Object.defineProperty(window, 'localStorage', { get() { throw new Error('forbidden'); } }); });
  await ready(page); await page.evaluate(() => Remi.app.wish('make it night')); await wait(600); check((await now(page)).world.time === 'night' && /may not keep/.test(await page.locator('#games').textContent()) && !errors.length, 'a host that forbids storage: it works, and says so ' + errors); await page.context().close();
}

/** Hands that do what one does not expect: keys while playing in a window of another shape, leaving at once, two tabs, a held key, words while foes come. */
async function oddDesk(browser, url) {
  console.log('\n--- odd hands on a desk'); const errors = [], size = { width: 1100, height: 900 };
  let page = await open(browser, { viewport: size }, errors, url, () => { delete Element.prototype.requestFullscreen; delete Element.prototype.webkitRequestFullscreen; });      // as in a frame of another page
  check(await page.locator('#play').isDisabled(), 'Play waits until there is a game'); await ready(page); await wait(400); check(await page.locator('#play').isEnabled(), 'then it can be pressed');
  const mode = () => page.evaluate(() => Remi.app.game().mode), says = () => page.locator('#says').textContent(), names = () => page.evaluate(() => Object.values(JSON.parse(localStorage.getItem('remi.games'))).map((g) => g.game.name));
  const active = () => page.evaluate(() => { const a = document.activeElement; return a === document.body ? 'canvas' : a.id || a.textContent.trim(); });

  await page.locator('#play').click(); await wait(300); await page.keyboard.press('ArrowRight'); await wait(300); const png = await page.screenshot({ path: path.join(SHOTS, 'odd-play.png') });
  const edge = await page.evaluate(async (b) => { const i = new Image(); i.src = 'data:image/png;base64,' + b; await i.decode(); const c = document.createElement('canvas'); c.width = i.width; c.height = i.height; const g = c.getContext('2d'); g.drawImage(i, 0, 0); let most = 0; for (const y of [4, 60, 120, 780, 840, 895]) for (let x = 0; x < 1000; x += 5) most = Math.max(most, ...g.getImageData(x, y, 1, 1).data.slice(0, 3)); return most; }, png.toString('base64'));
  check(edge < 40, 'playing: nothing of the studio beside the game, also after a key ' + edge);
  await page.keyboard.press('Escape'); await wait(500); check(!await page.evaluate(() => document.body.classList.contains('playing')) && await mode() === 'play', 'Esc brings back the studio, and the game does not stay in its pause menu: ' + await mode());

  await page.locator('#canvas').focus(); await page.keyboard.press('Tab'); await wait(100); check(await active() !== 'canvas', 'Tab leads out of the game: ' + await active());
  await page.locator('#canvas').focus(); await page.keyboard.press('Shift+Tab'); await wait(100); check(await active() !== 'canvas', 'and Shift Tab too: ' + await active());
  await page.locator('#canvas').focus(); await page.keyboard.down('ArrowRight'); await wait(150); await page.locator('#wish').focus(); await wait(250); const x = await page.evaluate(() => Remi.app.game().x); await wait(500); check(Math.abs(await page.evaluate(() => Remi.app.game().x) - x) < 3, 'a key that is held while one goes elsewhere does not keep him running'); await page.keyboard.up('ArrowRight');

  await page.evaluate(() => { Remi.app.wish('make it evening'); RemiPage.heard(JSON.stringify({ e: 'now', mode: 'lost' })); }); check(/sun goes down/.test(await says()), 'the answer to a wish is not talked over by the game: ' + await says()); await page.evaluate(() => Remi.game.send({ do: 'play' }));
  await page.evaluate(() => { let r = Remi.app.now().room; const y = r.findIndex((l) => l.includes('P')), at = r[y].indexOf('P'); Remi.app.set({ room: Remi.room.put(r, at, y - 1, '#').room }); });
  await page.waitForFunction(() => Remi.app.way().done, null, { timeout: 60000 }); check(!/no ground/.test(await says()) && /block is too close above his head/.test(await says()), 'a block on the hero: he names the cause: ' + await says()); await page.locator('#undo').click();

  await page.evaluate(() => { Remi.app.set({ name: 'Keep Me Please' }); Remi.app.wish('give him a dragon'); Array.from(document.querySelectorAll('#bubbleActs button')).pop().click(); document.getElementById('new').click(); }); await wait(700); check((await names()).includes('Keep Me Please'), 'a change right before New game is kept');
  const asked = async () => { await page.locator('#nav [data-tool=build]').click(); return page.locator('#asks').inputValue(); }; check(await asked() === '', 'a new game begins without wishes'); await page.locator('#games button', { hasText: 'Keep Me Please' }).click(); await wait(200); check(await asked() === 'give him a dragon', 'and the old one still has its own: ' + await asked()); await page.locator('#new').click();
  await page.evaluate(() => { Remi.app.set({ name: 'Just Before' }); location.reload(); }); await wait(300); await ready(page); check((await now(page)).name === 'Just Before', 'and right before the page is closed: ' + (await now(page)).name);
  for (let i = 0; i < 15; i++) await page.evaluate((n) => { document.getElementById('new').click(); Remi.app.set({ name: 'Many ' + n }); }, i); await wait(700); const all = await names(); check(all.includes('Keep Me Please') && Array.from({ length: 15 }, (_, i) => 'Many ' + i).every((n) => all.includes(n)), 'fifteen more games push none out: ' + all.length);
  await page.evaluate(() => { const g = JSON.parse(localStorage.getItem('remi.games')); g.old = { at: 1, game: { remi: 1, name: 'From Before' } }; g.odd = { at: 2, game: { remi: 1, name: 'Odd Wishes' }, wishes: [5, null, 'a boss'] }; localStorage.setItem('remi.games', JSON.stringify(g)); location.reload(); }); await wait(300); await ready(page);
  await page.locator('#games button', { hasText: 'From Before' }).click(); await wait(200); const before = await asked(); await page.locator('#games button', { hasText: 'Odd Wishes' }).click(); await wait(200); check(before === '' && await asked() === 'a boss', 'games from before there were wishes open as they did');
  const other = await page.context().newPage(); await other.goto(url); await ready(other); await other.evaluate(() => { document.getElementById('new').click(); Remi.app.set({ name: 'Second Tab' }); }); await wait(700);
  await page.bringToFront(); await page.evaluate(() => Remi.app.set({ name: 'First Tab' })); await page.waitForFunction(() => /First Tab/.test(localStorage.getItem('remi.games')), null, { timeout: 15000 }).catch(() => {}); await wait(1500); const both = await names(); check(both.includes('Second Tab') && both.includes('First Tab'), 'two tabs do not wipe out each other: ' + both.slice(-3)); await other.close();

  await page.evaluate(() => Remi.tools.open('keep')); await page.locator('.box').fill(JSON.stringify({ remi: 1, name: 'Torn Room', room: ['###'], world: { mood: 'ember', time: 'never' } })); await page.getByRole('button', { name: 'Open the text' }).click(); await wait(200); check(/Torn Room/.test(await says()) && /room/.test(await says()) && /world/.test(await says()), 'a torn game opens, and he says what he had to mend: ' + await says());
  await page.locator('.box').fill(JSON.stringify({ remi: 1, name: 'Whole', hero: { look: 'tin' } })); await page.getByRole('button', { name: 'Open the text' }).click(); await wait(200); check(await says() === '"Whole" is open.', 'one that only leaves things out needs no mending: ' + await says());

  await page.evaluate(() => { Remi.app.set({ name: 'My Own', noises: { jump: { kind: 'zap' } }, sound: { loud: 2, music: 1 } }); Remi.tools.open('name'); }); await wait(300); const mine = await now(page), card = (n) => page.getByRole('radio', { name: new RegExp('^' + n) });
  for (const n of ['The climb', 'Coin run', 'Hall of hammers', 'The long way', 'First steps']) {
    await card(n).click(); await wait(250); const g = await now(page), of = await page.evaluate((x) => Object.values(Remi.choices.all.starts).find((s) => s.name === x).game, n);
    check(await card(n).getAttribute('aria-checked') === 'true' && g.room.join() === of.room.join() && g.hero.look === of.hero.look && g.sound.tune === of.sound.tune && JSON.stringify([g.world, g.feel]) === JSON.stringify([of.world, of.feel]), n + ' begins: ' + await says());
    check(g.name === mine.name && JSON.stringify(g.noises) === JSON.stringify(mine.noises) && g.sound.loud === 2 && g.sound.music === 1, 'its name, his own sounds and how loud it is stay: ' + JSON.stringify(g.sound));
    await page.locator('#undo').click(); await wait(200); check(JSON.stringify({ ...await now(page), way: 0 }) === JSON.stringify({ ...mine, way: 0 }), 'and one Undo brings all of it back');      // the way is looked for by itself
  }
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Nothing is lost: Undo after the page was loaded again, a copy to try something wild in, a deleted game that comes back. */
async function shelf(browser, who, how, url) {
  console.log(`\n--- the shelf, ${who}`); const phone = who === 'phone', errors = [], page = await open(browser, how, errors, url); await ready(page);
  const says = () => page.locator('#says').textContent(), kept = () => page.waitForFunction(() => Remi.app.way().done, null, { timeout: 60000 }).then(() => wait(600)), menu = async () => { if (phone) { await page.locator('#menu').click(); await wait(350); } };
  const names = async () => { await menu(); const n = await page.locator('#games .navItem:not(.lost) span').allTextContents(); if (phone) { await page.keyboard.press('Escape'); await wait(350); } return n; }, again = async () => { await page.reload(); await ready(page); await wait(300); };
  const act = async (name, label, shot) => { await menu(); await page.getByRole('button', { name: 'Copy or delete ' + name, exact: true }).click(); await wait(200); if (shot) await page.screenshot({ path: path.join(SHOTS, `shelf-${who}-${shot}.png`) }); await page.locator('.gameActs button', { hasText: label }).click(); await wait(400); };
  const pick = async (name) => { await menu(); await page.locator('#games .navItem', { has: page.getByText(name, { exact: true }) }).click(); await wait(400); }, press = (label) => page.locator('#bubbleActs button', { hasText: label }).click();

  await page.evaluate(() => { Remi.app.set({ name: 'Moss Bell' }); let r = Remi.app.now().room; for (let x = 20; x < 30; x++) r = Remi.room.put(r, x, 12, '#').room; Remi.app.set({ room: r }); }); await kept(); const drawn = await now(page);
  await page.evaluate(() => Remi.app.wish('empty room')); await kept(); check((await now(page)).room.join() !== drawn.room.join(), 'an empty room, by accident'); await again();
  check(await page.locator('#undo').isEnabled(), 'the page was loaded again, and the arrow back still works'); await page.locator('#undo').click(); await kept(); check((await now(page)).room.join() === drawn.room.join(), 'the drawn room is there again'); await again();
  await page.locator('#redo').click(); await wait(200); check((await now(page)).room.join() !== drawn.room.join(), 'and so does the arrow forward'); await page.locator('#undo').click(); await kept();

  await act('Moss Bell', 'Copy', 'open'); check((await now(page)).name === 'Moss Bell 2', 'a copy: ' + await says()); await page.screenshot({ path: path.join(SHOTS, `shelf-${who}-copied.png`) });
  await page.evaluate(() => Remi.app.wish('make it night and no foes')); await kept(); await pick('Moss Bell'); await kept(); const same = await now(page); check(JSON.stringify({ ...same, way: 0 }) === JSON.stringify({ ...drawn, way: 0 }), 'something wild in the copy, and the first one is as it was');
  check(await page.locator('#undo').isEnabled(), 'its own steps came with it');

  await act('Moss Bell 2', 'Delete'); check(/"Moss Bell 2" is gone/.test(await says()) && !(await names()).includes('Moss Bell 2') && (await now(page)).name === 'Moss Bell', 'deleted: ' + await says()); await page.screenshot({ path: path.join(SHOTS, `shelf-${who}-gone.png`) });
  await press('Bring it back'); await wait(300); check((await now(page)).name === 'Moss Bell 2' && (await now(page)).world.time === 'night', 'and brought back: ' + await says());
  await page.evaluate(() => Remi.app.wish('delete this game')); await wait(400); check((await now(page)).name === 'Moss Bell', 'the open one deleted by saying so: ' + await says()); await kept(); await again();
  await menu(); check(await page.locator('#games .lost').textContent() === 'Bring back "Moss Bell 2"', 'after another reload it can still be had'); await page.screenshot({ path: path.join(SHOTS, `shelf-${who}-lost.png`) }); await page.locator('#games .lost').click(); await wait(400); check((await now(page)).name === 'Moss Bell 2', await says());

  const other = await page.context().newPage(); await other.goto(url); await ready(other); await page.bringToFront(); await page.evaluate(() => Remi.app.wish('delete this game')); await wait(700);
  await other.bringToFront(); await other.evaluate(() => { document.getElementById('new').click(); Remi.app.set({ name: 'Other Tab' }); }); await wait(900); await page.bringToFront(); await again(); const all = await names(); check(!all.includes('Moss Bell 2') && all.includes('Other Tab') && all.includes('Moss Bell'), 'a second tab does not bring a deleted game back: ' + all); await other.close();
  for (const n of all) { await act(n, 'Delete'); } const last = await names(); check(last.length === 1 && !all.includes(last[0]), 'who deletes all of them stands in a fresh one: ' + last); await page.evaluate(() => Remi.app.wish('bring it back')); await wait(400); check(all.includes((await now(page)).name), 'and gets them back by saying so: ' + await says());

  await page.evaluate(() => { for (let size = 1e6; size > 10; size = Math.floor(size / 4)) try { for (let i = 0; ; i++) localStorage.setItem('full' + size + i, 'x'.repeat(size)); } catch (e) { /* that size no longer fits */ } });
  let games = 0; while (games < 12 && !/No room left/.test(await says())) { await page.evaluate((n) => { Remi.app.wish('new game'); Remi.app.set({ name: 'Tight ' + n }); }, games++); await wait(700); }      // the steps and the deleted games make room for the first ones
  check(games > 1 && /No room left/.test(await says()), 'a full browser is told, after ' + games + ' more games: ' + await says()); await page.screenshot({ path: path.join(SHOTS, `shelf-${who}-full.png`) }); await again(); check((await now(page)).name === 'Tight ' + (games - 2), 'and all that was kept before is there: ' + (await now(page)).name);
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

async function oddPhone(browser, url) {
  console.log('\n--- odd hands on a phone'); const errors = [], page = await open(browser, { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, errors, url, () => { delete Element.prototype.requestFullscreen; delete Element.prototype.webkitRequestFullscreen; }); await ready(page); await wait(600);
  const cdp = await page.context().newCDPSession(page), touch = (type, ...p) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: p.map(([x, y], id) => ({ x, y, id })) }), box = (s) => page.locator(s).boundingBox(), mid = (b) => [b.x + b.width / 2, b.y + b.height / 2];
  const down = () => page.evaluate(() => [...document.querySelectorAll('.thumb.down')].map((b) => b.getAttribute('aria-label')).join());
  const [f, bubble, head] = [await box('#frame'), await box('#bubble'), await box('.pageHeader')], tabs = await box('.tabs'); check(bubble.y + bubble.height <= f.y - 4 && bubble.y >= head.y + head.height, 'his bubble covers neither the game nor the header'); check(tabs.y >= f.y + f.height + 6, 'the ring of the game is whole at the bottom too: ' + (tabs.y - f.y - f.height));
  await page.evaluate(() => { let r = Remi.app.now().room; for (let y = 1; y < 23; y++) r = Remi.room.put(r, 12, y, '#').room; Remi.app.set({ room: r }); }); await page.waitForFunction(() => Remi.app.way().done, null, { timeout: 60000 }); await wait(400); await page.screenshot({ path: path.join(SHOTS, 'odd-phone-wall.png') });
  for (const [width, height] of [[390, 844], [360, 640], [320, 568], [667, 375], [844, 390]]) {
    await page.setViewportSize({ width, height }); await wait(500); const [f2, b2, h2] = [await box('#frame'), await box('#bubble'), await box('.pageHeader')]; if (width !== 390) await page.screenshot({ path: path.join(SHOTS, `odd-phone-${width}.png`) });
    const beside = width === 320;      // a small phone: the picture stands beside his words (part small), and never under them
    check((beside ? f2.x + f2.width <= b2.x - 4 : b2.y + b2.height <= f2.y - 4) && b2.y >= h2.y + h2.height, `nor with buttons in it, ${width} x ${height}: ` + [h2.y + h2.height, b2.y, b2.y + b2.height, f2.y].map(Math.round));
  }
  await page.setViewportSize({ width: 390, height: 844 }); await page.locator('#undo').click(); await wait(400);

  await page.touchscreen.tap(...mid(await box('#frame'))); await wait(700); check(await page.evaluate(() => document.body.classList.contains('playing')), 'a tap on the picture plays it');
  const l = mid(await box('.thumb[aria-label=Left]')), r = mid(await box('.thumb[aria-label=Right]')), x = () => page.evaluate(() => Remi.app.game().x);
  await touch('touchStart', l); await wait(200); check(await down() === 'Left', 'the thumb on Left'); for (let i = 1; i <= 6; i++) { await touch('touchMove', [l[0] + (r[0] - l[0]) * i / 6, l[1]]); await wait(20); }
  check(await down() === 'Right', 'slides to Right without lifting: ' + await down()); const from = await x(); await wait(500); check(await x() > from + 20, 'and he turns round'); await touch('touchEnd'); await wait(100); check(await down() === '', 'lifted: nothing stays pressed');
  const j = mid(await box('.thumb[aria-label=Jump]')); await touch('touchStart', r, j); await wait(100); check(await down() === 'Right,Jump', 'two thumbs at once: ' + await down()); await touch('touchEnd'); await wait(200);
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** The music goes on while the game paints pictures of an own move, and what one does is heard soon again afterwards. "dry" is the worklet's word for a moment without music. */
async function sound(browser, url) {
  console.log('\n--- sound'); const errors = [], page = await open(browser, { viewport: { width: 1280, height: 800 } }, errors, url, () => {
    window.dry = 0; const N = window.AudioWorkletNode; window.AudioWorkletNode = class extends N { constructor(...a) { super(...a); if (a[1] === 'godot-processor') { window.music = this; this.port.addEventListener('message', (e) => { if (e.data.cmd === 'dry') window.dry++; }); } } };
  }); await ready(page); await page.mouse.click(700, 300); await wait(2500);
  const quiet = async (what) => { const n = await page.evaluate(() => { const d = dry; dry = 0; return Math.round(d * 128 / music.context.sampleRate * 1000); }); check(n === 0, `the music does not stop ${what}: silent for ${n} ms`); };
  const block = (ms) => page.evaluate((n) => { dry = 0; const to = performance.now() + n; while (performance.now() < to); return new Promise((r) => setTimeout(() => r(dry), 300)); }, ms);
  check(await page.evaluate(() => music.context.state) === 'running', 'the sound is on'); await page.evaluate(() => { dry = 0; });
  await page.locator('#nav [data-tool=moves]').click(); await wait(1200); await quiet('when Moves opens');
  await page.locator('#movePick').selectOption('sword_1'); await wait(1000); await quiet('when another move is chosen');
  await pull(page, false, 'hand_n', -30, -40); await page.waitForFunction(() => document.querySelector('.puppetSays').textContent === '', null, { timeout: 60000 }); await wait(300); await quiet('while he paints it');
  await page.getByRole('button', { name: 'See it in the game' }).click(); await wait(2500); await quiet('when one sees it in the game');
  await page.locator('#nav [data-tool=hero]').click(); await page.getByRole('radio', { name: 'Tin' }).click(); await wait(3500); await quiet('while another hero learns it');
  check(await block(900) > 0, 'the counter sees a moment without music (the page was held for 0.9 s)'); await page.evaluate(() => { dry = 0; });
  await page.locator('#nav [data-tool=sound]').click(); await wait(1500); check(await block(480) > 0, 'away from Moves the stock is short again, so one hears soon what one does');
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Another kind of game with one tap: he runs, the road has its dials, everything chosen before stays, and Undo leads back into the room. */
/** The eyes: Remi.game.picture() without the button, whatever the game is doing, in both kinds. Each picture has to look like what the screen shows. */
async function pictures(browser, url) {
  console.log('\n--- pictures'); const errors = [], page = await open(browser, { viewport: { width: 1440, height: 900 } }, errors, url); await ready(page); await wait(1200);
  const take = (name, wide) => page.evaluate(async (wide) => {
    const p = await Remi.game.picture(wide), map = await createImageBitmap(p.blob), c = document.createElement('canvas'), g = c.getContext('2d'); c.width = 32; c.height = 18; g.drawImage(map, 0, 0, 32, 18);
    const bytes = new Uint8Array(await p.blob.arrayBuffer()); let s = ''; bytes.forEach((b) => { s += String.fromCharCode(b); });
    return { w: p.w, h: p.h, real: [map.width, map.height], small: Array.from(g.getImageData(0, 0, 32, 18).data).filter((_, i) => i % 4 < 3), png: btoa(s) };
  }, wide).then((p) => { fs.writeFileSync(path.join(SHOTS, `picture-${name}.png`), Buffer.from(p.png, 'base64')); return p; });
  const mode = (is) => page.waitForFunction((is) => Remi.app.game().mode === is, is, { timeout: 20000 }), seen = {};
  for (const kind of ['a room', 'an endless run']) {
    if (kind !== 'a room') { await page.evaluate(() => Remi.app.set({ kind: 'endless-run' })); await wait(1500); }
    await page.evaluate(() => Remi.game.send({ do: 'title' })); await mode('title'); await wait(400); const title = await take(kind.replace(/ /g, '-') + '-title', 640);
    await page.evaluate(() => Remi.game.send({ do: 'play' })); await mode('play'); await wait(400); const play = await take(kind.replace(/ /g, '-') + '-play', 640);
    await page.evaluate(() => Remi.game.send({ do: 'pause' })); await mode('pause'); await wait(400); const pause = await take(kind.replace(/ /g, '-') + '-pause', 640);
    for (const [what, p] of [['the title', title], ['play', play], ['pause', pause]]) check(p.w === 640 && p.h === 360 && p.real.join() === '640,360' && Math.max(...p.small) - Math.min(...p.small) > 40, `${kind}: a picture of ${what}, ${p.w} x ${p.h}, not black and not of one colour`);
    check(apart(title.small, play.small) > 1 && apart(play.small, pause.small) > 1, `${kind}: title, play and pause look different`); seen[kind] = play;
    await page.evaluate(() => Remi.game.send({ do: 'pause' })); await mode('play');
  }
  check(apart(seen['a room'].small, seen['an endless run'].small) > 1, 'the two kinds look different');
  const two = await page.evaluate(() => Promise.all([Remi.game.picture(320), Remi.game.picture(480), Remi.game.picture(5), Remi.game.picture('wide')]).then((l) => l.map((p) => p.w)));
  check(two[0] === 320 && two[1] === 480 && two[2] === 160 && two[3] > 480 && two[3] <= 1280, 'several at once: each gets its own, wrong widths do no harm: ' + two);
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

async function kinds(browser, name, how, url) {
  console.log('\n--- kinds, ' + name); const errors = [], phone = name === 'phone', page = await open(browser, how, errors, url); await ready(page); await wait(700); page.setDefaultTimeout(15000);
  const tool = async (id) => { await page.locator((phone ? '.tabs ' : '#nav ') + `[data-tool=${id}]`).click(); await wait(300); }, shot = (what) => page.screenshot({ path: path.join(SHOTS, `kinds-${name}-${what}.png`) }), was = () => page.evaluate(() => Remi.app.game()), says = () => page.locator('#says').textContent(), tell = async (t) => { await page.locator('#wish').fill(t); await page.locator('#wish').press('Enter'); await wait(400); };
  await tool('hero'); await page.getByRole('radio', { name: 'Tin' }).click(); await wait(300); const before = await now(page);
  await tool('name'); await wait(300); check(await page.locator('.kind img').evaluateAll((l) => l.length === 3 && l.every((i) => i.naturalWidth > 100)), 'three kinds of game, each with a picture'); await shot('cards');
  await page.locator('.kind[data-kind=endless-run]').click(); await wait(900); let g = await now(page);
  check(g.kind === 'endless-run' && g.hero.look === 'tin' && g.room.join() === before.room.join() && g.name === before.name, 'one tap: an endless run, with the hero, the name and the room of before'); check(/Endless run/.test(await says()), 'he says what it is: ' + await says()); check(await page.locator('.kind[data-kind=endless-run]').getAttribute('aria-checked') === 'true', 'the card is marked'); await shot('run');
  const wide = await page.evaluate(() => [document.documentElement.scrollWidth, innerWidth]); check(wide[0] <= wide[1], 'nothing hangs over the edge ' + wide);
  await tool('room'); check(await page.locator('#panelTitle').textContent() === 'Road' && await page.locator('.range').count() === 5 && (await was()).mode !== 'draw', 'Room is a Road with five dials'); await page.getByRole('button', { name: 'Show me' }).click(); await wait(5000); let w = await was(); check(w.mode === 'play' && w.metres > 30, `Show me: he has run ${w.metres} metres`); await shot('road');
  await page.locator('#s-road-foes').fill('0'); await wait(1200); check((await now(page)).road.foes === 0 && (await was()).metres < 25, 'a dial lays another road'); await tell('more boxes'); check((await now(page)).road.boxes === 75, 'and so does a wish: ' + await says());
  await tell('how do I win?'); check(/no end/.test(await says()), 'asked how to win he says that it has no end'); await tell('empty room'); check(/no room to draw/.test(await says()), 'and that there is no room');
  await tool('name'); await page.getByRole('radio', { name: /Red evening/ }).click(); await wait(700); g = await now(page); check(g.kind === 'endless-run' && g.world.time === 'evening' && g.road.foes === 85, 'a beginning of its own'); 
  await tool('moves'); await wait(500); await pull(page, phone, 'hand_n', -30, -45); await page.waitForFunction(() => document.querySelector('.puppetSays').textContent === '', null, { timeout: 60000 }); check(Object.keys((await now(page)).moves).length === 1, 'he learns a move here too');
  await (phone ? page.locator('#play').tap() : page.locator('#play').click()); await wait(900); if (phone) check(await page.locator('.thumb').evaluateAll((l) => l.filter((b) => b.offsetWidth).map((b) => b.dataset.act).sort().join()) === 'attack,jump', 'thumbs have Jump and Hit, and no more');
  await shot('play'); await page.waitForFunction(() => Remi.app.game().mode === 'lost', null, { timeout: 90000 }); await wait(300); w = await was(); await shot('over'); check(w.best > 0 && (await says()).startsWith(w.best + ' metres'), 'the run is over: ' + await says());
  if (phone) await page.locator('#leave').click(); else await page.keyboard.press('Escape'); await wait(600); if (await page.evaluate(() => document.body.classList.contains('playing'))) { await page.locator('#leave').click(); await wait(300); }
  await wait(700); await page.reload(); await ready(page); await wait(700); check((await now(page)).kind === 'endless-run' && (await was()).best === w.best, 'after a reload it is the same run, and the flag stands where it stood: ' + w.best);
  const link = await page.evaluate(() => Remi.link.pack(Remi.app.now()).then((t) => Remi.link.unpack(t))); check(link.kind === 'endless-run', 'a link holds the run');
  let n = 0; while ((await now(page)).kind && n++ < 30) { await page.locator('#undo').click(); await wait(130); } await wait(700); g = await now(page); check(!g.kind && JSON.stringify({ ...g, way: 0 }) === JSON.stringify({ ...before, way: 0 }), `Undo leads back into the room, nothing is lost (${n} steps)`); w = await was(); check(w.y > 450 || w.mode === 'title', 'and the game shows it'); await tool('room'); check(await page.locator('#panelTitle').textContent() === 'Room' && await page.locator('.map').count() === 1, 'Room is a room again'); await shot('back');
  await wait(400); await tell('make it an endless runner'); check((await now(page)).kind === 'endless-run', 'a wish makes it too'); check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Run and shoot: a long roof that one draws, a gun with dials, the big one, a ring for the left thumb. phone: upright, 360 wide; side: the same on its side. */
async function roofs(browser, name, how, url) {
  console.log('\n--- roofs, ' + name); const errors = [], phone = name !== 'desk', page = await open(browser, how, errors, url); await ready(page); await wait(700); page.setDefaultTimeout(15000);
  const tool = async (id) => { if (name === 'side') { await page.locator('.menuBtn').first().tap(); await wait(350); } const b = page.locator((name === 'phone' ? '.tabs ' : '#nav ') + `[data-tool=${id}]`); await (phone ? b.tap() : b.click()); await wait(400); }, shot = (what) => page.screenshot({ path: path.join(SHOTS, `roofs-${name}-${what}.png`) }), was = () => page.evaluate(() => Remi.app.game()), says = () => page.locator('#says').textContent(), tell = async (t) => { await page.locator('#wish').fill(t); await page.locator('#wish').press('Enter'); await wait(500); };
  const fits = async (what) => { const w = await page.evaluate(() => [document.documentElement.scrollWidth, innerWidth]); check(w[0] <= w[1], `${what}: nothing hangs over the edge ${w}`); };
  const clear = () => page.evaluate(() => { const b = document.getElementById('bubble').getBoundingClientRect(), p = document.getElementById('play').getBoundingClientRect(); return b.bottom <= p.top || b.top >= p.bottom - 1 || b.right <= p.left; }); await tell('give him a gun'); check(/Run and shoot/.test(await page.locator('#under').textContent().catch(() => '') + await says()) && await clear(), 'asked for a gun he names the kind that has one');
  await page.evaluate(() => { const h = RemiPage.heard; window.heard = []; RemiPage.heard = (l) => { heard.push(JSON.parse(l)); h(l); }; const t = RemiPage.tell; window.sent = []; RemiPage.tell = function (l) { sent.push(JSON.parse(l)); return t.apply(this, arguments); }; });
  await tool('hero'); await page.getByRole('radio', { name: 'Tin' }).click(); await wait(300); const before = await now(page);
  await tool('name'); await page.locator('.kind[data-kind=run-shoot]').scrollIntoViewIfNeeded(); await shot('cards'); await fits('the cards');
  const card = page.locator('.kind[data-kind=run-shoot]'); await (phone ? card.tap() : card.click()); await wait(1500); let g = await now(page);
  check(g.kind === 'run-shoot' && g.hero.look === 'tin' && g.name === before.name && g.room[0].length === 120 && g.gun.rate === 50, 'one tap: roofs in the rain, with the hero and the name of before'); check(/Run and shoot/.test(await says()), 'he says what it is: ' + await says()); check(await clear(), 'and his words cover no button'); const seen = await page.evaluate(() => { const c = document.querySelector('.kind[data-kind=run-shoot]').getBoundingClientRect(), p = document.getElementById('panelTitle').parentNode.getBoundingClientRect(); return [c.top, c.top + 60, innerHeight, p.top].map(Math.round); }); check(seen[0] >= 0 && seen[1] < seen[2], `the chosen card is still there to see ${seen}`); await shot('roof'); await fits('the roof');
  await tool('room'); await wait(600); check(await page.locator('.map').count() === 1 && await page.locator('.signs button').count() === 12, 'the roof is a room to draw in, with signs of its own'); await shot('room'); await fits('Room');
  await page.getByRole('button', { name: 'Show me' }).click(); await page.waitForFunction(() => Remi.app.game().mode === 'won', null, { timeout: 90000 }); check(true, 'Show me: he goes over all roofs to the light'); await shot('shown'); check(await page.evaluate(() => !heard.some((w) => w.e === 'big')), 'and the big one slept on'); const met = await page.evaluate(() => [heard.filter((w) => w.e === 'foe').length, heard.filter((w) => w.e === 'hurt').length]); check(met[0] >= 3 && met[1] === 0, `he shoots on the way and nobody hurts him: ${met[0]} foes fell`);
  await tell('change how he shoots'); await wait(500); check(await page.locator('#movePick optgroup[label="With the gun"] option').count() === 9 && await page.locator('#movePick').inputValue() === 'aim_f', 'asked how he shoots he opens the move with the gun, and there are eight more'); await pull(page, phone, 'head', -25, 0); await wait(1500); check(Object.keys((await now(page)).moves).join() === 'aim_f', 'and it can be pulled'); await shot('moves'); await fits('Moves');
  await tool('feel'); check(await page.locator('[id^=s-gun-]').count() === 5, 'Feel has five dials for the gun'); await page.locator('#s-gun-rate').fill('90'); await wait(500); check((await now(page)).gun.rate === 90, 'a dial turns'); await shot('feel'); await fits('Feel');
  await tell('heavier shots'); check((await now(page)).gun.power === 70, 'a wish does it too: ' + await says()); await tell('one more flyer'); check(/3 flyers/.test(await says()), await says());
  await tell('steam yard'); await wait(900); g = await now(page); check(g.kind === 'run-shoot' && g.world.time === 'evening', 'another beginning, another place: ' + await says()); await shot('yard');
  await (phone ? page.locator('#play').tap() : page.locator('#play').click()); await wait(500); await page.keyboard.down('ArrowRight'); await wait(900); await page.keyboard.up('ArrowRight'); const ran = (await was()).x; await (phone ? page.locator('#leave').tap() : page.evaluate(() => document.activeElement.blur())); await wait(300);
  await page.evaluate(() => Remi.app.set({ room: Remi.choices.all.games['run-shoot'].starts.chimney.game.room })); await wait(700); const stands = (await was()).x; check(ran > 160 && stands < 160, `he ran to ${ran}; in another room he begins at its start: ${stands}`);
  if (!phone) { await page.keyboard.press('Escape'); await wait(300); if (await page.evaluate(() => document.body.classList.contains('playing'))) await page.locator('#leave').click(); await wait(300); }
  await tell('up the chimney'); await wait(900); await shot('chimney'); await tell('over the roofs'); await wait(900);
  await (phone ? page.locator('#play').tap() : page.locator('#play').click()); await wait(1200); await page.evaluate(() => { heard.length = 0; sent.length = 0; });
  if (phone) {
    const s = await page.evaluate(() => { const c = [...document.querySelectorAll('.thumb')].filter((b) => b.offsetWidth && b.dataset.act !== 'pause').map((b) => { const r = b.getBoundingClientRect(); return { a: b.dataset.act, x: r.left + r.width / 2, y: r.top + r.height / 2, r: r.width / 2, words: b.innerText.trim() }; }); return { c, near: c.filter((p) => c.some((q) => q !== p && Math.hypot(p.x - q.x, p.y - q.y) < p.r + q.r)).map((p) => p.a), out: c.filter((p) => p.x - p.r < 0 || p.y - p.r < 0 || p.x + p.r > innerWidth || p.y + p.r > innerHeight).map((p) => p.a) }; });
    check(s.c.map((p) => p.a).sort().join() === 'attack,dash,jump,ring' && !s.near.length && !s.out.length, `thumbs have a ring, Shoot, Jump and Dash, each alone and whole ${JSON.stringify([s.near, s.out])}`); check(s.c.find((p) => p.a === 'attack').words === 'Shoot', 'Hit is called Shoot here');
    const over = await page.evaluate(() => { const f = document.getElementById('canvas').getBoundingClientRect(), k = f.width / 480, w = Remi.app.game(), room = Remi.app.now().room, x = Math.min(...room.map((l) => l.indexOf('f')).filter((i) => i > 0)), feet = f.top + (22 * 24 - w.cy) * k, at = f.left + (x * 24 + 12 - w.cx) * k, box = [at - 24 * k, feet - 66 * k, at + 24 * k, feet - 8 * k]; return [...document.querySelectorAll('.thumb')].filter((b) => b.offsetWidth).map((b) => b.getBoundingClientRect()).filter((r) => r.left < box[2] && r.right > box[0] && r.top < box[3] && r.bottom > box[1]).length; }); check(over === 0, 'no button lies over the first kettle');
    const ring = s.c.find((p) => p.a === 'ring'), hit = s.c.find((p) => p.a === 'attack'), cdp = await page.context().newCDPSession(page), send = (type, list) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: list }), at = (a) => ({ x: ring.x + Math.cos(a) * ring.r * 0.6, y: ring.y + Math.sin(a) * ring.r * 0.6, id: 1 });
    await send('touchStart', [at(0)]); await wait(120); for (const a of [-0.25, -0.5]) { await send('touchMove', [at(a * Math.PI)]); await wait(80); } await send('touchStart', [at(-0.5 * Math.PI), { x: hit.x, y: hit.y, id: 2 }]); await wait(180); await shot('thumbs'); await send('touchEnd', [at(-0.5 * Math.PI)]); await wait(60); await send('touchEnd', []); await wait(200);
    const told = await page.evaluate(() => sent.filter((w) => w.do === 'press').map((w) => (w.down ? '+' : '-') + w.act)); check(/^\+right \+up -right \+attack (-attack -up|-up -attack)$/.test(told.join(' ')), 'one thumb slides from right over right and up to up, the other shoots: ' + told.join(' '));
  } else {
    await page.keyboard.down('ArrowUp'); await page.keyboard.down('KeyX'); await wait(120); await shot('up'); await page.keyboard.up('KeyX'); await page.keyboard.up('ArrowUp'); await wait(200);
    await page.keyboard.down('KeyX'); await wait(900); await shot('holds'); await page.keyboard.up('KeyX'); await wait(70); await shot('big'); check(true, 'keys: up and X, and X held');
  }
  if (phone) await page.locator('#leave').tap(); else { await page.keyboard.press('Escape'); await wait(500); if (await page.evaluate(() => document.body.classList.contains('playing'))) await page.locator('#leave').click(); } await wait(900);
  await page.reload(); await ready(page); await wait(700); check((await now(page)).kind === 'run-shoot', 'after a reload it is the same game');
  const link = await page.evaluate(() => Remi.link.pack(Remi.app.now()).then((t) => Remi.link.unpack(t))); check(JSON.stringify(link.room) === JSON.stringify((await now(page)).room) && link.gun.rate === (await now(page)).gun.rate, 'a link holds the roof and the gun');
  let n = 0; while ((await now(page)).kind && n++ < 40) { await page.locator('#undo').click(); await wait(130); } g = await now(page); check(!g.kind && JSON.stringify({ ...g, way: 0 }) === JSON.stringify({ ...before, way: 0 }), `Undo leads back into the first room, nothing is lost (${n} steps)`);
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** A phone's keyboard takes half of the picture: the box one types in stays whole, on top, and nothing hangs over the side. */
/** A phone held upright inside Ghost Chat: its row and Safari's bars leave little. Everything has to be picked by a finger all the same. */
async function small(browser, url, width, height) {
  console.log(`\n--- small, ${width} x ${height}`); const errors = [], page = await open(browser, { viewport: { width, height }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, errors, url); page.setDefaultTimeout(3000); await ready(page); await wait(300);
  const to = async (id) => { const tab = page.locator(`.tabs [data-tool=${id}]`); await tab.scrollIntoViewIfNeeded(); await tab.tap(); await wait(350); };
  const room = () => page.evaluate(() => { const c = document.querySelector('.composerWrap').getBoundingClientRect(); return Math.round((c.height ? c.top : innerHeight) - document.querySelector('.tabs').getBoundingClientRect().bottom); });
  const tap = (what) => page.locator(what).first().tap().then(() => true, () => false);
  await to('hero'); let left = await room(); check(left >= 140, `the panel has room: ${left}`); await tap('.pick:has-text("Tin")'); check((await now(page)).hero.look === 'tin', 'a hero is picked with a finger'); await page.screenshot({ path: path.join(SHOTS, `small-${width}-${height}-hero.png`) });
  await to('build'); check(await tap('.pick[data-agent=slash]') && await page.locator('.pick[data-agent=slash]').getAttribute('aria-checked') === 'true', 'and a builder');
  for (const wish of ['how do i win?', 'make everything twice as fast and the foes slower']) { await page.locator('#wish').fill(wish); await page.locator('#wish').press('Enter'); await page.evaluate(() => document.activeElement.blur()); await wait(400);
    const at = await page.evaluate(() => { const r = (q) => document.querySelector(q).getBoundingClientRect(), says = r('#says'), b = r('.bubble'), g = r('#frame'); return { above: b.top >= r('.pageHeader').bottom - 1, below: b.bottom <= r('.tabs').top + 1, words: Math.round(says.height), picture: Math.round(g.width), over: Math.min(b.right, g.right) - Math.max(b.left, g.left) > 6 && Math.min(b.bottom, g.bottom) - Math.max(b.top, g.top) > 20, side: document.documentElement.scrollWidth <= innerWidth }; });
    check(at.above && at.below && at.words >= 34 && at.picture >= 130 && !at.over && at.side, `his words stand free beside or over the picture ${JSON.stringify(at)}`); }
  await to('room'); left = await room(); check(left >= 95, `drawing: room for the signs: ${left}`); check((await page.locator('#frame').boundingBox()).width >= width - 30, 'and the paper stays big'); await page.screenshot({ path: path.join(SHOTS, `small-${width}-${height}-room.png`) });
  await to('hero'); check(await page.locator('.composer').isVisible(), 'the box for wishes is back');
  await page.locator('#play').tap(); await wait(400); const free = await page.evaluate(() => { const s = document.querySelector('#says').getBoundingClientRect(); return [...document.querySelectorAll('.thumb')].filter((t) => { const r = t.getBoundingClientRect(); return r.width && r.left < s.right - 2 && r.right > s.left + 2 && r.top < s.bottom - 2 && r.bottom > s.top + 2; }).length; }); await page.screenshot({ path: path.join(SHOTS, `small-${width}-${height}-play.png`) }); check(free === 0, 'no thumb button on his words while one plays');
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Ghost Code is switched off there: Remi says so, and offers no agent who isn't there. */
async function nobody(browser, url) {
  console.log('\n--- nobody builds now'); const errors = [], context = await browser.newContext({ viewport: { width: 1280, height: 800 } }), page = await context.newPage(); page.on('pageerror', (e) => errors.push(String(e)));
  await page.route('**/ghost-chat', async (r) => { const a = await r.fetch(); await r.fulfill({ response: a, body: (await a.text()).replace("['gamer', 'slash', 'architect', 'duo']", '[]') }); });
  await page.goto(url + 'ghost-chat'); const f = page.frames()[1]; await f.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 });
  await f.locator('#nav [data-tool=build]').click(); await wait(400); await page.screenshot({ path: path.join(SHOTS, 'nobody.png') });
  check(await f.locator('.pick[data-agent]').count() === 0 && await f.getByRole('button', { name: /Copy the order|Build with/ }).count() === 0, 'no agent and no button that leads nowhere'); check(/not possible right now/.test(await f.locator('#panel').textContent()), 'he says it in one line');
  await f.locator('#nav [data-tool=hero]').click(); await f.locator('#nav [data-tool=build]').click(); check(!errors.length, 'no error ' + errors.join(' | ')); await context.close();
}

async function keyboard(browser, url, width, height, left) {
  console.log(`\n--- keyboard, ${width} x ${left} of ${height}`); const errors = [], page = await open(browser, { viewport: { width, height }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, errors, url); page.setDefaultTimeout(12000); await ready(page); await wait(500);
  const type = async (what, box) => {
    await box.scrollIntoViewIfNeeded(); await box.tap(); await page.setViewportSize({ width, height: left }); await wait(400);
    const s = await box.evaluate((e) => { const q = e.getBoundingClientRect(), on = (y) => { const t = document.elementFromPoint(q.x + q.width / 2, y); return t === e; }; return { whole: q.top >= 0 && q.bottom <= innerHeight + 0.5 && on(q.top + 4) && on(q.bottom - 4), typing: document.activeElement === e, side: document.documentElement.scrollWidth <= innerWidth, at: [Math.round(q.top), Math.round(q.bottom)] }; });
    const g = await page.locator('#frame').boundingBox(); await page.screenshot({ path: path.join(SHOTS, `keyboard-${width}-${left}-${what}.png`) });
    check(s.whole && s.typing && s.side && g.width > 100, `${what}: the box is seen whole while one types ${JSON.stringify(s)}`); await page.setViewportSize({ width, height }); await wait(300);
  };
  await type('wish', page.locator('#wish'));
  for (const [id, box] of [['name', '.panel input:not([type=range]):not([type=file])'], ['build', '#asks'], ['keep', '.panel textarea']]) { await page.locator(`.tabs [data-tool=${id}]`).click(); await wait(400); await type(id, page.locator(box).first()); }
  await page.locator('.tabs [data-tool=hero]').click(); await wait(300); check((await page.locator('#frame').boundingBox()).width > width - 60, 'the keyboard is gone, the game is big again'); check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** One game in two tabs, and hands that are quicker than the page: nothing that somebody made is lost, and what is packed is what was on the picture at the tap. */
async function tabs(browser, url) {
  console.log('\n--- two tabs, quick hands'); const errors = [], a = await open(browser, { viewport: { width: 1280, height: 800 } }, errors, url); a.setDefaultTimeout(12000); await ready(a); await a.evaluate(() => Remi.app.set({ name: 'Two Tabs' })); await wait(1200);
  const b = await a.context().newPage(); b.on('pageerror', (e) => errors.push(String(e))); await b.goto(url); await ready(b); await wait(900);
  const says = (p) => p.locator('#says').textContent(), games = () => a.evaluate(() => Object.values(JSON.parse(localStorage.getItem('remi.games'))).map((g) => g.game));
  check((await now(b)).name === 'Two Tabs' && !/another tab/.test(await says(a)), 'the same game in a second tab: nobody makes a fuss'); await b.evaluate(() => Remi.app.wish('make it night')); await a.waitForFunction(() => /in another tab/.test(document.getElementById('says').textContent), null, { timeout: 20000 }).catch(() => {}); await wait(300);
  check((await now(a)).world.time === 'night' && /in another tab/.test(await says(a)), 'what one makes there comes over: ' + await says(a)); await a.bringToFront(); await wait(300);
  await a.locator('#games .navItem[aria-current=true]').click(); await wait(900); check((await games()).some((g) => g.name === 'Two Tabs' && g.world.time === 'night'), 'a click on it in the older tab takes nothing back'); await a.locator('#undo').click(); await wait(900); check((await now(a)).world.time !== 'night', 'its steps came along: ' + await says(a));
  await Promise.all([a.evaluate(() => Remi.app.set({ hero: { look: 'tin' } })), b.evaluate(() => Remi.app.set({ hero: { look: 'nettle' } }))]); await a.waitForFunction(() => /"Two Tabs 2"/.test(localStorage.getItem('remi.games')), null, { timeout: 20000 }).catch(() => {}); await wait(900);
  const both = (await games()).filter((g) => /^Two Tabs/.test(g.name)); check(both.length === 2 && both.map((g) => g.hero.look).sort().join() === 'nettle,tin', 'changed in both at once: both are kept, ' + both.map((g) => g.name + ' ' + g.hero.look)); check(/another tab too/.test(await says(a) + await says(b)), 'and that is said'); await a.screenshot({ path: path.join(SHOTS, 'tabs.png') }); await b.close();

  await a.evaluate(() => { Remi.app.wish('new game'); Remi.app.set({ name: 'Twice' }); }); await wait(900); await a.getByRole('button', { name: 'Copy or delete Twice', exact: true }).click(); await wait(200); const bin = await a.locator('.gameActs button', { hasText: 'Delete' }).boundingBox(), count = (await games()).length;
  await a.mouse.dblclick(bin.x + bin.width / 2, bin.y + bin.height / 2); await wait(600); check((await games()).length === count - 1 && !/""/.test(await says(a)) && !(await a.locator('#games .navItem').allTextContents()).some((t) => t === 'Twice' || /""/.test(t)), 'a double click on Delete deletes one game: ' + await says(a)); await a.locator('#games .lost').click(); await wait(400); check((await now(a)).name === 'Twice', 'and it can be brought back');

  await a.evaluate(() => { window.files = []; Remi.share.down = (name, blob) => blob.text().then((t) => files.push([name, blob.size, t.length < 1e5 ? t : ''])); Remi.app.set({ name: 'First Packed' }); Remi.app.open('keep'); }); await wait(500);
  await a.evaluate(() => { let r = Remi.app.now().room; for (let x = 20; x < 30; x++) r = Remi.room.put(r, x, 12, '#').room; Remi.app.set({ room: r }); [...document.querySelectorAll('#panel button')].filter((q) => /Save the file|My game as a page/.test(q.textContent)).forEach((q) => q.click()); Remi.app.wish('new game'); });
  await a.waitForFunction(() => files.length === 2, null, { timeout: 60000 }).catch(() => {}); const files = await a.evaluate(() => window.files), text = files.find((f) => /json$/.test(f[0])), kept = text && JSON.parse(text[2]);
  check(files.length === 2 && files.every((f) => /^first-packed/.test(f[0])) && kept.name === 'First Packed' && kept.way.length > 0 && (await now(a)).name !== 'First Packed', 'another game opened while he packs: the files are those of the first one, ' + files.map((f) => f[0]));

  await a.evaluate(() => Remi.app.wish('new game')); await wait(500); await a.evaluate(() => Remi.app.wish('undo')); check(/nothing more to take back/i.test(await says(a)), 'nothing to undo: ' + await says(a)); await a.evaluate(() => Remi.app.wish('redo')); check(/nothing more to bring back/i.test(await says(a)), 'nothing to redo: ' + await says(a));
  await a.evaluate(() => { const d = new DataTransfer(); d.items.add(new File(['x'.repeat(300000)], 'film.txt')); document.dispatchEvent(new DragEvent('drop', { dataTransfer: d, bubbles: true, cancelable: true })); }); await wait(200); check(/far too big/.test(await says(a)), 'a far too big file dropped on him: ' + await says(a));
  const slow = await a.evaluate(async () => { const left = [], t = setInterval(() => RemiPage.heard('{"e":"painted","left":3}'), 700), from = performance.now(); let over = 0; const p = Remi.game.ask({ do: 'nothing' }, 'never', { wait: 1500, left: (n) => left.push(n) }).then(() => 'answered', (e) => { over = performance.now() - from; return e.plain ? e.message : 'not in plain words'; }); await new Promise((r) => setTimeout(r, 4000)); const early = over; clearInterval(t); return [early, left.length, await p]; });
  check(slow[0] === 0 && slow[1] >= 4 && /did not answer/.test(slow[2]), 'as long as he paints, nobody gives up; then it is said plainly: ' + slow[2]);
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await a.context().close();
}

/** What the game itself keeps: under another name too, and for each packed game apart. And the pause menu and the page speak of the same loudness. */
async function named(browser, url) {
  console.log('\n--- a name of its own'); const errors = [], hear = () => { let it; Object.defineProperty(window, 'RemiPage', { configurable: true, get: () => it, set: (v) => { it = v; window.words = []; let h = v.heard; Object.defineProperty(v, 'heard', { configurable: true, get: () => (l) => { window.words.push(l); if (h) h(l); }, set: (f) => { h = f; } }); } }); };
  const page = await open(browser, { viewport: { width: 1280, height: 800 } }, errors, url, hear), painted = () => page.evaluate(() => words.filter((l) => JSON.parse(l).e === 'painted').length); await ready(page); await page.evaluate(() => Remi.app.set({ name: 'Brass Owl' })); await wait(700); await page.reload(); await ready(page);
  await page.evaluate(() => { const run = JSON.parse(JSON.stringify(Remi.all.moves.run.keys)); run[0].pose.lean += 14; Remi.app.set({ moves: { run } }); }); await page.waitForFunction(() => words.some((l) => { const w = JSON.parse(l); return w.e === 'painted' && w.left === 0; }), null, { timeout: 60000 }).catch(() => {}); check(await painted() > 0, 'a move of his own is painted: ' + await painted()); await wait(2500);
  await page.reload(); await ready(page); await wait(4000); check(await painted() === 0, 'after a reload it lies there ready: painted again ' + await painted());
  await page.locator('#canvas').click(); await page.evaluate(() => Remi.game.send({ do: 'play' })); await wait(300); const had = (await now(page)).sound.music; await page.evaluate(() => Remi.game.send({ do: 'pause' })); await wait(300); for (const k of ['ArrowDown', 'ArrowDown', 'ArrowDown', 'ArrowLeft', 'ArrowLeft']) { await page.keyboard.press(k, { delay: 150 }); await wait(150); }
  await wait(400); const music = (await now(page)).sound.music; check(music === had - 2, `music turned down in the pause menu, from ${had} to ${music}: the page knows it`); await page.locator('#nav [data-tool=sound]').click(); await wait(400); check(await page.evaluate((m) => [...document.querySelectorAll('#panel input[type=range]')].some((r) => +r.value === m), music), 'and its slider stands there'); await page.screenshot({ path: path.join(SHOTS, 'named-sound.png') });
  await page.evaluate(() => Remi.app.wish('play as Tin')); await wait(1200); const one = await look(page); let moved = 0; for (let i = 0; i < 6; i++) { await wait(350); moved = Math.max(moved, apart(one, await look(page))); } check(moved > 0.02 && await page.evaluate(() => Remi.app.game().mode) !== 'pause', 'another hero wished for in the pause menu: the picture moves again ' + moved.toFixed(2)); await page.screenshot({ path: path.join(SHOTS, 'named-pause.png') });

  const pack = async (name) => { await page.evaluate((n) => { Remi.app.set({ name: n, kind: 'endless-run' }); Remi.lastZip = null; Remi.share.down = () => {}; Remi.app.open('keep'); }, name); await wait(400); await page.getByRole('button', { name: 'My game as a page' }).click(); await page.waitForFunction(() => Remi.lastZip, null, { timeout: 60000 }); const dir = path.join(SHOTS, 'packed', name.replace(' ', '')), zip = path.join(SHOTS, 'packed.zip'); fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true }); fs.writeFileSync(zip, Buffer.from(await page.evaluate(() => { let s = ''; for (let i = 0; i < Remi.lastZip.length; i += 32768) s += String.fromCharCode.apply(null, Remi.lastZip.subarray(i, i + 32768)); return btoa(s); }), 'base64')); check(spawnSync('python3', ['-I', '-m', 'zipfile', '-e', zip, dir]).status === 0, 'packed as ' + name); return url + 'packed/' + name.replace(' ', '') + '/index.html'; };
  const owl = await pack('Night Owl'), bell = await pack('Moss Bell'), out = await page.context().newPage(); out.on('pageerror', (e) => errors.push(String(e))); out.on('console', (m) => { if (m.type() === 'error' && !/favicon/.test(m.location().url)) errors.push(m.text() + ' ' + m.location().url); }); await page.goto('about:blank');
  const play = async (at) => { await out.goto(at); await out.waitForFunction(() => document.getElementById('wait').hidden, null, { timeout: 120000 }); await wait(800); }, best = () => out.evaluate(() => Math.max(0, ...words.map((l) => JSON.parse(l).best || 0)));
  await play(owl); check(await best() === 0, 'a packed run nobody has played has no best'); await out.evaluate(() => Remi.game.send({ do: 'play' })); await out.waitForFunction(() => words.some((l) => JSON.parse(l).mode === 'lost'), null, { timeout: 180000 }).catch(() => check(false, 'the run is lost at some time')); await wait(600); const far = await best(); await out.evaluate(() => Remi.game.send({ do: 'again' })); await wait(300); await out.evaluate(() => Remi.game.send({ do: 'pause' })); await wait(300); for (const k of ['ArrowDown', 'ArrowDown', 'ArrowDown', 'ArrowLeft']) { await out.keyboard.press(k, { delay: 150 }); await wait(150); }
  const files = () => out.evaluate(() => new Promise((go) => { indexedDB.databases().then((l) => { const all = {}; let n = l.length; if (!n) go(all); l.forEach((d) => { const q = indexedDB.open(d.name); q.onsuccess = () => { const s = [...q.result.objectStoreNames]; if (!s.length) { q.result.close(); if (!--n) go(all); return; } const c = q.result.transaction(s[0]).objectStore(s[0]).openCursor(); c.onsuccess = () => { const r = c.result; if (r) { if (r.value.contents) all[r.key] = new TextDecoder().decode(r.value.contents).slice(0, 400); r.continue(); } else { q.result.close(); if (!--n) go(all); } }; }; }); }); }));
  const his = (all) => Object.keys(all).find((f) => /night_owl\.cfg$/.test(f)); let lies = await files(); for (let i = 0; i < 20 && !his(lies); i++) { await wait(1000); lies = await files(); } const set = his(lies);      // the browser writes it down only when no move is being painted
  check(!!set && /"MUSIC": *\d/.test(lies[set]), 'what one sets in it is kept: ' + Object.keys(lies).filter((f) => /cfg$/.test(f)));
  await out.reload(); await out.waitForFunction(() => document.getElementById('wait').hidden, null, { timeout: 120000 }); await wait(900); check(far > 0 && await best() === far, `loaded again, his best stands there: ${await best()} of ${far}`); await out.screenshot({ path: path.join(SHOTS, 'named-packed.png') });
  await play(bell); check(await best() === 0, 'and another packed game at the same address has its own');
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Thumbs of many sizes, and what stands beside the picture when a phone lies on its side. */
async function thumbs(browser, url) {
  console.log('\n--- thumbs'); const errors = [], page = await open(browser, { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, errors, url); page.setDefaultTimeout(12000); await ready(page); await wait(500);
  await page.evaluate(() => { document.querySelectorAll('html, body').forEach((e) => { e.requestFullscreen = undefined; }); }); await page.locator('#play').tap(); await wait(900);
  for (const [width, height] of [[360, 740], [360, 640], [375, 667], [390, 844], [412, 915], [740, 360], [667, 375], [844, 390]]) {
    await page.setViewportSize({ width, height }); await wait(500); await page.screenshot({ path: path.join(SHOTS, `thumbs-${width}x${height}.png`) });
    const s = await page.evaluate(() => { const c = [...document.querySelectorAll('.thumb')].filter((t) => t.offsetWidth).map((t) => { const r = t.getBoundingClientRect(); return { a: t.dataset.act, x: r.x + r.width / 2, y: r.y + r.height / 2, r: r.width / 2, in: r.left >= 0 && r.right <= innerWidth && r.bottom <= innerHeight }; }), near = []; c.forEach((p, i) => c.slice(i + 1).forEach((q) => { if (Math.hypot(p.x - q.x, p.y - q.y) < p.r + q.r - 0.5) near.push(p.a + ' ' + q.a); }));
      const f = document.getElementById('frame').getBoundingClientRect(), coins = { left: f.right - 0.15 * f.width, right: f.right, top: f.top + 0.017 * f.width, bottom: f.top + 0.05 * f.width }, on = ['anew', 'leave'].filter((id) => { const r = document.getElementById(id).getBoundingClientRect(); return r.width && r.left < coins.right && r.right > coins.left && r.top < coins.bottom && r.bottom > coins.top; }); return { near, out: c.filter((p) => !p.in).map((p) => p.a), on }; });
    check(!s.near.length && !s.out.length, `${width} x ${height}: every thumb button lies alone and whole ${JSON.stringify([s.near, s.out])}`); check(!s.on.includes('anew'), 'and "from the start" does not lie on the coins ' + s.on);
  }
  for (const [width, height] of [[1440, 900], [1280, 800], [1366, 768], [1920, 1080], [1700, 1000]]) {      // a desk
    await page.setViewportSize({ width, height }); await wait(500); await page.screenshot({ path: path.join(SHOTS, `coins-${width}x${height}.png`) });
    const on = await page.evaluate(() => { const f = document.getElementById('frame').getBoundingClientRect(), r = document.getElementById('anew').getBoundingClientRect(), c = document.getElementById('leave').getBoundingClientRect(); return { coins: r.right > f.right - 0.15 * f.width && r.left < f.right && r.bottom > f.top + 0.017 * f.width && r.top < f.top + 0.05 * f.width, cross: !(r.right <= c.left || r.top >= c.bottom) }; }); check(!on.coins && !on.cross, `${width} x ${height}: "from the start" lies on nothing ${JSON.stringify(on)}`);
  }
  await page.setViewportSize({ width: 844, height: 390 }); await wait(400); await page.locator('#leave').tap(); await wait(500);
  for (const [width, height] of [[844, 390], [740, 360]]) for (const t of ['make the foes slower', 'make it an endless run']) {
    await page.setViewportSize({ width, height }); await wait(300); await page.evaluate((w) => Remi.app.wish(w), t); await wait(900); await page.screenshot({ path: path.join(SHOTS, `aside-${width}-${t.replace(/ /g, '-')}.png`) });
    const s = await page.evaluate(() => { const r = (q) => document.querySelector(q).getBoundingClientRect(), b = r('#bubble'), h = r('.pageHeader'), f = r('#frame'), w = document.getElementById('says'); return { between: b.top >= h.bottom - 1 && b.bottom <= f.top - 2, words: [w.clientWidth, w.clientHeight, w.scrollHeight], side: document.documentElement.scrollWidth <= innerWidth }; });
    check(s.between && s.side && s.words[0] >= 240 && s.words[2] <= s.words[1] + 2, `on its side, "${t}": his words can be read, between the header and the game ${JSON.stringify(s)}`);
  }
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** Remi.eyes.look(): he looks at a changed game behind the scenes and plays it there, and nobody notices. In a room, on a road and on a roof, three times in a row; while one plays,
    while it draws, stopped in the middle, and on a page that lies frozen in the background. */
async function eyes(browser, url) {
  console.log('\n--- eyes'); const errors = [], page = await open(browser, { viewport: { width: 1440, height: 900 } }, errors, url, () => {
    window.dry = 0; const N = window.AudioWorkletNode; window.AudioWorkletNode = class extends N { constructor(...a) { super(...a); if (a[1] === 'godot-processor') { window.music = this; this.port.addEventListener('message', (e) => { if (e.data.cmd === 'dry') window.dry++; }); } } };
  }); await ready(page); page.setDefaultTimeout(30000); await wait(800);
  await page.evaluate(() => {
    const h = RemiPage.heard; window.heard = []; RemiPage.heard = (l) => { const w = JSON.parse(l); heard.push(w); h(l); };
    /* What the person has: the game, where he stands, coins, best run, what is kept, how loud it is, and that no question is left over. */
    window.mine = () => { const w = Remi.app.game(); return JSON.stringify({ now: { ...Remi.app.now(), way: 0 }, mode: w.mode, x: w.x, y: w.y, cx: w.cx, cy: w.cy, coins: w.coins, best: w.best, kept: Object.keys(localStorage).sort().map((k) => k + localStorage[k].replace(/"way":\[.*?\]\]\]*/g, '')), says: document.getElementById('says').textContent, music: music.context.state }); };
    window.see = async (o) => { heard.length = 0; let frames = 0, on = true, slow = 0, last = performance.now(); (function f() { const n = performance.now(); slow = Math.max(slow, n - last); last = n; frames++; if (on) requestAnimationFrame(f); })();
      const from = performance.now(), r = await Remi.eyes.look(o); on = false; const ms = performance.now() - from; window.seen = r;
      const strange = heard.filter((w) => !['look', 'try', 'now', 'want', 'ready'].includes(w.e) || w.e === 'now' && (w.mode || w.best !== undefined || w.coins !== undefined)).map((w) => w.e);
      return { ms: Math.round(ms), fps: Math.round(frames / ms * 1000), slow: Math.round(slow), strange, facts: r.facts, says: r.says, stopped: r.stopped, faults: Remi.eyes.faults(r, o && o.before), picture: r.picture, was: r.was }; };
  });
  const save = (name, p) => p && p.url && fs.writeFileSync(path.join(SHOTS, `eyes-${name}.${/jpeg/.test(p.url) ? 'jpg' : 'png'}`), Buffer.from(p.url.split(',')[1], 'base64'));
  const good = (p, wide) => page.evaluate(async ([url, w]) => { const i = new Image(); i.src = url; await i.decode(); const c = document.createElement('canvas'); c.width = 48; c.height = 27; const g = c.getContext('2d'); g.drawImage(i, 0, 0, 48, 27); const d = g.getImageData(0, 0, 48, 27).data.filter((_, k) => k % 4 < 3); return i.width === w && i.height === 270 && Math.max(...d) - Math.min(...d) > 40; }, [p.url, wide]);
  const starts = await page.evaluate(() => { const C = Remi.choices, G = Remi.all.games; /* in "hall" a foe beats whoever only stands there: nothing would stay as it was */ return { room: C.clean(Remi.all.starts.long.game), road: C.clean({ ...Object.values(G['endless-run'].starts)[0].game, kind: 'endless-run' }), roof: C.clean({ ...Object.values(G['run-shoot'].starts)[0].game, kind: 'run-shoot' }) }; });
  for (const [id, game] of Object.entries(starts)) {
    await page.evaluate((g) => { Remi.app.set(g); }, game); await wait(2500); await page.evaluate(() => Remi.game.send({ do: 'title' })); await wait(700);
    const change = await page.evaluate((id) => { const n = Remi.app.now(); return Remi.choices.change(n, id === 'road' ? { road: { foes: 90 }, hero: { second: 'sky' } } : { room: Remi.room.more(n.room, 'o', 3, n.kind), hero: { second: 'sky' } }); }, id);
    const before = await page.evaluate(() => mine()); await page.evaluate(() => { dry = 0; }); const all_ = [], took = [];
    for (let i = 0; i < 3; i++) { const a = await page.evaluate((i) => see(i ? { game: window.changed, before: window.first, wish: window.changed.road ? 'more foes' : 'more coins' } : {}).then((r) => { if (!i) window.first = seen; return r; }), i); if (!i) await page.evaluate((c) => { window.changed = c; }, change); all_.push(a); took.push(a.ms); }
    const [one, two, three] = all_, p = two.facts.play || {}, silent = await page.evaluate(() => Math.round(dry * 128 / music.context.sampleRate * 1000)); save(id + '-before', two.was); save(id + '-after', two.picture);
    check(await page.evaluate(() => mine()) === before, `${id}: looked three times, and all is as before: mode, place, coins, best run, settings, what is kept`); check(!all_.some((a) => a.strange.length), `${id}: the page heard nothing of the other room ${[...new Set(all_.flatMap((a) => a.strange))]}`);
    check(took.every((ms) => ms < 9000), `${id}: it took ${took.join(', ')} ms (${JSON.stringify(two.facts.ms)}), ${two.fps} pictures a second meanwhile, the longest wait ${Math.max(...all_.map((a) => a.slow))} ms`); check(silent < 60, `${id}: the music went on: silent for ${silent} ms`);
    check(await good(two.picture, 960) && two.picture.url.length < 400000 && await good(two.was, 960) && two.was.url !== two.picture.url, `${id}: before and after, ${two.picture.w} x ${two.picture.h}, ${two.picture.url.length} letters`); check(three.picture.url.length === two.picture.url.length || Math.abs(three.picture.url.length - two.picture.url.length) < 4000, `${id}: the same view again`);
    check(p.end === (id === 'road' ? 'far' : 'light') || p.alone, `${id}: the test player: ${JSON.stringify(p)}`); check(!one.faults.length && !two.faults.length, `${id}: no faults ${one.faults.concat(two.faults)}`); console.log('    ' + two.says.join('\n    '));
  }
  // --- a wall, and it is said
  await page.evaluate((g) => { Remi.app.set({ ...g, kind: 'side-action' }); }, starts.room); await wait(1500);
  const shut = await page.evaluate(async () => { const n = Remi.app.now(), b = await Remi.eyes.look({}), at = n.room.map((l, y) => (y > 0 && y < 22 ? l.slice(0, 40) + '#' + l.slice(41) : l)); return see({ game: Remi.choices.change(n, { room: at }), before: b }); });
  check(shut.faults.length === 1 && /can not be reached/.test(shut.faults[0]) && !shut.facts.play, 'a wall across the room is a fault: ' + shut.faults); save('wall', shut.picture);
  // --- while the room is drawn, in pause, while one plays
  for (const [what, on, off] of [['while one draws', () => Remi.game.send({ do: 'draw', on: true }), () => Remi.game.send({ do: 'draw', on: false })], ['in pause', () => Remi.game.send({ do: 'pause' }), () => Remi.game.send({ do: 'pause' })]]) {
    await page.evaluate(() => Remi.game.send({ do: 'play' })); await wait(400); await page.evaluate(on); await wait(500); const a = await page.evaluate(() => mine()), look_ = await page.evaluate(() => see({})); check(await page.evaluate(() => mine()) === a && look_.facts.play && look_.picture.url, `${what}: he looks, and it stays so`); await page.evaluate(off); await wait(400);
  }
  await page.locator('#play').click(); await wait(700); await page.keyboard.down('ArrowRight'); const from = await page.evaluate(() => Remi.app.game().x);
  const busy = await page.evaluate(() => { const n = Remi.app.now(); return see({ game: Remi.choices.change(n, { feel: { jump: 77 } }) }); }), to = await page.evaluate(() => [Remi.app.game().x, Remi.app.game().mode]); await page.keyboard.up('ArrowRight');
  check(to[0] > from + 40 && to[1] === 'play' && !busy.facts.play && busy.picture.url && busy.facts.things, `while one plays he runs on (${from} to ${to[0]}); there are a picture and facts, and no test player`); check(/No test player/.test(busy.says.join(' ')), 'and he says so');
  await page.locator('#leave').click().catch(() => {}); await wait(600);
  // --- stopped, again and again, and asked anew while he looks
  const quit = await page.evaluate(async () => { const out = [], n = Remi.app.now(); for (const ms of [0, 60, 130, 220, 400, 700]) { const l = Remi.eyes.look({ game: Remi.choices.change(n, { feel: { jump: 20 + Math.round(ms / 10) } }) }); await new Promise((r) => setTimeout(r, ms)); const t = performance.now(); l.stop(); const r = await l; out.push([r.stopped, Math.round(performance.now() - t)]); } return out; });
  check(quit.every((q) => q[0] && q[1] < 700), 'stopped at six moments, it ends at once: ' + quit.map((q) => q[1]) + ' ms'); const twice = await page.evaluate(async () => { const a = Remi.eyes.look({}), b = Remi.eyes.look({}); return [(await a).stopped, (await b).stopped, !!(await b).facts.play, !!(await b).picture.url]; }); check(twice.join() === 'true,false,true,true', 'two at once: the later one counts: ' + twice);
  // --- nobody looks at the page: all stands still, and goes on afterwards
  const cdp = await page.context().newCDPSession(page); await page.evaluate(() => { window.late = Remi.eyes.look({ game: Remi.choices.change(Remi.app.now(), { feel: { jump: 88 } }) }); }); await wait(250); await cdp.send('Page.setWebLifecycleState', { state: 'frozen' }); await wait(7000); await cdp.send('Page.setWebLifecycleState', { state: 'active' });
  const woke = await page.evaluate(() => late.then((r) => [r.stopped, !!r.picture.url, r.facts.play && r.facts.play.end])); check(woke[0] === false && woke[1] && woke[2] && woke[2] !== 'late', 'frozen for seven seconds in the middle, he finishes afterwards: ' + woke);
  await wait(500); check(await page.evaluate(() => { const w = Remi.app.game(); return w.mode === 'play' || w.mode === 'title'; }), 'and the game runs'); check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

/** The box "Build": somebody says a wish, the pretend helper answers, he looks at it, and the person keeps it or takes it back. First without Ghost Chat, then inside it. */
async function ask(browser, name, how, url) {
  console.log('\n--- ask, ' + name); const errors = [], phone = name === 'phone', tap = (l) => (phone ? l.tap() : l.click());
  let f = await open(browser, how, errors, url); f.setDefaultTimeout(20000); let page = f; await ready(f); await wait(600);
  const shot = (what) => page.screenshot({ path: path.join(SHOTS, `ask-${name}-${what}.png`) }), build = async () => { await tap(f.locator((phone ? '.tabs ' : '#nav ') + '[data-tool=build]')); await wait(200); }, at = () => f.evaluate(() => Remi.helper.state().at), game = () => f.evaluate(() => JSON.stringify({ ...Remi.app.now(), way: 0 }));
  const main = () => f.locator('#panel').getByRole('button', { name: 'Change it here', exact: true }), but = (n) => f.locator('#panel').getByRole('button', { name: n }), says = () => f.locator('#says').textContent(), note = () => f.locator('.note p').first().textContent(), card = () => f.waitForFunction(() => Remi.helper.state().at === 'card' && !(Remi.helper.state().card.picture || {}).waits, null, { timeout: 90000 }).then(() => wait(450)), box = () => f.waitForFunction(() => Remi.helper.state().at === 'box', null, { timeout: 90000 }).then(() => wait(450));
  const say = async (t) => { await f.locator('#asks').fill(t); await wait(80); await tap(main()); };
  const kept = () => f.evaluate(() => { const g = JSON.parse(localStorage['remi.games']), id = JSON.parse(localStorage['remi.now']); return JSON.stringify({ ...g[id].game, way: 0 }); }), under = async () => { const s = await f.evaluate(() => [...document.querySelectorAll('#panel button, #panel input, #panel summary')].filter((b) => b.offsetWidth && !b.closest('.tabs')).map((b) => [b.textContent.trim() || b.type, Math.round(b.getBoundingClientRect().height)]).filter((b) => b[1] < (matchMedia('(pointer: coarse)').matches ? 40 : 36))); return s; };
  // --- the page alone, without Ghost Chat
  await build(); let was = await game(); await f.locator('#asks').fill('a boss who throws bells'); await wait(80); check(await but(/Copy the order for/).count() === 1 && await main().count() === 0, 'alone: a big wish becomes the order, as before');
  await f.locator('#asks').fill('make it night'); await wait(80); check(await main().count() === 1 && /costs nothing/.test(await f.locator('#askHint').textContent()), 'alone: what he understands whole he does himself, and says that it costs nothing'); const from = Date.now(); await main().scrollIntoViewIfNeeded(); await tap(main()); await wait(60);
  check(await f.evaluate(() => Remi.app.now().world.time) === 'night' && await at() === 'card', `at once: ${Date.now() - from} ms`); await card(); await shot('alone-card'); check(await f.locator('.compare img').count() === 2 && await f.locator('.compare input').count() === 1, 'before and after, with a slider between them');
  await tap(but('Undo')); await wait(500); check(await game() === was && await f.locator('#asks').inputValue() === 'make it night', 'Undo: the game is as it was, the wish is still in the box'); await main().scrollIntoViewIfNeeded(); await tap(main()); await card(); await tap(but('Keep')); await wait(700); check(/night/.test(await kept()) && await f.locator('#asks').inputValue() === '', 'Keep: it lies on the shelf, and the box is empty');
  if (!phone) {                                                            // the same game in a second tab while the card waits
    await f.locator('#asks').fill('make it evening'); await wait(80); await main().click(); await card(); await wait(700); const b = await page.context().newPage(); await b.goto(url); await ready(b); await wait(500); check(await b.evaluate(() => Remi.app.now().world.time) === 'night', 'a second tab opens the game that was kept, not the one on the card'); await b.evaluate(() => Remi.app.set({ hero: { main: 'rose' } })); await wait(900); await b.close(); await page.bringToFront(); await wait(900);
    check(await f.evaluate(() => { const g = Remi.app.now(); return g.hero.main + g.world.time; }) === 'roseevening' && await at() === 'card' && /another tab/.test(await says()), 'what the other tab changed lies under the card, and he says so: ' + await says()); await but('Undo').click(); await wait(900); check(/"rose"/.test(await kept()) && /"night"/.test(await kept()), 'Undo takes back his change alone');
  }
  await page.context().close();
  // --- inside Ghost Chat, which offers changes
  page = await open(browser, how, errors, url + 'ghost-chat?change'); page.setDefaultTimeout(20000); const inside = async () => { f = page.frames()[1]; await f.waitForFunction(() => window.Remi && Remi.app && Remi.game.running() && !document.body.classList.contains('loading'), null, { timeout: 120000 }); await wait(500); }; await inside();
  const asks = () => page.evaluate(() => asks.map((a) => ({ ...a, picture: a.picture.length, ask: a.ask.length }))), many = async () => (await asks()).length, forget = () => page.evaluate(() => { asks.length = stops.length = got.length = 0; });
  await build(); check(/^About 60 credits a try\. Most wishes need one, towers and bridges need two, and never more than three\.$/.test(await f.locator('#askHint').textContent()), 'the price stands there before the first tap'); check(await f.evaluate(() => { const a = document.getElementById('askHint').getBoundingClientRect(), b = document.getElementById('changeIt').getBoundingClientRect(); return a.bottom <= b.top; }), 'and above the button: nobody comes to it without having seen it'); check(await main().count() === 1 && !await but('Build with').first().isVisible(), 'one box, one button'); await shot('box');
  const side = () => f.evaluate(() => document.documentElement.scrollWidth <= innerWidth); check(await side() && !(await under()).length, 'nothing hangs over the side, every button is large enough ' + JSON.stringify(await under()));
  await say('jump higher, more coins'); await card(); check(await many() === 0 && /cost nothing/.test(await f.locator('.helps h3').first().textContent()), 'a free wish: nobody was asked'); was = await kept(); check(!/"jump":70/.test(was), 'and it is not on the shelf before Keep'); await tap(f.locator('#undo')); await wait(500); check(await at() === 'box' && await f.evaluate(() => Remi.app.now().feel.jump) === 50, 'the Undo above the game takes it back too, and the card is gone');
  // --- a small wish: asked once, and the game goes on meanwhile
  was = await game(); await page.evaluate(() => { hold = true; }); await say('make it darker but not night'); await f.waitForFunction(() => Remi.helper.state().at === 'work'); await main().click({ timeout: 300 }).catch(() => {}); await page.waitForFunction(() => asks.length > 0, null, { timeout: 60000 }); await wait(200); await shot('work');
  const onPicture = (what) => f.evaluate((q) => { const p = document.getElementById('panel').getBoundingClientRect(), c = document.querySelector('.composerWrap').getBoundingClientRect(), k = document.querySelector(q).getBoundingClientRect(); return k.top >= p.top && k.bottom <= (innerWidth > 900 ? p.bottom : Math.min(p.bottom, c.height ? c.top : 1e9)) + 1; }, what); check(await onPicture('.stopIt button'), 'Stop is on the picture without scrolling');
  let place = await but('Stop').boundingBox(); await page.evaluate(() => { pace = 500; let_(); }); await f.waitForFunction(() => document.querySelector('.soFar') && /evening/i.test(document.querySelector('.soFar').textContent), null, { timeout: 20000 }); const there = await but('Stop').boundingBox(); check(there.y === place.y && there.x === place.x, 'words come in, and nothing jumps'); check(await game() === was, 'the game is as it was while he works'); await page.evaluate(() => { pace = 120; });
  await card(); let a = await asks(); check(a.length === 1 && a[0].try === 1 && a[0].picture > 5000 && a[0].ask < 24000 && a[0].agent === 'gamer', 'asked once, with a picture: ' + JSON.stringify(a.map((x) => [x.try, x.picture, x.ask]))); check(await f.evaluate(() => Remi.app.now().world.time) === 'evening' && /58 credits/.test(await f.locator('.cost').textContent()) && /evening/i.test(await f.locator('.changes').textContent()), 'the game runs with it; what changed and what it cost stand there'); await shot('card');
  check(await side() && !(await under()).length, 'the card: nothing over the side, every button large enough ' + JSON.stringify(await under())); check(await onPicture('.choose button'), 'Keep and Undo are on the picture without scrolling');
  await f.locator('.compare input').fill('100'); check(await f.evaluate(() => getComputedStyle(document.querySelector('.compare')).getPropertyValue('--cut')) === '100%', 'the slider moves the line'); await f.evaluate(() => { document.documentElement.dataset.theme = 'dark'; }); await f.locator('.compare input').fill('35'); await wait(200); await shot('card-dark'); await f.evaluate(() => { document.documentElement.dataset.theme = 'light'; });
  if (!phone) { await tap(f.locator('#play')); await wait(700); check(await f.evaluate(() => Remi.app.game().mode) === 'play' && await f.evaluate(() => Remi.app.now().world.time) === 'evening', 'Play plays it, before it is kept'); await shot('play'); await f.locator('#leave').click(); await wait(500); }
  check(await kept() === was, 'not kept yet: the shelf has the game from before'); await page.reload(); await inside(); check(await game() === was && /never kept/.test(await says()), 'loaded again before Keep: the game from before, and he says so: ' + await says()); await tap(f.locator('#bubbleActs').getByRole('button', { name: 'Put it in' })); await wait(700); check(await f.evaluate(() => Remi.app.now().world.time) === 'evening' && /"evening"/.test(await kept()), 'and one tap puts it in, for it was paid for');
  // --- mended, and never mended
  await forget(); await build(); was = await game(); await say('build a high wall before the light'); await f.waitForFunction(() => Remi.helper.state().at === 'work' && Remi.helper.state().work.step === 'mend', null, { timeout: 60000 }); await shot('mend'); check(await game() === was, 'the first answer shuts the light in: nobody gets to see that'); await card(); a = await asks();
  check(a.length === 2 && a[0].of === a[1].of && a[1].try === 2 && await f.evaluate(() => !!Remi.way.find(Remi.app.now().room, Remi.choices.numbers(Remi.app.now().feel), Remi.all.body).way), 'mended at the second try, the light can be reached'); check(/116 credits for 2 tries/.test(await f.locator('.cost').textContent()), 'both tries stand in the price'); await shot('mended'); await tap(but('Undo')); await wait(500); check(await game() === was, 'Undo takes both tries back in one step');
  await forget(); await say('build a wall that nobody can pass'); await box(); check(await many() === 3 && await game() === was && /stays as it was.*can not be reached.*174 credits/.test(await note()) && await f.locator('#asks').inputValue() === 'build a wall that nobody can pass', 'three tries and still broken: nothing has changed, and he says it: ' + await note()); check(await but('Build with Ghost Gamer').first().isVisible(), 'and offers Ghost Code'); await shot('broken');
  // --- big, and big and small in one
  await page.evaluate(() => { signedIn = true; }); await forget(); await say('A boss at the end'); await box(); check(await many() === 0 && /bigger thing/.test(await note()), 'a big wish costs no question'); await shot('big'); await tap(but('Build with Ghost Gamer').first()); await wait(500); let order = await page.evaluate(() => got); check(order.length === 1 && /A boss at the end/.test(order[0].order), 'one tap, and the order lies in Ghost Code');
  await forget(); await say('make it spooky, with a ghost that follows me'); await card(); check(await f.evaluate(() => Remi.app.now().world.time) === 'night' && /ghost that follows/.test(await f.locator('.note').textContent()), 'both in one: the small part is done, the big one stands there'); await shot('mixed'); await but('Keep, and build the rest').scrollIntoViewIfNeeded(); await tap(but('Keep, and build the rest')); await wait(900); order = await page.evaluate(() => got);
  check(order.length === 1 && /- a ghost that follows the hero/.test(order[0].order) && /"time": "night"/.test(order[0].order) && await at() === 'box' && /"night"/.test(await kept()), 'one tap keeps it and hands the rest over, with the new game in it');
  // --- stopped, not signed in, no credits
  await forget(); await build(); await f.locator('#asks').fill(''); was = await game(); await page.evaluate(() => { hold = true; }); await say('build a tower in the middel'); await page.waitForFunction(() => asks.length === 1, null, { timeout: 60000 }); await wait(400); await tap(but('Stop')); await wait(200); check(await page.evaluate(() => stops.length === 1 && stops[0] === asks[0].id) && /^Stopped/.test(await note()), 'Stop: Ghost Chat is told, and he says so'); await page.evaluate(() => let_()); await wait(900); check(await game() === was && await at() === 'box', 'an answer that comes afterwards changes nothing');
  for (const [error, words] of [['sign_in', /Sign in first/], ['credits', /not enough credits/], ['busy', /still being worked on/]]) { await say('error: ' + error); await box(); check(words.test(await note()) && await f.locator('#asks').inputValue() === 'error: ' + error && await game() === was, `${error}: ${await note()}`); } await shot('credits');
  // --- loaded again in the middle; another game in the middle
  await page.evaluate(() => { hold = true; asks.length = 0; }); await say('build a tower in the middel'); await page.waitForFunction(() => asks.length === 1, null, { timeout: 60000 }); await wait(300); await page.reload(); await inside(); check(await game() === was && /still in the box/.test(await says()), 'loaded again in the middle: nothing has changed, and he says so: ' + await says()); await build(); check(await f.locator('#asks').inputValue() === 'build a tower in the middel', 'the wish is still in the box');
  await page.evaluate(() => { hold = true; }); await tap(main()); await page.waitForFunction(() => asks.length === 1, null, { timeout: 60000 }); if (phone) { await tap(f.locator('#menu')); await wait(400); } await tap(f.locator('#new')); await wait(500); check(await f.evaluate(() => !Remi.helper.working()) && await page.evaluate(() => stops.length === 1), 'a new game in the middle: he stops'); await page.evaluate(() => let_()); await wait(700); check(await at() === 'box' && await f.evaluate(() => Remi.app.now().room[18][29]) !== '#', 'and the answer lands nowhere');
  // --- somebody draws meanwhile
  await forget(); await build(); await page.evaluate(() => { hold = true; }); await say('build a tower in the middel'); await page.waitForFunction(() => asks.length === 1, null, { timeout: 60000 }); await tap(f.locator((phone ? '.tabs ' : '#nav ') + '[data-tool=room]')); await wait(500); const g = await f.locator('#grid').boundingBox(), px = [g.x + g.width * 0.55, g.y + g.height * 0.35]; if (phone) await page.touchscreen.tap(...px); else { await page.mouse.move(...px); await page.mouse.down(); await page.mouse.move(px[0] + 60, px[1], { steps: 3 }); await page.mouse.up(); } await wait(400); const mine = await f.evaluate(() => Remi.app.now().room); await page.evaluate(() => let_());
  await card(); let r = await f.evaluate(() => Remi.app.now().room); const own = []; mine.forEach((l, y) => [...l].forEach((c, x) => { if (c !== r[y][x]) own.push([x, y]); })); check(await many() === 2 && r[18][29] === '#' && own.length > 0 && own.every(([x, y]) => x >= 28 && x <= 30 && y >= 18 && y <= 21), 'drawn meanwhile: both are in the room, and only the tower is new'); check(/Keep it, or take it back/.test(await says()), 'he calls, for somebody is in another tool: ' + await says()); await tap(f.locator('#bubbleActs').getByRole('button', { name: 'Look' })); await wait(500); await shot('tower');
  await tap(but('Undo')); await wait(600); r = await f.evaluate(() => Remi.app.now().room); check(JSON.stringify(r) === JSON.stringify(mine), 'Undo takes his tower and leaves what the person drew');
  // --- by keyboard alone, and no motion where nobody wants it
  if (!phone) {
    const focus = () => f.evaluate(() => document.activeElement.textContent.trim().slice(0, 40) || document.activeElement.id); await f.locator('#asks').focus(); await f.locator('#asks').fill('make him run alot faster'); await page.keyboard.press('Control+Enter'); await card(); check(/^Done, and it cost nothing/.test(await focus()), 'by keyboard: the focus is on the card: ' + await focus()); await page.keyboard.press('Tab'); if (await f.locator('.compare input').count()) { await page.keyboard.press('ArrowRight'); await page.keyboard.press('Tab'); } check(await focus() === 'Keep', 'then Keep'); await page.keyboard.press('Tab'); check(await focus() === 'Undo', 'then Undo'); await page.keyboard.press('Enter'); await wait(500); check(await at() === 'box' && await f.evaluate(() => Remi.app.now().feel.speed) === 50 && await f.evaluate(() => document.activeElement.id) === 'panel', 'and Enter takes it back, and the focus stays in the panel');
    await f.locator('#calm').click(); await page.evaluate(() => { hold = true; asks.length = 0; }); await say('build a tower in the middel'); await wait(300); check(await f.evaluate(() => getComputedStyle(document.querySelector('.doing .now i')).animationName) === 'none' && await f.evaluate(() => document.querySelector('#tool-build > .sr').textContent.length > 5 && !document.querySelector('.soFar').closest('[role=status], [aria-live]')), 'less motion: nothing pulses; a screen reader hears each step, and not every word'); await tap(but('Stop')); await wait(400); await tap(but('Stop')).catch(() => {}); await page.evaluate(() => { held.length = 0; hold = false; });
    await page.evaluate(() => frames[0].postMessage({ type: 'ghostchat:remi', agents: ['gamer'] }, '*')); await wait(300); check(await main().count() === 0 && await but('Build with Ghost Gamer').count() === 1, 'the offer is taken back: the box is as it was without it');
    await page.evaluate(() => frames[0].postMessage({ type: 'ghostchat:remi', agents: [], change: offer }, '*')); await wait(300); check(await main().count() === 1 && await f.locator('.pick[data-agent]').count() === 0, 'and changes without builders work too');
  }
  check(!errors.length, 'no error in the console ' + errors.slice(0, 4).join(' | ')); await page.context().close();
}

(async () => {
  fs.mkdirSync(SHOTS, { recursive: true }); await new Promise((r) => server.listen(0, '127.0.0.1', r)); const url = `http://127.0.0.1:${server.address().port}/`;
  const browser = await chromium.launch({ channel: process.env.CHROME ? undefined : 'chrome', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] }).catch(() => chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }));
  try {
    let made = null;
    if (!ONLY || ONLY === 'desk') made = await person(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || ONLY === 'phone') await person(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || /^moves(-desk)?$/.test(ONLY)) await puppet(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^moves(-phone)?$/.test(ONLY)) await puppet(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || /^friend(-desk)?$/.test(ONLY)) await friend(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^friend(-phone)?$/.test(ONLY)) await friend(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || /^project(-desk)?$/.test(ONLY)) await godotProject(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^project(-phone)?$/.test(ONLY)) await godotProject(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || /^shelf(-desk)?$/.test(ONLY)) await shelf(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^shelf(-phone)?$/.test(ONLY)) await shelf(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || ONLY === 'odd') { await oddDesk(browser, url); await oddPhone(browser, url); }
    if (made) { await outOfTheZip(browser, made.zipFile, made.n); await badDay(browser, url); }
    if (!ONLY || ONLY === 'sound') await sound(browser, url);
    if (!ONLY || ONLY === 'picture') await pictures(browser, url);
    if (!ONLY || /^kinds(-desk)?$/.test(ONLY)) await kinds(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^kinds(-phone)?$/.test(ONLY)) await kinds(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || /^roofs(-desk)?$/.test(ONLY)) await roofs(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^roofs(-phone)?$/.test(ONLY)) await roofs(browser, 'phone', { viewport: { width: 360, height: 740 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || /^roofs(-side)?$/.test(ONLY)) await roofs(browser, 'side', { viewport: { width: 740, height: 360 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
    if (!ONLY || ONLY === 'inside') await inGhostChat(browser, url);
    for (const [w, h] of [[320, 523], [360, 515], [375, 508], [375, 485], [375, 602], [390, 619], [430, 694]]) if (!ONLY || ONLY === 'small' || ONLY === `small-${h}`) await small(browser, url, w, h);
    if (!ONLY || ONLY === 'small' || ONLY === 'nobody') await nobody(browser, url);
    if (!ONLY || ONLY === 'keyboard') { await keyboard(browser, url, 412, 874, 422); await keyboard(browser, url, 360, 640, 330); for (const left of [480, 500, 540, 580]) await keyboard(browser, url, 412, 800, left); }
    if (!ONLY || ONLY === 'tabs') await tabs(browser, url);
    if (!ONLY || ONLY === 'named') await named(browser, url);
    if (!ONLY || ONLY === 'thumbs') await thumbs(browser, url);
    if (!ONLY || ONLY === 'eyes') await eyes(browser, url);
    if (!ONLY || /^ask(-desk)?$/.test(ONLY)) await ask(browser, 'desk', { viewport: { width: 1440, height: 900 } }, url);
    if (!ONLY || /^ask(-phone)?$/.test(ONLY)) await ask(browser, 'phone', { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }, url);
  } catch (e) { check(false, String(e.stack || e).slice(0, 900)); }
  await browser.close(); server.close(); console.log(red ? `RED: ${red}` : 'GREEN'); process.exit(red ? 1 : 0);
})();
