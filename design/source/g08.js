// 08 Kart racing (top-down) — chibi / cute: pastels, one bright accent per character, outlines = darker shade of each fill (never black).
GENRES['08'] = {
  draw(ctx) {
    const r = RNG(88);
    const dk = c => mix(c, '#3a2450', 0.5);
    const S = (path, fill, lw = 6) => { fillP(ctx, path, fill); strokeP(ctx, path, dk(fill), lw); };
    // ground
    ctx.fillStyle = '#b8eaa0'; ctx.fillRect(0, 0, W, H);
    for (let i = 0; i < 260; i++) { const x = r() * W, y = r() * H; ctx.fillStyle = r() < 0.5 ? '#a6e090' : '#c8f2b0'; ctx.beginPath(); ctx.ellipse(x, y, 10 + r() * 14, 5 + r() * 6, 0, 0, 7); ctx.fill(); }
    for (let i = 0; i < 40; i++) { const x = r() * W, y = r() * H; const c = ['#ffffff', '#ffe46a', '#ffb0d0'][i % 3]; fillP(ctx, polyP(star(x, y, 9, 4, 5)), c); }
    // pond
    S(blobP([[1400, 820], [1560, 780], [1720, 830], [1760, 950], [1620, 1030], [1440, 1000], [1360, 920]]), '#9ad8ff', 7);
    strokeP(ctx, ellP(1560, 900, 90, 30), '#c8eeff', 5); strokeP(ctx, ellP(1560, 900, 50, 16), '#c8eeff', 4);
    S(ellP(1480, 860, 28, 18), '#a6e090', 4);
    // ---------- track ----------
    const track = P(p => { p.moveTo(-200, 860); p.bezierCurveTo(400, 1000, 560, 470, 960, 430); p.bezierCurveTo(1340, 390, 1440, 660, 2120, 380); });
    ctx.save(); ctx.lineCap = 'butt';
    ctx.strokeStyle = '#ffffff'; ctx.lineWidth = 400; ctx.stroke(track);
    ctx.setLineDash([46, 46]); ctx.strokeStyle = '#ff8aa8'; ctx.stroke(track); ctx.setLineDash([]);
    ctx.strokeStyle = '#c4bcd8'; ctx.lineWidth = 360; ctx.stroke(track);
    ctx.strokeStyle = '#d2cbe4'; ctx.lineWidth = 300; ctx.stroke(track);
    ctx.setLineDash([60, 50]); ctx.strokeStyle = '#ffffff'; ctx.lineWidth = 10; ctx.stroke(track); ctx.setLineDash([]);
    ctx.restore();
    // skid marks
    ctx.strokeStyle = 'rgba(120,100,150,0.35)'; ctx.lineWidth = 10; for (const o of [-24, 24]) { ctx.beginPath(); ctx.moveTo(560, 640 + o); ctx.quadraticCurveTo(650, 560 + o, 760, 540 + o); ctx.stroke(); }
    // boost pad (chevrons) on the straight
    ctx.save(); ctx.translate(1260, 470); ctx.rotate(0.28);
    S(rrP(-90, -60, 180, 120, 22), '#fff07a', 6);
    for (const x of [-40, 10]) { const ch = polyP([[x - 20, -36], [x + 10, 0], [x - 20, 36], [x - 4, 36], [x + 26, 0], [x - 4, -36]]); S(ch, '#ff9a3a', 4); }
    ctx.restore();
    // item boxes (spinning boxes, star emblem)
    function itemBox(x, y, a) {
      ctx.save(); ctx.translate(x, y); ctx.rotate(a);
      fillP(ctx, ellP(8, 44, 40, 10), 'rgba(80,60,120,0.25)');
      const g = ctx.createLinearGradient(-36, -36, 36, 36); g.addColorStop(0, '#ffd0f0'); g.addColorStop(0.5, '#c8d8ff'); g.addColorStop(1, '#b8ffe0');
      ctx.fillStyle = g; ctx.beginPath(); ctx.roundRect(-36, -36, 72, 72, 14); ctx.fill(); strokeP(ctx, rrP(-36, -36, 72, 72, 14), '#9a8ad0', 5);
      S(polyP(star(0, 2, 24, 11)), '#fff6a0', 4);
      fillP(ctx, rrP(-28, -30, 26, 10, 5), 'rgba(255,255,255,0.8)');
      ctx.restore();
    }
    itemBox(1080, 360, 0.3); itemBox(1080, 480, 0.6); itemBox(1080, 590, 0.1);
    // ---------- scenery ----------
    function tree(x, y, s) { fillP(ctx, ellP(x + 14 * s, y + 34 * s, 54 * s, 18 * s), 'rgba(60,90,60,0.25)'); S(ellP(x, y, 56 * s, 52 * s), '#7ad08a', 6); S(ellP(x - 18 * s, y - 16 * s, 28 * s, 22 * s), '#9ae6a0', 0); fillP(ctx, ellP(x - 22 * s, y - 22 * s, 12 * s, 8 * s), '#c8f8c8'); }
    function mush(x, y, s, c) { S(rrP(x - 18 * s, y - 10 * s, 36 * s, 40 * s, 10 * s), '#fff4e0', 5); S(P(p => { p.ellipse(x, y - 10 * s, 60 * s, 44 * s, 0, Math.PI, 0); p.closePath(); }), c, 6); for (const [dx, dy] of [[-28, -24], [10, -38], [30, -18]]) fillP(ctx, ellP(x + dx * s, y + dy * s, 9 * s, 7 * s), '#fff'); }
    tree(140, 160, 1.2); tree(300, 110, 0.9); tree(80, 400, 1.0); tree(1700, 120, 1.1); tree(1850, 260, 0.8); tree(1290, 160, 0.9); tree(560, 1000, 1.0); tree(980, 980, 1.2); tree(1250, 1040, 0.8);
    mush(470, 230, 1.1, '#ff9ac0'); mush(620, 170, 0.8, '#ffc46a'); mush(820, 210, 0.9, '#b49aff');
    // finish banner posts at top-right? (start/finish line across the track)
    ctx.save(); ctx.translate(1640, 560); ctx.rotate(-0.5);
    for (let i = 0; i < 10; i++) for (let j = 0; j < 2; j++) { ctx.fillStyle = (i + j) % 2 ? '#5a4a7a' : '#ffffff'; ctx.fillRect(-150 + i * 30, -20 + j * 20, 30, 20); }
    ctx.restore();
    // ---------- karts ----------
    function kart(x, y, a, body, accent, driver) {
      ctx.save(); ctx.translate(x, y);
      fillP(ctx, ellP(10, 40, 90, 34), 'rgba(80,60,120,0.25)');
      ctx.save(); ctx.rotate(a);
      for (const [wx, wy] of [[-46, -44], [36, -46], [-46, 44], [36, 46]]) S(rrP(wx - 18, wy - 14, 36, 28, 10), '#6a5a8a', 4);
      S(rrP(-70, -40, 140, 80, 34), body, 6);
      S(rrP(30, -30, 46, 60, 18), accent, 5);
      fillP(ctx, rrP(-56, -30, 60, 14, 7), 'rgba(255,255,255,0.6)');
      ctx.restore();
      driver();
      ctx.restore();
    }
    // chibi heads (face the camera)
    const face = (y, eye = '#3a2450') => {
      fillP(ctx, ellP(-17, y, 9, 12), eye); fillP(ctx, ellP(17, y, 9, 12), eye);
      fillP(ctx, ellP(-20, y - 5, 4, 4), '#fff'); fillP(ctx, ellP(14, y - 5, 4, 4), '#fff');
      fillP(ctx, ellP(-30, y + 16, 9, 5), 'rgba(255,120,150,0.55)'); fillP(ctx, ellP(30, y + 16, 9, 5), 'rgba(255,120,150,0.55)');
      strokeP(ctx, P(p => { p.moveTo(-7, y + 16); p.quadraticCurveTo(0, y + 22, 7, y + 16); }), eye, 4);
    };
    const bunny = () => { S(ellP(-22, -110, 14, 40, -0.2), '#fff0f6', 5); S(ellP(22, -110, 14, 40, 0.2), '#fff0f6', 5); fillP(ctx, ellP(-22, -110, 6, 26, -0.2), '#ffb0cc'); fillP(ctx, ellP(22, -110, 6, 26, 0.2), '#ffb0cc'); S(ellP(0, -50, 56, 50), '#fff0f6', 6); S(P(p => { p.ellipse(0, -62, 58, 40, 0, Math.PI, 0); p.closePath(); }), '#ff6aa0', 5); face(-42); };
    const frog = () => { S(ellP(0, -50, 60, 48), '#a8f0a0', 6); S(ellP(-30, -92, 20, 18), '#a8f0a0', 5); S(ellP(30, -92, 20, 18), '#a8f0a0', 5); fillP(ctx, ellP(-30, -92, 9, 10), '#3a2450'); fillP(ctx, ellP(30, -92, 9, 10), '#3a2450'); fillP(ctx, ellP(-33, -96, 3, 3), '#fff'); fillP(ctx, ellP(27, -96, 3, 3), '#fff'); strokeP(ctx, P(p => { p.moveTo(-16, -38); p.quadraticCurveTo(0, -26, 16, -38); }), '#3a6a3a', 4); S(rrP(-40, -12, 80, 16, 8), '#3ad0ff', 4); };
    const bear = () => { S(ellP(-40, -86, 18, 18), '#ffcf9a', 5); S(ellP(40, -86, 18, 18), '#ffcf9a', 5); S(ellP(0, -50, 58, 50), '#ffcf9a', 6); S(ellP(0, -32, 22, 15), '#fff0dc', 4); face(-54); S(polyP([[-60, -90], [0, -130], [60, -90], [0, -100]]), '#ff8a3a', 5); };
    const witch = () => { S(ellP(0, -50, 56, 50), '#fff0e4', 6); S(P(p => { p.ellipse(0, -66, 60, 34, 0, Math.PI, 0); p.closePath(); }), '#a88aff', 5); S(polyP([[-70, -70], [70, -70], [10, -170], [-14, -96]]), '#8a6aea', 5); S(rrP(-74, -78, 148, 18, 9), '#8a6aea', 5); fillP(ctx, polyP(star(16, -116, 12, 5)), '#ffe46a'); face(-42); };
    kart(1440, 540, 0.15, '#ffd2e4', '#ff6aa0', bunny); // leader, 1st
    kart(1180, 420, 0.05, '#d2f4cc', '#3ad0ff', frog);
    // player kart drifting through the corner (with sparks)
    const px = 760, py = 560;
    for (let i = 0; i < 14; i++) { const a = -2.6 + r() * 1.2, d = 70 + r() * 70; const x = px - 80 + Math.cos(a) * d * 0.6, y = py + 60 + Math.sin(a) * d * 0.4; ctx.save(); ctx.shadowColor = '#5ac8ff'; ctx.shadowBlur = 14; fillP(ctx, polyP(star(x, y, 14, 5, 4, r())), i % 3 ? '#8ad8ff' : '#ffffff'); ctx.restore(); }
    for (let i = 0; i < 5; i++) fillP(ctx, ellP(px - 140 - i * 34, py + 70 + i * 16, 22 - i * 3, 16 - i * 2), `rgba(255,255,255,${0.7 - i * 0.12})`);
    kart(px, py, -0.55, '#fff2c4', '#ff9a3a', bear);
    kart(420, 790, -0.7, '#e8dcff', '#a88aff', witch);
    // held bouncy item thrown by the frog? a jelly bomb on the track
    S(ellP(880, 400, 30, 26), '#ff9ad0', 5); fillP(ctx, ellP(870, 390, 10, 7), '#fff');
    // ---------- HUD ----------
    const T = (s, x, y, o) => htext(ctx, s, x, y, Object.assign({ size: 48, weight: 900, fill: '#ffffff', stroke: '#7a5ab0', lw: 12 }, o));
    T('2', 60, 170, { size: 150 }); T('nd', 152, 120, { size: 60 });
    T('LAP 2/3', 60, 240, { size: 44 });
    T('01:12.48', 1860, 90, { size: 52, align: 'right' });
    // item slot
    S(rrP(1700, 130, 160, 160, 40), '#fff6fb', 8);
    S(ellP(1780, 214, 46, 40), '#ff9ad0', 6); fillP(ctx, ellP(1764, 198, 14, 10), '#fff'); fillP(ctx, ellP(1768, 222, 6, 8), '#7a3a6a'); fillP(ctx, ellP(1794, 222, 6, 8), '#7a3a6a');
    S(rrP(1774, 160, 12, 16, 4), '#ffe46a', 3);
    // minimap
    S(rrP(40, 790, 300, 250, 40), 'rgba(255,255,255,0.85)', 6);
    ctx.save(); ctx.translate(40, 790);
    const mm = P(p => { p.moveTo(60, 190); p.bezierCurveTo(30, 90, 120, 50, 160, 70); p.bezierCurveTo(220, 100, 280, 60, 250, 150); p.bezierCurveTo(230, 210, 120, 220, 60, 190); });
    strokeP(ctx, mm, '#c4bcd8', 22); strokeP(ctx, mm, '#ffffff', 4);
    for (const [x, y, c] of [[208, 92, '#ff6aa0'], [176, 76, '#3ad0ff'], [128, 60, '#ff9a3a'], [66, 118, '#a88aff']]) S(ellP(x, y, 12, 12), c, 4);
    ctx.restore();
    // position list
    const names = [['1', 'POPPY', '#ff6aa0'], ['2', 'BRAMBLE', '#ff9a3a'], ['3', 'RIBBIT', '#3ad0ff'], ['4', 'HAZEL', '#a88aff']];
    names.forEach(([n, nm, c], i) => { S(rrP(40, 290 + i * 64, 260, 52, 26), i === 1 ? '#fff2c4' : 'rgba(255,255,255,0.8)', 5); S(ellP(70, 316 + i * 64, 16, 16), c, 4); htext(ctx, n + '  ' + nm, 100, 328 + i * 64, { size: 30, weight: 900, fill: '#5a3a8a' }); });
  }
};
