/* The kind "duel" on the page: its text, its five dials, and what people say about it. That the real game does it: tests/godot/test_duel.gd. */
'use strict';
const test = require('node:test'), assert = require('node:assert');
const C = require('../page/choices.js'), wish = require('../page/wish.js'), X = require('../page/exact.js'), all = C.all;
const keep = C.change(C.first(), { kind: 'duel' }), ask = (t, g = keep) => wish.wish ? wish.wish(t, g) : wish(t, g);

test('a duel is a game of its own, and back everything is as before', () => {
  assert.deepStrictEqual([keep.remi, keep.kind], [5, 'duel']); assert.deepStrictEqual(keep.bout, { rival: 50, health: 50, harm: 50, clock: 50, stage: 50 });
  assert.deepStrictEqual(C.change(keep, { kind: 'side-action' }), C.first()); assert.strictEqual(C.change(keep, { bout: { rival: 900 } }).bout.rival, 100); assert.ok(!C.change(C.first(), { bout: { rival: 3 } }).bout);
  assert.throws(() => C.read(JSON.stringify({ remi: C.all.version + 1, kind: 'duel' })), /newer/); assert.deepStrictEqual(C.read(JSON.stringify(keep)), keep);
  assert.strictEqual(all.games.duel.room, false); assert.strictEqual(Object.keys(all.games.duel.starts).length, 3);
  for (const s of Object.values(all.games.duel.starts)) { const g = C.clean({ kind: 'duel', ...s.game }); for (const k of ['bout', 'world', 'sound', 'hero']) for (const n of Object.keys(s.game[k])) assert.strictEqual(g[k][n], s.game[k][n]); }
});
test('wishes: its five dials, each the right way round', () => {
  const dial = (t) => (ask(t).changes || {}).bout;
  for (const [t, v] of [['A better rival', { rival: 75 }], ['An easier rival', { rival: 25 }], ['the rival is too strong', { rival: 25 }], ['he is too good', { rival: 25 }], ['a much stronger opponent', { rival: 90 }], ['easier', { rival: 25 }], ['make it harder', { rival: 75 }], ['level 5', { rival: 100 }], ['rival level 1', { rival: 0 }],
    ['Longer rounds', { clock: 75 }], ['shorter rounds please', { clock: 25 }], ['rounds of 30 seconds', { clock: 13 }], ['the rounds are too short', { clock: 75 }], ['more health', { health: 75 }], ['less health', { health: 25 }], ['less damage', { harm: 25 }], ['he hits too hard', { harm: 25 }],
    ['A narrow stage', { stage: 25 }], ['a wider bridge', { stage: 75 }], ['the enemy is too easy', { rival: 75 }], ['smarter enemy', { rival: 75 }]]) assert.deepStrictEqual(dial(t), v, t);
  for (const t of ['jump higher', 'make him run faster', 'louder', 'make it night', 'blue hero', 'call it Long Rounds', 'a dragon on the stage', 'two rivals']) assert.ok(!dial(t), t);
});
test('wishes: other things still work, and a room there is none', () => {
  assert.strictEqual(ask('make it evening').changes.world.time, 'evening'); assert.ok(ask('jump higher').changes.feel.jump > 50); assert.strictEqual(ask('blue hero').changes.hero.main, 'sky');
  for (const t of ['more coins', 'two more foes', 'a tower in the middle', 'no spikes']) { const a = ask(t); assert.ok(!Object.keys(a.changes || {}).length, t); }
  assert.match(ask('more coins').says, /no room to draw/);
});
test('wishes: the kind', () => {
  for (const t of ['make it a duel', 'a fighting game', 'Make it a duel', 'i want a fighting game', 'one on one', 'a sword fight']) assert.strictEqual((ask(t, C.first()).changes || {}).kind, 'duel', t);
  for (const t of ['call it Moon Duel', 'more fights', 'a foe to fight', 'harder']) assert.notStrictEqual((ask(t, C.first()).changes || {}).kind, 'duel', t);
  assert.strictEqual(ask('back to a room').changes.kind, 'side-action'); assert.match(ask('make it a duel').says, /already/);
  for (const [t, id] of [['Moon bridge', 'bridge'], ['two of a kind', 'even'], ['on the plank', 'plank']]) { const a = ask(t); assert.deepStrictEqual([a.act, a.start], ['begin', id], t); }
});
test('questions about a duel are answered for a duel', () => {
  assert.match(ask('How do I win?').says, /two rounds/); assert.match(ask('how do I guard?').says, /F guards.*just before he hits/); assert.match(ask('how do I parry?').says, /springs back/); assert.match(ask('which buttons?').says, /V throws/);
});
test('what has changed is said in its own words', () => {
  const to = C.change(keep, { bout: { rival: 75, stage: 10 } }), said = (X.receipt ? X.receipt(keep, to) : '').toString(); assert.match(said, /The rival 50 to 75/); assert.match(said, /Width of the stage 50 to 10/);
});
test('the panel Moves offers in a duel only what every duel hero has pictures of', () => {
  const painted = (look) => JSON.parse(require('node:fs').readFileSync(require('node:path').join(__dirname, '../heroes', look + '.duel.json'), 'utf8')).clips;
  for (const look of Object.keys(all.heroes)) assert.deepStrictEqual(Object.keys(all.moves).filter((c) => !painted(look)[c]), all.games.duel.without, look);
});
