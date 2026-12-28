/* The page "Connect Remi to your AI" (page/connect): its lines are the ones that tools/connect.js understands, and nothing on it is missing. */
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path');
const P = require('../page/connect/connect-page.js'), C = require('../../../tools/connect.js'), DIR = path.join(__dirname, '../page/connect'), html = fs.readFileSync(path.join(DIR, 'index.html'), 'utf8');

test('the same apps, names and words about what comes after', () => {
  const apps = C.appsFor('linux', '/home/z', {}); assert.deepStrictEqual(Object.keys(P.APPS).sort(), Object.keys(apps).sort());
  for (const id of Object.keys(apps)) assert.deepStrictEqual(P.APPS[id], [apps[id].title, apps[id].after], id);
});
test('the lines are those at the head of connect.js, and one stands there without scripts too', () => {
  const head = fs.readFileSync(path.join(__dirname, '../../../tools/connect.js'), 'utf8').slice(0, 900); for (const s of Object.keys(P.SYSTEMS)) assert.ok(head.includes(P.line('claude-code', s)), s);
  assert.ok(html.includes(`<code id="command">${P.line('claude-code', 'mac')}</code>`));
});
test('every file it names is there, words are plain, and only two places outside are linked', () => {
  for (const m of html.matchAll(/(?:src|href|poster)="([^"#]+)"/g)) if (/^https:/.test(m[1])) assert.match(m[1], /^https:\/\/(nodejs\.org|github\.com\/GhostChatDev\/remi-2d-and-3d-studio)$/); else if (!['../', '../connect.js'].includes(m[1])) assert.ok(fs.existsSync(path.join(DIR, m[1])), m[1]);
  assert.doesNotMatch(html, /\u2014|\u2013|<script(?! src)/); assert.ok(fs.statSync(path.join(DIR, 'film.mp4')).size < 2.5e6); assert.strictEqual((html.match(/<li><b>/g) || []).length, 10);
});
test('its files are found at /connect and at /connect/', () => {
  const at = (from) => [...html.matchAll(/(?:src|href|poster)="([^"#]+)"/g)].map((m) => new URL(m[1], 'https://remi.ghostchat.tech' + from).href);
  assert.deepStrictEqual(at('/connect'), at('/connect/')); assert.ok(at('/connect').includes('https://remi.ghostchat.tech/connect/connect.css'));
});
