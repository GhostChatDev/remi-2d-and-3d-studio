/* The first page with our games (tools/games.js, games.json): node --test web/remi/tests/games.test.js */
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), os = require('os'), path = require('path'), vm = require('vm');
const G = require('../tools/games.js'), STUDIO = path.resolve(__dirname, '../../..');

test('every entry is a whole card, and no two have one name or one address', () => {
  const games = G.list();
  assert.ok(games.length >= 16, String(games.length));
  for (const key of ['id', 'title', 'play']) assert.strictEqual(new Set(games.map((g) => g[key])).size, games.length, key);
  for (const g of games) { assert.match(g.id, /^[a-z0-9-]+$/, g.title); assert.ok(g.line.length > 20 && g.line.length < 200, g.title + ': one line'); assert.ok(fs.statSync(g.picture).size < 300e3, g.title + ': a small picture'); }
});

test('every arcade game is on the first page, and every Godot or web game it names is there', () => {
  const games = G.list();
  for (const folder of fs.readdirSync(path.join(STUDIO, 'proof/arcade/games'))) assert.ok(games.some((g) => g.arcade === folder), folder + ' has no entry in games.json');
  for (const g of games) {
    if (g.godot) assert.ok(fs.existsSync(path.join(STUDIO, g.godot, 'project.godot')), g.title);
    if (g.copy) assert.ok(fs.existsSync(path.join(STUDIO, g.copy, 'index.html')), g.title);
  }
});

test('the page has each game with its picture, name, line and Play, and the ways to the studio', () => {
  const games = G.list(), page = G.first(games);
  for (const g of games) for (const part of [`src="games/${g.id}.jpg"`, `<h2>${g.title}</h2>`, `href="${g.play}">Play<`]) assert.ok(page.includes(part), `${g.title}: ${part}`);
  for (const way of ['studio.html', 'templates/', 'light/']) assert.ok(page.includes(`href="${way}"`), way);
  assert.doesNotMatch(page, /\u2014|\u2013/);
});

/** What the first page does before anything is painted: where it sends a visitor. */
function sends(from) {
  let went = null;
  const window = { matchMedia: () => ({ matches: !!from.app }) };
  window.parent = from.framed ? {} : window;
  vm.runInNewContext(G.TO_STUDIO, { window, matchMedia: window.matchMedia, document: { referrer: from.referrer || '' }, location: { hash: from.hash || '', search: from.search || '', replace: (to) => { went = to; } } });
  return went;
}

test('old links still open the studio: a game in the link, Ghost Chat, ?fresh and the installed app', () => {
  assert.strictEqual(sends({}), null, 'a plain visit sees the games');
  assert.strictEqual(sends({ hash: '#game=1abc' }), 'studio.html#game=1abc');
  assert.strictEqual(sends({ framed: true }), 'studio.html');
  assert.strictEqual(sends({ framed: true, search: '?change', hash: '#game=1x' }), 'studio.html?change#game=1x');
  assert.strictEqual(sends({ search: '?fresh' }), 'studio.html?fresh');
  assert.strictEqual(sends({ app: true }), 'studio.html');
  assert.strictEqual(sends({ app: true, referrer: 'https://remi.ghostchat.tech/studio.html' }), null, 'from inside the app, its own way to the games works');
});

test('laid into a built page: the studio moves to studio.html, and what led to it leads there', () => {
  const page = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-first-')), from = path.join(__dirname, '../page');
  fs.mkdirSync(path.join(page, 'connect'));
  for (const f of ['index.html', '3d.html', 'manifest.webmanifest', 'connect/index.html']) fs.copyFileSync(path.join(from, f), path.join(page, f));
  G.lay(page);
  const read = (f) => fs.readFileSync(path.join(page, f), 'utf8');
  assert.ok(read('index.html').includes('Play our games')); assert.ok(read('studio.html').includes('id="canvas"') && read('studio.html').includes('href="./"><svg data-icon="play">'));
  assert.ok(read('3d.html').includes('href="studio.html"')); assert.ok(read('connect/index.html').includes('href="../studio.html">Open Remi Game Studio')); assert.strictEqual(JSON.parse(read('manifest.webmanifest')).start_url, './studio.html');
  for (const g of G.list()) assert.ok(fs.existsSync(path.join(page, 'games', g.id + '.jpg')), g.id);
  fs.rmSync(page, { recursive: true, force: true });
});

test('remi.ghostchat.tech/light is the connect page under the name Remi Studio Light, with the same line', () => {
  const connect = fs.readFileSync(path.join(__dirname, '../page/connect/index.html'), 'utf8'), page = G.light(connect);
  assert.ok(page.includes('<h1>Remi Studio Light</h1>') && page.includes('<title>Remi Studio Light'));
  assert.ok(page.includes('curl -fsSL https://remi.ghostchat.tech/connect.js | node - claude-code') && page.includes('github.com/GhostChatDev/remi-studio-light'));
  // It lies one folder down, as /connect does: every file of its own is named from there, so the copy finds them all.
  for (const [, to] of page.matchAll(/(?:src|href|poster)="([^"]+)"/g)) assert.ok(/^(\.\.\/|https:\/\/|#)/.test(to), to);
  assert.throws(() => G.light('<html></html>'), /has no/);
});
