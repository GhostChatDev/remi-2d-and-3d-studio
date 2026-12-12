// 07 Endless runner — silhouette: near-black play layer (#0a0a0f) on a sunset gradient, far layers fade into the sky, thin rim light toward the sun (top-left).
GENRES['07'] = {
  draw(ctx) {
    const r = RNG(77), K = '#0a0a0f', RIM = '#ffb070';
    const sil = (path, rim = RIM, d = 4) => cel(ctx, path, K, rim, null, 0, 0, d, d);
    // sky
    vgradFill(ctx, 0, 0, W, H, [[0, '#2a1450'], [0.35, '#8a2a6a'], [0.6, '#ff6a4a'], [0.78, '#ffb85a'], [1, '#ffe0a0']]);
    // sun upper-left (the one light)
    const sg = ctx.createRadialGradient(430, 470, 40, 430, 470, 420); sg.addColorStop(0, 'rgba(255,240,200,0.9)'); sg.addColorStop(0.25, 'rgba(255,200,120,0.5)'); sg.addColorStop(1, 'rgba(255,160,90,0)');
    ctx.fillStyle = sg; ctx.fillRect(0, 0, 1000, 1000);
    fillP(ctx, ellP(430, 470, 110, 110), '#fff3d0');
    // clouds (soft bands)
    ctx.fillStyle = 'rgba(255,190,150,0.35)'; for (const [x, y, w] of [[900, 300, 500], [1300, 380, 420], [200, 250, 380]]) { ctx.beginPath(); ctx.roundRect(x, y, w, 16, 8); ctx.fill(); ctx.beginPath(); ctx.roundRect(x + 60, y + 24, w * 0.7, 10, 5); ctx.fill(); }
    // far skyline (palest, fades into the sky)
    function skyline(y0, hmin, hmax, wmin, wmax, col, seed, spires) {
      const rr = RNG(seed); ctx.fillStyle = col; ctx.beginPath(); ctx.moveTo(0, H);
      let x = 0; while (x < W + 50) { const w = wmin + rr() * (wmax - wmin), h = hmin + rr() * (hmax - hmin); ctx.lineTo(x, y0 - h); if (spires && rr() < 0.25) { ctx.lineTo(x + w / 2 - 4, y0 - h); ctx.lineTo(x + w / 2, y0 - h - 60); ctx.lineTo(x + w / 2 + 4, y0 - h); } ctx.lineTo(x + w, y0 - h); x += w; }
      ctx.lineTo(W, H); ctx.fill();
    }
    skyline(760, 60, 220, 50, 120, '#d07a7a', 1, true);
    skyline(800, 40, 180, 70, 150, '#9a4a6a', 2, true);
    skyline(860, 20, 160, 90, 180, '#5a2a52', 3, false);
    // birds
    ctx.strokeStyle = '#3a1a3a'; ctx.lineWidth = 4; ctx.lineCap = 'round';
    for (let i = 0; i < 9; i++) { const x = 1100 + r() * 500, y = 160 + r() * 200, s = 10 + r() * 10; ctx.beginPath(); ctx.moveTo(x - s, y - s * 0.5); ctx.quadraticCurveTo(x - s * 0.4, y - s * 0.6, x, y); ctx.quadraticCurveTo(x + s * 0.4, y - s * 0.6, x + s, y - s * 0.5); ctx.stroke(); }
    // near background: water tower + crane (dark purple, low detail)
    ctx.fillStyle = '#2a1230';
    ctx.fillRect(1500, 520, 14, 400); ctx.fillRect(1500, 520, 380, 14); ctx.fillRect(1840, 534, 4, 120); ctx.fillRect(1820, 650, 44, 30);
    for (let x = 1514; x < 1880; x += 30) { ctx.beginPath(); ctx.moveTo(x, 520); ctx.lineTo(x + 15, 534); ctx.lineTo(x + 30, 520); ctx.lineWidth = 3; ctx.strokeStyle = '#2a1230'; ctx.stroke(); }
    ctx.beginPath(); ctx.roundRect(160, 600, 150, 120, 20); ctx.fill(); ctx.fillRect(170, 720, 10, 160); ctx.fillRect(290, 720, 10, 160); ctx.beginPath(); ctx.moveTo(150, 600); ctx.lineTo(235, 550); ctx.lineTo(320, 600); ctx.fill();
    // ---------- play layer: rooftops ----------
    // roof A (left), gap, roof B (right) with obstacles
    sil(polyP([[-20, 820], [700, 820], [700, 1100], [-20, 1100]]));
    sil(polyP([[980, 860], [1940, 860], [1940, 1100], [980, 1100]]));
    // roof details: vents, antenna, ledges
    sil(rrP(120, 760, 90, 60, 4)); sil(rrP(100, 748, 130, 16, 4));
    sil(polyP([[460, 820], [460, 640], [466, 640], [466, 820]]), RIM, 3); sil(polyP([[430, 690], [500, 690], [500, 696], [430, 696]]), RIM, 3);
    sil(rrP(1650, 780, 160, 80, 4)); sil(polyP([[1670, 780], [1730, 730], [1790, 780]]));
    sil(rrP(690, 812, 20, 14, 2)); sil(rrP(970, 852, 20, 14, 2));
    // hazard on roof B: a row of glowing-tipped spikes (shape + glow = danger)
    for (let i = 0; i < 6; i++) {
      const x = 1240 + i * 34;
      sil(polyP([[x, 860], [x + 16, 800], [x + 32, 860]]), RIM, 3);
      ctx.save(); ctx.shadowColor = '#ff3a3a'; ctx.shadowBlur = 16; fillP(ctx, ellP(x + 16, 806, 4, 4), '#ff5a4a'); ctx.restore();
    }
    // hanging sign bar to slide under
    sil(polyP([[1500, 600], [1506, 600], [1506, 740], [1500, 740]]), RIM, 2); sil(polyP([[1600, 600], [1606, 600], [1606, 740], [1600, 740]]), RIM, 2);
    sil(rrP(1480, 730, 150, 40, 4));
    // ---------- glowing orbs (the collectibles) along the jump arc ----------
    for (let i = 0; i < 9; i++) {
      const t = i / 8, x = 640 + t * 520, y = 700 - Math.sin(t * Math.PI) * 230;
      ctx.save(); ctx.shadowColor = '#fff2a0'; ctx.shadowBlur = 24; fillP(ctx, ellP(x, y, 14, 14), '#fff4c0'); ctx.restore();
      fillP(ctx, ellP(x, y, 7, 7), '#ffffff');
    }
    // ---------- hero mid-jump over the gap ----------
    const hx = 860, hy = 450;
    silGroup(ctx, g => { const f = p => g.fill(p);
    g.save(); g.translate(hx, hy); g.rotate(0.12);
    // scarf streaming back
    f(blobP([[-10, -96], [-90, -110], [-170, -86], [-230, -110], [-190, -70], [-110, -76], [-20, -80]]));
    // back leg tucked, front leg stretched forward
    f(capP(-14, 20, -70, 60, 16, 13)); f(capP(-70, 60, -110, 30, 13, 11)); f(ellP(-118, 28, 20, 10, -0.5));
    f(capP(14, 20, 70, 50, 16, 13)); f(capP(70, 50, 120, 70, 13, 11)); f(ellP(132, 70, 22, 10, 0.2));
    // torso
    f(blobP([[-30, -80], [30, -84], [42, -20], [30, 30], [-28, 30], [-40, -20]]));
    // arms: one forward, one back
    f(capP(24, -60, 80, -100, 12, 10)); f(capP(80, -100, 120, -130, 10, 9));
    f(capP(-24, -60, -80, -20, 12, 10)); f(capP(-80, -20, -120, -4, 10, 9));
    // head with a pointed hood
    f(ellP(6, -122, 38, 40)); f(polyP([[-20, -150], [-60, -180], [-30, -130]]));
    g.restore();
    }, K, RIM, 4);
    // glowing eye (the only detail)
    ctx.save(); ctx.shadowColor = '#9affff'; ctx.shadowBlur = 18; fillP(ctx, ellP(hx + 40, hy - 120, 7, 5), '#c8ffff'); ctx.restore();
    // speed streaks
    ctx.strokeStyle = 'rgba(255,230,190,0.55)'; ctx.lineWidth = 3; for (const [y, l] of [[380, 160], [440, 220], [510, 140], [560, 200]]) { ctx.beginPath(); ctx.moveTo(620 - l, y); ctx.lineTo(620, y); ctx.stroke(); }
    // ---------- foreground: power lines (dark, blurry) ----------
    ctx.save(); ctx.filter = 'blur(3px)'; ctx.strokeStyle = K; ctx.lineWidth = 8;
    ctx.beginPath(); ctx.moveTo(-20, 80); ctx.quadraticCurveTo(700, 210, 1940, 60); ctx.stroke();
    ctx.lineWidth = 5; ctx.beginPath(); ctx.moveTo(-20, 120); ctx.quadraticCurveTo(800, 250, 1940, 110); ctx.stroke();
    ctx.restore();
    // ---------- HUD (minimal, white) ----------
    const T = (s, x, y, o) => htext(ctx, s, x, y, Object.assign({ size: 54, weight: 800, fill: '#fff8f0' }, o));
    T('1 284 m', 60, 100); T('BEST 2 030 m', 60, 150, { size: 26, weight: 600, fill: 'rgba(255,248,240,0.75)' });
    ctx.save(); ctx.shadowColor = '#fff2a0'; ctx.shadowBlur = 16; fillP(ctx, ellP(1640, 82, 18, 18), '#fff4c0'); ctx.restore();
    T('362', 1672, 100, { size: 48 });
    // pause button
    ctx.fillStyle = 'rgba(255,248,240,0.9)'; ctx.fillRect(1820, 60, 12, 44); ctx.fillRect(1844, 60, 12, 44);
    T('x3', 60, 220, { size: 36, fill: '#ffe08a' });
  }
};
