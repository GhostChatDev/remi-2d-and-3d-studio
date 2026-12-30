// A bot that plays with the buttons only. It is not clever; it shows that a game can be finished.
// skill 0 to 1: how often it reads a warning in time.
"use strict";
const { game } = require("./game.js");

function play(set, seed, skill = 0.8, seconds = 420) {
  const g = game(seed), { G, step, start, rank, WATER, GROUND, random: rand } = g;
  Object.assign(G.set, set);
  start();
  const K = G.keys, tap = {};
  const press = (k, n = 2) => { if (tap[k] === undefined) tap[k] = n; };
  let stuck = 0, far = 0;
  for (let t = 0; t < seconds * 60; t++) {
    const h = G.h;
    for (const k in tap) { if (tap[k] > 0) { K[k] = true; tap[k]--; } else { K[k] = false; delete tap[k]; } }
    if (G.mode === "won") return { won: true, secs: rank().secs, hurt: G.hurtN, deaths: G.falls || 0 };
    K.right = K.left = false;
    let dir = 1;
    if (G.boss && !G.boss.dead) dir = fightBoss(t, h);
    else dir = walk(t, h);
    if (dir > 0) K.right = true;
    if (dir < 0) K.left = true;
    if (h.x > far + 20) { far = h.x; stuck = 0; } else stuck++;
    if (stuck > 900 && stuck % 300 < 20) { K.right = false; K.left = true; }   // back up and try again
    step();
    G.ev.length = 0;
  }
  return { won: false, x: Math.round(G.h.x), end: G.s.end, boss: G.boss && [G.boss.st, Math.round(G.boss.hp)], deaths: G.falls || 0 };

  function fightBoss(t, h) {
    const b = G.boss, d = b.x - h.x, near = Math.abs(d) < 110, danger = b.red > 0.2 && b.f > 12;
    let dir = Math.sign(d) || 1;
    if (danger && rand() < skill) {
      if (b.st === "thrust") { dir = -dir; if (b.f > 26 && b.f < 32) press("dash"); } else if (b.st === "stamp" || b.st === "ready") dir = -dir;
    }
    const wave = G.waves.find((w) => Math.abs(w.x - h.x) < 95 && Math.sign(h.x - w.x) === w.d);
    if (wave && h.on && rand() < skill) press("jump", 16);
    const shot = G.shots.find((s) => s.foe && Math.hypot(s.x - h.x, s.y - h.y + 46) < 110);
    if (shot && t % 6 === 0) press("blade");
    if (near && !danger) { dir = 0; h.face = Math.sign(d) || 1; if (t % 9 === 0) press("blade"); }
    else if (!near && t % 50 === 0 && !danger) press("shot");
    // the gate is gone: over the water with a low dash
    const ground = G.s.solids.some((s) => !s.gone && !s.one && h.x + dir * 60 > s.x && h.x + dir * 60 < s.x + s.w && s.y < WATER);
    if (b.phase === 2 && h.y > GROUND - 60 && !ground && !h.dash && (h.on || h.vy > 0) && h.y > WATER - 90) press("dash");
    return dir;
  }

  function walk(t, h) {
    const S = G.s.solids;
    let dir = 1;
    const foe = G.s.foes.filter((f) => Math.abs(f.x - h.x) < 170 && Math.abs(f.y + f.h / 2 - (h.y - 46)) < 130).sort((a, b) => Math.abs(a.x - h.x) - Math.abs(b.x - h.x))[0];
    if (foe) {
      const d = foe.x - h.x;
      if (Math.abs(d) < 112) {
        if (foe.st === "warn" && rand() < skill) { dir = -Math.sign(d); if (foe.k === "crab" && foe.f > 16) press("jump", 12); }
        else {
          dir = 0; if (!h.atk) h.face = Math.sign(d) || 1;
          K.up = foe.y + foe.h / 2 < h.y - 90;
          if (t % 10 === 0) press("blade", foe.k === "crab" && rand() < 0.3 ? 40 : 2);
        }
      } else if (G.lock || foe.x > h.x || Math.abs(d) < 100) dir = Math.sign(d) || 1;
    } else {
      K.up = false;
      if (G.lock) { const f = G.s.foes.find((f) => f.arena); if (f) dir = Math.sign(f.x - h.x) || 1; }
    }
    const ahead = h.x + 34 * (dir || 1);
    const footing = S.some((s) => !s.gone && ahead > s.x && ahead < s.x + s.w && s.y >= h.y - 6 && s.y < h.y + 120);
    const wall = S.some((s) => !s.gone && !s.one && ahead + 20 * dir > s.x && ahead + 20 * dir < s.x + s.w && s.y < h.y - 8 && s.y + s.h > h.y - 88);
    if (h.on && dir && (!footing || wall)) press("jump", 18);
    if (h.wall && h.vy > -3) press("jump", 10);
    const shot = G.shots.find((s) => s.foe && Math.abs(s.x - h.x) < 120 && Math.abs(s.y - h.y + 46) < 70);
    if (shot && t % 4 === 0) press(rand() < 0.5 ? "blade" : "jump", 8);
    const below = S.some((s) => !s.gone && h.x + dir * 30 > s.x && h.x + dir * 30 < s.x + s.w && s.y >= h.y - 10 && s.y < h.y + 80);
    if (!h.on && h.vy > 1 && !h.dash && h.y > WATER - 100 && !below) press("dash");
    if (h.on && h.y > GROUND + 20 && !h.dash && dir) press(rand() < 0.6 ? "dash" : "jump", 10);
    return dir;
  }
}
module.exports = { play };
