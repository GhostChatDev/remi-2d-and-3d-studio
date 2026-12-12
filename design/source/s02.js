// Style 02 — 32-bit pixel art (detailed pixel). 480x270 base, x4 nearest neighbour, ~56 colours in hue-shifted ramps of 4-7,
// selective outline (each outline takes a dark shade of the fill next to it), rim light from behind (the moon, top-left),
// warm lantern light on the front, glow drawn in pixels with dithering. Same scene as every style picture.
GENRES['02'] = {
  draw(ctx) {
    const w = 480, h = 270, r = RNG(202);
    if (!F3['·']) F3['·'] = '000000010000000';
    // ---------- ramps (dark -> light, shadows cooler, lights warmer) ----------
    const R = {
      sky: ['#141230', '#1f1a44', '#2e2458', '#47306a', '#6a3a78', '#9a4a7c', '#c85e7c', '#ec8a7c', '#f8b88a'],
      moon: ['#9a8aa0', '#c8b0a8', '#f0dcc0', '#fff6e0'],
      far: ['#7a4a80', '#8a5a8a'], mid: ['#563a70', '#62437a'], near: ['#3a2a5a', '#44305f'],
      grass: ['#142a34', '#1e4040', '#2a5a48', '#3e7a50', '#5e9e58', '#94c46a', '#d0d878'],
      stone: ['#1e1a30', '#2e2a44', '#48405e', '#665e7a', '#8a809a', '#b4a8b8'],
      cloak: ['#101e38', '#183050', '#22466c', '#30628a', '#4a86aa', '#80b8d0'],
      skin: ['#9a5a50', '#d89078', '#f8c4a0'],
      lea: ['#2a1620', '#4a2a28', '#6e4030', '#966040'],
      fox: ['#5a1e1e', '#9a3420', '#d0582a', '#f08a3a', '#ffc070'], cream: ['#c8b8b0', '#fff6e8'],
      lamp: ['#6a4020', '#b07a30', '#ffd060', '#fff0a0'],
      fly: ['#b8f060', '#e8ff90'],
    };
    const PAL = Object.values(R).flat();
    // colour -> [ramp, index] (for rim light and selective outline)
    const RI = new Map(); for (const k in R) R[k].forEach((c, i) => { if (!RI.has(c32(c))) RI.set(c32(c), [R[k], i]); });
    const step = (v, n) => { const e = RI.get(v); if (!e) return v; const [ramp, i] = e; return c32(ramp[Math.max(0, Math.min(ramp.length - 1, i + n))]); };
    // ---------- shared layout (normalised) ----------
    const GP = [[0, 0.84], [0.15, 0.80], [0.40, 0.755], [0.58, 0.745], [0.78, 0.725], [0.92, 0.75], [1.0, 0.78]];
    const gyN = u => { for (let i = 0; i < GP.length - 1; i++) { const [a, ya] = GP[i], [b, yb] = GP[i + 1]; if (u <= b) { const t = (u - a) / (b - a); return ya + (yb - ya) * (1 - Math.cos(t * Math.PI)) / 2; } } return GP[GP.length - 1][1]; };
    const gy = x => Math.round(gyN(x / w) * h);
    const pb = new PB(w, h);
    // ---------- sky + moon ----------
    pb.vgrad(0, 0, w, 186, R.sky.slice(0, 8));
    for (let i = 0; i < 70; i++) { const x = r() * w | 0, y = r() * 96 | 0; pb.px(x, y, r() < 0.25 ? R.moon[3] : r() < 0.5 ? R.moon[2] : R.moon[1]); }
    for (const [x, y] of [[150, 20], [262, 34], [322, 14], [436, 46], [208, 70]]) { pb.px(x, y, R.moon[3]); for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) pb.px(x + dx, y + dy, R.moon[2]); pb.px(x + 2, y, R.moon[1]); pb.px(x - 2, y, R.moon[1]); }
    const mx = 67, my = 48;
    // dithered halo around the moon
    for (let y = my - 34; y < my + 34; y++) for (let x = mx - 34; x < mx + 34; x++) { const d = Math.hypot(x + 0.5 - mx, y + 0.5 - my), th = (BAYER[y & 3][x & 3] + 0.5) / 16; if (d < 34 && d > 17 && th < 0.45 * (1 - (d - 17) / 17)) pb.px(x, y, step(pb.get(x, y), 1)); }
    pb.disc(mx, my, 17, R.moon[1]); pb.disc(mx - 1.5, my - 1.5, 15.5, R.moon[2]); pb.disc(mx - 3, my - 3, 11, R.moon[3]);
    for (const [cx, cy, cr] of [[mx + 5, my + 4, 3.2], [mx - 6, my + 6, 2.2], [mx + 3, my - 7, 2], [mx - 4, my - 2, 1.4], [mx + 9, my - 2, 1.5]]) { pb.disc(cx, cy, cr, R.moon[1]); pb.disc(cx - 0.6, cy - 0.6, cr * 0.6, R.moon[2]); }
    // ---------- distant hills: 3 layers ----------
    const ly = (base, a1, f1, p1, a2, f2) => x => Math.round((base + a1 * Math.sin(x / w * f1 + p1) + a2 * Math.sin(x / w * f2)) * h);
    const L1 = ly(0.60, 0.035, 7, 1, 0.015, 19), L2 = ly(0.665, 0.035, 5, 2.5, 0.012, 23), L3 = ly(0.715, 0.03, 4, 0.5, 0.01, 17);
    for (let x = 0; x < w; x++) { const y = L1(x); pb.rect(x, y, 1, h - y, R.far[0]); pb.px(x, y, R.far[1]); if (x % 3 === 0) pb.px(x, y + 1, R.far[1]); }
    for (let i = 0; i < 34; i++) { const x = r() * w | 0, y = L2(x), th = 9 + (r() * 8 | 0); pb.poly([[x - 4, y + 2], [x, y - th], [x + 4, y + 2]], R.mid[0]); pb.line(x, y - th + 1, x - 2, y - th + 6, R.mid[1]); }
    for (let x = 0; x < w; x++) { const y = L2(x); pb.rect(x, y, 1, h - y, R.mid[0]); pb.px(x, y, R.mid[1]); }
    for (let x = 0; x < w; x++) { const y = L2(x); for (let j = 4; j < 22; j++) { const th = (BAYER[(y + j) & 3][x & 3] + 0.5) / 16; if (th < 0.35 * (1 - j / 22)) pb.px(x, y + j, R.mid[1]); } }
    for (let x = 0; x < w; x++) { const y = L3(x); pb.rect(x, y, 1, h - y, R.near[0]); pb.px(x, y, R.near[1]); }
    for (let i = 0; i < 12; i++) { const x = r() * w | 0, y = L3(x); pb.ell(x, y - 2, 5 + r() * 4, 4, R.near[0]); pb.px(x - 2, y - 5, R.near[1]); }
    // ---------- main hill ----------
    const hill = new PB(w, h);
    for (let x = 0; x < w; x++) {
      const y0 = gy(x);
      for (let y = y0; y < h; y++) { const t = (y - y0) / 70, th = (BAYER[y & 3][x & 3] + 0.5) / 16; const k = t < 0.05 ? 3 : t < 0.3 ? (t - 0.05) / 0.25 > th ? 2 : 3 : t < 1 ? (t - 0.3) / 0.7 > th ? 1 : 2 : 1; hill.px(x, y, R.grass[k]); }
      hill.px(x, y0, R.grass[5]); hill.px(x, y0 + 1, R.grass[4]); hill.px(x, y0 + 2, R.grass[4]);
    }
    // grass blades along the crest, rim-lit from behind (left)
    for (let x = 0; x < w; x++) { if (r() < 0.6) { const y = gy(x), hh = 1 + (r() * 4 | 0); hill.line(x, y, x + (r() < 0.5 ? 0 : 1), y - hh, R.grass[4]); hill.px(x, y - hh, R.grass[5]); } }
    // clumps, flowers, stones
    for (let i = 0; i < 320; i++) { const x = r() * w | 0, y = gy(x) + 4 + (r() * (h - gy(x)) | 0); hill.px(x, y, R.grass[r() < 0.5 ? 0 : 3]); hill.px(x + 1, y - 1, R.grass[1]); hill.px(x - 1, y - 1, R.grass[3]); }
    for (let i = 0; i < 26; i++) { const x = r() * w | 0, y = gy(x) + 3 + (r() * 22 | 0); const c = [R.fox[3], R.cream[1], R.moon[2], R.sky[6]][i % 4]; hill.px(x, y, c); hill.px(x, y + 1, R.grass[2]); }
    for (let i = 0; i < 12; i++) { const x = 20 + r() * 440 | 0, y = gy(x) + 10 + (r() * 46 | 0); if (x < 170 && y > 220) continue; hill.ell(x, y, 3, 2, R.stone[2]); hill.px(x - 1, y - 1, R.stone[4]); hill.rect(x - 2, y + 1, 5, 1, R.grass[1]); }
    // bushes
    for (const [bx, s0] of [[48, 10], [64, 7], [440, 9], [458, 12]]) { const by = gy(bx) + 2; hill.ell(bx, by - s0 * 0.6, s0, s0 * 0.75, R.grass[2]); hill.ell(bx - s0 * 0.2, by - s0 * 0.8, s0 * 0.8, s0 * 0.55, R.grass[3]); hill.ell(bx - s0 * 0.4, by - s0 * 1.0, s0 * 0.45, s0 * 0.35, R.grass[4]); hill.px(bx - s0 * 0.7, by - s0 * 1.1, R.grass[5]); }
    // ---------- ruined tower ----------
    const obj = new PB(w, h);
    const tx = 354, tw = 40, tb = gy(374) + 3, tt = 82;
    const crown = [[tx, tt + 14], [tx, tt + 3], [tx + 6, tt + 3], [tx + 6, tt - 3], [tx + 12, tt - 3], [tx + 12, tt + 6], [tx + 17, tt + 12], [tx + 22, tt + 6], [tx + 27, tt + 17], [tx + 31, tt + 14], [tx + 34, tt + 24], [tx + tw, tt + 26], [tx + tw, tt + 40], [tx, tt + 40]];
    obj.poly(crown, R.stone[3]); obj.rect(tx, tt + 38, tw, tb - tt - 38, R.stone[3]);
    // bricks: each with a lit top-left and a shaded bottom-right
    for (let row = 0, y = tt - 3; y < tb; row++, y += 7) {
      for (let x = tx - (row & 1 ? 5 : 0); x < tx + tw; x += 10) {
        for (let j = 0; j < 7; j++) for (let i = 0; i < 10; i++) {
          const X = x + i, Y = y + j; if (X < tx || X >= tx + tw || !obj.get(X, Y)) continue;
          const side = (X - tx) / tw; let k = side < 0.12 ? 4 : side > 0.7 ? 2 : 3;
          if (j === 6 || i === 9) k = side > 0.7 ? 0 : 1; else if (j === 0 || i === 0) k = Math.min(5, k + 1);
          obj.px(X, Y, R.stone[k]);
        }
      }
    }
    // cracks, a gap, windows, door
    obj.line(tx + 27, tt + 46, tx + 23, tt + 62, R.stone[0]); obj.line(tx + 23, tt + 62, tx + 26, tt + 72, R.stone[0]);
    obj.rect(tx + 4, tt + 74, 7, 5, R.stone[1]); obj.rect(tx + 4, tt + 74, 7, 1, R.stone[0]);
    obj.rect(tx + 14, tt + 30, 11, 16, R.stone[0]); obj.ell(tx + 19.5, tt + 30, 5.5, 4, R.stone[0]); obj.rect(tx + 14, tt + 45, 11, 2, R.stone[4]);
    obj.rect(tx + 13, tb - 26, 14, 26, R.stone[0]); obj.ell(tx + 20, tb - 26, 7, 5, R.stone[0]); obj.rect(tx + 15, tb - 24, 2, 24, R.stone[1]);
    // ivy on the shaded side, leaves in grass ramp
    for (let i = 0; i < 70; i++) { const y = tt + 24 + (r() * (tb - tt - 26) | 0), x = tx + tw - 1 - (r() * (6 + (y - tt) / 14) | 0); obj.px(x, y, R.grass[1 + (r() * 3 | 0)]); }
    obj.line(tx + tw - 2, tt + 26, tx + tw - 5, tb, R.grass[1]);
    // rubble
    for (const [x, y, s] of [[tx - 9, tb - 2, 4], [tx - 17, tb + 2, 3], [tx + tw + 6, tb - 1, 4], [tx + tw + 15, tb + 3, 3], [tx - 3, tb + 1, 2]]) { obj.ell(x, y, s + 1.5, s, R.stone[3]); obj.ell(x - 1, y - 1, s * 0.7, s * 0.5, R.stone[4]); obj.rect(x - s, y + s - 1, s * 2, 1, R.stone[2]); }
    // a tumbled block on the slope
    const bx = 296, by = gy(300); obj.rect(bx, by - 8, 11, 8, R.stone[3]); obj.rect(bx, by - 8, 11, 1, R.stone[4]); obj.rect(bx + 9, by - 8, 2, 8, R.stone[2]); obj.px(bx, by - 8, R.stone[5]);
    // ---------- actors: wanderer + fox (unit shapes scaled up, then shaded) ----------
    const act = new PB(w, h);
    const x0 = 192, y0 = gy(192), s = 1.75;
    const Pt = (x, y) => [x0 + x * s, y0 + y * s];
    const poly = (pts, c) => act.poly(pts.map(([x, y]) => Pt(x, y)), c);
    const rect = (x, y, ww, hh, c) => poly([[x, y], [x + ww, y], [x + ww, y + hh], [x, y + hh]], c);
    // back leg (in shadow) + boot
    poly([[-3, -11], [1, -11], [-4, -2], [-8, -2]], R.cloak[1]); poly([[-9.5, -2.6], [-4, -2.6], [-3.6, 0], [-9.5, 0]], R.lea[1]);
    // front leg + boot
    poly([[-1, -11], [3, -11], [7, -2], [3, -2]], R.cloak[2]); poly([[2.6, -2.6], [8.2, -2.6], [9.6, -0.6], [9.6, 0], [2.6, 0]], R.lea[2]); rect(3, -2.6, 5, 0.6, R.lea[3]);
    // cloak
    poly([[-4, -24], [4, -24], [6, -9], [2, -8], [-6, -8], [-11, -10]], R.cloak[3]);
    poly([[-4, -24], [-1.5, -24], [-4, -9], [-11, -10]], R.cloak[2]);
    poly([[-8, -10.2], [-11, -10], [-9, -9]], R.cloak[1]);
    poly([[0.5, -21], [1.6, -21], [3.4, -8.4], [2.2, -8.2]], R.cloak[2]); // fold
    poly([[-3.2, -18], [-2.4, -18], [-5, -9], [-6, -9]], R.cloak[1]); // fold
    poly([[4, -14], [5.6, -13], [6, -9], [4.4, -8.6]], R.cloak[4]); // lit by lantern
    // belt + satchel
    rect(-5, -15.2, 10.5, 1.1, R.lea[1]); rect(1.6, -15.4, 1.4, 1.4, R.lamp[2]);
    poly([[-8, -15.5], [-3.6, -15.5], [-3.6, -11], [-8, -11]], R.lea[2]); rect(-8, -15.5, 4.4, 1, R.lea[3]); rect(-6.5, -14, 1, 1, R.lamp[1]);
    // hood
    act.disc(...Pt(1, -27), 5.5 * s, R.cloak[3]);
    poly([[-3, -29], [-11, -33], [-1, -32.4]], R.cloak[3]);
    poly([[-3.6, -27], [-1.5, -30], [-1, -24], [-4, -24]], R.cloak[2]);
    // face in the hood opening
    poly([[2.6, -29.6], [6.4, -29.6], [6.6, -25.4], [2.8, -25]], R.skin[2]);
    poly([[2.6, -29.6], [4, -29.6], [3.4, -25], [2.8, -25]], R.skin[1]);
    act.rect(...Pt(5, -28.4).map(Math.round), 1, 2, R.lea[0]); act.px(...Pt(6.2, -26.6), R.skin[1]);
    poly([[2, -31.6], [6.2, -31], [6.8, -29.6], [2.4, -29.4]], R.cloak[2]); // hood brim shadow on the brow
    // scarf
    poly([[-2.4, -23.4], [5.2, -23.4], [5.4, -21], [-2.4, -21]], R.fox[2]); poly([[-2.4, -22], [5.4, -22], [5.4, -21], [-2.4, -21]], R.fox[1]);
    poly([[-2, -23.4], [-9.4, -22.6], [-10, -20.6], [-7, -20.4], [-2, -21.2]], R.fox[2]); poly([[-9.4, -21.6], [-10, -20.6], [-7, -20.4]], R.fox[1]);
    // arm reaching forward
    poly([[2.6, -21.8], [6, -21], [9.2, -16.6], [9.2, -15], [6.6, -15], [3, -18]], R.cloak[3]); poly([[6.4, -17], [9.2, -16.6], [9.2, -15], [6.6, -15]], R.cloak[4]);
    poly([[8.8, -17.4], [11.2, -17.2], [11.2, -15], [8.8, -15]], R.skin[2]);
    // lantern: ring, cap, glass, base
    act.px(...Pt(10.2, -15.2), R.lamp[1]); act.px(...Pt(10.2, -14.6), R.lamp[1]);
    poly([[8.2, -14.4], [12.4, -14.4], [13, -13.4], [7.6, -13.4]], R.lamp[1]);
    poly([[8, -13.4], [12.6, -13.4], [12.6, -9.4], [8, -9.4]], R.lamp[2]);
    poly([[9.2, -12.6], [11.4, -12.6], [11.4, -10.2], [9.2, -10.2]], R.lamp[3]);
    poly([[7.6, -9.4], [13, -9.4], [12.4, -8.4], [8.2, -8.4]], R.lamp[0]);
    poly([[8, -13.4], [8.6, -13.4], [8.6, -9.4], [8, -9.4]], R.lamp[1]); poly([[12, -13.4], [12.6, -13.4], [12.6, -9.4], [12, -9.4]], R.lamp[1]);
    // fox (18 px tall), trotting ahead toward the tower
    const fx = 251, fy = gy(243), fs = 1.55;
    const FP = (x, y) => [fx + x * fs, fy + y * fs];
    const fpoly = (pts, c) => act.poly(pts.map(([x, y]) => FP(x, y)), c);
    fpoly([[-5, -7], [-10, -11], [-16, -12], [-18, -10.4], [-14, -7.6], [-6, -4]], R.fox[2]);
    fpoly([[-10, -9], [-16, -10], [-14, -7.6], [-8, -6]], R.fox[1]);
    fpoly([[-15, -12], [-18, -10.4], [-16.5, -9.4], [-14.5, -11]], R.cream[1]);
    act.ell(...FP(-1, -6), 6 * fs, 3 * fs, R.fox[2]);
    fpoly([[-6, -5], [4, -5], [4, -3.4], [-6, -3.4]], R.fox[1]);
    fpoly([[-4, -9], [3, -9], [3, -8.2], [-4, -8.2]], R.fox[3]);
    for (const [lx, back] of [[-5.4, 1], [-3.2, 0], [1.6, 1], [3.6, 0]]) { fpoly([[lx, -4], [lx + 1.1, -4], [lx + 1.1 + (back ? -0.6 : 0.6), 0], [lx + (back ? -0.6 : 0.6), 0]], back ? R.fox[1] : R.fox[2]); fpoly([[lx - 0.4 + (back ? -0.6 : 0.6), -0.9], [lx + 1.4 + (back ? -0.6 : 0.6), -0.9], [lx + 1.4 + (back ? -0.6 : 0.6), 0], [lx - 0.4 + (back ? -0.6 : 0.6), 0]], R.lea[0]); }
    act.disc(...FP(6, -10), 3.2 * fs, R.fox[2]);
    fpoly([[7, -10.4], [11.4, -9.4], [11, -8], [7, -7.6]], R.cream[1]); act.px(...FP(11.4, -9.4), R.lea[0]);
    fpoly([[3, -12], [4, -16.4], [6.2, -12.8]], R.fox[2]); fpoly([[6.2, -12.8], [8.2, -16.4], [9.4, -12]], R.fox[2]);
    fpoly([[3.8, -12.8], [4.2, -15], [5.4, -13]], R.fox[0]); fpoly([[7, -13], [8, -15], [8.6, -12.4]], R.fox[0]);
    act.px(...FP(7.4, -11), R.lea[0]); fpoly([[3, -8.4], [6, -8.4], [5.6, -5], [3, -5.6]], R.cream[1]);
    // ---------- light on the actors ----------
    // rim light from behind (moon top-left): two pixels wide on the back edges
    const rimSrc = new Uint32Array(act.d);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const v = rimSrc[y * w + x]; if (!v) continue; const g = (X, Y) => (X < 0 || Y < 0 || X >= w || Y >= h) ? 0 : rimSrc[Y * w + X];
      if (!g(x - 1, y) || !g(x, y - 1)) act.d[y * w + x] = step(v, 3);
      else if (!g(x - 2, y) || !g(x, y - 2) || !g(x - 1, y - 1)) act.d[y * w + x] = step(v, 1);
    }
    // lantern light on the front faces (edges facing right, near the lantern)
    const [lx, lyy] = Pt(10.3, -11.2);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const v = rimSrc[y * w + x]; if (!v) continue; const d = Math.hypot(x - lx, y - lyy); if (d > 40) continue;
      const open = !rimSrc[y * w + x + 1] || !rimSrc[y * w + x + 2];
      if (open && d < 40) act.d[y * w + x] = step(act.d[y * w + x], d < 20 ? 2 : 1);
    }
    // ---------- compose ----------
    pb.draw(hill);
    // lantern light on the ground: dithered steps up the grass ramp
    for (let y = lyy - 40; y < lyy + 46; y++) for (let x = lx - 70; x < lx + 70; x++) {
      if (x < 0 || y < 0 || x >= w || y >= h) continue; const v = pb.get(x, y); if (!RI.has(v) || RI.get(v)[0] !== R.grass) continue;
      const d = Math.hypot((x - lx) / 70, (y - lyy) / 42); if (d >= 1) continue;
      const lv = (1 - d) * 3, th = (BAYER[y & 3][x & 3] + 0.5) / 16; pb.d[y * w + x] = step(v, Math.floor(lv) + ((lv % 1) > th ? 1 : 0));
    }
    // halo around the flame
    for (let y = lyy - 18; y <= lyy + 18; y++) for (let x = lx - 18; x <= lx + 18; x++) {
      const d = Math.hypot(x + 0.5 - lx, y + 0.5 - lyy), th = (BAYER[y & 3][x & 3] + 0.5) / 16;
      if (d < 6) { if (th < 0.5) pb.px(x, y, R.lamp[3]); else pb.px(x, y, R.lamp[2]); } else if (d < 10 && th < 0.5) pb.px(x, y, R.lamp[2]); else if (d < 14 && th < 0.25) pb.px(x, y, R.lamp[1]); else if (d < 18 && th < 0.07) pb.px(x, y, R.lamp[1]);
    }
    // tower: rim light from behind (left edge), then selective outline
    obj.rim(c => hex32(step(c32(c), 2)), -1, 0);
    const selout = o => o.outline(v => step(v, -3));
    pb.draw(selout(obj));
    pb.draw(selout(act));
    // fireflies: 2 px core + dithered glow
    for (const [x, y] of [[132, 168], [160, 150], [256, 156], [280, 178], [110, 192], [312, 138], [228, 128], [418, 156], [336, 176], [86, 160], [452, 182], [290, 116], [372, 228], [430, 240], [320, 248], [180, 236]]) {
      for (let j = -3; j <= 3; j++) for (let i = -3; i <= 3; i++) { const d = Math.hypot(i, j); if (d < 3.2 && d > 1 && ((x + i + y + j) & 1)) pb.px(x + i, y + j, step(pb.get(x + i, y + j), 1)); }
      pb.rect(x, y, 2, 1, R.fly[1]); pb.rect(x, y + 1, 2, 1, R.fly[0]);
    }
    // dark foreground blades
    for (let x = 0; x < w; x += 3) { const hh = 4 + (r() * 9 | 0); pb.poly([[x, h], [x + 1 + (r() * 3 | 0), h - hh], [x + 3, h]], R.grass[0]); if (r() < 0.4) pb.px(x + 1, h - hh + 1, R.grass[1]); }
    // ---------- label card ----------
    const label = '02 · 32-bit pixel art';
    const cw = ptextW(label) + 14, cx0 = 8, cy0 = 226;
    pb.rect(cx0, cy0, cw, 36, R.sky[0]); pb.rect(cx0 + 1, cy0 + 1, cw - 2, 34, R.sky[2]); pb.rect(cx0 + 1, cy0 + 1, cw - 2, 1, R.sky[3]); pb.rect(cx0 + 1, cy0 + 34, cw - 2, 1, R.sky[1]);
    ptext(pb, label, cx0 + 7, cy0 + 6, R.moon[3], 1, R.sky[0]);
    [R.sky[6], R.mid[1], R.grass[4], R.cloak[3], R.fox[2], R.lamp[2]].forEach((c, i) => { pb.rect(cx0 + 7 + i * 13, cy0 + 16, 11, 13, R.sky[0]); pb.rect(cx0 + 8 + i * 13, cy0 + 17, 9, 11, c); pb.rect(cx0 + 8 + i * 13, cy0 + 17, 9, 1, hex32(step(c32(c), 1))); });
    pb.snap(PAL);
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
