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
  for (const [id, k] of Object.entries(all.games)) for (const s of Object.values(k.starts || {})) { const g = C.clean({ kind: id, ...s.game }); assert.deepStrictEqual(g.road, s.game.road); if (all.games[id].room) assert.deepStrictEqual(g.room, s.game.room); assert.strictEqual(g.hero.look, s.game.hero.look); assert.strictEqual(g.sound.tune, s.game.sound.tune); assert.deepStrictEqual(g.world, s.game.world); }
});

// ---------------------------------------------------------------------------------------------------------------- run and shoot
const R = require('../page/room.js'), W = require('../page/way.js'), Zip = require('../page/zip.js'), roof = C.change(C.first(), { kind: 'run-shoot' });
test('run and shoot has a longer room and a gun with dials, and back everything is as before', () => {
  assert.deepStrictEqual([roof.remi, roof.kind, roof.room[0].length, roof.room.length], [3, 'run-shoot', 120, 24]); assert.deepStrictEqual(Object.values(roof.gun), [50, 50, 50, 50, 50]);
  assert.deepStrictEqual(C.change(roof, { kind: 'side-action' }), C.first()); assert.strictEqual(C.change(roof, { gun: { rate: 900 } }).gun.rate, 100); assert.ok(!C.change(C.first(), { gun: { rate: 3 } }).gun);
  assert.deepStrictEqual(all.games['run-shoot'].starts.roofs.game.room, C.rules('run-shoot').first);
});
test('its signs belong to it, and not more of them than it bears', () => {
  const r0 = roof.room; assert.strictEqual(R.put(C.first().room, 30, 10, 'B').why, 'edge'); assert.strictEqual(C.clean({ room: C.first().room.map((l) => l.replace('f', 'y')) }).room.join('').includes('y'), false);
  const moved = R.put(r0, 60, 8, 'B', 'run-shoot').room; assert.strictEqual(R.count(moved, 'B'), 1); assert.strictEqual(moved[8][60], 'B'); assert.strictEqual(R.count(R.put(moved, 60, 8, '.', 'run-shoot').room, 'B'), 0);
  for (const [s, n] of Object.entries(C.rules('run-shoot').most)) assert.ok(R.count(R.more(r0, s, 99, 'run-shoot'), s) <= n, s);
  const e = R.empty('run-shoot'), gap = R.put(e, 50, 22, '.', 'run-shoot').room; assert.deepStrictEqual([e[0][50], e[23][50], gap[22][50], gap[23][50]], ['.', '#', '.', '.'], 'no block in the line of the ground is a gap');
  assert.deepStrictEqual(R.put(gap, 50, 23, '#', 'run-shoot').room, e, 'and both lines are one'); assert.deepStrictEqual(C.clean({ kind: 'run-shoot', room: gap }).room, gap);
});
test('Remi finds a way through every beginning of it', () => {
  for (const [id, s] of Object.entries(all.games['run-shoot'].starts)) { const g = C.clean({ kind: 'run-shoot', ...s.game }), w = W.find(g.room, C.numbers(g.feel), all.body); assert.ok(w.way && w.way.length > 1, id); assert.ok(w.foes > 0, id); }
});
test('wishes: the kind, the gun, and who else is there', () => {
  for (const t of ['make it run and shoot', 'Run & Shoot', 'run n gun', 'run and gun at night', 'a shooter', 'i want a shooting game', 'a game where i shoot']) assert.strictEqual(wish(t, C.first()).changes.kind, 'run-shoot', t);
  for (const t of ['no shooting', 'make him run and jump higher', 'call it Run and Shoot', 'the hit should sound like a laser gun']) assert.ok(!(wish(t, C.first()).changes || {}).kind, t);
  assert.strictEqual(wish('back to a room', roof).changes.kind, 'side-action'); assert.strictEqual(wish('make it an endless run', roof).changes.kind, 'endless-run');
  const gun = (t) => (wish(t, roof).changes || {}).gun;
  for (const [t, v] of [['shoot faster', { rate: 70 }], ['he shoots too slow', { rate: 70 }], ['Heavier shots', { power: 70 }], ['his gun is weak', { power: 70 }], ['no recoil', { kick: 0 }], ['A weaker boss', { boss: 30 }], ['the boss is too hard', { boss: 30 }], ['slower sparks', { sparks: 30 }]]) assert.deepStrictEqual(gun(t), v, t);
  const has = (t, s) => R.count(C.change(roof, wish(t, roof).changes).room, s), was = (s) => R.count(roof.room, s);
  assert.strictEqual(has('One more flyer', 'y'), was('y') + 1); assert.strictEqual(has('no stoves', 'r'), 0); assert.strictEqual(has('no boss', 'B'), 0); assert.strictEqual(has('more foes', 'f'), was('f') + 2);
  const calm = C.change(roof, wish('no boss', roof).changes); assert.strictEqual(R.count(C.change(calm, wish('add a boss', calm).changes).room, 'B'), 1);
  assert.match(wish('how do i shoot', roof).says, /X shoots/); assert.match(wish('how do i shoot', roof, { touch: true }).says, /thumb/); assert.match(wish('how do i win', roof).says, /big one/);
  assert.match(X.receipt(roof, C.change(roof, { gun: { rate: 70 } })), /How fast he shoots 50 to 70/);
});
test('whose bullets, how many of them, and help for whoever falls again and again', () => {
  const gun = (t) => (wish(t, roof).changes || {}).gun;
  for (const t of ['slower enemy bullets', 'make the enemy bullets slower', 'slower foe shots', 'the bullets of the enemies are too fast', 'enemies shoot too fast', 'slow down their fire', 'the kettles spit too fast']) assert.deepStrictEqual(gun(t), { sparks: 30 }, t);
  assert.deepStrictEqual(gun('faster enemy bullets'), { sparks: 70 }); assert.deepStrictEqual(gun('more bullets'), { rate: 70 }); assert.deepStrictEqual(gun('more shots please'), { rate: 70 }); assert.deepStrictEqual(gun('fewer bullets'), { rate: 30 }); assert.deepStrictEqual(gun('bigger bullets'), { power: 70 }); assert.deepStrictEqual(gun('shots with more power'), { power: 70 });
  for (const t of ['I die all the time', 'i keep dying', "i can't win", 'i always lose']) { const a = wish(t, roof); assert.deepStrictEqual(a.offers.slice(0, 2).map((o) => o.label), ['A weaker boss', 'Slower sparks'], t); assert.ok(wish(t, C.first()).offers.every((o) => !/boss|sparks/.test(o.label)), t); }
  assert.ok(!gun('make the foes slower'), 'how fast they walk is no dial');
});
test('the gun in other languages, and how he points is a move', () => {
  for (const t of ['rennen en schieten', 'rennen und schiessen', 'correr y disparar', 'courir et tirer', 'make a shoting game']) assert.strictEqual(wish(t, C.first()).changes.kind, 'run-shoot', t);
  for (const [t, v] of [['sneller schieten', { rate: 70 }], ['zwaardere schoten', { power: 70 }], ['kein ruckstoss', { kick: 0 }], ['sin retroceso', { kick: 0 }], ['een zwakkere baas', { boss: 30 }]]) assert.deepStrictEqual(wish(t, roof).changes.gun, v, t);
  for (const t of ['change how he shoots', 'edit his aim pose', 'I want to draw how he points']) assert.strictEqual(wish(t, roof).act, 'aim', t);
  const own = { aim_f: C.table().aim_f.keys }, g = C.change(roof, { moves: own }); assert.deepStrictEqual(Object.keys(g.moves), ['aim_f']); assert.match(X.receipt(roof, g), /Shoot ahead/);
  assert.deepStrictEqual(C.change(g, { kind: 'side-action' }), C.first()); assert.deepStrictEqual(C.change(C.first(), { moves: own }), C.first()); assert.ok(!C.table('side-action').aim_f && C.table('run-shoot').aim_f);
});
test('what is not there on the roofs comes with the nearest thing, and every offer is one that he can', () => {
  for (const [t, label] of [['give him a rocket', 'Shoot faster'], ['zombies', 'One more flyer'], ['more levels', 'Draw the room'], ['in space', 'Steam yard']]) { const a = wish(t, roof); assert.strictEqual(a.offers[0].label, label, t); assert.strictEqual(a.order, t); }
  for (const o of [].concat(...require('../page/words.js').roofs)) if (o.say) { const a = wish(o.say, roof); assert.strictEqual(a.order, undefined, o.say); assert.ok(a.act === 'begin' || JSON.stringify(C.change(roof, a.changes)) !== JSON.stringify(roof), o.say); }
});
test('the project of a kind is laid over that of the first', async () => {
  const text = (s) => new TextEncoder().encode(s), first = await Zip.zip([{ name: 'a.gd', bytes: text('a') }, { name: 'b.gd', bytes: text('b') }, { name: 'c.gd', bytes: text('c') }]), over = await Zip.zip([{ name: 'b.gd', bytes: text('B') }, { name: 'gone/c.gd', bytes: text('') }, { name: 'd.gd', bytes: text('d') }]);
  const got = Zip.list(await Zip.lay(first, over)); assert.deepStrictEqual(got.map((f) => f.name).sort(), ['a.gd', 'b.gd', 'd.gd']); assert.strictEqual(got.find((f) => f.name === 'b.gd').sum, Zip.crc(text('B')));
});
