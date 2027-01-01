// Faults that a hunt through Remi Game Studio found, each as somebody would meet it. [the wish, what changes: exactly this; '' is nothing]
'use strict';
const test = require('node:test'), assert = require('node:assert'), path = require('node:path');
const P = process.env.REMI_PAGE || path.join(__dirname, '../page'), page = (f) => require(path.join(P, f)), C = page('choices.js'), X = page('exact.js'), wish = page('wish.js'), H = page('helper.js');
const first = C.first(), G = { room: first, run: C.change(first, { kind: 'endless-run' }), gun: C.change(first, { kind: 'run-shoot' }), night: C.change(first, { world: { time: 'night' } }) };
H.begin({ now: () => first, change: C.change });
/** What the line below the game does with it. */
const done = (g, t) => { const a = wish(t, g), k = H.sure(t, a, g); return { a: k, lines: X.lines(g, C.change(g, k.changes)).join('; ') }; };

const SAID = {
  '"don\'t" is never done all the same': {
    run: [['don\'t add holes', ''], ['dont add more foes', ''], ['please don\'t add coins', ''], ['don\'t remove the coins', ''], ['i don\'t want any holes', 'Holes 50 to 0'], ['not so many holes', 'Holes 50 to 25'], ['not endless', 'Kind of game: Find the light']],
    gun: [['don\'t shoot faster', ''], ['don\'t make the boss harder', ''], ['don\'t add flyers', ''], ['do not remove the flyers', ''], ['don\'t remove the boss', ''], ['i don\'t want flyers', 'Flyers 2 to 0'], ['i do not want any flyers', 'Flyers 2 to 0']],
    room: [['don\'t make it an endless run', ''], ['not a shooter', ''], ['no endless runner', ''], ['don\'t call it Bob', ''], ['please do not name it Bob', ''], ['call it Don\'t Stop', 'Name: Don\'t Stop']] },
  'a complaint turns the dial away from what is complained about': {
    room: [['too hard to jump over the spikes', 'Jump 50 to 70'], ['jumping is too hard', 'Jump 50 to 70'], ['jumps are too hard', 'Jump 50 to 70'], ['it shakes so much', 'Shake 50 to 30'], ['too shaky', 'Shake 50 to 30'], ['very shaky', 'Shake 50 to 30'], ['the screen is shaky', 'Shake 50 to 30'],
      ['so loud', 'Music 6 to 4; Sounds 8 to 6'], ['so slow', 'Speed 50 to 70'], ['a bit slow', 'Speed 50 to 60'], ['a bit fast', 'Speed 50 to 40'], ['a bit faster', 'Speed 50 to 60'],
      ['it\'s dark', 'Morning to Noon'], ['a bit dark', 'Morning to Noon'], ['make it dark', 'Morning to Night'], ['a bit bright', 'Morning to Evening']],
    night: [['it\'s dark', 'Night to Noon']],
    run: [['so many holes', 'Holes 50 to 25'], ['jumping is too hard', 'Jump 50 to 70']] },
  'a "not" sentence that asks for less is not a sentence that asks for none, and nothing is removed by it': {
    gun: [['i don\'t want a stronger boss', ''], ['i don\'t want a harder boss', ''], ['i don\'t want the boss to be too hard', 'The big one 50 to 30'], ['i don\'t want an easy boss', ''], ['don\'t erase any flyers', ''], ['don\'t take any stoves away', ''], ['i don\'t want you to change the boss', ''], ['i don\'t need a new boss, i have one', ''], ['don\'t take away any coins', '']],
    run: [['i don\'t want too many foes', 'Foes 50 to 25'], ['i don\'t want too many holes', 'Holes 50 to 25'], ['don\'t erase any holes', ''], ['don\'t take any boxes away', '']],
    room: [['don\'t kill any foes', ''], ['don\'t clear the room', ''], ['i don\'t want it called Bob', ''], ['don\'t take away any coins', '']] },
  'what worked before still works beside a "not"': {
    room: [['make it a shooter not a runner', 'Kind of game: Run and shoot'], ['make it an endless run not a room', 'Kind of game: Endless run'], ['don\'t call it Bob, call it Salt and Pepper', 'Name: Salt and Pepper'], ['add a dog called Rex, call the game Salt and Pepper', 'Name: Salt and Pepper'],
      ['call it The Dog Called Rex', 'Name: The Dog Called Rex'], ['call it Rex and don\'t add coins', 'Name: Rex']] },
  'a wish for something hard or dark is not turned round, also as half of a line': {
    room: [['make it too hard to jump', 'Jump 50 to 30'], ['make it night, so dark', 'Morning to Night'], ['make it night and a bit dark', 'Morning to Night'], ['jump high and kind of slow', 'Jump 50 to 70; Speed 50 to 30'], ['so many monsters', ''], ['more coins and so many monsters', 'Coins 10 to 16'],
      ['a little shake', 'Shake 50 to 60'], ['really shake', 'Shake 50 to 85'], ['very shake', 'Shake 50 to 85']] },
  'a "don\'t" that is not about the name names all the same': {
    room: [['i don\'t know call it Moss', 'Name: Moss'], ['i don\'t care call it Moss', 'Name: Moss'], ['never mind call it Moss', 'Name: Moss'], ['dont worry call it Moss', 'Name: Moss'], ['i don\'t like the name call it Moss', 'Name: Moss'], ['i don\'t like Bob call it Tim', 'Name: Tim']] },
  '"why don\'t you" is a wish, and free': {
    room: [['why don\'t you add some coins', 'Coins 10 to 16'], ['why don\'t you make him jump higher', 'Jump 50 to 70'], ['why don\'t you make the music louder', 'Music 6 to 8']] },
  'fewer is not none, and "too" at the end is "also"': {
    run: [['i don\'t want that many coins', ''], ['i don\'t want you to add any coins', ''], ['i don\'t need extra coins', ''], ['i don\'t want extra foes', ''], ['i don\'t want stronger foes', ''], ['don\'t remove the coins i want them too', '']],
    gun: [['i don\'t want the sparks too fast', 'Speed of their sparks 50 to 30'], ['i don\'t want the foes to be stronger', '']] },
  '"any more" and "anymore" never add': {
    run: [['i don\'t want any more foes', ''], ['i don\'t want any more coins', ''], ['i don\'t want any more holes', ''], ['i dont want any more spikes', ''], ['i don\'t want foes any more', ''], ['i don\'t want coins anymore', '']] },
  'a name keeps its "why don\'t we"': {
    room: [['call it Why Don\'t We Jump', 'Name: Why Don\'t We Jump'], ['name it Why Don\'t You', 'Name: Why Don\'t You'], ['why don\'t we add some coins', 'Coins 10 to 16'], ['remi, why don\'t you add some coins', 'Coins 10 to 16']] },
  'the other wish beside a refused name is done': {
    room: [['add coins and don\'t call it Bob', 'Coins 10 to 16'], ['don\'t call it Bob and jump higher', 'Jump 50 to 70'], ['jump higher and don\'t call it Bob', 'Jump 50 to 70'], ['never call it Bob but make it night', 'Morning to Night']] },
  'nothing else is called something either': {
    room: [['add a wizard called Merlin', ''], ['a knight called Max', ''], ['add a frog called Kermit', ''], ['add a unicorn called Sparkle', '']] },
  'what else is called something does not rename the game': {
    room: [['add a dog called Rex', ''], ['add a boss called Grog', ''], ['make a second level called Caves', ''], ['my game is called Pond Run', 'Name: Pond Run'], ['called Pond Run', 'Name: Pond Run'], ['a new game called Moon', 'Name: Moon']] },
};
for (const [what, games] of Object.entries(SAID)) {
  test(what, () => {
    const bad = [];
    for (const [g, list] of Object.entries(games)) for (const [t, want] of list) { let got; try { got = done(G[g], t).lines; } catch (e) { got = 'THREW ' + e.message; } if (got !== want) bad.push(`${g}: "${t}" gave "${got}", not "${want}"`); }
    assert.deepStrictEqual(bad, []);
  });
}

test('"not all" and "not the same" are read, not thrown', () => {
  for (const t of ['jump higher but not the same', 'more coins but not all']) assert.doesNotThrow(() => done(G.room, t), t);
});

test('"harder jumps" is English, not a wish about loud sounds', () => {
  assert.doesNotMatch(done(G.room, 'harder jumps').a.says || '', /loud/i);
  assert.match(done(G.room, 'muziek harder').lines, /Music 6 to 8/);
});

test('"too high, undo" takes the last change back and changes nothing else first', () => {
  const a = wish('that is too high, undo', G.room);
  assert.deepStrictEqual([a.act, Object.keys(a.changes)], ['undo', []]);
});

test('"undo all" says that one step was taken back', () => {
  for (const t of ['undo all', 'undo everything']) { const a = wish(t, G.room); assert.strictEqual(a.act, 'undo', t); assert.match(a.says, /one step/i, t); }
});

test('a line that only keeps the name costs nothing in the box either', () => {
  for (const t of ['don\'t call it Bob', 'never call it Bob', 'please do not name it Bob']) assert.strictEqual(H.sort(t, G.room, {}).way, 'answer', t);
});

test('beside a refused name the box does the other wish for nothing', () => {
  for (const t of ['add coins and don\'t call it Bob', 'don\'t call it Bob and jump higher']) assert.match(H.sort(t, G.room, {}).way, /^(free|part)$/, t);
});

test('a try that was thrown away with its game is never put into another one', async () => {
  const pretend = require('./pretend.js'), E = page('eyes.js'), W = page('way.js'), later = (ms) => new Promise((r) => setTimeout(r, ms));
  let game = C.clean(first), asks = 0, landed = 0;
  const stoppable = (p) => { p.stop = () => {}; return p; };
  H.begin({ now: () => game, change: C.change, how: () => ({}), offer: () => ({ agents: ['gamer'], price: 'about 60 credits a try', tries: 3 }), playing: () => false, hidden: () => false, say() {}, wish() {}, draw() {}, land(to) { landed++; game = to; }, back() {}, keep() {}, wishes: () => [], half() {},
    look: (q) => stoppable(later(8).then(() => ({ picture: { w: 960, h: 270, url: 'data:image/png;base64,AA==' }, was: null, facts: E.gather(q.game, null, W.find(q.game.room, C.numbers(q.game.feel), C.all.body), null, { answers: true, wish: q.wish || '', changed: null, ms: {} }), says: '' }))),
    ask: (m) => { asks++; const a = pretend.answer(m.wish, m.nth); return stoppable(later(8).then(() => ({ ok: !a.error, text: a.text || '', cost: a.cost || '', error: a.error || '' }))); } });
  H.go('build a tower in the middel', 'gamer');
  for (let i = 0; i < 1000 && asks < 2; i++) await later(2);
  H.stop();
  assert.deepStrictEqual(H.state().note.acts, ['take'], 'a good try is ready');
  H.leave(true);                                  // deleting it, then opening another one (dropGame, then load in app.js)
  assert.strictEqual(H.leave(), null, 'nothing waits any more');
  H.take(); await later(40);
  assert.strictEqual(landed, 0);
});
