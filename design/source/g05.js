// 05 Beat-'em-up — pre-rendered 3D sprite look: soft 3-band shading, one fixed light (top-left), contact shadows, no ink lines.
GENRES['05'] = {
  draw(ctx) {
    const r = RNG(55);
    // material ramps: [dark, mid, light, specular]
    const M = {
      skin: ['#9a5a40', '#d08a64', '#f2b98e', '#ffe2c8'], skin2: ['#5a3424', '#8a5638', '#b47a52', '#e0b090'],
      red: ['#7a1420', '#c0283a', '#ee5a5a', '#ffb0a0'], white: ['#8a92a8', '#c8d0e0', '#f4f6fa', '#ffffff'],
      denim: ['#1a2650', '#2c4290', '#4a6ad0', '#a0b8ff'], black: ['#101018', '#26283a', '#40445e', '#8a90b0'],
      hood: ['#2a4a1a', '#4a7a2a', '#7aaa3a', '#d0f0a0'], purple: ['#3a1a50', '#6a2a8a', '#9a4ac0', '#e0b0ff'],
      metal: ['#3a4250', '#6a7486', '#a0aabb', '#ffffff'], hair: ['#2a1608', '#4a2a10', '#7a4a1e', '#c08a50'], orange: ['#8a3a10', '#d06a1a', '#ffa03a', '#ffe0a0'],
    };
    const B = (path, m, d1, d2, spec) => band3(ctx, path, M[m][0], M[m][1], M[m][2], d1, d2, spec ? [M[m][3], ...spec] : null);
    // ---------- background: city street at dusk, also rendered as shaded blocks ----------
    vgradFill(ctx, 0, 0, W, 520, ['#1a1440', '#4a2a6a', '#c0507a']);
    fillP(ctx, ellP(1500, 160, 60, 60), '#ffe6c0'); fillP(ctx, ellP(1520, 150, 56, 56), rgba('#4a2a6a', 0.0));
    // far skyline
    ctx.fillStyle = '#2a1e4a'; for (let x = 0; x < W; x += 90) { const hh = 160 + r() * 200; ctx.fillRect(x, 520 - hh, 80, hh); }
    ctx.fillStyle = '#ffd28a'; for (let i = 0; i < 90; i++) ctx.fillRect(r() * W | 0, 360 + r() * 150 | 0, 8, 10);
    // near buildings (box shading: front face mid, side face dark, top light)
    function bld(x, y, w, h, m) {
      ctx.fillStyle = M[m][1]; ctx.fillRect(x, y, w, h);
      ctx.fillStyle = M[m][0]; ctx.beginPath(); ctx.moveTo(x + w, y); ctx.lineTo(x + w + 40, y + 24); ctx.lineTo(x + w + 40, y + h); ctx.lineTo(x + w, y + h); ctx.fill();
      ctx.fillStyle = M[m][2]; ctx.fillRect(x, y, w, 10);
    }
    M.brick = ['#4a1e22', '#7a3430', '#a04a3e', '#d08070']; M.conc = ['#3a3a4e', '#5a5a72', '#80809a', '#c0c0d0']; M.teal = ['#123a44', '#1e6070', '#2e8a9a', '#a0e0f0'];
    bld(-20, 120, 640, 560, 'brick'); bld(660, 200, 520, 480, 'conc'); bld(1220, 80, 720, 600, 'brick');
    // brick texture
    ctx.fillStyle = 'rgba(30,8,10,0.35)';
    for (const [x0, x1, y0] of [[-20, 620, 130], [1220, 1940, 90]]) for (let y = y0; y < 680; y += 26) for (let x = x0 + ((y / 26) % 2) * 30; x < x1; x += 60) ctx.fillRect(x, y, 56, 3);
    // windows with warm light
    function win(x, y, lit) { ctx.fillStyle = '#1a1020'; ctx.fillRect(x - 6, y - 6, 92, 112); ctx.fillStyle = lit ? '#ffcf7a' : '#2a2a48'; ctx.fillRect(x, y, 80, 100); ctx.fillStyle = lit ? '#ffe9b8' : '#3a3a60'; ctx.fillRect(x, y, 80, 30); ctx.fillStyle = '#1a1020'; ctx.fillRect(x + 37, y, 6, 100); }
    for (const [x, y, l] of [[60, 200, 1], [220, 200, 0], [380, 200, 1], [720, 260, 0], [880, 260, 1], [1040, 260, 1], [1300, 160, 1], [1460, 160, 0], [1620, 160, 1], [1780, 160, 0], [1300, 330, 0], [1620, 330, 1]]) win(x, y, l);
    // fire escape
    ctx.strokeStyle = '#1a1020'; ctx.lineWidth = 6; for (const y of [330, 450]) { ctx.strokeRect(40, y, 420, 8); for (let x = 40; x <= 460; x += 30) { ctx.beginPath(); ctx.moveTo(x, y); ctx.lineTo(x, y - 50); ctx.stroke(); } ctx.beginPath(); ctx.moveTo(40, y - 50); ctx.lineTo(460, y - 50); ctx.stroke(); }
    // shop front with shutter + invented neon sign
    bld(700, 470, 440, 210, 'teal');
    ctx.fillStyle = '#5a6070'; ctx.fillRect(740, 530, 360, 150); ctx.fillStyle = '#4a4e5e'; for (let y = 536; y < 680; y += 14) ctx.fillRect(740, y, 360, 5);
    ctx.fillStyle = '#1a1020'; ctx.fillRect(90, 510, 320, 70); ctx.save(); ctx.shadowColor = '#ff4ad0'; ctx.shadowBlur = 24; htext(ctx, 'MOGO NOODLE', 250, 558, { size: 38, weight: 900, fill: '#ffb0f0', align: 'center' }); ctx.restore();
    // street lamp
    ctx.fillStyle = '#20202e'; ctx.fillRect(1196, 300, 14, 400); ctx.fillRect(1196, 300, 80, 12);
    const lg = ctx.createRadialGradient(1270, 330, 10, 1270, 330, 260); lg.addColorStop(0, 'rgba(255,220,150,0.5)'); lg.addColorStop(1, 'rgba(255,220,150,0)'); ctx.fillStyle = lg; ctx.fillRect(1000, 100, 540, 600);
    fillP(ctx, ellP(1268, 318, 24, 12), '#fff2c8');
    // ---------- floor with depth (sidewalk + road) ----------
    ctx.fillStyle = '#5a5a6e'; ctx.fillRect(0, 680, W, 90);
    ctx.fillStyle = '#6e6e84'; ctx.fillRect(0, 680, W, 12);
    ctx.fillStyle = '#4a4a5c'; for (let x = 0; x < W; x += 160) { ctx.beginPath(); ctx.moveTo(x, 692); ctx.lineTo(x - 30, 770); ctx.lineTo(x - 24, 770); ctx.lineTo(x + 6, 692); ctx.fill(); }
    ctx.fillStyle = '#8a8aa0'; ctx.fillRect(0, 768, W, 14); ctx.fillStyle = '#3a3a4a'; ctx.fillRect(0, 782, W, 8);
    vgradFill(ctx, 0, 790, W, 290, ['#34344a', '#2a2a3c']);
    ctx.fillStyle = '#d8c06a'; for (let x = -60; x < W; x += 260) { ctx.beginPath(); ctx.moveTo(x, 960); ctx.lineTo(x + 150, 960); ctx.lineTo(x + 140, 976); ctx.lineTo(x - 14, 976); ctx.fill(); }
    // puddle reflecting the lamp
    fillP(ctx, ellP(1300, 1010, 160, 26), 'rgba(120,110,160,0.35)'); fillP(ctx, ellP(1280, 1006, 30, 6), 'rgba(255,230,170,0.6)');
    const shadow = (x, y, rx) => { const g = ctx.createRadialGradient(x, y, 4, x, y, rx); g.addColorStop(0, 'rgba(10,8,20,0.6)'); g.addColorStop(1, 'rgba(10,8,20,0)'); ctx.save(); ctx.translate(x, y); ctx.scale(1, 0.28); ctx.translate(-x, -y); ctx.fillStyle = g; ctx.fillRect(x - rx, y - rx, rx * 2, rx * 2); ctx.restore(); };
    // ---------- props ----------
    // trash bin (breakable)
    shadow(330, 800, 110);
    B(rrP(260, 640, 140, 160, 14), 'metal', 12, 34, [300, 670, 10, 24]);
    B(rrP(248, 620, 164, 34, 12), 'metal', 6, 16);
    ctx.fillStyle = 'rgba(20,20,30,0.35)'; for (let x = 280; x < 390; x += 26) ctx.fillRect(x, 662, 8, 130);
    // dropped food pickup (a meat bun on a plate)
    shadow(560, 900, 80); B(ellP(560, 892, 70, 18), 'white', 4, 10); B(ellP(560, 866, 46, 34), 'orange', 10, 22, [544, 852, 10, 7]);
    // ---------- characters ----------
    function thugIdle(x, y, s, m, bat) {
      ctx.save(); ctx.translate(x, y); ctx.scale(-s, s); // facing left
      shadow(0, 0, 130);
      B(capP(-30, -190, -46, -100, 24, 22), 'black', 8, 20); B(capP(-46, -100, -40, -14, 22, 20), 'black', 8, 20);
      B(capP(30, -190, 50, -100, 24, 22), 'black', 8, 20); B(capP(50, -100, 60, -14, 22, 20), 'black', 8, 20);
      B(ellP(-44, -8, 34, 16), 'white', 5, 12); B(ellP(64, -8, 34, 16), 'white', 5, 12);
      B(blobP([[-70, -360], [70, -360], [84, -250], [60, -170], [-60, -170], [-84, -250]]), m, 16, 46, [-30, -330, 16, 10]);
      B(capP(70, -340, 104, -260, 24, 22), m, 8, 20); B(capP(104, -260, 80, -200, 22, 20), 'skin2', 8, 18);
      B(capP(-70, -340, -96, -260, 24, 22), m, 8, 20); B(capP(-96, -260, -70, -210, 22, 20), 'skin2', 8, 18);
      B(ellP(84, -196, 22, 22), 'skin2', 6, 14); B(ellP(-66, -206, 22, 22), 'skin2', 6, 14);
      B(ellP(0, -410, 50, 56), 'skin2', 12, 30, [-18, -440, 9, 7]);
      B(blobP([[-50, -440], [0, -486], [50, -440], [40, -420], [-40, -420]]), m, 8, 20);
      ctx.fillStyle = '#120a10'; ctx.fillRect(-30, -414, 18, 8); ctx.fillRect(12, -414, 18, 8); ctx.fillRect(-14, -380, 30, 5);
      if (bat) { ctx.save(); ctx.translate(84, -196); ctx.rotate(-2.4); B(capP(0, 0, 0, 170, 9, 20), 'orange', 4, 10); ctx.restore(); }
      ctx.restore();
    }
    thugIdle(1440, 790, 0.95, 'hood', true);
    thugIdle(1720, 900, 1.2, 'purple', false);
    // launched thug (flying back, rotated)
    ctx.save(); ctx.translate(1160, 520); ctx.rotate(-0.5);
    B(capP(-20, 40, -90, 130, 22, 20), 'black', 8, 18); B(capP(20, 40, 60, 150, 22, 20), 'black', 8, 18);
    B(blobP([[-60, -120], [60, -120], [70, -20], [50, 50], [-50, 50], [-70, -20]]), 'red', 14, 40, [-26, -96, 14, 9]);
    B(capP(-60, -100, -150, -160, 22, 20), 'red', 8, 18); B(capP(60, -100, 140, -170, 22, 20), 'red', 8, 18);
    B(ellP(-158, -168, 20, 20), 'skin2', 6, 14); B(ellP(148, -178, 20, 20), 'skin2', 6, 14);
    B(ellP(10, -170, 46, 50), 'skin2', 12, 28, [-8, -196, 8, 6]);
    ctx.fillStyle = '#120a10'; ctx.fillRect(-10, -176, 14, 5); ctx.fillRect(22, -176, 14, 5); B(ellP(14, -144, 12, 9), 'red', 3, 6);
    B(blobP([[-36, -210], [0, -232], [40, -214], [10, -200]]), 'hair', 4, 10);
    ctx.restore();
    // hero mid-combo (uppercut)
    const hx = 820, hy = 900;
    shadow(hx, hy, 150);
    B(capP(hx - 30, hy - 210, hx - 90, hy - 110, 30, 27), 'denim', 10, 26); B(capP(hx - 90, hy - 110, hx - 110, hy - 20, 27, 24), 'denim', 10, 26);
    B(capP(hx + 30, hy - 210, hx + 80, hy - 120, 30, 27), 'denim', 10, 26); B(capP(hx + 80, hy - 120, hx + 90, hy - 22, 27, 24), 'denim', 10, 26);
    B(ellP(hx - 108, hy - 12, 44, 18), 'red', 5, 12); B(ellP(hx + 104, hy - 12, 44, 18), 'red', 5, 12);
    // torso (white tank top) + belt
    B(blobP([[hx - 80, hy - 410], [hx + 90, hy - 420], [hx + 96, hy - 300], [hx + 66, hy - 200], [hx - 66, hy - 200], [hx - 92, hy - 300]]), 'white', 16, 48, [hx - 40, hy - 380, 18, 12]);
    B(rrP(hx - 72, hy - 230, 144, 30, 8), 'black', 4, 10);
    // shoulders + back arm guarding
    B(ellP(hx - 84, hy - 390, 40, 36), 'skin', 10, 24); B(capP(hx - 90, hy - 380, hx - 70, hy - 290, 30, 26), 'skin', 10, 24);
    B(capP(hx - 70, hy - 290, hx - 10, hy - 330, 26, 24), 'skin', 10, 22); B(ellP(hx, hy - 336, 36, 34), 'red', 10, 22, [hx - 12, hy - 350, 8, 6]);
    // head
    B(ellP(hx + 10, hy - 480, 58, 64), 'skin', 14, 34, [hx - 14, hy - 512, 10, 8]);
    B(blobP([[hx - 50, hy - 500], [hx - 70, hy - 560], [hx - 20, hy - 540], [hx - 10, hy - 590], [hx + 30, hy - 550], [hx + 64, hy - 580], [hx + 66, hy - 510], [hx + 40, hy - 520], [hx - 10, hy - 520]]), 'hair', 8, 22);
    B(rrP(hx - 50, hy - 520, 118, 20, 8), 'red', 4, 10);
    B(capP(hx - 50, hy - 512, hx - 110, hy - 480, 8, 4), 'red', 3, 6);
    ctx.fillStyle = '#1a0e0a'; ctx.fillRect(hx + 28, hy - 488, 18, 8); ctx.fillRect(hx + 22, hy - 500, 28, 5); ctx.fillRect(hx + 30, hy - 446, 26, 6);
    // front arm uppercut up-right into the thug
    B(ellP(hx + 88, hy - 396, 40, 36), 'skin', 10, 24);
    B(capP(hx + 90, hy - 390, hx + 190, hy - 330, 30, 27), 'skin', 10, 24);
    B(capP(hx + 190, hy - 330, hx + 250, hy - 430, 27, 26), 'skin', 10, 22);
    B(ellP(hx + 262, hy - 452, 44, 42), 'red', 12, 28, [hx + 248, hy - 470, 10, 8]);
    // motion smear behind the fist
    ctx.save(); ctx.globalAlpha = 0.45; ctx.fillStyle = '#ffffff';
    ctx.beginPath(); ctx.moveTo(hx + 150, hy - 300); ctx.quadraticCurveTo(hx + 210, hy - 330, hx + 240, hy - 480); ctx.quadraticCurveTo(hx + 230, hy - 380, hx + 160, hy - 280); ctx.fill(); ctx.restore();
    // hit spark
    ctx.save(); ctx.translate(hx + 300, hy - 490);
    fillP(ctx, polyP(star(0, 0, 120, 34, 8, 0.2)), '#ffffff'); fillP(ctx, polyP(star(0, 0, 70, 24, 8, 0.6)), '#ffe66a');
    ctx.restore();
    // ---------- HUD ----------
    // portrait + bars
    ctx.fillStyle = 'rgba(10,8,24,0.75)'; ctx.beginPath(); ctx.roundRect(30, 30, 600, 140, 18); ctx.fill();
    ctx.save(); ctx.beginPath(); ctx.roundRect(46, 46, 108, 108, 14); ctx.clip(); ctx.fillStyle = '#3a2a6a'; ctx.fillRect(46, 46, 108, 108);
    B(ellP(100, 112, 40, 46), 'skin', 10, 24, [86, 92, 7, 5]); B(rrP(56, 76, 90, 14, 5), 'red', 3, 8); ctx.restore();
    htext(ctx, 'BRUNO', 172, 78, { size: 30, weight: 900, fill: '#fff' });
    htext(ctx, 'x2', 580, 78, { size: 30, weight: 900, fill: '#ffe66a', align: 'right' });
    ctx.fillStyle = '#1a1020'; ctx.fillRect(172, 92, 440, 26); ctx.fillStyle = '#3aff8a'; ctx.fillRect(176, 96, 330, 18); ctx.fillStyle = '#b0ffd0'; ctx.fillRect(176, 96, 330, 5);
    ctx.fillStyle = '#1a1020'; ctx.fillRect(172, 126, 300, 18); for (let i = 0; i < 3; i++) { ctx.fillStyle = i < 2 ? '#ffb03a' : '#4a3a2a'; ctx.fillRect(176 + i * 98, 130, 92, 10); }
    // combo counter
    htext(ctx, '12', 1700, 150, { size: 120, weight: 900, fill: '#ffe66a', stroke: '#1a0e20', lw: 14, align: 'right', italic: true });
    htext(ctx, 'HITS', 1716, 150, { size: 48, weight: 900, fill: '#ffffff', stroke: '#1a0e20', lw: 10, italic: true });
    // wave / lock
    htext(ctx, 'WAVE 2 / 3', 960, 80, { size: 40, weight: 900, fill: '#ffffff', stroke: '#1a0e20', lw: 10, align: 'center' });
    // enemy bar for the launched thug
    ctx.fillStyle = 'rgba(10,8,24,0.75)'; ctx.fillRect(760, 100, 400, 34); ctx.fillStyle = '#ff4a5a'; ctx.fillRect(766, 106, 120, 22);
    htext(ctx, 'SPIKE', 1150, 126, { size: 22, weight: 900, fill: '#fff', align: 'right' });
  }
};
