// The judge's eye for pixels: the black frame, how large one dot of the drawing is, blur, mixed sizes and the number of shades.
// A picture here is { w, h, d }: d holds four bytes a pixel. Numbers are calibrated on pictures of the studio (see judge.mjs).

const STRONG = 24;                             // sum of the three colours: a smaller step is light or noise, not the edge of a dot
const step = (d, i, j) => Math.abs(d[i] - d[j]) + Math.abs(d[i + 1] - d[j + 1]) + Math.abs(d[i + 2] - d[j + 2]);
const same = (d, i, j) => Math.abs(d[i] - d[j]) < 7 && Math.abs(d[i + 1] - d[j + 1]) < 7 && Math.abs(d[i + 2] - d[j + 2]) < 7;

/** Rows and columns of one single colour at the four edges; edge = how much of the best side of what lies inside begins with a step, not softly. */
export function frame({ w, h, d }) {
  const row = (y, q) => { for (let x = 0; x < w; x++) if (!same(d, (y * w + x) * 4, q)) return false; return true; };
  let top = 0; while (top < h / 2 && row(top, 0)) top++;
  let bottom = 0; while (bottom < h / 2 && row(h - 1 - bottom, (h * w - 1) * 4)) bottom++;
  const col = (x, q) => { for (let y = top; y < h - bottom; y++) if (!same(d, (y * w + x) * 4, q)) return false; return true; };
  let left = 0; while (left < w / 2 && col(left, top * w * 4)) left++;
  let right = 0; while (right < w / 2 && col(w - 1 - right, (top * w + w - 1) * 4)) right++;
  const one = same(d, 0, (h * w - 1) * 4) && same(d, 0, (top * w + w - 1) * 4);
  const other = (n, at, by) => { let k = 0; for (let i = 0; i < n; i++) if (step(d, at(i), at(i) + by * 4) > 12) k++; return n > 0 ? k / n : 0; }, W = w - left - right, H = h - top - bottom;
  const edge = Math.max(left && other(H, (i) => ((top + i) * w + left) * 4, -1), right && other(H, (i) => ((top + i) * w + w - 1 - right) * 4, 1), top && other(W, (i) => (top * w + left + i) * 4, -w), bottom && other(W, (i) => ((h - 1 - bottom) * w + left + i) * 4, w));
  return { left, right, top, bottom, one, edge, light: Math.max(d[0], d[1], d[2]) };
}

/** Which part of the strong edges lies on lines s pixels apart, for the best start; per direction. */
function lines(p, s, count) {
  const share = (list) => { const by = new Float64Array(s); let all = 0; list.forEach((v, i) => { by[i % s] += v; all += v; }); const best = Math.max(...by); return { part: all ? best / all : 0, from: by.indexOf(best) }; };
  return [share(count.cols), share(count.rows)];
}

function edges({ w, h, d }) {
  const cols = new Float64Array(w), rows = new Float64Array(h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = (y * w + x) * 4;
    if (x && step(d, i, i - 4) > STRONG) cols[x]++;
    if (y && step(d, i, i - w * 4) > STRONG) rows[y]++;
  }
  return { cols, rows, all: cols.reduce((a, v) => a + v, 0) + rows.reduce((a, v) => a + v, 0) };
}

/** How often colours bend, along one direction: a picture that was enlarged bends at the edges of its old dots only. */
function bends({ w, h, d }, down) {
  const n = down ? h : w, m = down ? w : h, st = (down ? w : 1) * 4, out = new Float64Array(n);
  for (let j = 0; j < m; j++) for (let i = 1; i < n - 1; i++) {
    const o = (down ? i * w + j : j * w + i) * 4;
    let s = 0; for (let c = o; c < o + 3; c++) s += Math.abs(2 * d[c] - d[c - st] - d[c + st]);
    out[i] += Math.min(s, 60) / m;
  }
  return out;
}

/** The strongest beat in a row of numbers: every how many pixels, how strong, and how far above all others. */
function beat(v) {
  const n = v.length, pre = new Float64Array(n + 1), z = new Float64Array(n), all = [], lo = Math.floor(n / 12), hi = Math.floor(n / 1.9);
  v.forEach((x, i) => { pre[i + 1] = pre[i] + x; });
  for (let i = 0; i < n; i++) { const a = Math.max(0, i - 12), b = Math.min(n, i + 13); z[i] = v[i] / ((pre[b] - pre[a]) / (b - a) + 0.2) - 1; }
  let best = 0, at = 1;
  for (let k = lo; k <= hi; k++) {
    const cw = Math.cos(2 * Math.PI * k / n), sw = Math.sin(2 * Math.PI * k / n); let re = 0, im = 0, c = 1, q = 0;
    for (let i = 0; i < n; i++) { re += z[i] * c; im += z[i] * q; const t = c * cw - q * sw; q = q * cw + c * sw; c = t; }
    const m = Math.hypot(re, im) / n; all.push(m); if (m > best) { best = m; at = k; }
  }
  all.sort((a, b) => a - b);
  return { every: n / at, strong: best, above: best / (all[all.length >> 1] || 1e-9) };
}

/**
 * How large a dot of the drawing is. size 1 = no pixel drawing, or one shown dot for dot.
 * whole: not one line lies beside the dots. worn: 'soft' (enlarged with a filter), 'uneven' (some dots larger than others) or ''. loose: a drawing of dots whose layers lie parts of a dot apart.
 */
export function dot(p) {
  const count = edges(p), on = (s) => lines(p, s, count), least = (s) => Math.min(...on(s).map((v) => v.part));
  if (count.all < 200) return { size: 1, worn: '', edges: count.all };
  for (let s = 16; s > 1; s--) if (least(s) >= 0.985) { const [x, y] = on(s); return { size: s, worn: '', x: x.from, y: y.from, whole: least(s) > 0.9995, edges: count.all }; }
  if (least(2) >= 0.9) { const [x, y] = on(2); return { size: 2, worn: '', loose: true, x: x.from, y: y.from, edges: count.all }; }
  if (least(2) >= 0.72) return { size: 1, worn: '', loose: true, edges: count.all };     // dots under a camera that glides; painted pictures have about 0.5
  const [a, b] = [beat(bends(p, false)), beat(bends(p, true))];
  if (Math.abs(a.every - b.every) < 0.06 * a.every && a.every > 2.05 && Math.min(a.strong, b.strong) >= 0.15 && Math.min(a.above, b.above) >= 12) {
    let hard = 0, soft = 0; const { w, h, d } = p;       // one step from colour to colour, or several small ones?
    for (let y = 0; y < h; y += 3) for (let x = 2; x < w - 1; x++) { const i = (y * w + x) * 4; if (step(d, i, i - 4) > 60) { if (step(d, i, i + 4) < 8 && step(d, i - 4, i - 8) < 8) hard++; else soft++; } }
    const every = (a.every + b.every) / 2, whole = Math.round(every);
    // Hard steps every 4 px at two places are layers that glide by half a dot, no fault. Every 5 px at two places are dots of 2 and 3 px in turn.
    const glides = Math.abs(every - whole) < 0.06 && (whole % 2 === 0 || lines(p, whole, count).every((v) => v.part > 0.85));
    return { size: 1, worn: hard <= soft ? 'soft' : glides ? '' : 'uneven', every: hard > soft && whole % 2 && Math.abs(every - whole) < 0.06 ? every / 2 : every, edges: count.all };
  }
  return { size: 1, worn: '', edges: count.all };
}

/** The drawing at its own size: one number for each dot, inside of the frame. */
export function drawn(p, f, { size: s = 1, x: px = 0, y: py = 0 } = {}) {
  const x0 = f.left + ((px - f.left) % s + s) % s, y0 = f.top + ((py - f.top) % s + s) % s;
  const W = Math.floor((p.w - f.right - x0) / s), H = Math.floor((p.h - f.bottom - y0) / s), c = new Int32Array(Math.max(0, W * H));
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const o = ((y0 + y * s + (s >> 1)) * p.w + x0 + x * s + (s >> 1)) * 4; c[y * W + x] = p.d[o] << 16 | p.d[o + 1] << 8 | p.d[o + 2]; }
  return { W, H, c, s, x0, y0 };
}

/** Parts whose dots are two to eight times as large as the rest: { part: their share, box: the largest group of them, all: each one, times }. */
export function larger(b, win = 24) {
  const { W, H, c } = b, seen = []; let all = 0;
  for (let y0 = 1; y0 + win <= H; y0 += win / 2) for (let x0 = 1; x0 + win <= W; x0 += win / 2) {
    const at = [];
    for (let y = y0; y < y0 + win; y++) for (let x = x0; x < x0 + win; x++) { const i = y * W + x, a = c[i - W - 1], q = c[i - W], e = c[i - 1], z = c[i]; if (!(a === q && e === z) && !(a === e && q === z)) at.push(x, y); }
    const n = at.length / 2; if (n < 14) continue;
    all++;
    for (const s of [8, 6, 5, 4, 3, 2]) {
      const bx = new Array(s).fill(0), by = new Array(s).fill(0); for (let i = 0; i < at.length; i += 2) { bx[at[i] % s]++; by[at[i + 1] % s]++; }
      if (Math.min(Math.max(...bx), Math.max(...by)) >= 0.94 * n) { seen.push([x0, y0, s]); break; }
    }
  }
  return around(seen, win, all, b);
}

/** Parts with finer dots than the rest: letters or pictures laid over a drawing of large dots; `half` when dots of half the size count too. */
export function finer(p, f, half = false, win = 64) {
  const { w, h, d } = p, sizes = [], tally = new Map(); let all = 0;
  for (let y0 = f.top; y0 + win <= h - f.bottom; y0 += win) for (let x0 = f.left; x0 + win <= w - f.right; x0 += win) {
    const cols = new Array(win).fill(0), rows = new Array(win).fill(0); let n = 0;
    for (let y = y0 + 1; y < y0 + win; y++) for (let x = x0 + 1; x < x0 + win; x++) { const i = (y * w + x) * 4; if (step(d, i, i - 4) > STRONG) { cols[x - x0]++; n++; } if (step(d, i, i - w * 4) > STRONG) { rows[y - y0]++; n++; } }
    if (n < 60) continue;
    all++; if (cols.filter(Boolean).length + rows.filter(Boolean).length < 5) continue;       // one straight edge fits every size
    const share = (list, s) => { const by = new Array(s).fill(0); let sum = 0; list.forEach((v, i) => { by[i % s] += v; sum += v; }); return sum ? Math.max(...by) / sum : 1; };
    let s = 8; while (s > 1 && Math.min(share(cols, s), share(rows, s)) < 0.95) s--;
    if (s === 1 && Math.min(share(cols, 2), share(rows, 2)) > 0.65) s = 2;                 // the noise of a film, no finer drawing
    sizes.push([x0, y0, s]); tally.set(s, (tally.get(s) ?? 0) + 1);
  }
  const [main, many] = [...tally].sort((a, q) => q[1] - a[1])[0] ?? [1, 0];
  if (main < 3 || many < 0.5 * sizes.length) return { part: 0, main };
  const less = sizes.filter(([, , s]) => s === 1 || half && s < main);
  return { ...around(less, win, all, { s: 1, x0: 0, y0: 0 }), main, least: Math.min(main, ...less.map((v) => v[2])) };
}

function around(seen, win, all, b) {
  if (!seen.length) return { part: 0 };
  const often = new Map(); for (const [, , s] of seen) often.set(s, (often.get(s) ?? 0) + 1);
  const groups = []; for (const one of seen) { const near = groups.filter((g) => g.some(([x, y]) => Math.abs(x - one[0]) <= win && Math.abs(y - one[1]) <= win)), whole = [one, ...near.flat()]; for (const g of near) groups.splice(groups.indexOf(g), 1); groups.push(whole); }
  const box = (list) => { const xs = list.map((v) => v[0]), ys = list.map((v) => v[1]), x = Math.min(...xs), y = Math.min(...ys); return [b.x0 + x * b.s, b.y0 + y * b.s, (Math.max(...xs) - x + win) * b.s, (Math.max(...ys) - y + win) * b.s]; };
  return { part: seen.length / all, times: [...often].sort((a, q) => q[1] - a[1])[0][0], box: box(groups.sort((a, q) => q.length - a.length)[0]), all: seen.map((v) => box([v])) };
}

/** How many shades cover 97 % of the drawing, eight steps of a colour counted as one. */
export function shades({ c }) {
  const m = new Map(); for (const v of c) { const k = (v >> 19) << 10 | (v >> 11 & 31) << 5 | (v & 255) >> 3; m.set(k, (m.get(k) ?? 0) + 1); }
  let sum = 0, n = 0; for (const v of [...m.values()].sort((a, b) => b - a)) { if (sum >= 0.97 * c.length) break; sum += v; n++; }
  return n;
}
