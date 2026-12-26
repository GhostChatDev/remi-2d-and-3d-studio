/* The kind "castle" on the page. First its game as a text, then its way finder: skills lie in the room (j wings, k claws), and only who has touched one can do it. Whether the real game goes the same ways:
   tests/godot/test_starts.gd. */
'use strict';
const test = require('node:test'), assert = require('node:assert');
const C = require('../page/choices.js'), R = require('../page/room.js'), W = require('../page/way.js'), all = C.all, n = C.numbers(C.first().feel);
const keep = C.change(C.first(), { kind: 'castle' }), X = require('../page/exact.js'), wish = require('../page/wish.js');
const castle = { ...all.body, air_jumps: 1, air_jump_height: 110, skills: { j: 'air_jump', k: 'wall' } }, find = (r, b = castle) => W.find(r, n, b);
/** An empty room with blocks: [sign, x, y, wide, high]. P and G stand only once. */
const room = (...puts) => puts.reduce((rows, [s, x, y, w = 1, h = 1]) => rows.map((l, row) => { if ('PG'.includes(s)) l = l.replace(s, '.'); return row >= y && row < y + h ? l.slice(0, x) + s.repeat(w) + l.slice(x + w) : l; }), R.empty());
const HIGH = ['#', 40, 13, 19, 9], shelf = ['G', 50, 12];                      // 9 blocks up: one jump is 5, two are 10
const pillar = [['#', 40, 5, 19, 17], ['G', 50, 4]];                          // 17 blocks up: only along the wall

test('a castle is a game of its own, and back everything is as before', () => {
  assert.deepStrictEqual([keep.remi, keep.kind, keep.room[0].length, keep.room.length], [4, 'castle', 120, 24]); assert.deepStrictEqual(keep.halls, { wings: 50, foes: 50, harm: 50, flyers: 50 }); assert.ok(!keep.gun && !keep.road);
  assert.deepStrictEqual(C.change(keep, { kind: 'side-action' }), C.first()); assert.strictEqual(C.change(keep, { halls: { foes: 900 } }).halls.foes, 100); assert.ok(!C.change(C.first(), { halls: { foes: 3 } }).halls);
  assert.throws(() => C.read(JSON.stringify({ remi: C.all.version + 1, kind: 'castle' })), /newer/); assert.deepStrictEqual(C.read(JSON.stringify(keep)), keep);
});
test('there are no two wings and no two claws, and its signs belong to it alone', () => {
  const moved = R.put(keep.room, 10, 21, 'j', 'castle').room; assert.strictEqual(R.count(moved, 'j'), 1); assert.strictEqual(moved[21][10], 'j');
  for (const s of 'jks') assert.strictEqual(R.put(C.first().room, 30, 10, s).why, 'edge', s); assert.strictEqual(C.clean({ room: C.first().room.map((l) => l.replace('f', 'k')) }).room.join('').includes('k'), false);
  for (const [s, most] of Object.entries(C.rules('castle').most)) assert.ok(R.count(R.more(keep.room, s, 99, 'castle'), s) <= most, s);
});
test('every beginning can be won, and only with the skills that lie in it', () => {
  const need = { castle: ['j', 'k'], well: ['k'], towers: ['j'] }; assert.deepStrictEqual(Object.keys(need), Object.keys(all.games.castle.starts));
  for (const [id, s] of Object.entries(all.games.castle.starts)) {
    const g = C.clean({ kind: 'castle', ...s.game }), go = (r) => W.find(r, C.numbers(g.feel), C.body(g)), w = go(g.room); assert.deepStrictEqual(g.room, s.game.room, id); assert.ok(w.way, id); assert.deepStrictEqual(w.skills, need[id], id); assert.ok(w.foes > 0, id);
    for (const l of need[id]) assert.strictEqual(go(g.room.map((r) => r.replace(l, '.'))).way, null, `${id} without ${l}`);
  }
});
test('a start right beside a wall: the game puts him a few px aside, and so does the way finder', () => {
  const at = keep.room.findIndex((l) => l.includes('P')), beside = keep.room.map((l, y) => (y === at ? '#P' + l.slice(2).replace('P', '.') : l)), found = find(beside);
  assert.strictEqual(found.start, 'ground'); assert.ok(found.way); assert.strictEqual(C.clean({ ...keep, room: beside }).room[at][1], 'P');
  const shut = beside.map((l, y) => (y === at - 1 ? l.slice(0, 1) + '####' + l.slice(5) : l)); assert.strictEqual(find(shut).start, 'head', 'under a low roof he can not stand anywhere');
});
test('the dial of the second jump counts for the way, and is the number of the game', () => {
  assert.deepStrictEqual([0, 50, 100].map((v) => Math.round(C.body(C.change(keep, { halls: { wings: v } })).air_jump_height * 10) / 10), [60.5, 110, 187]); assert.strictEqual(C.body(C.first()), all.body); assert.strictEqual(C.body(keep).skills.k, 'wall');
  const low = C.change(keep, { halls: { wings: 0 } }); assert.strictEqual(W.find(low.room, C.numbers(low.feel), C.body(low)).way, null, 'a flutter does not reach the claws');
});
test('what changed is said in its words, and the order for Ghost Code names its chapters', () => {
  assert.match(X.receipt(C.first(), keep), /^Kind of game: Castle/); assert.match(X.receipt(keep, C.change(keep, { halls: { harm: 20 } })), /How hard they hit 50 to 20/);
  assert.match(X.receipt(keep, C.change(keep, { room: R.fewer(keep.room, 'y', 1) })), /Umbrellas 4 to 3/);
  globalThis.Remi.all = all; require('../page/share.js'); const order = require('../page/ghost.js').order(keep, [], 'gamer');
  for (const part of ['38 sections 1 to 4', '42 A5', '36 section 1', 'j wings', 'k claws', '- halls: 0 to 100']) assert.ok(order.includes(part), part);
});
test('wishes: the kind, and what a name says it likes', () => {
  for (const t of ['make it a castle', 'Make it a castle', 'i want a castle game', 'a castle to explore', 'metroidvania', 'ik wil een kasteel', 'ich will ein schloss', 'haz un castillo']) assert.strictEqual((wish(t, C.first()).changes || {}).kind, 'castle', t);
  for (const t of ['call it Moss Castle', 'a tower like a castle', 'build a castle in the middle', 'make it a room', 'a sword']) assert.notStrictEqual((wish(t, C.first()).changes || {}).kind, 'castle', t);
  assert.strictEqual(wish('back to a room', keep).changes.kind, 'side-action'); assert.strictEqual(wish('make it run and shoot', keep).changes.kind, 'run-shoot'); assert.match(wish('make it a castle', keep).says, /already/);
  for (const [t, id] of [['Down the well', 'well'], ['two towers', 'towers'], ['the old castle', 'castle']]) { const a = wish(t, keep); assert.deepStrictEqual([a.act, a.start], ['begin', id], t); }
});
test('wishes: its four dials, each the right way round', () => {
  const dial = (t) => (wish(t, keep).changes || {}).halls;
  for (const [t, v] of [['Higher second jump', { wings: 70 }], ['a much higher double jump', { wings: 85 }], ['Weaker foes', { foes: 30 }], ['stronger foes', { foes: 70 }], ['the foes are too strong', { foes: 30 }], ['They hit softer', { harm: 30 }], ['the foes hit too hard', { harm: 30 }],
    ['less damage', { harm: 30 }], ['slower umbrellas', { flyers: 30 }], ['umbrellas are too fast', { flyers: 30 }], ['faster umbrellas', { flyers: 70 }]]) assert.deepStrictEqual(dial(t), v, t);
  for (const t of ['jump higher', 'make him run faster', 'louder', 'a heavier sword', 'make it night']) assert.ok(!dial(t), t);
});
test('wishes: who and what stands in it', () => {
  const has = (t, s) => R.count(C.change(keep, wish(t, keep).changes).room, s), was = (s) => R.count(keep.room, s);
  for (const [t, s, n] of [['One more umbrella', 'y', 1], ['no umbrellas', 'y', -was('y')], ['One more seat', 's', 1], ['a save point', 's', 1], ['two more chairs', 's', 2], ['fewer clocks', 'f', -2], ['more foes', 'f', 2], ['no wings', 'j', -1]]) assert.strictEqual(has(t, s), was(s) + n, t);
  const bare = C.change(keep, wish('no claws', keep).changes); assert.strictEqual(R.count(bare.room, 'k'), 0); assert.strictEqual(R.count(C.change(bare, wish('give him claws', bare).changes).room, 'k'), 1); assert.match(wish('give him claws', keep).says, /already/);
  const near = C.change(keep, wish('wings at the start', keep).changes).room, y = near.findIndex((l) => l.includes('P')); assert.ok(near[y].indexOf('j') - near[y].indexOf('P') < 9 && near[y].includes('j')); assert.strictEqual(R.count(near, 'j'), 1);
  for (const w of [].concat(...require('../page/words.js').halls)) if (w.say) { const a = wish(w.say, keep); assert.strictEqual(a.order, undefined, w.say); assert.ok(a.act || JSON.stringify(C.change(keep, a.changes)) !== JSON.stringify(keep), w.say); }
  for (const t of ['a boss at the end', 'more rooms', 'a third skill']) { const a = wish(t, keep); assert.strictEqual(a.order, t); assert.ok(a.offers.length, t); }
  assert.match(wish('how do I win?', keep).says, /wings/); assert.deepStrictEqual(wish('i keep dying', keep).offers.slice(0, 3).map((o) => o.label), ['Weaker foes', 'They hit softer', 'One more seat']);
});
test('through the door of the page: every button, tip and offer does what it says, and a dial goes the way that was asked for', () => {
  const H = require('../page/helper.js'), page = require('node:fs').readFileSync(require('node:path').join(__dirname, '../page/app.js'), 'utf8'), says = (t, g = keep) => H.sure(t, wish(t, g), g), dial = (t) => (says(t).changes || {}).halls; H.begin({ change: C.change, now: () => keep });
  const chips = /now\.halls \? \[('Higher second jump'.*?)\]/.exec(page)[1], tips = /'castle': \[(.*?)\]/.exec(page)[1];
  for (const t of `${chips}, ${tips}`.split(', ').map((x) => x.replace(/'/g, '')).filter((x) => !/How do I/.test(x))) { const a = says(t); assert.ok(Object.keys(a.changes).length, t); assert.ok(!a.order && !/did not understand/.test(a.says), `${t}: ${a.says}`); }
  for (const [t, v] of [['the second jump is too high', { wings: 30 }], ['i jump too high with the wings', { wings: 30 }], ['the jump with the wings is too high', { wings: 30 }], ['the wings are too weak', { wings: 70 }], ['higher double jump by 10', { wings: 60 }], ['double jump 80', { wings: 80 }], ['weaker clocks', { foes: 30 }], ['stronger clocks', { foes: 70 }],
    ['the clocks are too weak', { foes: 70 }], ['the clocks are too strong', { foes: 30 }], ['more health for the clocks', { foes: 70 }], ['the clocks are hard to beat', { foes: 30 }], ['weaker foes by 10', { foes: 40 }], ['foe health 20', { foes: 20 }], ['the umbrellas are hard to hit', { flyers: 30 }], ['umbrella speed 80', { flyers: 80 }],
    ['i want less damage', { harm: 30 }], ['take less damage', { harm: 30 }], ['he takes too much damage', { harm: 15 }], ['it hurts too much', { harm: 15 }], ['the clocks hit too hard', { harm: 30 }], ['clocks hit softer', { harm: 30 }], ['umbrellas hit softer', { harm: 30 }], ['the clocks hit harder', { harm: 70 }], ['foes do no damage', { harm: 0 }]]) assert.deepStrictEqual(dial(t), v, t);
  for (const t of ['hit the foes harder', 'i want to hit the foes harder']) assert.deepStrictEqual(says(t).changes, { feel: { blow: 70 } }, t);
  for (const t of ['stronger foes 2', 'what is a seat', 'what is an umbrella', 'what is a clock', 'the seat should heal more', 'how do i climb', 'how do i double jump', 'the castle is too hard', 'another castle', 'triple jump', 'replace clocks with umbrellas', 'foes that hit harder']) assert.deepStrictEqual(says(t).changes || {}, {}, t);
  assert.match(says('how do i climb').says, /claws first/); assert.match(says('how do i double jump').says, /wings first/); assert.doesNotMatch(says('a bigger castle').says, /yard/); assert.match(says('a seat near the light').says, /can not choose/); assert.strictEqual(R.count(C.change(keep, says('take the wings away from the start').changes).room, 'j'), 0); assert.strictEqual(R.count(C.change(keep, says('remove the save points').changes).room, 's'), 0);
  assert.strictEqual(says('a third clock with two heads').order, 'a third clock with two heads', 'a builder gets the words that were said');
  for (const t of ['make a well', 'i want a well', 'make two towers', 'i want two towers', 'well', 'two towers']) assert.notStrictEqual(says(t, C.first()).act, 'begin', t); assert.strictEqual(says('down the well', C.first()).act, 'begin');
});
test('wings: a ledge too high for one jump', () => {
  const bare = find(room(['P', 4, 21], HIGH, shelf)); assert.strictEqual(bare.way, null); assert.deepStrictEqual(bare.skills, []);
  const s = find(room(['P', 4, 21], HIGH, shelf, ['j', 20, 21])); assert.ok(s.way); assert.deepStrictEqual(s.skills, ['j']);
  assert.ok(s.way.some((l) => l[1] === 22 * 24 && Math.abs(l[0] - (20 * 24 + 12)) < 28), 'the way goes by them'); assert.deepStrictEqual(s.way[s.way.length - 1].length, 2);
});
test('claws: a wall higher than any jump, and nobody holds a wall before he has them', () => {
  assert.strictEqual(find(room(['P', 4, 21], ...pillar)).way, null); assert.strictEqual(find(room(['P', 4, 21], ...pillar, ['j', 20, 21])).way, null, 'wings are not enough');
  const s = find(room(['P', 4, 21], ...pillar, ['k', 20, 21])); assert.ok(s.way); assert.deepStrictEqual(s.skills, ['k']);
  assert.ok(find(room(['P', 4, 21], ...pillar), all.body).way, 'in every other game he has always had them');
});
test('one after the other: the claws lie where only wings lead', () => {
  const both = (...more) => room(['P', 30, 21], ...pillar, ['#', 1, 13, 10, 1], ['#', 8, 14, 3, 5], ...more), s = find(both(['k', 4, 12], ['j', 20, 21]));
  assert.ok(s.way); assert.deepStrictEqual(s.skills, ['j', 'k']); assert.deepStrictEqual(find(both(['k', 4, 12])).skills, []); assert.strictEqual(find(both(['k', 4, 12])).way, null);
});
test('a skill in the air is his from the step in which he touches it', () => {
  const s = find(room(['P', 4, 21], HIGH, shelf, ['j', 20, 17])); assert.ok(s.way); assert.deepStrictEqual(s.skills, ['j']); assert.ok(s.way.some((l) => l.length > 2 && l[0] < 30 * 24));
});
test('a skill that he does not need is taken along, or left lying, and no way is lost by it', () => {
  assert.ok(find(room(['P', 4, 21], ['G', 50, 21], ['j', 20, 21])).way); assert.ok(find(room(['P', 4, 21], ['G', 50, 21], ['j', 20, 2])).way);
  assert.deepStrictEqual(find(room(['P', 20, 21], ['G', 50, 21], ['j', 20, 20])).skills, [], 'the light is on his own floor: nothing to look for');
});
test('a kind without skills to find: every way is the one it always was', () => {
  for (const s of Object.values(all.starts)) { const old = find(s.game.room, all.body), now = find(s.game.room, { ...all.body, skills: {} }); assert.ok(old.way); assert.deepStrictEqual([now.way, now.foes, now.seen], [old.way, old.foes, old.seen]); }
});
