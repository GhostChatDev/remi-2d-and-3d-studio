// Does the hero stand out? With the picture without him (a running scene) his outline is known exactly; with a box only roughly.
// Light is what counts: an eye finds a figure by light and dark first, by colour second. Lightness and colour as in OKLab, 0..1.

const linear = Float32Array.from({ length: 256 }, (_, v) => (v / 255 <= 0.04045 ? v / 3294.6 : ((v / 255 + 0.055) / 1.055) ** 2.4));
function seen(d, i) {
  const [r, g, b] = [linear[d[i]], linear[d[i + 1]], linear[d[i + 2]]];
  const l = Math.cbrt(0.4122 * r + 0.5363 * g + 0.0514 * b), m = Math.cbrt(0.2119 * r + 0.6807 * g + 0.1074 * b), s = Math.cbrt(0.0883 * r + 0.2817 * g + 0.63 * b);
  return [0.2105 * l + 0.7936 * m - 0.0041 * s, 1.978 * l - 2.4286 * m + 0.4506 * s, 0.0259 * l + 0.7828 * m - 0.8087 * s];
}
const middle = (list) => (list.length ? list.sort((a, b) => a - b)[list.length >> 1] : 0);

/**
 * The body of the hero: what hides a black and a white wall behind him alike. A glow, a lamp and a shadow let both shine through, so they are none of him.
 * alone: black, white, he on black, he on white. null when that can not be told (a hero of glass); then everything counts that he changes.
 */
export function body(p, [black, white, onBlack, onWhite]) {
  const solid = (least) => { const out = new Uint8Array(p.w * p.h); let n = 0; for (let i = 0; i < out.length; i++) { const o = i * 4, all = white.d[o] + white.d[o + 1] + white.d[o + 2] - black.d[o] - black.d[o + 1] - black.d[o + 2]; if (all > 90 && 1 - (onWhite.d[o] + onWhite.d[o + 1] + onWhite.d[o + 2] - onBlack.d[o] - onBlack.d[o + 1] - onBlack.d[o + 2]) / all >= least) { out[i] = 1; n++; } } return n >= 16 ? out : null; };
  return solid(0.5) ?? solid(0.15);
}

/** { box, lost, light, behind, top, side }: lost = share of his outline that is neither lighter nor darker nor of another colour than what lies beside it. */
export function outline(p, bare, dot = 1, solid = null) {
  const { w, h, d } = p, his = new Uint8Array(w * h); let x0 = w, x1 = -1, y0 = h, y1 = -1, n = 0;
  for (let i = 0; i < w * h; i++) if ((!solid || solid[i]) && Math.abs(d[i * 4] - bare.d[i * 4]) + Math.abs(d[i * 4 + 1] - bare.d[i * 4 + 1]) + Math.abs(d[i * 4 + 2] - bare.d[i * 4 + 2]) > 6) { his[i] = 1; n++; }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (his[y * w + x]) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
  if (n < 16) return null;
  const inner = [], outer = []; let all = 0, lost = 0;
  const near = Math.max(1, dot), wide = near * 3;          // his rim is a dot wide, and three dots inside of it count too: a dark line round a light hero is no loss
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (!his[y * w + x]) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, -1]]) {     // not downwards: there he stands on the ground
      const X = x + dx * near, Y = y + dy * near;
      if (X < 0 || Y < 0 || X >= w || his[Y * w + X] || his[(y + dy) * w + x + dx]) continue;
      const out = seen(d, (Y * w + X) * 4); let far = 0;
      for (let k = 0; k <= wide; k += near) { const a = x - dx * k, b = y - dy * k; if (a < 0 || b < 0 || a >= w || b >= h || !his[b * w + a]) break; const own = seen(d, (b * w + a) * 4); far = Math.max(far, Math.abs(own[0] - out[0]) / 0.1, Math.hypot(own[0] - out[0], own[1] - out[1], own[2] - out[2]) / 0.13); if (!k) inner.push(own[0]); }
      outer.push(out[0]); all++; if (far < 1) lost++;
    }
  }
  return { box: [x0, y0, x1 - x0 + 1, y1 - y0 + 1], lost: all ? lost / all : 0, light: middle(inner), behind: middle(outer), top: y0 === 0, side: x0 === 0 || x1 === w - 1 };
}

/** Only a box: { own, apart }: the share of it in colours that do not come round it, and the share that is clearly lighter or darker. */
export function boxed(p, [bx, by, bw, bh]) {
  const { w, h, d } = p, k = Math.max(1, Math.round(bh / 80)), m = Math.round(bh * 0.3), inside = [], round = [];
  for (let y = Math.max(0, by - m); y < Math.min(h, by + bh + m); y += k) for (let x = Math.max(0, bx - m); x < Math.min(w, bx + bw + m); x += k) (x >= bx && x < bx + bw && y >= by && y < by + bh ? inside : round).push(seen(d, (y * w + x) * 4));
  if (!inside.length || round.length < 20) return null;
  const some = round.filter((_, i) => i % Math.ceil(round.length / 1500) === 0); let own = 0, apart = 0;
  for (const a of inside) {
    let close = 0, far = 0; for (const b of some) { if (Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]) < 0.05) close++; if (Math.abs(a[0] - b[0]) > 0.15) far++; }
    if (close < 0.01 * some.length) own++; if (far > some.length / 2) apart++;
  }
  return { own: own / inside.length, apart: apart / inside.length, light: middle(inside.map((v) => v[0])), behind: middle(some.map((v) => v[0])) };
}
