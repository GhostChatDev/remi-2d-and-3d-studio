// Style 03 — Low-res pixel horror. 256x144 base shown at 7x (whole-pixel scale, black border), 9 desaturated colours
// + one deep red accent used once, ordered dithering for every gradient, darkness lit only by the lantern
// (and a weak moon behind cloud), vignette and grain. Same scene as every style picture, but eerie.
GENRES['03'] = {
  draw(ctx) {
    const w = 256, h = 144, r = RNG(303);
    if (!F3['·']) F3['·'] = '000000010000000';
    const G = ['#0a0a0c', '#16151a', '#24212a', '#353039', '#4b4448', '#6a5f5c', '#8f8274', '#bdb09a', '#e2d6b4'];
    const RED = '#8a1c1c';
    const GP = [[0, 0.84], [0.15, 0.80], [0.40, 0.755], [0.58, 0.745], [0.78, 0.725], [0.92, 0.75], [1.0, 0.78]];
    const gyN = u => { for (let i = 0; i < GP.length - 1; i++) { const [a, ya] = GP[i], [b, yb] = GP[i + 1]; if (u <= b) { const t = (u - a) / (b - a); return ya + (yb - ya) * (1 - Math.cos(t * Math.PI)) / 2; } } return GP[GP.length - 1][1]; };
    const gy = x => Math.round(gyN(x / w) * h);
    const pb = new PB(w, h);
    // ---------- sky (lit values; the darkness pass comes later) ----------
    pb.vgrad(0, 0, w, 100, [G[3], G[4], G[5], G[6]]);
    for (let i = 0; i < 14; i++) pb.px(r() * w | 0, r() * 40 | 0, G[6]);
    // moon behind a band of cloud
    const mx = 36, my = 26;
    pb.disc(mx, my, 9, G[7]); pb.disc(mx + 2, my - 1, 7.5, G[6]); // a thin, sick crescent
    pb.dith(10, my - 1, 70, 4, G[4], G[5], 0.5); pb.dith(20, my + 4, 58, 3, G[5], G[4], 0.6); pb.dith(0, my + 8, 90, 3, G[3], G[4], 0.4);
    // ---------- distant hills, three layers ----------
    const lyr = (base, a1, f1, p1, a2, f2) => x => Math.round((base + a1 * Math.sin(x / w * f1 + p1) + a2 * Math.sin(x / w * f2)) * h);
    const L1 = lyr(0.60, 0.035, 7, 1, 0.015, 19), L2 = lyr(0.665, 0.035, 5, 2.5, 0.012, 23), L3 = lyr(0.715, 0.03, 4, 0.5, 0.01, 17);
    for (let x = 0; x < w; x++) { let y = L1(x); pb.dith(x, y, 1, h - y, G[4], G[3], 0.35); }
    for (let i = 0; i < 30; i++) { const x = r() * w | 0, y = L2(x); pb.line(x, y, x, y - 5 - (r() * 7 | 0), G[2]); pb.line(x, y - 4, x + (r() < 0.5 ? -2 : 2), y - 7, G[2]); } // dead trees
    for (let x = 0; x < w; x++) { const y = L2(x); pb.rect(x, y, 1, h - y, G[3]); }
    pb.dith(0, 92, w, 12, G[3], G[4], 0.4); // fog in the valley
    for (let x = 0; x < w; x++) { const y = L3(x); pb.rect(x, y, 1, h - y, G[2]); }
    // ---------- main hill ----------
    for (let x = 0; x < w; x++) { const y = gy(x); pb.rect(x, y, 1, h - y, G[4]); pb.px(x, y, G[5]); if (r() < 0.5) pb.px(x, y - 1, G[4]); }
    for (let i = 0; i < 200; i++) { const x = r() * w | 0, y = gy(x) + 2 + (r() * 40 | 0); pb.px(x, y, G[3]); }
    for (let x = 0; x < w; x += 2) if (r() < 0.4) { const y = gy(x); pb.line(x, y, x + 1, y - 2 - (r() * 2 | 0), G[5]); }
    // ---------- ruined tower: tall, black against the sky ----------
    const tx = 190, tw = 20, tb = gy(200) + 2, tt = 36;
    pb.poly([[tx, tb], [tx, tt + 2], [tx + 4, tt + 2], [tx + 4, tt - 2], [tx + 7, tt - 2], [tx + 7, tt + 4], [tx + 11, tt + 8], [tx + 13, tt + 3], [tx + 16, tt + 12], [tx + tw, tt + 14], [tx + tw, tb]], G[1]);
    pb.rect(tx, tt + 2, 2, tb - tt - 2, G[3]); pb.rect(tx + 4, tt - 2, 3, 1, G[3]); pb.rect(tx + 2, tt + 2, 2, 1, G[3]);
    for (let y = tt + 6, k = 0; y < tb; y += 5, k++) { pb.rect(tx + 2, y, tw - 2, 1, G[0]); for (let x = tx + (k & 1 ? 4 : 8); x < tx + tw; x += 8) pb.rect(x, y + 1, 1, 4, G[0]); }
    pb.rect(tx + 8, tt + 18, 5, 8, G[0]); pb.rect(tx + 9, tt + 17, 3, 1, G[0]);
    pb.rect(tx + 7, tb - 12, 6, 12, G[0]); pb.rect(tx + 8, tb - 13, 4, 1, G[0]);
    pb.line(tx + 15, tt + 28, tx + 13, tt + 40, G[0]);
    for (const [x, y] of [[tx - 4, tb - 1], [tx - 8, tb + 1], [tx + tw + 3, tb], [tx + tw + 8, tb + 1]]) { pb.rect(x, y - 1, 3, 2, G[3]); pb.px(x, y - 1, G[4]); }
    // a crow on the broken top
    pb.rect(tx + 5, tt - 4, 3, 2, G[0]); pb.px(tx + 8, tt - 4, G[0]); pb.px(tx + 4, tt - 3, G[0]); pb.px(tx + 6, tt - 5, G[0]);
    // tumbled block
    pb.rect(158, gy(160) - 4, 6, 4, G[3]); pb.rect(158, gy(160) - 4, 6, 1, G[4]);
    // ---------- wanderer (22 px) + fox: drawn small, outlined in the darkest colour ----------
    const act = new PB(w, h);
    const x0 = 102, y0 = gy(102);
    act.rect(x0 - 6, y0 - 1, 3, 1, G[2]); act.rect(x0 + 2, y0 - 1, 4, 1, G[3]);
    act.line(x0 - 2, y0 - 7, x0 - 5, y0 - 2, G[3]); act.line(x0 - 1, y0 - 7, x0 - 4, y0 - 2, G[3]);
    act.line(x0, y0 - 7, x0 + 3, y0 - 2, G[4]); act.line(x0 + 1, y0 - 7, x0 + 4, y0 - 2, G[4]);
    act.poly([[x0 - 3, y0 - 16], [x0 + 3, y0 - 16], [x0 + 4.5, y0 - 5], [x0 - 4, y0 - 5], [x0 - 8, y0 - 6]], G[5]);
    act.poly([[x0 - 3, y0 - 16], [x0 - 1, y0 - 16], [x0 - 3, y0 - 5], [x0 - 8, y0 - 6]], G[4]);
    act.disc(x0 + 0.5, y0 - 18.5, 3.6, G[5]);
    act.poly([[x0 - 2, y0 - 22], [x0 - 7.5, y0 - 24.5], [x0 - 3, y0 - 18.5]], G[5]); act.px(x0 - 4, y0 - 22, G[6]); act.px(x0 - 3, y0 - 22, G[6]);
    act.rect(x0 + 2, y0 - 20, 2, 3, G[7]); act.px(x0 + 3, y0 - 19, G[1]);
    act.line(x0 + 2, y0 - 14, x0 + 5, y0 - 11, G[6]); act.line(x0 + 2, y0 - 13, x0 + 5, y0 - 10, G[5]);
    act.px(x0 + 6, y0 - 10, G[7]);
    act.px(x0 + 6, y0 - 9, G[5]); act.rect(x0 + 5, y0 - 8, 3, 1, G[5]); act.rect(x0 + 5, y0 - 7, 3, 3, G[8]); act.rect(x0 + 5, y0 - 4, 3, 1, G[5]);
    // fox: low, wary, ears up, tail down
    const fx = 120, fy = gy(120);
    act.poly([[fx - 5, fy - 5], [fx - 12, fy - 3], [fx - 13, fy - 1], [fx - 6, fy - 3]], G[4]);
    act.rect(fx - 13, fy - 2, 2, 1, G[6]);
    act.ell(fx - 1, fy - 4, 4.5, 2, G[5]); act.rect(fx - 5, fy - 2, 1, 2, G[4]); act.rect(fx - 2, fy - 2, 1, 2, G[4]); act.rect(fx + 1, fy - 2, 1, 2, G[4]); act.rect(fx + 3, fy - 2, 1, 2, G[4]);
    act.disc(fx + 4.5, fy - 6, 2.2, G[5]); act.rect(fx + 6, fy - 6, 2, 1, G[6]); act.px(fx + 3, fy - 9, G[5]); act.px(fx + 5, fy - 9, G[5]);
    act.px(fx + 5, fy - 6, G[8]); // eye catches the lantern
    // ---------- darkness: lower every pixel down the ramp by distance from the lights ----------
    const lx = x0 + 6.5, ly = y0 - 5.5;
    const lights = [[lx, ly, 54], [mx, my, 40]];
    const idx = new Map(G.map((c, i) => [c32(c), i]));
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const v = pb.d[y * w + x]; const i0 = idx.get(v); if (i0 === undefined) continue;
      let light = 0; for (const [Lx, Ly, Lr] of lights) light = Math.max(light, 1 - Math.hypot(x - Lx, (y - Ly) * 1.2) / Lr);
      light = Math.max(light, 0.42 * Math.exp(-(((y - 94) / 20) ** 2)), 0.5 * (1 - Math.hypot(x - tx - 10, y - tt - 6) / 44)); // faint glow of fog on the horizon
      const dark = 3.3 * (1 - Math.max(0, light)) ** 1.15 - 1.6 * Math.max(0, light - 0.55) / 0.45;
      const th = (BAYER[(y + 2) & 3][(x + 1) & 3] + 0.5) / 16; const st = Math.floor(dark) + (((dark % 1) + 1) % 1 > th ? 1 : 0);
      pb.d[y * w + x] = c32(G[Math.max(0, Math.min(7, i0 - st))]);
    }
    // lantern halo: two dithered rings, then the flame
    for (let y = ly - 14; y <= ly + 14; y++) for (let x = lx - 14; x <= lx + 14; x++) {
      const d = Math.hypot(x + 0.5 - lx, y + 0.5 - ly), th = (BAYER[y & 3][x & 3] + 0.5) / 16; const v = idx.get(pb.get(x, y)); if (v === undefined) continue;
      if (d < 4) pb.px(x, y, G[Math.min(8, v + 2)]); else if (d < 8 && th < 0.55) pb.px(x, y, G[Math.min(8, v + 2)]); else if (d < 14 && th < 0.3) pb.px(x, y, G[Math.min(8, v + 1)]);
    }
    // actors on top, lit by their own lantern (far side one step darker, no dither)
    const actO = act.outline(G[0]); const idxA = new Map(G.map((c, i) => [c32(c), i]));
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = actO.d[y * w + x]; if (!v) continue; const i = idxA.get(v); const d = Math.hypot(x - lx, y - ly); pb.d[y * w + x] = c32(G[Math.max(0, i - (d > 16 ? 1 : 0))]); }
    // fireflies: few, pale, slow — they could be anything
    for (const [x, y] of [[70, 92], [86, 80], [140, 86], [156, 98], [60, 104], [176, 74], [230, 92]]) { pb.px(x, y, G[7]); pb.px(x + 1, y, G[5]); }
    // vignette (dither to black at the edges)
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const dx = (x - w * 0.45) / (w / 2), dy = (y - h * 0.55) / (h / 2); const v = Math.max(0, Math.hypot(dx * 0.85, dy) - 0.7) * 2.0;
      if ((BAYER[y & 3][x & 3] + 0.5) / 16 < v) pb.px(x, y, G[0]);
    }
    // grain: a few pixels one step lighter
    for (let i = 0; i < 380; i++) { const x = r() * w | 0, y = r() * h | 0; const v = idx.get(pb.get(x, y)); if (v !== undefined && v < 5) pb.px(x, y, G[v + 1]); }
    // the one red accent: something watching from the tower window
    pb.px(tx + 9, tt + 21, RED); pb.px(tx + 11, tt + 21, RED);
    // ---------- label card ----------
    const label = '03 · low-res pixel horror';
    const cw = ptextW(label) + 8, cx0 = 3, cy0 = 118;
    pb.rect(cx0, cy0, cw, 23, G[0]); pb.rect(cx0 + 1, cy0 + 1, cw - 2, 21, G[1]);
    ptext(pb, label, cx0 + 4, cy0 + 3, G[7]);
    [G[1], G[3], G[5], G[7], G[8], RED].forEach((c, i) => { pb.rect(cx0 + 4 + i * 10, cy0 + 11, 9, 8, G[0]); pb.rect(cx0 + 5 + i * 10, cy0 + 12, 7, 6, c); });
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
