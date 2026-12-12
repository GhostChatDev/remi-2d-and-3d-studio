// 01 Precision platformer — 16-bit pixel, 320x180 base, x6 nearest-neighbour
GENRES['01'] = {
  draw(ctx) {
    const w = 320, h = 180, r = RNG(11);
    const OL = '#140f22';
    const C = {
      sky: ['#2b1d4e', '#4a2d6e', '#8a3f7a', '#d0607a', '#f59a6a'],
      far: '#5a3a78', far2: '#6c4685', mid: '#3a2a5e', mid2: '#46356e', near: '#241a3c', near2: '#2f2450',
      st0: '#262c48', st1: '#3d4a6e', st2: '#5a6c94', st3: '#8aa0c0',
      g0: '#2f7a3e', g1: '#52b04a', g2: '#a6e05a',
      sp0: '#7a1e3a', sp1: '#d63a4a', sp2: '#ff8a5a', sp3: '#ffd8a0',
      skin: '#ffc8a0', skin2: '#d88a70', jk: '#2ec4b6', jk2: '#17807e', sc: '#ff3c5a', sc2: '#a81e46', hat: '#ffb020', hat2: '#c86a1a', boot: '#3a2a3a',
      gem: '#7af0ff', gem2: '#2aa0e0', gem3: '#ffffff', flag: '#ffe14a', flag2: '#e08a1a', pole: '#c8c0d8', white: '#fff4e0',
    };
    const pb = new PB(w, h);
    // sky (dithered bands)
    pb.vgrad(0, 0, w, 130, C.sky);
    // sun low on the horizon
    // far mountains (scroll 0.1)
    const far = []; for (let x = 0; x <= w; x += 4) far.push([x, 84 + Math.sin(x * 0.03) * 14 + Math.sin(x * 0.11) * 5]);
    pb.poly([[0, 180], ...far, [w, 180]], C.far);
    for (let x = 0; x < w; x++) { const y = 84 + Math.sin(x * 0.03) * 14 + Math.sin(x * 0.11) * 5; if (Math.sin(x * 0.03) < -0.2) pb.rect(x, Math.round(y), 1, 2, C.far2); }
    // snow caps on far peaks
    for (let x = 0; x < w; x++) { const y = 84 + Math.sin(x * 0.03) * 14 + Math.sin(x * 0.11) * 5; if (y < 76) pb.rect(x, Math.round(y), 1, Math.round(77 - y), '#d0607a'); }
    // mid: pine trees (scroll 0.4)
    for (let i = 0; i < 18; i++) {
      const x = i * 19 + (r() * 8 | 0), base = 132 + (r() * 10 | 0), th = 30 + (r() * 22 | 0);
      pb.poly([[x, base - th], [x - 9, base], [x + 9, base]], C.mid);
      pb.poly([[x, base - th], [x - 3, base - th + 10], [x, base - th + 9]], C.mid2);
    }
    pb.rect(0, 136, w, 50, C.mid);
    // near background: ruined columns (scroll 0.7)
    for (const [x, top] of [[18, 70], [112, 52], [196, 64], [292, 44]]) {
      pb.rect(x, top, 14, 140, C.near); pb.rect(x, top, 3, 140, C.near2);
      for (let y = top + 8; y < 180; y += 12) pb.rect(x, y, 14, 1, '#1c1430');
      pb.rect(x - 2, top - 3, 18, 4, C.near2);
    }
    // ---- play layer ----
    const play = new PB(w, h);
    function block(x, y, top, left, right) {
      play.rect(x, y, 16, 16, C.st1);
      play.rect(x, y, 16, 1, C.st2); play.rect(x, y, 1, 16, C.st2);
      play.rect(x + 15, y, 1, 16, C.st0); play.rect(x, y + 15, 16, 1, C.st0);
      // bricks
      const o = ((y / 16) & 1) * 8;
      play.rect(x, y + 7, 16, 1, C.st0); play.rect(x + ((4 + o) % 16), y + 1, 1, 6, C.st0); play.rect(x + ((12 + o) % 16), y + 8, 1, 7, C.st0);
      play.px(x + 2, y + 2, C.st3); play.px(x + 3, y + 2, C.st2);
      if (top) { play.rect(x, y, 16, 3, C.g1); play.rect(x, y, 16, 1, C.g2); for (let i = 0; i < 16; i += 3) play.rect(x + i + 1, y + 3, 1, 1 + ((i * 7 + x) % 3 ? 1 : 2), C.g0); }
      if (left) play.rect(x, y, 1, 16, C.st3);
    }
    const grid = (x0, x1, y0, y1) => { for (let x = x0; x < x1; x += 16) for (let y = y0; y < y1; y += 16) block(x, y, y === y0, x === x0, x === x1 - 16); };
    grid(0, 96, 128, 192);        // start ledge
    grid(96, 192, 160, 192);      // pit floor
    grid(176, 224, 112, 128);     // floating step
    grid(224, 320, 96, 192);      // goal ledge
    grid(96, 176, 0, 32);         // ceiling overhang
    // spikes: floor pit and ceiling
    function spikeUp(x, y) { play.poly([[x, y + 8], [x + 4, y], [x + 8, y + 8]], C.sp1); play.poly([[x + 4, y], [x + 4, y + 8], [x + 1, y + 8]], C.sp2); play.px(x + 4, y + 1, C.sp3); play.rect(x, y + 7, 8, 1, C.sp0); }
    function spikeDown(x, y) { play.poly([[x, y], [x + 4, y + 8], [x + 8, y]], C.sp1); play.poly([[x, y], [x + 4, y + 8], [x + 3, y]], C.sp2); play.px(x + 4, y + 6, C.sp3); play.rect(x, y, 8, 1, C.sp0); }
    for (let x = 96; x < 176; x += 8) spikeUp(x, 152);
    for (let x = 100; x < 172; x += 8) spikeDown(x, 32);
    // crumbling block (cracked) on the step
    play.rect(184, 112, 2, 3, C.st0); play.line(196, 113, 200, 120, C.st0); play.line(200, 120, 197, 126, C.st0);
    // checkpoint flag (lit)
    play.rect(262, 60, 2, 36, C.pole); play.rect(263, 60, 1, 36, '#8a80a0');
    play.poly([[264, 61], [284, 66], [264, 74]], C.flag); play.poly([[264, 68], [284, 66], [264, 74]], C.flag2);
    play.disc(263, 59, 2.5, C.white);
    play.rect(256, 92, 14, 4, C.st2); play.rect(256, 92, 14, 1, C.st3);
    // collectible: a winged star-shard
    function shard(x, y) {
      play.poly([[x, y - 6], [x + 4, y], [x, y + 6], [x - 4, y]], C.gem); play.poly([[x, y - 6], [x, y + 6], [x + 4, y]], C.gem2); play.px(x - 1, y - 2, C.gem3);
      play.poly([[x - 5, y - 1], [x - 11, y - 5], [x - 9, y + 1]], C.white); play.poly([[x + 5, y - 1], [x + 11, y - 5], [x + 9, y + 1]], C.white);
    }
    shard(204, 78);
    const playO = play.outline(OL);
    // ---- actors ----
    let act = new PB(w, h);
    function hero(x, y, ghost) {
      const k = ghost ? (c => ghost) : (c => c);
      // scarf trailing back
      act.poly([[x + 6, y + 10], [x - 7, y + 6], [x - 9, y + 9], [x - 4, y + 10], [x - 8, y + 13], [x + 5, y + 13]], k(C.sc));
      if (!ghost) act.poly([[x - 7, y + 6], [x - 9, y + 9], [x - 4, y + 10], [x - 8, y + 13], [x - 6, y + 13]], C.sc2);
      // legs tucked
      act.rect(x + 9, y + 18, 5, 3, k(C.jk2)); act.rect(x + 11, y + 20, 5, 3, k(C.boot));
      act.rect(x + 3, y + 18, 4, 4, k(C.jk2)); act.rect(x + 1, y + 21, 5, 3, k(C.boot));
      // body
      act.rect(x + 4, y + 11, 9, 8, k(C.jk)); if (!ghost) { act.rect(x + 11, y + 11, 2, 8, C.jk2); act.rect(x + 4, y + 11, 1, 7, '#7af0e0'); }
      // arms: front arm up and forward, back arm down
      act.rect(x + 12, y + 8, 3, 5, k(C.jk)); act.rect(x + 13, y + 6, 3, 3, k(C.skin));
      act.rect(x + 1, y + 13, 4, 3, k(C.jk2)); act.rect(x - 1, y + 14, 2, 2, k(C.skin));
      // head
      act.disc(x + 9, y + 6.5, 5.5, k(C.skin));
      if (!ghost) { act.rect(x + 12, y + 7, 2, 3, C.skin2); }
      // hat
      act.ell(x + 8.5, y + 3.2, 6.2, 3.4, k(C.hat)); act.rect(x + 3, y + 3, 12, 2, k(C.hat));
      if (!ghost) { act.rect(x + 3, y + 4, 12, 1, C.hat2); act.disc(x + 3, y + 0.5, 1.8, C.white); }
      if (!ghost) { act.rect(x + 11, y + 6, 1, 2, OL); act.px(x + 12, y + 8, '#ff8a8a'); }
    }
    hero(144, 62);
    const actO = act.outline(OL);
    // dash afterimages along the arc, drawn through a checkerboard
    const gh = new PB(w, h); const keep = act; 
    act = gh; hero(114, 86, '#d0607a'); hero(129, 73, '#ffd8a0'); act = keep;
    // ---- foreground + particles ----
    const fx = new PB(w, h);
    for (let i = 0; i < 30; i++) { const x = r() * w | 0, y = r() * 150 | 0; fx.px(x, y, r() < 0.5 ? '#ffd8a0' : '#d0a0c0'); }
    // dust puff where the hero jumped from
    for (const [dx, dy, rr] of [[86, 124, 3], [80, 125, 2], [92, 125, 2]]) fx.disc(dx, dy, rr, '#e8d8e8');
    // dark foreground grass tufts (scroll 1.2)
    for (let x = -4; x < w; x += 7) { const hh = 4 + (r() * 9 | 0); if (x > 70 && x < 250) continue; fx.poly([[x, 180], [x + 3, 180 - hh], [x + 6, 180]], '#0d0a18'); }
    // ---- HUD (pixel font) ----
    const hud = new PB(w, h);
    // death counter: skull badge
    hud.rect(4, 4, 36, 13, '#140f22'); hud.rect(5, 5, 34, 11, '#2b2246');
    hud.disc(12, 9.5, 4, C.white); hud.rect(10, 12, 5, 3, C.white); hud.px(10, 9, OL); hud.px(13, 9, OL); hud.px(11, 13, OL); hud.px(13, 13, OL);
    ptext(hud, '37', 20, 8, C.white);
    // gems and room
    hud.rect(250, 4, 66, 13, '#140f22'); hud.rect(251, 5, 64, 11, '#2b2246');
    hud.poly([[257, 6], [261, 10], [257, 14], [253, 10]], C.gem); hud.poly([[257, 6], [257, 14], [261, 10]], C.gem2);
    ptext(hud, '2/5', 264, 8, C.white); ptext(hud, '3-07', 292, 8, C.flag);
    pb.draw(playO); pb.drawChecker(gh); pb.draw(actO); pb.draw(fx); pb.draw(hud);
    pb.snap(['#140f22','#241a3c','#2f2450','#3a2a5e','#46356e','#5a3a78','#2b1d4e','#4a2d6e','#8a3f7a','#d0607a','#f59a6a','#262c48','#3d4a6e','#5a6c94','#8aa0c0','#2f7a3e','#52b04a','#a6e05a','#7a1e3a','#d63a4a','#ff8a5a','#ffd8a0','#ffc8a0','#2ec4b6','#17807e','#ff3c5a','#ffb020','#c86a1a','#7af0ff','#2aa0e0','#fff4e0','#ffe14a']);
    pb.present(ctx);
    this.info = 'colours=' + pb.countColours();
  }
};
