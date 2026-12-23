'use strict';
/* Own sounds without a page: what may come in, one sound changed or given back, and dice that always fit.
   node --test web/remi/tests/noises.test.js        What the game makes of them: tests/godot/test_noises.gd */
const { test } = require('node:test'), assert = require('assert');
globalThis.window = globalThis.window || globalThis;
const C = require('../page/choices.js'), all = C.all; require('../page/noises.js'); globalThis.Remi.all = all;
const mid = { high: 50, long: 50, slide: 50, rough: 50 };

test('only sounds and kinds that there are come in, every dial from 0 to 100', () => {
  const n = (v) => C.clean({ noises: v }).noises;
  assert.deepStrictEqual(n({ jump: { kind: 'zap', high: 400, long: -3, slide: 33.4, rough: '7' } }), { jump: { kind: 'zap', high: 100, long: 0, slide: 33, rough: 50 } });
  for (const v of [null, 5, 'x', [], [1], { jump: 5 }, { jump: null }, { jump: {} }, { jump: { kind: 'boom' } }, { jump: { kind: 'constructor' } }, { boom: { kind: 'zap' } }, { __proto__: { jump: { kind: 5 } } }]) assert.deepStrictEqual(n(v), {});
  assert.deepStrictEqual(Object.keys(n({ start: { kind: 'bell' }, jump: { kind: 'bell' } })), ['jump', 'start'], 'always in the same order');
});
test('one sound is changed or given back, the others stay, and the way through the room too', () => {
  const now = C.change({ ...C.first(), way: [[1, 2, [[0, 5]]]] }, { noises: { jump: { kind: 'zap', ...mid }, coin: { kind: 'bell', ...mid } } });
  assert.deepStrictEqual(Object.keys(now.noises), ['jump', 'coin']); assert.strictEqual(now.way.length, C.clean({ way: [[1, 2, [[0, 5]]]] }).way.length);
  assert.deepStrictEqual(Object.keys(C.change(now, { noises: { jump: null } }).noises), ['coin']);
  const torn = []; C.read(JSON.stringify({ ...now, noises: { jump: { kind: 'boom' } } }), torn); assert.deepStrictEqual(torn, ['noises']);
  assert.deepStrictEqual(C.read(JSON.stringify(now)), now);
});
test('dice give a sound that comes through the rules as it is', () => {
  let x = 7; const random = () => (x = (x * 16807) % 2147483647) / 2147483647, seen = new Set();
  for (let i = 0; i < 300; i++) for (const id of Object.keys(all.noises)) { const how = globalThis.Remi.noises.dice(id, random); assert.deepStrictEqual(C.clean({ noises: { [id]: how } }).noises[id], how); seen.add(how.kind); }
  assert.strictEqual(seen.size, Object.keys(all.kinds).length);
});
