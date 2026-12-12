// Style 14 Isometric pixel art. 480x270 base, 4x nearest. 2:1 diamond tiles (32x16), cube blocks 16 px tall, painter's order,
// light from the top-left (top face lightest, left face mid, right face darkest), 1 px dark outlines, ~32-colour 16-bit palette.
GENRES['14'] = {
  draw(ctx) {
    const BW = 480, BH = 270, pb = new PB(BW, BH), r = RNG(1414);
    const OL = '#1e1428';
    const SKY = ['#181838', '#262456', '#3e2e6c', '#6a3c78', '#a8507a', '#e0866a'];
    const HILLS = ['#4a3a72', '#3a3062', '#2a2650'];
    const GRASS = { top: '#68ac54', top2: '#58984a', hi: '#92cc68', left: '#a8703e', right: '#74482e', lhi: '#c88a52' };
    const STONE = { top: '#cfc6be', top2: '#b8aea8', hi: '#ece4da', left: '#988e94', right: '#62596c', lhi: '#b0a6aa' };
    const PAL = [OL, ...SKY, ...HILLS, ...Object.values(GRASS), ...Object.values(STONE), '#3e7a3a', '#f6f0d8', '#d8ccb0', '#ffe27a', '#fff6c8', '#e0a030',
      '#2e5e86', '#3e7eaa', '#5aa2c8', '#f2c8a0', '#c8885a', '#d8402e', '#e8742a', '#fbe6c8', '#8a3a1e', '#4a3046', '#2a2238', '#ffffff'];

    // ---------- sky: dithered bands (no smooth gradients) ----------
    pb.vgrad(0, 0, BW, 150, SKY);
    for (let i = 0; i < 70; i++) { const x = Math.floor(r() * BW), y = Math.floor(r() * 110); pb.px(x, y, r() < 0.3 ? '#ffffff' : '#d8ccb0'); }
    for (const [x, y] of [[150, 22], [244, 14], [306, 40], [420, 18], [130, 70], [360, 70]]) { pb.px(x, y, '#ffffff'); pb.px(x - 1, y, '#d8ccb0'); pb.px(x + 1, y, '#d8ccb0'); pb.px(x, y - 1, '#d8ccb0'); pb.px(x, y + 1, '#d8ccb0'); }
    // moon (top-left), lit from the top-left like everything else
    pb.glowD(64, 50, 34, ['#3e2e6c', '#6a3c78'], 0.45);
    pb.disc(64, 50, 20, '#d8ccb0'); pb.disc(61, 47, 18, '#f6f0d8'); pb.disc(58, 44, 9, '#fff6c8');
    for (const [x, y, rr] of [[70, 56, 3], [56, 58, 2], [72, 42, 2]]) pb.disc(x, y, rr, '#d8ccb0');
    pb.ring(64, 50, 21, OL);

    // ---------- distant hills behind the island (3 layers, parallax) ----------
    const ridge = (base, amp, f1, ph) => x => Math.round(base - Math.abs(Math.sin(x * f1 + ph)) * amp - Math.sin(x * f1 * 2.7 + ph) * amp * 0.25);
    [[ridge(120, 26, 0.012, 0.5), HILLS[0]], [ridge(140, 22, 0.017, 1.9), HILLS[1]], [ridge(158, 18, 0.011, 3.1), HILLS[2]]].forEach(([f, c]) => { for (let x = 0; x < BW; x++) pb.rect(x, f(x), 1, BH, c); });

    // ---------- the iso world ----------
    const N = 16, OX = 240, OY = 104;
    const Hm = []; for (let i = 0; i < N; i++) { Hm.push([]); for (let j = 0; j < N; j++) Hm[i].push(1); }
    // the hill: a stepped mound of blocks centred on the wanderer's tile
    const CI = 7, CJ = 10;
    for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) { const d = Math.hypot(i - CI, (j - CJ) * 0.9); Hm[i][j] = 1 + Math.min(3, Math.max(0, Math.round(4 - d * 0.7))); }
    // back corner tiles missing (a ragged far edge)
    for (const [i, j] of [[0, 0], [1, 0], [0, 1], [0, 2], [2, 0], [3, 0], [0, 3]]) Hm[i][j] = 0;
    // the tower: 2x2 tiles of stone, broken top
    const TOWER = { '10,3': 9, '11,3': 7, '10,4': 8, '11,4': 6 };
    const isStone = (i, j, h) => TOWER[i + ',' + j] !== undefined && h >= 1;
    for (const k in TOWER) { const [i, j] = k.split(',').map(Number); Hm[i][j] = TOWER[k]; }
    const H = (i, j) => (i < 0 || j < 0 || i >= N || j >= N) ? 0 : Hm[i][j];
    const sx = (i, j) => OX + (i - j) * 16, sy = (i, j, h) => OY + (i + j) * 8 - h * 16;
    const decor = []; // things standing on tiles, drawn in painter's order: [i, j, fn]

    function block(i, j, h) {
      const M = isStone(i, j, h) ? STONE : GRASS, x = sx(i, j), y = sy(i, j, h + 1); // y = top vertex of the block's top face
      const topFace = h === H(i, j) - 1;
      // faces
      const left = H(i, j + 1) <= h, right = H(i + 1, j) <= h;
      if (left) pb.poly([[x - 16, y + 8], [x, y + 16], [x, y + 32], [x - 16, y + 24]], M.left);
      if (right) pb.poly([[x, y + 16], [x + 16, y + 8], [x + 16, y + 24], [x, y + 32]], M.right);
      if (topFace) {
        pb.poly([[x, y], [x + 16, y + 8], [x, y + 16], [x - 16, y + 8]], M.top);
        // texture on the top face (fixed per tile)
        const rr = RNG(i * 97 + j * 31 + h);
        for (let k = 0; k < 9; k++) { const u = rr(), v = rr(); const px = Math.round(x + (u - v) * 13), py = Math.round(y + 8 + (u + v - 1) * 6.5); pb.px(px, py, M.top2); }
        if (M === GRASS) for (let k = 0; k < 3; k++) { const u = rr(), v = rr(); pb.px(Math.round(x + (u - v) * 12), Math.round(y + 7 + (u + v - 1) * 6), GRASS.hi); }
        // front edges catch the light (highlight), back edges get the outline where the tile behind is lower
        if (left) pb.line(x - 15, y + 8, x - 1, y + 15, M.hi);
        if (right) pb.line(x + 1, y + 15, x + 15, y + 8, M.top2);
        if (H(i, j - 1) <= h) pb.line(x, y, x + 16, y + 8, OL);
        if (H(i - 1, j) <= h) pb.line(x - 16, y + 8, x, y, OL);
      }
      // grass overhang on the dirt walls: the top 3 px of a grass block's walls stay green
      if (M === GRASS && topFace) {
        if (left) for (let k = 0; k < 16; k++) { const yy = y + 8 + Math.round(k / 2); pb.rect(x - 16 + k, yy + 1, 1, 2 + ((k * 7 + i) % 3 === 0 ? 1 : 0), GRASS.top2); }
        if (right) for (let k = 0; k < 16; k++) { const yy = y + 16 - Math.round(k / 2); pb.rect(x + k, yy + 1, 1, 2 + ((k * 5 + j) % 3 === 0 ? 1 : 0), '#3e7a3a'); }
      }
      // stone courses on tower walls
      if (M === STONE) {
        if (left) { pb.line(x - 16, y + 16, x, y + 24, STONE.right); pb.line(x - 9, y + 12, x - 9, y + 19, STONE.right); pb.line(x - 4, y + 22, x - 4, y + 29, STONE.right); pb.line(x - 15, y + 9, x - 15, y + 23, STONE.lhi); }
        if (right) { pb.line(x, y + 24, x + 16, y + 16, '#4a3046'); pb.line(x + 8, y + 12, x + 8, y + 19, '#4a3046'); pb.line(x + 4, y + 22, x + 4, y + 29, '#4a3046'); }
      }
      // outlines on the outer edges of visible walls
      if (left) { pb.line(x - 16, y + 8, x - 16, y + 24, OL); pb.line(x - 16, y + 24, x, y + 32, OL); }
      if (right) { pb.line(x + 16, y + 8, x + 16, y + 24, OL); pb.line(x, y + 32, x + 16, y + 24, OL); }
      if (left && right) pb.line(x, y + 17, x, y + 31, M === STONE ? STONE.lhi : GRASS.lhi);
    }

    // ---------- sprites ----------
    const sprite = (rows, map, ox, oy) => rows.forEach((row, jj) => [...row].forEach((ch, ii) => { if (ch !== '.') pb.px(ox + ii, oy + jj, map[ch]); }));
    const WMAP = { '0': OL, '1': '#2e5e86', '2': '#3e7eaa', '6': '#5aa2c8', '3': '#f2c8a0', '4': '#d8402e', '7': '#4a3046' };
    const WROWS = [
      '....000.........',
      '....06200.......',
      '.....06220......',
      '.....062220.....',
      '....06222330....',
      '....06223030....',
      '....06222330....',
      '....00222330....',
      '..0440022200....',
      '.044440622220...',
      '0444006222222330',
      '.000.0622222100.',
      '.....06222210...',
      '....0622222110..',
      '....0622122110..',
      '...06221222110..',
      '...06221222110..',
      '...00222222100..',
      '....00000000....',
      '....070..070....',
      '...070....070...',
      '..0000....0000..',
    ];
    const FMAP = { '0': OL, '2': '#e8742a', '3': '#fbe6c8', '1': '#8a3a1e' };
    const FROWS = [
      '............0.0...',
      '...........02020..',
      '.000.......022220.',
      '03330......0220220',
      '023330000002222220',
      '.0222222222223300.',
      '..02222222222330..',
      '...022222223330...',
      '....01.01..10.10..',
      '....00.00..00.00..',
    ];
    const shadowD = (cx, cy, rx, ry) => { for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) { const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; if (dx * dx + dy * dy <= 1 && ((x + y) & 1 || dx * dx + dy * dy < 0.45)) pb.px(x, y, '#3e7a3a'); } };
    const tileTop = (i, j) => [sx(i, j), sy(i, j, H(i, j)) + 8]; // centre of a tile's top face
    // wanderer on the hilltop, lantern held forward (toward the screen-right)
    decor.push([CI, CJ, () => {
      const [x, y] = tileTop(CI, CJ); const ox = x - 7, oy = y - 21;
      shadowD(x + 1, y + 1, 8, 2.2);
      sprite(WROWS, WMAP, ox, oy);
      pb.px(ox + 14, oy + 11, OL);
      sprite(['.000.', '05550', '05650', '05550', '.000.'], { '0': OL, '5': '#ffe27a', '6': '#fff6c8' }, ox + 12, oy + 12);
    }]);
    // fox just in front (one tile toward the viewer-right)
    decor.push([CI + 1, CJ, () => { const [x, y] = tileTop(CI + 1, CJ); shadowD(x + 2, y + 2, 9, 1.8); sprite(FROWS, FMAP, x - 6, y - 8); }]);
    // tufts and flowers on some tiles
    for (let k = 0; k < 26; k++) { const i = Math.floor(r() * N), j = Math.floor(r() * N); if (TOWER[i + ',' + j] !== undefined || (i === CI && j === CJ) || (i === CI + 1 && j === CJ) || H(i, j) === 0) continue; const c = r() < 0.5 ? '#f6f0d8' : '#ffe27a', ou = Math.round((r() - 0.5) * 12), ov = Math.round((r() - 0.5) * 4); decor.push([i, j, () => { const [x, y] = tileTop(i, j); pb.px(x + ou, y + ov, c); pb.px(x + ou, y + ov + 1, '#3e7a3a'); }]); }
    // fallen stones near the tower
    for (const [i, j] of [[9, 2], [12, 5], [9, 5]]) decor.push([i, j, () => { const [x, y] = tileTop(i, j); pb.rect(x - 3, y - 2, 6, 3, STONE.top); pb.rect(x - 3, y + 1, 6, 1, STONE.right); pb.px(x - 3, y - 2, STONE.hi); pb.rect(x - 4, y - 2, 1, 3, OL); pb.rect(x + 3, y - 2, 1, 3, OL); pb.rect(x - 3, y - 3, 6, 1, OL); pb.rect(x - 3, y + 2, 6, 1, OL); }]);

    // painter's order: back diagonal to front, low to high; decor after the tile it stands on
    for (let s = 0; s <= 2 * (N - 1); s++) for (let i = Math.max(0, s - N + 1); i <= Math.min(N - 1, s); i++) {
      const j = s - i; for (let h = 0; h < H(i, j); h++) block(i, j, h);
      for (const [di, dj, fn] of decor) if (di === i && dj === j) fn();
    }

    // tower windows and door (on the tower's front walls), drawn after the blocks
    { const x = sx(10, 4), y = sy(10, 4, 6); // left wall of (10,4), around level 5
      pb.poly([[x - 11, y + 12], [x - 6, y + 14], [x - 6, y + 22], [x - 11, y + 20]], '#ffe27a'); pb.line(x - 11, y + 12, x - 6, y + 14, OL); pb.line(x - 12, y + 12, x - 12, y + 21, OL); pb.line(x - 5, y + 14, x - 5, y + 23, OL); pb.px(x - 9, y + 16, '#fff6c8');
      const x2 = sx(11, 4), y2 = sy(11, 4, 2); // door on the right wall base
      pb.poly([[x2 + 4, y2 + 12], [x2 + 11, y2 + 9], [x2 + 11, y2 + 24], [x2 + 4, y2 + 28]], '#2a2238'); pb.line(x2 + 4, y2 + 12, x2 + 11, y2 + 9, OL);
      const x3 = sx(11, 3), y3 = sy(11, 3, 4); // small dark window, right wall
      pb.poly([[x3 + 6, y3 + 13], [x3 + 10, y3 + 11], [x3 + 10, y3 + 18], [x3 + 6, y3 + 20]], '#2a2238');
    }
    // lantern + window glow (dithered, palette-snapped afterwards), fireflies
    const [lx0, ly0] = tileTop(CI, CJ);
    const onGrass = v => v === c32(GRASS.top) || v === c32(GRASS.top2);
    pb.glowD(lx0 + 7, ly0 - 4, 30, [GRASS.top, GRASS.hi], 0.55, onGrass); // lantern light on the grass only, dithered
    for (const [x, y] of [[150, 150], [170, 128], [226, 140], [250, 170], [290, 130], [318, 160], [130, 180], [270, 200], [214, 112], [420, 170], [440, 140], [110, 150], [390, 110], [200, 96]]) { for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) pb.px(x + dx, y + dy, '#e0a030'); pb.px(x, y, '#fff6c8'); }
    pb.snap(PAL);

    // ---------- label card (pixel font, 16-bit panel) ----------
    const LX = 4, LY = BH - 36, LW = 98, LH = 32;
    pb.rect(LX, LY, LW, LH, OL); pb.rect(LX + 1, LY + 1, LW - 2, LH - 2, '#d8ccb0'); pb.rect(LX + 2, LY + 2, LW - 4, LH - 4, '#262456');
    pb.rect(LX + 2, LY + 2, LW - 4, 1, '#3e2e6c');
    let cx = ptext(pb, '14', LX + 5, LY + 5, '#f6f0d8', 1, OL); pb.px(cx + 1, LY + 7, '#f6f0d8');
    ptext(pb, 'ISOMETRIC PIXEL', cx + 4, LY + 5, '#f6f0d8', 1, OL);
    [GRASS.top, GRASS.left, STONE.top, '#3e7eaa', '#e8742a', SKY[4]].forEach((c, k) => { const x = LX + 5 + k * 15, y = LY + 16; pb.rect(x - 1, y - 1, 14, 11, OL); pb.rect(x, y, 12, 9, c); });
    pb.snap(PAL);
    pb.present(ctx);
    this.info = 'colours: ' + pb.countColours();
  },
};
