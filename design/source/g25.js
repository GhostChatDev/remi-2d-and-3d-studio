// 25 Visual novel — painterly watercolor background (soft washes, pigment edges, paper grain) + clean HD cartoon characters.
GENRES['25'] = {
  posterize: 6,
  draw(ctx) {
    const r = RNG(2525);
    // ---------- watercolor helpers ----------
    function wobble(pts, amt, seed) { const q = RNG(seed); const out = []; for (let i = 0; i < pts.length; i++) { const a = pts[i], b = pts[(i + 1) % pts.length]; for (let k = 0; k < 6; k++) { const t = k / 6; out.push([a[0] + (b[0] - a[0]) * t + (q() - 0.5) * amt, a[1] + (b[1] - a[1]) * t + (q() - 0.5) * amt]); } } return out; }
    // a wash: several soft, slightly shifted layers + a darker pigment edge
    function wash(pts, col, a = 0.5, amt = 18, seed = 1, edge = 0.35, blur = 3) {
      for (let l = 0; l < 3; l++) {
        const path = blobP(wobble(pts, amt, seed + l * 17));
        ctx.save(); ctx.filter = `blur(${blur}px)`; ctx.globalAlpha = a / 2; ctx.fillStyle = col; ctx.fill(path); ctx.restore();
        if (edge && l === 0) { ctx.save(); ctx.filter = 'blur(1px)'; ctx.globalAlpha = edge; ctx.strokeStyle = mix(col, '#2a1a2a', 0.35); ctx.lineWidth = 2.5; ctx.stroke(path); ctx.restore(); }
      }
    }
    const rect = (x, y, w, h) => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];
    function glowAt(x, y, rad, col, a) { const g = ctx.createRadialGradient(x, y, 0, x, y, rad); g.addColorStop(0, rgba(col, a)); g.addColorStop(1, rgba(col, 0)); ctx.fillStyle = g; ctx.fillRect(x - rad, y - rad, rad * 2, rad * 2); }

    // ---------- background ----------
    ctx.fillStyle = '#f4e8d6'; ctx.fillRect(0, 0, W, H);
    // outside through the big window (clipped)
    const WX = 70, WY = 80, WW = 1780, WH = 560;
    ctx.save(); ctx.beginPath(); ctx.rect(WX, WY, WW, WH); ctx.clip();
    vgradFill(ctx, WX, WY, WW, WH, ['#5a4f8e', '#9a6a9a', '#e8907a', '#ffc68a']);
    wash(rect(WX - 40, WY + 40, 900, 160), '#7a5aa0', 0.35, 60, 3, 0);
    wash(rect(WX + 900, WY + 20, 900, 140), '#b07aa8', 0.3, 60, 5, 0);
    wash(rect(WX - 40, WY + 250, WW + 80, 120), '#ffb47a', 0.4, 50, 7, 0);
    // low sun
    glowAt(1500, 420, 260, '#fff0c0', 0.8); ctx.fillStyle = '#fff4d8'; ctx.beginPath(); ctx.arc(1500, 420, 46, 0, 7); ctx.fill();
    // distant city
    const city = []; let cx = WX - 20; city.push([cx, 520]); while (cx < WX + WW + 40) { const bw = 40 + r() * 80, bh = 30 + r() * 110; city.push([cx, 470 - bh]); city.push([cx + bw, 470 - bh]); cx += bw; } city.push([cx, 520]);
    ctx.save(); ctx.filter = 'blur(1.5px)'; ctx.globalAlpha = 0.55; fillP(ctx, polyP(city), '#8a5e8e'); ctx.restore();
    // train at the platform
    wash(rect(150, 360, 1420, 90), '#efe2c6', 0.95, 8, 11, 0.4, 1.5);
    wash(rect(150, 440, 1420, 110), '#3f7f84', 0.95, 8, 13, 0.4, 1.5);
    for (let i = 0; i < 12; i++) { const x = 190 + i * 112; wash(rect(x, 384, 70, 48), '#ffd27a', 0.9, 4, 20 + i, 0.3, 1); }
    wash(rect(150, 444, 1420, 10), '#d8a040', 0.9, 4, 31, 0, 1);
    for (const x of [430, 880, 1330]) wash(rect(x, 378, 6, 170), '#2c5a60', 0.7, 2, x, 0, 1);
    // platform + canopy
    wash(rect(WX - 40, 548, WW + 80, 120), '#8a7a96', 0.95, 12, 41, 0.3, 2);
    wash(rect(WX - 40, 548, WW + 80, 12), '#f2e0a0', 0.8, 4, 43, 0, 1);
    wash([[WX - 40, WY - 20], [WX + WW + 40, WY - 20], [WX + WW + 40, WY + 70], [WX - 40, WY + 120]], '#3e3050', 0.95, 10, 45, 0.3, 2);
    for (const x of [380, 1100, 1760]) { wash(rect(x, 170, 10, 390), '#3e3050', 0.9, 3, x + 1, 0, 1); glowAt(x + 5, 176, 70, '#ffe0a0', 0.9); ctx.fillStyle = '#fff2c8'; ctx.beginPath(); ctx.arc(x + 5, 176, 12, 0, 7); ctx.fill(); }
    // station clock hanging from the canopy
    wash(rect(946, 150, 8, 70), '#3e3050', 0.9, 2, 51, 0, 1);
    ctx.fillStyle = '#3e3050'; ctx.beginPath(); ctx.arc(950, 250, 44, 0, 7); ctx.fill(); ctx.fillStyle = '#f8f0dc'; ctx.beginPath(); ctx.arc(950, 250, 36, 0, 7); ctx.fill();
    strokeP(ctx, polyP([[950, 250], [950, 222]], false), '#3e3050', 4); strokeP(ctx, polyP([[950, 250], [968, 262]], false), '#3e3050', 5);
    ctx.restore();
    // window frame (wood) + mullions
    const wood = '#6e4a36';
    wash(rect(WX - 26, WY - 26, WW + 52, 30), wood, 0.95, 6, 61, 0.3, 1.5);
    wash(rect(WX - 26, WY + WH - 6, WW + 52, 34), wood, 0.95, 6, 63, 0.3, 1.5);
    for (const x of [WX - 26, 520, 960 - 13, 1400, WX + WW - 4]) wash(rect(x, WY - 20, 28, WH + 40), wood, 0.95, 5, 65 + x, 0.3, 1.5);
    wash(rect(WX, 300, WW, 14), wood, 0.8, 4, 71, 0.2, 1);
    // glass reflections
    ctx.save(); ctx.globalAlpha = 0.18; ctx.fillStyle = '#ffffff'; for (const x of [140, 600, 1040, 1480]) { ctx.beginPath(); ctx.moveTo(x, WY); ctx.lineTo(x + 90, WY); ctx.lineTo(x - 60, WY + WH); ctx.lineTo(x - 150, WY + WH); ctx.closePath(); ctx.fill(); } ctx.restore();
    // wall top strip + lower wood wainscot
    wash(rect(-30, -30, W + 60, WY + 4), '#c88e62', 0.9, 14, 81, 0.25, 3);
    wash(rect(-30, WY + WH + 26, W + 60, H), '#9a6446', 0.95, 14, 83, 0.25, 3);
    for (let x = 40; x < W; x += 180) wash(rect(x, 720, 130, 320), '#8a573c', 0.5, 10, 85 + x, 0.4, 2);
    // counter on the left with an espresso machine and cups
    wash(rect(-30, 600, 640, 40), '#e8d8bc', 0.95, 6, 91, 0.35, 1.5);
    wash(rect(-30, 636, 620, 420), '#5a3a2c', 0.95, 10, 93, 0.3, 2);
    wash(rect(40, 470, 150, 132), '#b8c0c8', 0.95, 6, 95, 0.45, 1.5); wash(rect(56, 452, 118, 26), '#8a929c', 0.95, 4, 97, 0.4, 1);
    wash(rect(70, 540, 30, 40), '#3a3a40', 0.9, 3, 99, 0, 1); wash(rect(130, 540, 30, 40), '#3a3a40', 0.9, 3, 101, 0, 1);
    for (const [x, c] of [[240, '#f2ece0'], [290, '#e0905a'], [340, '#f2ece0']]) { wash([[x, 566], [x + 38, 566], [x + 32, 602], [x + 6, 602]], c, 0.95, 3, x, 0.5, 1); }
    wash([[420, 600], [430, 520], [520, 510], [560, 600]], '#f4f0ea', 0.45, 6, 103, 0.4, 1.5); // pastry dome
    for (const x of [450, 490, 525]) wash(rect(x, 574, 28, 22), '#d89a50', 0.9, 4, 104 + x, 0.3, 1);
    // plant + little table on the right
    for (let i = 0; i < 9; i++) { const a = -2.6 + i * 0.28, x0 = 1780, y0 = 690; wash([[x0, y0], [x0 + Math.cos(a) * 140 - 30, y0 + Math.sin(a) * 180], [x0 + Math.cos(a) * 220, y0 + Math.sin(a) * 260], [x0 + Math.cos(a) * 140 + 30, y0 + Math.sin(a) * 180]], i % 2 ? '#5a8a5a' : '#78a868', 0.85, 10, 110 + i, 0.4, 1.5); }
    wash([[1720, 690], [1840, 690], [1820, 800], [1740, 800]], '#c86a4a', 0.95, 5, 121, 0.4, 1.5);
    // pendant lamps + warm glow
    for (const x of [300, 960, 1620]) {
      strokeP(ctx, polyP([[x, 0], [x, 70]], false), '#3a2a2a', 3);
      wash([[x - 50, 120], [x - 22, 70], [x + 22, 70], [x + 50, 120]], '#2f5a52', 0.95, 4, x + 7, 0.4, 1);
      ctx.save(); ctx.globalCompositeOperation = 'lighter'; glowAt(x, 130, 260, '#ffb060', 0.35); ctx.restore();
      ctx.fillStyle = '#fff2c8'; ctx.beginPath(); ctx.ellipse(x, 122, 26, 8, 0, 0, 7); ctx.fill();
    }
    // paper grain + gentle vignette over the painted background
    overlayGrain(ctx, 25, 0.10, 'multiply', 320, 180);
    const vg = ctx.createRadialGradient(960, 480, 300, 960, 540, 1200); vg.addColorStop(0, 'rgba(60,30,50,0)'); vg.addColorStop(1, 'rgba(60,30,50,0.35)'); ctx.fillStyle = vg; ctx.fillRect(0, 0, W, H);
    void r;

    // ---------- characters (clean HD cartoon, even 5 px line, 1 shadow tone) ----------
    const LN = '#3a2630', LW = 5;
    function charCanvas(fn) { const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d'); fn(x); return c; }
    const C = (x, p, f, s, lw = LW) => cel(x, p, f, s, LN, lw, 0, -12, -10);
    // Ines: café owner, auburn bob, green apron, holding a cup (speaking)
    const ines = charCanvas(x => {
      const hx = 470, hy = 380;
      C(x, blobP([[hx - 110, hy - 40], [hx - 60, hy - 120], [hx + 40, hy - 128], [hx + 110, hy - 50], [hx + 104, hy + 60], [hx + 70, hy + 96], [hx - 80, hy + 96], [hx - 118, hy + 50]]), '#a8483a', '#7e3028'); // back hair
      C(x, rrP(hx - 26, hy + 70, 52, 70, 16), '#ffdcc4', '#f0b89c'); // neck
      // body: blouse + apron
      C(x, blobP([[hx - 170, 1080], [hx - 160, hy + 210], [hx - 90, hy + 140], [hx + 90, hy + 140], [hx + 160, hy + 210], [hx + 180, 1080]]), '#f6efe2', '#e2d6c2');
      C(x, blobP([[hx - 100, 1080], [hx - 96, hy + 240], [hx + 100, hy + 240], [hx + 110, 1080]]), '#3e6a5a', '#2f5446');
      C(x, rrP(hx - 60, hy + 150, 120, 110, 20), '#3e6a5a', '#2f5446');
      strokeP(x, polyP([[hx - 60, hy + 160], [hx - 84, hy + 140]], false), '#2f5446', 10); strokeP(x, polyP([[hx + 60, hy + 160], [hx + 84, hy + 140]], false), '#2f5446', 10);
      C(x, blobP([[hx - 40, hy + 130], [hx, hy + 168], [hx + 40, hy + 130]], true), '#f6efe2', null, 4); // collar
      // arm holding a cup on her palm
      C(x, capP(hx + 150, hy + 230, hx + 140, hy + 370, 40, 34), '#f6efe2', '#e2d6c2');
      C(x, capP(hx + 140, hy + 370, hx + 50, hy + 310, 32, 26), '#ffdcc4', '#f0b89c');
      C(x, ellP(hx + 24, hy + 312, 64, 12), '#ffffff', '#e4e0dc', 4); // saucer
      C(x, P(p => p.arc(hx + 56, hy + 262, 20, -1.4, 1.4)), 'rgba(0,0,0,0)', null, 7);
      C(x, P(p => { p.moveTo(hx - 22, hy + 222); p.lineTo(hx + 58, hy + 222); p.lineTo(hx + 52, hy + 296); p.quadraticCurveTo(hx + 18, hy + 308, hx - 16, hy + 296); p.closePath(); }), '#ffffff', '#e4e0dc');
      fillP(x, ellP(hx + 18, hy + 224, 38, 7), '#7a4a32');
      for (const k of [0, 1]) strokeP(x, P(p => { p.moveTo(hx + 6 + k * 24, hy + 208); p.quadraticCurveTo(hx + 18 + k * 24, hy + 188, hx + 8 + k * 24, hy + 168); }), 'rgba(255,255,255,0.9)', 5);
      C(x, ellP(hx + 40, hy + 326, 34, 16), '#ffdcc4', '#f0b89c');
      // head
      C(x, P(p => { p.moveTo(hx - 88, hy - 20); p.bezierCurveTo(hx - 90, hy + 60, hx - 40, hy + 110, hx + 10, hy + 112); p.bezierCurveTo(hx + 70, hy + 110, hx + 98, hy + 50, hx + 94, hy - 20); p.bezierCurveTo(hx + 90, hy - 110, hx - 84, hy - 110, hx - 88, hy - 20); p.closePath(); }), '#ffdcc4', '#f0b89c');
      C(x, ellP(hx - 90, hy + 10, 16, 24), '#ffdcc4', '#f0b89c'); fillP(x, ellP(hx - 92, hy + 38, 5, 5), '#e0a83a');
      // bangs (swept)
      C(x, blobP([[hx - 100, hy + 20], [hx - 96, hy - 70], [hx - 20, hy - 116], [hx + 80, hy - 96], [hx + 108, hy - 10], [hx + 80, hy - 40], [hx + 30, hy - 56], [hx - 10, hy - 40], [hx - 40, hy - 60], [hx - 64, hy - 16]]), '#a8483a', '#7e3028');
      // face (3/4 to the right): eyes, brows, nose, smile
      for (const [ex, sc] of [[hx + 2, 1], [hx + 66, 0.86]]) {
        fillP(x, ellP(ex, hy + 18, 13 * sc, 17), LN); fillP(x, ellP(ex + 4 * sc, hy + 12, 5 * sc, 6), '#ffffff');
        strokeP(x, P(p => { p.moveTo(ex - 18 * sc, hy - 14); p.quadraticCurveTo(ex, hy - 22, ex + 16 * sc, hy - 14); }), '#7e3028', 6);
      }
      strokeP(x, P(p => { p.moveTo(hx + 40, hy + 30); p.lineTo(hx + 46, hy + 54); p.lineTo(hx + 38, hy + 56); }), '#d8907a', 4);
      strokeP(x, P(p => { p.moveTo(hx + 12, hy + 74); p.quadraticCurveTo(hx + 34, hy + 90, hx + 58, hy + 72); }), LN, 5);
      fillP(x, ellP(hx - 20, hy + 54, 18, 10), 'rgba(240,120,110,0.35)'); fillP(x, ellP(hx + 82, hy + 54, 12, 9), 'rgba(240,120,110,0.35)');
    });
    // Theo: traveller, navy coat, mustard scarf, ticket in hand (listening, dimmed)
    const theo = charCanvas(x => {
      const hx = 1450, hy = 350;
      C(x, rrP(hx - 30, hy + 80, 60, 80, 18), '#f2c8a8', '#dca888');
      C(x, blobP([[hx - 200, 1080], [hx - 190, hy + 230], [hx - 110, hy + 160], [hx + 110, hy + 160], [hx + 190, hy + 230], [hx + 200, 1080]]), '#2e3e62', '#223050');
      strokeP(x, polyP([[hx - 10, hy + 200], [hx - 30, 1080]], false), '#1a2440', 5);
      for (const y of [hy + 300, hy + 400]) C(x, ellP(hx - 46, y, 9, 9), '#c8a060', null, 4);
      // scarf
      C(x, blobP([[hx - 100, hy + 150], [hx, hy + 196], [hx + 100, hy + 150], [hx + 90, hy + 110], [hx, hy + 140], [hx - 90, hy + 110]]), '#e0a83a', '#c08a26');
      C(x, blobP([[hx + 30, hy + 170], [hx + 80, hy + 170], [hx + 90, hy + 330], [hx + 40, hy + 340]]), '#e0a83a', '#c08a26');
      for (const y of [hy + 300, hy + 318]) strokeP(x, polyP([[hx + 44, y], [hx + 88, y - 4]], false), '#c08a26', 4);
      // arm holding a ticket up near the chest
      C(x, capP(hx - 170, hy + 250, hx - 150, hy + 400, 44, 38), '#2e3e62', '#223050');
      C(x, capP(hx - 150, hy + 400, hx - 70, hy + 330, 38, 32), '#2e3e62', '#223050');
      x.save(); x.translate(hx - 70, hy + 290); x.rotate(-0.25); C(x, rrP(-56, -36, 112, 64, 8), '#f6e6b8', '#e2cc96', 4); strokeP(x, polyP([[-30, -36], [-30, 28]], false), '#c86a4a', 3); htext(x, '7:40', 14, 4, { size: 24, weight: 800, fill: '#3a2630', align: 'center' }); x.restore();
      C(x, ellP(hx - 66, hy + 330, 30, 26), '#f2c8a8', '#dca888');
      // head (3/4 to the left)
      C(x, P(p => { p.moveTo(hx - 92, hy - 20); p.bezierCurveTo(hx - 96, hy + 60, hx - 60, hy + 118, hx - 6, hy + 120); p.bezierCurveTo(hx + 50, hy + 118, hx + 96, hy + 60, hx + 94, hy - 20); p.bezierCurveTo(hx + 90, hy - 116, hx - 88, hy - 116, hx - 92, hy - 20); p.closePath(); }), '#f2c8a8', '#dca888');
      C(x, ellP(hx + 94, hy + 14, 16, 24), '#f2c8a8', '#dca888');
      // messy dark hair
      C(x, blobP([[hx - 108, hy + 10], [hx - 110, hy - 70], [hx - 50, hy - 130], [hx + 40, hy - 136], [hx + 110, hy - 80], [hx + 112, hy + 10], [hx + 84, hy - 30], [hx + 60, hy - 10], [hx + 40, hy - 50], [hx - 10, hy - 30], [hx - 40, hy - 60], [hx - 76, hy - 20]]), '#2e2a38', '#1e1a26');
      // round glasses + worried brows + small open mouth
      for (const [ex, sc] of [[hx - 62, 0.86], [hx + 2, 1]]) {
        fillP(x, ellP(ex, hy + 20, 11 * sc, 15), LN); fillP(x, ellP(ex - 3 * sc, hy + 14, 4 * sc, 5), '#ffffff');
        strokeP(x, ellP(ex, hy + 20, 28 * sc, 26), '#8a6a4a', 4);
        strokeP(x, P(p => { p.moveTo(ex - 18 * sc, hy - 18); p.quadraticCurveTo(ex, hy - 14, ex + 16 * sc, hy - 24); }), '#1e1a26', 6);
      }
      strokeP(x, polyP([[hx - 38, hy + 20], [hx - 24, hy + 20]], false), '#8a6a4a', 4);
      strokeP(x, P(p => { p.moveTo(hx - 34, hy + 40); p.lineTo(hx - 42, hy + 62); p.lineTo(hx - 32, hy + 64); }), '#c88a70', 4);
      C(x, ellP(hx - 30, hy + 86, 10, 8), '#8a3a3a', null, 4);
    });
    ctx.save(); ctx.filter = 'brightness(0.84) saturate(0.88)'; ctx.drawImage(theo, 0, 0); ctx.restore();
    ctx.drawImage(ines, 0, 0);

    // ---------- choices ----------
    const choices = ['Stay for one more cup', 'Ask about the old letter', 'Run for the platform'];
    choices.forEach((t, i) => {
      const cy = 322 + i * 104, sel = i === 0;
      ctx.save(); ctx.shadowColor = 'rgba(40,20,30,0.35)'; ctx.shadowBlur = 18; ctx.shadowOffsetY = 6;
      fillP(ctx, rrP(700, cy, 520, 78, 39), sel ? 'rgba(255,248,236,0.97)' : 'rgba(58,38,48,0.82)'); ctx.restore();
      strokeP(ctx, rrP(700, cy, 520, 78, 39), sel ? '#e0a83a' : 'rgba(255,240,220,0.6)', sel ? 5 : 3);
      htext(ctx, t, 960, cy + 50, { size: 32, weight: 700, fill: sel ? '#3a2630' : '#fff4e4', align: 'center' });
      if (sel) { fillP(ctx, polyP([[722, cy + 28], [742, cy + 39], [722, cy + 50]]), '#e0a83a'); fillP(ctx, polyP([[1198, cy + 28], [1178, cy + 39], [1198, cy + 50]]), '#e0a83a'); }
    });

    // ---------- dialogue box ----------
    ctx.save(); ctx.shadowColor = 'rgba(30,15,25,0.4)'; ctx.shadowBlur = 30; ctx.shadowOffsetY = 8;
    fillP(ctx, rrP(110, 760, 1700, 286, 34), 'rgba(255,248,238,0.94)'); ctx.restore();
    strokeP(ctx, rrP(110, 760, 1700, 286, 34), '#c88e62', 4);
    strokeP(ctx, rrP(124, 774, 1672, 258, 26), 'rgba(200,142,98,0.35)', 2);
    // name tag
    fillP(ctx, rrP(160, 724, 230, 66, 33), '#3e6a5a'); strokeP(ctx, rrP(160, 724, 230, 66, 33), '#fff8ee', 4);
    htext(ctx, 'Ines', 275, 770, { size: 36, weight: 800, fill: '#fff8ee', align: 'center' });
    // text
    htext(ctx, 'The last train to Wrenfield leaves at 7:40. You still have', 190, 860, { size: 38, weight: 500, fill: '#3a2630' });
    htext(ctx, 'time for one more cup... if you want to stay a little longer.', 190, 916, { size: 38, weight: 500, fill: '#3a2630' });
    // next-line marker
    fillP(ctx, polyP([[1730, 960], [1760, 960], [1745, 982]]), '#c88e62');
    // small menu
    const menu = ['Save', 'Log', 'Auto', 'Skip'];
    menu.forEach((m, i) => { const x = 1300 + i * 110; fillP(ctx, rrP(x, 990, 96, 40, 20), i === 2 ? '#e0a83a' : 'rgba(200,142,98,0.25)'); htext(ctx, m, x + 48, 1018, { size: 22, weight: 700, fill: i === 2 ? '#ffffff' : '#7a5040', align: 'center' }); });
    htext(ctx, 'Chapter 3 · The Last Train', 190, 1018, { size: 22, weight: 600, fill: '#a07a62' });
  }
};
