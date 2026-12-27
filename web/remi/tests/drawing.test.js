// A drawing becomes a thing of the game (page/drawing.js), and what a game may hold of them (page/choices.js).   node --test web/remi/tests/drawing.test.js
'use strict';
const test = require('node:test'), assert = require('node:assert/strict'), C = require('../page/choices.js'); globalThis.Remi.all = C.all;
const D = require('../page/drawing.js'), link = require('../page/link.js'), exact = require('../page/exact.js');
/** A picture of w x h px on this ground; draw(x, y) gives [r, g, b, a] or nothing. */
function picture(w, h, ground, draw) {
  const data = new Uint8ClampedArray(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) data.set(draw(x, y) || ground, (y * w + x) * 4);
  return { width: w, height: h, data };
}
const ball = (x, y) => (x - 300) ** 2 + (y - 250) ** 2 < 150 ** 2 && ((x - 260) ** 2 + (y - 210) ** 2 < 40 ** 2 ? [255, 255, 255, 255] : [210, 40, 60, 255]);

test('paper goes, white in the middle stays, a line comes round it', () => {
  const t = D.make(picture(800, 600, [255, 255, 255, 255], ball), 48), all = t.rows.join('');
  assert.equal(t.rows.length, 50); assert.equal(t.rows[0].length, 50); assert.equal(t.rows[0][0], '.'); assert.equal(t.colours[+t.rows[0][25]], '10142a');
  assert.ok(t.colours.includes('ffffff') && t.colours.includes('d2283c'), t.colours.join()); assert.ok(all.split('.').length > 400);
  assert.deepEqual(D.make(picture(800, 600, [0, 0, 0, 0], ball), 48).rows.map((r) => r.replace(/[^.]/g, 'x')), t.rows.map((r) => r.replace(/[^.]/g, 'x')), 'on glass it is the same');
});
test('whatever comes, it fits into a game as it is', () => {
  let s = 7; const rnd = () => (s = s * 16807 % 2147483647) / 2147483647;
  for (const [w, h, f] of [[1024, 40, () => [rnd() * 255, rnd() * 255, rnd() * 255, 255]], [30, 1000, () => [rnd() * 255, 90, 0, 255]], [1, 9, (x, y) => (y < 6 ? [9, 9, 9, 255] : null)], [256, 256, (x, y) => [x, y, 128, 255]]]) for (const high of [30, 48, 62]) {
    const t = D.make(picture(w, h, [0, 0, 0, 0], f), high); assert.ok(t, w + 'x' + h);
    const game = C.change(C.first(), { things: [{ ...t, x: 5, y: 21 }] }); assert.equal(game.things.length, 1, `${w}x${h}: ${t.rows.length} rows, ${t.colours.length} colours`); assert.deepEqual(game.things[0].rows, t.rows);
  }
  assert.equal(D.make(picture(50, 50, [255, 255, 255, 255], () => null), 48), null, 'an empty sheet'); assert.equal(D.make(picture(50, 50, [0, 0, 0, 0], () => null), 48), null); assert.equal(D.make(null, 48), null); assert.equal(D.make({ width: 5000, height: 2, data: [] }, 48), null);
  const p = picture(300, 200, [0, 0, 0, 0], (x, y) => [x % 256, y, (x * y) % 256, 255]); assert.deepEqual(D.make(p, 48), D.make(p, 48), 'the same twice');
});
test('a game holds six of them, whole ones; Undo, link and an older Remi', async () => {
  const good = { name: 'My  Lamp!!', x: 9, y: 21, colours: ['10142a', 'ffd15c'], rows: ['.00.', '0110'] };
  const g = C.clean({ things: [good, { ...good, rows: ['.00.', '0120'] }, { ...good, rows: ['.0', '011'] }, { ...good, colours: ['red', 'ffd15c'] }, { ...good, x: 900, y: -4, name: 5 }, null, ...Array(9).fill(good)] });
  assert.equal(g.things.length, 6); assert.equal(g.things[0].name, 'My Lamp'); assert.deepEqual([g.things[1].x, g.things[1].y, g.things[1].name], [58, 1, 'Thing']); assert.equal(g.remi, 6);
  assert.equal(C.first().things, undefined); assert.equal(C.first().remi, 1, 'a game without one stays the same text as ever'); assert.equal(C.clean({ kind: 'duel', things: [good] }).things, undefined);
  assert.deepEqual((await link.unpack(await link.pack(g))).things, g.things); assert.match(exact.receipt(C.first(), g), /^Drawing: /); assert.equal(C.change(g, { things: [] }).things, undefined);
  assert.deepEqual(C.change(g, { name: 'Other' }).things, g.things, 'other changes leave them');
});
test('it stands on the ground beside the hero, never in a wall, never on another one', () => {
  for (const kind of ['side-action', 'run-shoot', 'castle']) {
    let g = C.change(C.first(), { kind }); const seen = [];
    for (let i = 0; i < 6; i++) { const it = { colours: ['ffffff'], rows: ['0'.repeat(10 + i * 9)] }, at = D.beside(g, it); assert.ok(at, kind + i); assert.ok('#-'.includes(g.room[at.y + 1][at.x])); assert.ok(!'#-^'.includes(g.room[at.y][at.x])); seen.forEach(([x, y, w]) => assert.ok(y !== at.y || Math.abs(x - at.x) * 24 >= (w + 10 + i * 9) / 2)); seen.push([at.x, at.y, 10 + i * 9]); g = C.change(g, { things: (g.things || []).concat({ ...it, ...at }) }); }
  }
});
