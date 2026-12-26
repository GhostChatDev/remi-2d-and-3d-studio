'use strict';
// node --test web/room3d/tests/*.test.js        what the numbers of the 3D test mean
const test = require('node:test'), assert = require('assert'), M = require('../page/measure.js');
const steady = (fps, seconds = 30) => Array(Math.round(fps * seconds)).fill(1000 / fps);
const is = (gaps) => M.sum(gaps).verdict;

test('steady pictures: 60 and 120 are good, 40 is so-so, 20 is too slow', () => {
  assert.deepStrictEqual([120, 90, 60, 56, 50, 40, 30, 20, 5].map((n) => is(steady(n))), ['good', 'good', 'good', 'good', 'so-so', 'so-so', 'so-so', 'too slow', 'too slow']);
  assert.strictEqual(Math.round(M.sum(steady(60)).fps), 60);
});
test('one long wait is told, but does not make a smooth phone a bad one; many do', () => {
  const once = steady(60); once[900] = 400;
  assert.strictEqual(is(once), 'good'); assert.strictEqual(M.sum(once).worst, 400);
  const often = steady(60).map((g, i) => (i % 50 ? g : 90));               // a hitch almost every second
  assert.ok(M.sum(often).fps > 50); assert.strictEqual(is(often), 'so-so');
  assert.strictEqual(is(steady(60).map((g, i) => (i % 50 ? g : 200))), 'too slow');
});
test('freezes count by their time, so a quick screen does not hide them', () => {
  const frozen = (fps, many, ms) => [...steady(fps, 30 - many * ms / 1000), ...Array(many).fill(ms)];
  for (const [fps, many, ms] of [[120, 20, 600], [90, 20, 600], [60, 14, 300], [60, 1, 4500], [120, 1, 1600]]) assert.strictEqual(is(frozen(fps, many, ms)), 'too slow', `${fps} with ${many} of ${ms}`);
  assert.strictEqual(is(frozen(120, 1, 900)), 'so-so'); assert.strictEqual(is(frozen(120, 2, 200)), 'good');
});
test('evenly 30 is called what it mostly is: the battery saver', () => {
  const more = { mb: 8.3, load: 2100, first: 900, start: 60, draws: 22, tris: 56860, screen: '1080 x 2000', chip: 'X' };
  assert.match(M.card(M.sum(steady(30)), more).hint, /battery/);
  assert.strictEqual(M.card(M.sum(steady(60)), more).hint, '');
  assert.strictEqual(M.card(M.sum(steady(30).map((g, i) => (i % 2 ? 16 : 50.6))), more).hint, '', 'uneven 30 is a slow phone');
});
test('the card says it in plain words, and the copied text says the same', () => {
  const c = M.card(M.sum(steady(60)), { mb: 8.3, load: 2100, first: 900, start: 400, light: true, draws: 22, tris: 56860, screen: '1080 x 2000', chip: '' }), said = M.text(c);
  for (const part of ['3D test: Good, but only the light version', 'Pictures a second: 60', 'Loading 8.3 MB took 2.1 seconds, then 0.90 more', 'stood still once for 0.40 seconds', 'light version · 1080 x 2000 · 22 draw calls · 56,860 triangles']) assert.ok(said.includes(part), part + '\n' + said);
  assert.strictEqual(M.sum([]), null);
  assert.match(c.says, /without shadows/); assert.match(c.note, /warm phone/);
});
test('the sum of the little script in the page stands in its policy', () => {
  const page = require('fs').readFileSync(require('path').join(__dirname, '../page/index.html'), 'utf8'), inside = /<script>(.*?)<\/script>/s.exec(page)[1];
  assert.ok(page.includes(`'sha256-${require('crypto').createHash('sha256').update(inside).digest('base64')}'`));
});
