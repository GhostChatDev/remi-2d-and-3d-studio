// The shelf with the games of this browser: undo after a reload, copies, deleted games that come back, two tabs, a full store.
const { test } = require('node:test');
const assert = require('node:assert');
const C = require('../page/choices.js'), Shelf = require('../page/shelf.js'), R = require('../page/room.js');
const text = (g) => JSON.stringify(g), first = C.first();

/** A store as a browser has it: only texts, and at some size it is full. */
function store(limit = Infinity) {
  const all = new Map();
  return {
    all, getItem: (k) => (all.has(k) ? all.get(k) : null), removeItem: (k) => { all.delete(k); }, get length() { return all.size; },
    setItem(k, v) { let sum = k.length + v.length; for (const [name, was] of all) if (name !== k) sum += name.length + was.length; if (sum > limit) { const e = new Error('full'); e.name = 'QuotaExceededError'; throw e; } all.set(k, String(v)); }
  };
}
/** Changes a game step by step, as somebody does who draws and pulls. */
function steps(many, from = first, how = (g, i) => ({ room: R.put(g.room, 5 + i % 50, 5 + Math.floor(i / 50), '#').room })) {
  const past = []; let g = from;
  for (let i = 0; i < many; i++) { past.push(g); g = C.change(g, how(g, i)); }
  return { past, now: g };
}
const moved = (g, i) => ({ moves: { run: C.all.moves.run.keys.map((k) => ({ ...k, pose: { ...k.pose, lean: i % 40 } })) } });

test('after a reload Undo and Redo still work, and every step is the game that it was', () => {
  const box = store(), a = Shelf(box), { past, now } = steps(12), later = [C.change(now, { name: 'Later' }), C.change(now, { name: 'Next' })];
  assert.strictEqual(a.put('g1', now, ['a boss'], past, later), 'ok');
  const b = Shelf(box), t = b.at('g1'), s = b.steps('g1');
  assert.strictEqual(text(t.game), text(now)); assert.deepStrictEqual(t.wishes, ['a boss']); assert.strictEqual(b.last(), 'g1');
  assert.deepStrictEqual(s.past.map(text), past.map(text)); assert.deepStrictEqual(s.next.map(text), later.map(text));
});

test('twenty steps are kept, small, and those of a game that changed elsewhere are not laid over it', () => {
  const box = store(), a = Shelf(box), { past, now } = steps(70);
  a.put('g1', now, [], past, []);
  assert.deepStrictEqual(Shelf(box).steps('g1').past.map(text), past.slice(-20).map(text));
  assert.ok(box.all.get('remi.steps').length < 45000, 'only what a step changed is stored: ' + box.all.get('remi.steps').length);
  const games = JSON.parse(box.all.get('remi.games')); games.g1.at += 5; box.all.set('remi.games', text(games));
  assert.deepStrictEqual(Shelf(box).steps('g1'), { past: [], next: [] });
});

test('own moves are long: all steps of all games together stay under 300,000 letters, the newest ones stay', () => {
  const box = store(), a = Shelf(box); let last;
  for (let i = 0; i < 12; i++) { last = steps(20, first, moved); a.put('g' + i, last.now, [], last.past, []); }
  assert.ok(box.all.get('remi.steps').length <= 300000, 'steps: ' + box.all.get('remi.steps').length);
  const s = Shelf(box).steps('g11'); assert.ok(s.past.length >= 5); assert.deepStrictEqual(s.past.map(text), last.past.slice(-s.past.length).map(text));
});

test('what lies in the store goes through the same cleaning as a file', () => {
  const box = store(); Shelf(box).put('g1', first, [], [C.change(first, { name: 'Before' })], []);
  const kept = JSON.parse(box.all.get('remi.steps')); kept.g1.past[0].room = ['###']; kept.g1.past[0].feel = { jump: 9e99 }; box.all.set('remi.steps', text(kept));
  const s = Shelf(box).steps('g1').past[0]; assert.strictEqual(text(s), text(C.clean(s))); assert.strictEqual(s.name, 'Before'); assert.strictEqual(s.feel.jump, 100);
  for (const bad of ['', '{', 'null', '7', '[]', '{"g1":null,"g2":7,"g3":{},"g4":{"game":null}}']) { const b = store(); for (const k of ['games', 'steps', 'gone', 'prefs', 'now']) b.all.set('remi.' + k, bad); const s2 = Shelf(b); assert.deepStrictEqual(s2.list(), [], bad); assert.strictEqual(s2.put('x', first, [], [], []), 'ok'); assert.deepStrictEqual(s2.list(), ['x']); }
});

test('a copy has a name of its own that still fits', () => {
  const s = Shelf(store()), put = (id, name) => s.put(id, C.change(first, { name }), [], [], []);
  put('a', 'Moss Bell'); assert.strictEqual(s.copied('Moss Bell'), 'Moss Bell 2');
  put('b', 'Moss Bell 2'); assert.strictEqual(s.copied('Moss Bell'), 'Moss Bell 3'); assert.strictEqual(s.copied('Moss Bell 2'), 'Moss Bell 3');
  const long = C.word('An Extremely Long Name Without End And More'); put('c', long); const name = s.copied(long);
  assert.strictEqual(C.word(name), name); assert.match(name, / 2$/); assert.notStrictEqual(name, long);
  put('d', 'Level 9'); assert.strictEqual(s.copied('Level 9'), 'Level 10');
});

test('a deleted game is gone, also for another tab, and comes back whole with its steps', () => {
  const box = store(), a = Shelf(box), { past, now } = steps(3), named = (n) => C.change(first, { name: n });
  a.put('g1', now, ['a boss'], past, []); a.put('g2', named('Two'), [], [], []);
  const b = Shelf(box);                                                    // another tab, which has both in its memory
  assert.strictEqual(a.lost(), null); a.drop('g1');
  assert.deepStrictEqual(a.list(), ['g2']); assert.strictEqual(a.lost().name, now.name);
  b.put('g2', named('Two again'), [], [], []);
  assert.deepStrictEqual(b.list(), ['g2'], 'the other tab does not bring it back'); assert.deepStrictEqual(Shelf(box).list(), ['g2']);
  assert.strictEqual(Shelf(box).lost().name, now.name, 'after a reload it can still be had');
  const c = Shelf(box); assert.strictEqual(c.back(), 'g1'); assert.strictEqual(c.lost(), null);
  assert.strictEqual(text(c.at('g1').game), text(now)); assert.deepStrictEqual(c.at('g1').wishes, ['a boss']); assert.strictEqual(c.steps('g1').past.length, 3);
  b.put('g2', named('Two'), [], [], []); assert.deepStrictEqual(Shelf(box).list().sort(), ['g1', 'g2'], 'and the other tab leaves it there');
});

test('who works on a game that was deleted in another tab keeps it', async () => {
  const box = store(), a = Shelf(box); a.put('g1', first, [], [], []); const b = Shelf(box);
  a.drop('g1'); await new Promise((go) => setTimeout(go, 5)); b.put('g1', C.change(first, { name: 'Still Mine' }), [], [first], []);
  assert.deepStrictEqual(Shelf(box).list(), ['g1']); assert.strictEqual(Shelf(box).at('g1').game.name, 'Still Mine'); assert.strictEqual(Shelf(box).lost(), null);
});

test('only the last five deleted games are kept, and not for ever', () => {
  const box = store(), a = Shelf(box);
  for (let i = 0; i < 9; i++) { a.put('g' + i, C.change(first, { name: 'Game ' + i }), [], [], []); a.drop('g' + i); }
  const back = []; for (let i = 0; i < 9; i++) { const id = Shelf(box).back(); if (id) back.push(id); }
  assert.deepStrictEqual(back, ['g8', 'g7', 'g6', 'g5', 'g4']);
  const gone = { old: { at: Date.now() - 40 * 86400000, was: { at: 1, game: first, wishes: [] } } }; const c = store(); c.all.set('remi.gone', text(gone)); assert.strictEqual(Shelf(c).lost(), null);
});

test('a full store: first the steps go, then he says so, and what lay there stays', () => {
  const { past, now } = steps(20), need = text({ g1: { at: 1, game: now, wishes: [] } }).length, tight = store(need + 600), a = Shelf(tight);
  assert.strictEqual(a.put('g1', now, [], past, []), 'ok', 'without its steps rather than not at all'); assert.deepStrictEqual(Shelf(tight).steps('g1').past, []); assert.strictEqual(text(Shelf(tight).at('g1').game), text(now));
  assert.strictEqual(a.put('g2', now, [], [], []), 'full'); assert.deepStrictEqual(Shelf(tight).list(), ['g1'], 'the game that lay there is not harmed'); assert.ok(a.can);
  const box = store(9000), b = Shelf(box), few = steps(3); b.put('g1', few.now, [], few.past, []); assert.strictEqual(Shelf(box).steps('g1').past.length, 3);
  assert.strictEqual(b.put('g2', first, [], [], []), 'ok'); assert.strictEqual(b.put('g3', first, [], [], []), 'ok', 'old steps make room for a new game'); assert.strictEqual(Shelf(box).list().length, 3);
  b.drop('g1'); assert.strictEqual(b.put('g4', first, [], [], []), 'ok'); assert.strictEqual(b.put('g5', first, [], [], []), 'ok', 'and so does a deleted one'); assert.strictEqual(b.lost(), null); assert.strictEqual(b.put('g6', first, [], [], []), 'full');
  const shut = { getItem() { throw new Error('no'); }, setItem() { throw new Error('no'); }, removeItem() {}, length: 0 }, s = Shelf(shut); assert.strictEqual(s.can, false); assert.strictEqual(s.put('g1', now, [], [], []), 'shut'); assert.deepStrictEqual(s.list(), ['g1'], 'for this visit it still works');
});

test('a game of a newer Remi stays as it is, letter for letter', () => {
  const box = store(), newer = { at: 5, game: { remi: C.all.version + 1, name: 'From Tomorrow', kind: 'moon', more: [1, 2] }, wishes: ['x'], extra: true };
  box.all.set('remi.games', text({ g9: newer })); box.all.set('remi.now', '"g9"');
  const a = Shelf(box); assert.ok(a.strange('g9')); assert.strictEqual(a.at('g9'), null); assert.strictEqual(a.last(), ''); assert.strictEqual(a.name('g9'), 'From Tomorrow');
  a.put('g1', first, [], [], []); assert.strictEqual(text(JSON.parse(box.all.get('remi.games')).g9), text(newer)); assert.deepStrictEqual(a.list(), ['g1', 'g9']);
  a.drop('g9'); assert.deepStrictEqual(Shelf(box).list(), ['g1']); assert.strictEqual(a.back(), 'g9'); assert.strictEqual(text(JSON.parse(box.all.get('remi.games')).g9), text(newer));
});

test('ninety-nine games are the most, and the oldest makes room', () => {
  const box = store(), a = Shelf(box), clock = Date.now; let t = 1000; Date.now = () => t++;
  try { for (let i = 0; i < 103; i++) a.put('g' + i, first, [], [], []); } finally { Date.now = clock; }
  const b = Shelf(box).list(); assert.strictEqual(b.length, 99); assert.strictEqual(b[0], 'g102'); assert.ok(!b.includes('g3') && b.includes('g4'));
});

test('the same game in two tabs: the older one never lays its copy over newer work', () => {
  const box = store(), named = (n) => C.change(first, { name: n }), a = Shelf(box); a.put('g1', named('Old'), [], [], []);
  const b = Shelf(box); b.know('g1'); assert.strictEqual(a.put('g1', named('Newer'), ['a boss'], [first], []), 'ok');      // b shows the old one still
  assert.strictEqual(b.put('g1', named('Old'), [], [], []), 'newer'); assert.strictEqual(b.put('g1', named('Other'), [], [], []), 'newer', 'and not at the second try either');
  assert.strictEqual(Shelf(box).name('g1'), 'Newer'); assert.deepStrictEqual(Shelf(box).at('g1').wishes, ['a boss']); assert.strictEqual(Shelf(box).steps('g1').past.length, 1);
  const c = Shelf(box); a.put('g1', named('Newest'), [], [], []); assert.strictEqual(c.name('g1'), 'Newer'); c.look(); assert.ok(c.newer('g1')); assert.strictEqual(c.name('g1'), 'Newest'); assert.strictEqual(c.put('g1', named('Newer'), [], [], []), 'newer', 'to look into the store is not to have it open');
  c.know('g1'); assert.ok(!c.newer('g1')); assert.strictEqual(c.put('g1', named('From There'), [], [], []), 'ok'); a.look(); assert.ok(a.newer('g1'));
  assert.strictEqual(c.put('g1', named('Twice'), [], [], []), 'ok', 'its own writing is known'); assert.ok(!c.newer('g1'));
});

test('two tabs that show the same do not write to and fro, and one that wrote in the same moment is still the newer one', () => {
  const box = store(), a = Shelf(box); a.put('g1', first, [], [], []); const b = Shelf(box); b.know('g1'); const at = JSON.parse(box.all.get('remi.games')).g1.at;
  assert.strictEqual(b.put('g1', first, [], [], [], true), 'ok'); assert.strictEqual(JSON.parse(box.all.get('remi.games')).g1.at, at, 'nothing new: nothing is written');
  const clock = Date.now; Date.now = () => at; try { b.put('g1', C.change(first, { name: 'Same Moment' }), [], [], []); } finally { Date.now = clock; }
  a.look(); assert.ok(a.newer('g1')); assert.strictEqual(a.name('g1'), 'Same Moment'); assert.strictEqual(a.put('g1', first, [], [], []), 'newer');
  assert.strictEqual(a.put('g1', C.change(first, { name: 'Same Moment' }), [], [], [], true), 'ok', 'the same words are no quarrel');
});
