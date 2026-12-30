"use strict";
const test = require("node:test"), assert = require("node:assert/strict");
const { game } = require("./game.js");

// A flat fight room with the hero standing and nothing else in it.
function room(set = {}, change) {
  const g = game(1, change);
  Object.assign(g.G.set, { rooms: ["arena"] }, set);
  g.start();
  g.G.s.foes.length = 0; g.G.s.arenas.length = 0;
  run(g, 5);
  return g;
}
function run(g, n, keys = {}) {
  let stopped = 0;
  for (let i = 0; i < n; i++) {
    Object.assign(g.G.keys, { left: false, right: false, up: false, jump: false, blade: false, dash: false, shot: false }, keys);
    g.step();
    stopped = Math.max(stopped, g.G.stop);
    g.G.ev.length = 0;
  }
  return stopped;
}
// A foe that stands still in front of the hero and survives anything.
function dummy(g) {
  const h = g.G.h, f = g.makeFoe("pipe", h.x + 60, h.y);
  Object.assign(f, { hp: 999, chill: 999, face: 1 });
  g.G.s.foes.push(f);
  return f;
}

test("the light cuts: 3 to 4 steps to wind up, 2 that touch, at most 6 to recover", () => {
  const { CUTS } = game();
  for (const n of ["slash1", "slash2"]) {
    assert.ok(CUTS[n].up >= 3 && CUTS[n].up <= 4, n);
    assert.equal(CUTS[n].hit, 2, n);
    assert.ok(CUTS[n].back <= 6, n);
  }
  const g = room();
  run(g, 1, { blade: true });
  const a = g.G.h.atk;
  assert.deepEqual([a.n, a.up, a.hit, a.back], ["slash1", 4, 2, 6]);
});

test("hit stop: 3 steps for a light cut, 6 for the third, 8 for the great one", () => {
  const { CUTS } = game();
  assert.deepEqual([CUTS.slash1.stop, CUTS.slash2.stop, CUTS.slash3.stop, CUTS.great.stop], [3, 3, 6, 8]);
  const g = room();
  dummy(g);
  run(g, 1, { blade: true });
  assert.equal(run(g, 8), 3);
});

test("a cut that landed joins the next one early", () => {
  const g = room();
  dummy(g);
  run(g, 1, { blade: true });
  run(g, 6);                                   // wind-up, contact and the stop
  run(g, 1, { blade: true });
  run(g, 3);
  assert.equal(g.G.h.atk.n, "slash2");
});

test("a cut that missed has to recover first", () => {
  const g = room();
  run(g, 1, { blade: true });
  run(g, 5);
  run(g, 1, { blade: true });                  // pressed just after the touching steps, 6 before the end
  run(g, 1);
  assert.equal(g.G.h.atk.n, "slash1");
});

test("a press is remembered for 6 steps", () => {
  const g = room();
  run(g, 1, { jump: true });
  assert.equal(g.G.h.on, false, "the hero left the ground at once");
  const k = room();
  k.G.keys.jump = true; k.G.mode = "title"; k.step();
  assert.equal(k.G.buf.jump, 6);
  k.G.keys.jump = false;
  for (let i = 0; i < 6; i++) k.step();
  assert.equal(k.G.buf.jump, 0);
});

test("after a blow the hero is safe for 48 steps", () => {
  const g = room();
  const h = g.G.h;
  const steam = () => g.G.shots.push({ k: "steam", x: h.x, y: h.y - 46, vx: 0, vy: 0, w: 34, h: 34, life: 2, foe: true });
  steam(); run(g, 1);
  assert.equal(h.hp, h.max - 1);
  assert.equal(h.safe, 48);
  let steps = 0;
  while (h.hp === h.max - 1 && steps < 200) { steam(); run(g, 1); if (!g.G.stop) steps++; }
  assert.ok(steps >= 47 && steps <= 49, `hurt again after ${steps} steps`);
});

// A foe of the fight room, thrown hard at a closed gate.
function thrown(change) {
  const g = room({}, change);
  g.G.lock = { x: 160, w: 900 };
  const out = [];
  for (const [x, push] of [[200, -60], [1020, 60]]) {
    const f = g.makeFoe("gull", x, 250);
    Object.assign(f, { arena: true, push, chill: 40 });
    g.G.s.foes = [f];
    for (let i = 0; i < 40; i++) { run(g, 1); out.push(f.x); }
  }
  return out;
}
const CLAMP = "if (f.arena && G.lock) f.x = clamp(f.x, G.lock.x + 34, G.lock.x + G.lock.w - 34);";

test("a foe cannot leave the closed gates of the fight room", () => {
  for (const x of thrown()) assert.ok(x >= 194 && x <= 1026, `a foe at x ${x}`);
});

test("and it is the line in step() that holds it", () => {
  const out = thrown((s) => { assert.ok(s.includes(CLAMP), "the line moved: say it here again"); return s.replace(CLAMP, ""); });
  assert.ok(out.some((x) => x < 160 || x > 1060));
});
