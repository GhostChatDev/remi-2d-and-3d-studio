// The judge's eye for letters in a picture: rows of small shapes of one height, one colour and one ground line; how large, how clear.
// It can't read. Arches, bricks, grass and stripes stand in rows as well, therefore only very even rows of shapes with strokes in both
// directions count, and some text is missed.

const linear = (v) => { v /= 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; };
/** How bright an eye finds a colour, 0..1, and the contrast of two of them, 1..21; 4.5 is good to read, below 3 is hard. */
export const bright = (c) => 0.2126 * linear(c >> 16) + 0.7152 * linear(c >> 8 & 255) + 0.0722 * linear(c & 255);
export const contrast = (a, b) => (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
const middle = (list, at = 0.5) => list.sort((a, b) => a - b)[Math.min(list.length - 1, Math.floor(list.length * at))];

/** Shapes that are lighter (sign 1) or darker (sign -1) than what is round them, not larger than a letter can be. */
function shapes({ W, H, c }, M, sign, small, large) {
  const own = new Int32Array(W * H), stack = new Int32Array(W * H), out = [];
  for (let first = 0, id = 0; first < W * H; first++) {
    if (own[first] || M[first] * sign < 10) continue;
    let top = 0, n = 0, x0 = W, x1 = 0, y0 = H, y1 = 0; id++; stack[top++] = first; own[first] = id;
    while (top) {
      const i = stack[--top], x = i % W, y = (i - x) / W;
      n++; x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
      for (let Y = Math.max(0, y - 1); Y <= Math.min(H - 1, y + 1); Y++) for (let X = Math.max(0, x - 1); X <= Math.min(W - 1, x + 1); X++) { const j = Y * W + X; if (!own[j] && M[j] * sign >= 10) { own[j] = id; stack[top++] = j; } }
    }
    const w = x1 - x0 + 1, h = y1 - y0 + 1;
    if (h < small || h > large || w > 3 * h || n < 0.12 * w * h) continue;
    let best = 0, ink = c[first], form = 0; for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const i = y * W + x; if (own[i] !== id) continue; form += (x - x0 + 1) ** 2 * (y - y0 + 1) ** 3; if (M[i] * sign > best) { best = M[i] * sign; ink = c[i]; } }
    out.push({ x: x0, y: y0, w, h, n, ink, id, form });
  }
  return { list: out.sort((a, b) => a.x - b.x), own };
}

/**
 * What makes a shape a letter: strokes that lie as well as strokes that stand. down = pieces that a column is made of (an E has three, a blade of
 * grass, a stone and a dot have one), head = how much of its upper edge is drawn. Lines of text: down 1.16 and more, head 0.23 and more.
 */
function strokes({ W }, own, { x, y, w, h, id }) {
  let down = 0, head = 0;
  for (let X = x; X < x + w; X++) { let on = false; for (let Y = y; Y < y + h; Y++) { const v = own[Y * W + X] === id; if (v && !on) down++; on = v; } if (own[y * W + X] === id) head++; }
  return [down / w, head / w];
}

/** Rows of at least five shapes, each close to the one before it and about as high. */
function rows(list) {
  const open = [];
  for (const q of list) {
    let fit = null, gap = Infinity;
    for (const l of open) {
      const z = l.at(-1), high = Math.max(...l.slice(-4).map((v) => v.h)), over = Math.min(z.y + z.h, q.y + q.h) - Math.max(z.y, q.y), far = q.x - z.x - z.w;
      if (far <= high * 1.1 && far > -0.3 * high && over >= 0.6 * Math.min(z.h, q.h) && q.h < 1.7 * high && q.h > 0.4 * high && far < gap) { fit = l; gap = far; }
    }
    if (fit) fit.push(q); else open.push([q]);
  }
  return open.filter((l) => l.length >= 5);
}

/**
 * Rows that look like text in a drawing (judge_dots.mjs, drawn): [{ box, letters, high, clear, sure }].
 * high = height of a letter as a share of the picture; clear = contrast to what is round it; sure = as even as only letters are.
 */
export function words(b, whole) {
  const { W, H, c, s, x0, y0 } = b, dots = s > 1, L = Float32Array.from(c, (v) => 0.299 * (v >> 16) + 0.587 * (v >> 8 & 255) + 0.114 * (v & 255));
  const r = dots ? 7 : Math.max(5, Math.round(H / 60)), sum = new Float64Array((W + 1) * (H + 1)), M = new Float32Array(W * H), out = [];
  for (let y = 0; y < H; y++) { let t = 0; for (let x = 0; x < W; x++) { t += L[y * W + x]; sum[(y + 1) * (W + 1) + x + 1] = sum[y * (W + 1) + x + 1] + t; } }
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const a = Math.max(0, x - r), e = Math.min(W, x + r + 1), t = Math.max(0, y - r), u = Math.min(H, y + r + 1); M[y * W + x] = L[y * W + x] - (sum[u * (W + 1) + e] - sum[t * (W + 1) + e] - sum[u * (W + 1) + a] + sum[t * (W + 1) + a]) / ((e - a) * (u - t)); }
  for (const sign of [1, -1]) {
    const { list, own } = shapes(b, M, sign, dots ? 5 : Math.max(6, H / 150), dots ? 40 : H / 9);
    for (const l of rows(list)) {
      const tall = middle(l.map((v) => v.h)), ground = middle(l.map((v) => v.y + v.h)), odd = (v) => Math.abs(v.y + v.h - ground) > Math.max(1, tall * 0.35) || v.h > 1.6 * tall;
      while (l.length > 5 && odd(l[0])) l.shift();          // a stone beside the first letter is none
      while (l.length > 5 && odd(l.at(-1))) l.pop();
      const high = middle(l.map((v) => v.h)), foot = middle(l.map((v) => v.y + v.h)), head = middle(l.map((v) => v.y)), part = (f) => l.filter(f).length / l.length;
      const even = part((v) => Math.abs(v.y + v.h - foot) <= Math.max(1, high * 0.13)), level = part((v) => Math.abs(v.y - head) <= Math.max(1, high * 0.35)), kinds = new Set(l.map((v) => `${v.w},${v.h},${v.n},${v.form}`)).size / l.length;
      const ink = [16, 8, 0].map((k) => middle(l.map((v) => v.ink >> k & 255))), one = part((v) => [16, 8, 0].reduce((a, k, i) => a + Math.abs((v.ink >> k & 255) - ink[i]), 0) < 60);
      const fill = l.reduce((a, v) => a + v.n, 0) / l.reduce((a, v) => a + v.w * v.h, 0), gap = middle(l.slice(1).map((v, i) => v.x - l[i].x - l[i].w));
      if (even < 0.75 || level < 0.75 || kinds < 0.5 || one < 0.7 || gap > high * 0.6 || fill > 0.85 || fill < 0.25) continue;
      const [down, up] = l.map((v) => strokes(b, own, v)).reduce((a, v) => [a[0] + v[0] / l.length, a[1] + v[1] / l.length], [0, 0]);
      if (down < 1.15 || up < 0.2) continue;                 // grass 1.05 to 1.12, dots of a print 1.00, arches up to 0.17
      const x = l[0].x, w = Math.max(...l.map((v) => v.x + v.w)) - x, light = bright(ink[0] << 16 | ink[1] << 8 | ink[2]), near = [], far = [];
      for (let Y = Math.max(0, head - 1); Y < Math.min(H, head + high + 1); Y++) for (let X = Math.max(1, x - 1); X < Math.min(W - 1, x + w + 1); X++) {
        const i = Y * W + X; if (M[i] * sign >= 2) continue;
        far.push(bright(c[i])); if (M[i - 1] * sign >= 10 || M[i + 1] * sign >= 10) near.push(bright(c[i]));    // near: an outline or a shadow counts too
      }
      const worst = (list2) => (list2.length ? contrast(light, middle(list2, sign > 0 ? 0.7 : 0.3)) : 1);
      out.push({ box: [x0 + x * s, y0 + head * s, w * s, high * s], letters: l.length, high: high * s / whole, clear: Math.max(worst(near), worst(far)), sure: even >= 0.95 && level >= 0.95 && kinds >= (dots ? 0.5 : 0.82) && one >= 0.88 && l.length >= 6 && down >= 1.25 && up >= 0.3 });
    }
  }
  return out;
}
