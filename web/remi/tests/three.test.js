/* The 3D page's own rules: what comes in through a link or out of the shelf, and that page, game and pictures know the same names. */
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path');
const T = require('../page/three.js'), at = (f) => path.join(__dirname, f), read = (f) => fs.readFileSync(at(f), 'utf8');
const page = read('../godot3d/page.gd'), data = read('../../../starters/adventure/game/data.gd');

test('whatever comes in, a whole game comes out', () => {
  for (const odd of [null, 7, 'x', [], {}, { hero: [] }, { hero: { who: '__proto__' }, isle: 'constructor', sky: 3, feel: { speed: 'fast', jump: NaN } }]) assert.deepStrictEqual(T.clean(odd), T.FIRST);
  const g = T.clean({ name: '<b>Far  Lamps</b>', hero: { who: 'ysa', hair: '#112233', coat: 'red', hat: '#112233' }, isle: 'tower', sky: 'night', feel: { speed: 900, jump: -4, foes: 33.4 }, more: 1 });
  assert.deepStrictEqual(g, { three: 1, name: 'bFar Lampsb', hero: { who: 'ysa', hair: '#112233' }, isle: 'tower', sky: 'night', feel: { speed: 100, jump: 0, foes: 33 } });
});
test('another look is off until it is chosen, travels with the link, and the game knows its word', () => {
  assert.strictEqual(T.FIRST.look, undefined);
  for (const odd of ['smooth', 'x', true, 1, null]) assert.strictEqual(T.clean({ look: odd }).look, undefined);
  assert.deepStrictEqual(Object.keys(T.LOOKS), ['smooth', 'arcade', 'dream']);
  for (const look of ['arcade', 'dream']) { const g = T.clean({ look }); assert.strictEqual(g.look, look); assert.strictEqual(T.unpacked(T.packed(g)).look, look); assert.ok(page.includes(`g.look == "${look}"`)); }
});
test('a link brings the same game, a torn one brings none', () => {
  const g = T.clean({ name: 'Two Lamps', hero: { who: 'bram', coat: '#c83c44' }, isle: 'village', sky: 'evening', feel: { speed: 70, jump: 20, foes: 90 } }), l = T.packed(g);
  assert.match(l, /^[\w-]+$/); assert.ok(l.length < 400); assert.deepStrictEqual(T.unpacked(l), g);
  for (const torn of ['', '%', l.slice(0, 40), 'AAAA']) assert.strictEqual(T.unpacked(torn), null);
});
test('page, game and pictures know the same people, lands, skies, parts and moves', () => {
  const list = (name) => [...new RegExp('const ' + name + '[^\\n]*').exec(page)[0].matchAll(/"([a-z_0-9]+)"(?=[:,\]])/g)].map((m) => m[1]);
  assert.deepStrictEqual(list('WHO'), Object.keys(T.PEOPLE)); assert.deepStrictEqual(list('PARTS').sort(), Object.keys(T.PARTS).sort());
  for (const m of Object.keys(T.MOVES)) assert.ok(list('MOVES').includes(m), m);
  for (const id of [...Object.keys(T.ISLES), ...Object.keys(T.SKIES)]) assert.ok(new RegExp('^\\t"' + id + '": \\{', 'm').test(data), id);
  for (const id of Object.keys(T.PEOPLE)) { assert.ok(fs.existsSync(at(`../page/people/${id}.webp`)), id); if (id !== 'mira') assert.ok(fs.existsSync(at(`../godot3d/people/${id}.glb`)), id); }
  for (const id of Object.keys(T.ISLES)) assert.ok(fs.existsSync(at(`../page/people/isle_${id}.webp`)), id);
});
test('a body stays small enough for a phone, face and all its colours with it', () => {
  for (const f of ['../godot3d/people/wanderer.glb', '../godot3d/people/bram.glb', '../godot3d/people/ysa.glb', '../../../starters/adventure/art/hero.glb', '../../../starters/adventure/art/foe.glb']) {
    const b = fs.readFileSync(at(f)), j = JSON.parse(b.subarray(20, 20 + b.readUInt32LE(12)).toString()), pieces = j.meshes.flatMap((m) => m.primitives);
    const n = pieces.reduce((s, p) => s + j.accessors[p.indices].count / 3, 0); assert.ok(n < 12000, `${f}: ${n} triangles`); assert.ok(pieces.length <= 32, `${f}: toon.gd has room for 32 pieces`);
    const names = j.materials.map((m) => m.name); for (const p of ['hair', 'face', 'iris', 'coat', 'legs', 'boots']) assert.ok(names.includes(p), `${f}: ${p}`);
  }
});
test('who asks for 3D is shown the way, where there is one; who asks for more than that is not', () => {
  const wish = require('../page/wish.js'), C = require('../page/choices.js'), way = (t) => (wish(t, C.first(), {}).offers || []).some((o) => o.act === 'three'); globalThis.Remi = globalThis.Remi || {}; const was = globalThis.Remi.sizes;
  assert.ok(!way('make it 3D')); globalThis.Remi.sizes = { three: true };
  try { for (const t of ['make it 3D', 'can you make a 3d game', 'I want 3D!', '3-d please', 'three dimensional']) assert.ok(way(t), t); for (const t of ['a 3d dragon', 'no 3d', '3 foes', 'make it night']) assert.ok(!way(t), t); assert.deepStrictEqual(wish('make it 3D', C.first(), {}).changes, {}); }
  finally { globalThis.Remi.sizes = was; }
});
