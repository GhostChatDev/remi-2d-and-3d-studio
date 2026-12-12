// 09 Puzzle-platformer — painterly / watercolor: soft washes, colour bleeding, paper grain; play layer and characters get harder edges + thin ink line.
GENRES['09'] = { posterize: 8,
  draw(ctx) {
    const r = RNG(99);
    const INK = '#4a3a30';
    const C = { paper: '#f3ead6', sky: '#a9c6d4', mist: '#c9d6d2', hill: '#8fb0b4', sage: '#93ad7e', moss: '#6e8f5c', ochre: '#c9a066', rose: '#d99a8c', teal: '#3f6f74', earth: '#9a7452', cream: '#fff6e4' };
    // a watercolour wash: several jittered, blurred, translucent fills + darker pooled edge
    function wash(pts, col, { a = 0.22, j = 10, n = 4, blur = 3, edge = 0.22 } = {}) {
      for (let k = 0; k < n; k++) {
        const q = pts.map(([x, y]) => [x + (r() - 0.5) * j, y + (r() - 0.5) * j]);
        ctx.save(); ctx.filter = `blur(${blur}px)`; ctx.globalAlpha = a; ctx.fillStyle = col; ctx.fill(blobP(q)); ctx.restore();
        if (k === 0 && edge) { ctx.save(); ctx.filter = 'blur(1px)'; ctx.globalAlpha = edge; ctx.strokeStyle = mix(col, '#3a2a40', 0.35); ctx.lineWidth = 3; ctx.stroke(blobP(q)); ctx.restore(); }
      }
    }
    const ring = (cx, cy, rx, ry, n = 14, jit = 0.15) => { const p = []; for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, k = 1 + (r() - 0.5) * jit; p.push([cx + Math.cos(a) * rx * k, cy + Math.sin(a) * ry * k]); } return p; };
    // paper
    ctx.fillStyle = C.paper; ctx.fillRect(0, 0, W, H);
    // sky washes (bleeding toward warm at the horizon)
    ctx.save(); ctx.filter = 'blur(30px)';
    vgradFill(ctx, -50, -50, W + 100, 700, [rgba(C.sky, 0.85), rgba(C.mist, 0.6), rgba(C.rose, 0.35)]);
    ctx.restore();
    for (let i = 0; i < 6; i++) wash(ring(200 + i * 320, 140 + r() * 80, 180, 50, 12, 0.4), '#ffffff', { a: 0.25, j: 30, blur: 10, edge: 0 });
    // far hills + windmill
    wash([[-60, 560], [200, 420], [480, 470], [760, 380], [1100, 450], [1400, 360], [1700, 430], [1990, 400], [1990, 700], [-60, 700]], C.hill, { a: 0.3, j: 16, blur: 4 });
    const wx = 770, wy = 500;
    ctx.save(); ctx.globalAlpha = 0.55; wash([[wx - 22, wy], [wx - 14, wy - 90], [wx + 14, wy - 90], [wx + 22, wy]], C.cream, { a: 0.5, j: 3, n: 2, blur: 1 });
    ctx.strokeStyle = INK; ctx.lineWidth = 2; ctx.globalAlpha = 0.5; for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + 0.4; ctx.beginPath(); ctx.moveTo(wx, wy - 86); ctx.lineTo(wx + Math.cos(a) * 80, wy - 86 + Math.sin(a) * 80); ctx.stroke(); } ctx.restore();
    // mid: soft rounded tree line
    for (let i = 0; i < 14; i++) { const x = i * 150 - 40 + r() * 40, y = 560 + r() * 40; wash(ring(x, y, 110 + r() * 40, 90 + r() * 40, 12, 0.3), i % 3 ? C.sage : C.moss, { a: 0.2, j: 18, blur: 4 }); }
    wash([[-60, 600], [1990, 590], [1990, 760], [-60, 760]], C.sage, { a: 0.3, j: 20, blur: 6 });
    // near: big soft trunks
    for (const x of [260, 1660]) { wash([[x - 40, 760], [x - 30, 200], [x + 40, 200], [x + 50, 760]], C.earth, { a: 0.25, j: 10, blur: 3 }); wash(ring(x, 200, 220, 160, 14, 0.35), C.moss, { a: 0.22, j: 26, blur: 5 }); }
    // light shafts from top-left
    ctx.save(); ctx.globalAlpha = 0.18; ctx.filter = 'blur(16px)'; ctx.fillStyle = '#fff8dc';
    for (const x of [300, 700, 1100]) { ctx.beginPath(); ctx.moveTo(x, -20); ctx.lineTo(x + 120, -20); ctx.lineTo(x + 520, 900); ctx.lineTo(x + 340, 900); ctx.fill(); }
    ctx.restore();
    // ---------- play layer: harder edges, ink line ----------
    const inked = (path, col, shade, lw = 3) => { cel(ctx, path, col, shade, null, 0, 0, -10, -10); ctx.save(); ctx.globalAlpha = 0.85; strokeP(ctx, path, INK, lw); ctx.restore(); };
    function ground(x0, x1, y) {
      const top = []; for (let x = x0; x <= x1; x += 40) top.push([x, y + Math.sin(x * 0.05) * 3]);
      const path = polyP([...top, [x1, 1100], [x0, 1100]]);
      inked(path, C.earth, mix(C.earth, '#4a3040', 0.3));
      // grass cap
      const g = []; for (let x = x0; x <= x1; x += 20) g.push([x, y - 6 + Math.sin(x * 0.3) * 4]); for (let x = x1; x >= x0; x -= 40) g.push([x, y + 18]);
      inked(polyP(g), C.moss, mix(C.moss, '#2a4040', 0.3), 2.5);
      for (let i = 0; i < 5; i++) wash(ring(x0 + r() * (x1 - x0), y + 120 + r() * 160, 160, 60, 10, 0.4), i % 2 ? C.ochre : '#7a5a44', { a: 0.18, j: 20, n: 2, blur: 6, edge: 0 });
      // painted stones in the soil
      for (let i = 0; i < 6; i++) wash(ring(x0 + 40 + r() * (x1 - x0 - 80), y + 80 + r() * 160, 26, 16, 8, 0.3), C.hill, { a: 0.35, j: 4, n: 2, blur: 1, edge: 0.3 });
    }
    ground(-20, 1180, 820); ground(1260, 1940, 690);
    // step block between levels
    inked(rrP(1180, 760, 80, 340, 6), C.earth, mix(C.earth, '#4a3040', 0.3));
    // gate (wooden portcullis), raised because the plate is held
    inked(rrP(1196, 380, 18, 310, 4), C.earth, null); inked(rrP(1292, 380, 18, 310, 4), C.earth, null);
    inked(rrP(1180, 360, 146, 30, 6), C.teal, mix(C.teal, '#1a2a3a', 0.4));
    for (let x = 1216; x < 1296; x += 22) inked(rrP(x, 390, 12, 170, 3), C.ochre, mix(C.ochre, '#5a3a2a', 0.3), 2);
    inked(rrP(1210, 470, 90, 12, 3), C.ochre, null, 2);
    // pressure plate (held by the echo)
    inked(rrP(820, 806, 150, 18, 6), C.teal, mix(C.teal, '#1a2a3a', 0.4));
    // linked dots plate -> gate (shows the rule)
    for (let i = 0; i < 12; i++) { const t = i / 11, x = 970 + t * 240, y = 800 - Math.sin(t * Math.PI) * 160 - t * 230; ctx.save(); ctx.globalAlpha = 0.85; fillP(ctx, ellP(x, y, 6, 6), '#e8c35a'); ctx.restore(); }
    // pushable crate
    inked(rrP(500, 700, 120, 120, 8), C.ochre, mix(C.ochre, '#5a3a2a', 0.35));
    strokeP(ctx, P(p => { p.moveTo(510, 710); p.lineTo(610, 810); p.moveTo(610, 710); p.lineTo(510, 810); }), INK, 2.5);
    // exit: round door in the hill on the right
    inked(ellP(1760, 600, 90, 100), C.rose, mix(C.rose, '#6a3a4a', 0.3));
    inked(P(p => { p.moveTo(1690, 690); p.lineTo(1690, 600); p.arc(1760, 600, 70, Math.PI, 0); p.lineTo(1830, 690); p.closePath(); }), C.teal, mix(C.teal, '#1a2a3a', 0.4));
    fillP(ctx, ellP(1810, 640, 7, 7), '#e8c35a');
    // collectible: a paper star on the high ledge
    ctx.save(); ctx.shadowColor = '#ffe8a0'; ctx.shadowBlur = 30; inked(polyP(star(1450, 560, 34, 15)), '#f3d27a', '#e0a850', 2.5); ctx.restore();
    // ---------- characters ----------
    function traveler(x, y, ghost) {
      ctx.save(); if (ghost) ctx.globalAlpha = 0.5;
      const body = ghost ? '#8fc4e0' : '#e07a52', dark = ghost ? '#5a8ab0' : '#b0553a', skin = ghost ? '#b8dcef' : '#f6dcc0', hair = ghost ? '#7ab0d0' : '#c86a3a';
      const ln = ghost ? '#3a6a90' : INK;
      const I = (p, c, sh) => { cel(ctx, p, c, sh, null, 0, 0, -6, -6); strokeP(ctx, p, ln, 2.5); };
      fillP(ctx, ellP(x + 6, y + 2, 44, 8), 'rgba(60,40,50,0.18)');
      I(rrP(x - 18, y - 46, 14, 46, 6), '#5a4a5a', null); I(rrP(x + 4, y - 46, 14, 46, 6), '#5a4a5a', null);
      // cloak
      I(blobP([[x - 28, y - 120], [x + 28, y - 120], [x + 40, y - 40], [x - 40, y - 40]]), body, dark);
      // satchel
      I(rrP(x - 44, y - 92, 28, 30, 6), ghost ? '#a0d0ea' : C.ochre, null);
      // head + ears
      I(polyP([[x - 34, y - 160], [x - 30, y - 200], [x - 10, y - 172]]), hair, null);
      I(polyP([[x + 34, y - 160], [x + 30, y - 200], [x + 10, y - 172]]), hair, null);
      I(ellP(x, y - 148, 36, 34), skin, mix(skin, '#c08070', 0.3));
      I(P(p => { p.moveTo(x - 36, y - 150); p.quadraticCurveTo(x - 30, y - 190, x, y - 184); p.quadraticCurveTo(x + 32, y - 190, x + 36, y - 150); p.quadraticCurveTo(x + 10, y - 166, x - 36, y - 150); }), hair, null);
      fillP(ctx, ellP(x + 8, y - 146, 4, 6), ln); fillP(ctx, ellP(x + 24, y - 146, 4, 6), ln);
      fillP(ctx, ellP(x + 2, y - 132, 7, 4), 'rgba(220,120,110,0.45)');
      ctx.restore();
      if (ghost) { ctx.save(); ctx.setLineDash([8, 8]); ctx.strokeStyle = '#5a8ab0'; ctx.lineWidth = 3; ctx.stroke(ellP(x, y - 100, 70, 120)); ctx.restore(); }
    }
    traveler(895, 806, true);
    traveler(1060, 820, false);
    // ---------- foreground ferns (soft, blurred) ----------
    ctx.save(); ctx.filter = 'blur(5px)';
    for (const [bx, dir] of [[40, 1], [1880, -1]]) for (let i = 0; i < 7; i++) { const a = -Math.PI / 2 + dir * (0.2 + i * 0.18); ctx.strokeStyle = rgba('#3f5a3a', 0.7); ctx.lineWidth = 18; ctx.lineCap = 'round'; ctx.beginPath(); ctx.moveTo(bx, 1100); ctx.quadraticCurveTo(bx + Math.cos(a) * 120, 1100 + Math.sin(a) * 200, bx + Math.cos(a) * 260, 1100 + Math.sin(a) * 260); ctx.stroke(); }
    ctx.restore();
    // ---------- paper grain over everything ----------
    overlayGrain(ctx, 9, 0.10, 'multiply', 192, 108);
    overlayGrain(ctx, 19, 0.05, 'overlay', 96, 54);
    // ---------- HUD (ink on paper, minimal) ----------
    htext(ctx, 'II · 4', 70, 100, { size: 52, font: 'DejaVu Serif', weight: 400, italic: true, fill: INK });
    htext(ctx, 'The Echo Gate', 70, 146, { size: 28, font: 'DejaVu Serif', weight: 400, italic: true, fill: rgba(INK, 0.75) });
    // echo charges + undo / reset hints
    for (let i = 0; i < 3; i++) { ctx.save(); ctx.globalAlpha = i < 2 ? 0.9 : 0.3; fillP(ctx, ellP(1600 + i * 44, 86, 14, 14), '#8fc4e0'); strokeP(ctx, ellP(1600 + i * 44, 86, 14, 14), '#3a6a90', 2.5); ctx.restore(); }
    strokeP(ctx, P(p => { p.arc(1780, 86, 20, 0.6, Math.PI * 2 - 0.2); }), INK, 4); fillP(ctx, polyP([[1796, 60], [1806, 78], [1786, 80]]), INK);
    htext(ctx, 'undo  ·  reset', 1840, 146, { size: 24, font: 'DejaVu Serif', weight: 400, italic: true, fill: rgba(INK, 0.75), align: 'right' });
  }
};
