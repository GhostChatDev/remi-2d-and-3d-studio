// 14 Deckbuilder roguelike — hand-drawn cartoon HD: even 5 px navy lines, flat colours + 1 shadow tone; softer, unlined world.
GENRES['14'] = {
  draw(ctx) {
    const r = RNG(1414), L = '#22203a', LW = 5;
    const C = (p, f, s, lw = LW) => cel(ctx, p, f, s, L, lw);
    // ---------- world: dusk mushroom clearing (soft, no outlines) ----------
    vgradFill(ctx, 0, 0, W, H, ['#3a3a7a', '#7a5a9a', '#e09a8a']);
    ctx.fillStyle = '#5a4a8a'; ctx.beginPath(); ctx.moveTo(0, 560); for (let x = 0; x <= W; x += 60) ctx.lineTo(x, 470 + Math.sin(x * 0.006) * 50 + Math.sin(x * 0.02) * 16); ctx.lineTo(W, 560); ctx.fill();
    // giant soft mushrooms in the back
    for (const [x, y, s, c] of [[180, 470, 1.4, '#c86a8a'], [1720, 450, 1.6, '#d07a6a'], [1450, 520, 0.9, '#b06aa0'], [420, 540, 0.8, '#d08aa0']]) {
      ctx.fillStyle = '#e8d6c8'; ctx.fillRect(x - 24 * s, y - 20 * s, 48 * s, 220 * s);
      ctx.fillStyle = c; ctx.beginPath(); ctx.ellipse(x, y - 20 * s, 150 * s, 80 * s, 0, Math.PI, 0); ctx.fill();
      ctx.fillStyle = 'rgba(255,240,230,0.5)'; for (const [dx, dy] of [[-70, -50], [10, -80], [70, -40]]) { ctx.beginPath(); ctx.ellipse(x + dx * s, y + dy * s, 16 * s, 10 * s, 0, 0, 7); ctx.fill(); }
    }
    // ground
    ctx.fillStyle = '#4a6a5a'; ctx.fillRect(0, 560, W, 520);
    ctx.fillStyle = '#56786a'; ctx.beginPath(); ctx.ellipse(960, 700, 900, 140, 0, 0, 7); ctx.fill();
    // fireflies
    for (let i = 0; i < 40; i++) { const x = r() * W, y = 120 + r() * 500; const g = ctx.createRadialGradient(x, y, 1, x, y, 16); g.addColorStop(0, 'rgba(255,240,150,0.9)'); g.addColorStop(1, 'rgba(255,240,150,0)'); ctx.fillStyle = g; ctx.fillRect(x - 16, y - 16, 32, 32); }
    // ---------- player: raccoon tinkerer ----------
    const px = 470, py = 690;
    fillP(ctx, ellP(px + 10, py, 130, 26), 'rgba(20,20,40,0.35)');
    C(blobP([[px - 120, py - 80], [px - 170, py - 140], [px - 150, py - 190], [px - 110, py - 150], [px - 70, py - 100]]), '#8a8aa0', '#6a6a82'); // tail
    for (let i = 0; i < 2; i++) fillP(ctx, ellP(px - 140 + i * 18, py - 160 + i * 30, 16, 9, -0.8), '#3a3a52');
    C(rrP(px - 56, py - 70, 40, 70, 16), '#4a4a6a', '#36364e'); C(rrP(px + 14, py - 70, 40, 70, 16), '#4a4a6a', '#36364e');
    C(blobP([[px - 80, py - 220], [px + 80, py - 220], [px + 90, py - 90], [px + 60, py - 50], [px - 60, py - 50], [px - 90, py - 90]]), '#e08a3a', '#b0652a');
    C(rrP(px - 50, py - 170, 100, 80, 18), '#6a8ab0', '#4e6a8e'); fillP(ctx, rrP(px - 20, py - 150, 40, 24, 6), '#4e6a8e');
    C(polyP([[px - 70, py - 330], [px - 100, py - 400], [px - 30, py - 360]]), '#9a9ab0', '#7a7a92'); C(polyP([[px + 70, py - 330], [px + 100, py - 400], [px + 30, py - 360]]), '#9a9ab0', '#7a7a92');
    C(ellP(px, py - 290, 100, 84), '#9a9ab0', '#7a7a92');
    fillP(ctx, P(p => { p.moveTo(px - 96, py - 300); p.quadraticCurveTo(px, py - 250, px + 96, py - 300); p.quadraticCurveTo(px + 70, py - 330, px, py - 316); p.quadraticCurveTo(px - 70, py - 330, px - 96, py - 300); }), '#3a3a52');
    C(ellP(px, py - 240, 50, 34), '#eeeaf4', '#c8c4d8'); fillP(ctx, ellP(px, py - 256, 14, 10), L);
    // goggles on forehead
    C(rrP(px - 76, py - 360, 152, 26, 12), '#5a4a3a', null); C(ellP(px - 38, py - 348, 26, 24), '#7ae0ff', '#4ab0d0'); C(ellP(px + 38, py - 348, 26, 24), '#7ae0ff', '#4ab0d0');
    fillP(ctx, ellP(px - 34, py - 300, 12, 15), '#fff'); fillP(ctx, ellP(px + 34, py - 300, 12, 15), '#fff'); fillP(ctx, ellP(px - 30, py - 298, 7, 9), L); fillP(ctx, ellP(px + 38, py - 298, 7, 9), L);
    strokeP(ctx, P(p => { p.moveTo(px - 14, py - 226); p.quadraticCurveTo(px, py - 214, px + 14, py - 226); }), L, 5);
    // wrench in hand
    ctx.save(); ctx.translate(px + 100, py - 140); ctx.rotate(-0.6);
    C(rrP(-10, -130, 20, 140, 8), '#c8d0e0', '#98a0b8'); C(P(p => { p.arc(0, -140, 34, 0.9, Math.PI * 2 + 0.25); p.lineTo(10, -150); p.lineTo(10, -128); p.closePath(); }), '#c8d0e0', '#98a0b8');
    ctx.restore();
    C(ellP(px + 96, py - 128, 24, 22), '#9a9ab0', '#7a7a92');
    // block shield badge + hp bar
    function hpBar(x, y, w, f, txt, block) {
      C(rrP(x, y, w, 34, 17), '#2a2840', null, 4); fillP(ctx, rrP(x + 6, y + 6, (w - 12) * f, 22, 11), '#ff5a6a'); fillP(ctx, rrP(x + 6, y + 6, (w - 12) * f, 8, 6), '#ffa0a8');
      htext(ctx, txt, x + w / 2, y + 27, { size: 24, weight: 900, fill: '#fff', stroke: L, lw: 6, align: 'center' });
      if (block) { C(P(p => { p.moveTo(x - 30, y - 14); p.lineTo(x + 18, y - 14); p.lineTo(x + 18, y + 22); p.quadraticCurveTo(x + 10, y + 46, x - 6, y + 54); p.quadraticCurveTo(x - 22, y + 46, x - 30, y + 22); p.closePath(); }), '#6aa8ff', '#4a80d0', 4); htext(ctx, String(block), x - 6, y + 28, { size: 30, weight: 900, fill: '#fff', stroke: L, lw: 6, align: 'center' }); }
    }
    hpBar(px - 120, py + 30, 260, 54 / 70, '54 / 70', 5);
    // ---------- enemy: thornback toad with a mushroom crown ----------
    const ex = 1360, ey = 690;
    fillP(ctx, ellP(ex, ey, 230, 40), 'rgba(20,20,40,0.35)');
    C(blobP([[ex - 220, ey - 30], [ex - 230, ey - 160], [ex - 120, ey - 300], [ex + 60, ey - 320], [ex + 200, ey - 220], [ex + 230, ey - 60], [ex + 160, ey], [ex - 160, ey]]), '#6aa04a', '#4a7a36', LW);
    for (let i = 0; i < 7; i++) { const a = -2.6 + i * 0.32, x = ex + Math.cos(a) * 210, y = ey - 150 + Math.sin(a) * 170; C(polyP([[x - 18, y + 10], [x + Math.cos(a) * 50, y + Math.sin(a) * 50], [x + 18, y - 4]]), '#e8d6a0', '#c0aa78', 4); }
    C(ellP(ex - 40, ey - 90, 150, 70), '#d8e8a0', '#b0c47a');
    // mouth
    C(P(p => { p.moveTo(ex - 190, ey - 130); p.quadraticCurveTo(ex - 60, ey - 60, ex + 60, ey - 120); p.quadraticCurveTo(ex - 60, ey - 90, ex - 190, ey - 130); }), '#7a2a3a', null, 4);
    // eyes
    for (const dx of [-140, -20]) { C(ellP(ex + dx, ey - 250, 46, 44), '#6aa04a', '#4a7a36'); C(ellP(ex + dx, ey - 252, 30, 30), '#ffe06a', '#e0b03a', 4); fillP(ctx, rrP(ex + dx - 4, ey - 274, 10, 42, 5), L); }
    // mushroom crown
    for (const [dx, s, c] of [[-60, 1, '#e85a5a'], [30, 0.8, '#ff9a5a'], [100, 0.7, '#e85a5a']]) { C(rrP(ex + dx - 10 * s, ey - 330 - 20 * s, 20 * s, 40 * s, 6), '#f4e8d8', '#d0c0b0', 4); C(P(p => { p.ellipse(ex + dx, ey - 340 - 20 * s, 40 * s, 30 * s, 0, Math.PI, 0); p.closePath(); }), c, mix(c, '#000', 0.25), 4); fillP(ctx, ellP(ex + dx - 10 * s, ey - 360 - 20 * s, 7 * s, 5 * s), '#fff'); }
    // INTENT: attack 12 (sword icon + number) floating above
    const ix = ex - 60, iy = 230;
    C(ellP(ix, iy, 54, 54), '#fff4e0', null, 4);
    ctx.save(); ctx.translate(ix, iy); ctx.rotate(0.78); C(rrP(-8, -40, 16, 60, 4), '#d0d8e8', '#a0a8c0', 4); C(rrP(-24, 18, 48, 12, 5), '#e0a02a', '#b07a1a', 4); C(rrP(-6, 28, 12, 18, 4), '#7a4a2a', null, 4); ctx.restore();
    htext(ctx, '12', ix + 60, iy + 40, { size: 56, weight: 900, fill: '#ff5a6a', stroke: L, lw: 10 });
    hpBar(ex - 150, ey + 30, 300, 48 / 60, '48 / 60', 0);
    // second enemy: a lantern wisp with a buff intent (up arrow)
    const wx = 1700, wy = 420;
    const wg = ctx.createRadialGradient(wx, wy, 10, wx, wy, 130); wg.addColorStop(0, 'rgba(255,220,120,0.55)'); wg.addColorStop(1, 'rgba(255,220,120,0)'); ctx.fillStyle = wg; ctx.fillRect(wx - 140, wy - 140, 280, 280);
    C(blobP([[wx, wy - 80], [wx + 50, wy - 20], [wx + 40, wy + 40], [wx + 10, wy + 70], [wx - 10, wy + 50], [wx - 30, wy + 76], [wx - 46, wy + 30], [wx - 50, wy - 20]]), '#ffd86a', '#f0a83a');
    fillP(ctx, ellP(wx - 16, wy - 6, 8, 12), L); fillP(ctx, ellP(wx + 16, wy - 6, 8, 12), L);
    C(ellP(wx, wy - 150, 34, 34), '#fff4e0', null, 4); C(polyP([[wx, wy - 176], [wx + 20, wy - 150], [wx + 8, wy - 150], [wx + 8, wy - 126], [wx - 8, wy - 126], [wx - 8, wy - 150], [wx - 20, wy - 150]]), '#7ad05a', '#4aa03a', 3);
    hpBar(wx - 80, wy + 100, 160, 1, '14 / 14', 0);
    // ---------- cards (own frame: banner on top, cost hexagon top-right, round art window) ----------
    const cards = [
      { name: 'Wrench Whack', cost: 1, col: '#e86a5a', txt: ['Deal 7', 'damage.'], icon: 'wrench' },
      { name: 'Patch Up', cost: 1, col: '#5a9ae8', txt: ['Gain 6', 'Block.'], icon: 'shield' },
      { name: 'Spark Bomb', cost: 2, col: '#e86a5a', txt: ['Deal 4 to ALL.', 'Apply 2 Burn.'], icon: 'bomb' },
      { name: 'Overclock', cost: 0, col: '#e8b83a', txt: ['Gain 1', 'Energy.'], icon: 'bolt' },
      { name: 'Tinker', cost: 1, col: '#5ac07a', txt: ['Draw 2', 'cards.'], icon: 'gear' },
    ];
    function hexP(x, y, rr) { const p = []; for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2 + Math.PI / 6; p.push([x + Math.cos(a) * rr, y + Math.sin(a) * rr]); } return polyP(p); }
    function card(c, x, y, rot, lift) {
      ctx.save(); ctx.translate(x, y - lift); ctx.rotate(rot);
      const cw = 220, ch = 310;
      ctx.save(); ctx.translate(10, 14); ctx.filter = 'blur(8px)'; fillP(ctx, rrP(-cw / 2, -ch / 2, cw, ch, 22), 'rgba(10,10,30,0.45)'); ctx.restore();
      C(rrP(-cw / 2, -ch / 2, cw, ch, 22), '#fdf3e2', '#e8d8c0');
      C(rrP(-cw / 2 + 12, -ch / 2 + 12, cw - 24, 46, 14), c.col, mix(c.col, '#000', 0.2), 4);
      htext(ctx, c.name, -cw / 2 + 24, -ch / 2 + 44, { size: c.name.length > 11 ? 21 : 24, weight: 900, fill: '#fff', stroke: L, lw: 5 });
      C(ellP(0, -20, 70, 70), mix(c.col, '#ffffff', 0.55), mix(c.col, '#ffffff', 0.3), 4);
      // icons
      if (c.icon === 'wrench') { ctx.save(); ctx.translate(0, -20); ctx.rotate(-0.7); C(rrP(-8, -10, 16, 60, 6), '#c8d0e0', '#98a0b8', 4); C(P(p => { p.arc(0, -20, 24, 0.9, Math.PI * 2 + 0.25); p.closePath(); }), '#c8d0e0', '#98a0b8', 4); ctx.restore(); }
      if (c.icon === 'shield') C(P(p => { p.moveTo(-34, -56); p.lineTo(34, -56); p.lineTo(34, -16); p.quadraticCurveTo(24, 20, 0, 30); p.quadraticCurveTo(-24, 20, -34, -16); p.closePath(); }), '#6aa8ff', '#4a80d0', 4);
      if (c.icon === 'bomb') { C(ellP(-6, -10, 36, 36), '#3a3a52', '#26263a', 4); strokeP(ctx, P(p => { p.moveTo(14, -40); p.quadraticCurveTo(30, -60, 40, -50); }), '#a8743a', 6); fillP(ctx, polyP(star(42, -52, 16, 7)), '#ffd23a'); }
      if (c.icon === 'bolt') C(polyP([[10, -70], [-28, -10], [0, -10], [-12, 34], [30, -30], [4, -30]]), '#ffe06a', '#e0a83a', 4);
      if (c.icon === 'gear') { const g = []; for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2, rr = i % 2 ? 30 : 42; g.push([Math.cos(a) * rr, -20 + Math.sin(a) * rr]); } C(polyP(g), '#a0a8c0', '#7a82a0', 4); fillP(ctx, ellP(0, -20, 12, 12), mix(c.col, '#ffffff', 0.55)); strokeP(ctx, ellP(0, -20, 12, 12), L, 4); }
      c.txt.forEach((t, i) => htext(ctx, t, 0, 92 + i * 30, { size: 25, weight: 800, fill: L, align: 'center' }));
      C(hexP(cw / 2 - 12, -ch / 2 + 6, 34), '#ffd23a', '#e0a02a');
      htext(ctx, String(c.cost), cw / 2 - 12, -ch / 2 + 22, { size: 42, weight: 900, fill: L, align: 'center' });
      ctx.restore();
    }
    const cx = 960, cy = 990;
    cards.forEach((c, i) => { const k = i - 2; card(c, cx + k * 190, cy + Math.abs(k) * 18, k * 0.07, i === 2 ? 70 : 0); });
    // ---------- HUD ----------
    // energy (gear badge) left of the hand
    const g = []; for (let i = 0; i < 20; i++) { const a = i / 20 * Math.PI * 2, rr = i % 2 ? 78 : 92; g.push([400 + Math.cos(a) * rr, 930 + Math.sin(a) * rr]); }
    C(polyP(g), '#ffb03a', '#e0802a'); C(ellP(400, 930, 60, 60), '#fff2c0', '#f0d890');
    htext(ctx, '3/3', 400, 948, { size: 50, weight: 900, fill: L, align: 'center' });
    // draw / discard piles
    function pile(x, y, n, col, label) { for (let i = 2; i >= 0; i--) C(rrP(x - 50 + i * 6, y - 66 - i * 6, 100, 132, 14), i ? '#d8c8b0' : col, null, 4); C(ellP(x + 46, y + 50, 30, 30), '#2a2840', null, 4); htext(ctx, String(n), x + 46, y + 61, { size: 30, weight: 900, fill: '#fff', align: 'center' }); htext(ctx, label, x, y + 104, { size: 22, weight: 900, fill: '#fff', stroke: L, lw: 6, align: 'center' }); }
    pile(130, 920, 7, '#7a6ab0', 'DRAW'); pile(1790, 920, 3, '#6a6a7a', 'DISCARD');
    // end turn button
    C(rrP(1570, 760, 260, 84, 42), '#7ad05a', '#5aa83a'); htext(ctx, 'END TURN', 1700, 815, { size: 34, weight: 900, fill: '#fff', stroke: L, lw: 8, align: 'center' });
    // top bar: hp, gold, relics, floor
    fillP(ctx, rrP(0, 0, W, 76, 0), 'rgba(20,18,40,0.75)');
    htext(ctx, 'Pip  ·  54/70', 40, 50, { size: 32, weight: 900, fill: '#ff8a96' });
    C(ellP(330, 38, 18, 18), '#ffd23a', '#e0a02a', 4); htext(ctx, '132', 360, 50, { size: 32, weight: 900, fill: '#ffe06a' });
    const relics = ['#7ae0ff', '#ff9a5a', '#c08aff', '#7ad05a'];
    relics.forEach((c, i) => { C(ellP(520 + i * 64, 38, 24, 24), c, mix(c, '#000', 0.25), 4); fillP(ctx, polyP(star(520 + i * 64, 38, 12, 5, 4 + i)), '#fff'); });
    htext(ctx, 'ACT 1  ·  ROOM 6', W / 2 + 300, 50, { size: 30, weight: 900, fill: '#fff', align: 'center' });
    // tiny map + deck icons (right)
    C(rrP(1740, 14, 48, 48, 10), '#e8d8c0', null, 4); strokeP(ctx, P(p => { p.moveTo(1752, 50); p.lineTo(1764, 30); p.lineTo(1776, 44); }), L, 4);
    C(rrP(1810, 12, 40, 52, 8), '#7a6ab0', null, 4); htext(ctx, '15', 1866, 50, { size: 24, weight: 900, fill: '#fff' });
  }
};
