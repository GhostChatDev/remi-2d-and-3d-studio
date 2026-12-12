// Style 04 — Hand-drawn cartoon (HD). 1920x1080, even 5 px navy ink lines on characters, flat colours + one cel shadow
// tone (darker, a little bluer), light from the moon top-left. The world is softer and has no outlines; the tower gets
// thinner, lighter lines. Same scene as every style picture.
GENRES['04'] = {
  draw(ctx) {
    const r = RNG(404), L = '#22203a', LW = 5;
    const C = (p, f, s, lw = LW, line = L) => cel(ctx, p, f, s, line, lw, 0, -12, -12);
    const GP = [[0, 0.84], [0.15, 0.80], [0.40, 0.755], [0.58, 0.745], [0.78, 0.725], [0.92, 0.75], [1.0, 0.78]];
    const gyN = u => { for (let i = 0; i < GP.length - 1; i++) { const [a, ya] = GP[i], [b, yb] = GP[i + 1]; if (u <= b) { const t = (u - a) / (b - a); return ya + (yb - ya) * (1 - Math.cos(t * Math.PI)) / 2; } } return GP[GP.length - 1][1]; };
    const gy = x => gyN(x / W) * H;
    const PAL = { sky0: '#2c2a5e', sky1: '#5a3f80', sky2: '#b0608a', sky3: '#f0a088', far: '#8a6a9e', mid: '#6a5288', near: '#4e4276', grass: '#3f7a62', grassS: '#2f5e52', grassL: '#5e9a6c', stone: '#9a94b0', stoneS: '#716c90', cloak: '#3a78b0', cloakS: '#2a5688', scarf: '#f07a3a', scarfS: '#c85a30', skin: '#ffd2b0', skinS: '#e8a890', boot: '#7a4a3a', bootS: '#5a3430', fox: '#f08a3a', foxS: '#c8622e', cream: '#fff4e4', creamS: '#e0d0c8', lamp: '#ffd860', brass: '#d0963a', brassS: '#a06a2a', moon: '#fff4d8' };
    // ---------- sky ----------
    vgradFill(ctx, 0, 0, W, H, [[0, PAL.sky0], [0.35, PAL.sky1], [0.6, PAL.sky2], [0.72, PAL.sky3], [1, PAL.sky3]]);
    // stars: little 4-point twinkles
    for (let i = 0; i < 46; i++) { const x = r() * W, y = r() * 430, s = 2 + r() * 5; ctx.fillStyle = rgba('#fff4d8', 0.55 + r() * 0.45); ctx.fill(polyP(star(x, y, s * 1.6, s * 0.4, 4, 0))); }
    // moon with flat halo rings
    const mx = 0.14 * W, my = 0.18 * H;
    for (const [rr, a] of [[150, 0.06], [115, 0.08], [88, 0.1]]) fillP(ctx, ellP(mx, my, rr, rr), rgba('#fff4d8', a));
    fillP(ctx, ellP(mx, my, 66, 66), PAL.moon);
    ctx.save(); ctx.clip(ellP(mx, my, 66, 66)); fillP(ctx, ellP(mx + 20, my + 16, 66, 66), '#f0dcc0'); fillP(ctx, ellP(mx - 6, my - 6, 66, 66), PAL.moon); ctx.restore();
    for (const [dx, dy, cr] of [[18, 14, 12], [-22, 20, 8], [10, -26, 7], [-18, -10, 5]]) fillP(ctx, ellP(mx + dx, my + dy, cr, cr * 0.9), '#ecd8bc');
    // ---------- distant hills (soft, no lines; lighter = further) ----------
    const band = (base, a1, f1, p1, a2, f2, col) => { const pts = [[0, H]]; for (let x = 0; x <= W; x += 20) pts.push([x, (base + a1 * Math.sin(x / W * f1 + p1) + a2 * Math.sin(x / W * f2)) * H]); pts.push([W, H]); fillP(ctx, blobP(pts, false), col); ctx.fillStyle = col; ctx.fillRect(0, (base + 0.06) * H, W, H); };
    band(0.60, 0.035, 7, 1, 0.015, 19, PAL.far);
    // soft round trees on the middle layer
    for (let i = 0; i < 18; i++) { const x = r() * W, y = (0.665 + 0.035 * Math.sin(x / W * 5 + 2.5)) * H; fillP(ctx, ellP(x, y - 24, 26 + r() * 14, 36 + r() * 14), PAL.mid); }
    band(0.665, 0.035, 5, 2.5, 0.012, 23, PAL.mid);
    band(0.715, 0.03, 4, 0.5, 0.01, 17, PAL.near);
    // ---------- main hill ----------
    const hillPts = []; for (let x = -20; x <= W + 20; x += 20) hillPts.push([x, gy(x)]);
    const hill = P(p => { p.moveTo(-20, H + 10); for (const [x, y] of hillPts) p.lineTo(x, y); p.lineTo(W + 20, H + 10); p.closePath(); });
    fillP(ctx, hill, PAL.grass);
    // a lighter rim along the crest (moon light) and darker grass patches
    ctx.save(); ctx.clip(hill);
    strokeP(ctx, P(p => { hillPts.forEach(([x, y], i) => i ? p.lineTo(x, y + 6) : p.moveTo(x, y + 6)); }), PAL.grassL, 14);
    for (let i = 0; i < 16; i++) { const x = r() * W, y = gy(x) + 70 + r() * 260; fillP(ctx, ellP(x, y, 50 + r() * 70, 9 + r() * 6), mix(PAL.grass, PAL.grassS, 0.45)); }
    ctx.restore();
    // grass tufts (flat, no line)
    const tuft = (x, y, s, col) => fillP(ctx, P(p => { p.moveTo(x - 14 * s, y); p.quadraticCurveTo(x - 10 * s, y - 16 * s, x - 14 * s, y - 26 * s); p.quadraticCurveTo(x - 2 * s, y - 14 * s, x, y - 32 * s); p.quadraticCurveTo(x + 4 * s, y - 14 * s, x + 16 * s, y - 24 * s); p.quadraticCurveTo(x + 10 * s, y - 10 * s, x + 14 * s, y); p.closePath(); }), col);
    for (let i = 0; i < 40; i++) { const x = r() * W; tuft(x, gy(x) + 4, 0.6 + r() * 0.5, PAL.grassL); }
    for (let i = 0; i < 24; i++) { const x = r() * W, y = gy(x) + 80 + r() * 200; tuft(x, y, 0.7 + r() * 0.6, PAL.grassS); }
    // little flowers
    for (let i = 0; i < 30; i++) { const x = r() * W, y = gy(x) + 20 + r() * 220; const c = ['#ffd2a0', '#fff4e4', '#f0a0b0'][i % 3]; for (let k = 0; k < 5; k++) { const a = k * 1.256; fillP(ctx, ellP(x + Math.cos(a) * 6, y + Math.sin(a) * 6, 5, 5), c); } fillP(ctx, ellP(x, y, 4, 4), '#f0b040'); }
    // ---------- ruined tower (thinner, lighter lines: it is near background) ----------
    const TL = '#4a4470', TLW = 3;
    const tx = 0.78 * W - 95, tw = 190, tb = gy(0.78 * W) + 14, tt = 0.21 * H;
    const towerP = polyP([[tx - 6, tb], [tx + 4, tt + 30], [tx + 4, tt], [tx + 42, tt], [tx + 42, tt - 26], [tx + 76, tt - 26], [tx + 80, tt + 22], [tx + 104, tt + 52], [tx + 122, tt + 20], [tx + 150, tt + 80], [tx + 168, tt + 64], [tx + tw - 4, tt + 120], [tx + tw + 6, tb]]);
    C(towerP, PAL.stone, PAL.stoneS, TLW, TL);
    ctx.save(); ctx.clip(towerP);
    // shade the right side flat, then brick courses as rounded shapes
    fillP(ctx, polyP([[tx + 130, tt - 40], [tx + tw + 20, tt - 40], [tx + tw + 20, tb + 10], [tx + 140, tb + 10]]), PAL.stoneS);
    for (let row = 0, y = tt - 30; y < tb; row++, y += 46) for (let x = tx - (row & 1 ? 40 : 0); x < tx + tw; x += 80) {
      strokeP(ctx, rrP(x + 6, y + 6, 68, 34, 10), TL, 3);
      if (r() < 0.25) fillP(ctx, rrP(x + 14, y + 12, 26, 8, 4), '#b4aec8');
    }
    ctx.restore();
    strokeP(ctx, towerP, TL, TLW);
    // arched window + door (dark), crack, ivy
    const win = P(p => { p.moveTo(tx + 70, tt + 220); p.lineTo(tx + 70, tt + 160); p.arc(tx + 95, tt + 160, 25, Math.PI, 0); p.lineTo(tx + 120, tt + 220); p.closePath(); });
    C(win, '#2a2648', null, TLW, TL);
    const door = P(p => { p.moveTo(tx + 62, tb); p.lineTo(tx + 62, tb - 120); p.arc(tx + 95, tb - 120, 33, Math.PI, 0); p.lineTo(tx + 128, tb); p.closePath(); });
    C(door, '#2a2648', null, TLW, TL);
    strokeP(ctx, P(p => { p.moveTo(tx + 150, tt + 260); p.lineTo(tx + 136, tt + 300); p.lineTo(tx + 150, tt + 330); p.lineTo(tx + 138, tt + 370); }), TL, 4);
    for (let i = 0; i < 26; i++) { const y = tt + 150 + r() * (tb - tt - 170), x = tx + tw - 6 - r() * 40; fillP(ctx, ellP(x, y, 12, 8, r() * 3), i % 2 ? PAL.grass : PAL.grassL); }
    strokeP(ctx, P(p => { p.moveTo(tx + tw - 10, tt + 140); p.bezierCurveTo(tx + tw - 40, tt + 260, tx + tw, tt + 380, tx + tw - 30, tb); }), PAL.grassS, 5);
    // rubble
    for (const [x, y, s] of [[tx - 50, tb - 4, 1], [tx - 100, tb + 12, 0.7], [tx + tw + 50, tb + 2, 0.9], [tx + tw + 100, tb + 18, 0.6]]) C(blobP([[x - 30 * s, y + 12 * s], [x - 26 * s, y - 14 * s], [x + 4 * s, y - 22 * s], [x + 30 * s, y - 6 * s], [x + 28 * s, y + 14 * s]]), PAL.stone, PAL.stoneS, TLW, TL);
    // tumbled block on the slope
    const bx = 0.65 * W, by = gy(0.65 * W) + 8; ctx.save(); ctx.translate(bx, by); ctx.rotate(-0.12); C(rrP(-40, -54, 80, 56, 10), PAL.stone, PAL.stoneS, TLW, TL); ctx.restore();
    // ---------- lantern light pool on the ground (soft, under the actors) ----------
    const x0 = 0.40 * W, y0 = gy(0.40 * W), s = 10;
    const lx = x0 + 9.8 * s, ly = y0 - 11.4 * s;
    ctx.save(); ctx.globalCompositeOperation = 'screen';
    let g = ctx.createRadialGradient(lx, y0, 10, lx, y0, 340); g.addColorStop(0, 'rgba(255,200,110,0.45)'); g.addColorStop(1, 'rgba(255,200,110,0)');
    ctx.fillStyle = g; ctx.beginPath(); ctx.ellipse(lx, y0, 340, 90, 0, 0, 7); ctx.fill();
    g = ctx.createRadialGradient(lx, ly, 10, lx, ly, 260); g.addColorStop(0, 'rgba(255,214,120,0.55)'); g.addColorStop(0.4, 'rgba(255,190,110,0.18)'); g.addColorStop(1, 'rgba(255,190,110,0)');
    ctx.fillStyle = g; ctx.fillRect(lx - 260, ly - 260, 520, 520);
    ctx.restore();
    fillP(ctx, ellP(x0 + 5, y0 + 2, 120, 16), 'rgba(30,30,60,0.28)');
    // ---------- wanderer ----------
    const U = (x, y) => [x0 + x * s, y0 + y * s];
    const B = pts => blobP(pts.map(([x, y]) => U(x, y)));
    const Pl = pts => polyP(pts.map(([x, y]) => U(x, y)));
    // back leg + boot
    C(capP(...U(-1.5, -11), ...U(-4.6, -2.2), 1.3 * s), PAL.cloakS, null);
    C(B([[-7.4, -0.2], [-7, -2.8], [-3.4, -3], [-2.6, -0.4]]), PAL.bootS, null);
    // satchel strap (behind body)
    strokeP(ctx, P(p => { p.moveTo(...U(3, -22)); p.lineTo(...U(-5, -14)); }), L, 13); strokeP(ctx, P(p => { p.moveTo(...U(3, -22)); p.lineTo(...U(-5, -14)); }), PAL.boot, 7);
    // front leg + boot
    C(capP(...U(1, -11), ...U(4, -2.4), 1.35 * s), PAL.cloak, PAL.cloakS);
    C(B([[2, -0.2], [2.2, -3], [5.4, -3.2], [7.6, -1.6], [7.4, 0]]), PAL.boot, PAL.bootS);
    // satchel
    C(rrP(...U(-8.2, -16), 4.2 * s, 4.4 * s, 10), PAL.boot, PAL.bootS);
    C(rrP(...U(-8.2, -16), 4.2 * s, 1.6 * s, 8), '#946050', null);
    // cloak with the hem flaring back
    C(B([[-3.6, -23.4], [3.6, -23.4], [5.4, -15], [6.4, -8.6], [1, -7.6], [-5, -8], [-10.8, -9.2], [-7.4, -14], [-5.2, -20]]), PAL.cloak, PAL.cloakS);
    strokeP(ctx, P(p => { p.moveTo(...U(0.4, -19)); p.quadraticCurveTo(...U(1.6, -13), ...U(1.8, -8.2)); }), L, 4);
    strokeP(ctx, P(p => { p.moveTo(...U(-3.6, -16)); p.quadraticCurveTo(...U(-5, -12), ...U(-6.4, -8.6)); }), L, 4);
    // scarf + tail in the wind
    C(B([[-2, -23.6], [-7, -24], [-11.6, -22.6], [-9.6, -21], [-6, -21.6], [-2.4, -20.8]]), PAL.scarf, PAL.scarfS);
    C(rrP(...U(-2.8, -24.2), 8.2 * s, 3 * s, 14), PAL.scarf, PAL.scarfS);
    // hood (big round head) with a soft pointed tip trailing back
    C(B([[-2.6, -31], [-7.6, -34], [-12.4, -35], [-9.6, -31.4], [-4.6, -26.6]]), PAL.cloak, PAL.cloakS);
    C(ellP(...U(1, -27.4), 6.2 * s, 5.9 * s), PAL.cloak, PAL.cloakS);
    // face opening
    C(ellP(...U(3.8, -26.8), 3.2 * s, 3.4 * s), PAL.skin, PAL.skinS, 4);
    fillP(ctx, ellP(...U(5, -27.6), 0.55 * s, 0.75 * s), L);
    fillP(ctx, ellP(...U(5.25, -27.95), 0.18 * s, 0.22 * s), '#fff');
    fillP(ctx, ellP(...U(4.4, -25.4), 0.8 * s, 0.45 * s), '#f4a0a0');
    strokeP(ctx, P(p => { p.moveTo(...U(5.2, -24.6)); p.quadraticCurveTo(...U(5.9, -24.1), ...U(6.4, -24.8)); }), L, 3.5);
    // hood brim highlight
    strokeP(ctx, P(p => { p.moveTo(...U(-2.6, -31)); p.quadraticCurveTo(...U(0, -33.2), ...U(3.4, -32.6)); }), '#6aa8d8', 5);
    // arm reaching forward, hand, lantern
    C(capP(...U(2.4, -20.8), ...U(8.4, -16.6), 1.55 * s, 1.35 * s), PAL.cloak, PAL.cloakS);
    strokeP(ctx, P(p => { p.moveTo(...U(9.8, -15.6)); p.lineTo(...U(9.8, -14.2)); }), L, 4);
    // lantern: cap, glass, flame, base, bars
    const glass = rrP(...U(7.7, -13.8), 4.2 * s, 4.8 * s, 8);
    fillP(ctx, glass, PAL.lamp); fillP(ctx, ellP(...U(9.8, -11.2), 1.4 * s, 1.9 * s), '#fff6c8');
    fillP(ctx, P(p => { const [a, b] = U(9.8, -12.8); p.moveTo(a, b); p.quadraticCurveTo(a + 10, b + 14, a, b + 22); p.quadraticCurveTo(a - 10, b + 14, a, b); }), '#ff9a3a');
    strokeP(ctx, glass, L, 4);
    strokeP(ctx, P(p => { p.moveTo(...U(9.8, -13.8)); p.lineTo(...U(9.8, -9)); }), PAL.brassS, 3);
    C(Pl([[7.2, -13.6], [12.4, -13.6], [11.6, -14.8], [8, -14.8]]), PAL.brass, PAL.brassS, 4);
    C(rrP(...U(7.1, -9.3), 5.4 * s, 1.2 * s, 5), PAL.brass, PAL.brassS, 4);
    strokeP(ctx, P(p => { const [a, b] = U(9.8, -14.8); p.arc(a, b, 12, Math.PI, 0); }), L, 4);
    C(ellP(...U(9.3, -16.1), 1.45 * s, 1.3 * s), PAL.skin, PAL.skinS, 4);
    // ---------- fox (in front, trotting) ----------
    const fx = 0.555 * W, fy = gy(0.555 * W), fs = 9;
    const F = (x, y) => [fx + x * fs, fy + y * fs];
    const FB = pts => blobP(pts.map(([x, y]) => F(x, y)));
    fillP(ctx, ellP(fx, fy + 2, 90, 12), 'rgba(30,30,60,0.28)');
    for (const [lx2, d] of [[-5, -0.4], [2, -0.4]]) C(capP(...F(lx2, -4), ...F(lx2 + d, -0.6), 0.75 * fs), PAL.foxS, null, 4);
    C(FB([[-5, -7.4], [-9, -12], [-12.6, -15.4], [-16, -15], [-14.6, -11.4], [-10.6, -7.6], [-6, -4]]), PAL.fox, PAL.foxS);
    C(FB([[-12.6, -15.4], [-16, -15], [-15.6, -13], [-13.4, -13.6]]), PAL.cream, null, 4);
    C(ellP(...F(-0.6, -6.2), 6.4 * fs, 3.3 * fs), PAL.fox, PAL.foxS);
    for (const [lx2, d] of [[-3, 0.4], [4, 0.6]]) { C(capP(...F(lx2, -4), ...F(lx2 + d, -0.6), 0.8 * fs), PAL.fox, PAL.foxS, 4); fillP(ctx, ellP(...F(lx2 + d, -0.5), 0.9 * fs, 0.55 * fs), '#3a2a3a'); }
    C(FB([[3, -8.8], [6.4, -8.6], [5.6, -4.8], [3.2, -5]]), PAL.cream, PAL.creamS, 4);
    C(FB([[3, -12.4], [3.6, -17], [6.6, -13]]), PAL.fox, PAL.foxS, 4); C(FB([[6.2, -13.2], [8.8, -17], [9.8, -12.2]]), PAL.fox, PAL.foxS, 4);
    fillP(ctx, FB([[3.9, -13], [4.1, -15.4], [5.6, -13.2]]), '#5a2a2a'); fillP(ctx, FB([[7, -13.2], [8.5, -15.4], [8.9, -12.6]]), '#5a2a2a');
    C(ellP(...F(6, -10.4), 3.5 * fs, 3.2 * fs), PAL.fox, PAL.foxS);
    C(FB([[7.4, -10.4], [12, -9.4], [11.4, -8.2], [7.2, -7.6]]), PAL.cream, PAL.creamS, 4);
    fillP(ctx, ellP(...F(11.9, -9.5), 0.6 * fs, 0.5 * fs), L);
    fillP(ctx, ellP(...F(7.4, -11.2), 0.5 * fs, 0.65 * fs), L); fillP(ctx, ellP(...F(7.55, -11.45), 0.16 * fs, 0.2 * fs), '#fff');
    // ---------- fireflies: flat dot + soft halo ----------
    for (const [x, y] of [[480, 700], [560, 610], [1040, 640], [1190, 650], [380, 780], [1240, 560], [900, 540], [1690, 640], [1360, 700], [300, 640], [1820, 720], [1160, 470], [1500, 880], [1720, 940], [1260, 980], [760, 960]]) {
      fillP(ctx, ellP(x, y, 22, 22), 'rgba(230,255,140,0.18)'); fillP(ctx, ellP(x, y, 12, 12), 'rgba(230,255,140,0.35)'); fillP(ctx, ellP(x, y, 6, 6), '#f0ffa0');
    }
    // ---------- label card ----------
    const cx0 = 32, cy0 = 902, cw = 560, ch = 146;
    const label = '04 · Hand-drawn cartoon (HD)'; ctx.font = '800 36px "Inter"'; const tw2 = ctx.measureText(label).width;
    C(rrP(cx0, cy0, Math.max(cw, tw2 + 56), ch, 22), '#2a2848', null, 5);
    htext(ctx, label, cx0 + 28, cy0 + 56, { size: 36, weight: 800, fill: '#fff4e4' });
    [PAL.sky2, PAL.mid, PAL.grass, PAL.cloak, PAL.fox, PAL.lamp].forEach((c, i) => C(rrP(cx0 + 28 + i * 84, cy0 + 78, 68, 44, 12), c, null, 4));
    this.info = 'HD';
  }
};
