/* Kinds of game: a remi.json of the first kind stays the text it always was, one of another kind carries a number that an older page leaves alone. */
'use strict';
const test = require('node:test'), assert = require('node:assert');
const C = require('../page/choices.js'), L = require('../page/link.js'), shelf = require('../page/shelf.js'), wish = require('../page/wish.js'), X = require('../page/exact.js'), all = C.all;
const run = C.change(C.first(), { kind: 'endless-run' });
const store = () => { const m = {}; return { getItem: (k) => (k in m ? m[k] : null), setItem: (k, v) => { m[k] = String(v); }, removeItem: (k) => { delete m[k]; }, get length() { return Object.keys(m).length; } }; };

test('a game of the first kind has no word more than before', () => {
  const g = C.first(); assert.strictEqual(g.remi, 1); assert.ok(!('kind' in g) && !('road' in g));
  assert.deepStrictEqual(Object.keys(g), ['remi', 'name', 'hero', 'world', 'room', 'feel', 'sound', 'noises', 'moves', 'way']);
});
test('another kind and back: the room, hero and name stay', () => {
  assert.strictEqual(run.remi, 2); assert.strictEqual(run.kind, 'endless-run'); assert.strictEqual(Object.keys(run.road).length, 5);
  assert.deepStrictEqual(run.room, C.first().room); assert.deepStrictEqual(C.change(run, { kind: 'side-action' }), C.first());
  assert.strictEqual(C.change(run, { road: { foes: 900 } }).road.foes, 100); assert.ok(!C.change(C.first(), { road: { foes: 3 } }).road);
});
test('a kind that nobody knows is not broken but refused', () => {
  assert.throws(() => C.read(JSON.stringify({ remi: 2, kind: 'moon' })), /newer/); assert.throws(() => C.read('{"remi":1,"kind":"constructor"}'), /newer/);
  const box = store(), t = { at: 5, game: { remi: 2, name: 'From Tomorrow', kind: 'moon', x: 1 } }; box.setItem('remi.games', JSON.stringify({ a: t }));
  const s = shelf(box); assert.ok(s.strange('a') && !s.at('a')); s.put('b', run, [], [], []); assert.deepStrictEqual(JSON.parse(box.getItem('remi.games')).a, t);
});
test('link and file bring the same run', async () => {
  const g = C.change(run, { road: { boxes: 80 }, name: 'Far Lamps' }); assert.deepStrictEqual(await L.unpack(await L.pack(g)), g);
  const torn = []; assert.deepStrictEqual(C.read(JSON.stringify(g), torn), g); assert.deepStrictEqual(torn, []);
});
test('Undo after a reload goes over a change of kind, both ways', () => {
  const s = shelf(store()), first = C.first(), more = C.change(run, { road: { foes: 90 } });
  s.put('a', more, [], [first, run], []); assert.deepStrictEqual(s.steps('a').past, [first, run]);
  s.put('b', first, [], [run, first, more], []); assert.deepStrictEqual(s.steps('b').past, [run, first, more]);
});
test('wishes: the kind, and the road', () => {
  for (const t of ['make it an endless runner', 'Endless run', 'make it an endless run', 'i want an infinite runner game', 'make it a running game']) assert.strictEqual(wish(t, C.first()).changes.kind, 'endless-run', t);
  for (const t of ['back to a room', 'make it a platformer']) assert.strictEqual(wish(t, run).changes.kind, 'side-action', t);
  for (const t of ['make him run faster', 'faster', 'more foes', 'run animation']) assert.ok(!wish(t, C.first()).changes.kind, t);
  const road = (t) => wish(t, run).changes.road; assert.deepStrictEqual(road('more boxes'), { boxes: 75 }); assert.deepStrictEqual(road('no spikes'), { spikes: 0 }); assert.deepStrictEqual(road('fewer foes'), { foes: 25 }); assert.deepStrictEqual(road('no foes and lots of coins'), { foes: 0, coins: 100 });
  for (const t of ['empty room', 'only 3 foes', 'draw a room']) { const a = wish(t, run); assert.ok(!a.changes.room && a.says, t); }
  assert.match(wish('how do i win?', run).says, /no end/); assert.strictEqual(wish('make it night', run).changes.world.time, 'night');
  assert.match(X.receipt(C.first(), run), /Find the light to Endless run/); assert.match(X.receipt(run, C.change(run, { road: { boxes: 75 } })), /Boxes 50 to 75/);
});
test('every beginning of a kind is whole', () => {
  for (const [id, k] of Object.entries(all.games)) for (const s of Object.values(k.starts || {})) { const g = C.clean({ kind: id, ...s.game }); assert.deepStrictEqual(g.road, s.game.road); assert.strictEqual(g.hero.look, s.game.hero.look); assert.strictEqual(g.sound.tune, s.game.sound.tune); assert.deepStrictEqual(g.world, s.game.world); }
});
