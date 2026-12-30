// The rules of the game: the hero, the stage, the foes and the boss. 60 steps a second, no drawing in here (art.js draws).
"use strict";
const VH = 540, GROUND = 420, WATER = GROUND + 46;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const hit = (a, b) => a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;

// What can be changed in the studio panel.
const DEFAULTS = {
  element: "ice", speed: 1, jump: 1, health: 8, foes: 1, tough: 1, boss: 1, weather: "snow", hour: "night",
  rooms: ["quay", "canal", "roofs", "pipes", "shaft", "arena", "boss"],
};
const ELEMENTS = {
  ice:   { name: "Ice",   c: ["#4a9fd8", "#9fe2ff", "#e6fbff", "#ffffff"], does: "Hits freeze a foe for a moment.", chill: 50 },
  fire:  { name: "Fire",  c: ["#d8431c", "#ff8a2c", "#ffd36a", "#fff7dc"], does: "Foes keep burning after a hit.", burn: 4 },
  water: { name: "Water", c: ["#1f62c4", "#3fa8f0", "#a4e0ff", "#ffffff"], does: "Every hit pushes foes far away.", push: 2.4, chill: 40 },
  earth: { name: "Earth", c: ["#7a5530", "#c99a5a", "#f0d7a0", "#fff6e0"], does: "Slower, but hits much harder.", power: 1.6, slow: 1.35 },
  wind:  { name: "Wind",  c: ["#2f9c78", "#7fe6b8", "#d4ffe9", "#ffffff"], does: "Longer cuts and a higher jump.", reach: 1.3, lift: 1.1, chill: 34 },
  light: { name: "Light", c: ["#d89a10", "#ffd23c", "#fff2a4", "#ffffff"], does: "Fast cuts that dazzle foes.", quick: 0.78, chill: 24 },
};
const ROOMS = {
  quay:   { name: "Quay", say: "Flat ground and two crabs" },
  canal:  { name: "Canal", say: "Dash over water to freeze it" },
  roofs:  { name: "Roofs", say: "High blocks and lamp gulls" },
  pipes:  { name: "Pipes", say: "Steam shooters on ledges" },
  shaft:  { name: "Shaft", say: "Climb by kicking off walls" },
  arena:  { name: "Fight", say: "The gates close: beat them all" },
  boss:   { name: "Boss", say: "The Lock Heron" },
};

const LIMITS = { speed: [0.7, 1.6], jump: [0.85, 1.4], health: [1, 12], foes: [0, 2], tough: [0.5, 2.5], boss: [0.25, 2.5] };
// Whatever is loaded is checked: only what the panel itself could have made comes in.
function clean(o) {
  const s = { ...DEFAULTS };
  if (!o || typeof o !== "object") return s;
  if (typeof o.element === "string" && Object.hasOwn(ELEMENTS, o.element)) s.element = o.element;
  if (["night", "dusk", "dawn"].includes(o.hour)) s.hour = o.hour;
  if (["snow", "rain", "storm", "clear"].includes(o.weather)) s.weather = o.weather;
  for (const k in LIMITS) if (Number.isFinite(o[k])) s[k] = clamp(o[k], ...LIMITS[k]);
  s.health = Math.round(s.health);
  if (Array.isArray(o.rooms)) {
    let boss = false;
    const r = o.rooms.filter((x) => typeof x === "string" && Object.hasOwn(ROOMS, x)).slice(0, 14).filter((x) => x !== "boss" || (!boss && (boss = true)));
    if (r.length) s.rooms = boss ? [...r.filter((x) => x !== "boss"), "boss"] : r;
  }
  return s;
}

const G = { set: { ...DEFAULTS }, mode: "title", t: 0, keys: {}, last: {}, buf: {}, ev: [] };
const say = (id, x, y, v) => G.ev.push({ id, x, y, v }); // art and sound listen
const EL = () => ELEMENTS[G.set.element] || ELEMENTS.ice;

// ---------- the stage ----------
function build() {
  const s = { solids: [], foes: [], lamps: [], hearts: [], signs: [], arenas: [], decor: [], end: 0, seed: 7 };
  let x = 0;
  const wall = (w) => { s.solids.push({ x: x, y: GROUND - 900, w: w, h: 1200, k: "wall" }); x += w; };
  wall(60);
  let rooms = G.set.rooms.filter((r) => ROOMS[r]);
  if (!rooms.length) rooms = ["quay"];
  rooms.forEach((r, i) => {
    const o = x, g = (dx, y, w, h) => s.solids.push({ x: o + dx, y: GROUND + y, w, h: h || 260, k: h ? "block" : "ground" });
    const board = (dx, y, w, mv) => s.solids.push({ x: o + dx, y: GROUND + y, w, h: 14, k: "board", one: true, mv, x0: o + dx, y0: GROUND + y, ph: (i * 1.7) % 6 });
    const foe = (k, dx, y) => s.foes.push(makeFoe(k, o + dx, GROUND + y));
    const lamp = (dx) => s.lamps.push({ x: o + dx, y: GROUND, on: false });
    const heart = (dx, y) => s.hearts.push({ x: o + dx, y: GROUND + y, got: false });
    const sign = (dx, text) => s.signs.push({ x: o + dx, y: GROUND, text });
    let w = 0;
    if (r === "quay") {
      w = 1500; g(0, 0, 1500); lamp(150); g(560, -62, 170, 62); board(800, -140, 190); g(1180, -54, 130, 54);
      foe("crab", 860, 0); foe("crab", 1400, 0); heart(895, -190);
      if (i === 0) sign(330, "blade");
    }
    if (r === "canal") {
      w = 1720; g(0, 0, 300); lamp(90); sign(210, "ice"); g(800, 0, 130); foe("gull", 620, -190); g(1500, 0, 220); foe("gull", 1230, -210); heart(865, -110);
    }
    if (r === "roofs") {
      w = 1560; g(0, 0, 230); lamp(80); g(330, -80, 210, 340); g(660, -170, 230, 430); board(960, -230, 150, { dy: 60, sp: 0.03 }); g(1180, -90, 210, 350); g(1400, 0, 160);
      foe("gull", 520, -260); foe("crab", 800, -170); foe("gull", 1060, -330); foe("crab", 1330, -90); heart(1035, -330);
    }
    if (r === "pipes") {
      w = 1640; g(0, 0, 420); lamp(80); foe("pipe", 380, 0); board(480, -40, 130, { dx: 110, sp: 0.022 }); g(780, 0, 380); g(960, -110, 200, 110); foe("pipe", 1110, -110); foe("crab", 880, 0);
      g(1290, -50, 350, 310); foe("pipe", 1580, -50); foe("gull", 1300, -260);
    }
    if (r === "shaft") {
      w = 1180; g(0, 0, 640); lamp(90); sign(200, "wall"); g(300, -620, 70, 500); g(560, -430, 80, 430); g(640, -430, 260, 690); foe("gull", 800, -590); foe("crab", 800, -430); g(900, -200, 120, 460); g(1020, 0, 160); heart(590, -500);
    }
    if (r === "arena") {
      w = 1180; g(0, 0, 1180); lamp(80); board(330, -130, 150); board(700, -130, 150);
      s.arenas.push({ x: o + 160, w: 900, wave: -1, done: false, waves: [["crab", "crab"], ["gull", "gull", "pipe"], ["crab", "gull", "crab", "pipe"]] });
    }
    if (r === "boss") {
      w = 1320; g(0, 0, 330); lamp(70); s.solids.push({ x: o + 330, y: GROUND, w: 700, h: 260, k: "gate", floor: true }); g(1030, 0, 290);
      s.boss = { x: o + 160, w: 1100, on: false };
    }
    x += w;
  });
  s.end = x; if (!s.boss) s.flag = x - 90;
  wall(60);
  s.w = x;
  // More or fewer foes than the stage was drawn with.
  const many = G.set.foes;
  if (many < 1) s.foes = s.foes.filter((_, i) => (i * 0.618) % 1 < many);
  if (many > 1) s.foes.push(...s.foes.filter((_, i) => ((i + 1) * 0.618) % 1 < many - 1).map((f) => makeFoe(f.k, f.x + 70, f.y + f.h)));
  return s;
}

function start() {
  const s = build();
  Object.assign(G, { mode: "play", s, t: 0, steps: 0, stop: 0, shake: 0, slow: 0, ice: [], shots: [], bits: [], waves: [], combo: 0, comboT: 0, best: 0, style: 0, hurtN: 0, beat: 0, lock: null, boss: null, over: 0 });
  G.h = { x: 130, y: GROUND, vx: 0, vy: 0, w: 34, h: 92, face: 1, on: true, st: "idle", f: 0, hp: G.set.health, max: G.set.health, en: 4, safe: 0, coy: 0, jumps: 0, dash: 0, dashJ: false, airDash: true, wall: 0, kick: 0, atk: null, hold: 0, chain: 0, chainT: 0, dead: 0, back: { x: 130, y: GROUND }, trail: [] };
  G.cam = { x: 0, y: 0 };
  say("start");
}

// ---------- foes ----------
function makeFoe(k, x, feet) {
  const T = G.set.tough;
  const base = { k, x, y: feet, vx: 0, vy: 0, face: -1, f: 0, st: "walk", hp: 1, safe: 0, chill: 0, burn: 0, flash: 0, x0: x, y0: feet, ph: (x * 0.37) % 6 };
  if (k === "crab") Object.assign(base, { w: 62, h: 46, hp: 6 * T });
  if (k === "gull") { Object.assign(base, { w: 52, h: 34, hp: 3 * T, st: "fly" }); base.y -= 0; }
  if (k === "pipe") Object.assign(base, { w: 44, h: 78, hp: 5 * T, st: "wait" });
  base.y -= base.h; base.y0 = base.y; base.max = base.hp; // y is the top from here on
  return base;
}
const boxOf = (f) => ({ x: f.x - f.w / 2, y: f.y, w: f.w, h: f.h });
const heroBox = () => ({ x: G.h.x - G.h.w / 2, y: G.h.y - G.h.h, w: G.h.w, h: G.h.h - 4 });

function stepFoe(f) {
  const h = G.h, dx = h.x - f.x, far = Math.abs(dx);
  f.f++; if (f.flash) f.flash--; if (f.safe) f.safe--;
  if (f.burn) { f.burn--; if (f.burn % 30 === 0) { f.hp -= 1; say("burn", f.x, f.y + f.h / 2); if (f.hp <= 0) return die(f); } }
  if (f.k !== "gull") { f.vy += 0.7; f.y += f.vy; for (const s of G.s.solids) if (!s.gone && f.x > s.x && f.x < s.x + s.w && f.y + f.h > s.y && f.y + f.h - f.vy <= s.y + 12) { f.y = s.y - f.h; f.vy = 0; f.floor = s; } if (f.y > WATER) return die(f); }
  if (f.push) { f.x += f.push; f.push *= 0.82; if (Math.abs(f.push) < 0.3) f.push = 0; if (f.k === "crab" && f.floor) f.x = clamp(f.x, f.floor.x + 20, f.floor.x + f.floor.w - 20); }
  if (f.chill > 0) { f.chill--; return; }
  if (far > 900) return;
  if (f.k === "crab") {
    if (f.st === "walk") {
      if (far < 330 && Math.abs(h.y - f.y - f.h) < 70) f.face = Math.sign(dx) || 1;
      f.x += f.face * 0.95; const s = f.floor;
      if (s && (f.x < s.x + 34 || f.x > s.x + s.w - 34)) { f.face *= -1; f.x = clamp(f.x, s.x + 34, s.x + s.w - 34); }
      for (const w of G.s.solids) if (!w.one && !w.gone && w !== s && hit(boxOf(f), w)) { f.x -= f.face * 3; f.face *= -1; break; }
      if (far < 125 && Math.abs(h.y - f.y - f.h) < 60 && f.f > 50) { f.st = "warn"; f.f = 0; f.face = Math.sign(dx) || 1; say("warn", f.x, f.y); }
    } else if (f.st === "warn") { if (f.f > 30) { f.st = "snap"; f.f = 0; say("snap", f.x, f.y); } }
    else if (f.st === "snap") { if (f.f < 9) { const s = f.floor; f.x += f.face * 8; if (s) f.x = clamp(f.x, s.x + 30, s.x + s.w - 30); } if (f.f > 44) { f.st = "walk"; f.f = 0; } }
  }
  if (f.k === "gull") {
    if (f.st === "fly") { f.ph += 0.03; f.x = f.x0 + Math.sin(f.ph) * 90; f.y = f.y0 + Math.sin(f.ph * 2.1) * 16; f.face = Math.cos(f.ph) > 0 ? 1 : -1; if (far < 260 && f.f > 80 && h.y > f.y) { f.st = "warn"; f.f = 0; f.face = Math.sign(dx) || 1; say("warn", f.x, f.y); } }
    else if (f.st === "warn") { f.y -= 0.6; if (f.f === 26) { const a = Math.atan2(h.y - 46 - f.y, dx); f.vx = Math.cos(a) * 9; f.vy = Math.sin(a) * 9; } if (f.f > 34) { f.st = "dive"; f.f = 0; say("dive", f.x, f.y); } }
    else if (f.st === "dive") { f.x += f.vx; f.y += f.vy; if (f.f > 34 || f.y > GROUND - 40) { f.st = "rise"; f.f = 0; } }
    else { f.x += (f.x0 - f.x) * 0.03; f.y += (f.y0 - f.y) * 0.04; if (f.f > 80) { f.st = "fly"; f.f = 0; f.ph = 0; f.x0 = f.x; } }
  }
  if (f.k === "pipe") {
    if (far < 560) f.face = Math.sign(dx) || 1;
    if (f.st === "wait") { if (f.f > 70 && far < 560 && Math.abs(h.y - f.y - f.h) < 190) { f.st = "warn"; f.f = 0; say("warn", f.x, f.y); } }
    else if (f.st === "warn") { if (f.f > 36) { f.st = "shoot"; f.f = 0; G.shots.push({ k: "steam", x: f.x + f.face * 34, y: f.y + 26, vx: f.face * 4.4, vy: 0, w: 34, h: 34, life: 150, foe: true }); say("steam", f.x, f.y); } }
    else if (f.f > 30) { f.st = "wait"; f.f = 0; }
  }
  // touching
  if (!["warn"].includes(f.st) || f.k === "crab") if (hit(inset(boxOf(f), 8), heroBox())) hurt(1, Math.sign(h.x - f.x) || 1);
}
const inset = (b, n) => ({ x: b.x + n, y: b.y + n, w: b.w - 2 * n, h: b.h - n });
function die(f) {
  f.gone = true; G.beat++; G.style += 60; say("break", f.x, f.y + f.h / 2, f.k);
  if (G.h.en < 4) G.h.en = Math.min(4, G.h.en + 1);
}

// ---------- blows ----------
const CUTS = {
  slash1: { up: 4, hit: 2, back: 6, dmg: 2, stop: 3, a0: -120, a1: 50, r: 118, move: 2.2, next: "slash2" },
  slash2: { up: 3, hit: 2, back: 6, dmg: 2, stop: 3, a0: 70, a1: -95, r: 122, move: 2.6, next: "slash3" },
  slash3: { up: 5, hit: 3, back: 12, dmg: 4, stop: 6, a0: -200, a1: 75, r: 146, move: 4.2 },
  air: { up: 3, hit: 3, back: 6, dmg: 2, stop: 3, a0: -130, a1: 90, r: 124, move: 0 },
  up: { up: 3, hit: 3, back: 8, dmg: 3, stop: 4, a0: 60, a1: -150, r: 136, move: 0 },
  great: { up: 10, hit: 3, back: 18, dmg: 9, stop: 8, a0: -170, a1: 100, r: 190, move: 6 },
};
function cut(name) {
  const h = G.h, c = CUTS[name], q = (EL().quick || 1) * (EL().slow || 1);
  h.atk = { n: name, f: 0, up: Math.round(c.up * q), hit: c.hit, back: Math.round(c.back * q), c, done: new Set(), landed: false, r: c.r * (EL().reach || 1) };
  h.hold = 0; say(name === "great" ? "great" : "cut", h.x, h.y);
}
// How far the blade is through its turn, 0 to 1: a slow lift, then nearly all of the way in the few steps that touch.
function swing(a) { if (a.f < a.up) return -0.10 * Math.sin((a.f / a.up) * Math.PI / 2); const t = clamp((a.f - a.up + 1) / a.hit, 0, 1); return t < 1 ? t * 0.94 : lerp(0.94, 1, clamp((a.f - a.up - a.hit) / 5, 0, 1)); }
function strike(dmg, box, stop, a) {
  const h = G.h, E = EL(); let any = false;
  for (const f of G.s.foes) {
    if (f.gone || (a && a.done.has(f)) || !hit(box, boxOf(f))) continue;
    if (a) a.done.add(f);
    const front = f.k === "crab" && f.chill <= 0 && f.st !== "snap" && Math.sign(h.x - f.x) === f.face && h.y > f.y + 6;
    if (front && !(a && a.n === "great")) { say("clang", f.x + f.face * 26, f.y + 20); G.stop = 3; h.vx = -h.face * 4; any = true; continue; }
    f.hp -= dmg * (E.power || 1); f.flash = 6; f.push = h.face * (3 + dmg * 0.4) * (E.push || 1); f.chill = Math.max(f.chill, front ? 40 : (E.chill || 14)); if (E.burn) f.burn = 121;
    if (f.k === "gull" && f.st === "dive") f.st = "rise";
    any = true; scored(dmg); say("hit", f.x, f.y + f.h / 2, dmg); if (f.hp <= 0) die(f);
  }
  const b = G.boss;
  if (b && !b.dead && b.st !== "enter" && !(a && a.done.has(b))) for (const part of bossParts(b)) if (hit(box, part)) {
    if (a) a.done.add(b);
    b.hp -= dmg * (E.power || 1) * part.m; b.flash = 5; any = true; scored(dmg); say("hit", clamp(h.x + h.face * 60, part.x, part.x + part.w), clamp(h.y - 60, part.y, part.y + part.h), dmg);
    if (b.hp <= 0) bossDies(b); break;
  }
  for (const s of G.shots) if (s.foe && !s.gone && a && hit(box, { x: s.x - s.w / 2, y: s.y - s.h / 2, w: s.w, h: s.h })) { if (s.k === "steam" || s.k === "feather") { s.gone = true; say("clang", s.x, s.y); any = true; G.style += 20; } }
  if (any) { G.stop = Math.max(G.stop, stop); if (a) a.landed = true; if (dmg >= 8) G.shake = 10; }
  return any;
}
function scored(d) { G.combo++; G.comboT = 110; G.best = Math.max(G.best, G.combo); G.style += 10 + Math.min(G.combo, 20) + d * 2; const h = G.h; h.hits = (h.hits || 0) + 1; if (h.hits % 4 === 0 && h.en < 4) h.en++; }
function hurt(n, dir) {
  const h = G.h; if (h.safe || h.dead || h.dash > 5 && h.dash < 16 && h.on) return false;
  h.hp -= n; h.safe = 48; h.atk = null; h.hold = 0; h.vx = dir * 6; h.vy = -6; h.on = false; h.st = "hurt"; h.f = 0; h.stun = 18; h.dash = 0; G.stop = 6; G.shake = 9; G.combo = 0; G.hurtN++; say("hurt", h.x, h.y - 50);
  if (h.hp <= 0) { h.dead = 1; G.slow = 50; say("fall", h.x, h.y); }
  return true;
}

// ---------- the hero ----------
const want = (k) => (G.buf[k] || 0) > 0;
const used = (k) => (G.buf[k] = 0);
function stepHero() {
  const h = G.h, K = G.keys, S = G.set, E = EL();
  h.f++;
  if (h.safe) h.safe--; if (h.chainT) h.chainT--;
  if (h.dead) { h.dead++; h.vy += 0.6; h.vx *= 0.94; move(h); if (h.dead > 100) { if (G.boss) { G.boss = null; bossRoomBack(); } G.lock = null; for (const a of G.s.arenas) if (!a.done) { a.wave = -1; a.open = true; } G.s.foes = G.s.foes.filter((f) => !f.arena); G.s.solids = G.s.solids.filter((s) => s.k !== "bars"); Object.assign(h, { x: h.back.x, y: h.back.y, vx: 0, vy: 0, dead: 0, hp: h.max, en: 4, safe: 90, st: "idle", stun: 0 }); G.falls = (G.falls || 0) + 1; G.shots = []; G.waves = []; say("again"); } return; }
  if (h.stun) { h.stun--; h.vy += 0.62; move(h); return; }
  let dir = (K.right ? 1 : 0) - (K.left ? 1 : 0);
  const run = 5.1 * S.speed, a = h.atk;
  if (h.kick) { h.kick--; dir = h.face; }
  // dash
  if (want("dash") && !h.dash && (h.on || h.airDash || h.wall) && !(a && a.f < a.up && a.n === "great")) {
    used("dash"); if (h.wall) h.face = -h.wall; else if (dir) h.face = dir;
    h.dash = 18; h.atk = null; if (!h.on) h.airDash = false; h.dashJ = true; h.vy = 0; say("dash", h.x, h.y);
  }
  if (h.dash) {
    h.dash--; h.vx = h.face * 10.2 * Math.sqrt(S.speed); if (!h.on) h.vy = 0;
    freeze(h); if (!h.dash) h.vx = h.face * run; if (G.steps % 3 === 0) h.trail.push({ x: h.x, y: h.y, face: h.face, st: "dash", i: 0, t: 14 });
  } else {
    const top = h.dashJ && !h.on ? 8.6 * Math.sqrt(S.speed) : run, slow = a && h.on && !h.hold ? (a.f < a.up + a.hit ? 0.25 : 0.55) : 1;
    if (dir && !(a && h.on && a.n === "great")) { h.vx += clamp(dir * top * slow - h.vx, -1.5, 1.5); if (!a) h.face = dir; } else h.vx *= h.on ? 0.7 : 0.94;
    if (h.on) h.dashJ = false;
    if (a && a.f === a.up) h.vx += h.face * a.c.move * 1.4;
  }
  // jump
  h.coy = h.on ? 7 : Math.max(0, h.coy - 1);
  if (want("jump")) {
    if (h.coy) { used("jump"); h.vy = -13.4 * S.jump * (E.lift || 1); h.on = false; h.coy = 0; if (h.dash) { h.dash = 0; h.dashJ = true; } if (h.atk && h.atk.f > h.atk.up) h.atk = null; say("jump", h.x, h.y); }
    else if (h.wall) { used("jump"); h.face = -h.wall; h.vx = h.face * 7.5; h.vy = -12.6 * S.jump; h.kick = 9; h.dashJ = K.dash; h.airDash = true; say("kick", h.x + h.wall * 18, h.y - 30); h.wall = 0; }
  }
  if (!K.jump && h.vy < -4.5 && !h.kick) h.vy = lerp(h.vy, -4.5, 0.45);
  if (!h.dash) h.vy = Math.min(h.vy + (h.vy > 0 ? 0.72 : 0.62), 13);
  if (h.wall && h.vy > 2.4 && !h.dash) { h.vy = 2.4; if (h.f % 6 === 0) say("scrape", h.x + h.wall * 18, h.y - 20); }
  // blade
  if (a) {
    a.f++;
    if (a.f > a.up - 1 && a.f <= a.up + a.hit) { const r = a.r, up = a.n === "up", big = a.n === "great" || a.n === "slash3"; strike(a.c.dmg, { x: big ? h.x - r * 0.75 + h.face * r * 0.35 : h.face > 0 ? h.x - 18 : h.x - r + 18, y: h.y - 56 - r * (up ? 1.1 : 0.72), w: big ? r * 1.5 : r, h: r * (up ? 1.6 : 1.35) }, a.c.stop, a); }
    const open = a.landed ? a.up + a.hit : 999; // the next cut joins on only when this one landed
    if (want("blade") && a.f >= open && a.c.next && h.on) { used("blade"); cut(K.up ? "up" : a.c.next); }
    else if (a.f >= a.up + a.hit + a.back) { h.atk = null; h.chain = a.c.next; h.chainT = 12; }
  } else if (want("blade")) { used("blade"); if (h.dash) h.dash = 0; if (h.wall) h.face = -h.wall; cut(K.up ? "up" : !h.on ? "air" : (h.chainT && h.chain) || "slash1"); }
  // hold: the great cut
  if (K.blade && !(h.atk && h.atk.f < h.atk.up + h.atk.hit)) { h.hold++; if (h.hold === 34) say("ready", h.x, h.y - 50); }
  else if (!K.blade) { if (h.hold >= 34) cut("great"); h.hold = 0; }
  // needle
  if (want("shot") && !h.atk) { used("shot"); if (h.en >= 1) { h.en--; h.shoot = 14; if (h.wall) h.face = -h.wall; G.shots.push({ k: "needle", x: h.x + h.face * 34, y: h.y - 62, vx: h.face * 14, vy: 0, w: 44, h: 14, life: 60 }); say("needle", h.x, h.y - 60); } else say("empty"); }
  if (h.shoot) h.shoot--;
  h.wall = 0;
  move(h, dir);
  if (h.y > WATER + 26) { say("splash", h.x, WATER); h.vy = 0; const p = h.safePt || h.back; if (h.hp > 1) { h.hp--; G.hurtN++; Object.assign(h, { x: p.x, y: p.y - 2, vx: 0, vy: 0, safe: 80, dash: 0, atk: null }); G.combo = 0; } else { h.hp = 0; h.dead = 60; } }
  h.trail = h.trail.filter((q) => --q.t > 0);
  // what the hero shows
  const st = h.atk ? h.atk.n : h.shoot ? "shoot" : h.dash ? "dash" : h.wall ? "wall" : !h.on ? (h.vy < -2.5 ? "jump" : h.vy < 2.5 ? "apex" : "fall") : h.landT ? "land" : Math.abs(h.vx) > 1 && dir ? "run" : "idle";
  if (h.landT) h.landT--;
  if (st !== h.st) { h.st = st; h.f = 0; }
  if (st === "run") { h.way = (h.way || 0) + Math.abs(h.vx); if (Math.floor(h.way / 88) !== Math.floor((h.way - Math.abs(h.vx)) / 88)) say("step", h.x, h.y); }
}
function move(h, dir) {
  const S = G.s.solids, was = h.on, lx = G.lock;
  h.x += h.vx;
  if (lx) h.x = clamp(h.x, lx.x + 20, lx.x + lx.w - 20);
  for (const s of S) { if (s.one || s.gone) continue; const b = heroBox(); if (hit(b, s) && h.y > s.y + 8) { if (h.x < s.x + s.w / 2) { h.x = s.x - h.w / 2; if (dir > 0 || h.dash) h.wall = 1; } else { h.x = s.x + s.w + h.w / 2; if (dir < 0 || h.dash) h.wall = -1; } h.vx = 0; if (h.dash && !h.on) h.dash = 0; } }
  if (h.on) h.wall = 0;
  const y0 = h.y; h.y += h.vy; h.on = false;
  const land = (top, s) => { if (!was && h.vy > 4) { h.landT = 6; say("land", h.x, top); } h.y = top; h.vy = 0; h.on = true; h.airDash = true; if (s) { if (s.vx) h.x += s.vx; if (s.vy) h.y = top; if (!s.one && !s.melt && s.w > 90) h.safePt = { x: clamp(h.x, s.x + 40, s.x + s.w - 40), y: s.y }; } };
  for (const s of S) { if (s.gone) continue; if (h.x + h.w / 2 - 6 > s.x && h.x - h.w / 2 + 6 < s.x + s.w) { if (h.vy >= 0 && h.y >= s.y && y0 <= s.y + 10 + Math.abs(s.vy || 0)) land(s.y, s); else if (!s.one && h.vy < 0 && h.y - h.h < s.y + s.h && y0 - h.h >= s.y + s.h - 14) { h.y = s.y + s.h + h.h; h.vy = 0; } } }
  if (!h.on && h.vy >= 0) for (const i of G.ice) if (i.t > 0 && h.x + 12 > i.x && h.x - 12 < i.x + i.w && h.y >= WATER - 6 && y0 <= WATER + 10) { land(WATER - 6); break; }
  if (was && !h.on && h.vy > 0 && !h.dash) h.vy = Math.min(h.vy, 1.4);
}
// The hero's own trick: a low dash over water freezes it.
function freeze(h) {
  if (h.y < WATER - 120 || h.y > WATER + 14) return;
  const x = Math.floor((h.x + h.face * 26) / 24) * 24;
  for (const c of [x, x - h.face * 24]) {
    if (G.s.solids.some((s) => !s.one && !s.gone && c + 12 > s.x && c + 12 < s.x + s.w && s.y < WATER + 5)) continue;
    const had = G.ice.find((i) => i.x === c);
    if (had) had.t = 170; else { G.ice.push({ x: c, w: 24, t: 170, a: 0 }); say("freeze", c + 12, WATER); }
  }
}

// ---------- the Lock Heron ----------
function bossStart(r) {
  const T = G.set.boss;
  G.boss = { x: r.x + r.w - 230, y: GROUND, face: -1, hp: 100 * T, max: 100 * T, st: "enter", f: 0, neck: { x: -60, y: -250 }, aim: { x: 0, y: 0 }, leg: 0, wing: 0, crouch: 0, red: 0, phase: 1, n: 0, flash: 0, r };
  G.lock = { x: r.x, w: r.w }; say("boss");
}
function bossRoomBack() { for (const s of G.s.solids) if (s.k === "gate") { s.gone = false; s.sink = 0; s.y = GROUND; } G.s.boss.on = false; }
function bossParts(b) {
  const hx = b.x + b.neck.x, hy = b.y + b.neck.y;
  return [ { x: hx - 34, y: hy - 26, w: 68, h: 54, m: 1.25 }, { x: b.x - 74, y: b.y - 238 + b.crouch, w: 148, h: 112, m: 1 }, { x: b.x - 34, y: b.y - 126, w: 68, h: 122, m: 0.55 } ];
}
const headAt = (b) => ({ x: b.x + b.neck.x, y: b.y + b.neck.y });
function bossDies(b) { b.dead = 1; b.hp = 0; b.st = "dead"; b.f = 0; G.slow = 70; G.shake = 26; G.shots = []; G.waves = []; say("bossdead", b.x, b.y - 180); }
function stepBoss(b) {
  const h = G.h, L = b.r.x + 90, R = b.r.x + b.r.w - 90, fast = b.phase === 2 ? 0.9 : 1, go = (s) => { b.st = s; b.f = 0; };
  b.f++; if (b.flash) b.flash--;
  const rest = { x: b.face * 62, y: -286 + Math.sin(G.steps * 0.05) * 5 + b.crouch };
  const neck = (p, k) => { b.neck.x += (p.x - b.neck.x) * k; b.neck.y += (p.y - b.neck.y) * k; };
  b.red = Math.max(0, b.red - 0.08); b.wing += ((b.st === "gust" || b.st === "leap" || b.st === "rise") ? 1 - b.wing : -b.wing) * 0.12; b.leg += ((b.st === "stamp" && b.f < 30 * fast) ? 1 - b.leg : -b.leg) * 0.25; b.crouch += ((b.st === "ready" ? 46 : 0) - b.crouch) * 0.2;
  if (b.dead) { b.dead++; if (b.dead % 9 === 0 && b.dead < 110) say("burst", b.x + Math.sin(b.dead) * 70, b.y - 120 - Math.cos(b.dead * 1.7) * 100); if (b.dead > 40) b.y += 1.1; if (b.dead === 170) { G.mode = "won"; G.wonAt = G.steps; G.lock = null; say("won"); } return; }
  if (b.phase === 1 && b.hp < b.max * 0.5 && ["idle"].includes(b.st)) { b.phase = 2; go("rise"); say("gate"); G.shake = 20; }
  if (b.st === "enter") { neck(rest, 0.1); if (b.f === 40) say("cry", b.x, b.y - 280); if (b.f > 80) go("idle"); return; }
  if (b.st === "idle") {
    neck(rest, 0.12); b.face = h.x < b.x ? -1 : 1;
    if (b.f > 56 * fast) { const far = Math.abs(h.x - b.x), list = b.phase === 1 ? ["thrust", "stamp", "thrust", "gust", "ready"] : ["thrust", "gust", "ready", "thrust", "stamp", "ready"]; let s = list[b.n++ % list.length]; if (s === "thrust" && far > 420) s = "gust"; go(s); say("sign", headAt(b).x, headAt(b).y, s); }
  } else if (b.st === "thrust") {
    const up = Math.round(34 * fast);
    if (b.f < up) { b.red = 1; neck({ x: -b.face * 6, y: -300 }, 0.12); if (b.f < up - 9) { b.aim = { x: clamp(h.x - b.x, -400, 400), y: clamp(h.y - 40 - b.y, -200, -14) }; b.face = Math.sign(b.aim.x) || b.face; } }
    else if (b.f < up + 8) { neck(b.aim, 0.55); if (b.f === up) say("thrust", b.x, b.y - 200); const p = headAt(b); if (hit({ x: p.x - 38, y: p.y - 24, w: 76, h: 52 }, heroBox())) hurt(1, b.face); if (b.f === up + 5) { G.shake = 8; say("land", p.x, b.y); } }
    else if (b.f < up + 52) neck(b.aim, 0.3); else go("idle");
  } else if (b.st === "stamp") {
    const up = Math.round(32 * fast); neck(rest, 0.1); if (b.f < up) b.red = 1;
    if (b.f === up) { G.shake = 14; say("stamp", b.x, b.y); if (h.on && Math.abs(h.x - b.x) < 90) hurt(1, Math.sign(h.x - b.x) || 1); const y = b.phase === 2 ? WATER : GROUND; for (const d of [-1, 1]) G.waves.push({ x: b.x + d * 40, y, d, t: 0, v: 5.6 }); }
    if (b.f > up + 34) go("idle");
  } else if (b.st === "gust") {
    const up = Math.round(36 * fast); neck({ x: b.face * 30, y: -310 }, 0.1); if (b.f < up) b.red = 1;
    const n = b.phase === 2 ? 7 : 5; if (b.f >= up && (b.f - up) % 6 === 0 && (b.f - up) / 6 < n) { const k = (b.f - up) / 6, a = Math.atan2(h.y - 50 - (b.y - 220), h.x - b.x) + (k - (n - 1) / 2) * 0.17; G.shots.push({ k: "feather", x: b.x + b.face * 60, y: b.y - 220, vx: Math.cos(a) * 6.4, vy: Math.sin(a) * 6.4, w: 30, h: 16, life: 130, foe: true }); say("feather", b.x, b.y - 220); }
    if (b.f > up + 60) go("idle");
  } else if (b.st === "ready") { b.red = 1; neck({ x: b.face * 40, y: -240 }, 0.15); if (b.f > 30 * fast) { b.to = clamp(b.x < (L + R) / 2 ? R - 130 : L + 130, L, R); if (b.phase === 2) b.to = clamp(h.x, L + 60, R - 60); b.from = b.x; go("leap"); say("leap", b.x, b.y); } }
  else if (b.st === "leap") { const n = 46, t = b.f / n; b.x = lerp(b.from, b.to, t); b.y = GROUND - Math.sin(t * Math.PI) * 210; neck({ x: b.face * 80, y: -260 }, 0.2); if (b.f > 8 && hit({ x: b.x - 46, y: b.y - 110, w: 92, h: 108 }, heroBox()) && t > 0.55) hurt(1, Math.sign(h.x - b.x) || 1); if (b.f >= n) { b.y = GROUND; G.shake = 16; say("stamp", b.x, b.y); for (const d of [-1, 1]) G.waves.push({ x: b.x + d * 40, y: b.phase === 2 ? WATER : GROUND, d, t: 0, v: 5 }); go("idle"); b.f = -14; } }
  else if (b.st === "rise") { neck({ x: b.face * 20, y: -330 }, 0.1); for (const s of G.s.solids) if (s.k === "gate" && s.x > b.r.x && b.f > 50) { s.sink = (s.sink || 0) + 1.6; s.y = GROUND + s.sink; if (s.sink > 120) s.gone = true; } if (b.f === 50) { say("gateopen", b.x, GROUND); G.s.hearts.push({ x: b.r.x + 90, y: GROUND - 100, got: false }, { x: b.r.x + b.r.w - 130, y: GROUND - 100, got: false }); } if (b.f > 130) go("idle"); }
}

// ---------- one step of everything ----------
function step() {
  G.t++;
  for (const k of ["jump", "blade", "dash", "shot"]) { if (G.keys[k] && !G.last[k]) G.buf[k] = 6; else if (G.buf[k]) G.buf[k]--; G.last[k] = G.keys[k]; }
  if (G.mode !== "play") return;
  if (G.stop > 0) { G.stop--; return; }
  if (G.slow > 0) { G.slow--; if (G.slow % 3) return; }
  G.steps++; if (G.shake > 0) G.shake *= 0.88;
  for (const s of G.s.solids) if (s.mv) { const p = G.steps * s.mv.sp + s.ph, nx = s.x0 + Math.sin(p) * (s.mv.dx || 0), ny = s.y0 + Math.sin(p) * (s.mv.dy || 0); s.vx = nx - s.x; s.vy = ny - s.y; s.x = nx; s.y = ny; }
  stepHero();
  const h = G.h;
  for (const f of G.s.foes) if (!f.gone) { stepFoe(f); if (f.arena && G.lock) f.x = clamp(f.x, G.lock.x + 34, G.lock.x + G.lock.w - 34); }
  G.s.foes = G.s.foes.filter((f) => !f.gone);
  for (const s of G.shots) {
    s.x += s.vx; s.y += s.vy; if (--s.life < 0) s.gone = true;
    const b = { x: s.x - s.w / 2, y: s.y - s.h / 2, w: s.w, h: s.h };
    if (s.foe) { if (hit(inset(b, 4), heroBox()) && hurt(1, Math.sign(s.vx) || 1)) s.gone = true; } else if (strike(1.5, b, 1, null)) { s.gone = true; say("shard", s.x, s.y); }
    if (!s.gone && s.k !== "steam") for (const w of G.s.solids) if (!w.one && !w.gone && hit(inset(b, 4), w)) { s.gone = true; say("shard", s.x, s.y); break; }
  }
  G.shots = G.shots.filter((s) => !s.gone);
  for (const w of G.waves) { w.t++; w.x += w.d * w.v; if (hit({ x: w.x - 20, y: w.y - 58, w: 40, h: 58 }, heroBox())) hurt(1, w.d); if (w.t > 150 || w.x < G.cam.x - 200 || w.x > G.cam.x + 1500) w.gone = true; }
  G.waves = G.waves.filter((w) => !w.gone);
  for (const i of G.ice) { i.a = Math.min(1, i.a + 0.2); i.t--; if (i.t === 50 && G.steps % 2) say("crack", i.x + 12, WATER); if (i.t === 0) say("melt", i.x + 12, WATER); }
  G.ice = G.ice.filter((i) => i.t > 0);
  if (G.comboT > 0 && --G.comboT === 0) G.combo = 0;
  for (const l of G.s.lamps) if (!l.on && Math.abs(h.x - l.x) < 40 && Math.abs(h.y - l.y) < 60) { l.on = true; h.back = { x: l.x, y: l.y }; if (h.hp < h.max) h.hp++; say("lamp", l.x, l.y - 110); }
  for (const c of G.s.hearts) if (!c.got && Math.abs(h.x - c.x) < 34 && Math.abs(h.y - 46 - c.y) < 52) { c.got = true; h.hp = Math.min(h.max, h.hp + 2); say("heart", c.x, c.y); }
  for (const a of G.s.arenas) if (!a.done) {
    if (a.wave < 0 && h.x > a.x + 120 && h.x < a.x + a.w && h.on) { G.lock = { x: a.x, w: a.w }; a.wave = 0; for (const x of [a.x - 26, a.x + a.w]) G.s.solids.push({ x, y: GROUND - 400, w: 26, h: 400, k: "bars", b: 0 }); spawn(a); say("gate"); }
    else if (a.wave >= 0 && !G.s.foes.some((f) => f.arena)) { a.wave++; if (a.wave >= a.waves.length) { a.done = true; G.lock = null; G.s.solids = G.s.solids.filter((s) => s.k !== "bars"); say("open", h.x, h.y); G.style += 300; } else spawn(a); }
  }
  const br = G.s.boss; if (br && !br.on && h.x > br.x + 130) { br.on = true; bossStart(br); }
  if (G.boss) stepBoss(G.boss);
  if (G.s.flag && h.x > G.s.flag && h.on) { G.mode = "won"; G.wonAt = G.steps; say("won"); }
}
function spawn(a) { a.waves[a.wave].forEach((k, i, all) => { const x = a.x + 90 + ((a.w - 180) * (i + 0.5)) / all.length, f = makeFoe(k, Math.abs(x - G.h.x) < 130 ? x + 200 : x, k === "gull" ? GROUND - 210 : GROUND); f.x = clamp(f.x, a.x + 60, a.x + a.w - 60); f.x0 = f.x; f.arena = true; f.chill = 26; f.born = 26; G.s.foes.push(f); say("puff", f.x, f.y + f.h / 2); }); }
function rank() {
  const secs = G.wonAt / 60, par = 26 * G.set.rooms.length, p = clamp(1.4 - secs / par / 1.6, 0, 1) * 25 + clamp(1 - G.hurtN / 12, 0, 1) * 25 + clamp(G.style / (330 * G.set.rooms.length), 0, 1) * 30 + clamp(G.best / 18, 0, 1) * 20 - (G.falls || 0) * 6;
  return { p: Math.round(clamp(p, 0, 100)), r: p >= 88 ? "S" : p >= 72 ? "A" : p >= 54 ? "B" : "C", secs };
}
