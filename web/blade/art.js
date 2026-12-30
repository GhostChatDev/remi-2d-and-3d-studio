// Everything you see. All of it is drawn by code, only the hero comes from a sheet (hero.webp and hero.json).
"use strict";
const HOURS = {
  night: { sky: ["#0b1638", "#1b3566", "#3d6a94"], moon: "#f4f1da", far: "#1c335f", mid: "#13254a", near: "#0d1a36", lit: "#ffcf7a", stone: ["#33476e", "#22335a", "#18264a"], cap: "#dcecff", water: ["#1c5b86", "#0c2f56"], glow: 1 },
  dusk:  { sky: ["#3a2458", "#a04a6c", "#f29a68"], moon: "#ffe3b0", far: "#6d3e6c", mid: "#472a56", near: "#2f1d42", lit: "#ffdf8a", stone: ["#6c5578", "#4c3b62", "#33274c"], cap: "#ffe9e4", water: ["#a65d78", "#472c5a"], glow: 0.8 },
  dawn:  { sky: ["#5f93c4", "#a9cfe2", "#fbe5c4"], moon: "#fffdf0", far: "#8fb2cb", mid: "#5f89a8", near: "#406985", lit: "#fff0b8", stone: ["#7d99ad", "#5d7b93", "#45627b"], cap: "#ffffff", water: ["#5fa9bf", "#2f718f"], glow: 0.35 },
};
const DANGER = "#ff4a4a", INK = "#0a1022";
let cv, cx, VW = 960, SC = 1, sheet = null, sheetData = null;
const cache = new Map();
const rnd = (n) => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
const H = () => HOURS[G.set.hour] || HOURS.night;
function pic(key, w, h, draw) {
  key = `${key}|${SC.toFixed(2)}`; let c = cache.get(key);
  if (!c) { c = document.createElement("canvas"); c.width = Math.max(1, Math.ceil(w * SC)); c.height = Math.max(1, Math.ceil(h * SC)); const x = c.getContext("2d"); x.scale(SC, SC); draw(x, w, h); c.w = w; c.h = h; if (cache.size > 160) cache.clear(); cache.set(key, c); }
  return c;
}
const put = (c, x, y) => cx.drawImage(c, x, y, c.w, c.h);
function glow(x, y, r, colour, a) {
  if (a <= 0.01) return;
  const c = pic("glow" + colour, 128, 128, (g) => { const q = g.createRadialGradient(64, 64, 0, 64, 64, 64); q.addColorStop(0, colour); q.addColorStop(0.35, colour + "88"); q.addColorStop(1, colour + "00"); g.fillStyle = q; g.fillRect(0, 0, 128, 128); });
  cx.globalCompositeOperation = "lighter"; cx.globalAlpha = Math.min(1, a); cx.drawImage(c, x - r, y - r, r * 2, r * 2); cx.globalAlpha = 1; cx.globalCompositeOperation = "source-over";
}
const path = (g, pts, close) => { g.beginPath(); pts.forEach((p, i) => (i ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1]))); if (close !== false) g.closePath(); };
function shape(g, pts, fill, line = 2.4) { path(g, pts); if (line) { g.lineWidth = line; g.strokeStyle = INK; g.lineJoin = "round"; g.stroke(); } g.fillStyle = fill; g.fill(); }
function disc(g, x, y, rx, ry, fill, line = 2.4, a = 0) { g.beginPath(); g.ellipse(x, y, rx, ry, a, 0, 7); if (line) { g.lineWidth = line; g.strokeStyle = INK; g.stroke(); } g.fillStyle = fill; g.fill(); }
function limb(g, pts, w, fill) { g.lineCap = g.lineJoin = "round"; path(g, pts, false); g.lineWidth = w + 4.5; g.strokeStyle = INK; g.stroke(); g.lineWidth = w; g.strokeStyle = fill; g.stroke(); }

// ---------- far away ----------
function sky() {
  const h = H(), c = pic("sky" + G.set.hour + VW, VW, VH, (g, w) => {
    const q = g.createLinearGradient(0, 0, 0, VH); h.sky.forEach((s, i) => q.addColorStop(i / 2, s)); g.fillStyle = q; g.fillRect(0, 0, w, VH);
    if (G.set.hour === "night") for (let i = 0; i < 150; i++) { g.globalAlpha = 0.25 + rnd(i + 5) * 0.7; g.fillStyle = "#e9f3ff"; const s = rnd(i + 9) > 0.93 ? 2.4 : 1.3; g.fillRect(rnd(i) * w, rnd(i + 40) ** 1.5 * 330, s, s); } g.globalAlpha = 1;
    const mx = w * 0.72, my = 130; const m = g.createRadialGradient(mx, my, 30, mx, my, 230); m.addColorStop(0, h.moon + "77"); m.addColorStop(1, h.moon + "00"); g.fillStyle = m; g.fillRect(0, 0, w, VH);
    disc(g, mx, my, 56, 56, h.moon, 0); g.globalAlpha = 0.13; for (const [x, y, r] of [[-18, -14, 13], [16, 8, 17], [-8, 24, 8], [26, -22, 7]]) disc(g, mx + x, my + y, r, r, "#7a86a8", 0); g.globalAlpha = 1;
    for (let i = 0; i < 9; i++) { const x = rnd(i + 70) * w, y = 60 + rnd(i + 71) * 230, l = 90 + rnd(i + 72) * 190; g.globalAlpha = 0.10; g.fillStyle = h.moon; for (let k = 0; k < 4; k++) { g.beginPath(); g.ellipse(x + (k - 1.5) * l * 0.22, y + (k % 2) * 5, l * 0.3, 7 + rnd(i + k) * 7, 0, 0, 7); g.fill(); } } g.globalAlpha = 1;
  });
  put(c, 0, 0);
}
function layer(key, tile, speed, base, draw) {
  const off = ((-G.cam.x * speed) % tile + tile) % tile - tile, y = base - G.cam.y * speed;
  for (let x = off, n = 0; x < VW; x += tile, n++) put(pic(key + G.set.hour, tile, 460, draw), Math.round(x * SC) / SC, y);
}
function roofs(g, w, colour, lit, many, high, seed) {
  for (let i = 0; i < many; i++) {
    const bw = w / many, x = i * bw, t = 460 - high * (0.45 + rnd(i + seed) * 0.55), k = rnd(i + seed + 3);
    const q = g.createLinearGradient(0, t - 60, 0, 460); q.addColorStop(0, colour); q.addColorStop(1, colour); g.fillStyle = q; g.fillRect(x, t, bw + 1, 460 - t);
    if (k < 0.45) { path(g, [[x - 5, t], [x + bw / 2, t - 24 - k * 60], [x + bw + 5, t]]); g.fill(); } else if (k < 0.72) { path(g, [[x + bw * 0.2, t], [x + bw * 0.2, t - 46], [x + bw * 0.5, t - 104], [x + bw * 0.8, t - 46], [x + bw * 0.8, t]]); g.fill(); g.fillRect(x + bw * 0.5 - 1, t - 122, 2, 20); } else { g.beginPath(); g.ellipse(x + bw / 2, t, bw * 0.42, 30, 0, Math.PI, 0); g.fill(); g.fillRect(x + bw * 0.7, t - 44, 8, 44); }
    for (let a = 0; a < 5; a++) for (let b = 0; b < 6; b++) if (rnd(i * 31 + a * 7 + b + seed) > 0.66) { g.globalAlpha = 0.35 + rnd(a + b * 3 + i) * 0.6; g.fillStyle = lit; g.fillRect(x + 9 + a * (bw - 20) / 5, t + 16 + b * 24, 5, 9); g.globalAlpha = 1; g.fillStyle = colour; }
  }
}
function wheel(g, x, y, r, c1, c2) {
  g.lineWidth = r * 0.13; g.strokeStyle = c1; g.beginPath(); g.arc(x, y, r, 0, 7); g.stroke(); g.lineWidth = r * 0.05; g.beginPath(); g.arc(x, y, r * 0.72, 0, 7); g.stroke();
  for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2; g.lineWidth = r * 0.06; g.strokeStyle = c1; g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); g.stroke(); g.save(); g.translate(x + Math.cos(a) * r, y + Math.sin(a) * r); g.rotate(a); g.fillStyle = c2; g.fillRect(-4, -r * 0.13, r * 0.18, r * 0.26); g.restore(); }
  disc(g, x, y, r * 0.16, r * 0.16, c2, 0);
}
function background() {
  const h = H(); sky();
  layer("far", 760, 0.12, 60, (g, w) => { roofs(g, w, h.far, h.lit, 13, 260, 11); const q = g.createLinearGradient(0, 200, 0, 460); q.addColorStop(0, h.sky[2] + "00"); q.addColorStop(1, h.sky[2] + "99"); g.fillStyle = q; g.fillRect(0, 200, w, 260); });
  layer("mid", 980, 0.28, 86, (g, w) => {
    roofs(g, w, h.mid, h.lit, 9, 190, 51);
    g.fillStyle = h.mid; // the great lock gates between two towers
    for (const x of [250, 560]) { g.fillRect(x, 60, 74, 400); path(g, [[x - 12, 62], [x + 37, -2], [x + 86, 62]]); g.fill(); g.fillStyle = h.near; path(g, [[x + 37, -2], [x + 86, 62], [x + 37, 62]]); g.fill(); g.fillStyle = h.cap; g.globalAlpha = 0.6; path(g, [[x - 14, 62], [x + 37, 56], [x + 88, 62], [x + 88, 68], [x + 60, 65], [x + 37, 71], [x + 12, 65], [x - 14, 69]]); g.fill(); path(g, [[x + 25, 14], [x + 37, -5], [x + 49, 14], [x + 42, 11], [x + 37, 18], [x + 31, 11]]); g.fill(); g.globalAlpha = 1; g.fillStyle = h.lit; g.globalAlpha = 0.85; for (const y of [110, 170, 230]) { g.beginPath(); g.roundRect(x + 29, y, 16, 28, 8); g.fill(); } g.globalAlpha = 1; g.fillStyle = h.mid; }
    g.fillStyle = h.near; g.fillRect(324, 150, 236, 310); g.strokeStyle = h.far; g.lineWidth = 5; for (let i = 0; i < 5; i++) { g.strokeRect(330 + i * 46, 156, 42, 300); g.beginPath(); g.moveTo(330 + i * 46, 456); g.lineTo(372 + i * 46, 156); g.stroke(); }
    wheel(g, 760, 330, 96, h.near, h.near); wheel(g, 118, 370, 62, h.near, h.near);
    const q = g.createLinearGradient(0, 240, 0, 460); q.addColorStop(0, h.far + "00"); q.addColorStop(1, h.far + "cc"); g.fillStyle = q; g.fillRect(0, 240, w, 220);
  });
  layer("near", 1240, 0.52, 118, (g, w) => {
    g.fillStyle = h.near; for (const [x, t, bw] of [[40, 210, 130], [420, 250, 210], [820, 190, 100], [1010, 270, 170]]) { g.fillRect(x, t, bw, 260); path(g, [[x - 10, t], [x + 18, t - 34], [x + bw - 18, t - 34], [x + bw + 10, t]]); g.fill(); g.fillStyle = h.cap; g.globalAlpha = 0.55; path(g, [[x + 12, t - 34], [x + bw - 14, t - 34], [x + bw - 12, t - 27], [x + bw * 0.6, t - 30], [x + bw * 0.4, t - 25], [x + 14, t - 28]]); g.fill(); g.globalAlpha = 1; g.fillStyle = h.lit; for (let i = 0; i * 44 < bw - 40; i++) if (rnd(x + i) > 0.4) { g.globalAlpha = 0.75; g.beginPath(); g.roundRect(x + 20 + i * 44, t + 26, 20, 34, 9); g.fill(); g.globalAlpha = 1; g.fillStyle = h.near; g.fillRect(x + 29 + i * 44, t + 26, 2, 34); g.fillRect(x + 20 + i * 44, t + 41, 20, 2); g.fillStyle = h.lit; } g.fillStyle = h.near; }
    g.strokeStyle = h.near; g.lineWidth = 4; for (const [a, b] of [[170, 420], [630, 820], [920, 1010]]) { g.beginPath(); g.moveTo(a, 236); g.quadraticCurveTo((a + b) / 2, 300, b, 236); g.stroke(); for (let i = 1; i < 5; i++) { const t = i / 5, x = lerp(a, b, t), y = 236 + 64 * 2 * t * (1 - t); disc(g, x, y + 8, 5, 6, h.lit, 0); } }
  });
}

// ---------- ground ----------
function ground(s) {
  const h = H(), x = s.x - G.cam.x, y = s.y - G.cam.y; if (x > VW + 20 || x + s.w < -20 || y > VH + 10) return;
  if (s.k === "board") {
    put(pic(`board${s.w}`, s.w + 12, 60, (g) => { g.translate(6, 14); for (const q of [14, s.w - 14]) { g.strokeStyle = INK; g.lineWidth = 5; g.beginPath(); g.moveTo(q, 8); g.lineTo(q + (q < 20 ? 12 : -12), 34); g.stroke(); } shape(g, [[0, 0], [s.w, 0], [s.w - 5, 13], [5, 13]], "#8a5a34", 3); g.fillStyle = "#b98048"; g.fillRect(2, 1, s.w - 4, 4); g.fillStyle = INK; for (let i = 26; i < s.w; i += 30) g.fillRect(i, 0, 1.5, 13); snowcap(g, s.w, s.x0 || 1); }), x - 6, y - 14); return;
  }
  if (s.k === "bars") { s.b = Math.min(1, (s.b || 0) + 0.06); const t = GROUND - G.cam.y; for (let i = 0; i < 3; i++) { cx.fillStyle = INK; cx.fillRect(x + i * 9 - 1, t - 230 * s.b, 8, 230 * s.b); cx.fillStyle = "#c99a4a"; cx.fillRect(x + i * 9 + 1, t - 230 * s.b, 4, 230 * s.b); } return; }
  const high = Math.min(s.h, 560), key = `${s.k}${Math.round(s.w)}x${high}${G.set.hour}`;
  put(pic(key, s.w + 8, high + 24, (g) => {
    g.translate(4, 16); const w = s.w, gate = s.k === "gate", q = g.createLinearGradient(0, 0, 0, Math.min(high, 300)); h.stone.forEach((c, i) => q.addColorStop(i / 2, c)); g.fillStyle = INK; g.fillRect(-2, -2, w + 4, high + 4); g.fillStyle = gate ? "#4a3a34" : q; g.fillRect(0, 0, w, high);
    if (gate) { for (let i = 0; i < w; i += 46) { g.fillStyle = i % 92 ? "#5f4836" : "#6c5340"; g.fillRect(i, 0, 44, high); g.fillStyle = "#c99a4a"; for (const yy of [16, 60, 120]) disc(g, i + 22, yy, 4, 4, "#c99a4a", 1.5); } g.fillStyle = "#b98a44"; g.fillRect(0, 26, w, 8); g.fillRect(0, 92, w, 8); }
    else for (let r = 0; r * 30 < high; r++) for (let i = -1; i * 58 < w; i++) { const a = i * 58 + (r % 2) * 29, k = rnd(a + r * 17 + w); const x0 = Math.max(a + 1.5, 1), x1 = Math.min(a + 56, w - 1); if (x1 - x0 < 5) continue; g.globalAlpha = 0.10 + k * 0.16; g.fillStyle = k > 0.5 ? "#ffffff" : INK; g.beginPath(); g.roundRect(x0, r * 30 + 1.5, x1 - x0, 27, 4); g.fill(); g.globalAlpha = 0.22; g.fillStyle = "#ffffff"; g.fillRect(x0 + 3, r * 30 + 2.5, x1 - x0 - 6, 1.5); }
    g.globalAlpha = 1; const e = g.createLinearGradient(0, 0, 14, 0); e.addColorStop(0, "#ffffff44"); e.addColorStop(1, "#ffffff00"); g.fillStyle = e; g.fillRect(0, 0, 14, high); const d = g.createLinearGradient(w - 18, 0, w, 0); d.addColorStop(0, "#00000000"); d.addColorStop(1, "#00000066"); g.fillStyle = d; g.fillRect(w - 18, 0, 18, high);
    if (s.k !== "wall") for (let i = 0; i * 7 < w; i++) if (rnd(i + w) > 0.72) { const l = 8 + rnd(i * 3 + w) * 22; g.globalAlpha = 0.8; g.fillStyle = "#cfeaff"; path(g, [[i * 7, 5], [i * 7 + 6, 5], [i * 7 + 3, 5 + l]]); g.fill(); g.globalAlpha = 1; }
    snowcap(g, w, w);
  }), Math.round((x - 4) * SC) / SC, Math.round((y - 16) * SC) / SC);
}
function snowcap(g, w, seed) { const h = H(); g.beginPath(); g.moveTo(-3, 6); for (let x = -3; x <= w + 3; x += 14) g.quadraticCurveTo(x + 7, -9 - rnd(x + seed) * 5, Math.min(x + 14, w + 3), -4); g.lineTo(w + 3, 7); for (let x = w; x > 0; x -= 18) g.quadraticCurveTo(x - 9, 7 + rnd(x + seed + 4) * 8, Math.max(x - 18, -3), 5); g.closePath(); g.lineWidth = 2.5; g.strokeStyle = INK; g.stroke(); g.fillStyle = h.cap; g.fill(); }

function water() {
  const h = H(), y = WATER - G.cam.y; if (y > VH) return;
  const q = cx.createLinearGradient(0, y, 0, VH + 40); q.addColorStop(0, h.water[0]); q.addColorStop(1, h.water[1]); cx.fillStyle = q; cx.globalAlpha = 0.93; cx.fillRect(0, y, VW, VH - y + 2); cx.globalAlpha = 1;
  // the picture above it, upside down, in shaking strips
  const n = 9, hh = Math.min(VH - y, 72) / n; cx.globalAlpha = 0.26; for (let i = 0; i < n; i++) { const sy = (y - (i + 1) * hh * 2.2) * SC; if (sy < 0) break; cx.drawImage(cv, 0, sy, cv.width, hh * 2.2 * SC, Math.sin(G.t * 0.05 + i) * 3.5, y + i * hh, VW, hh + 0.6); } cx.globalAlpha = 1;
  for (let i = 0; i < 16; i++) { const p = ((rnd(i) * 1600 - G.cam.x + Math.sin(G.t * 0.012 + i) * 30) % 1200 + 1200) % 1200 - 100, w = 20 + rnd(i + 8) * 70; cx.globalAlpha = 0.14 + rnd(i + 2) * 0.24; cx.fillStyle = h.moon; cx.fillRect(p, y + 7 + rnd(i + 5) * 54, w, 1.8); } cx.globalAlpha = 1;
  cx.fillStyle = "#e6f7ff"; cx.globalAlpha = 0.75; cx.beginPath(); cx.moveTo(0, y); for (let x = 0; x <= VW; x += 12) cx.lineTo(x, y + Math.sin((x + G.cam.x) * 0.035 + G.t * 0.06) * 2); for (let x = VW; x >= 0; x -= 12) cx.lineTo(x, y + 3 + Math.sin((x + G.cam.x) * 0.03 + G.t * 0.05) * 1.6); cx.fill(); cx.globalAlpha = 1;
  for (const i of G.ice) {
    const x = i.x - G.cam.x, old = i.t < 50, sh = old ? Math.sin(G.t * 1.4 + i.x) * 1.4 : 0, k = i.a, d = 20 + rnd(i.x) * 22; if (x < -40 || x > VW + 20) continue; const [c0, c1, c2] = EL().c;
    cx.globalAlpha = old ? 0.55 + (i.t % 10) / 25 : 1; shape(cx, [[x - 1 + sh, y - 7 * k], [x + 25 + sh, y - 7 * k], [x + 23, y + 4], [x + 15, y + d * k], [x + 8, y + 7], [x + 2, y + d * 0.55 * k]], c1, 0); shape(cx, [[x - 1 + sh, y - 7 * k], [x + 25 + sh, y - 7 * k], [x + 21, y - 1], [x + 4, y]], "#ffffff", 0); cx.fillStyle = c2; cx.fillRect(x + 6 + sh, y - 11 * k, 4, 6); if (rnd(i.x + 3) > 0.5) shape(cx, [[x + 12, y - 6], [x + 15, y - 6 - 14 * k], [x + 19, y - 6]], c2, 0); if (old) { cx.strokeStyle = c0; cx.lineWidth = 1.6; path(cx, [[x + 4, y - 6], [x + 11, y - 1], [x + 8, y + 9]], false); cx.stroke(); } cx.globalAlpha = 1;
  }
}

function lamp(l) {
  const x = l.x - G.cam.x, y = l.y - G.cam.y; if (x < -80 || x > VW + 80) return;
  limb(cx, [[x, y], [x, y - 108], [x + 16, y - 124]], 5, "#33405f"); shape(cx, [[x - 11, y], [x + 11, y], [x + 7, y - 13], [x - 7, y - 13]], "#33405f");
  shape(cx, [[x + 7, y - 122], [x + 27, y - 122], [x + 31, y - 98], [x + 17, y - 90], [x + 3, y - 98]], l.on ? "#ffe39a" : "#53617f"); shape(cx, [[x + 3, y - 121], [x + 17, y - 134], [x + 31, y - 121]], "#33405f");
  if (l.on) { const f = 0.75 + Math.sin(G.t * 0.13 + l.x) * 0.07; glow(x + 17, y - 106, 120, "#ffc45c", f * 0.75 * (0.5 + H().glow / 2)); glow(x + 17, y - 106, 28, "#fff2c0", f); }
}
function sign(s) {
  const x = s.x - G.cam.x, y = s.y - G.cam.y; if (x < -140 || x > VW + 140) return;
  const text = { blade: [touchy() ? "Blade: tap, tap, tap" : "J: blade, three times", "Hold it, let go: great cut"], ice: ["Water ahead", touchy() ? "Jump off, then Dash low" : "Jump off, then L low"], wall: ["Hold to the wall,", "Jump kicks you up"] }[s.text];
  limb(cx, [[x, y], [x, y - 46]], 5, "#7a5030"); cx.font = "600 15px 'Baloo 2', sans-serif"; const w = Math.max(...text.map((t) => cx.measureText(t).width)) + 26; shape(cx, [[x - w / 2, y - 98], [x + w / 2, y - 101], [x + w / 2 - 3, y - 45], [x - w / 2 + 4, y - 47]], "#a06a3c", 3); cx.fillStyle = "#fff3d6"; cx.textAlign = "center"; text.forEach((t, i) => cx.fillText(t, x, y - 78 + i * 20)); cx.textAlign = "left";
}
const touchy = () => document.documentElement.classList.contains("touch");
function heart(c) { if (c.got) return; const x = c.x - G.cam.x, y = c.y - G.cam.y + Math.sin(G.t * 0.06 + c.x) * 5; if (x < -40 || x > VW + 40) return; glow(x, y, 44, "#7fe8ff", 0.5); shape(cx, [[x, y - 17], [x + 11, y - 3], [x + 7, y + 13], [x - 7, y + 13], [x - 11, y - 3]], "#5fe0ea", 2.6); shape(cx, [[x - 2, y - 11], [x + 3, y - 2], [x - 4, y + 7], [x - 7, y - 2]], "#e9ffff", 0); }

// ---------- foes ----------
function drawFoe(f) {
  const x = f.x - G.cam.x, y = f.y + f.h - G.cam.y; if (x < -90 || x > VW + 90) return;
  const warn = f.st === "warn", red = warn ? 0.6 + Math.sin(f.f * 0.8) * 0.4 : 0; cx.save(); cx.translate(x + (warn ? Math.sin(f.f * 1.7) * 1.6 : 0), y); cx.scale(-f.face, 1); // drawn looking left
  if (f.born) { f.born--; cx.globalAlpha = 1 - f.born / 26; }
  if (f.flash) cx.filter = "brightness(2.6) saturate(.2)";
  if (f.k === "crab") {
    const t = f.st === "walk" ? f.f * 0.2 : 0; for (let i = 0; i < 4; i++) { const lx = -20 + i * 14, up = Math.max(0, Math.sin(t * 2 + i * 1.6)) * 7; limb(cx, [[lx, -16], [lx + (i < 2 ? -9 : 9), -20 - up * 0.4], [lx + (i < 2 ? -14 : 14), -up]], 4, "#b9762f"); }
    const pull = warn ? Math.min(f.f / 12, 1) * 10 : f.st === "snap" ? -14 : 0; disc(cx, 4, -28, 29, 21, "#2f7d83"); cx.fillStyle = "#58b4b2"; cx.beginPath(); cx.ellipse(-2, -36, 18, 8, -0.2, 0, 7); cx.fill(); wheel(cx, 12, -27, 11, "#e0b05a", "#e0b05a");
    limb(cx, [[-8, -46], [-12, -58]], 3, "#b9762f"); limb(cx, [[4, -47], [2, -60]], 3, "#b9762f"); for (const [a, b] of [[-12, -60], [2, -62]]) { disc(cx, a, b, 6, 6, warn ? DANGER : "#ffe9a8", 2.2); disc(cx, a - 2, b, 2, 2.6, INK, 0); }
    shape(cx, [[-26 + pull, -52], [-38 + pull, -46], [-42 + pull, -24], [-36 + pull, -3], [-26 + pull, -1]], "#e2ae4e", 3); shape(cx, [[-30 + pull, -46], [-36 + pull, -40], [-38 + pull, -24], [-33 + pull, -26]], "#ffe19a", 0); disc(cx, -32 + pull, -24, 4, 4, "#8f5f22", 1.5);
  } else if (f.k === "gull") {
    const flap = f.st === "dive" ? 0.9 : Math.sin(f.f * (warn ? 0.6 : 0.2)); cx.translate(0, -f.h / 2); for (const s of [1, -1]) { const w = s > 0 ? "#e8eef5" : "#b9c8da"; shape(cx, [[4, -2], [18, -14 - flap * 22 * (s > 0 ? 1 : 0.8)], [46, -12 - flap * 34 * (s > 0 ? 1 : 0.7)], [30, 3 - flap * 8], [12, 6]], w); cx.strokeStyle = "#7f93ad"; cx.lineWidth = 1.5; path(cx, [[12, 0], [38, -10 - flap * 26 * (s > 0 ? 1 : 0.7)]], false); cx.stroke(); }
    shape(cx, [[-24, -2], [-10, -12], [14, -8], [32, 0], [14, 9], [-8, 10]], "#f6f3e6"); shape(cx, [[-23, -4], [-40, 1], [-23, 4]], "#e2ae4e"); disc(cx, -15, -3, 3.6, 3.6, warn ? DANGER : INK, 0); disc(cx, 0, 16, 8, 9, warn || f.st === "dive" ? DANGER : "#ffd36a", 2.4); limb(cx, [[0, 6], [0, 9]], 2, "#b9762f");
  } else if (f.k === "pipe") {
    const puff = warn ? 1 + Math.min(f.f / 36, 1) * 0.28 : f.st === "shoot" ? 0.86 : 1; for (const a of [-11, 9]) { limb(cx, [[a, -22], [a, -4]], 8, "#6b4a72"); shape(cx, [[a - 12, 0], [a + 7, 0], [a + 6, -9], [a - 6, -10]], "#3a2946"); }
    disc(cx, 0, -40, 21 * puff, 24 * puff, "#8a5b8e"); cx.fillStyle = "#b988b4"; cx.beginPath(); cx.ellipse(-7, -48, 8 * puff, 11 * puff, 0.3, 0, 7); cx.fill(); for (const yy of [-34, -46]) { cx.strokeStyle = "#e0b05a"; cx.lineWidth = 3; cx.beginPath(); cx.ellipse(0, yy, 21 * puff, 5, 0, 0.2, 2.9); cx.stroke(); }
    limb(cx, [[-10, -56], [-32, -56]], 13, warn ? DANGER : "#e0b05a"); disc(cx, -39, -56, 5, 10, "#8f5f22", 2.4); shape(cx, [[-14, -64], [-12, -80], [12, -80], [15, -63]], "#e0b05a"); shape(cx, [[-20, -66], [20, -66], [18, -61], [-19, -61]], "#8f5f22"); disc(cx, -6, -71, 3.5, 4, warn ? "#fff" : INK, 0);
  }
  cx.restore(); cx.filter = "none";
  if (red) glow(x, y - f.h * 0.6, 60, DANGER, red * 0.7);
  if (warn) { cx.fillStyle = DANGER; cx.strokeStyle = INK; cx.lineWidth = 4; cx.font = "800 30px 'Baloo 2', sans-serif"; cx.textAlign = "center"; const yy = y - f.h - 26 - Math.min(f.f, 8); cx.strokeText("!", x, yy); cx.fillText("!", x, yy); cx.textAlign = "left"; }
  if (f.chill > 16 && (G.set.element === "ice" || G.set.element === "light")) { cx.globalAlpha = 0.62; shape(cx, [[x - f.w * 0.6, y], [x - f.w * 0.55, y - f.h * 0.8], [x - f.w * 0.2, y - f.h * 1.15], [x + f.w * 0.3, y - f.h * 1.05], [x + f.w * 0.6, y - f.h * 0.6], [x + f.w * 0.58, y]], EL().c[1], 0); cx.globalAlpha = 0.8; shape(cx, [[x - f.w * 0.42, y - 8], [x - f.w * 0.3, y - f.h * 0.7], [x - f.w * 0.16, y - f.h * 0.2]], "#ffffff", 0); cx.globalAlpha = 1; }
  if (f.burn && G.t % 4 === 0) spark(f.x + (Math.random() - 0.5) * f.w, f.y + f.h * Math.random(), 0, -2, "#ff9a3c", 22, 5);
}

// ---------- the boss ----------
function drawBoss(b) {
  const x = b.x - G.cam.x, y = b.y - G.cam.y, f = b.face, hd = { x: x + b.neck.x, y: y + b.neck.y }, by = y - 184 + b.crouch, M = ["#1d4f63", "#2f7f8c", "#6cc6c4"], BR = ["#8a5a24", "#d9a548", "#ffe09a"];
  cx.save(); if (b.flash) cx.filter = "brightness(1.7)"; if (b.dead > 60) cx.globalAlpha = Math.max(0, 1 - (b.dead - 60) / 90);
  const leg = (dx, back) => { const lift = back ? 0 : b.leg * 74, air = b.st === "leap" ? 40 : 0, fx = x + dx + (air ? f * -20 : 0), fy = y - lift - air * 0.3, kx = x + dx * 0.7 - f * (24 + lift * 0.35 + b.crouch * 0.5), ky = y - 92 - lift * 0.55 + b.crouch * 0.4; limb(cx, [[x + dx * 0.5, by + 34], [kx, ky], [fx, fy - 8]], 11, back ? BR[0] : BR[1]); disc(cx, kx, ky, 10, 10, BR[2], 3); for (const t of [-26, -4, 18]) limb(cx, [[fx, fy - 9], [fx + t + f * 8, fy - 2]], 6, back ? BR[0] : BR[1]); };
  leg(-26 * f, true);
  const wing = (back) => { const w = b.wing, n = 7; for (let i = n - 1; i >= 0; i--) { const a = lerp(2.75 - i * 0.05, 2.6 + i * 0.30 + Math.sin(G.t * 0.35) * 0.05, w), l = lerp(120, 175, w) - i * 9, sx = x - f * 6, sy = by - 16, ex = sx + Math.cos(a) * l * f, ey = sy + Math.sin(a) * l * (w > 0.4 ? 1.15 : 0.55), nx = Math.sin(a) * 12, ny = 12; shape(cx, [[sx, sy], [sx + (ex - sx) * 0.6 + nx, sy + (ey - sy) * 0.6 - ny], [ex, ey], [sx + (ex - sx) * 0.6 - nx, sy + (ey - sy) * 0.6 + ny]], back ? M[0] : i % 2 ? M[1] : "#4aa3a6", 2.6); } };
  wing(true); leg(22 * f, false);
  shape(cx, [[x + f * 70, by - 8], [x + f * 44, by - 44], [x - f * 20, by - 50], [x - f * 82, by - 14], [x - f * 116, by + 16], [x - f * 62, by + 30], [x, by + 48], [x + f * 52, by + 30]], M[1], 4); shape(cx, [[x + f * 58, by - 14], [x + f * 34, by - 38], [x - f * 18, by - 43], [x - f * 60, by - 18], [x, by - 22]], M[2], 0);
  cx.save(); cx.translate(x + f * 12, by + 6); cx.rotate(G.t * 0.03 * (b.phase === 2 ? 2.4 : 1)); wheel(cx, 0, 0, 25, BR[1], BR[1]); cx.restore(); glow(x + f * 12, by + 6, 46, b.phase === 2 ? DANGER : "#ffb347", 0.55); wing(false);
  // neck: a bent row of rings
  const p0 = { x: x + f * 56, y: by - 22 }, p1 = { x: p0.x + f * 34, y: lerp(p0.y, hd.y, 0.35) - 20 }, p2 = { x: hd.x - f * 60, y: hd.y - 12 }, pts = []; for (let i = 0; i <= 12; i++) { const t = i / 12, u = 1 - t; pts.push([u * u * u * p0.x + 3 * u * u * t * p1.x + 3 * u * t * t * p2.x + t * t * t * hd.x, u * u * u * p0.y + 3 * u * u * t * p1.y + 3 * u * t * t * p2.y + t * t * t * hd.y]); }
  limb(cx, pts, 20, M[1]); pts.forEach((p, i) => { if (i % 2) disc(cx, p[0], p[1], 11.5, 11.5, i % 4 === 1 ? BR[1] : M[2], 2.2); });
  const strikeA = b.st === "thrust" && b.f > 30 ? Math.atan2(b.aim.y + 230, Math.abs(b.aim.x) - 40) * 0.8 : 0.18; cx.translate(hd.x, hd.y); cx.scale(f, 1); cx.rotate(clamp(strikeA, -0.2, 0.9));
  shape(cx, [[8, -10], [92, 4], [10, 9]], BR[1], 3.4); shape(cx, [[10, -7], [78, 2], [12, 0]], BR[2], 0); disc(cx, -4, -3, 24, 19, M[1], 3.6); shape(cx, [[-18, -14], [-64, -30], [-38, -14], [-70, -10], [-22, -2]], BR[1], 3); const red = b.red > 0.1; disc(cx, 3, -6, 9.5, 9.5, red ? DANGER : "#fff0b0", 3); disc(cx, 5, -6, 3.2, 4, INK, 0); cx.restore(); cx.filter = "none";
  glow(hd.x + f * 4, hd.y - 6, red ? 90 : 52, red ? DANGER : "#ffcf7a", red ? 0.85 * b.red : 0.5);
  if (b.st === "thrust" && b.f < 34 && b.f > 8) { cx.strokeStyle = DANGER; cx.globalAlpha = 0.5; cx.lineWidth = 3; cx.setLineDash([9, 9]); path(cx, [[hd.x, hd.y], [x + b.aim.x, y + b.aim.y]], false); cx.stroke(); cx.setLineDash([]); cx.globalAlpha = 1; }
  if (b.st === "leap" && b.to !== undefined) { cx.globalAlpha = 0.45; cx.fillStyle = DANGER; cx.beginPath(); cx.ellipse(b.to - G.cam.x, GROUND - G.cam.y - 2, 64, 8, 0, 0, 7); cx.fill(); cx.globalAlpha = 1; }
}
function wave(w) { const x = w.x - G.cam.x, y = w.y - G.cam.y, k = Math.min(1, w.t / 8), s = w.d; for (const [m, c] of [[1, "#2b6f9e"], [0.72, "#7fd3f0"], [0.4, "#f2fdff"]]) shape(cx, [[x - s * 34 * m, y], [x - s * 14 * m, y - 34 * k * m], [x + s * 6 * m, y - 62 * k * m], [x + s * 27 * m, y - 52 * k * m], [x + s * 15 * m, y - 36 * k * m], [x + s * 22 * m, y]], c, m === 1 ? 3 : 0); cx.fillStyle = DANGER; cx.globalAlpha = 0.6; cx.fillRect(x - 24, y - 3, 48, 3); cx.globalAlpha = 1; }

// ---------- the hero ----------
const PACE = { idle: 9, run: 0, jump: 6, apex: 9, fall: 7, land: 3, dash: 9, wall: 9, shoot: 3, hurt: 9, ko: 9, win: 9 };
function frameOf(h) {
  const clips = sheetData.clips; let n = h.dead ? "ko" : G.mode === "won" ? "win" : h.stun ? "hurt" : h.st; if (n === "up" && !clips.up) n = "slash1"; const c = clips[n] || clips.idle; let i = 0;
  if (h.atk && !h.dead && !h.stun) { const a = h.atk, all = a.up + a.hit + a.back, k = c.length, w = Math.max(1, Math.floor(k * 0.36)); i = a.f < a.up ? Math.floor((a.f / a.up) * w) : a.f < a.up + a.hit ? w + Math.floor(((a.f - a.up) / a.hit) * Math.max(1, Math.round(k * 0.3))) : w + Math.max(1, Math.round(k * 0.3)) + Math.floor(((a.f - a.up - a.hit) / a.back) * (k - w - Math.max(1, Math.round(k * 0.3)))); i = clamp(i, 0, k - 1); void all; }
  else if (n === "run") i = Math.floor((h.way || 0) / (176 / c.length)) % c.length; else if (n === "ko") i = Math.min(c.length - 1, Math.floor(h.dead / 9)); else { const p = Math.floor((G.mode === "won" ? G.t : h.f) / (PACE[n] || 7)); i = ["idle", "fall", "win", "wall", "dash"].includes(n) ? p % c.length : Math.min(p, c.length - 1); }
  return { ...c[i], n, i };
}
const HS = 0.76; // the hero's size on the screen
function sprite(q, x, y, face, a) { cx.save(); cx.globalAlpha = a; cx.translate(x, y); cx.scale(face * HS * (108 / (sheetData.height * 0.76)) , HS * (108 / (sheetData.height * 0.76))); cx.drawImage(sheet, q.x, q.y, q.w, q.h, -q.ox, -q.oy, q.w, q.h); cx.restore(); }
let ghosts = [];
function drawHero() {
  const h = G.h, x = h.x - G.cam.x, y = h.y - G.cam.y + 2; if (h.safe && !h.dead && G.steps % 8 < 3 && !h.stun) return hand(h, x, y, null);
  const g = 0.3 * (1 - clamp((WATER - h.y) / 300, 0, 1)); if (h.on) { cx.globalAlpha = 0.34; cx.fillStyle = "#050a18"; cx.beginPath(); cx.ellipse(x, y - 1, 30, 5, 0, 0, 7); cx.fill(); cx.globalAlpha = 1; } void g;
  const q = sheet && frameOf(h);
  if (h.dash && q && G.t % 3 === 0) ghosts.push({ q, x: h.x, y: h.y + 2, face: h.face, t: 14 });
  ghosts = ghosts.filter((s) => --s.t > 0); if (sheet) for (const s of ghosts) { sprite(s.q, s.x - G.cam.x, s.y - G.cam.y, s.face, s.t / 46); }
  glow(x, y - 50, 78, "#8fdcff", 0.13);
  if (h.atk) blade(h, x, y, q, true);
  if (q) sprite(q, x, y, h.st === "wall" || h.wall ? h.wall || h.face : h.face, 1); else { cx.save(); cx.translate(x, y); cx.scale(h.face, 1); shape(cx, [[-15, 0], [15, 0], [20, -60], [0, -74], [-18, -60]], "#1a9a9c"); disc(cx, 0, -84, 16, 15, "#eceaf2"); cx.restore(); }
  hand(h, x, y, q); if (h.atk) blade(h, x, y, q, false);
}
function hand(h, x, y, q) { if (h.hold > 8 && !h.dead) { const k = Math.min(1, (h.hold - 8) / 26), px = x + h.face * 24, py = y - 54, c = EL().c; glow(px, py, 26 + 44 * k, c[1], 0.4 + 0.5 * k); if (k >= 1) { cx.strokeStyle = c[3]; cx.lineWidth = 2; cx.globalAlpha = 0.8; cx.beginPath(); cx.arc(px, py, 22 + (G.t % 14), 0, 7); cx.stroke(); cx.globalAlpha = 1; } else if (G.t % 3 === 0) { const a = Math.random() * 7; spark(h.x + h.face * 24 + Math.cos(a) * 50, h.y - 54 + Math.sin(a) * 50, -Math.cos(a) * 3, -Math.sin(a) * 3, c[2], 14, 4); } } void q; }
// The blade is made of the chosen element, straight and solid, and it leaves a crisp trail of the same.
function blade(h, x, y, q, under) {
  const a = h.atk, c = a.c, col = EL().c, t = swing(a), sx = x + h.face * 6, sy = y - 58, big = a.n === "great" || a.n === "slash3", R = a.r, ang = (k) => (lerp(c.a0, c.a1, k) * Math.PI) / 180, P = (k, r) => [sx + Math.cos(ang(k)) * r * h.face, sy + Math.sin(ang(k)) * r * (big ? 0.62 : 0.86)];
  const since = a.f - a.up, live = since >= 0 && since < a.hit + 7;
  if (under === big && live) { // the trail: behind the hero for the round cuts, in front for the others
    const back = clamp((since - a.hit) / 7, 0, 1), from = lerp(0, 1, back ** 0.7), n = 18; for (const [r0, r1, cc, al] of [[0.42, 1.04, col[0], 0.75], [0.56, 1, col[1], 0.95], [0.74, 0.97, col[2], 1], [0.88, 0.95, col[3], 1]]) { const o = [], i = []; for (let k = 0; k <= n; k++) { const u = lerp(from, t, k / n), w = Math.sin((k / n) * Math.PI * 0.5) ** 0.8 * (1 - back * 0.6); o.push(P(u, R * lerp(0.93, r1, w))); i.push(P(u, R * lerp(0.93, r0, w))); } cx.globalAlpha = al * (1 - back * 0.5); path(cx, o.concat(i.reverse())); cx.fillStyle = cc; cx.fill(); } cx.globalAlpha = 1;
    const e = P(t, R * 0.8); glow(e[0], e[1], R * 0.6, col[1], 0.5 * (1 - back)); if (since < a.hit) for (let k = 0; k < 3; k++) { const u = Math.random() * t, p = P(u, R * (0.8 + Math.random() * 0.25)); spark(p[0] + G.cam.x, p[1] + G.cam.y, (Math.random() - 0.5) * 3, -Math.random() * 2, col[1 + (k % 3)], 18, G.set.element === "ice" || G.set.element === "earth" ? 6 : 4); }
  }
  if (!under && since < a.hit + 5) { const A = ang(t), hx = x + h.face * (q && q.hand ? q.hand[0] * 0.72 : 22), hy = y + (q && q.hand ? q.hand[1] * 0.72 : -56), L = R * (a.n === "great" ? 0.78 : 0.66), dx = Math.cos(A) * h.face, dy = Math.sin(A), W = a.n === "great" ? 13 : 8, nx = -dy, ny = dx, at = (l, w) => [hx + dx * L * l + nx * W * w, hy + dy * L * l + ny * W * w], E = G.set.element;
    const f = G.t * 0.7, out = E === "fire" ? [at(0, -0.5), at(0.35, -1.3 - Math.sin(f) * 0.3), at(0.5, -0.7), at(0.8, -1.1 + Math.sin(f * 1.3) * 0.4), at(1.1, 0), at(0.72, 0.9), at(0.55, 0.5), at(0.3, 1.2), at(0, 0.5)] : E === "earth" ? [at(0, -0.8), at(0.5, -1.4), at(0.6, -1), at(0.95, -1.5), at(1.02, 1.2), at(0.6, 1.5), at(0.5, 1), at(0, 0.8)] : E === "water" || E === "wind" ? [at(0, -0.4), at(0.5, -1.1), at(1.12, -0.2), at(0.5, 0.7), at(0, 0.4)] : [at(0, -0.5), at(0.16, -1.1), at(0.8, -0.85), at(1.12, 0), at(0.7, 0.9), at(0.14, 0.9), at(0, 0.5)];
    glow(hx + dx * L * 0.6, hy + dy * L * 0.6, L * 0.6, col[1], 0.35); shape(cx, out, col[1], 3.2); shape(cx, [at(0.1, -0.35), at(0.72, -0.5), at(1.02, 0), at(0.5, 0.05)], col[3], 0); shape(cx, [at(0.12, 0.2), at(0.5, 0.15), at(0.68, 0.55), at(0.15, 0.6)], col[2], 0);
    if (E === "ice") for (const k of [0.22, 0.45, 0.66]) shape(cx, [at(k, -0.8), at(k + 0.10, -1.75), at(k + 0.14, -0.7)], col[2], 1.6);
  }
}
function shot(s) {
  const x = s.x - G.cam.x, y = s.y - G.cam.y, c = EL().c;
  if (s.k === "needle") { const f = Math.sign(s.vx); glow(x, y, 34, c[1], 0.7); shape(cx, [[x - f * 26, y - 3], [x + f * 6, y - 6], [x + f * 26, y], [x + f * 6, y + 6], [x - f * 26, y + 3]], c[1], 2.6); shape(cx, [[x - f * 16, y - 1], [x + f * 18, y - 1], [x + f * 4, y - 4]], "#fff", 0); if (G.t % 2) spark(s.x - f * 20, s.y, -f, 0, c[2], 14, 4); }
  else if (s.k === "steam") { for (let i = 0; i < 5; i++) { const a = G.t * 0.12 + i * 1.26; disc(cx, x + Math.cos(a) * 11, y + Math.sin(a) * 11, 9, 9, i % 2 ? "#fff" : "#e6e9f2", 1.6); } disc(cx, x, y, 7, 7, DANGER, 0); glow(x, y, 32, DANGER, 0.4); }
  else { cx.save(); cx.translate(x, y); cx.rotate(Math.atan2(s.vy, s.vx)); shape(cx, [[-20, -6], [6, -7], [22, 0], [6, 7], [-20, 6], [-12, 0]], "#6cc6c4", 2.6); cx.fillStyle = DANGER; cx.fillRect(-14, -1.5, 30, 3); cx.restore(); glow(x, y, 24, DANGER, 0.35); }
}

// ---------- sparks and flashes ----------
let bits = [], marks = [], words = [];
const spark = (x, y, vx, vy, c, t, s) => { if (bits.length < 260) bits.push({ x, y, vx, vy, c, t, T: t, s, a: Math.random() * 6 }); };
function burst(x, y, n, speed, cols, size, up = 0) { for (let i = 0; i < n; i++) { const a = Math.random() * 7, v = speed * (0.35 + Math.random() * 0.8); spark(x, y, Math.cos(a) * v, Math.sin(a) * v - up, cols[i % cols.length], 18 + Math.random() * 22, size * (0.6 + Math.random() * 0.8)); } }
function see(e) {
  const c = EL().c, { id, x, y, v } = e;
  if (id === "hit") { burst(x, y, v >= 8 ? 26 : 11, v >= 8 ? 11 : 7, [c[1], c[2], c[3]], v >= 8 ? 9 : 6); marks.push({ k: "star", x, y, t: v >= 8 ? 11 : 8, T: v >= 8 ? 11 : 8, r: v >= 8 ? 96 : v >= 4 ? 62 : 44, a: Math.random() * 3 }); }
  if (id === "clang") { burst(x, y, 9, 7, ["#ffe19a", "#fff"], 4); marks.push({ k: "star", x, y, t: 7, T: 7, r: 34, a: 0.4, c: "#ffe19a" }); }
  if (id === "break") { burst(x, y, 26, 9, v === "gull" ? ["#f6f3e6", "#ffd36a", "#b9c8da"] : v === "pipe" ? ["#8a5b8e", "#e0b05a", "#fff"] : ["#2f7d83", "#e2ae4e", "#ffe19a"], 9, 3); marks.push({ k: "ring", x, y, t: 16, T: 16, r: 90 }); }
  if (id === "burst") { burst(x, y, 20, 10, ["#ffb347", "#fff0c0", "#2f7f8c", "#d9a548"], 10, 2); marks.push({ k: "ring", x, y, t: 18, T: 18, r: 110, c: "#ffd36a" }); }
  if (id === "bossdead") marks.push({ k: "flash", t: 26, T: 26 });
  if (id === "freeze") burst(x, y - 6, 3, 3, [c[1], c[2], "#fff"], 5, 2);
  if (id === "crack") spark(x, y - 6, (Math.random() - 0.5) * 2, -2, "#fff", 14, 3);
  if (id === "melt") burst(x, y, 2, 2, [c[1]], 4);
  if (id === "splash") { burst(x, y, 26, 8, ["#7fd3f0", "#fff", "#2b6f9e"], 7, 6); }
  if (id === "shard") burst(x, y, 7, 5, [c[1], c[2], "#fff"], 5);
  if (id === "dash" || id === "land") for (let i = 0; i < 6; i++) spark(x + (Math.random() - 0.5) * 24, y - 3, (id === "dash" ? -G.h.face * 3 : (i - 2.5) * 1.3) * Math.random(), -Math.random() * 1.6, H().cap, 20, 6);
  if (id === "kick" || id === "scrape") burst(x, y, id === "kick" ? 6 : 1, 3, [H().cap], 5);
  if (id === "step") for (let i = 0; i < 2; i++) spark(x, y - 2, -G.h.face * Math.random() * 2, -Math.random() * 1.6, H().cap, 14, 4);
  if (id === "hurt") { burst(x, y, 14, 7, ["#fff", DANGER], 6); marks.push({ k: "star", x, y, t: 9, T: 9, r: 60, a: 0.2, c: DANGER }); }
  if (id === "lamp") { burst(x + 17, y, 14, 4, ["#ffe39a", "#fff"], 4, 1); words.push({ x, y: y - 40, t: 80, s: "Saved here" }); }
  if (id === "heart") { burst(x, y, 14, 4, ["#5fe0ea", "#fff"], 5); }
  if (id === "puff") burst(x, y, 14, 4, ["#cfe0f4", "#fff"], 8);
  if (id === "stamp") { burst(x, y, 24, 8, [H().cap, "#7fd3f0"], 8, 4); marks.push({ k: "ring", x, y, t: 14, T: 14, r: 130, flat: true }); }
  if (id === "ready") marks.push({ k: "ring", x: x + G.h.face * 24, y, t: 12, T: 12, r: 60, c: c[2] });
  if (id === "boss") words.push({ big: true, t: 150, s: "The Lock Heron", s2: "keeper of the frozen gates" });
  if (id === "gate" && G.boss) words.push({ big: true, t: 130, s: "The gate opens!", s2: "Dash low over the water" });
  if (id === "open") words.push({ big: true, t: 90, s: "Gates open", s2: "" });
}
function effects() {
  for (const m of marks) { const x = m.x - G.cam.x, y = m.y - G.cam.y, k = 1 - m.t / m.T; m.t--;
    if (m.k === "flash") { cx.globalAlpha = 0.85 * (1 - k); cx.fillStyle = "#fff"; cx.fillRect(0, 0, VW, VH); cx.globalAlpha = 1; continue; }
    if (m.k === "star") { const r = m.r * (0.55 + 0.45 * Math.min(1, k * 4)) * (1 - k * 0.4), pts = []; for (let i = 0; i < 12; i++) { const a = m.a + (i / 12) * Math.PI * 2, q = i % 2 ? r * 0.2 : r * (i % 4 ? 0.65 : 1); pts.push([x + Math.cos(a) * q, y + Math.sin(a) * q]); } glow(x, y, r * 1.2, m.c || EL().c[1], 0.7 * (1 - k)); shape(cx, pts, m.c || EL().c[2], 0); shape(cx, pts.map(([a, b]) => [x + (a - x) * 0.55, y + (b - y) * 0.55]), "#fff", 0); }
    else { cx.globalAlpha = 1 - k; cx.strokeStyle = m.c || "#eaf7ff"; cx.lineWidth = 7 * (1 - k) + 1; cx.beginPath(); cx.ellipse(x, y, m.r * k ** 0.6, m.r * k ** 0.6 * (m.flat ? 0.2 : 1), 0, 0, 7); cx.stroke(); cx.globalAlpha = 1; } }
  marks = marks.filter((m) => m.t > 0);
  for (const b of bits) { b.x += b.vx; b.y += b.vy; b.vx *= 0.95; b.vy = b.vy * 0.95 + 0.22; b.a += 0.2; b.t--; const s = b.s * Math.min(1, b.t / b.T * 1.6), x = b.x - G.cam.x, y = b.y - G.cam.y, c = Math.cos(b.a) * s, d = Math.sin(b.a) * s; cx.fillStyle = b.c; cx.beginPath(); cx.moveTo(x + c, y + d); cx.lineTo(x - d * 0.5, y + c * 0.5); cx.lineTo(x - c, y - d); cx.lineTo(x + d * 0.5, y - c * 0.5); cx.fill(); }
  bits = bits.filter((b) => b.t > 0);
}
function weather() {
  const k = G.set.weather; if (k === "clear") return; const n = k === "storm" ? 130 : k === "rain" ? 110 : 70;
  for (let i = 0; i < n; i++) { const z = 0.4 + rnd(i) * 1.1, sp = k === "rain" ? 13 : k === "storm" ? 5 : 1.5, wx = k === "storm" ? -7 : k === "rain" ? -2 : Math.sin(G.t * 0.01 + i) * 0.4 - 0.5; const x = (((rnd(i + 3) * 1400 + G.t * wx * z - G.cam.x * z * 0.8) % (VW + 80)) + VW + 80) % (VW + 80) - 40, y = ((rnd(i + 6) * 700 + G.t * sp * z - G.cam.y * z * 0.6) % (VH + 40) + VH + 40) % (VH + 40) - 20; cx.globalAlpha = 0.35 + z * 0.4; if (k === "rain") { cx.strokeStyle = "#bfe2ff"; cx.lineWidth = 1.2; cx.beginPath(); cx.moveTo(x, y); cx.lineTo(x + 4, y - 20 * z); cx.stroke(); } else { cx.fillStyle = "#fff"; cx.beginPath(); cx.arc(x, y, 1.2 + z * 1.5, 0, 7); cx.fill(); } } cx.globalAlpha = 1;
}

// ---------- the bars ----------
function text(s, x, y, size, fill = "#fff", align = "left", weight = 700) { cx.font = `${weight} ${size}px 'Baloo 2', sans-serif`; cx.textAlign = align; cx.lineJoin = "round"; cx.lineWidth = size * 0.22; cx.strokeStyle = INK; cx.strokeText(s, x, y); cx.fillStyle = fill; cx.fillText(s, x, y); cx.textAlign = "left"; }
function bars() {
  const h = G.h, c = EL().c; for (let i = 0; i < h.max; i++) { const x = 26 + i * 21, y = 32, on = i < h.hp; shape(cx, [[x, y - 14], [x + 9, y - 2], [x + 5, y + 13], [x - 5, y + 13], [x - 9, y - 2]], on ? (h.hp <= 2 && G.t % 30 < 15 ? DANGER : "#5fe0ea") : "#1b2947", 3); if (on) shape(cx, [[x - 2, y - 8], [x + 3, y], [x - 4, y + 6], [x - 5, y - 1]], "#eaffff", 0); }
  for (let i = 0; i < 4; i++) { const x = 20 + i * 27, y = 62; shape(cx, [[x, y - 3], [x + 14, y - 5], [x + 21, y], [x + 14, y + 5], [x, y + 3]], i < h.en ? c[1] : "#1b2947", 2.6); }
  const t = (G.mode === "won" ? G.wonAt : G.steps) / 60; text(`${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, "0")}`, VW - 22, 92, 20, "#fff", "right");
  if (G.combo > 1) { const pop = G.comboT > 104 ? 1.35 : 1; text(String(G.combo), VW - 62, 142, 46 * pop, c[2], "right", 800); text("hits", VW - 22, 140, 18, "#fff", "right"); cx.fillStyle = INK; cx.fillRect(VW - 132, 152, 112, 6); cx.fillStyle = c[1]; cx.fillRect(VW - 131, 153, 110 * (G.comboT / 110), 4); }
  const b = G.boss; if (b && b.st !== "enter" && !b.dead) { const w = Math.min(560, VW - 120), x = (VW - w) / 2, y = VH - 30; text("The Lock Heron", x, y - 8, 17); cx.fillStyle = INK; cx.fillRect(x - 3, y - 3, w + 6, 16); cx.fillStyle = "#3a1d2a"; cx.fillRect(x, y, w, 10); b.show = lerp(b.show ?? b.hp, b.hp, 0.08); cx.fillStyle = "#ffe9a8"; cx.fillRect(x, y, (w * b.show) / b.max, 10); cx.fillStyle = "#e5484d"; cx.fillRect(x, y, (w * Math.max(0, b.hp)) / b.max, 10); cx.fillStyle = INK; cx.fillRect(x + w / 2 - 1, y - 2, 2, 14); }
  for (const w of words) { w.t--; if (w.big) { cx.globalAlpha = Math.min(1, w.t / 20); text(w.s, VW / 2, 190, 46, "#fff", "center", 800); if (w.s2) text(w.s2, VW / 2, 224, 20, c[2], "center"); cx.globalAlpha = 1; } else { cx.globalAlpha = Math.min(1, w.t / 20); text(w.s, w.x - G.cam.x, w.y - G.cam.y - (80 - w.t) * 0.3, 18, "#ffe39a", "center"); cx.globalAlpha = 1; } } words = words.filter((w) => w.t > 0);
}

function camera(snap) {
  const h = G.h, L = G.lock; let tx = h.x - VW * 0.42 + h.face * VW * 0.07, ty = clamp(h.y - 400, -900, 0); if (h.y > GROUND - 130) ty = Math.max(ty, -20);
  if (L) tx = L.w > VW ? clamp(h.x - VW / 2, L.x - 20, L.x + L.w - VW + 20) : L.x + (L.w - VW) / 2; tx = clamp(tx, 20, Math.max(20, G.s.w - VW - 20));
  G.cam.rx = snap ? tx : lerp(G.cam.rx ?? tx, tx, 0.09); G.cam.ry = snap ? ty : lerp(G.cam.ry ?? ty, ty, 0.09); const s = G.shake > 0.4 && !calm() ? G.shake : 0; G.cam.x = G.cam.rx + (Math.random() - 0.5) * s; G.cam.y = G.cam.ry + (Math.random() - 0.5) * s;
}
const calm = () => matchMedia("(prefers-reduced-motion: reduce)").matches;
function draw() {
  cx.setTransform(SC, 0, 0, SC, 0, 0); if (!G.h) return; camera();
  background(); cx.fillStyle = H().sky[2]; cx.globalAlpha = 0.10; cx.fillRect(0, 0, VW, VH); cx.globalAlpha = 1;
  for (const l of G.s.lamps) lamp(l); if (G.mode !== "title") for (const s of G.s.signs) sign(s);
  if (G.boss) drawBoss(G.boss); water(); for (const s of G.s.solids) if (!s.gone) ground(s);
  for (const c of G.s.hearts) heart(c); for (const w of G.waves) wave(w); for (const f of G.s.foes) drawFoe(f); for (const s of G.shots) shot(s); drawHero(); effects(); weather();
  if (G.s.flag) { const x = G.s.flag - G.cam.x, y = GROUND - G.cam.y; if (x < VW + 60) { limb(cx, [[x, y], [x, y - 150]], 5, "#c99a4a"); const f = (i) => Math.sin(G.t * 0.1 + i) * 5; shape(cx, [[x + 3, y - 148], [x + 40, y - 142 + f(1)], [x + 74, y - 130 + f(2)], [x + 40, y - 112 + f(1)], [x + 3, y - 106]], "#14d3b6", 3); } }
  const v = pic("shade" + VW, VW, VH, (g, w) => { const q = g.createRadialGradient(w / 2, VH * 0.52, VH * 0.45, w / 2, VH * 0.52, w * 0.66); q.addColorStop(0, "#02061400"); q.addColorStop(1, "#020614aa"); g.fillStyle = q; g.fillRect(0, 0, w, VH); }); put(v, 0, 0);
  if (G.mode !== "title") bars();
}
