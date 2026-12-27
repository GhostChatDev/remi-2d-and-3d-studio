#!/usr/bin/env node
/* Writes tests/godot/same.json (broken and whole texts and what has to become of them) and ways.json (rooms with a way through them).
   The page and the game read both: they have to agree on every line.     node web/remi/tests/make_same.js */
'use strict';
const fs = require('fs'), path = require('path');
const C = require('../page/choices.js'), R = require('../page/room.js'), W = require('../page/way.js'), all = C.all;
let seed = 20;
const rnd = (n) => { seed = (seed * 1103515245 + 12345) % 2147483648; return Math.floor(seed / 2147483648 * n); };
const signs = Object.keys(all.signs), first = all.room.first;
const wild = () => { let r = first; for (let i = 0; i < 40; i++) r = R.put(r, rnd(60), rnd(24), signs[rnd(signs.length)]).room; return r; };
const junk = first.map((l, y) => l.split('').map((c, x) => ((x * 7 + y * 5) % 11 === 0 ? 'P' : (x + y) % 9 === 0 ? 'f' : (x * y) % 13 === 0 ? 'Z' : c)).join(''));
const castles = all.games.castle.starts, halls = () => { let r = castles.towers.game.room; for (let i = 0; i < 90; i++) r = R.put(r, rnd(120), rnd(24), Object.keys(C.rules('castle').signs)[rnd(12)], 'castle').room; return r; };
const roofs = all.games['run-shoot'].starts, far = C.rules('run-shoot').signs, wet = () => { let r = roofs.yard.game.room; for (let i = 0; i < 90; i++) r = R.put(r, rnd(120), rnd(24), Object.keys(far)[rnd(Object.keys(far).length)], 'run-shoot').room; return r; };
const own = [{ kind: 'run-shoot' }, { kind: 'run-shoot', room: first, gun: { power: 900, rate: -3, kick: '7', bells: 1 }, road: { foes: 3 } }, { kind: 'run-shoot', room: roofs.chimney.game.room, gun: 'x' }, { room: roofs.yard.game.room }, { kind: 'endless-run', room: roofs.yard.game.room }, { room: first.map((l) => l.replace('f', 'B').replace('o', 'y')) },
  { kind: 'run-shoot', room: roofs.yard.game.room.map((l, y) => (y === 5 ? '#' + 'yrBfo'.repeat(23) + 'yB#' : y === 22 ? '#'.repeat(120) : l)) }, { kind: 'run-shoot', room: roofs.yard.game.room.map((l) => l.replace('B', '.')) }];
const inputs = [null, {}, [], 'a', { remi: 1 }, { name: '  the   MOON & sun!! ' }, { name: 'a very long name that does not fit at all' }, { name: 5 }, { name: '森' }, { name: 'Moss Bell' },
  { hero: { look: 'king', main: 'sky', second: 'plaid' } }, { hero: { look: 'tin', main: 'rose', second: 'gold' } }, { hero: 'tin' }, { world: { mood: 'ember', time: 'night' } }, { world: { mood: 1, time: 'never' } },
  { feel: { jump: 1000, air: -5, speed: 33.4, blow: '90', shake: 0 } }, { feel: { jump: 10.5, air: 49.5 } }, { feel: { jump: 1e300, air: -1e300 } }, { sound: { tune: 'clock', music: 11, loud: -1 } }, { sound: { tune: 'none', music: 3.6 } }, { room: [] }, { room: first.slice(1) }, { room: junk }, { room: wild() }, { room: wild() },
  { kind: 'endless-run' }, { remi: 9, kind: 'endless-run', road: { foes: 1000, boxes: -4, spikes: 33.4, holes: '9', bells: 3 } }, { kind: 'moon', road: { foes: 3 } }, { kind: 5, road: 'x' }, { kind: 'constructor' }, { kind: 'endless-run', road: [1], room: junk },
  { room: first.map((l) => l.replace('P', '.')) }, { room: first.map((l) => l.replace('G', '.')) }, { way: [[1, 2, [[3, 4]]], [5, 6]] }, { way: [[1, 2, [[4000, 9000], [-1, -1]]]] }, { way: 'left' }, { way: [[1]] }, { way: [[1, 2, 'x']] },
  { noises: { jump: { kind: 'zap', high: 90 }, hit: { kind: 'boom' }, horn: { kind: 'bell' }, coin: { kind: 'bell', high: '4', long: -9, slide: 1e12, rough: 33.5 }, step: null, land: { kind: 'constructor' } } }, { noises: ['jump'] },
  { moves: { run: [{ at: 3, pose: { lean: 9 } }], fly: [], cheer: [{ at: 1.26, pose: { hand_n: [5, -0.12345] }, ease: 'x', hold: 1 }] } },
  { moves: 'run' }, { moves: [] }, { moves: { fly: [{ at: 1, pose: { lean: 2 } }], run: 'fast', jump: [], ko: [{ at: 1 }, null, 5, [], { at: 'x', pose: { lean: 1 } }], idle: { at: 0, pose: { lean: 1 } } } },
  { moves: { run: [{ at: 40, pose: { lean: 400, hip: [9, -9], blade: 'x', nose: 3, look: [7], wind: [1] }, ease: 'fly', hold: 99 }, { at: 3.14, pose: { lean: -1.23456, foot_n: [0.1, 0.2, 500] } }, { at: 3.1, pose: { lean: 2 } }, { at: -4, pose: { hand_n: [null, 1], air: true, curl: 1e300, stretch: 0 } }] } },
  { moves: { jump: Array.from({ length: 80 }, (_, i) => ({ at: 20 - i * 0.7, pose: { spin: i * 40 - 900, hand_f: [i / 9 - 1, -i] }, ease: ['snap', 'over', 5, null][i % 4], hold: i / 3 - 2 })), sword_1: all.moves.sword_1.keys } }];
const feels = [all.first.feel, { jump: 0, air: 0, speed: 0, blow: 0, shake: 0 }, { jump: 100, air: 100, speed: 100, blow: 100, shake: 100 }, { jump: 37, air: 81, speed: 12, blow: 66, shake: 94 }];

/** Rooms as people draw them: steps, pits with spikes, walls, the light somewhere on the ground. */
function drawn() {
  let r = R.empty(); const put = (x, y, s) => { r = R.put(r, x, y, s).room; };
  for (let i = 0; i < 9 + rnd(8); i++) { const x = 4 + rnd(50), y = 8 + rnd(13), w = 2 + rnd(7), s = rnd(3) ? '#' : '-'; for (let k = 0; k < w; k++) put(x + k, y, s); }
  for (let i = 0; i < 3; i++) { const x = 10 + rnd(45); for (let y = 16 + rnd(4); y < 22; y++) put(x, y, '#'); }
  for (let i = 0; i < 4; i++) { const x = 9 + rnd(46); for (let k = 0; k < 1 + rnd(3); k++) if (R.at(r, x + k, 22) === '#' && R.at(r, x + k, 21) === '.') put(x + k, 21, '^'); }
  const ground = []; for (let y = 4; y < 22; y++) for (let x = 14; x < 58; x++) if (R.at(r, x, y) === '.' && R.at(r, x, y - 1) === '.' && R.at(r, x, y - 2) === '.' && '#-'.includes(R.at(r, x, y + 1))) ground.push([x, y]);
  const far = ground[rnd(ground.length)]; put(far[0], far[1], 'G');
  return r;
}
function main() {
  const same = { clean: inputs.concat(own).map((i) => [i, C.clean(i)]), numbers: feels.map((f) => [f, C.numbers(f)]) }, ways = [];
  for (let i = 0; ways.length < 60 && i < 400; i++) {
    const room = drawn(), feel = { ...all.first.feel, jump: rnd(101), air: rnd(101), speed: rnd(101) }, s = W.find(room, C.numbers(feel), all.body);
    if (s.way && s.way.length > 1) ways.push({ room, feel, way: s.way });
  }
  // A gap of two walls that he just reaches: here it counts that the page rounds like the game (found among 300 rooms).
  const tight = JSON.parse(fs.readFileSync(path.join(__dirname, 'godot/tight.json'), 'utf8'));
  for (const g of tight) ways.push({ room: g.room, feel: g.feel, way: W.find(g.room, C.numbers(g.feel), all.body).way });
  // The beginnings; rooms with foes right on the way (there he fell when he only wanted to show it); a light that one only touches in a jump.
  const hung = R.put(R.empty(), 34, 17, 'G').room, ledge = [[8, 10, 20], [13, 15, 18], [17, 19, 15]].reduce((r, s) => { for (let x = s[0]; x <= s[1]; x++) r = R.put(r, x, s[2], '#').room; return r; }, R.empty());
  let edge = ledge; for (let x = 11; x <= 16; x++) edge = R.put(edge, x, 21, '^').room; edge = R.put(R.put(edge, 14, 17, 'f').room, 18, 14, 'G').room;
  const met = []; for (const w of ways) {
    let q = w.room, k = 0;
    for (const leg of w.way.slice(1, -1)) { const x = Math.floor(leg[0] / 24), y = leg[1] / 24 - 1, d = [1, 0, -1, 2, -2].find((i) => R.at(q, x + i, y) === '.' && '#-'.includes(R.at(q, x + i, y + 1)) && R.at(q, x + i, y - 1) !== '#' && R.at(q, x + i, y - 2) !== '#'); if (d !== undefined && k < 3) { q = R.put(q, x + d, y, 'f').room; k++; } }
    if (k && met.length < 24) met.push(['foes ' + met.length, { remi: 1, room: q, feel: w.feel }]);
  }
  const guarded = (r) => R.put(R.put(R.put(r, 30, 21, 'f').room, 52, 21, 'f').room, 40, 21, '^').room, light = (r) => R.put(r, 55, 21, 'G').room;
  const starts = Object.entries(all.starts).map(([id, s]) => [id, { remi: 1, ...s.game }]).concat(Object.entries(roofs).map(([id, s]) => [id, { kind: 'run-shoot', ...s.game }])).concat(Object.entries(castles).map(([id, s]) => [id, { kind: 'castle', ...s.game }])).concat([['guarded', { remi: 1, room: guarded(light(R.empty())) }], ['three in a row', { remi: 1, room: [44, 47, 50].reduce((r, x) => R.put(r, x, 21, 'f').room, light(R.empty())) }], ['ledge', { remi: 1, room: edge }], ['hung', { remi: 1, room: hung }]], met)
    .map(([id, g]) => { const game = C.clean(g); return { id, game, way: W.find(game.room, C.numbers(game.feel), C.body(game)).way }; });
  for (let i = 0; i < 6; i++) { const g = { kind: 'run-shoot', room: wet() }; same.clean.push([g, C.clean(g)]); }          // last, so that the rooms above stay the same ones
  const lamp = { name: 'My  L\u00e4mp!! of a very long name', x: 9, y: 21.4, colours: ['10142a', 'ffd15c'], rows: ['.00.', '0110'] };      // drawings: whole ones and torn ones
  for (const things of ['x', [], [lamp], [{ ...lamp, x: 900, y: -4, name: 5 }, { ...lamp, x: 'a', name: ' - ' }, null, 7], [{ ...lamp, rows: ['.0', '011'] }, { ...lamp, rows: ['0120'] }, { ...lamp, rows: [5] }, { ...lamp, rows: [''] }, { ...lamp, rows: [] }, { ...lamp, rows: ['0'.repeat(65)] }, { ...lamp, colours: [] },
    { ...lamp, colours: ['FFFFFF', '000000'] }, { ...lamp, colours: ['fff', '000000'] }, { ...lamp, colours: Array(16).fill('ffffff') }, { ...lamp, colours: ['10142a\n', 'ffd15c'] }], Array(9).fill(lamp), [{ ...lamp, colours: Array(15).fill('abcdef'), rows: ['0123456789abcde', '...............'] }]])
    for (const kind of ['side-action', 'castle', 'duel']) { const g = { kind, things }; same.clean.push([g, C.clean(g)]); }
  for (let i = 0; i < 4; i++) { const g = { kind: 'castle', room: halls(), halls: { wings: rnd(130), foes: -rnd(9), harm: 'x' } }; same.clean.push([g, C.clean(g)]); }
  for (const g of [{ kind: 'duel' }, { remi: 9, kind: 'duel', bout: { rival: 1000, health: -4, harm: 33.4, clock: '9', bells: 3 }, road: { foes: 3 } }, { kind: 'castle', bout: { rival: 3 } }]) same.clean.push([g, C.clean(g)]);
  const aims = { aim_f: C.table().aim_f.keys, air_up: [{ at: 9, pose: { lean: 400, reach: 0 } }], run: [{ at: 3, pose: { lean: 9 } }] }; for (const g of [{ kind: 'run-shoot', moves: aims }, { moves: aims }, { kind: 'endless-run', moves: aims }]) same.clean.push([g, C.clean(g)]);
  return { 'starts.json': JSON.stringify(starts).replace(/\},\{"id"/g, '},\n{"id"') + '\n', 'same.json': JSON.stringify(same) + '\n', 'ways.json': JSON.stringify(ways).replace(/\},\{"room"/g, '},\n{"room"') + '\n' };
}
module.exports = main;
if (require.main === module) for (const [name, text] of Object.entries(main())) { fs.writeFileSync(path.join(__dirname, 'godot', name), text); console.log(name, text.length); }
