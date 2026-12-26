/* The way finder in a castle: skills lie in the room (j wings, k claws), and only who has touched one can do it. Whether the real game goes the same ways:
   tests/godot/test_starts.gd. */
'use strict';
const test = require('node:test'), assert = require('node:assert');
const C = require('../page/choices.js'), R = require('../page/room.js'), W = require('../page/way.js'), all = C.all, n = C.numbers(C.first().feel);
const castle = { ...all.body, air_jumps: 1, air_jump_height: 110, skills: { j: 'air_jump', k: 'wall' } }, find = (r, b = castle) => W.find(r, n, b);
/** An empty room with blocks: [sign, x, y, wide, high]. P and G stand only once. */
const room = (...puts) => puts.reduce((rows, [s, x, y, w = 1, h = 1]) => rows.map((l, row) => { if ('PG'.includes(s)) l = l.replace(s, '.'); return row >= y && row < y + h ? l.slice(0, x) + s.repeat(w) + l.slice(x + w) : l; }), R.empty());
const HIGH = ['#', 40, 13, 19, 9], shelf = ['G', 50, 12];                      // 9 blocks up: one jump is 5, two are 10
const pillar = [['#', 40, 5, 19, 17], ['G', 50, 4]];                          // 17 blocks up: only along the wall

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
