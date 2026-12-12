// 02 Metroidvania — 32-bit pixel, 480x270 base, x4. Selective outline, rim light, pixel glows.
GENRES['02'] = {
  draw(ctx) {
    const w = 480, h = 270, r = RNG(22);
    const R = {
      cave: ['#070a14', '#0c1424', '#122036', '#1a2c48', '#24405e'],
      ruin: ['#1a2a3a', '#26404e', '#355a64', '#4a7478', '#6a948e'],
      stone: ['#141a2a', '#222c40', '#34445a', '#4c6276', '#6e8a98', '#a4bcc0'],
      moss: ['#1c3a2c', '#2a5a38', '#3e7e44', '#62a44c', '#9ccc5c'],
      cloak: ['#14142e', '#222650', '#30407a', '#4a62a0', '#7a96c8'],
      skin: ['#6a3a3a', '#b0705a', '#e0a882', '#f8d8b4'],
      amber: ['#5a2010', '#a8441a', '#e8781e', '#ffb03a', '#ffe08a', '#fff8dc'],
      teal: ['#0a3a4a', '#0e6a7a', '#1aa8b0', '#4ae0d8', '#b0fff0'],
      bug: ['#2a0e22', '#4e1a34', '#7a2a44', '#b04456', '#e07a6a'],
      jelly: ['#1a2a5a', '#3a4aa0', '#7a6ae0', '#c0a8ff', '#f0e4ff'],
      hp: ['#4a0e24', '#a01e3c', '#ff3c64', '#ff9aaa'],
      ui: ['#05060c', '#0e1222', '#1c2440', '#3a4a70', '#8aa0c8', '#e8f0ff'],
    };
    const PAL = Object.values(R).flat();
    const pb = new PB(w, h);
    // far cave wall
    pb.vgrad(0, 0, w, h, [R.cave[2], R.cave[1], R.cave[1], R.cave[0]]);
    for (let i = 0; i < 9; i++) { // big rock masses
      const x = i * 60 - 20 + r() * 20, y = 20 + r() * 120, rx = 40 + r() * 30, ry = 50 + r() * 40;
      pb.ell(x, y, rx, ry, R.cave[2]); pb.ell(x - 8, y - 10, rx * 0.7, ry * 0.6, R.cave[3]);
    }
    // light shafts from top-left (dithered)
    for (const [x0, wd] of [[60, 34], [150, 22], [250, 40], [360, 18]]) {
      for (let y = 0; y < 230; y++) { const x = x0 + y * 0.45; const fade = 0.45 * (1 - y / 230); for (let i = 0; i < wd; i++) { const xx = Math.round(x + i); const v = pb.get(xx, y); if (v && (BAYER[y & 3][xx & 3] + 0.5) / 16 < fade) pb.px(xx, y, mix(hex32(v), R.teal[3], 0.35)); } }
    }
    // mid ruins: arches and columns (scroll 0.4)
    const mid = new PB(w, h);
    for (const ax of [20, 170, 320]) {
      mid.rect(ax, 70, 18, 200, R.ruin[1]); mid.rect(ax + 110, 70, 18, 200, R.ruin[1]);
      mid.rect(ax, 70, 4, 200, R.ruin[2]); mid.rect(ax + 110, 70, 4, 200, R.ruin[2]);
      for (let t = 0; t <= 1.0001; t += 0.01) { const a = Math.PI * (1 - t); const x = ax + 64 + Math.cos(a) * 55, y = 76 - Math.sin(a) * 40; mid.rect(Math.round(x) - 5, Math.round(y) - 5, 11, 10, R.ruin[1]); }
      for (let t = 0; t <= 1.0001; t += 0.02) { const a = Math.PI * (1 - t); const x = ax + 64 + Math.cos(a) * 60, y = 72 - Math.sin(a) * 45; mid.px(x, y, R.ruin[2]); }
      for (let y = 80; y < 270; y += 14) { mid.rect(ax, y, 18, 1, R.ruin[0]); mid.rect(ax + 110, y, 18, 1, R.ruin[0]); }
    }
    // break one arch
    mid.rect(200, 20, 60, 34, 0); for (let i = 0; i < 40; i++) mid.px(200 + r() * 60, 30 + r() * 26, 0);
    pb.draw(mid);
    // near background: hanging roots and vines
    for (let i = 0; i < 26; i++) {
      let x = r() * w, len = 30 + r() * 90; const col = r() < 0.5 ? R.moss[0] : R.cave[0];
      for (let y = 0; y < len; y++) { x += Math.sin(y * 0.15 + i) * 0.4; pb.px(x, y, col); if (r() < 0.06) { pb.px(x + 1, y, R.moss[1]); pb.px(x - 1, y + 1, R.moss[1]); } }
    }
    // ---- play layer (tiles 16 px) ----
    const play = new PB(w, h);
    function brick(x, y, top) {
      play.rect(x, y, 16, 16, R.stone[2]);
      play.rect(x, y, 16, 1, R.stone[3]); play.rect(x, y, 1, 16, R.stone[3]); play.rect(x + 15, y + 1, 1, 15, R.stone[1]); play.rect(x + 1, y + 15, 15, 1, R.stone[1]);
      play.px(x + 1, y + 1, R.stone[4]); if (((x * 7 + y * 3) >> 4) % 3 === 0) { play.line(x + 4, y + 5, x + 8, y + 9, R.stone[1]); play.px(x + 5, y + 5, R.stone[3]); }
      if (top) { play.rect(x, y - 1, 16, 4, R.moss[2]); play.rect(x, y - 1, 16, 1, R.moss[4]); for (let i = 0; i < 16; i += 2) play.rect(x + i, y + 3, 1, 1 + ((x + i) * 13 % 4), R.moss[1]); play.px(x + 3, y - 2, R.moss[3]); play.px(x + 11, y - 3, R.moss[3]); play.px(x + 11, y - 2, R.moss[3]); }
    }
    for (let x = 0; x < 128; x += 16) for (let y = 190; y < 270; y += 16) brick(x, y, y === 190);
    for (let x = 128; x < 480; x += 16) for (let y = 222; y < 270; y += 16) brick(x, y, y === 222);
    for (let x = 112; x < 128; x += 16) { /* step */ }
    for (let x = 270; x < 398; x += 16) brick(x, 120, true);
    // breakable wall: cracked blocks on the upper right
    for (let y = 72; y < 120; y += 16) { brick(398, y, false); brick(414, y, false); }
    for (let x = 398; x < 480; x += 16) brick(x, 120, true);
    play.line(402, 76, 410, 92, R.stone[0]); play.line(410, 92, 404, 104, R.stone[0]); play.line(410, 92, 424, 98, R.stone[0]); play.line(424, 98, 428, 114, R.stone[0]);
    // ledge underside brackets
    for (let x = 278; x < 398; x += 32) play.poly([[x, 136], [x + 10, 136], [x + 4, 146]], R.stone[1]);
    // sealed ability door (needs the dash): frame + glowing chevrons
    play.rect(432, 150, 48, 72, R.stone[1]); play.rect(436, 154, 40, 68, R.stone[0]);
    play.rect(440, 158, 32, 64, R.teal[0]);
    for (const yy of [170, 190]) { for (let k = 0; k < 2; k++) { const x0 = 446 + k * 10; play.line(x0, yy, x0 + 6, yy + 6, R.teal[3]); play.line(x0 + 6, yy + 6, x0, yy + 12, R.teal[3]); play.line(x0 + 1, yy, x0 + 7, yy + 6, R.teal[2]); play.line(x0 + 7, yy + 6, x0 + 1, yy + 12, R.teal[2]); } }
    play.rect(432, 146, 48, 6, R.stone[3]); play.rect(432, 146, 48, 1, R.stone[4]);
    // save shrine on the left ledge: altar + floating crystal
    play.rect(46, 172, 34, 18, R.stone[3]); play.rect(46, 172, 34, 2, R.stone[4]); play.rect(50, 176, 26, 14, R.stone[2]); play.rect(42, 186, 42, 4, R.stone[3]);
    play.poly([[63, 140], [70, 152], [63, 166], [56, 152]], R.amber[3]); play.poly([[63, 140], [63, 166], [70, 152]], R.amber[2]); play.px(60, 150, R.amber[5]); play.px(61, 148, R.amber[5]);
    const playO = play.outline(c => mix(hex32(c), '#05060c', 0.65));
    // ---- actors ----
    const act = new PB(w, h);
    // hero (feet at hx,hy), ~54 px tall, ready stance with lantern blade
    const hx = 214, hy = 222;
    act.poly([[hx - 6, hy - 42], [hx - 26, hy - 36], [hx - 34, hy - 22], [hx - 30, hy - 10], [hx - 22, hy - 16], [hx - 18, hy - 6], [hx - 6, hy - 14]], R.cloak[1]);
    act.poly([[hx - 26, hy - 36], [hx - 34, hy - 22], [hx - 28, hy - 26]], R.cloak[2]);
    // legs
    act.poly([[hx - 7, hy - 18], [hx - 2, hy - 18], [hx - 8, hy - 3], [hx - 14, hy - 3]], R.cloak[0]); act.rect(hx - 16, hy - 4, 9, 4, R.stone[0]);
    act.poly([[hx + 1, hy - 18], [hx + 6, hy - 18], [hx + 10, hy - 4], [hx + 5, hy - 4]], R.cloak[1]); act.rect(hx + 4, hy - 4, 10, 4, R.stone[1]);
    // tunic
    act.poly([[hx - 8, hy - 34], [hx + 7, hy - 34], [hx + 9, hy - 16], [hx - 10, hy - 16]], R.cloak[2]);
    act.rect(hx - 9, hy - 21, 18, 3, R.amber[1]); act.px(hx, hy - 20, R.amber[3]);
    act.poly([[hx + 3, hy - 34], [hx + 7, hy - 34], [hx + 9, hy - 16], [hx + 4, hy - 16]], R.cloak[1]);
    // shoulder cape
    act.poly([[hx - 11, hy - 38], [hx + 9, hy - 38], [hx + 11, hy - 28], [hx - 13, hy - 27]], R.cloak[3]);
    // hood + face
    act.ell(hx, hy - 45, 9, 9, R.cloak[3]); act.poly([[hx - 7, hy - 50], [hx - 16, hy - 56], [hx - 9, hy - 44]], R.cloak[3]);
    act.ell(hx + 3, hy - 44, 5, 6, R.skin[2]); act.rect(hx + 1, hy - 50, 7, 3, R.cloak[1]); act.rect(hx + 5, hy - 45, 1, 2, R.cloak[0]);
    act.px(hx + 6, hy - 42, R.skin[1]);
    // arm + blade (raised forward)
    act.poly([[hx + 5, hy - 36], [hx + 10, hy - 36], [hx + 17, hy - 28], [hx + 13, hy - 25]], R.cloak[2]);
    act.rect(hx + 14, hy - 30, 4, 4, R.skin[2]);
    act.rect(hx + 12, hy - 31, 8, 2, R.amber[1]);
    for (let i = 0; i < 26; i++) { act.px(hx + 18 + i, hy - 31 - i * 0.9, R.amber[4]); act.px(hx + 19 + i, hy - 31 - i * 0.9, R.amber[3]); act.px(hx + 18 + i, hy - 32 - i * 0.9, R.amber[5]); }
    // crawler beetle enemy
    const bx = 318, by = 222;
    for (let i = 0; i < 3; i++) { act.line(bx - 12 + i * 10, by - 8, bx - 16 + i * 10, by - 1, R.bug[0]); act.line(bx - 16 + i * 10, by - 1, bx - 18 + i * 10, by, R.bug[0]); }
    act.ell(bx, by - 12, 20, 11, R.bug[2]); act.ell(bx - 4, by - 15, 13, 6, R.bug[3]); act.rect(bx - 20, by - 12, 40, 4, R.bug[1]);
    for (let i = 0; i < 4; i++) act.poly([[bx - 14 + i * 8, by - 20], [bx - 10 + i * 8, by - 29], [bx - 6 + i * 8, by - 20]], R.bug[3]);
    act.ell(bx - 21, by - 9, 7, 6, R.bug[1]); act.rect(bx - 25, by - 11, 3, 2, R.amber[4]); act.px(bx - 23, by - 11, R.amber[5]);
    act.line(bx - 26, by - 6, bx - 31, by - 2, R.bug[0]);
    // floating lantern-jelly enemy
    const jx = 352, jy = 72;
    for (let i = 0; i < 5; i++) { for (let y = 0; y < 22; y++) act.px(jx - 9 + i * 4.5 + Math.sin(y * 0.4 + i) * 1.5, jy + 6 + y, R.jelly[1]); }
    act.ell(jx, jy, 14, 11, R.jelly[2]); act.rect(jx - 14, jy, 29, 6, R.jelly[2]); act.ell(jx - 3, jy - 4, 7, 4, R.jelly[3]);
    act.ell(jx, jy + 2, 4, 4, R.teal[3]); act.px(jx - 1, jy + 1, R.teal[4]);
    for (let i = 0; i < 6; i++) act.poly([[jx - 14 + i * 5, jy + 6], [jx - 12 + i * 5, jy + 10], [jx - 10 + i * 5, jy + 6]], R.jelly[2]);
    act.rim(c => mix(c, '#fff4d0', 0.45));
    const actO = act.outline(c => mix(hex32(c), '#05060c', 0.7));
    pb.glowD(63, 153, 44, [R.amber[0], R.amber[1]], 0.55);
    pb.glowD(456, 186, 40, [R.teal[0], R.teal[1]], 0.6);
    pb.glowD(jx, jy + 2, 30, [R.cave[3], R.teal[1]], 0.5);
    pb.glowD(hx + 30, hy - 44, 36, [R.amber[0], R.amber[1]], 0.45);
    pb.draw(playO); pb.draw(actO);
    // particles: spores and embers
    for (let i = 0; i < 50; i++) { const x = r() * w, y = r() * 220; pb.px(x, y, r() < 0.6 ? R.teal[3] : R.amber[4]); }
    // foreground silhouettes (scroll 1.2)
    const fg = '#05060c';
    pb.poly([[0, 270], [0, 228], [14, 236], [30, 250], [44, 270]], fg);
    pb.poly([[480, 270], [480, 240], [462, 252], [446, 270]], fg);
    for (let i = 0; i < 8; i++) { const x = i * 9; pb.poly([[x, 0], [x + 5, 0], [x + 2, 10 + (i * 37 % 14)]], fg); }
    for (let i = 0; i < 6; i++) { const x = 430 + i * 9; pb.poly([[x, 0], [x + 6, 0], [x + 3, 8 + (i * 23 % 12)]], fg); }
    // ---- HUD ----
    // health cells (hexagons), 4 of 5 full
    for (let i = 0; i < 5; i++) {
      const x = 12 + i * 15, y = 12; const full = i < 4;
      const hex = [[x, y + 3], [x + 5, y], [x + 10, y + 3], [x + 10, y + 9], [x + 5, y + 12], [x, y + 9]];
      pb.poly(hex.map(([a, b]) => [a - 1, b - 1]), R.ui[0]); pb.poly(hex.map(([a, b]) => [a + 1, b + 1]), R.ui[0]);
      pb.poly(hex, full ? R.hp[2] : R.ui[2]); if (full) { pb.poly([[x + 1, y + 4], [x + 5, y + 1], [x + 5, y + 5]], R.hp[3]); pb.rect(x + 2, y + 9, 7, 2, R.hp[1]); }
    }
    pb.rect(12, 30, 72, 6, R.ui[0]); pb.rect(13, 31, 50, 4, R.teal[2]); pb.rect(13, 31, 50, 1, R.teal[4]); pb.rect(63, 31, 20, 4, R.ui[2]);
    pb.poly([[14, 42], [18, 38], [22, 42], [18, 46]], R.amber[3]); ptext(pb, '1284', 26, 40, R.ui[5], 1, R.ui[0]);
    // minimap
    const mx = 378, my = 8;
    pb.rect(mx, my, 94, 56, R.ui[0]); pb.rect(mx + 1, my + 1, 92, 54, R.ui[1]); pb.rect(mx + 1, my + 1, 92, 1, R.ui[3]);
    const rooms = ['..##.#..', '.####.#.', '##@###..', '.#..###.', '.#...#..'];
    rooms.forEach((row, j) => [...row].forEach((ch, i) => {
      if (ch === '.') return; const x = mx + 6 + i * 10, y = my + 5 + j * 9;
      pb.rect(x, y, 9, 8, ch === '@' ? R.amber[3] : R.ui[3]); pb.rect(x, y, 9, 1, ch === '@' ? R.amber[4] : R.ui[4]);
      if (ch === '@') { pb.rect(x + 3, y + 3, 3, 3, R.ui[5]); }
    }));
    pb.rect(mx + 6 + 5 * 10 + 9, my + 5 + 3 * 9 + 3, 1, 3, R.teal[3]); // gated door marker
    pb.rect(mx + 66, my + 5 + 1 * 9 + 2, 3, 3, R.amber[4]); // save marker
    pb.snap(PAL);
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
