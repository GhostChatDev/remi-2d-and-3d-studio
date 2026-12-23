// The judge's eye for places: large parts in one colour, parts without anything, the same piece again and again, straight cuts.
// Every measure gives shares between 0 and 1 and boxes in pixels of the picture; judge.mjs decides what is too much.

const step = (d, i, j) => Math.abs(d[i] - d[j]) + Math.abs(d[i + 1] - d[j + 1]) + Math.abs(d[i + 2] - d[j + 2]);

/** The largest parts in one colour that hang together, inside of the frame. */
export function flat(p, f, tol = 3) {
  const { d, w } = p, s = Math.max(1, Math.round((w - f.left - f.right) / 480)), W = Math.floor((w - f.left - f.right) / s), H = Math.floor((p.h - f.top - f.bottom) / s);
  const seen = new Uint8Array(W * H), stack = new Int32Array(W * H), out = [];
  const at = (i) => ((f.top + Math.floor(i / W) * s + (s >> 1)) * w + f.left + (i % W) * s + (s >> 1)) * 4;
  const near = (a, b) => Math.abs(d[a] - d[b]) <= tol && Math.abs(d[a + 1] - d[b + 1]) <= tol && Math.abs(d[a + 2] - d[b + 2]) <= tol;
  for (let first = 0; first < W * H; first++) {
    if (seen[first]) continue;
    let top = 0, n = 0, x0 = W, x1 = 0, y0 = H, y1 = 0; const from = at(first); stack[top++] = first; seen[first] = 1;
    while (top) {
      const i = stack[--top], x = i % W, y = (i - x) / W, o = at(i);
      n++; x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      for (const j of [x ? i - 1 : -1, x < W - 1 ? i + 1 : -1, y ? i - W : -1, y < H - 1 ? i + W : -1]) if (j >= 0 && !seen[j] && near(o, at(j)) && near(from, at(j))) { seen[j] = 1; stack[top++] = j; }
    }
    if (n > 0.03 * W * H) out.push({ part: n / (W * H), full: n / ((x1 - x0 + 1) * (y1 - y0 + 1)), wide: (x1 - x0 + 1) / W, box: [f.left + x0 * s, f.top + y0 * s, (x1 - x0 + 1) * s, (y1 - y0 + 1) * s], colour: '#' + [0, 1, 2].map((k) => d[from + k].toString(16).padStart(2, '0')).join('') });
  }
  return out.sort((a, b) => b.part - a.part);
}

/** The share of squares (a twentieth of the height) in which nothing is drawn: no line, no light step, no texture. */
export function empty(p, f, k = 20) {
  const { w, h, d } = p, c = Math.floor(h / k); let all = 0, none = 0;
  for (let y0 = f.top; y0 + c <= h - f.bottom; y0 += c) for (let x0 = f.left; x0 + c <= w - f.right; x0 += c) {
    let n = 0; for (let y = y0 + 1; y < y0 + c; y += 2) for (let x = x0 + 1; x < x0 + c; x++) { const i = (y * w + x) * 4; if (step(d, i, i - 4) > 10 || step(d, i, i - w * 4) > 10) n++; }
    all++; if (n < 0.002 * c * c) none++;
  }
  return all ? none / all : 0;
}

/** Bands of the picture in which the same piece comes at least three times next to each other: [{ y, h, every, alike }]. */
export function again(p, f, bands = 14) {
  const { w, d } = p, across = w - f.left - f.right, k = Math.max(1, Math.round(across / 480)), W = Math.floor(across / k), H = Math.floor((p.h - f.top - f.bottom) / k);
  const L = new Float32Array(W * H), g = new Float32Array(W * H), r = 12, out = [], bh = Math.floor(H / bands);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { let s = 0; for (let j = 0; j < k; j++) for (let i = 0; i < k; i++) { const o = ((f.top + y * k + j) * w + f.left + x * k + i) * 4; s += 0.299 * d[o] + 0.587 * d[o + 1] + 0.114 * d[o + 2]; } L[y * W + x] = s / k / k; }
  for (let y = 0; y < H; y++) { let s = 0, n = 0; for (let x = -r; x < W; x++) { if (x + r < W) { s += L[y * W + x + r]; n++; } if (x - r - 1 >= 0) { s -= L[y * W + x - r - 1]; n--; } if (x >= 0) g[y * W + x] = L[y * W + x] - s / n; } }   // light that changes slowly does not count
  for (let b = 0; b < bands; b++) {
    const y0 = b * bh, y1 = y0 + bh; let all = 0; for (let i = y0 * W; i < y1 * W; i++) all += g[i] ** 2;
    if (all / (W * bh) < 9) continue;          // hardly anything is drawn here
    const alike = (l) => { let ab = 0, aa = 0, bb = 0; for (let y = y0; y < y1; y++) for (let x = 0; x + l < W; x++) { const u = g[y * W + x], v = g[y * W + x + l]; ab += u * v; aa += u * u; bb += v * v; } return ab / Math.sqrt(aa * bb + 1e-9); };
    let best = 0, at = 0; for (let l = Math.round(W * 0.05); l <= W * 0.36; l++) { const v = alike(l); if (v > best + 0.03) { best = v; at = l; } }
    const twice = at * 2 < W * 0.8 ? alike(at * 2) : 0;
    if (best < 0.88 || twice < 0.84) continue;
    for (let l = 4; l < at; l++) if (at % l < 2 && alike(l) > best - 0.05) { at = l; break; }
    out.push({ y: f.top + y0 * k, h: bh * k, every: at * k, alike: Math.min(best, twice) });
  }
  return out;
}

/** Straight lines from edge to edge where two pictures seem to meet; only for painted pictures, a drawing of dots has such lines by right. */
export function cuts(p, f) {
  const { w, h, d } = p, W = w - f.left - f.right, H = h - f.top - f.bottom, out = [];
  // The share of the two most frequent colours along a line: a ground, a roof, a pillar or a panel has one colour along its edge, a picture that is cut has many.
  const plain = (n, at) => { const m = new Map(); for (let i = 0; i < n; i += 2) { const o = at(i), k = d[o] >> 4 << 8 | d[o + 1] >> 4 << 4 | d[o + 2] >> 4; m.set(k, (m.get(k) ?? 0) + 1); } const a = [...m.values()].sort((x, y) => y - x); return (a[0] + (a[1] ?? 0)) / (n / 2) >= 0.7; };
  const row = (y) => plain(W, (i) => (y * w + f.left + i) * 4), col = (x) => plain(H, (i) => ((f.top + i) * w + x) * 4);
  const share = (n, at, by) => { let k = 0; for (let i = 0; i < n; i++) { const o = at(i); if (step(d, o, o - by) > 36) k++; } return k / n; };
  const rows = Array.from({ length: h }, (_, y) => (y > f.top + 1 && y < h - f.bottom - 2 ? share(W, (i) => (y * w + f.left + i) * 4, w * 4) : 0)), cols = Array.from({ length: w }, (_, x) => (x > f.left + 1 && x < w - f.right - 2 ? share(H, (i) => ((f.top + i) * w + x) * 4, 4) : 0));
  // Where two pictures meet there is one step and no more: at most 43 % of it beside a true one. A line of ink, a kerb, a rail and a grid have a second edge near by: 81 % and more.
  const r = Math.max(8, Math.round(w / 140)), alone = (list, at) => list.slice(Math.max(0, at - r), at + r + 1).every((v, i) => i === Math.min(at, r) || v < 0.6 * list[at]);
  // A see-through panel: the same picture goes on beside its edge, only paler. Seen: 0.99 alike, 0.39 as strong; two pictures: less alike.
  const pale = (n, at, by) => {
    let A = 0, B = 0, AB = 0;
    for (let c = 0; c < 3; c++) { let a = 0, b = 0, aa = 0, bb = 0, ab = 0; for (let i = 0; i < n; i++) { const o = at(i) + c, u = d[o], v = d[o - by]; a += u; b += v; aa += u * u; bb += v * v; ab += u * v; } A += aa - a * a / n; B += bb - b * b / n; AB += ab - a * b / n; }
    return AB / Math.sqrt(A * B + 1e-9) >= 0.9 && Math.min(A / (B + 1e-9), B / (A + 1e-9)) < 0.72;
  };
  rows.forEach((v, y) => { if (v >= 0.97 && alone(rows, y) && !row(y) && !row(y - 1) && !pale(W, (i) => (y * w + f.left + i) * 4, w * 4)) out.push({ part: v, box: [f.left, y, W, 1] }); });
  cols.forEach((v, x) => { if (v >= 0.78 && alone(cols, x) && !col(x) && !col(x - 1) && !pale(H, (i) => ((f.top + i) * w + x) * 4, 4)) out.push({ part: v, box: [x, f.top, 1, H] }); });
  return out;
}
