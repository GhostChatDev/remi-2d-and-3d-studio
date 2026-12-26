/* The drawing paper over the running game: a grid, a marker, one finger or the mouse draws, two fingers or the hand move the picture; keys do it too.
     var paper = Remi.paper.begin({canvas, draw(cells, sign, first), pan(x, y), end()}); paper.sign = '#'; paper.show(room, corner) */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, T = 24, W = 480, H = 270;

  function begin(o) {
    var canvas = o.canvas, g = canvas.getContext('2d'), me = { sign: '#', on: false }, corner = { x: 0, y: 306 }, room = null, marker = null, keys = false, down = null, last = null, fingers = {}, held = null, bad = null;
    var limit = function (v, high) { return Math.min(Math.max(v, 0), high); };
    var tile = function (e) { var r = canvas.getBoundingClientRect(); return { x: Math.floor((corner.x + (e.clientX - r.left) * W / r.width) / T), y: Math.floor((corner.y + (e.clientY - r.top) * H / r.height) / T) }; };

    function paint() {
      if (!me.on || !room) return;
      var r = canvas.getBoundingClientRect(), k = Math.min(devicePixelRatio || 1, 2), w = Math.round(r.width * k), h = Math.round(r.height * k);
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
      var z = w / W, x, y;
      g.clearRect(0, 0, w, h);
      g.strokeStyle = 'rgba(255,243,217,0.16)'; g.lineWidth = Math.max(1, z * 0.6); g.beginPath();
      for (x = -(corner.x % T); x <= W; x += T) { g.moveTo(x * z, 0); g.lineTo(x * z, h); }
      for (y = -(corner.y % T); y <= H; y += T) { g.moveTo(0, y * z); g.lineTo(w, y * z); }
      g.stroke();
      room.forEach(function (line, j) { ['P', 'G'].forEach(function (c) { var i = line.indexOf(c); if (i >= 0) flag(i, j, c, z); }); });
      if (marker) {
        var mx = (marker.x * T - corner.x) * z, my = (marker.y * T - corner.y) * z;
        g.strokeStyle = me.sign === '.' ? '#ffa659' : '#86db93'; g.lineWidth = 2.5 * k; g.strokeRect(mx + 1, my + 1, T * z - 2, T * z - 2);
        g.fillStyle = me.sign === '.' ? 'rgba(255,166,89,0.25)' : 'rgba(134,219,147,0.25)'; g.fillRect(mx, my, T * z, T * z);
      }
      if (bad) { g.strokeStyle = '#ff7a5c'; g.lineWidth = 3 * k; g.strokeRect((bad.x * T - corner.x) * z, (bad.y * T - corner.y) * z, T * z, T * z); }
    }
    function flag(i, j, c, z) {
      var x = (i * T - corner.x) * z, y = (j * T - corner.y) * z, s = T * z;
      g.strokeStyle = c === 'P' ? '#86db93' : '#ffc24b'; g.lineWidth = Math.max(2, z * 1.4); g.setLineDash([s / 5, s / 7]); g.strokeRect(x + 1, y + 1, s - 2, s - 2); g.setLineDash([]);
      g.fillStyle = 'rgba(16,36,31,0.8)'; var word = c === 'P' ? 'Start' : 'The light', px = Math.max(11 * (devicePixelRatio > 1 ? 2 : 1), z * 9);
      g.font = '600 ' + px + 'px "Inter Variable", system-ui, sans-serif'; var wide = g.measureText(word).width + px; g.fillRect(x + s / 2 - wide / 2, y + s + 3, wide, px * 1.5);
      g.fillStyle = c === 'P' ? '#c9f2b4' : '#ffe28a'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(word, x + s / 2, y + s + 3 + px * 0.8);
    }
    function pan(dx, dy) { corner = { x: Math.round(limit(corner.x + dx, (room ? room[0].length : 60) * T - W)), y: Math.round(limit(corner.y + dy, 24 * T - H)) }; o.pan(corner.x, corner.y); paint(); }
    function stop() { if (down) { down = null; last = null; o.end(); } held = null; }
    // A finger's first block waits a moment: comes a second finger, the paper is moved and nothing is drawn.
    var first = null;
    function lay() { if (!first) return; var f = first; first = null; clearTimeout(f.wait); o.draw([f.cell], f.sign, true); paint(); }
    function unlay() { if (!first) return; clearTimeout(first.wait); first = null; down = null; last = null; }

    canvas.addEventListener('pointerdown', function (e) {
      e.preventDefault(); canvas.focus({ preventScroll: true }); keys = false;
      fingers[e.pointerId] = { x: e.clientX, y: e.clientY };
      try { canvas.setPointerCapture(e.pointerId); } catch (x) { /* gone already */ }
      if (Object.keys(fingers).length > 1) { unlay(); stop(); return; }
      if (me.sign === 'hand' || e.button === 1) { held = { x: e.clientX, y: e.clientY }; return; }
      down = tile(e); last = down; marker = down;
      if (e.pointerType === 'touch') { first = { cell: [down.x, down.y], sign: me.sign, wait: setTimeout(lay, 120) }; paint(); return; }
      o.draw([[down.x, down.y]], e.button === 2 ? '.' : me.sign, true); paint();
    });
    canvas.addEventListener('pointermove', function (e) {
      var f = fingers[e.pointerId], k = W / canvas.getBoundingClientRect().width, many = Object.keys(fingers).length;
      if (f && (many > 1 || held)) { pan(-(e.clientX - f.x) * k / many, -(e.clientY - f.y) * k / many); fingers[e.pointerId] = { x: e.clientX, y: e.clientY }; return; }
      var at = tile(e); marker = me.sign === 'hand' ? null : at;
      if (down && (at.x !== last.x || at.y !== last.y)) { lay(); o.draw(Remi.room.line(last.x, last.y, at.x, at.y).slice(1), e.buttons === 2 ? '.' : me.sign, false); last = at; }
      paint();
    });
    ['pointerup', 'pointercancel'].forEach(function (w) { canvas.addEventListener(w, function (e) { delete fingers[e.pointerId]; if (w === 'pointerup') lay(); else unlay(); stop(); if (e.pointerType !== 'mouse') { marker = null; paint(); } }); });
    canvas.addEventListener('pointerleave', function () { if (!down && !keys) { marker = null; paint(); } });
    canvas.addEventListener('contextmenu', function (e) { e.preventDefault(); });
    canvas.addEventListener('wheel', function (e) { e.preventDefault(); pan(e.shiftKey ? e.deltaY : e.deltaX, e.shiftKey ? 0 : e.deltaY); }, { passive: false });
    canvas.addEventListener('keydown', function (e) {
      var way = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.key];
      if (way) {
        e.preventDefault(); keys = true;
        if (!marker) marker = { x: Math.floor((corner.x + W / 2) / T), y: Math.floor((corner.y + H / 2) / T) };
        else marker = { x: limit(marker.x + way[0], room[0].length - 1), y: limit(marker.y + way[1], 23) };
        var x = marker.x * T, y = marker.y * T;
        pan(Math.min(x - T - corner.x, 0) + Math.max(x + 2 * T - corner.x - W, 0), Math.min(y - T - corner.y, 0) + Math.max(y + 2 * T - corner.y - H, 0));
        if (e.shiftKey && me.sign !== 'hand') o.draw([[marker.x, marker.y]], me.sign, false);
      } else if ((e.key === ' ' || e.key === 'Enter') && marker && me.sign !== 'hand') { e.preventDefault(); o.draw([[marker.x, marker.y]], me.sign, true); o.end(); paint(); }
    });
    new ResizeObserver(paint).observe(canvas);

    me.pan = pan;
    me.corner = function () { return corner; };
    me.show = function (r, at) { room = r || room; if (at) corner = { x: at.x, y: at.y }; paint(); };
    me.warn = function (x, y) { bad = { x: x, y: y }; paint(); setTimeout(function () { bad = null; paint(); }, 500); };
    me.open = function (on) { me.on = on; canvas.hidden = !on; marker = null; fingers = {}; unlay(); stop(); paint(); };
    return me;
  }

  /** The whole room as a small map. */
  function map(canvas, room, ramp, corner, seen) {
    var k = 5, g = canvas.getContext('2d'); canvas.width = room[0].length * k; canvas.height = 24 * k;
    g.fillStyle = ramp[4]; g.fillRect(0, 0, canvas.width, canvas.height);
    if (seen) { g.fillStyle = 'rgba(134,219,147,0.55)'; seen.forEach(function (s) { g.fillRect(s[1] * k, s[0] * k + k - 2, (s[2] - s[1] + 1) * k, 2); }); }
    room.forEach(function (line, y) { for (var x = 0; x < line.length; x++) {
      var c = line[x];
      if (c === '#') { g.fillStyle = ramp[1]; g.fillRect(x * k, y * k, k, k); if (y && room[y - 1][x] !== '#') { g.fillStyle = ramp[7]; g.fillRect(x * k, y * k, k, 1); } }
      else if (c === '-') { g.fillStyle = ramp[8]; g.fillRect(x * k, y * k, k, 2); }
      else if (c === '^') { g.fillStyle = '#ff8a68'; g.fillRect(x * k + 1, y * k + 2, k - 2, k - 2); }
      else if (c === 'o') { g.fillStyle = '#ffd15c'; g.fillRect(x * k + 1, y * k + 1, 3, 3); }
      else if (c === 'f') { g.fillStyle = '#e04848'; g.fillRect(x * k, (y - 2) * k + 2, k, 3 * k - 2); }
      else if (c === 'y') { g.fillStyle = '#b8b0e0'; g.fillRect(x * k - 2, y * k, k + 4, 3); g.fillRect(x * k, y * k + 2, k, 3); }
      else if (c === 'r') { g.fillStyle = '#ff7a5c'; g.fillRect(x * k - 3, (y - 1) * k, k + 6, 2 * k); }
      else if (c === 'j' || c === 'k') { g.fillStyle = c === 'j' ? '#8fe4ff' : '#ffb86a'; g.beginPath(); g.arc((x + 0.5) * k, (y + 0.2) * k, 1.6 * k, 0, 7); g.fill(); g.fillStyle = '#ffffff'; g.fillRect(x * k + 1, y * k - 1, 3, 3); }
      else if (c === 's') { g.fillStyle = '#e8697a'; g.fillRect(x * k - 2, y * k + 1, k + 4, 2); g.fillRect(x * k - 1, y * k + 3, 1, 2); g.fillRect(x * k + k, y * k + 3, 1, 2); }
      else if (c === 'B') { g.fillStyle = '#ff7a5c'; g.beginPath(); g.arc((x + 0.5) * k, (y - 1.5) * k, 2.5 * k, 0, 7); g.fill(); g.fillStyle = '#fff3d9'; g.fillRect(x * k - 3, (y - 2) * k, 4, 3); g.fillRect(x * k + 4, (y - 2) * k, 4, 3); }
      else if (c === 'P') { g.fillStyle = '#4db87a'; g.fillRect(x * k - 1, (y - 2) * k, k + 2, 3 * k); g.fillStyle = '#fff6e4'; g.fillRect(x * k + 1, (y - 2) * k + 2, 3, 3); }
      else if (c === 'G') { g.fillStyle = 'rgba(255,209,92,0.35)'; g.beginPath(); g.arc((x + 0.5) * k, y * k, 2.6 * k, 0, 7); g.fill(); g.fillStyle = '#ffd15c'; g.beginPath(); g.arc((x + 0.5) * k, y * k, 1.2 * k, 0, 7); g.fill(); }
    } });
    if (corner) { g.strokeStyle = '#fff3d9'; g.lineWidth = 2; g.strokeRect(corner.x / T * k + 1, corner.y / T * k + 1, W / T * k - 2, H / T * k - 2); }
  }

  Remi.paper = { begin: begin, map: map };
})(globalThis);
