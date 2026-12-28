/* The tour of the page (page/tour.js): short, plain, the same length for every kind. That each step finds its control is tried in a browser: browser.cjs ... tour */
'use strict';
const test = require('node:test'), assert = require('node:assert/strict');
const T = require('../page/tour.js'), all = require('../choices.json');
test('at most seven steps for every kind of game, each a title and a sentence or two that fit on a phone', () => {
  for (const kind of Object.keys(all.games)) {
    const l = T.steps(kind); assert.equal(l.length, 7, kind);
    for (const s of l) { assert.ok(s.title.length <= 18, s.title); assert.ok(s.says.length <= 100, `${s.says.length}: ${s.says}`); assert.ok(s.says.split(/[.!?](?: |$)/).filter(Boolean).length <= 2, s.says); assert.doesNotMatch(s.title + s.says, /\u2014|\u2013/); assert.ok(s.find); }
  }
});
test('it says what is 2D and what is 3D, and where big wishes go', () => {
  const words = T.steps('side-action').map((s) => s.says).join(' '); assert.match(words, /2D, seen from the side/); assert.match(words, /last card is 3D/); assert.match(words, /by itself/); assert.match(words, /to a friend/); assert.match(words, /arrows walk/); assert.match(words, /credits/); assert.match(words, /Ghost Code/); assert.match(words, /Undo/);
});
