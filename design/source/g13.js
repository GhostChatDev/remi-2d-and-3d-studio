// 13 Farming / life sim — 32-bit pixel, warm. 480x270 x4, hue-shifted warm ramps, selective outline, rim light, late-afternoon light from top-left.
GENRES['13'] = {
  draw(ctx) {
    const w = 480, h = 270, r = RNG(1313);
    const R = {
      grass: ['#3e6a2a', '#5a8a30', '#7eaa3a', '#a8c84a', '#d8e070'],
      soil: ['#4a2a1e', '#6a3e26', '#8a5632', '#a87040'],
      wet: ['#3a2018', '#52301e'],
      wood: ['#4a2a1e', '#7a4628', '#a8683a', '#d0925a', '#f0c088'],
      roof: ['#6a1e2a', '#9a2e30', '#c84a3a', '#ec7a4a'],
      wall: ['#a87a5a', '#d0a87a', '#f0d0a0', '#fff0d0'],
      water: ['#2a4a7a', '#3a6aa0', '#5a9ac8', '#a0d8f0', '#e8fff8'],
      crop: ['#2a5a2a', '#3e8a3a', '#6ac04a', '#b0e86a'],
      pump: ['#c83a3a', '#ff7a4a', '#ffb03a', '#ffe08a'],
      skin: ['#8a4a3a', '#d08a6a', '#f6c09a'], hair: ['#4a2416', '#7a3e1e', '#b0602a'],
      shirt: ['#1e5a6a', '#2e8a8a', '#5ac0b0'], over: ['#3a3a6a', '#5a5aa0'],
      chick: ['#c8a070', '#f0e0c0', '#fff8ec'], beak: ['#e07a2a'],
      ui: ['#2a160e', '#4a2a1a', '#7a4a2a', '#c08a50', '#f0d8a8', '#fff6e0'],
      gold: ['#a0601a', '#e0a02a', '#ffe06a'], red: ['#c83a3a'], energy: ['#3a8a3a', '#7ad04a', '#c0f07a'],
      sky: ['#ffd8a0'],
    };
    const PAL = Object.values(R).flat();
    const pb = new PB(w, h);
    // grass with warm variation
    pb.fill(R.grass[2]);
    for (let i = 0; i < 1400; i++) { const x = r() * w | 0, y = r() * h | 0; pb.px(x, y, r() < 0.45 ? R.grass[3] : R.grass[1]); if (r() < 0.2) pb.px(x, y - 1, R.grass[4]); }
    // path
    for (let y = 120; y < 270; y++) { const cx = 250 + Math.sin(y * 0.03) * 10; pb.rect(cx - 14, y, 28, 1, R.wood[3]); if (r() < 0.4) pb.px(cx - 14 + r() * 28, y, R.wood[2]); }
    for (let x = 0; x < 480; x++) { const cy = 112 + Math.sin(x * 0.02) * 3; pb.rect(x, cy, 1, 14, R.wood[3]); if (r() < 0.4) pb.px(x, cy + r() * 14, R.wood[4]); }
    // pond (bottom-right)
    pb.ell(110, 222, 54, 32, R.water[0]); pb.ell(110, 220, 51, 29, R.water[1]); pb.ell(104, 216, 40, 20, R.water[2]);
    for (let i = 0; i < 6; i++) pb.rect(80 + i * 9, 214 + (i % 3) * 5, 5, 1, R.water[3]); pb.rect(96, 210, 7, 1, R.water[4]);
    pb.ell(136, 232, 6, 3, R.crop[2]); pb.px(136, 230, R.pump[3]);
    // ---- objects layer ----
    const obj = new PB(w, h);
    // farmhouse (top-left)
    obj.rect(20, 40, 130, 62, R.wall[1]); for (let y = 44; y < 102; y += 5) obj.rect(20, y, 130, 1, R.wall[0]);
    obj.rect(20, 40, 3, 62, R.wall[3]);
    obj.poly([[8, 44], [85, 4], [162, 44]], R.roof[2]); for (let i = 0; i < 10; i++) { const y = 10 + i * 4; obj.line(85 - (y - 4) * 1.9, y, 85 + (y - 4) * 1.9, y, R.roof[1]); } obj.line(8, 44, 85, 4, R.roof[3]); obj.rect(8, 44, 154, 3, R.roof[0]);
    obj.rect(70, 70, 22, 32, R.wood[1]); obj.rect(72, 72, 18, 30, R.wood[2]); obj.px(87, 86, R.gold[2]);
    for (const x of [32, 112]) { obj.rect(x, 58, 22, 18, R.wood[0]); obj.rect(x + 2, 60, 18, 14, '#ffd88a'); obj.rect(x + 10, 60, 2, 14, R.wood[1]); obj.rect(x + 2, 66, 18, 1, R.wood[1]); }
    obj.rect(130, 10, 12, 22, R.wall[0]); obj.rect(128, 8, 16, 4, R.wall[0]);
    // flower boxes
    for (const x of [30, 110]) { obj.rect(x, 78, 26, 5, R.wood[2]); for (let i = 0; i < 6; i++) obj.px(x + 2 + i * 4, 77, i % 2 ? R.pump[1] : R.pump[3]); }
    // fence
    for (let x = 176; x < 470; x += 12) { obj.rect(x, 134, 4, 18, R.wood[2]); obj.rect(x, 134, 1, 18, R.wood[4]); obj.px(x + 1, 133, R.wood[3]); }
    obj.rect(176, 139, 294, 3, R.wood[3]); obj.rect(176, 146, 294, 3, R.wood[2]);
    // tilled plots: 3 rows of 8 with crops at different stages
    const plotX = 392, plotY = 156;
    for (let j = 0; j < 3; j++) for (let i = 0; i < 8; i++) {
      const x = plotX + i * 22 - 120, y = plotY + j * 22; const wet = (i + j * 2) % 3 !== 0;
      pb.rect(x, y, 20, 18, wet ? R.wet[1] : R.soil[2]); pb.rect(x, y, 20, 2, wet ? R.wet[0] : R.soil[3]); pb.rect(x, y + 16, 20, 2, R.soil[0]);
      for (let k = 0; k < 3; k++) pb.rect(x + 2, y + 5 + k * 4, 16, 1, wet ? R.wet[0] : R.soil[1]);
      const stage = (i * 7 + j * 3) % 4;
      const cx = x + 10, cy = y + 12;
      if (stage === 0) { obj.px(cx, cy - 1, R.crop[2]); obj.px(cx - 1, cy - 2, R.crop[3]); }
      else if (stage === 1) { obj.line(cx, cy, cx, cy - 6, R.crop[1]); obj.ell(cx - 3, cy - 6, 3, 2, R.crop[2]); obj.ell(cx + 3, cy - 7, 3, 2, R.crop[3]); }
      else if (stage === 2) { obj.line(cx, cy, cx, cy - 10, R.crop[1]); for (const [dx, dy] of [[-4, -5], [4, -7], [-3, -10], [3, -12]]) obj.ell(cx + dx, cy + dy, 3, 2, dy < -8 ? R.crop[3] : R.crop[2]); }
      else { obj.line(cx, cy, cx, cy - 10, R.crop[1]); obj.ell(cx - 4, cy - 6, 3, 2, R.crop[2]); obj.ell(cx + 4, cy - 8, 3, 2, R.crop[2]); obj.disc(cx, cy - 12, 4, R.pump[1]); obj.disc(cx - 1, cy - 13, 2, R.pump[2]); obj.px(cx, cy - 17, R.crop[2]); }
    }
    // fruit tree
    obj.rect(196, 56, 10, 40, R.wood[1]); obj.rect(196, 56, 3, 40, R.wood[2]); obj.disc(202, 40, 28, R.crop[1]); obj.disc(194, 32, 18, R.crop[2]); obj.disc(188, 28, 8, R.crop[3]);
    for (const [x, y] of [[188, 46], [210, 34], [216, 50], [198, 22], [206, 56]]) { obj.disc(x, y, 3, R.red[0]); obj.px(x - 1, y - 1, R.pump[3]); }
    // signpost + crate of harvest
    obj.rect(340, 92, 3, 22, R.wood[1]); obj.rect(326, 86, 32, 10, R.wood[3]); obj.rect(326, 86, 32, 1, R.wood[4]);
    obj.rect(372, 96, 24, 16, R.wood[2]); obj.rect(372, 96, 24, 2, R.wood[4]); for (let i = 0; i < 4; i++) obj.disc(376 + i * 5, 95, 3, i % 2 ? R.pump[1] : R.pump[2]);
    // chickens
    function chick(x, y, flip) { const d = flip ? -1 : 1; obj.ell(x, y, 6, 5, R.chick[1]); obj.ell(x - d * 2, y - 1, 4, 3, R.chick[2]); obj.disc(x + d * 5, y - 5, 3, R.chick[1]); obj.px(x + d * 8, y - 5, R.beak[0]); obj.px(x + d * 6, y - 6, R.ui[0]); obj.px(x + d * 5, y - 9, R.red[0]); obj.px(x - 1, y + 5, R.beak[0]); obj.px(x + 2, y + 5, R.beak[0]); }
    chick(120, 140, false); chick(146, 152, true); chick(104, 160, false);
    // hero watering crops (about 52 px tall)
    const hx = 242, hy = 180;
    pb.ell(hx + 3, hy + 1, 12, 3, R.grass[0]);
    obj.rect(hx - 7, hy - 14, 6, 14, R.over[0]); obj.rect(hx + 1, hy - 14, 6, 14, R.over[0]); obj.rect(hx - 8, hy - 3, 8, 3, R.wood[0]); obj.rect(hx + 1, hy - 3, 8, 3, R.wood[0]);
    obj.rect(hx - 9, hy - 34, 18, 22, R.shirt[1]); obj.rect(hx + 5, hy - 34, 4, 22, R.shirt[0]);
    obj.rect(hx - 7, hy - 26, 14, 14, R.over[1]); obj.rect(hx - 7, hy - 34, 2, 8, R.over[1]); obj.rect(hx + 5, hy - 34, 2, 8, R.over[1]);
    obj.disc(hx, hy - 42, 9, R.skin[2]); obj.rect(hx + 5, hy - 44, 2, 3, R.ui[0]); obj.px(hx + 7, hy - 39, R.skin[1]);
    // straw hat
    obj.ell(hx, hy - 49, 14, 4, R.wood[4]); obj.ell(hx - 1, hy - 52, 8, 5, R.wood[4]); obj.rect(hx - 8, hy - 50, 16, 2, R.red[0]);
    obj.rect(hx - 10, hy - 46, 4, 8, R.hair[1]);
    // arm + watering can
    obj.rect(hx + 8, hy - 30, 8, 5, R.shirt[1]); obj.rect(hx + 14, hy - 28, 4, 4, R.skin[2]);
    obj.rect(hx + 16, hy - 30, 14, 10, R.water[2]); obj.rect(hx + 16, hy - 30, 14, 2, R.water[3]); obj.line(hx + 30, hy - 26, hx + 38, hy - 32, R.water[2]); obj.line(hx + 30, hy - 25, hx + 38, hy - 31, R.water[1]);
    obj.rim(c => mix(c, '#fff0c0', 0.45));
    const objO = obj.outline(c => mix(hex32(c), '#2a140c', 0.65));
    pb.draw(objO);
    // water drops
    for (let i = 0; i < 9; i++) pb.px(hx + 38 + (i % 3) * 2 + (i / 3 | 0), hy - 28 + i * 3, i % 2 ? R.water[3] : R.water[4]);
    // warm window glow + golden hour light from top-left
    pb.glowD(43, 67, 26, [R.wall[2], R.wall[3]], 0.35, v => v === c32(R.grass[2]) || v === c32(R.grass[1]) || v === c32(R.grass[3]));
    // floating particles (pollen)
    for (let i = 0; i < 40; i++) pb.px(r() * w, r() * 200, R.gold[2]);
    // ---------- HUD ----------
    // clock panel top-right
    const px0 = 380, py0 = 6;
    pb.rect(px0, py0, 94, 40, R.ui[0]); pb.rect(px0 + 1, py0 + 1, 92, 38, R.ui[2]); pb.rect(px0 + 2, py0 + 2, 90, 36, R.ui[4]); pb.rect(px0 + 2, py0 + 2, 90, 1, R.ui[5]);
    ptext(pb, 'SPRING 12', px0 + 6, py0 + 6, R.ui[0]); ptext(pb, 'TUE', px0 + 70, py0 + 6, R.red[0]);
    pb.disc(px0 + 12, py0 + 26, 6, R.gold[1]); pb.disc(px0 + 11, py0 + 25, 3, R.gold[2]);
    ptext(pb, '5:40 PM', px0 + 24, py0 + 23, R.ui[0], 1);
    pb.rect(px0 + 2, py0 + 34, 90, 2, R.ui[3]); pb.rect(px0 + 2, py0 + 34, 64, 2, R.pump[1]);
    // gold
    pb.rect(px0 + 20, py0 + 44, 74, 13, R.ui[0]); pb.rect(px0 + 21, py0 + 45, 72, 11, R.ui[4]);
    pb.disc(px0 + 28, py0 + 50, 4, R.gold[1]); pb.px(px0 + 27, py0 + 49, R.gold[2]); ptext(pb, '2 418 G', px0 + 36, py0 + 48, R.ui[0]);
    // energy bar (vertical, right edge)
    pb.rect(462, 170, 12, 70, R.ui[0]); pb.rect(464, 172, 8, 66, R.ui[2]); pb.rect(464, 190, 8, 48, R.energy[1]); pb.rect(464, 190, 2, 48, R.energy[2]); ptext(pb, 'E', 466, 244, R.ui[5], 1, R.ui[0]);
    // hotbar
    const hb = 8, sx = (w - hb * 22) / 2;
    pb.rect(sx - 3, 244, hb * 22 + 4, 24, R.ui[0]); pb.rect(sx - 2, 245, hb * 22 + 2, 22, R.ui[2]);
    for (let i = 0; i < hb; i++) {
      const x = sx + i * 22; pb.rect(x, 247, 20, 18, R.ui[4]); pb.rect(x, 247, 20, 1, R.ui[5]);
      if (i === 3) { pb.rect(x - 1, 246, 22, 20, R.gold[2]); pb.rect(x + 1, 248, 18, 16, R.ui[4]); }
      const cx = x + 10, cy = 256;
      if (i === 0) { pb.line(cx - 5, cy + 5, cx + 4, cy - 4, R.wood[1]); pb.rect(cx + 2, cy - 6, 5, 3, R.over[0]); }
      if (i === 1) { pb.line(cx - 5, cy + 5, cx + 3, cy - 3, R.wood[1]); pb.rect(cx + 1, cy - 6, 3, 6, R.over[1]); }
      if (i === 2) { pb.line(cx - 5, cy + 5, cx + 3, cy - 3, R.wood[1]); pb.poly([[cx + 1, cy - 6], [cx + 7, cy - 4], [cx + 3, cy]], R.over[1]); }
      if (i === 3) { pb.rect(cx - 6, cy - 3, 9, 7, R.water[2]); pb.line(cx + 3, cy - 1, cx + 7, cy - 5, R.water[2]); pb.rect(cx - 6, cy - 3, 9, 1, R.water[3]); }
      if (i === 4) { pb.rect(cx - 4, cy - 4, 8, 8, R.wood[3]); pb.px(cx, cy - 6, R.crop[2]); ptext(pb, '12', x + 11, 259, R.ui[0]); }
      if (i === 5) { pb.disc(cx, cy, 4, R.pump[1]); pb.px(cx, cy - 5, R.crop[2]); ptext(pb, '5', x + 15, 259, R.ui[0]); }
      if (i === 6) { pb.disc(cx, cy, 4, R.red[0]); pb.px(cx - 1, cy - 2, R.pump[3]); }
    }
    pb.snap(PAL.concat(['#ffd88a', '#2a140c']));
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
