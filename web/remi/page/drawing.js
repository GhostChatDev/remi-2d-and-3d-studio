/* A drawing becomes a thing of the game: small, few colours, a dark line round it, as text in remi.json (choices.js, things).
     make(image, high)     {width, height, data: RGBA} -> {name, colours, rows}, or null when nothing is on it. The same picture gives the same thing, everywhere: only sums, no canvas.
     read(url)             promise of such an image, from a data: address of a PNG
     beside(game, thing)   {x, y}: a free place near the hero, or null
     moved(game, i, by)    all things, the one with this number so many tiles further on, on the ground there
     paint(canvas, thing)  shows it
   Who sends drawings: ghost.js. Who asks the person: app.js. A drawing never goes into a game before somebody has seen it and said yes. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var LINE = [16, 20, 42], INKS = 14, LARGEST = 1024;

  var far = function (d, i, c) { var r = d[i] - c[0], g = d[i + 1] - c[1], b = d[i + 2] - c[2]; return r * r + g * g + b * b; };

  /** Paper is no part of the drawing: from the edge inwards everything goes that has the colour of the four corners. */
  function cut(im) {
    var w = im.width, h = im.height, d = new Uint8ClampedArray(im.data), corners = [0, w - 1, (h - 1) * w, h * w - 1], c = [0, 0, 0], list = [], at, i, x, y;
    if (corners.some(function (p) { return d[p * 4 + 3] < 128; })) return d;
    corners.forEach(function (p) { for (var k = 0; k < 3; k++) c[k] += d[p * 4 + k] / 4; });
    if (corners.some(function (p) { return far(d, p * 4, c) > 1600; })) return d;      // a picture up to its edge
    var gone = new Uint8Array(w * h), look = function (p) { if (!gone[p] && far(d, p * 4, c) <= 1600) { gone[p] = 1; list.push(p); } };
    for (x = 0; x < w; x++) { look(x); look((h - 1) * w + x); }
    for (y = 0; y < h; y++) { look(y * w); look(y * w + w - 1); }
    for (at = 0; at < list.length; at++) {
      i = list[at]; x = i % w; d[i * 4 + 3] = 0;
      if (x > 0) look(i - 1); if (x < w - 1) look(i + 1); if (i >= w) look(i - w); if (i < (h - 1) * w) look(i + w);
    }
    return d;
  }

  /** The part that is drawn on: [left, top, right, bottom], or null. */
  function frame(d, w, h) {
    var a = [w, h, -1, -1], n = 0;
    for (var y = 0; y < h; y++) for (var x = 0; x < w; x++) if (d[(y * w + x) * 4 + 3] >= 128) { n++; a[0] = Math.min(a[0], x); a[1] = Math.min(a[1], y); a[2] = Math.max(a[2], x); a[3] = Math.max(a[3], y); }
    return n < 4 ? null : a;
  }

  /** Smaller: each px is the middle of all that lie under it. What is mostly paper stays empty. */
  function shrink(d, w, box, tw, th) {
    var out = [], bw = box[2] - box[0] + 1, bh = box[3] - box[1] + 1;
    for (var y = 0; y < th; y++) for (var x = 0; x < tw; x++) {
      var x0 = box[0] + Math.floor(x * bw / tw), x1 = box[0] + Math.max(Math.floor((x + 1) * bw / tw), Math.floor(x * bw / tw) + 1), y0 = box[1] + Math.floor(y * bh / th), y1 = box[1] + Math.max(Math.floor((y + 1) * bh / th), Math.floor(y * bh / th) + 1);
      var s = [0, 0, 0], a = 0;
      for (var v = y0; v < y1; v++) for (var u = x0; u < x1; u++) { var i = (v * w + u) * 4, m = d[i + 3]; a += m; s[0] += d[i] * m; s[1] += d[i + 1] * m; s[2] += d[i + 2] * m; }
      out.push(a * 2 >= 255 * (y1 - y0) * (x1 - x0) * 0.8 ? [s[0] / a, s[1] / a, s[2] / a] : null);
    }
    return out;
  }

  /** At most `most` colours: the commonest, then always the one that is worst served, then some rounds in which each moves to the middle of its own. */
  function inks(cells, most) {
    var px = cells.filter(Boolean), gap = function (a, b) { var r = a[0] - b[0], g = a[1] - b[1], l = a[2] - b[2]; return 3 * r * r + 5 * g * g + 2 * l * l; }, c = [], near = px.map(function () { return Infinity; });
    var bins = {}, best = null; px.forEach(function (p) { var k = p.map(function (v) { return v >> 5; }).join(); bins[k] = (bins[k] || 0) + 1; if (best === null || bins[k] > bins[best.k]) best = { k: k, p: p }; });
    for (var next = best.p; c.length < most; ) {
      c.push(next.slice()); var worst = -1, w = 0; px.forEach(function (p, i) { near[i] = Math.min(near[i], gap(p, next)); if (near[i] > w) { w = near[i]; worst = i; } });
      if (w < 900) break;
      next = px[worst];
    }
    for (var round = 0; round < 8; round++) {
      var sum = c.map(function () { return [0, 0, 0, 0]; });
      px.forEach(function (p) { var k = pick(p, c, gap); sum[k][0] += p[0]; sum[k][1] += p[1]; sum[k][2] += p[2]; sum[k][3]++; });
      c = c.map(function (old, k) { return sum[k][3] ? [sum[k][0] / sum[k][3], sum[k][1] / sum[k][3], sum[k][2] / sum[k][3]] : old; });
    }
    c = c.map(function (v) { return v.map(Math.round); });
    return { colours: c, of: function (p) { return pick(p, c, gap); } };
  }
  function pick(p, c, gap) { var k = 0, b = Infinity; c.forEach(function (v, i) { var g = gap(p, v); if (g < b) { b = g; k = i; } }); return k; }

  function make(im, high) {
    if (!im || !(im.width > 0) || !(im.height > 0) || im.width > LARGEST || im.height > LARGEST) return null;
    var w = im.width, d = cut(im), box = frame(d, w, im.height); if (!box) return null;
    var most = Remi.all.things.px - 2, bw = box[2] - box[0] + 1, bh = box[3] - box[1] + 1, k = Math.min((high || 48) / bh, most / bw, most / bh, 1), tw = Math.max(Math.round(bw * k), 1), th = Math.max(Math.round(bh * k), 1);
    var cells = shrink(d, w, box, tw, th); if (!cells.some(Boolean)) return null;
    var ink = inks(cells, INKS), used = {}, colours = [], sign = function (c) { var key = c.map(function (v) { return (v < 16 ? '0' : '') + v.toString(16); }).join(''); if (!(key in used)) { used[key] = colours.length.toString(16); colours.push(key); } return used[key]; };
    var at = function (x, y) { return x >= 0 && y >= 0 && x < tw && y < th && cells[y * tw + x] || null; }, rows = [];
    for (var y = -1; y <= th; y++) {
      var row = '';
      for (var x = -1; x <= tw; x++) { var c = at(x, y); row += c ? sign(ink.colours[ink.of(c)]) : at(x - 1, y) || at(x + 1, y) || at(x, y - 1) || at(x, y + 1) ? sign(LINE) : '.'; }      // the line, as all people of our games have it
      rows.push(row);
    }
    return { name: 'Drawing', colours: colours, rows: rows };
  }

  function read(url) {
    return new Promise(function (fine, bad) {
      var img = new Image();
      img.onload = function () {
        if (!img.naturalWidth || img.naturalWidth > LARGEST || img.naturalHeight > LARGEST) { bad(new Error('size')); return; }
        var c = document.createElement('canvas'), g; c.width = img.naturalWidth; c.height = img.naturalHeight; g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(img, 0, 0);
        try { fine(g.getImageData(0, 0, c.width, c.height)); } catch (e) { bad(e); }
      };
      img.onerror = function () { bad(new Error('no picture')); }; img.src = url;
    });
  }

  /** Where there is ground and nothing else yet, wide enough for it: first some steps before him, where he looks. */
  function beside(game, thing) {
    var room = game.room, tile = Remi.all.room.tile, wide = thing.rows[0].length, half = Math.ceil((wide / tile - 1) / 2), y = room.findIndex(function (l) { return l.indexOf('P') >= 0; }), x = y < 0 ? -1 : room[y].indexOf('P');
    var free = function (n, v) {
      if (v < 1 || v + 1 >= room.length || (game.things || []).some(function (t) { return t.y === v && Math.abs(t.x - n) * tile < (t.rows[0].length + wide) / 2 + 6; })) return false;
      for (var k = Math.min(n - half, n); k <= Math.max(n + half, n); k++) if (k < 1 || k > room[0].length - 2 || '.oabcdeh'.indexOf(room[v][k]) < 0 || '#-'.indexOf(room[v + 1][k]) < 0) return false;
      return true;
    };
    for (var k = 1; k < room[0].length * 2 && y >= 0; k++) for (var up = 0; up < 4; up++) { var n = x + (k % 3 ? 2 + k - Math.floor(k / 3) : -1 - k / 3); if (free(n, y - up)) return { x: n, y: y - up }; }      // twice before him, once behind him
    return null;
  }

  /** All of them, with this one so many tiles further on: on the ground there, the nearest one above or below. */
  function moved(game, which, by) {
    return game.things.map(function (t, i) {
      if (i !== which) return t;
      var room = game.room, x = Math.min(Math.max(t.x + by, 1), room[0].length - 2), best = t.y, near = Infinity;
      for (var y = 1; y < room.length - 1; y++) if ('#^'.indexOf(room[y][x]) < 0 && '#-'.indexOf(room[y + 1][x]) >= 0 && Math.abs(y - t.y) < near) { near = Math.abs(y - t.y); best = y; }
      return Object.assign({}, t, { x: x, y: best });
    });
  }

  function paint(canvas, thing) {
    var g = canvas.getContext('2d'); canvas.width = thing.rows[0].length; canvas.height = thing.rows.length;
    thing.rows.forEach(function (r, y) { r.split('').forEach(function (c, x) { if (c !== '.') { g.fillStyle = '#' + thing.colours[parseInt(c, 16)]; g.fillRect(x, y, 1, 1); } }); });
    return canvas;
  }

  Remi.drawing = { make: make, read: read, beside: beside, moved: moved, paint: paint };
  if (node) module.exports = Remi.drawing;
})(typeof globalThis !== 'undefined' ? globalThis : this);
