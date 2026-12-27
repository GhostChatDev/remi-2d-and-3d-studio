// What the hero holds: picked, said and kept (page/choices.js, wish.js, exact.js).   node --test web/remi/tests/arms.test.js
'use strict';
const test = require('node:test'), assert = require('node:assert/strict'), fs = require('node:fs'), path = require('node:path'), C = require('../page/choices.js'); globalThis.Remi.all = C.all;
require('../page/words.js'); const exact = require('../page/exact.js'); require('../page/named.js'); const wish = require('../page/wish.js');
const say = (t, g) => { const a = (typeof wish === 'function' ? wish : globalThis.Remi.wish)(t, g || C.first(), {}); return a && a.changes && a.changes.hero || null; };
test('said in words, and only when nothing else is asked for', () => {
  for (const [t, arm] of [['give him a hammer', 'hammer'], ['spear please', 'spear'], ['i want a scythe', 'scythe'], ['use daggers', 'twins'], ['give the hero a big sword', 'great'], ['change the weapon to a sword', 'saber']]) assert.deepEqual(say(t), { arm }, t);
  const gun = C.change(C.first(), { kind: 'run-shoot' }); for (const [t, g] of [['give him a shotgun', 'scatter'], ['a sniper rifle', 'rifle'], ['give him a minigun', 'whirl']]) assert.deepEqual(say(t, gun), { gun: g }, t);
  assert.deepEqual(say('use the pistol', gun), { gun: 'own' }); assert.equal((say('foes with hammers that throw fire') || {}).arm, undefined);
});
test('kept, read again, and told', () => {
  const g = C.change(C.first(), { hero: { arm: 'spear' } }); assert.equal(g.hero.arm, 'spear'); assert.equal(g.remi, 7); assert.equal('arm' in C.clean({ hero: { arm: 'sofa', gun: 5 } }).hero, false); assert.equal('arm' in C.change(g, { hero: { arm: 'own' } }).hero, false); assert.match(exact.receipt(C.first(), g), /Weapon: Spear/);
  assert.equal(C.first().remi, 1, 'who keeps his own is known by every Remi');
});
test('who helps for a wish can give it too', () => {
  const H = require('../page/hands.js'), g = C.change(C.first(), { kind: 'run-shoot' }), t = H.brief(g, { wish: 'x' }); assert.match(t, /arm: own, saber, great/); assert.match(t, /gun: own, pistol/);
  assert.doesNotMatch(H.brief(C.change(C.first(), { kind: 'duel' }), { wish: 'x' }), /arm: own/);
});
test('every picture is there, in this order', () => {
  const png = fs.readFileSync(path.join(__dirname, '../page/arms.png')), drawn = JSON.parse(fs.readFileSync(path.join(__dirname, '../../../starters/side-action/game/arms.json'))).arms, ids = Object.keys(C.all.arms).concat(Object.keys(C.all.guns));
  assert.equal(png.readUInt32BE(16), 88 * ids.length); assert.deepEqual(Object.keys(drawn).filter((k) => k !== 'twin2'), ids);
});
