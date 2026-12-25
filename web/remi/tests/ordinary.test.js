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
