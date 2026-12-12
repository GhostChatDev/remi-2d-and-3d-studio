// 04 Run-and-gun — 90s cartoon: very thick black lines (8 px), loud saturated colours, hard cel shadow, white shine strokes.
GENRES['04'] = {
  draw(ctx) {
    const r = RNG(44), K = '#0c0a10', LW = 8, BL = 3.5;
    const shine = (pts, lw = 7) => strokeP(ctx, blobP(pts, false), '#ffffff', lw);
    // ---------- background: thinner lines, darker colours ----------
    vgradFill(ctx, 0, 0, W, H, ['#ff3d8b', '#ff7a3a', '#ffc23a']);
    // big sun with stripes
    fillP(ctx, ellP(1180, 430, 260, 260), '#fff06a');
    ctx.save(); ctx.clip(ellP(1180, 430, 260, 260)); ctx.fillStyle = '#ff9a3a'; for (let i = 0; i < 6; i++) ctx.fillRect(900, 470 + i * 34, 560, 10 + i * 2); ctx.restore();
    // far mesas
    cel(ctx, polyP([[0, 640], [80, 470], [300, 460], [360, 560], [520, 540], [600, 640]]), '#b0306a', '#8a2058', '#5a1040', BL, 0, -20, -10);
    cel(ctx, polyP([[1350, 660], [1440, 420], [1700, 400], [1760, 520], [1920, 520], [1920, 660]]), '#b0306a', '#8a2058', '#5a1040', BL, 0, -20, -10);
    // mid: broken highway with pillars
    ctx.save();
    for (const x of [140, 560, 980, 1400, 1820]) cel(ctx, rrP(x, 560, 70, 300, 4), '#6a3a7a', '#50285e', '#2a1438', BL, 0, -16, 0);
    cel(ctx, polyP([[-20, 530], [1100, 530], [1130, 580], [1080, 600], [-20, 600]]), '#7a4a8a', '#5a3068', '#2a1438', BL, 0, 0, -14);
    cel(ctx, polyP([[1250, 540], [1940, 540], [1940, 610], [1230, 600]]), '#7a4a8a', '#5a3068', '#2a1438', BL, 0, 0, -14);
    ctx.fillStyle = '#ffd23a'; for (let x = 0; x < 1100; x += 120) ctx.fillRect(x, 560, 60, 8);
    ctx.restore();
    // near: junk piles
    for (const [x, s] of [[80, 1], [1700, 1.2]]) {
      cel(ctx, blobP([[x - 140 * s, 900], [x - 90 * s, 760], [x, 720], [x + 110 * s, 770], [x + 160 * s, 900]]), '#4a2a5a', '#38204a', '#1e0f2a', BL);
      cel(ctx, rrP(x - 60 * s, 760, 80 * s, 50 * s, 6), '#3a6a8a', null, '#1e0f2a', BL);
      cel(ctx, ellP(x + 60 * s, 800, 36 * s, 36 * s), '#2a2a3a', null, '#1e0f2a', BL);
    }
    // ---------- ground ----------
    cel(ctx, polyP([[-20, 880], [1940, 880], [1940, 1100], [-20, 1100]]), '#d28a3a', null, K, LW);
    ctx.fillStyle = '#a8602a'; ctx.fillRect(0, 930, W, 160);
    ctx.fillStyle = '#e8a84a'; ctx.fillRect(0, 888, W, 14);
    for (let i = 0; i < 22; i++) { const x = r() * W, y = 950 + r() * 110; cel(ctx, ellP(x, y, 20 + r() * 26, 8 + r() * 8), '#8a4a20', null, null, 0); }
    // ---------- weapon capsule pickup (flying) ----------
    const cx = 380, cy = 330;
    cel(ctx, polyP([[cx - 110, cy], [cx - 70, cy - 30], [cx - 60, cy + 10]]), '#ffffff', '#c8d0e0', K, 6);
    cel(ctx, polyP([[cx + 110, cy], [cx + 70, cy - 30], [cx + 60, cy + 10]]), '#ffffff', '#c8d0e0', K, 6);
    cel(ctx, ellP(cx, cy, 78, 54), '#2ae0ff', '#1a90d0', K, LW);
    for (const a of [-0.5, 0, 0.5]) { ctx.save(); ctx.translate(cx - 26, cy); ctx.rotate(a); fillP(ctx, polyP([[0, -6], [44, -6], [44, -16], [66, 0], [44, 16], [44, 6], [0, 6]]), '#fff'); strokeP(ctx, polyP([[0, -6], [44, -6], [44, -16], [66, 0], [44, 16], [44, 6], [0, 6]]), K, 4); ctx.restore(); }
    shine([[cx - 50, cy - 30], [cx - 20, cy - 44]], 6);
    // ---------- boss: junk crab-mech ----------
    const bx = 1500, by = 880;
    // legs
    for (const [x0, x1, x2] of [[-150, -260, -300], [-60, -150, -170], [120, 230, 280], [200, 330, 360]]) {
      cel(ctx, polyP([[bx + x0 - 20, by - 300], [bx + x1, by - 400], [bx + x1 + 26, by - 380], [bx + x0 + 20, by - 280]]), '#7a8aa0', '#56647a', K, LW);
      cel(ctx, polyP([[bx + x1, by - 400], [bx + x2, by - 4], [bx + x2 + 40, by - 4], [bx + x1 + 30, by - 380]]), '#7a8aa0', '#56647a', K, LW);
    }
    // body
    cel(ctx, blobP([[bx - 260, by - 330], [bx - 120, by - 470], [bx + 140, by - 480], [bx + 280, by - 340], [bx + 200, by - 230], [bx - 200, by - 230]]), '#e83a3a', '#a81e2e', K, LW, 0, -26, -26);
    cel(ctx, rrP(bx - 200, by - 330, 400, 50, 16), '#ffd23a', '#d89a1a', K, LW);
    for (let i = 0; i < 6; i++) fillP(ctx, polyP([[bx - 180 + i * 66, by - 280], [bx - 150 + i * 66, by - 330], [bx - 130 + i * 66, by - 330], [bx - 160 + i * 66, by - 280]]), K);
    // eye (glowing, the weak point)
    cel(ctx, ellP(bx - 20, by - 400, 70, 50), '#222', null, K, LW);
    cel(ctx, ellP(bx - 34, by - 402, 42, 34), '#3affea', '#16b0b0', K, 5);
    fillP(ctx, ellP(bx - 46, by - 412, 12, 10), '#fff');
    // claw cannon aimed at the hero
    ctx.save(); ctx.translate(bx - 250, by - 360); ctx.rotate(0.15);
    cel(ctx, rrP(-260, -48, 260, 96, 24), '#7a8aa0', '#56647a', K, LW);
    cel(ctx, rrP(-300, -60, 70, 120, 18), '#3a3a4a', '#26262e', K, LW);
    fillP(ctx, ellP(-300, 0, 22, 40), K);
    ctx.restore();
    shine([[bx - 200, by - 400], [bx - 120, by - 450], [bx - 40, by - 462]]);
    // hit flash + explosion on boss
    function boom(x, y, s) {
      cel(ctx, polyP(star(x, y, 120 * s, 70 * s, 9, 0.2)), '#ffef3a', '#ff9a1a', K, LW);
      cel(ctx, polyP(star(x, y, 70 * s, 40 * s, 7, 0.5)), '#ffffff', null, K, 5);
    }
    boom(1300, 470, 0.7);
    // ---------- enemy bullets: round, bright, slower ----------
    for (const [x, y] of [[1080, 512], [940, 540], [820, 568]]) { cel(ctx, ellP(x, y, 26, 26), '#ff3ad0', '#c01aa0', K, 6); fillP(ctx, ellP(x - 8, y - 8, 8, 8), '#ffd0f4'); }
    // drones
    function drone(x, y, s) {
      ctx.save(); ctx.translate(x, y); ctx.scale(s, s);
      cel(ctx, rrP(-80, -60, 160, 10, 5), '#cfd8e8', null, K, 6);
      strokeP(ctx, P(p => { p.moveTo(0, -50); p.lineTo(0, -20); }), K, 8);
      cel(ctx, ellP(0, 10, 66, 44), '#7aff3a', '#3ab01a', K, LW);
      cel(ctx, ellP(-16, 8, 22, 20), '#fff', null, K, 5); fillP(ctx, ellP(-24, 8, 9, 11), K);
      fillP(ctx, polyP([[30, 30], [60, 70], [20, 44]]), K);
      ctx.restore();
    }
    drone(860, 200, 0.9); drone(1060, 300, 0.7);
    // ---------- hero: punk commando running, blaster forward ----------
    const hx = 600, hy = 880;
    fillP(ctx, ellP(hx, hy + 6, 130, 18), 'rgba(40,10,20,0.45)');
    // back leg
    cel(ctx, polyP([[hx - 30, hy - 170], [hx + 10, hy - 160], [hx - 70, hy - 50], [hx - 110, hy - 70]]), '#3a50d8', '#2430a0', K, LW);
    cel(ctx, rrP(hx - 170, hy - 90, 100, 52, 18), '#ff3a6a', '#c01a4a', K, LW);
    // front leg (stride)
    cel(ctx, polyP([[hx - 10, hy - 170], [hx + 40, hy - 160], [hx + 120, hy - 70], [hx + 80, hy - 50]]), '#3a50d8', '#2430a0', K, LW);
    cel(ctx, rrP(hx + 70, hy - 66, 110, 62, 20), '#ff3a6a', '#c01a4a', K, LW);
    fillP(ctx, rrP(hx + 80, hy - 18, 96, 12, 4), K);
    // torso, leaning forward
    cel(ctx, polyP([[hx - 60, hy - 330], [hx + 70, hy - 340], [hx + 60, hy - 170], [hx - 50, hy - 160]]), '#ffd23a', '#e09a1a', K, LW);
    cel(ctx, polyP([[hx - 60, hy - 200], [hx + 60, hy - 206], [hx + 58, hy - 160], [hx - 52, hy - 156]]), '#2a2a3a', null, K, 6);
    // back arm
    cel(ctx, rrP(hx - 90, hy - 320, 50, 110, 22), '#ffb48a', '#e0805a', K, LW);
    // head
    cel(ctx, blobP([[hx - 10, hy - 470], [hx + 70, hy - 450], [hx + 90, hy - 390], [hx + 60, hy - 336], [hx - 30, hy - 330], [hx - 60, hy - 390]]), '#ffb48a', '#e0805a', K, LW, 0, -18, -18);
    // mohawk spikes
    cel(ctx, polyP([[hx - 50, hy - 430], [hx - 120, hy - 470], [hx - 40, hy - 470], [hx - 90, hy - 530], [hx - 6, hy - 490], [hx - 10, hy - 570], [hx + 40, hy - 480], [hx + 70, hy - 530], [hx + 70, hy - 450]]), '#3aff6a', '#1ab04a', K, LW);
    // bandana + face
    cel(ctx, polyP([[hx - 50, hy - 420], [hx + 86, hy - 420], [hx + 88, hy - 392], [hx - 56, hy - 392]]), '#ff3a6a', '#c01a4a', K, 6);
    cel(ctx, polyP([[hx - 50, hy - 410], [hx - 120, hy - 380], [hx - 110, hy - 420]]), '#ff3a6a', '#c01a4a', K, 6);
    fillP(ctx, ellP(hx + 50, hy - 374, 9, 13), K);
    strokeP(ctx, P(p => { p.moveTo(hx + 20, hy - 352); p.quadraticCurveTo(hx + 50, hy - 340, hx + 76, hy - 360); }), K, 7);
    fillP(ctx, polyP([[hx + 36, hy - 350], [hx + 66, hy - 352], [hx + 52, hy - 340]]), '#fff');
    // blaster (big, chunky)
    cel(ctx, rrP(hx + 20, hy - 300, 230, 70, 18), '#9a5aff', '#6a2ad0', K, LW);
    cel(ctx, rrP(hx + 230, hy - 286, 60, 42, 10), '#3a3a4a', null, K, LW);
    cel(ctx, rrP(hx + 70, hy - 330, 90, 34, 10), '#3affea', '#16b0b0', K, 6);
    cel(ctx, rrP(hx + 60, hy - 240, 40, 60, 10), '#3a3a4a', null, K, 6);
    // front arm over the gun
    cel(ctx, rrP(hx - 10, hy - 310, 120, 46, 22), '#ffb48a', '#e0805a', K, LW);
    cel(ctx, ellP(hx + 112, hy - 260, 30, 28), '#ffb48a', '#e0805a', K, LW);
    shine([[hx + 40, hy - 286], [hx + 120, hy - 290]]); shine([[hx - 40, hy - 450], [hx - 10, hy - 462]], 6);
    // muzzle flash + player bullets (fast, long, yellow)
    cel(ctx, polyP(star(hx + 320, hy - 265, 70, 28, 6, 0)), '#ffffff', null, K, 6);
    cel(ctx, polyP(star(hx + 320, hy - 265, 44, 18, 6, 0.5)), '#ffef3a', null, null, 0);
    for (const [x, y, a] of [[960, 610, -0.1], [1140, 560, -0.18], [1040, 650, 0.0], [1210, 520, -0.12]]) {
      ctx.save(); ctx.translate(x, y); ctx.rotate(a); cel(ctx, rrP(-70, -11, 140, 22, 11), '#fff86a', null, K, 5); fillP(ctx, rrP(-50, -4, 100, 8, 4), '#ffffff'); ctx.restore();
    }
    // speed lines behind the hero
    ctx.strokeStyle = 'rgba(255,255,255,0.7)'; ctx.lineWidth = 6; ctx.lineCap = 'round';
    for (const [y, l] of [[540, 120], [620, 180], [700, 100], [780, 150]]) { ctx.beginPath(); ctx.moveTo(380 - l, y); ctx.lineTo(380, y); ctx.stroke(); }
    // ---------- HUD ----------
    // boss bar
    cel(ctx, rrP(560, 40, 800, 52, 14), '#2a1438', null, K, LW);
    fillP(ctx, rrP(572, 52, 470, 28, 8), '#ff3a3a'); fillP(ctx, rrP(572, 52, 470, 10, 6), '#ff9a8a');
    htext(ctx, 'SCRAPJAW', 960, 140, { size: 44, weight: 900, fill: '#ffef3a', stroke: K, lw: 12, align: 'center', italic: true });
    // P1 panel
    htext(ctx, '1UP', 40, 82, { size: 48, weight: 900, fill: '#3aff6a', stroke: K, lw: 12, italic: true });
    htext(ctx, '0048 250', 150, 82, { size: 48, weight: 900, fill: '#ffffff', stroke: K, lw: 12, italic: true });
    for (let i = 0; i < 3; i++) { const x = 64 + i * 66, y = 140; cel(ctx, ellP(x, y, 26, 26), '#ffb48a', null, K, 6); cel(ctx, polyP([[x - 18, y - 16], [x - 6, y - 44], [x + 2, y - 22], [x + 14, y - 46], [x + 18, y - 14]]), '#3aff6a', null, K, 5); }
    cel(ctx, rrP(1620, 40, 260, 110, 20), '#2a1438', null, K, LW);
    cel(ctx, rrP(1640, 60, 100, 70, 14), '#9a5aff', '#6a2ad0', K, 6);
    for (const a of [-0.45, 0, 0.45]) { ctx.save(); ctx.translate(1666, 95); ctx.rotate(a); fillP(ctx, polyP([[0, -4], [38, -4], [38, -11], [52, 0], [38, 11], [38, 4], [0, 4]]), '#fff'); ctx.restore(); }
    htext(ctx, 'x 46', 1760, 112, { size: 44, weight: 900, fill: '#fff', stroke: K, lw: 10, italic: true });
  }
};
