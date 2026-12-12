// Style 06 — Cut-out / vector puppet (HD). 1920x1080. Every body part is its own flat vector piece (head, torso, hips,
// upper arm, forearm, hand, thigh, shin, foot, scarf tail; fox head, body, tail, legs) with the same 4 px outline,
// round overlapping ends at the joints, a pin at each pivot, flat colours with one soft shadow, and a soft drop shadow
// under each piece so the layers read. Light from the moon top-left. Same scene as every style picture.
GENRES['06'] = {
  draw(ctx) {
    const r = RNG(606), L = '#2a2838', LW = 4;
    const GP = [[0, 0.84], [0.15, 0.80], [0.40, 0.755], [0.58, 0.745], [0.78, 0.725], [0.92, 0.75], [1.0, 0.78]];
    const gyN = u => { for (let i = 0; i < GP.length - 1; i++) { const [a, ya] = GP[i], [b, yb] = GP[i + 1]; if (u <= b) { const t = (u - a) / (b - a); return ya + (yb - ya) * (1 - Math.cos(t * Math.PI)) / 2; } } return GP[GP.length - 1][1]; };
    const gy = x => gyN(x / W) * H;
    const PAL = { sky: ['#262a5a', '#353266', '#4a3a72', '#6a447c', '#9a5282', '#d06a80', '#f29a7e'], moon: '#fff4dc', far: '#7c6aa0', mid: '#5e5490', near: '#463f7a', grass: '#3a8a6e', grassS: '#2c6a5c', grassL: '#5aaa78', stone: '#a6a6c0', stoneS: '#7e7ea2', stoneL: '#c4c4d8', cloak: '#3c7ec0', cloakS: '#2c5e98', cloakD: '#244e80', scarf: '#f2763a', scarfS: '#c85a34', skin: '#ffd4b4', skinS: '#eaaa92', boot: '#8a5440', bootS: '#6a3c34', fox: '#f28a3a', foxS: '#cc6430', foxD: '#a84e2a', cream: '#fff6ea', creamS: '#e2d4ce', lamp: '#ffd860', brass: '#d49a3c', brassS: '#a8702c', pin: '#f4f0e8' };
    // one piece: soft drop shadow, flat fill, one soft inner shadow (bottom-right), even outline
    const piece = (path, fill, shade, { drop = true, lw = LW } = {}) => {
      if (drop) { ctx.save(); ctx.translate(7, 9); ctx.filter = 'blur(5px)'; ctx.fillStyle = 'rgba(20,16,40,0.32)'; ctx.fill(path); ctx.restore(); }
      fillP(ctx, path, fill);
      if (shade) { // inner soft shadow: the part of the shape not covered by itself shifted toward the light (top-left)
        const c3 = document.createElement('canvas'); c3.width = W; c3.height = H; const x3 = c3.getContext('2d'); x3.fillStyle = shade; x3.fill(path); x3.globalCompositeOperation = 'destination-out'; x3.translate(-16, -16); x3.fill(path);
        ctx.save(); ctx.clip(path); ctx.filter = 'blur(6px)'; ctx.drawImage(c3, 0, 0); ctx.restore(); }
      if (lw) strokeP(ctx, path, L, lw);
    };
    const pin = (x, y) => { fillP(ctx, ellP(x + 2, y + 3, 8, 8), 'rgba(20,16,40,0.3)'); fillP(ctx, ellP(x, y, 8, 8), PAL.pin); strokeP(ctx, ellP(x, y, 8, 8), L, 3); fillP(ctx, ellP(x, y, 2.6, 2.6), L); };
    // ---------- sky: flat stepped bands (vector) ----------
    const bands = PAL.sky; const bh = 0.7 * H / bands.length;
    bands.forEach((c, i) => { ctx.fillStyle = c; ctx.fillRect(0, i * bh, W, bh + 1); });
    ctx.fillStyle = bands[bands.length - 1]; ctx.fillRect(0, bands.length * bh, W, H);
    for (let i = 0; i < 40; i++) { const x = r() * W, y = r() * 420, s = 3 + r() * 4; fillP(ctx, polyP(star(x, y, s * 1.5, s * 0.5, 4, 0)), rgba('#fff4dc', 0.6 + r() * 0.4)); }
    // moon: a flat disc + flat halo rings
    const mx = 0.14 * W, my = 0.18 * H;
    for (const [rr, a] of [[140, 0.07], [104, 0.1]]) fillP(ctx, ellP(mx, my, rr, rr), rgba('#fff4dc', a));
    fillP(ctx, ellP(mx, my, 66, 66), PAL.moon);
    ctx.save(); ctx.clip(ellP(mx, my, 66, 66)); fillP(ctx, ellP(mx + 34, my + 30, 66, 66), '#f0dcc0'); ctx.restore();
    for (const [dx, dy, cr] of [[16, 12, 11], [-22, 18, 8], [8, -26, 7]]) fillP(ctx, ellP(mx + dx, my + dy, cr, cr), '#ecd8bc');
    // ---------- distant hills: flat vector bands ----------
    const band = (base, a1, f1, p1, a2, f2, col) => { const pts = [[0, H]]; for (let x = 0; x <= W; x += 24) pts.push([x, (base + a1 * Math.sin(x / W * f1 + p1) + a2 * Math.sin(x / W * f2)) * H]); pts.push([W, H]); fillP(ctx, blobP(pts, false), col); ctx.fillStyle = col; ctx.fillRect(0, (base + 0.06) * H, W, H); };
    band(0.60, 0.035, 7, 1, 0.015, 19, PAL.far);
    for (let i = 0; i < 16; i++) { const x = r() * W, y = (0.665 + 0.035 * Math.sin(x / W * 5 + 2.5)) * H, hh = 60 + r() * 30; fillP(ctx, polyP([[x - 24, y + 10], [x, y - hh], [x + 24, y + 10]]), PAL.mid); }
    band(0.665, 0.035, 5, 2.5, 0.012, 23, PAL.mid);
    band(0.715, 0.03, 4, 0.5, 0.01, 17, PAL.near);
    // ---------- main hill ----------
    const hill = P(p => { p.moveTo(-20, H + 10); for (let x = -20; x <= W + 20; x += 20) p.lineTo(x, gy(x)); p.lineTo(W + 20, H + 10); p.closePath(); });
    fillP(ctx, hill, PAL.grass);
    ctx.save(); ctx.clip(hill);
    const crest = P(p => { for (let x = -20; x <= W + 20; x += 20) x < 0 ? p.moveTo(x, gy(x) + 10) : p.lineTo(x, gy(x) + 10); });
    strokeP(ctx, crest, PAL.grassL, 20);
    for (let i = 0; i < 9; i++) { const x = r() * W, y = gy(x) + 120 + r() * 200; fillP(ctx, ellP(x, y, 110 + r() * 80, 16), PAL.grassS); }
    ctx.restore();
    // flat leaf-shaped grass tufts and dot flowers
    for (let i = 0; i < 34; i++) { const x = r() * W, y = gy(x) + 6 + (i % 3) * 70 * r(); for (const a of [-0.5, 0, 0.5]) { ctx.save(); ctx.translate(x, y); ctx.rotate(a); fillP(ctx, ellP(0, -16, 5, 18), i % 2 ? PAL.grassL : PAL.grassS); ctx.restore(); } }
    for (let i = 0; i < 22; i++) { const x = r() * W, y = gy(x) + 30 + r() * 200; fillP(ctx, ellP(x, y, 7, 7), ['#ffd2a0', '#fff6ea', '#f2a6b6'][i % 3]); fillP(ctx, ellP(x, y, 2.5, 2.5), '#e8a040'); }
    // ---------- ruined tower: flat vector pieces (no ink, like a backdrop card) ----------
    const tx = 0.78 * W - 95, tw = 190, tb = gy(0.78 * W) + 14, tt = 0.21 * H;
    const tower = polyP([[tx - 6, tb], [tx + 4, tt + 30], [tx + 4, tt], [tx + 42, tt], [tx + 42, tt - 26], [tx + 76, tt - 26], [tx + 80, tt + 22], [tx + 104, tt + 52], [tx + 122, tt + 20], [tx + 150, tt + 80], [tx + 168, tt + 64], [tx + tw - 4, tt + 120], [tx + tw + 6, tb]]);
    ctx.save(); ctx.translate(10, 12); ctx.filter = 'blur(8px)'; ctx.fillStyle = 'rgba(20,16,40,0.3)'; ctx.fill(tower); ctx.restore();
    fillP(ctx, tower, PAL.stone);
    ctx.save(); ctx.clip(tower);
    fillP(ctx, polyP([[tx + 130, tt - 40], [tx + tw + 20, tt - 40], [tx + tw + 20, tb + 10], [tx + 140, tb + 10]]), PAL.stoneS);
    fillP(ctx, polyP([[tx - 10, tt - 40], [tx + 22, tt - 40], [tx + 18, tb + 10], [tx - 10, tb + 10]]), PAL.stoneL);
    for (let row = 0, y = tt - 30; y < tb; row++, y += 46) for (let x = tx - (row & 1 ? 40 : 0); x < tx + tw; x += 80) fillP(ctx, rrP(x + 70, y + 4, 8, 40, 0), 'rgba(42,40,56,0.22)'), fillP(ctx, rrP(x, y + 40, 80, 6, 0), 'rgba(42,40,56,0.22)');
    ctx.restore();
    const arch = (x1, x2, yb, yt) => P(p => { const c = (x1 + x2) / 2, rr = (x2 - x1) / 2; p.moveTo(x1, yb); p.lineTo(x1, yt); p.arc(c, yt, rr, Math.PI, 0); p.lineTo(x2, yb); p.closePath(); });
    fillP(ctx, arch(tx + 70, tx + 120, tt + 220, tt + 160), '#2e2a52'); fillP(ctx, arch(tx + 62, tx + 128, tb, tb - 120), '#2e2a52');
    for (let i = 0; i < 22; i++) { const y = tt + 150 + r() * (tb - tt - 170), x = tx + tw - 6 - r() * 40; ctx.save(); ctx.translate(x, y); ctx.rotate(r() * 3); fillP(ctx, ellP(0, 0, 13, 7), i % 2 ? PAL.grass : PAL.grassL); ctx.restore(); }
    for (const [x, y, s] of [[tx - 50, tb - 4, 1], [tx - 100, tb + 12, 0.7], [tx + tw + 50, tb + 2, 0.9], [tx + tw + 100, tb + 18, 0.6]]) { const p = blobP([[x - 30 * s, y + 12 * s], [x - 26 * s, y - 14 * s], [x + 4 * s, y - 22 * s], [x + 30 * s, y - 6 * s], [x + 28 * s, y + 14 * s]]); fillP(ctx, p, PAL.stoneS); fillP(ctx, ellP(x - 8 * s, y - 8 * s, 12 * s, 6 * s), PAL.stone); }
    ctx.save(); ctx.translate(0.65 * W, gy(0.65 * W) + 8); ctx.rotate(-0.12); fillP(ctx, rrP(-40, -54, 80, 56, 8), PAL.stoneS); fillP(ctx, rrP(-40, -54, 80, 14, 6), PAL.stone); ctx.restore();
    // ---------- lantern light ----------
    const x0 = 0.40 * W, y0 = gy(0.40 * W), s = 10.5;
    const U = (x, y) => [x0 + x * s, y0 + y * s];
    const [lx, ly] = U(9.8, -11.4);
    ctx.save(); ctx.globalCompositeOperation = 'screen';
    let g = ctx.createRadialGradient(lx, y0, 10, lx, y0, 330); g.addColorStop(0, 'rgba(255,210,120,0.42)'); g.addColorStop(1, 'rgba(255,210,120,0)'); ctx.fillStyle = g; ctx.beginPath(); ctx.ellipse(lx, y0, 330, 86, 0, 0, 7); ctx.fill();
    g = ctx.createRadialGradient(lx, ly, 10, lx, ly, 240); g.addColorStop(0, 'rgba(255,220,130,0.5)'); g.addColorStop(1, 'rgba(255,200,120,0)'); ctx.fillStyle = g; ctx.fillRect(lx - 240, ly - 240, 480, 480);
    ctx.restore();
    // ---------- wanderer: a rig of separate pieces ----------
    const B = pts => blobP(pts.map(([x, y]) => U(x, y)));
    const cap = (a, b, r1, r2 = r1) => capP(...U(...a), ...U(...b), r1 * s, r2 * s);
    // back arm (swinging behind)
    piece(cap([-2, -21], [-6, -18.4], 1.45), PAL.cloakD, null);
    piece(cap([-6, -18.4], [-7.6, -15], 1.3), PAL.cloakD, null); pin(...U(-6, -18.4));
    piece(ellP(...U(-7.9, -14.3), 1.25 * s, 1.15 * s), PAL.skinS, null); pin(...U(-7.7, -14.9));
    // back leg: thigh, shin, foot
    piece(cap([-1.4, -12], [-2.8, -6.6], 1.5), PAL.cloakD, null);
    piece(cap([-2.8, -6.6], [-4.4, -2.2], 1.35), PAL.cloakD, null); pin(...U(-2.8, -6.6));
    piece(B([[-7.4, -0.1], [-7, -2.8], [-3.6, -3], [-2.6, -0.3]]), PAL.bootS, null); pin(...U(-4.4, -2.2));
    // front leg: thigh, shin, foot
    piece(cap([1.2, -12], [2.8, -6.6], 1.55), PAL.cloakS, null);
    piece(cap([2.8, -6.6], [4.2, -2.3], 1.4), PAL.cloak, PAL.cloakS); pin(...U(2.8, -6.6));
    piece(B([[2, -0.1], [2.2, -3], [5.4, -3.2], [7.6, -1.6], [7.4, 0]]), PAL.boot, PAL.bootS); pin(...U(4.2, -2.3));
    // scarf tail (its own piece, pinned at the neck)
    piece(B([[-1.6, -22.8], [-6.6, -23.6], [-11.6, -22.6], [-9.8, -20.8], [-6, -21.4], [-2, -21]]), PAL.scarf, PAL.scarfS); pin(...U(-1.6, -22));
    // hips / cloak skirt (pinned at the waist)
    piece(B([[-4.2, -14.4], [4.4, -14.4], [5.6, -11], [6.4, -8.4], [0.6, -7.8], [-5, -8.2], [-10.4, -9.4], [-6.8, -12]]), PAL.cloak, PAL.cloakS);
    // torso
    piece(B([[-3.6, -23.4], [3.8, -23.4], [4.8, -17], [4.4, -12.8], [-4.2, -12.8], [-4.6, -18]]), PAL.cloak, PAL.cloakS);
    piece(rrP(...U(-4.4, -14.6), 9 * s, 1.3 * s, 6), PAL.boot, null, { drop: false, lw: 3 }); pin(...U(0, -13.4));
    // scarf collar
    piece(rrP(...U(-2.8, -24.2), 8.2 * s, 3 * s, 14), PAL.scarf, PAL.scarfS);
    // head piece: hood + tip + face (pinned at the neck)
    piece(B([[-2.6, -31], [-7.6, -34], [-12.4, -35], [-9.6, -31.4], [-4.6, -26.6]]), PAL.cloak, PAL.cloakS);
    piece(ellP(...U(1, -27.4), 6.2 * s, 5.9 * s), PAL.cloak, PAL.cloakS, { drop: false });
    piece(ellP(...U(3.8, -26.8), 3.2 * s, 3.4 * s), PAL.skin, PAL.skinS, { drop: false });
    fillP(ctx, ellP(...U(5, -27.6), 0.55 * s, 0.75 * s), L); fillP(ctx, ellP(...U(5.2, -27.95), 0.18 * s, 0.22 * s), '#fff');
    fillP(ctx, ellP(...U(4.3, -25.4), 0.8 * s, 0.45 * s), '#f4a6a6');
    strokeP(ctx, P(p => { p.moveTo(...U(5.2, -24.6)); p.quadraticCurveTo(...U(5.9, -24.1), ...U(6.4, -24.8)); }), L, 3.5);
    pin(...U(0.8, -22.6));
    // lantern (hangs from the hand on its own pivot)
    const glass = rrP(...U(7.7, -13.8), 4.2 * s, 4.8 * s, 6);
    piece(glass, PAL.lamp, null); fillP(ctx, ellP(...U(9.8, -11.2), 1.4 * s, 1.9 * s), '#fff6c8');
    fillP(ctx, P(p => { const [a, b] = U(9.8, -12.8); p.moveTo(a, b); p.quadraticCurveTo(a + 10, b + 14, a, b + 22); p.quadraticCurveTo(a - 10, b + 14, a, b); }), '#ff9a3a');
    strokeP(ctx, glass, L, LW);
    piece(polyP([[7.2, -13.6], [12.4, -13.6], [11.6, -14.8], [8, -14.8]].map(([x, y]) => U(x, y))), PAL.brass, null, { drop: false });
    piece(rrP(...U(7.1, -9.3), 5.4 * s, 1.2 * s, 4), PAL.brass, null, { drop: false });
    strokeP(ctx, P(p => { const [a, b] = U(9.8, -14.8); p.arc(a, b, 12, Math.PI, 0); }), L, 4);
    // front arm: upper arm, forearm, hand (pinned at shoulder, elbow, wrist)
    piece(cap([2.4, -20.8], [5.6, -18.2], 1.6), PAL.cloak, PAL.cloakS); pin(...U(2.4, -20.8));
    piece(cap([5.6, -18.2], [8.6, -16.4], 1.4), PAL.cloak, PAL.cloakS); pin(...U(5.6, -18.2));
    piece(ellP(...U(9.3, -16.1), 1.45 * s, 1.3 * s), PAL.skin, PAL.skinS); pin(...U(9.4, -15.6));
    // ---------- fox rig ----------
    const fx = 0.555 * W, fy = gy(0.555 * W), fs = 9;
    const F = (x, y) => [fx + x * fs, fy + y * fs];
    const FB = pts => blobP(pts.map(([x, y]) => F(x, y)));
    const fcap = (a, b, r1) => capP(...F(...a), ...F(...b), r1 * fs, r1 * fs * 0.9);
    piece(fcap([-4.6, -4.8], [-5.2, -0.6], 0.85), PAL.foxD, null); piece(fcap([2.6, -4.8], [2.2, -0.6], 0.85), PAL.foxD, null);
    piece(FB([[-5, -7.4], [-9, -12], [-12.6, -15.4], [-16, -15], [-14.6, -11.4], [-10.6, -7.6], [-6, -4.6]]), PAL.fox, PAL.foxS);
    fillP(ctx, FB([[-12.6, -15.4], [-16, -15], [-15.6, -13], [-13.4, -13.6]]), PAL.cream); strokeP(ctx, FB([[-5, -7.4], [-9, -12], [-12.6, -15.4], [-16, -15], [-14.6, -11.4], [-10.6, -7.6], [-6, -4.6]]), L, LW);
    piece(ellP(...F(-0.6, -6.2), 6.4 * fs, 3.3 * fs), PAL.fox, PAL.foxS); pin(...F(-5.2, -6.6));
    for (const [a, b] of [[[-3, -4.8], [-2.6, -0.6]], [[4, -4.8], [4.6, -0.6]]]) { piece(fcap(a, b, 0.9), PAL.fox, PAL.foxS); fillP(ctx, ellP(...F(b[0], b[1] + 0.1), 0.9 * fs, 0.55 * fs), '#3a2a3a'); pin(...F(...a)); }
    piece(FB([[3, -8.8], [6.4, -8.6], [5.6, -4.8], [3.2, -5]]), PAL.cream, PAL.creamS, { drop: false });
    // head piece
    piece(FB([[3, -12.4], [3.6, -17], [6.6, -13]]), PAL.fox, PAL.foxS); piece(FB([[6.2, -13.2], [8.8, -17], [9.8, -12.2]]), PAL.fox, PAL.foxS);
    fillP(ctx, FB([[3.9, -13], [4.1, -15.4], [5.6, -13.2]]), '#5a2a2a'); fillP(ctx, FB([[7, -13.2], [8.5, -15.4], [8.9, -12.6]]), '#5a2a2a');
    piece(ellP(...F(6, -10.4), 3.5 * fs, 3.2 * fs), PAL.fox, PAL.foxS);
    piece(FB([[7.4, -10.4], [12, -9.4], [11.4, -8.2], [7.2, -7.6]]), PAL.cream, PAL.creamS, { drop: false });
    fillP(ctx, ellP(...F(11.9, -9.5), 0.6 * fs, 0.5 * fs), L);
    fillP(ctx, ellP(...F(7.4, -11.2), 0.5 * fs, 0.65 * fs), L); fillP(ctx, ellP(...F(7.55, -11.45), 0.16 * fs, 0.2 * fs), '#fff');
    pin(...F(4, -8.2));
    // ---------- fireflies: flat discs ----------
    for (const [x, y] of [[480, 700], [560, 610], [1040, 640], [1290, 625], [380, 780], [1240, 560], [900, 540], [1690, 640], [1360, 700], [300, 640], [1820, 720], [1160, 470], [1500, 880], [1720, 940], [1260, 980], [760, 960]]) {
      fillP(ctx, ellP(x, y, 20, 20), 'rgba(236,255,150,0.2)'); fillP(ctx, ellP(x, y, 7, 7), '#efffa8');
    }
    // ---------- label card (itself a pinned card) ----------
    const label = '06 · Cut-out / vector puppet'; ctx.font = '800 36px "Inter"'; const tw2 = ctx.measureText(label).width;
    const cx0 = 32, cy0 = 902, cw = Math.max(560, tw2 + 60), ch = 146;
    piece(rrP(cx0, cy0, cw, ch, 18), '#2e2c52', null);
    pin(cx0 + 22, cy0 + 22); pin(cx0 + cw - 22, cy0 + 22);
    htext(ctx, label, cx0 + 30, cy0 + 62, { size: 36, weight: 800, fill: '#fff6ea' });
    [PAL.sky[5], PAL.mid, PAL.grass, PAL.cloak, PAL.fox, PAL.lamp].forEach((c, i) => piece(rrP(cx0 + 30 + i * 84, cy0 + 82, 68, 42, 8), c, null, { drop: false }));
    this.info = 'HD';
  }
};
