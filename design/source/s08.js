// Style 08 Neon / synthwave. Dark navy/purple world, neons only cyan #00f0ff, magenta #ff2bd6, yellow #ffe600 on the important things.
// Same scene as every style picture: wanderer + lantern + fox on a hill at dusk, ruined tower right, moon top-left, fireflies, layered hills.
GENRES['08'] = {
  draw(ctx) {
    const r = RNG(808), CY = '#00f0ff', MG = '#ff2bd6', YE = '#ffe600', N0 = '#0d0221', N1 = '#1b0f3b', N2 = '#2a1052', N3 = '#3a1466';
    const neon = (fn, col, blur = 18, lw = 4, core = 0.7) => {
      ctx.save(); ctx.strokeStyle = col; ctx.lineWidth = lw; ctx.shadowColor = col; ctx.shadowBlur = blur; ctx.lineJoin = 'round'; ctx.lineCap = 'round';
      ctx.beginPath(); fn(ctx); ctx.stroke();
      if (core) { ctx.lineWidth = lw * 0.4; ctx.strokeStyle = '#ffffff'; ctx.shadowBlur = 0; ctx.globalAlpha = core; ctx.stroke(); }
      ctx.restore();
    };
    const neonP = (path, col, blur = 18, lw = 4, fill = N0, core = 0.7) => {
      if (fill) { ctx.fillStyle = fill; ctx.fill(path); }
      ctx.save(); ctx.strokeStyle = col; ctx.lineWidth = lw; ctx.shadowColor = col; ctx.shadowBlur = blur; ctx.lineJoin = 'round'; ctx.lineCap = 'round'; ctx.stroke(path);
      if (core) { ctx.lineWidth = lw * 0.4; ctx.strokeStyle = '#fff'; ctx.shadowBlur = 0; ctx.globalAlpha = core; ctx.stroke(path); }
      ctx.restore();
    };
    const glowDot = (x, y, rad, col, a = 1) => { const g = ctx.createRadialGradient(x, y, 0, x, y, rad); g.addColorStop(0, rgba(col, a)); g.addColorStop(1, rgba(col, 0)); ctx.fillStyle = g; ctx.fillRect(x - rad, y - rad, rad * 2, rad * 2); };

    // ---------- sky ----------
    vgradFill(ctx, 0, 0, W, H, [[0, '#05010f'], [0.3, N0], [0.55, N1], [0.68, '#3b0f55'], [1, N0]]);
    // horizon haze (magenta)
    const hz = ctx.createLinearGradient(0, 520, 0, 720); hz.addColorStop(0, rgba(MG, 0)); hz.addColorStop(0.6, rgba(MG, 0.18)); hz.addColorStop(1, rgba(MG, 0));
    ctx.fillStyle = hz; ctx.fillRect(0, 520, W, 200);
    // scanlines
    for (let y = 0; y < H; y += 6) { ctx.fillStyle = 'rgba(5,1,15,0.25)'; ctx.fillRect(0, y, W, 2); }
    // stars
    for (let i = 0; i < 140; i++) { const x = r() * W, y = r() * 520; ctx.fillStyle = `rgba(255,255,255,${0.15 + r() * 0.5})`; ctx.fillRect(x, y, 2, 2); }
    for (const [x, y] of [[620, 110], [980, 70], [1220, 180], [1700, 90], [520, 300], [1400, 300], [140, 420]]) {
      neon(c => { c.moveTo(x - 10, y); c.lineTo(x + 10, y); c.moveTo(x, y - 10); c.lineTo(x, y + 10); }, CY, 10, 2, 0.9);
    }
    // ---------- moon (top-left): neon crescent, striped like a synthwave sun ----------
    const mx = 320, my = 210, mr = 105;
    glowDot(mx, my, 260, MG, 0.16);
    ctx.save(); ctx.beginPath(); ctx.arc(mx, my, mr, 0, 7); ctx.clip();
    const mg = ctx.createLinearGradient(0, my - mr, 0, my + mr); mg.addColorStop(0, YE); mg.addColorStop(1, MG); ctx.fillStyle = mg; ctx.fillRect(mx - mr, my - mr, mr * 2, mr * 2);
    ctx.fillStyle = '#0d0221'; ctx.beginPath(); ctx.arc(mx + 52, my - 30, mr * 0.92, 0, 7); ctx.fill(); // crescent bite
    for (let i = 0; i < 6; i++) { const y = my + 10 + i * 16; ctx.fillRect(mx - mr, y, mr * 2, 3 + i * 1.6); }
    ctx.restore();
    neon(c => { c.arc(mx, my, mr, 0, 7); }, MG, 26, 3, 0.4);

    // ---------- distant hills, 3 layers (parallax: far = dimmer, thinner line) ----------
    const ridge = (base, amp, f1, f2, ph) => x => base - Math.abs(Math.sin(x * f1 + ph)) * amp - Math.sin(x * f2 + ph * 2) * amp * 0.25;
    const layers = [[ridge(600, 110, 0.0042, 0.013, 0.4), '#1e0a40', 0.35, 1.5], [ridge(665, 90, 0.0058, 0.017, 1.7), '#170733', 0.55, 2], [ridge(730, 70, 0.0035, 0.021, 2.9), '#110428', 0.8, 2.5]];
    for (const [f, fill, a, lw] of layers) {
      ctx.fillStyle = fill; ctx.beginPath(); ctx.moveTo(0, H); for (let x = 0; x <= W; x += 12) ctx.lineTo(x, f(x)); ctx.lineTo(W, H); ctx.fill();
      ctx.save(); ctx.globalAlpha = a; neon(c => { c.moveTo(0, f(0)); for (let x = 12; x <= W; x += 12) c.lineTo(x, f(x)); }, MG, 10, lw, 0.3); ctx.restore();
    }

    // ---------- the hill (play layer): dark with a cyan wireframe grid ----------
    const g = x => 812 + 0.00011 * (x - 720) ** 2 - (x > 1300 ? 0.00025 * (x - 1300) ** 2 * Math.max(0, 1 - (x - 1300) / 900) : 0);
    const hill = P(p => { p.moveTo(0, H); for (let x = 0; x <= W; x += 8) p.lineTo(x, g(x)); p.lineTo(W, H); p.closePath(); });
    ctx.fillStyle = '#0a0220'; ctx.fill(hill);
    ctx.save(); ctx.clip(hill);
    for (let k = 1; k < 12; k++) { const off = Math.pow(k / 11, 1.6) * 300; ctx.save(); ctx.globalAlpha = 0.18 + k * 0.03; neon(c => { c.moveTo(0, g(0) + off); for (let x = 16; x <= W; x += 16) c.lineTo(x, g(x) + off); }, CY, 6, 1.5, 0); ctx.restore(); }
    for (let i = -16; i <= 16; i++) { const x0 = 760 + i * 70; ctx.save(); ctx.globalAlpha = 0.22; neon(c => { c.moveTo(x0, g(x0)); c.lineTo(760 + i * 190, H + 40); }, CY, 6, 1.5, 0); ctx.restore(); }
    ctx.restore();
    neonP(P(p => { p.moveTo(0, g(0)); for (let x = 8; x <= W; x += 8) p.lineTo(x, g(x)); }), CY, 18, 3, null, 0.6);
    // neon grass tufts on the crest
    for (let x = 20; x < W; x += 26 + r() * 30) { const y = g(x); const h = 10 + r() * 14; ctx.save(); ctx.globalAlpha = 0.85; neon(c => { c.moveTo(x - 5, y - h * 0.6); c.lineTo(x, y); c.lineTo(x + 2, y - h); c.moveTo(x, y); c.lineTo(x + 8, y - h * 0.7); }, CY, 8, 2, 0.5); ctx.restore(); }

    // ---------- ruined tower (right third) ----------
    const tx = 1440, tw = 190, tb = g(tx + tw / 2) + 10, tt = 380;
    const top = [[tx, tt + 70], [tx + 28, tt + 40], [tx + 28, tt + 10], [tx + 62, tt + 10], [tx + 62, tt + 46], [tx + 92, tt + 46], [tx + 110, tt + 90], [tx + 128, tt + 64], [tx + 150, tt + 120], [tx + tw, tt + 150]];
    const towerP = polyP([[tx - 6, tb], ...top, [tx + tw + 6, tb]]);
    ctx.fillStyle = N0; ctx.fill(towerP);
    ctx.save(); ctx.clip(towerP);
    ctx.globalAlpha = 0.35;
    for (let y = tb - 34, row = 0; y > tt; y -= 34, row++) { neon(c => { c.moveTo(tx - 10, y); c.lineTo(tx + tw + 10, y); }, MG, 4, 1.5, 0); for (let x = tx + (row % 2 ? 24 : 58); x < tx + tw; x += 68) neon(c => { c.moveTo(x, y); c.lineTo(x, y + 34); }, MG, 4, 1.5, 0); }
    ctx.restore();
    neonP(towerP, MG, 24, 4, null);
    // arched windows: one lit (yellow), one dark
    const win = (x, y, w, h) => P(p => { p.moveTo(x, y + h); p.lineTo(x, y + w / 2); p.arc(x + w / 2, y + w / 2, w / 2, Math.PI, 0); p.lineTo(x + w, y + h); p.closePath(); });
    glowDot(tx + 95, tt + 255, 90, YE, 0.25);
    neonP(win(tx + 75, tt + 220, 40, 70), YE, 22, 3, '#3a2a10');
    ctx.save(); ctx.fillStyle = rgba(YE, 0.55); ctx.fill(win(tx + 80, tt + 225, 30, 62)); ctx.restore();
    neonP(win(tx + 40, tt + 400, 30, 52), MG, 12, 2.5, '#050010');
    // door
    neonP(win(tx + 110, tb - 110, 54, 110), MG, 14, 3, '#050010');
    // fallen blocks
    for (const [x, y, w, h, a] of [[tx - 60, tb - 18, 46, 26, -0.2], [tx + tw + 14, tb - 14, 40, 22, 0.25], [tx - 110, tb - 2, 30, 18, 0.1]]) { ctx.save(); ctx.translate(x, y); ctx.rotate(a); neonP(rrP(0, 0, w, h, 3), MG, 12, 2.5); ctx.restore(); }

    // ---------- fireflies ----------
    for (const [x, y, s] of [[600, 560, 1], [690, 470, 0.8], [910, 520, 1.1], [1010, 640, 0.9], [1180, 470, 1], [1300, 600, 0.8], [520, 680, 0.9], [1120, 720, 0.7], [860, 400, 0.8], [1660, 620, 0.9], [1780, 520, 0.8], [400, 560, 0.7], [1240, 380, 0.7]]) {
      glowDot(x, y, 26 * s, YE, 0.55); ctx.save(); ctx.shadowColor = YE; ctx.shadowBlur = 12; fillP(ctx, ellP(x, y, 4 * s, 4 * s), '#fffbd0'); ctx.restore();
    }

    // ---------- wanderer (faces right, calm walk) ----------
    const wx = 768, wy = g(wx) - 2;
    // lantern light pool on the ground
    ctx.save(); ctx.globalCompositeOperation = 'lighter'; const lp = ctx.createRadialGradient(wx + 70, wy - 90, 10, wx + 70, wy - 90, 260); lp.addColorStop(0, rgba(YE, 0.35)); lp.addColorStop(0.4, rgba(YE, 0.1)); lp.addColorStop(1, rgba(YE, 0)); ctx.fillStyle = lp; ctx.fillRect(wx - 200, wy - 350, 540, 420); ctx.restore();
    // back leg (behind), walking stick in the back hand
    neonP(capP(wx - 8, wy - 70, wx - 34, wy - 6, 11, 9), CY, 14, 3);
    neonP(rrP(wx - 52, wy - 10, 32, 12, 6), CY, 12, 3);
    neon(c => { c.moveTo(wx - 36, wy - 150); c.lineTo(wx - 70, wy); }, MG, 12, 4);
    // front leg
    neonP(capP(wx + 8, wy - 70, wx + 30, wy - 8, 11, 9), CY, 14, 3);
    neonP(rrP(wx + 22, wy - 12, 36, 12, 6), CY, 12, 3);
    // cloak
    const cloak = blobP([[wx - 6, wy - 178], [wx + 30, wy - 160], [wx + 40, wy - 110], [wx + 42, wy - 66], [wx + 10, wy - 58], [wx - 40, wy - 54], [wx - 62, wy - 66], [wx - 52, wy - 120], [wx - 34, wy - 168]]);
    neonP(cloak, CY, 20, 4);
    neon(c => { c.moveTo(wx - 20, wy - 140); c.quadraticCurveTo(wx - 30, wy - 100, wx - 36, wy - 62); }, CY, 8, 2, 0.4);
    // back arm holding the stick
    neonP(capP(wx - 14, wy - 150, wx - 38, wy - 118, 10, 9), CY, 12, 3);
    // hood + head
    const hood = blobP([[wx - 34, wy - 170], [wx - 46, wy - 200], [wx - 62, wy - 238], [wx - 22, wy - 240], [wx + 14, wy - 232], [wx + 32, wy - 206], [wx + 28, wy - 176], [wx - 2, wy - 166]]);
    neonP(hood, CY, 20, 4);
    neonP(blobP([[wx + 6, wy - 222], [wx + 26, wy - 214], [wx + 31, wy - 192], [wx + 22, wy - 178], [wx + 6, wy - 188]]), CY, 6, 2, '#05010f', 0.3);
    ctx.save(); ctx.shadowColor = CY; ctx.shadowBlur = 10; fillP(ctx, ellP(wx + 21, wy - 202, 2.6, 3.6), CY); ctx.restore(); // eye glint
    // scarf tail (magenta accent)
    neonP(polyP([[wx - 26, wy - 176], [wx - 70, wy - 168], [wx - 84, wy - 150], [wx - 56, wy - 156], [wx - 22, wy - 160]]), MG, 14, 3);
    // front arm reaching forward with the lantern
    neonP(capP(wx + 10, wy - 150, wx + 62, wy - 128, 10, 9), CY, 12, 3);
    const lx = wx + 72, ly = wy - 100;
    neon(c => { c.moveTo(wx + 64, wy - 130); c.lineTo(lx, ly - 22); }, CY, 6, 2, 0.6);
    glowDot(lx, ly, 120, YE, 0.45);
    neonP(rrP(lx - 14, ly - 22, 28, 40, 6), YE, 26, 3, '#4a3a00');
    ctx.save(); ctx.shadowColor = YE; ctx.shadowBlur = 30; fillP(ctx, ellP(lx, ly, 8, 11), '#fffbd0'); ctx.restore();
    neon(c => { c.moveTo(lx - 18, ly - 22); c.lineTo(lx + 18, ly - 22); c.moveTo(lx - 16, ly + 18); c.lineTo(lx + 16, ly + 18); }, YE, 10, 3, 0.8);

    // ---------- fox companion, just in front (right), facing right ----------
    const fx = 890, fy = g(fx) - 2;
    neonP(blobP([[fx - 38, fy - 30], [fx - 74, fy - 56], [fx - 92, fy - 44], [fx - 70, fy - 22], [fx - 42, fy - 16]]), MG, 14, 3); // tail
    neonP(polyP([[fx - 86, fy - 50], [fx - 96, fy - 46], [fx - 84, fy - 40]]), '#ffffff', 8, 2, '#fff', 0);
    for (const dx of [-28, -14, 14, 26]) neon(c => { c.moveTo(fx + dx, fy - 16); c.lineTo(fx + dx + 2, fy); }, MG, 8, 4, 0.6); // legs
    neonP(blobP([[fx - 40, fy - 32], [fx + 20, fy - 40], [fx + 36, fy - 26], [fx + 20, fy - 14], [fx - 36, fy - 14]]), MG, 16, 3.5);
    neonP(polyP([[fx + 22, fy - 40], [fx + 30, fy - 70], [fx + 40, fy - 52], [fx + 52, fy - 70], [fx + 56, fy - 44], [fx + 76, fy - 36], [fx + 54, fy - 24], [fx + 30, fy - 26]]), MG, 16, 3.5);
    ctx.save(); ctx.shadowColor = YE; ctx.shadowBlur = 8; fillP(ctx, ellP(fx + 50, fy - 42, 2.6, 3), YE); ctx.restore();
    fillP(ctx, ellP(fx + 76, fy - 36, 3, 3), MG);

    // ---------- label card (bottom-left) ----------
    const LX = 40, LY = 930, LWd = 470, LH = 112;
    ctx.save(); ctx.fillStyle = 'rgba(13,2,33,0.88)'; ctx.fill(rrP(LX, LY, LWd, LH, 12)); ctx.restore();
    neonP(rrP(LX, LY, LWd, LH, 12), CY, 16, 3, null, 0.5);
    ctx.save(); ctx.shadowColor = MG; ctx.shadowBlur = 14; htext(ctx, '08 · Neon / synthwave', LX + 22, LY + 44, { size: 30, weight: 800, fill: '#ffffff' }); ctx.restore();
    const sw = [N0, N1, N3, CY, MG, YE];
    sw.forEach((c, i) => { const x = LX + 22 + i * 72, y = LY + 62; ctx.save(); ctx.shadowColor = c; ctx.shadowBlur = i >= 3 ? 14 : 0; fillP(ctx, rrP(x, y, 60, 32, 5), c); ctx.restore(); strokeP(ctx, rrP(x, y, 60, 32, 5), 'rgba(255,255,255,0.35)', 1.5); });
  },
  posterize: 3,
};
