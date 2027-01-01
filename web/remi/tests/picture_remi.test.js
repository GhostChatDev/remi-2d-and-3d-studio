/* Remi's painted pictures: node --test web/remi/tests/picture_remi.test.js
   Each picture says where his near hand is and where on his pencil it turns ("shaft"). The two must stay together, or the pencil floats beside him,
   and a move must move him, or he stands like a statue. */
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path');
const HEROES = path.join(__dirname, '../heroes');
const KINDS = ['side-action', 'run-shoot', 'duel'];

for (const kind of KINDS) {
  const book = JSON.parse(fs.readFileSync(path.join(HEROES, `remi.${kind}.json`)));
  test(`${kind}: every picture of a move has its points, and his pencil stays in his hands`, () => {
    for (const [clip, phases] of Object.entries(book.clips)) {
      for (const [phase, frames] of Object.entries(phases)) {
        const points = book.points[clip][phase];
        assert.strictEqual(points.length, frames.length, `${clip} ${phase}`);
        for (const p of points) {
          assert.ok(p.shaft && p.hand, `${clip} ${phase}: no shaft`);
          const far = Math.hypot(p.shaft[0] - p.hand[0], p.shaft[1] - p.hand[1]);
          assert.ok(far <= 79, `${clip} ${phase}: the pencil is ${far.toFixed(0)} px from his hand`);     // 25 behind the fist and 54 ahead
        }
      }
    }
  });
  test(`${kind}: standing, running and leaping are more than one picture`, () => {
    for (const clip of ['idle', 'run', 'jump']) {
      if (!book.clips[clip]) continue;
      const frames = Object.values(book.clips[clip]).flat();
      assert.ok(new Set(frames.map((f) => f.slice(0, 2).join(','))).size >= 4, clip);
    }
  });
}
