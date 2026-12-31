// A land out of a sentence: always the same for the same words, always one that can be walked to its end, and what was asked for is in it.
import assert from 'node:assert/strict';
import test from 'node:test';
import { drawn, lands, seen, walk } from '../lib/wish.mjs';

const WISHES = ['a snowy village, a high tower one sees from the beginning, the way goes round, few foes', 'islands in the evening with jumps, many foes', 'a calm forest at night with a hidden chest',
  'a straight road through the desert', 'a big mountain', 'a small town by the sea', 'a direct way to a castle', 'something nice', 'huge islands with a high peak, danger', 'spiral around a frozen lake'];

test('our own walker: a step of one up, never two; one square of water, never two', () => {
  const way = (...rows) => walk(rows.map((r) => [...r].map((c) => (c === '~' ? -1 : +c))), [0, 0], [rows[0].length - 1, 0]);
  assert.deepEqual([way('1234'), way('1134'), way('41'), way('11~11'), way('11~~11'), way('11~21'), way('11~31')], [3, -1, 1, 4, -1, 4, -1]);
  assert.equal(seen([[1, 1, 1, 1]], [0, 0], [3, 0]), true);
  assert.equal(seen([[1, 9, 1, 1]], [0, 0], [3, 0]), false);
});

test('the same words give the same lands', () => assert.deepEqual(lands(WISHES[0]), lands(WISHES[0])));

for (const wish of WISHES) {
  test(wish, () => {
    const three = lands(wish);
    assert.equal(three.length, 3);
    for (const l of three) {
      const grid = l.land.map((r) => [...r].map((c) => (c === '~' ? -1 : +c))), find = (s) => l.things.flatMap((r, z) => [...r].flatMap((c, x) => (c === s ? [[x, z]] : [])));
      assert.ok(l.land.every((r, z) => r.length === l.land[0].length && l.things[z].length === r.length), 'rows of one length');
      assert.ok(l.things.every((r, z) => [...r].every((c, x) => c === '.' || grid[z][x] >= 0)), `nothing in the water\n${drawn(l)}`);
      assert.deepEqual([find('P').length, find('G').length], [1, 1]);
      const marks = [find('P')[0], ...'123456789'.split('').flatMap((n) => find(n)), find('G')[0]];
      for (let i = 1; i < marks.length; i++) {                                    // the test player goes straight from sign to sign
        const [[x, z], [a, b]] = [marks[i - 1], marks[i]];
        assert.ok(x === a || z === b, `sign ${i} lies in line with the one before\n${drawn(l)}`);
        assert.ok(walk(grid, marks[i - 1], marks[i]) > 0);
      }
      const has = (s) => find(s).length;
      if (/calm/.test(wish)) assert.equal(has('f'), 0);
      if (/many|danger/.test(wish)) assert.ok(has('f') > 4, drawn(l));
      if (/village|town/.test(wish)) assert.ok(has('H') > 1, drawn(l));
      if (/islands/.test(wish)) assert.ok(l.facts.gaps > 0);
      if (/tower|mountain|castle|peak/.test(wish)) assert.ok(l.facts.seen && l.facts.climb >= 6, drawn(l));
      if (/chest/.test(wish)) assert.ok(l.facts.chest > 0);
    }
  });
}
