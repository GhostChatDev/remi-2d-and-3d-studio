/* The eyes of Remi without a browser: what is different, where one has to look, facts and words out of what the game answers, and what counts as a fault. The looking itself:
   tests/browser.cjs ... eyes. The second room of the game: tests/godot/test_eyes.gd.      node --test web/remi/tests/eyes.test.js */
'use strict';
const test = require('node:test'), assert = require('node:assert/strict');
const E = require('../page/eyes.js'), C = require('../page/choices.js'), R = require('../page/room.js'), W = require('../page/way.js'), all = C.all;
const first = C.first(), road = C.change(first, { kind: 'endless-run' }), roof = C.clean({ ...all.games['run-shoot'].starts.roofs.game, kind: 'run-shoot' });

/** What godot/eyes.gd says about a room, made here by the same rules: the signs in px, and what is in the way at the start. */
function seen(g, more) {
  const things = {}, at = {};
  g.room.forEach((l, y) => [...l].forEach((c, x) => { if ('of^yrB'.includes(c)) (things[c] = things[c] || []).push([x * 24 + 12, (y + 1) * 24]); if ('PG'.includes(c)) at[c] = [x * 24 + 12, (y + 1) * 24]; }));
  return { kind: C.kind(g), tile: 24, size: [g.room[0].length * 24, 576], start: at.P, light: at.G, hero: { x: at.P[0], y: at.P[1], w: 28, h: 72, stands: true, hearts: 6, in: '' }, jump: C.numbers(g.feel).jump_height, run: C.numbers(g.feel).run_speed, things, ...more };
}
const found = (g) => W.find(g.room, C.numbers(g.feel), all.body), TRY = { end: 'light', time: 6.2, hits: 0, falls: 0, hearts: 6, coins: 2, foes: 0, hand: 'fights', x: 1308, y: 456 };
const facts = (g, o = {}) => E.gather(g, o.seen === null ? null : seen(g, o.seen), g.kind === 'endless-run' ? null : found(g), o.tried === undefined ? TRY : o.tried, { answers: true, wish: o.wish || '', changed: null });
const wall = C.change(first, { room: first.room.map((l, y) => (y > 0 && y < 22 ? l.slice(0, 40) + '#' + l.slice(41) : l)) });

test('what is different is named, and where it is', () => {
  assert.deepEqual(E.parts(first, first), []);
  assert.deepEqual(E.parts(first, C.change(first, { world: { time: 'night' }, feel: { jump: 80 } })), ['world', 'feel']);
  assert.ok(E.parts(first, road).includes('kind'));
  assert.deepEqual(E.cells(first.room, R.put(first.room, 30, 20, 'o').room), [[30, 20]]);
});

test('the second picture shows the change, inside the room', () => {
  const inside = ([x, y], wide) => x >= 0 && y >= 0 && x <= wide * 24 - 480 && y <= 576 - 270;
  for (const [x, y] of [[1, 1], [58, 21], [30, 12]]) { const c = E.around([[x, y]], 60, 24); assert.ok(inside(c, 60) && x * 24 >= c[0] && x * 24 < c[0] + 480 && y * 24 >= c[1] && y * 24 < c[1] + 270, `${x},${y}: ${c}`); }
  const tower = []; for (let y = 1; y < 22; y++) tower.push([40, y]);
  assert.ok(E.around(tower, 60, 24)[1] + 270 > 22 * 24 + 6, 'of a high wall the part where one walks, with the ground');
  assert.ok(inside(E.around([[118, 21]], 120, 24), 120), 'a long roof too');
  assert.deepEqual(E.second(first, null).words, 'where the light stands');
  const scarf = E.second(C.change(first, { hero: { second: 'sky' } }), first); assert.deepEqual([scarf.views, scarf.near], [[], 1], 'a colour: the hero from near');
  assert.deepEqual(E.second(C.change(first, { world: { time: 'night' } }), first), { views: [], near: -1, words: '' }, 'another time of day is seen in one picture');
  const both = E.second(C.change(first, { hero: { second: 'sky' }, room: R.put(first.room, 30, 20, 'o').room }), first); assert.equal(both.near, 0); assert.equal(both.views.length, 1);
  assert.deepEqual(E.second(C.change(road, { road: { foes: 90, coins: 10 } }), road).views, ['busyf'], 'on a road where the new things are');
  assert.deepEqual(E.second(road, first).views, ['busy']);
});

test('facts are in blocks, with the nearest of each', () => {
  const g = C.change(first, { room: R.put(first.room, 12, 21, 'f').room }), f = facts(g), p = [g.room[21].indexOf('P'), 21];
  assert.deepEqual([f.start.x, f.start.y], p); assert.equal(f.things.foe, R.count(g.room, 'f')); assert.equal(f.things.coin, R.count(g.room, 'o')); assert.deepEqual(f.near.foe, [12 - p[0], 0]);
  assert.equal(f.light.reached, true); assert.equal(f.play.end, 'light'); assert.equal(f.play.alone, true); assert.deepEqual(f.hero, g.hero);
  assert.ok(Math.abs(f.run - 14.4) < 0.1 && f.jump.high > 5 && f.jump.high < 6 && f.jump.far > 9);
  assert.ok(facts(roof).things['big one'] === 1 && facts(roof).things.flyer > 0);
});

test('how high he jumps is what his legs do', () => {
  const at = (jump) => E.leap(C.change(first, { feel: { jump } })).high; assert.ok(at(0) < at(50) && at(50) < at(100));
  for (const jump of [0, 50, 100]) assert.ok(Math.abs(at(jump) - C.numbers({ ...first.feel, jump }).jump_height / 24) < 0.3);
});

test('the words are short, plain and complete', () => {
  const f = facts(first), s = E.says(f, null, ['the start', 'where the light stands']);
  assert.match(s[0], /left the start, right where the light stands/); assert.ok(s.some((l) => /The light can be reached/.test(l))); assert.ok(s.some((l) => /A test player came to the light after 6\.2 s, never hit, 6 hearts left/.test(l)));
  assert.match(E.says(facts(first, { tried: { ...TRY, end: 'down', time: 2, hits: 6, hearts: 0, walk: { there: true, time: 4, late: false } } }), null, null).join(' '), /no picture.*was down after 2 s, at block 54, 18, hit 6 times\. When nobody hurts him he gets to the light/);
  assert.match(E.says(facts(first, { tried: { ...TRY, hand: 'passes' } }), null, null).join(' '), /ran past the foes/);
  assert.match(E.says(facts(wall, { tried: null }), f, ['the start', '']).join(' '), /can not be reached.*No test player/);
  assert.match(E.says(facts(road, { seen: { things: { o: [[500, 100]], _: [[700, 480]] }, light: null }, tried: { end: 'far', time: 26, hits: 1, falls: 0, hearts: 2, coins: 9, foes: 2, metres: 300, x: 7305, y: 432 } }), null, null).join(' '), /1 coin, 1 hole.*ran 300 metres and could have gone on, hit once/);
  for (const g of [first, road, roof, wall]) for (const tried of [TRY, null]) for (const l of E.says(facts(g, { tried }), f, ['a', 'b'])) assert.ok(l.length < 330 && !/undefined|null|NaN|\u2014/.test(l), l);
});

test('without the game there are still honest facts', () => {
  const f = facts(first, { seen: null, tried: null }), s = E.says(f, null, null).join(' ');
  assert.equal(f.things, null); assert.equal(f.play, null); assert.equal(f.light.reached, true); assert.match(s, /no picture this time.*No test player this time/); assert.deepEqual(E.faults(f, facts(first)), []);
});

test('fine is no fault, and neither is a hard game', () => {
  const b = facts(first); assert.deepEqual(E.faults(facts(first), b), []); assert.deepEqual(E.faults({ facts: facts(first) }, { facts: b }), [], 'also what look() gives');
  const down = (time) => ({ ...TRY, end: 'down', time, hits: 6, hearts: 0 });
  assert.deepEqual(E.faults(facts(first, { tried: down(20) }), b), [], 'a test player who falls late in a hard game');
  assert.deepEqual(E.faults(facts(first, { tried: down(2) }), facts(first, { tried: down(2) })), [], 'he was down at once before too');
  assert.deepEqual(E.faults(facts(first, { tried: down(2) }), null), [], 'nobody knows how it was before');
  assert.deepEqual(E.faults(facts(wall, { tried: null }), facts(wall, { tried: null })), [], 'the light was out of reach before');
  for (const end of ['time', 'lost', 'late']) assert.deepEqual(E.faults(facts(first, { tried: { ...TRY, end } }), b), [], end); for (const odd of [undefined, null, {}]) assert.deepEqual(E.faults(odd, odd), []);
});

test('what broke is a fault, in plain words', () => {
  const b = facts(first), one = (f, before, words) => { const l = E.faults(f, before); assert.equal(l.length, 1, JSON.stringify(l)); assert.match(l[0], words); };
  one(facts(wall, { tried: null }), b, /can not be reached any more\. He jumps 5\.7 blocks high/); one(facts(wall, { tried: null }), null, /can not be reached\. /);
  one(facts(first, { tried: { ...TRY, end: 'down', time: 1.5 } }), b, /down after 1\.5 s, at block 54, 18/);
  for (const [in_, words] of [['wall', /stands in a wall/], ['spikes', /stands in spikes/], ['foe', /foe stands right on the start/]]) one(facts(first, { seen: { hero: { ...seen(first).hero, in: in_ } } }), b, words);
  const p = [first.room[21].indexOf('P'), 21], spikes = R.put(R.put(first.room, p[0], 22, '^').room, p[0], 23, '^').room, stuck = C.change(first, { room: spikes });
  if (found(stuck).start !== 'ground') one(facts(stuck, { tried: null }), b, /spikes|ground/);
  one({ ...facts(first), answers: false }, b, /does not answer/);
});

test('a plain wish for more or fewer has to come true', () => {
  const b = facts(first), more = C.change(first, { room: R.more(first.room, 'f', 2) }), none = C.change(first, { room: R.fewer(first.room, 'f', 12) });
  assert.deepEqual(E.faults(facts(more, { wish: 'more foes' }), b), []); assert.match(E.faults(facts(first, { wish: 'more foes' }), b)[0], /more foes, and there are not more/); assert.match(E.faults(facts(none, { wish: 'add foes and make it night' }), facts(none))[0], /there are none/);
  assert.deepEqual(E.faults(facts(none, { wish: 'no foes' }), b), []); assert.match(E.faults(facts(first, { wish: 'No foes!' }), b)[0], /as many as before/);
  const crowd = C.change(first, { room: R.empty().map((l, y) => (y === 21 ? l.slice(0, 22) + 'f..'.repeat(12) + l.slice(58) : l)) }), full = facts(crowd, { wish: 'more foes' }); assert.equal(full.things.foe, 12); assert.deepEqual(E.faults(full, facts(crowd)), [], 'a full room holds no more');
  assert.deepEqual(E.faults(facts(C.change(road, { road: { foes: 80 } }), { wish: 'more foes' }), facts(road)), []); assert.equal(E.faults(facts(road, { wish: 'more foes' }), facts(road)).length, 1);
});

test('only what is said plainly counts as such a wish', () => {
  const said = (w) => ['foe', 'coin', 'spike'].map((t) => E.asks(w, t)).join();
  for (const [w, is] of [['more foes', '1,0,0'], ['More coins and foes please', '1,1,0'], ['no more enemies, please', '-1,0,0'], ['Fewer foes. More coins.', '-1,1,0'], ['lots of spikes', '0,0,1'], ['remove all the coins', '0,-1,0'], ['add a coin', '0,1,0'], ['more foes near the light', '1,0,0'],
    ['make the foes slower', '0,0,0'], ['no foes near the light', '0,0,0'], ["don't add more foes", '0,0,0'], ['another foe that throws bombs', '0,0,0'], ['more coin sounds', '0,0,0'], ['give Remi a blue scarf', '0,0,0'], ['', '0,0,0'], [undefined, '0,0,0'], ['meer vijanden', '0,0,0']]) assert.equal(said(w), is, w);
});
