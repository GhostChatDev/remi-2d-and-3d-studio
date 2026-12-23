'use strict';
/* Own moves without a page: pulling at a joint, putting poses in and taking them out, more and less of a move, and the rules for what comes in.
   node --test web/remi/tests/moves.test.js        What the game makes of it: tests/godot/test_moves.gd */
const test = require('node:test'), assert = require('node:assert');
const C = require('../page/choices.js'), M = require('../page/moves.js'), all = C.all;
const near = (a, b, by = 0.002) => assert.ok(Math.abs(a - b) <= by, `${a} is not ${b}`);
const joints = { hip: [0, -30], neck: [0, -47], head: [2, -58], tip: [40, -30], leg: 30, arm: 20, lower_n: [[5, -38], [10, -30]], lower_f: [[5, -38], [-6, -32]], shin_n: [[-4, -14], [-6, -3]], shin_f: [[4, -14], [6, -3]] };
const whole = () => ({ hip: [0, -0.95], lean: 5, curl: 0, twist: 0, stretch: 1, neck: 0, look: 0, hand_n: [0.4, 0.7], hand_f: [-0.3, 0.7], bend_n: 1, bend_f: 1, grip: 0, blade: 30, reach: 1, spin: 0, air: 0, foot_n: [-0.2, 0, 0], foot_f: [0.2, 0, 0], wind: [0, 0] });

test('a joint goes where it is pulled, and nothing else changes', () => {
  const before = whole(), hand = M.pull(before, 'hand_n', [14, -40], joints);
  near(hand.hand_n[0], 0.4 + 4 / 20); near(hand.hand_n[1], 0.7 - 10 / 20);
  assert.deepStrictEqual(Object.keys(M.changes(before, hand)), ['hand_n']);
  near(M.pull(before, 'neck', [17, -30], joints).lean, 95);                  // from straight up to straight ahead: a quarter
  near(M.pull(before, 'head', [2, -36], joints).neck, 90);                   // a neck bends no further
  near(M.pull(before, 'blade', [10, -60], joints).blade, -60);               // from ahead to straight up: a quarter back
  near(M.pull(before, 'hip', [3, -24], joints).hip[1], -0.75);
  assert.deepStrictEqual(before, whole(), 'what came in stays as it was');
});

test('an arm is no longer than it is, a foot near the floor stands on it, and in the air it does not', () => {
  const far = M.pull(whole(), 'hand_n', [200, -30], joints).hand_n; near(Math.hypot(far[0], far[1]), 0.985);
  assert.strictEqual(M.pull(whole(), 'foot_n', [-9, -4], joints).foot_n[1], 0);
  assert.ok(M.pull(whole(), 'foot_n', [-9, -15], joints).foot_n[1] < -0.3);
  const air = { ...whole(), air: 1, foot_n: [-0.2, -0.5, 0] };
  near(M.pull(air, 'foot_n', [-6, 11], joints).foot_n[1], -0.033);
  assert.strictEqual(M.pull({ ...whole(), grip: 1 }, 'hand_f', [0, -30], joints).grip, 0, 'the far hand lets go');
});

test('the blade turns the short way, also over the edge of the circle', () => {
  const j = { ...joints, tip: [-20, -29] };                                  // points back, a little down: 178 degrees
  near(M.pull({ ...whole(), blade: 178 }, 'blade', [-20, -31], j).blade, 182, 0.5);
});

test('poses go in, move and come out, and never lie on each other', () => {
  const list = M.keys(C.first(), 'jump'), n = list.length;
  const more = M.put(list, 'jump', 5, {}, whole()); assert.strictEqual(more.length, n + 1); assert.deepStrictEqual(more.map((k) => k.at), [-1, 0, 2, 5, 9, 20]);
  assert.deepStrictEqual(M.put(list, 'jump', 9, { lean: 3 }, whole()).find((k) => k.at === 9).pose.lean, 3);
  assert.strictEqual(M.shift(more, 'jump', 3, -10)[3].at, 3); assert.strictEqual(M.shift(more, 'jump', 3, 99)[3].at, 8);
  assert.strictEqual(M.shift(list, 'jump', 0, -1), null, 'before the beginning there is nothing');
  assert.strictEqual(M.take(more, 3).length, n); assert.strictEqual(M.take([more[0]], 0).length, 1, 'the last one stays');
  let full = list; for (let at = 0; at < 21 && full; at++) full = M.put(full, 'jump', at, {}, whole());
  assert.strictEqual(full, null); assert.ok(C.clean({ moves: { jump: list } }).moves.jump.length === n);
});

test('more and less of a move: the ends of a blow stay, feet stay on the ground, everything stays inside its limits', () => {
  for (const clip of Object.keys(all.moves)) for (const by of [1.2, 0.8, 3]) {
    const from = M.keys(C.first(), clip), to = M.grow(from, clip, by), loop = all.moves[clip].loop;
    assert.deepStrictEqual(C.clean({ moves: { [clip]: to } }).moves[clip], to, clip + ' is whole');
    if (!loop) { assert.deepStrictEqual(to[0], from[0]); assert.deepStrictEqual(to[to.length - 1], from[from.length - 1]); }
    from.forEach((k, i) => ['foot_n', 'foot_f'].forEach((f) => { if (k.pose[f] && k.pose[f][1] === 0) assert.strictEqual(to[i].pose[f][1], 0); }));
  }
  const wild = M.grow(M.keys(C.first(), 'sword_1'), 'sword_1', 1.3), mild = M.keys(C.first(), 'sword_1'), spread = (l) => { const v = l.filter((k) => k.pose.lean !== undefined).map((k) => k.pose.lean); return Math.max(...v) - Math.min(...v); };
  assert.ok(spread(wild) > spread(mild));
});

test('what comes in is whole or it does not come in', () => {
  const m = (v) => C.clean({ moves: v }).moves;
  assert.deepStrictEqual(m('run'), {}); assert.deepStrictEqual(m({ fly: [{ at: 0, pose: { lean: 1 } }], run: 'fast', jump: [], ko: [{ at: 1 }], idle: [null, 4] }), {});
  const k = m({ run: [{ at: 40, pose: { lean: 400, hip: [9, 9], blade: 'x', nose: 3 }, ease: 'fly', hold: 99 }, { at: 3.14, pose: { lean: 1 } }, { at: 3.1, pose: { lean: 2 } }, { at: 1, pose: { hip: [1] } }] }).run;
  assert.deepStrictEqual(k, [{ at: 3.1, pose: { lean: 1 }, ease: 'flow', hold: 0 }, { at: 21, pose: { hip: [1.5, -0.1], lean: 180 }, ease: 'flow', hold: 0.5 }]);
  assert.strictEqual(m({ jump: [{ at: -5, pose: { lean: 1 }, hold: 50 }, { at: 4, pose: { lean: 1 } }] }).jump[0].hold, 4.5);
  assert.strictEqual(m({ sword_down: Array.from({ length: 60 }, (_, i) => ({ at: i, pose: { lean: i } })) }).sword_down.length, all.keys);
  const text = JSON.stringify(C.clean({ moves: Object.fromEntries(Object.keys(all.moves).map((c) => [c, all.moves[c].keys])) }));
  assert.ok(text.length < 120000, 'every move of a game fits into one text: ' + text.length); assert.deepStrictEqual(JSON.parse(text), C.read(text));
});

test('one move is changed or given back without touching the others', () => {
  let g = C.change(C.first(), { moves: { run: M.keys(C.first(), 'run') } }); g = C.change(g, { moves: { jump: M.keys(C.first(), 'jump') } });
  assert.deepStrictEqual(Object.keys(g.moves), ['run', 'jump']); assert.ok(M.own(g, 'run'));
  g = C.change(g, { moves: { run: null } }); assert.deepStrictEqual(Object.keys(g.moves), ['jump']);
  const torn = []; C.read(JSON.stringify(g), torn); assert.deepStrictEqual(torn, []);
  C.read(JSON.stringify({ ...g, moves: { jump: 'x' } }), torn); assert.deepStrictEqual(torn, ['moves']);
  const other = (v) => { const out = []; C.read(JSON.stringify({ remi: 1, moves: v }), out); return out; };
  assert.deepStrictEqual(other({ jump: [{ pose: { lean: 5, hip: [0, -0.9] }, at: 1 }, { at: 9, ease: 'snap', pose: { lean: 0 } }] }), [], 'in another order, and with something left out, a move is still whole');
  for (const bad of [{ jump: [{ at: 1, pose: { lean: 500 } }] }, { jump: [{ at: 1, pose: { lean: 5 } }, 7] }, { fly: [] }, { jump: [{ at: 1, pose: { lean: 5, nose: 1 } }] }, { jump: [{ at: 1, pose: { lean: 5 }, ease: 'fly' }] }, { jump: [{ at: 1, pose: { hip: [0] , lean: 1 } }] }]) assert.deepStrictEqual(other(bad), ['moves'], JSON.stringify(bad));
});

test('with the arrow keys one gets along the whole line of time, both ways', () => {
  for (const clip of Object.keys(all.moves)) for (const by of [1, -1]) {
    const list = M.keys(C.first(), clip), low = M.low(clip), last = all.moves[clip].steps - 1, seen = []; let at = by > 0 ? low : last, n = 0;
    while (n++ < 130 && Math.round(at) + by >= low && Math.round(at) + by <= last) { const to = M.step(list, clip, at, Math.round(at) + by); assert.ok((to - at) * by > 0, `${clip}: from ${at} to ${to}`); at = to; seen.push(at); }
    assert.ok(n < 130 && list.filter((k) => k.at > low && k.at < last && k.at % 1 === 0).every((k) => seen.includes(k.at)), clip + ': and every pose is on the way');
  }
});
test('the picture that is shown at a step', () => {
  assert.strictEqual(M.shown([0, 3, 7], 0), 0); assert.strictEqual(M.shown([0, 3, 7], 2.9), 0); assert.strictEqual(M.shown([0, 3, 7], 3), 1); assert.strictEqual(M.shown([0, 3, 7], 30), 2); assert.strictEqual(M.shown([], 4), 0);
});
