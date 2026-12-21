// Routing cases for the game brief (01), PROJECT-INSTRUCTIONS and 00-START-HERE.
// Run: node --test design/source/routing-cases.test.js
// ROUTING_DIR=<folder> runs the same cases on another copy of the three files (for a before/after run).
// These read the handbook text. They show the wording is there, not that Ghost Code follows it.
const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');

const dir = process.env.ROUTING_DIR || path.join(__dirname, '..', '..');
const read = (f) => fs.readFileSync(path.join(dir, f), 'utf8');
const brief = read('01-GAME-BRIEF-TEMPLATE.md');
const pi = read('PROJECT-INSTRUCTIONS.md');
const start = read('00-START-HERE.md');
const plain = (t) => t.replace(/\*\*/g, '').replace(/`/g, '');
const QUESTION = 'Do height and depth change how you play?';

test('case 1: old platformer, no 1b, stays 2D tiles with no question', () => {
  assert.match(plain(brief), /no 1b answers means 2D, tiles, flat art/);
  assert.match(pi, /do not ask for live 3D models: 2D tiles, flat art/);
  assert.match(pi, /"3D" in the pitch or the references changes nothing/);
});

test('case 2: sprites baked from 3D models stay 2D tiles', () => {
  assert.match(brief, /Sprites baked from 3D models are flat pictures/);
  assert.match(pi, /Sprites baked from 3D models are 2D art/);
});

test('case 3: grid arena with Rules = Grid board gives cells and no gravity', () => {
  assert.match(start, /`Grid board`, units in cells/);
  assert.match(pi, /Grid board: the board handles movement and hits in code[^\n]*no gravity/);
});

test('case 4: free explorer with Rules = 3D space gives metres', () => {
  assert.match(start, /`3D space`, units in metres/);
  assert.match(pi, /3D space: real height and depth, units in metres/);
});

test('case 5: "3D style" with Rules empty asks ONE question, the same words in all three files', () => {
  for (const t of [brief, pi, start]) assert.ok(t.includes(QUESTION));
  assert.match(pi, /ask ONE question/);
});

test('case 6: live 3D written only in 1b Look or Camera also asks the question', () => {
  assert.match(brief, /1b itself asks for live 3D \(Look/);
  assert.match(brief, /Look or Camera written in 1b asks for live 3D and Rules is empty/);
  assert.match(pi, /Look or Camera written in 1b asks for live 3D/);
  assert.match(start, /your 1b Look or Camera asks for live 3D models/);
});

test('case 7: what yes and no give (yes = 3D space; no = Grid board on cells, else 2D tiles)', () => {
  for (const t of [brief, pi, start]) {
    const p = plain(t);
    assert.match(p, /[Yy]es( gives| =) 3D space/);
    assert.match(p, /[Nn]o( gives| =) Grid board[^.]*if (the|your) brief says the game is played on a grid of cells[^.]*otherwise 2D tiles/);
  }
});

test('case 8: an arena brief with Rules empty is not sent straight to Grid board', () => {
  assert.doesNotMatch(start, /arena bomber\): `Grid board`/);
  assert.match(start, /arena bomber with toy 3D models\)?: Ghost Code asks one question/);
});

test('case 9: contradictions are flagged and never picked silently', () => {
  assert.match(brief, /Do not pick silently/);
  assert.match(pi, /Never pick silently/);
  assert.match(plain(brief), /Grid board with "Do height and depth change how you play\?" answered yes is also a contradiction/);
  assert.match(brief, /no gravity, no free 3D movement/);
});

test('case 10: old numbering 1 to 11 and the empty-Units default follow the brief', () => {
  for (let n = 1; n <= 11; n++) assert.match(brief, new RegExp('^## ' + n + '\\. ', 'm'));
  assert.match(plain(brief), /Units empty: the unit that matches Rules/);
  assert.doesNotMatch(brief, /uses 2D tiles, flat art and tiles/);
});

test('no file names a 3D chapter that does not exist (20 and up)', () => {
  for (const t of [pi, start]) assert.doesNotMatch(t, /\b2[0-9]-[A-Z0-9-]+\.md/);
});
