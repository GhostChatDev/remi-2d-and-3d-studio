// 11 Top-down action-adventure — 16-bit pixel, 320x180 x6, 16 px tiles, 1 px dark outline on things you can touch, light from top-left.
GENRES['11'] = {
  draw(ctx) {
    const w = 320, h = 180, r = RNG(1111), OL = '#1b1426';
    const C = {
      g0: '#2f6a3a', g1: '#4a9a44', g2: '#76c050', g3: '#b0e070',
      d0: '#7a4a32', d1: '#b07a48', d2: '#d8aa6a', w0: '#1e4a8a', w1: '#2e78c0', w2: '#5ab0e8', w3: '#c8f0ff',
      c0: '#3a3446', c1: '#5a5468', c2: '#8a84a0', c3: '#bcb6cc',
      t0: '#1e4a2e', t1: '#2f6a3a', tr: '#5a3a2a',
      hero: '#2e5ab8', hero2: '#1e3a80', hair: '#ff8a3a', hair2: '#c05a20', skin: '#ffcfa0', steel: '#e8f0ff', gold: '#ffd23a', gold2: '#c88a1a',
      sl: '#b04ad0', sl2: '#7a2aa0', sl3: '#e0a0ff', red: '#e83a4a', red2: '#a01e3a', wood: '#a06a3a', wood2: '#6a4028', white: '#fff8e8', dark: '#120c1a',
    };
    const pb = new PB(w, h);
    // grass base with tufts
    pb.fill(C.g1);
    for (let i = 0; i < 360; i++) { const x = r() * w | 0, y = r() * h | 0; pb.px(x, y, r() < 0.5 ? C.g2 : C.g0); if (r() < 0.3) pb.px(x + 1, y - 1, C.g2); }
    // dirt path (bridge -> cave)
    const path = [[0, 120], [60, 112], [100, 106], [150, 100], [190, 80], [214, 46]];
    for (let i = 0; i < path.length - 1; i++) { const [x0, y0] = path[i], [x1, y1] = path[i + 1]; for (let t = 0; t <= 1; t += 0.02) { const x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t; pb.disc(x, y, 9, C.d1); } }
    for (let i = 0; i < path.length - 1; i++) { const [x0, y0] = path[i], [x1, y1] = path[i + 1]; for (let t = 0; t <= 1; t += 0.05) { const x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t; pb.px(x + (r() * 10 - 5), y + (r() * 10 - 5), C.d2); pb.px(x + (r() * 10 - 5), y + (r() * 10 - 5), C.d0); } }
    // river (vertical, left) with a bridge
    for (let y = 0; y < h; y++) { const cx = 74 + Math.sin(y * 0.05) * 8; pb.rect(cx - 16, y, 32, 1, C.w1); pb.rect(cx - 17, y, 1, 1, C.w0); pb.rect(cx + 16, y, 2, 1, C.w0); if (y % 7 === 0) pb.rect(cx - 8 + (y * 13 % 12), y, 5, 1, C.w2); if (y % 23 === 0) pb.rect(cx - 4, y + 1, 3, 1, C.w3); }
    for (let y = 0; y < h; y++) { const cx = 74 + Math.sin(y * 0.05) * 8; pb.rect(cx - 19, y, 2, 1, C.d0); pb.rect(cx + 18, y, 2, 1, C.d0); }
    const bridge = new PB(w, h);
    for (let x = 52; x < 100; x += 4) { bridge.rect(x, 104, 3, 18, C.wood); bridge.rect(x, 104, 3, 1, C.d2); bridge.rect(x + 3, 104, 1, 18, C.wood2); }
    bridge.rect(50, 102, 52, 2, C.wood2); bridge.rect(50, 122, 52, 2, C.wood2);
    pb.draw(bridge.outline(OL));
    // cliff wall across the top with the dungeon mouth
    const cliff = new PB(w, h);
    for (let x = 0; x < w; x++) { const top = 0, bot = 34 + Math.round(Math.sin(x * 0.08) * 2 + Math.sin(x * 0.21)); cliff.rect(x, top, 1, bot, C.c1); cliff.rect(x, bot - 4, 1, 4, C.c0); }
    for (let i = 0; i < 40; i++) { const x = r() * w | 0, y = r() * 26 | 0; cliff.rect(x, y, 6, 1, C.c2); cliff.rect(x, y + 1, 6, 1, C.c0); }
    for (let x = 0; x < w; x += 2) cliff.px(x, 0, C.g2);
    // dungeon mouth: arch, pillars, carved eye
    cliff.rect(198, 10, 34, 28, C.c2); cliff.rect(198, 10, 34, 1, C.c3);
    cliff.ell(215, 28, 11, 14, C.dark); cliff.rect(204, 28, 22, 12, C.dark);
    cliff.rect(194, 14, 6, 26, C.c3); cliff.rect(230, 14, 6, 26, C.c3); cliff.rect(199, 14, 1, 26, C.c1); cliff.rect(235, 14, 1, 26, C.c1);
    cliff.ell(215, 9, 5, 3, C.c3); cliff.disc(215, 9, 1.5, C.red);
    pb.draw(cliff.outline(OL));
    // trees (round canopies, shadow to the bottom-right)
    const obj = new PB(w, h);
    function tree(x, y) {
      pb.ell(x + 4, y + 10, 13, 5, C.g0);
      obj.rect(x - 2, y + 2, 5, 8, C.tr); obj.rect(x + 2, y + 2, 1, 8, C.wood2);
      obj.disc(x, y - 6, 12, C.t1); obj.disc(x - 3, y - 9, 8, C.g1); obj.disc(x - 5, y - 11, 4, C.g2); obj.px(x - 6, y - 13, C.g3);
      obj.disc(x + 6, y - 2, 5, C.t0);
    }
    for (const [x, y] of [[14, 54], [28, 80], [12, 150], [118, 160], [268, 66], [300, 90], [286, 150], [250, 165], [136, 52]]) tree(x, y);
    // bushes (cuttable), rocks, flowers, tall grass
    function bush(x, y) { obj.disc(x, y, 6, C.g1); obj.disc(x - 2, y - 2, 3, C.g2); obj.px(x - 3, y - 3, C.g3); obj.px(x + 2, y + 1, C.g0); obj.px(x + 3, y + 3, C.g0); }
    for (const [x, y] of [[118, 74], [130, 78], [236, 120], [246, 126], [178, 140]]) bush(x, y);
    function rock(x, y) { obj.ell(x, y, 6, 4, C.c2); obj.ell(x - 1, y - 1, 4, 2, C.c3); obj.rect(x - 2, y + 3, 6, 1, C.c1); }
    rock(258, 102); rock(190, 152);
    for (let i = 0; i < 24; i++) { const x = 110 + r() * 200 | 0, y = 50 + r() * 120 | 0; pb.px(x, y, i % 2 ? C.white : C.gold); pb.px(x, y + 1, C.g0); }
    // treasure chest by the cave
    obj.rect(240, 44, 14, 10, C.wood); obj.rect(240, 44, 14, 4, C.wood2); obj.rect(240, 44, 14, 1, C.d2); obj.rect(246, 48, 2, 3, C.gold); obj.rect(240, 48, 14, 1, C.gold2);
    // NPC fisherman by the river with a hint bubble
    obj.rect(98, 132, 6, 7, '#8a6a4a'); obj.disc(101, 129, 3, C.skin); obj.rect(97, 125, 9, 2, '#d8c070'); obj.rect(99, 123, 5, 2, '#d8c070');
    obj.line(104, 133, 94, 120, C.wood2); obj.line(94, 120, 88, 136, C.w3);
    obj.rect(104, 112, 14, 9, C.white); obj.px(106, 121, C.white); obj.rect(107, 116, 1, 1, OL); obj.rect(110, 116, 1, 1, OL); obj.rect(113, 116, 1, 1, OL);
    // enemies: slimes and a spear-crab
    function slime(x, y) { pb.ell(x + 2, y + 4, 7, 2, C.g0); obj.ell(x, y, 7, 6, C.sl); obj.rect(x - 7, y, 15, 4, C.sl); obj.ell(x - 2, y - 3, 3, 2, C.sl3); obj.px(x - 2, y, OL); obj.px(x + 2, y, OL); obj.rect(x - 6, y + 3, 13, 1, C.sl2); }
    slime(214, 108); slime(232, 96); slime(196, 130);
    function crab(x, y) { obj.ell(x, y, 8, 5, C.red); obj.ell(x - 2, y - 2, 4, 2, '#ff7a7a'); obj.rect(x - 10, y - 2, 3, 3, C.red2); obj.rect(x + 8, y - 2, 3, 3, C.red2); for (const d of [-6, -2, 2, 6]) obj.px(x + d, y + 5, C.red2); obj.px(x - 2, y - 4, OL); obj.px(x + 2, y - 4, OL); obj.line(x + 10, y - 2, x + 18, y - 12, C.steel); }
    crab(270, 124);
    // hero (16x20) facing right, sword arc swinging top-right to bottom-right
    const hx = 176, hy = 106;
    pb.ell(hx + 2, hy + 9, 6, 2, C.g0);
    obj.rect(hx - 4, hy - 2, 9, 9, C.hero); obj.rect(hx + 3, hy - 2, 2, 9, C.hero2); obj.rect(hx - 5, hy, 2, 7, C.hero2);
    obj.rect(hx - 3, hy + 7, 3, 3, C.wood2); obj.rect(hx + 2, hy + 7, 3, 3, C.wood2);
    obj.disc(hx, hy - 6, 5, C.skin); obj.rect(hx - 5, hy - 11, 10, 4, C.hair); obj.rect(hx - 6, hy - 8, 3, 5, C.hair); obj.rect(hx - 8, hy - 5, 3, 7, C.hair2); obj.px(hx - 8, hy + 2, C.gold);
    obj.px(hx + 3, hy - 6, OL); obj.rect(hx - 4, hy - 11, 6, 1, '#ffc080');
    obj.rect(hx + 5, hy - 1, 3, 3, C.skin);
    pb.draw(obj.outline(OL));
    // sword + swing arc (white smear, no outline)
    for (let a = -1.1; a <= 0.6; a += 0.04) { for (let d = 9; d <= 21; d++) { const x = hx + 6 + Math.cos(a) * d, y = hy + Math.sin(a) * d; if (d > 15 || a > 0.4) pb.px(x, y, d > 18 ? C.w3 : C.white); } }
    pb.line(hx + 7, hy, hx + 22, hy + 8, OL); pb.line(hx + 7, hy - 1, hx + 21, hy + 6, C.steel); pb.rect(hx + 6, hy - 2, 2, 4, C.gold);
    // hit star on the slime
    pb.px(208, 104, C.white); pb.px(207, 103, C.white); pb.px(209, 103, C.white); pb.px(207, 105, C.white); pb.px(209, 105, C.white); pb.px(206, 104, C.gold); pb.px(210, 104, C.gold);
    // ---------- HUD (own layout: bottom bar) ----------
    pb.rect(0, 164, w, 16, C.dark); pb.rect(0, 164, w, 1, C.c1);
    // hearts 4.5 / 6
    function heart(x, y, fill) { const shape = ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...']; shape.forEach((row, j) => [...row].forEach((ch, i) => { if (ch !== '#') return; const full = fill === 1 || (fill === 0.5 && i < 4); pb.px(x + i, y + j, full ? C.red : C.c0); })); if (fill) pb.px(x + 1, y + 1, '#ffb0b0'); }
    for (let i = 0; i < 6; i++) heart(6 + i * 9, 169, i < 4 ? 1 : i === 4 ? 0.5 : 0);
    // coins
    pb.disc(72, 172, 3, C.gold); pb.px(71, 171, C.white); ptext(pb, '023', 78, 170, C.white);
    // item slots (bow, bomb)
    for (const [x, k] of [[262, 'A'], [290, 'B']]) { pb.rect(x, 166, 24, 12, C.c0); pb.rect(x + 1, 167, 22, 10, C.c1); ptext(pb, k, x + 2, 169, C.c3); }
    pb.line(272, 168, 276, 172, C.wood); pb.line(276, 172, 272, 176, C.wood); pb.line(272, 168, 272, 176, C.white); pb.line(270, 172, 280, 172, C.c3);
    pb.disc(302, 173, 3, C.c0); pb.px(301, 172, C.c2); pb.line(304, 170, 306, 168, C.gold);
    // area name + mini compass (top)
    pb.rect(4, 4, 39, 11, C.dark); ptext(pb, 'MOSSFORD', 8, 7, C.steel);
    pb.rect(298, 4, 18, 18, C.dark); pb.ring(307, 13, 7, C.c2); pb.line(307, 8, 307, 13, C.red); pb.line(307, 13, 307, 17, C.c3);
    pb.snap([OL, C.dark, C.g0, C.g1, C.g2, C.g3, C.d0, C.d1, C.d2, C.w0, C.w1, C.w2, C.w3, C.c0, C.c1, C.c2, C.c3, C.t0, C.tr, C.wood, C.hero, C.hero2, C.hair, C.hair2, C.skin, C.steel, C.gold, C.sl, C.sl2, C.sl3, C.red, C.red2]);
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
