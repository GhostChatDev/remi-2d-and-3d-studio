// 12 Tower defense — cut-out / vector: flat colours, one soft shadow, even 4 px outlines on everything you can touch.
GENRES['12'] = {
  draw(ctx) {
    const r = RNG(1212), L = '#2a2838', LW = 4;
    const V = (path, fill, { sh = true, lw = LW, line = L } = {}) => {
      if (sh) { ctx.save(); ctx.translate(8, 10); ctx.filter = 'blur(6px)'; ctx.fillStyle = 'rgba(30,40,30,0.28)'; ctx.fill(path); ctx.restore(); }
      fillP(ctx, path, fill); if (lw) strokeP(ctx, path, line, lw);
    };
    // ground (no outlines: background)
    ctx.fillStyle = '#8fcf6a'; ctx.fillRect(0, 0, W, H);
    for (let i = 0; i < 70; i++) { ctx.fillStyle = r() < 0.5 ? '#84c460' : '#9bd878'; ctx.beginPath(); ctx.ellipse(r() * W, r() * H, 40 + r() * 80, 20 + r() * 30, 0, 0, 7); ctx.fill(); }
    // the path (enemies walk it)
    const road = P(p => { p.moveTo(-60, 300); p.bezierCurveTo(400, 260, 420, 640, 760, 640); p.bezierCurveTo(1100, 640, 1000, 260, 1320, 280); p.bezierCurveTo(1600, 300, 1560, 760, 1980, 720); });
    ctx.save(); ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    ctx.strokeStyle = '#c89a5a'; ctx.lineWidth = 150; ctx.stroke(road);
    ctx.strokeStyle = '#e8c486'; ctx.lineWidth = 124; ctx.stroke(road);
    ctx.setLineDash([2, 36]); ctx.strokeStyle = '#d4ac6c'; ctx.lineWidth = 14; ctx.stroke(road); ctx.setLineDash([]);
    ctx.restore();
    // scenery props (soft, flat)
    function tree(x, y, s = 1) { V(ellP(x, y + 30 * s, 16 * s, 12 * s), '#8a5a3a', { lw: 3 }); const cp = P(p => { p.moveTo(x - 22 * s + 30 * s, y); p.arc(x - 22 * s, y, 30 * s, 0, 7); p.moveTo(x + 20 * s + 34 * s, y - 6 * s); p.arc(x + 20 * s, y - 6 * s, 34 * s, 0, 7); p.moveTo(x + 32 * s, y - 30 * s); p.arc(x, y - 30 * s, 32 * s, 0, 7); });
      ctx.save(); ctx.translate(8, 10); ctx.filter = 'blur(6px)'; ctx.fillStyle = 'rgba(30,40,30,0.28)'; ctx.fill(cp); ctx.restore(); strokeP(ctx, cp, L, 6); fillP(ctx, cp, '#4aa85a'); fillP(ctx, ellP(x - 10 * s, y - 40 * s, 14 * s, 9 * s), '#7ad08a'); }
    function rock(x, y, s = 1) { V(polyP([[x - 40 * s, y + 20 * s], [x - 30 * s, y - 16 * s], [x + 6 * s, y - 28 * s], [x + 40 * s, y - 6 * s], [x + 36 * s, y + 22 * s]]), '#a8adb8', { lw: 3 }); fillP(ctx, polyP([[x - 26 * s, y - 12 * s], [x + 4 * s, y - 22 * s], [x - 4 * s, y - 4 * s]]), '#c8ccd6'); }
    for (const [x, y, s] of [[80, 120, 1], [180, 520, 0.9], [90, 900, 1.1], [620, 140, 1], [980, 900, 1], [1220, 900, 0.8], [1780, 160, 1.1], [1460, 980, 0.9], [560, 960, 0.8]]) tree(x, y, s);
    rock(300, 820); rock(1700, 470, 0.8); rock(1000, 360, 0.6);
    // base to defend: a crystal shrine at the path end (right)
    V(ellP(1830, 720, 90, 40), '#b8bcc8'); V(polyP([[1830, 560], [1870, 650], [1830, 720], [1790, 650]]), '#7ae0ff'); fillP(ctx, polyP([[1830, 560], [1830, 720], [1790, 650]]), '#b8f2ff');
    // ---------- towers ----------
    function base(x, y) { V(rrP(x - 54, y - 20, 108, 60, 14), '#9a9fae'); fillP(ctx, rrP(x - 46, y - 14, 92, 10, 5), '#b8bcc8'); }
    function archer(x, y) { base(x, y); V(rrP(x - 36, y - 100, 72, 90, 8), '#c08a5a'); V(polyP([[x - 50, y - 96], [x, y - 150], [x + 50, y - 96]]), '#e05a4a'); V(rrP(x - 12, y - 70, 24, 30, 6), '#4a3a3a', { sh: false, lw: 3 }); }
    function cannon(x, y) { base(x, y); V(ellP(x, y - 30, 50, 40), '#7a8090'); ctx.save(); ctx.translate(x, y - 40); ctx.rotate(2.49); V(rrP(0, -16, 80, 32, 10), '#4a4e5e'); V(rrP(70, -20, 18, 40, 6), '#3a3d4a'); ctx.restore(); fillP(ctx, ellP(x - 14, y - 46, 14, 8), '#a0a6b4'); }
    function frost(x, y) { base(x, y); V(polyP([[x, y - 140], [x + 30, y - 60], [x, y - 10], [x - 30, y - 60]]), '#8ae8ff'); fillP(ctx, polyP([[x, y - 140], [x, y - 10], [x - 30, y - 60]]), '#c8f6ff'); V(polyP([[x + 36, y - 90], [x + 50, y - 50], [x + 30, y - 30]]), '#8ae8ff', { lw: 3 }); }
    function storm(x, y) { base(x, y); V(rrP(x - 14, y - 110, 28, 100, 8), '#6a5aa0'); V(ellP(x, y - 120, 30, 30), '#b48aff'); fillP(ctx, ellP(x - 8, y - 128, 10, 8), '#e0d0ff'); }
    // selected tower range circle (drawn under towers)
    const sx = 760, sy = 470;
    ctx.save(); fillP(ctx, ellP(sx, sy, 300, 300), 'rgba(255,255,255,0.18)'); ctx.setLineDash([18, 12]); strokeP(ctx, ellP(sx, sy, 300, 300), 'rgba(255,255,255,0.9)', 5); ctx.restore();
    archer(470, 470); frost(1080, 470); storm(1300, 470); archer(1500, 560); cannon(sx, sy);
    // ---------- enemies on the path ----------
    function hp(x, y, f) { fillP(ctx, rrP(x - 34, y, 68, 12, 6), L); fillP(ctx, rrP(x - 31, y + 3, 62 * f, 6, 3), f > 0.5 ? '#6aee5a' : '#ffb03a'); }
    function beetle(x, y, a, f, slow) {
      ctx.save(); ctx.translate(x, y); ctx.rotate(a);
      for (const k of [-1, 1]) for (const d of [-16, 0, 16]) strokeP(ctx, P(p => { p.moveTo(d, 0); p.lineTo(d + 6, k * 34); }), L, 5);
      V(ellP(0, 0, 36, 28), slow ? '#8ad8ff' : '#7a5ad0'); fillP(ctx, P(p => { p.moveTo(-34, 0); p.lineTo(34, 0); }), '#000'); strokeP(ctx, P(p => { p.moveTo(-30, 0); p.lineTo(30, 0); }), L, 3);
      V(ellP(36, 0, 14, 14), '#3a3050', { sh: false }); fillP(ctx, ellP(40, -6, 4, 4), '#ffef6a'); fillP(ctx, ellP(40, 6, 4, 4), '#ffef6a');
      ctx.restore(); hp(x, y - 56, f);
      if (slow) for (let i = 0; i < 3; i++) fillP(ctx, polyP(star(x - 30 + i * 30, y - 30, 8, 3, 6)), '#e0faff');
    }
    function boar(x, y, a, f) {
      ctx.save(); ctx.translate(x, y); ctx.rotate(a);
      V(ellP(0, 0, 50, 34), '#8a8f9e'); V(rrP(-36, -26, 56, 52, 10), '#c0c4d0', { sh: false, lw: 3 });
      V(ellP(46, 0, 24, 22), '#7a5a4a', { sh: false }); V(polyP([[60, -16], [80, -26], [66, -6]]), '#fff6e0', { sh: false, lw: 3 }); V(polyP([[60, 16], [80, 26], [66, 6]]), '#fff6e0', { sh: false, lw: 3 });
      ctx.restore(); hp(x, y - 62, f);
    }
    function bat(x, y, f) {
      fillP(ctx, ellP(x + 20, y + 70, 30, 10), 'rgba(30,40,30,0.25)');
      V(P(p => { p.moveTo(x, y); p.quadraticCurveTo(x - 50, y - 40, x - 70, y - 4); p.quadraticCurveTo(x - 46, y - 6, x - 30, y + 10); p.closePath(); }), '#5a4a6a', { sh: false, lw: 3 });
      V(P(p => { p.moveTo(x, y); p.quadraticCurveTo(x + 50, y - 40, x + 70, y - 4); p.quadraticCurveTo(x + 46, y - 6, x + 30, y + 10); p.closePath(); }), '#5a4a6a', { sh: false, lw: 3 });
      V(ellP(x, y, 22, 20), '#7a6a8a', { sh: false }); fillP(ctx, ellP(x - 7, y - 3, 4, 5), '#ff5a5a'); fillP(ctx, ellP(x + 7, y - 3, 4, 5), '#ff5a5a');
      hp(x, y - 46, f);
    }
    beetle(120, 292, 0, 1); beetle(330, 340, 0.5, 0.8); boar(560, 600, 0.35, 0.6); beetle(860, 630, -0.2, 0.4, true); beetle(1000, 520, -1.2, 0.9, true);
    boar(1180, 320, -0.6, 0.9); beetle(1420, 310, 0.3, 1); bat(700, 300, 0.7); bat(1240, 180, 1);
    // projectiles: cannon ball arc + splash, arrows, lightning
    strokeP(ctx, P(p => { p.moveTo(690, 470); p.quadraticCurveTo(640, 420, 600, 545); }), 'rgba(255,255,255,0.6)', 4);
    V(ellP(600, 545, 14, 14), '#3a3d4a', { sh: false, lw: 3 });
    V(polyP(star(560, 610, 70, 40, 9, 0.2)), '#ffb03a', { sh: false, lw: 3 }); fillP(ctx, polyP(star(560, 610, 40, 22, 9, 0.6)), '#fff2a0');
    ctx.save(); ctx.translate(390, 380); ctx.rotate(-0.6); V(rrP(-30, -3, 60, 6, 3), '#8a5a3a', { sh: false, lw: 2 }); fillP(ctx, polyP([[30, -8], [44, 0], [30, 8]]), L); ctx.restore();
    strokeP(ctx, polyP([[1300, 360], [1340, 340], [1360, 380], [1400, 330], [1420, 312]], false), '#e8d8ff', 7); strokeP(ctx, polyP([[1300, 360], [1340, 340], [1360, 380], [1400, 330], [1420, 312]], false), '#9a6aff', 3);
    // ---------- selected tower popup ----------
    V(rrP(820, 120, 270, 150, 20), '#ffffff');
    htext(ctx, 'Boom Mortar  II', 840, 160, { size: 26, weight: 800, fill: L });
    V(rrP(840, 180, 110, 70, 14), '#6ad05a', { sh: false, lw: 3 }); htext(ctx, '▲ 150', 895, 226, { size: 26, weight: 900, fill: '#fff', align: 'center' });
    V(rrP(965, 180, 105, 70, 14), '#e86a5a', { sh: false, lw: 3 }); htext(ctx, 'SELL 90', 1017, 226, { size: 22, weight: 900, fill: '#fff', align: 'center' });
    // ---------- HUD ----------
    V(rrP(30, 24, 760, 76, 22), 'rgba(255,255,255,0.92)', { sh: false });
    V(P(p => { p.moveTo(76, 78); p.bezierCurveTo(40, 54, 48, 30, 76, 44); p.bezierCurveTo(104, 30, 112, 54, 76, 78); }), '#ff5a6a', { sh: false, lw: 3 });
    htext(ctx, '18', 112, 76, { size: 38, weight: 900, fill: L });
    V(ellP(220, 62, 20, 20), '#ffd23a', { sh: false, lw: 3 }); htext(ctx, '340', 252, 76, { size: 38, weight: 900, fill: L });
    htext(ctx, 'WAVE 12 / 30', 400, 76, { size: 38, weight: 900, fill: L });
    // next wave preview
    V(rrP(1290, 24, 330, 76, 22), 'rgba(255,255,255,0.92)', { sh: false });
    htext(ctx, 'NEXT', 1314, 74, { size: 26, weight: 900, fill: '#7a7a8a' });
    V(ellP(1420, 62, 20, 16), '#7a5ad0', { sh: false, lw: 3 }); htext(ctx, 'x14', 1446, 74, { size: 24, weight: 900, fill: L });
    V(ellP(1530, 62, 22, 16), '#8a8f9e', { sh: false, lw: 3 }); htext(ctx, 'x4', 1558, 74, { size: 24, weight: 900, fill: L });
    // speed buttons
    [['1x', false], ['2x', true], ['3x', false]].forEach(([t, on], i) => { V(rrP(1650 + i * 84, 24, 72, 76, 20), on ? '#ffd23a' : 'rgba(255,255,255,0.92)', { sh: false }); htext(ctx, t, 1686 + i * 84, 74, { size: 30, weight: 900, fill: L, align: 'center' }); });
    // build bar
    V(rrP(560, 960, 800, 100, 26), 'rgba(255,255,255,0.94)', { sh: false });
    const cards = [['#c08a5a', 70], ['#7a8090', 120], ['#8ae8ff', 100], ['#b48aff', 160], ['#6ad05a', 200]];
    cards.forEach(([c, cost], i) => {
      const x = 590 + i * 152; V(rrP(x, 972, 136, 76, 16), i === 1 ? '#fff2c0' : '#eef0f6', { sh: false, lw: 3 });
      V(ellP(x + 38, 1010, 24, 24), c, { sh: false, lw: 3 }); V(ellP(x + 92, 1010, 14, 14), '#ffd23a', { sh: false, lw: 3 });
      htext(ctx, String(cost), x + 92, 1044, { size: 20, weight: 900, fill: L, align: 'center' });
    });
  }
};
