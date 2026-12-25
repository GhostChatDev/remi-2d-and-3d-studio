// More than 400 ordinary sentences and what comes of each (ordinary.json). A rule for a rare one must not take away a plain one: this list shows it at once.
'use strict';
const { test } = require('node:test'), assert = require('node:assert'), path = require('path');
const from = (f) => require(path.join(process.env.REMI_PAGE || path.join(__dirname, '../page'), f)), C = from('choices.js'), H = from('helper.js'), X = from('exact.js'), wish = from('wish.js'), said = require('./ordinary.json');
const first = C.first(), G = { room: first, run: C.change(first, { kind: 'endless-run' }), gun: C.change(first, { kind: 'run-shoot' }) }; H.begin({ now: () => first, change: C.change });
test('ordinary sentences do what they say, as they did', () => {
  const wrong = []; let n = 0;
  for (const k of Object.keys(G)) for (const [t, [way, does]] of Object.entries(said[k])) { n++; const g = G[k], did = X.lines(g, C.change(g, H.sure(t, wish(t, g), g).changes)).join('; '), box = H.sort(t, g, {}).way; if (did !== does || box !== way) wrong.push(`${k}: "${t}" is ${box}: "${did}", it was ${way}: "${does}"`); }
  assert.deepStrictEqual(wrong, []); assert.ok(n > 400, n + ' sentences');
});
test('what the line below the game does for free, the box Build does for free too, and just the same', () => {
  const wrong = [], bare = (g) => JSON.stringify(Object.assign({}, g, { way: 0 })); let n = 0;
  for (const k of Object.keys(G)) for (const t of Object.keys(said[k])) {
    const g = G[k], a = H.sure(t, wish(t, g), g), to = C.change(g, a.changes), box = H.sort(t, g, {}); if (bare(to) === bare(g)) { if (box.way === 'part') wrong.push(`${k}: "${t}": the line does nothing, the box a part`); continue; }
    n++; if (box.way === 'answer' && a.act) continue;                      // a new game: the box hands that to the line
    if (box.way !== 'free' && box.way !== 'part') wrong.push(`${k}: "${t}" costs nothing below the game, and in the box it is "${box.way}"`);
    else if (X.lines(g, box.game).join('; ') !== X.lines(g, to).join('; ')) wrong.push(`${k}: "${t}": the line does "${X.lines(g, to).join('; ')}", the box "${X.lines(g, box.game).join('; ')}"`);
    else if (!box.says) wrong.push(`${k}: "${t}": the box says nothing to it`);
  }
  assert.deepStrictEqual(wrong, []); assert.ok(n > 900, n + ' sentences change something');
});
