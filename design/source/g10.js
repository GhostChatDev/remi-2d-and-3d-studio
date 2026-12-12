// 10 Horror platformer — low-res pixel horror: 320x180 x6, 8 desaturated colours (one deep red, used once), ordered dithering, darkness + lantern light, vignette, grain.
GENRES['10'] = {
  draw(ctx) {
    const w = 320, h = 180, r = RNG(1010);
    const G = ['#0b0b0d', '#1a1a1e', '#2b2a2e', '#403c3c', '#5a544e', '#7a7268', '#a59c8c']; const RED = '#8a1c1c';
    const pb = new PB(w, h);
    // sky + fog (lit values; darkness pass comes later)
    pb.vgrad(0, 0, w, 120, [G[2], G[3], G[4]]);
    // moon behind thin cloud
    pb.disc(70, 34, 13, G[6]); pb.disc(74, 31, 11, G[5]);
    pb.dith(40, 36, 80, 6, G[3], G[4], 0.5); pb.dith(52, 28, 60, 3, G[4], G[3], 0.6);
    // far forest (thin tall trunks)
    for (let i = 0; i < 40; i++) { const x = r() * w | 0, wd = 2 + (r() * 3 | 0); pb.rect(x, 30 + (r() * 30 | 0), wd, 140, G[3]); }
    pb.dith(0, 80, w, 40, G[3], G[4], 0.35);
    // the tall one (stands between trees, no face, too-long arms)
    const fx = 196, fy = 40;
    pb.rect(fx - 4, fy + 10, 9, 44, G[0]); pb.ell(fx, fy + 4, 5, 7, G[0]);
    pb.line(fx - 4, fy + 14, fx - 14, fy + 40, G[0]); pb.line(fx - 14, fy + 40, fx - 16, fy + 76, G[0]); pb.line(fx - 5, fy + 14, fx - 15, fy + 40, G[0]); pb.line(fx - 15, fy + 40, fx - 17, fy + 76, G[0]);
    pb.line(fx + 4, fy + 14, fx + 13, fy + 42, G[0]); pb.line(fx + 13, fy + 42, fx + 14, fy + 78, G[0]); pb.line(fx + 5, fy + 14, fx + 14, fy + 42, G[0]); pb.line(fx + 14, fy + 42, fx + 15, fy + 78, G[0]);
    // crooked branch-antlers and a hunch (its own shape)
    pb.line(fx - 2, fy - 2, fx - 8, fy - 14, G[0]); pb.line(fx - 6, fy - 10, fx - 13, fy - 13, G[0]); pb.line(fx - 8, fy - 14, fx - 7, fy - 20, G[0]);
    pb.line(fx + 2, fy - 2, fx + 9, fy - 12, G[0]); pb.line(fx + 7, fy - 9, fx + 14, fy - 10, G[0]); pb.line(fx + 9, fy - 12, fx + 11, fy - 19, G[0]);
    pb.ell(fx - 2, fy + 14, 8, 6, G[0]);
    for (const d of [-17, -16, 14, 15]) { pb.px(fx + d - 1, fy + 79, G[0]); pb.px(fx + d + 1, fy + 80, G[0]); }
    pb.rect(fx - 3, fy + 54, 3, 60, G[0]); pb.rect(fx + 1, fy + 54, 3, 60, G[0]);
    // mid forest: darker trunks with branches
    for (let i = 0; i < 12; i++) {
      const x = i * 28 + (r() * 10 | 0); if (Math.abs(x - fx) < 18) continue; const wd = 4 + (r() * 4 | 0);
      pb.rect(x, 0, wd, 150, G[2]);
      for (let k = 0; k < 3; k++) { const y = 20 + (r() * 60 | 0), d = r() < 0.5 ? -1 : 1; pb.line(x + (d > 0 ? wd : 0), y, x + d * (10 + r() * 12), y - 6 - r() * 8, G[2]); }
    }
    pb.dith(0, 110, w, 40, G[2], G[3], 0.5); // ground fog
    // house on the right with porch and one lit window
    pb.poly([[226, 60], [262, 36], [300, 60]], G[2]); pb.rect(232, 60, 64, 82, G[2]);
    for (let y = 62; y < 142; y += 4) pb.rect(232, y, 64, 1, G[1]);
    pb.rect(246, 76, 14, 18, G[5]); pb.rect(247, 77, 12, 16, G[6]); pb.rect(252, 77, 1, 16, G[3]); pb.rect(247, 84, 12, 1, G[3]);
    pb.rect(268, 108, 16, 34, G[1]); // door (dark)
    pb.rect(224, 132, 80, 4, G[3]); for (let x = 226; x < 304; x += 12) pb.rect(x, 136, 2, 14, G[2]);
    pb.rect(296, 0, 24, 180, G[1]);
    // dead tree in front, left
    pb.rect(18, 20, 10, 140, G[1]); pb.line(22, 50, 4, 30, G[1]); pb.line(23, 50, 5, 30, G[1]); pb.line(26, 40, 52, 18, G[1]); pb.line(26, 41, 52, 19, G[1]); pb.line(40, 30, 46, 10, G[1]);
    // hanging body-shaped sack on the branch (just a sack)
    pb.line(48, 21, 48, 34, G[3]); pb.ell(48, 40, 3, 6, G[3]);
    // ground: boardwalk path + grass
    pb.rect(0, 146, w, 34, G[2]);
    for (let x = 0; x < 230; x += 9) { pb.rect(x, 146, 8, 3, G[4]); pb.rect(x, 149, 8, 1, G[3]); }
    for (let x = 0; x < w; x += 2) { const hh = 1 + (r() * 4 | 0); if (x < 230 && r() < 0.6) continue; pb.rect(x, 146 - hh, 1, hh, G[2]); }
    pb.rect(0, 152, w, 28, G[1]);
    // broken fence
    for (let x = 100; x < 160; x += 8) { if (x === 132) continue; pb.rect(x, 128 + (x % 3), 2, 18, G[3]); }
    pb.line(100, 133, 128, 135, G[3]); pb.line(136, 132, 158, 130, G[3]);
    // crate to hide behind
    pb.rect(60, 132, 16, 14, G[4]); pb.rect(60, 132, 16, 1, G[5]); pb.line(60, 132, 75, 145, G[3]); pb.rect(75, 132, 1, 14, G[3]);
    // hero: small child with a lantern, 18 px
    const hx = 150, hy = 146;
    const hero = new PB(w, h);
    hero.rect(hx - 2, hy - 5, 2, 5, G[3]); hero.rect(hx + 1, hy - 5, 2, 5, G[3]);
    hero.rect(hx - 3, hy - 12, 7, 8, G[4]); hero.rect(hx - 3, hy - 12, 1, 7, G[5]);
    hero.disc(hx + 0.5, hy - 15, 3.5, G[5]); hero.rect(hx - 3, hy - 18, 7, 2, G[3]);
    hero.px(hx + 2, hy - 15, G[1]);
    hero.rect(hx + 4, hy - 10, 1, 3, G[4]); hero.rect(hx + 4, hy - 7, 3, 3, G[6]); hero.px(hx + 5, hy - 8, G[6]);
    pb.draw(hero.outline(G[0]));
    // ---------- darkness pass: lower each pixel along the grey ramp by distance from lights ----------
    const lights = [[hx + 5, hy - 6, 56, 0], [253, 85, 40, 1], [70, 34, 90, 2]];
    const idx = new Map(G.map((c, i) => [c32(c), i]));
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const v = pb.d[y * w + x]; const i0 = idx.get(v); if (i0 === undefined) continue;
      let light = 0; for (const [lx, ly, lr] of lights) { const d = Math.hypot(x - lx, y - ly) / lr; light = Math.max(light, 1 - d); }
      light = Math.max(light, 0.55 * Math.exp(-(((y - 112) / 26) ** 2)));
      const dark = 2.4 * (1 - Math.max(0, light)); // up to ~2-3 steps darker
      const th = (BAYER[y & 3][x & 3] + 0.5) / 16; const steps = Math.floor(dark) + ((dark % 1) > th ? 1 : 0);
      pb.d[y * w + x] = c32(G[Math.max(0, i0 - steps)]);
    }
    // vignette (dither to black at the edges)
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const dx = (x - w / 2) / (w / 2), dy = (y - h / 2) / (h / 2); const v = Math.max(0, Math.hypot(dx * 0.9, dy) - 0.75) * 2.2;
      if ((BAYER[y & 3][x & 3] + 0.5) / 16 < v) pb.px(x, y, G[0]);
    }
    // film grain: a few pixels one step lighter
    for (let i = 0; i < 500; i++) { const x = r() * w | 0, y = r() * h | 0; const v = idx.get(pb.get(x, y)); if (v !== undefined && v < 6) pb.px(x, y, G[v + 1]); }
    // the one red accent: two eyes under the porch, in the dark
    pb.rect(257, 145, 2, 1, RED); pb.rect(262, 145, 2, 1, RED);
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
