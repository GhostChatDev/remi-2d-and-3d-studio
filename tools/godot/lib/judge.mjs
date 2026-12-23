// The judge of ugly pictures: measures a picture (judge_dots, judge_areas, judge_words, judge_hero) and says in words what a player would find
// ugly, where, and what mends it. About one FAULT in five is wrong on new pictures; a HINT may be meant. It finds faults, not beauty.
// The limits come from pictures of the studio (README.md); the numbers beside each limit are the worst good picture and the best bad one.
import { again, cuts, empty, flat } from './judge_areas.mjs';
import { dot, drawn, finer, frame, larger, shades } from './judge_dots.mjs';
import { body, boxed, outline } from './judge_hero.mjs';
import { bright, contrast, words } from './judge_words.mjs';
import { count } from './words.mjs';

const OPEN = { left: 0, right: 0, top: 0, bottom: 0 };
const pc = (v) => `${Math.round(v * 100)} %`;
const px = (box) => box.map(Math.round);
const part = ([x, y, w, h], p) => { const a = (x + w / 2) / p.w, b = (y + h / 2) / p.h; return `${b < 0.34 ? 'top' : b > 0.66 ? 'bottom' : 'middle'} ${a < 0.34 ? 'left' : a > 0.66 ? 'right' : 'centre'}`; };
const inside = (a, b) => { const x = a[0] + a[2] / 2, y = a[1] + a[3] / 2; return x > b[0] - 4 && x < b[0] + b[2] + 4 && y > b[1] - 4 && y < b[1] + b[3] + 4; };

/**
 * notes: [{ fault, what, text, mend, box }], size of a dot, and what could not be judged.
 * more: { bare: the picture without the hero, box: where he is, words and cut: what the running game knows, lossy: a jpg or webp }
 */
export function judge(p, more = {}) {
  const notes = [], not = [], say = (fault, what, text, mend, box) => notes.push({ fault, what, text, mend, box: box && px(box) });
  const size = dot(p);
  if (size.edges < 200 && empty(p, OPEN) > 0.9) return { notes: [{ fault: true, what: 'nothing', text: 'There is nothing to see: hardly one line in the whole picture.', mend: 'Is the scene drawn at all? Is something in front of the camera?' }], dot: size, not };
  const inner = framed(p, frame(p), say), dots = size.size > 1 || size.loose || Boolean(size.worn) || p.w <= 640;      // so small a picture is a drawing of dots, shown dot for dot
  const fine = pixels(p, inner, size, more, say, not);
  const read = fine < size.size ? { size: fine } : size, rows = words(drawn(p, inner, read), p.h);
  places(p, inner, dots, rows, say);
  letters(p, rows, read, more, say, not);
  hero(p, size, more, say, not);
  for (const c of more.cut ?? []) say(false, 'cut', `The drawing of ${c.name} ends straight at the ${c.side === 'top' ? 'upper' : c.side} edge of its own picture, ${c.px} of ${c.of} px wide: a head, an arm or a blade that is cut off?`, 'Draw it on a larger cell, or cut the sheet right (hframes, region).', [c.box[0] - 4, c.box[1] - 4, c.box[2] + 8, c.box[3] + 8]);
  for (const o of more.over ?? []) say(true, 'over', `"${o.a}" and "${o.b}" are written over each other (${o.names.join(', ')}): neither can be read.`, 'One line for each, or a container that lays them out (VBoxContainer, HBoxContainer).', o.box);
  return { notes: notes.sort((a, b) => b.fault - a.fault), dot: size, not };
}

function framed(p, f, say) {
  const side = f.left >= 0.015 * p.w && f.right >= 0.015 * p.w, line = f.top >= 0.015 * p.h && f.bottom >= 0.015 * p.h, dark = f.light < 48 && f.one && f.edge >= 0.25;          // frames 1.00; a dark page that fades into its drawing 0.00
  const even = Math.abs(f.left - f.right) <= Math.max(2, 0.01 * p.w), level = Math.abs(f.top - f.bottom) <= Math.max(2, 0.01 * p.h), full = (p.w - f.left - f.right) * (p.h - f.top - f.bottom) / (p.w * p.h);
  if (!dark || full < 0.2 || !(side && even) && !(line && level)) return OPEN;                                  // so little is a sign on a page (loading ...), no game
  const bars = side && even && line && level ? `${f.left} px at the sides, ${f.top} px above and below` : side && even ? `${f.left} px at both sides` : `${f.top} px above and below`;
  if (side && even) say(true, 'frame', `A dark frame: ${bars}. The game fills only ${pc(full)} of the picture.`, 'Give the game a base size that goes into the window a whole number of times (320 x 180 into 1280 x 720), or let it grow: display/window/stretch/aspect=expand, scale_mode=fractional.', [f.left, f.top, p.w - f.left - f.right, p.h - f.top - f.bottom]);
  else say(false, 'frame', `Dark bars, ${bars}; the game fills ${pc(full)} of the picture. In a film scene that is meant; while one plays it is not.`, 'display/window/stretch/aspect=expand.', [0, f.top, p.w, p.h - f.top - f.bottom]);
  return { left: side && even ? f.left : 0, right: side && even ? f.right : 0, top: line && level ? f.top : 0, bottom: line && level ? f.bottom : 0 };
}

function pixels(p, inner, size, { lossy }, say, not) {
  if (lossy) { not.push('blur and sizes of pixels, because a jpg or webp blurs by itself: give the png'); return size.size; }
  const exact = size.size > 1 && !size.loose, s = size.whole ? { part: 0 } : finer(p, inner, exact);           // none in the good pictures
  if (s.part >= (exact ? 0.003 : 0.02)) say(true, 'mixed', `Two kinds of drawing: dots of ${s.main} px, and over it finer or smooth shapes (letters?).`, 'Letters and pictures of the same dots (kit action, ActText), all drawn inside of the small picture.', s.box);
  else if (size.worn === 'soft') say(true, 'blur', `Blurred pixel drawings: dots of ${size.every.toFixed(1)} px with soft edges.`, 'texture_filter = Nearest (project: rendering/textures/canvas_textures/default_texture_filter=0), and enlarge by whole numbers only. Was the picture only made smaller (game op=shot does that above 1280 px)? Then judge the scene instead.');
  else if (size.worn === 'uneven') say(true, 'uneven', `Uneven pixels: a dot is ${size.every.toFixed(1)} px, so some are a pixel larger than their neighbours and shiver when the picture moves.`, 'Enlarge by whole numbers: display/window/stretch/scale_mode=integer, and a base size that fits.');
  const b = size.size > 1 && !size.loose ? larger(drawn(p, inner, size)) : { part: 0 };                      // 0 % in 44 good pictures, 14 % in the bad one
  if (b.part >= 0.03) {
    const over = ([x, y, w, h], q) => x < q[0] + q[2] && x + w > q[0] && y < q[1] + q[3] && y + h > q[1], lines = words(drawn(p, inner, size), p.h).map((r) => ({ box: r.box, n: b.all.filter((v) => over(v, r.box)).length })).sort((u, v) => v.n - u.n);
    if (b.all.filter((v) => lines.some((r) => over(v, r.box))).length >= 0.75 * b.all.length) say(false, 'mixed', `Letters in dots of ${size.size * b.times} px, where the picture is drawn in dots of ${size.size} px. Many pixel games do that for a title; small words look coarse so.`, 'A title may stay so. For the small words a font that is drawn at the size of the picture\'s dots.', lines[0].box);
    else say(true, 'mixed', `Pixels of two sizes: the picture is drawn in dots of ${size.size} px, but ${pc(b.part)} of what is drawn has dots of ${size.size * b.times} px.`, 'Draw everything at one size; never enlarge a single sprite.', b.box);
  }
  if (size.size > 1) { const n = shades(drawn(p, inner, size)); if (n >= 250) say(false, 'shades', `${n} different shades, where pixel games of the studio have 10 to 170: soft light or see-through layers lie over the dots.`, 'Fewer steps: a palette, light in 3 or 4 steps, patterns of dots for what is between. If the soft light is wanted, leave it.'); }
  return s.part && exact ? s.least : size.size;
}

function places(p, inner, dots, rows, say) {
  const parts = flat(p, inner), most = parts[0], band = parts.find((v) => v.wide > 0.98 && v.full >= 0.95 && v.part >= 0.12);       // good: 22 %, 15 % (not full); bad: 29 %, 14 %
  const grey = parts.find((v) => v.colour === '#4d4d4d' && v.part >= 0.05);
  if (grey) say(true, 'grey', `${pc(grey.part)} of the picture is the grey of an empty Godot scene.`, 'It needs something behind: a background, or at least rendering/environment/defaults/default_clear_color.', grey.box);
  else if (band) say(true, 'flat', `A bare band over the whole width: ${pc(band.part)} of the picture in the one colour ${band.colour}.`, 'Give it a surface: an edge, cracks, grass, light that falls on it; or let the camera show less of it.', band.box);
  else if (most?.part >= 0.25 && rows.filter((r) => inside(r.box, most.box)).length >= 5) say(false, 'flat', `A page of text on one colour, ${pc(most.part)} of the picture.`, 'A frame, a quiet pattern or a picture beside the text, so that it belongs to the game.', most.box);
  else if (most?.part >= 0.25) say(true, 'flat', `${pc(most.part)} of the picture is one piece in the one colour ${most.colour}.`, 'Something behind the game: layers in the distance, light, a texture.', most.box);
  const bare = empty(p, inner);                                                                               // a hint only: calm night pictures reach 51 to 57 %, the bad one 58 %
  if (bare >= 0.5) say(false, 'empty', `On ${pc(bare)} of the picture nothing is drawn. Calm on purpose, or not finished?`, 'If it is not calm on purpose: a surface for walls and ground, and one thing in the distance.');
  const same = again(p, inner), more = same.length;                                                           // good: at most 0.72 alike; bad: 0.88 and more
  if (more) say(more > 1, 'again', `The same piece again and again: every ${same[0].every} px over the whole width, in ${count(more, 'band')} of 14 (${pc(same[0].alike)} alike).`, 'Three or four kinds of the piece, turned and mixed; things that stand across the border of two pieces.', [inner.left, same[0].y, p.w - inner.left - inner.right, same.at(-1).y + same.at(-1).h - same[0].y]);
  if (!dots) for (const c of cuts(p, inner).slice(0, 2)) say(true, 'cut', c.box[3] === 1 ? `A straight cut over the whole width at y ${c.box[1]}: all things end there at once.` : `A straight seam from top to bottom at x ${c.box[0]}.`, 'Two pictures meet there. Let one fade out or reach further; mind heads that end at such a line.', c.box);
}

function letters(p, all, size, { words: known, writes, lossy, dots }, say, not) {
  const least = size.size > 1 ? 0.0175 : 0.0125, rows = all.filter((r) => !known?.some((k) => inside(r.box, k.box)));
  const small = rows.filter((r) => r.high < least && r.clear >= 3 && r.letters >= (size.size > 1 ? 5 : 7)), weak = rows.filter((r) => r.sure && r.high < 0.04 && r.clear < 2.6);
  const tiny = (known ?? []).filter((k) => k.letter / p.h < 0.0125).map((k) => ({ box: k.box, high: k.letter / p.h, text: k.text }));
  const less = [...tiny, ...small], told = !known || Boolean(writes);          // a scene knows its words; what else looks like letters is some, when a script of it draws letters
  if (less.length) say(told || tiny.length > 0, 'small', `Letters that are too small: ${less[0].text ? `"${less[0].text}"` : 'a line'} is ${(less[0].high * 100).toFixed(1)} % of the height${less.length > 1 ? `, and ${count(less.length - 1, 'more line')}` : ''}. On a television or a phone nobody reads that.`, `At least ${(least * 100 + 0.25).toFixed(1)} % of the height for a capital letter (${Math.ceil((least + 0.0025) * p.h)} px here).`, less[0].box);
  for (const k of known ?? []) {
    const [x, y, w, h] = k.box, clear = readable(p, k);
    if (x < -2 || y < -2 || x + w > p.w + 2 || y + h > p.h + 2) say(true, 'text cut', `"${k.text}" (${k.name}) runs out of the picture.`, 'Anchors and containers instead of fixed places; a shorter text.', [Math.max(0, x), Math.max(0, y), Math.min(w, p.w - Math.max(0, x)), Math.min(h, p.h - Math.max(0, y))]);
    else if (!k.fits) say(true, 'text cut', `"${k.text}" (${k.name}) does not fit into its field, a part is cut off.`, 'A larger field, autowrap_mode, or a smaller text.', k.box);
    else if (clear < 1.15) say(true, 'text', `"${k.text}" (${k.name}) should be there but is not to be seen: something covers it, or it has the colour of what is behind.`, 'A higher layer, or another colour.', k.box);
    else if (clear < 3) say(true, 'text', `"${k.text}" (${k.name}) is hard to read: contrast ${clear.toFixed(1)}, good is 4.5 and more.`, 'A lighter or darker colour, a dark plate behind it or an outline.', k.box);
  }
  const smooth = (size.size > 1 || dots) && !lossy ? (known ?? []).filter((k) => k.soft && halves(p, k, size) >= 0.25) : [];                 // smooth 0.5, drawn hard 0
  if (smooth.length) say(true, 'soft', `Letters with soft edges in a drawing of dots: ${smooth.slice(0, 3).map((k) => `"${k.text}" (${k.name})`).join(', ')}${smooth.length > 3 ? ` and ${count(smooth.length - 3, 'more word')}` : ''}.`, 'A pixel font at the size it was drawn for (kit action, ActText); or import the font with antialiasing=None, hinting=None, subpixel_positioning=Disabled.', smooth[0].box);
  if (weak.length) say(told, 'text', `A line of text is hard to read: contrast ${weak[0].clear.toFixed(1)}, good is 4.5 and more.`, 'A lighter or darker colour, a dark plate behind it or an outline.', weak[0].box);
  if (!known) not.push('text that is cut off or covered, because a picture does not say what should stand there: give the scene');
}

/** How much of a word is neither its ink nor what is behind it but between: the soft edges of its letters, counted in the dots of the drawing. */
function halves(p, { box: [x, y, w, h] }, { size: s, x: px = 0, y: py = 0 }) {
  const all = [], from = (v, o) => Math.max(0, Math.ceil((v - o) / s)); let ink = 0, half = 0;
  for (let Y = from(y, py) * s + py + (s >> 1); Y < Math.min(p.h, y + h); Y += s) for (let X = from(x, px) * s + px + (s >> 1); X < Math.min(p.w, x + w); X += s) { const i = (Y * p.w + X) * 4; all.push([p.d[i], p.d[i + 1], p.d[i + 2]]); }
  const often = new Map(); for (const v of all) often.set(v.join(), (often.get(v.join()) ?? 0) + 1);
  const ground = [...often].sort((a, b) => b[1] - a[1])[0]?.[0].split(',').map(Number); if (!ground) return 0;
  const far = (v) => v.reduce((a, q, i) => a + (q - ground[i]) ** 2, 0), top = all.reduce((a, v) => (far(v) > far(a) ? v : a), ground), way = far(top); if (way < 900) return 0;
  for (const v of all) { const t = v.reduce((a, q, i) => a + (q - ground[i]) * (top[i] - ground[i]), 0) / way; if (t > 0.85) ink++; else if (t > 0.2) half++; }
  return half / (ink + half);
}

/** The contrast of a word whose box is known: the most frequent brightness against the one that differs most; an outline helps. */
function readable(p, { box, rim }) {
  const all = []; const [x, y, w, h] = px(box);
  for (let Y = Math.max(0, y); Y < Math.min(p.h, y + h); Y++) for (let X = Math.max(0, x); X < Math.min(p.w, x + w); X++) { const i = (Y * p.w + X) * 4; all.push(bright(p.d[i] << 16 | p.d[i + 1] << 8 | p.d[i + 2])); }
  if (!all.length) return 21;
  all.sort((a, b) => a - b); const [low, mid, high] = [0.02, 0.5, 0.98].map((q) => all[Math.floor(q * (all.length - 1))]), ink = contrast(high, mid) > contrast(low, mid) ? high : low;
  return Math.max(contrast(ink, mid), rim ? contrast(ink, bright(rim[0] << 16 | rim[1] << 8 | rim[2])) : 1);
}

function hero(p, size, { bare, alone, box, name }, say, not) {
  if (bare) {
    const o = outline(p, bare, size.size, alone && body(p, alone));
    if (!o) { not.push(`${name}: nothing of him is to be seen in the picture`); return; }
    const said = `light ${o.light.toFixed(2)}, beside him ${o.behind.toFixed(2)}`;
    if (o.lost >= 0.25) say(o.lost >= 0.4, 'hero', `${name} gets lost: ${pc(o.lost)} of his outline has nearly the light and colour of what is behind him (${said}).`, 'Lighter or paler behind him, a light rim or a dark line round him, a glow; test it with the picture in grey.', o.box);
    if (o.top || o.side) say(o.top, 'cut', `${name} is cut off by the ${o.top ? 'upper edge' : 'side'} of the picture.`, 'More room above the head: move the camera or zoom out.', o.box);
    notes(o, said);
  } else if (box) {
    const o = boxed(p, box); if (!o) { not.push('the hero: the box is too small or fills the picture'); return; }
    if (o.own < 0.1 && o.apart < 0.35) say(true, 'hero', `The hero gets lost: only ${pc(o.own)} of his box has colours that do not come round it, only ${pc(o.apart)} is clearly lighter or darker.`, 'Lighter or paler behind him, a light rim or a dark line round him; test it with the picture in grey.', box);
    not.push('the outline of the hero: a box is a rough measure, give scene= and the node of the hero');
  } else not.push('whether the hero stands out: say hero=');
  function notes(o, said) { p.hero = `${name}: ${pc(o.lost)} of his outline is lost (${said}).`; }
}

/** The answer for the reader. Boxes are numbered as in the marked picture. */
export function verdict(p, { notes, dot: size, not }) {
  const faults = notes.filter((n) => n.fault).length, hints = notes.length - faults; let k = 0;
  const lines = [`${faults ? count(faults, 'fault') : 'No fault'}${hints ? `, ${count(hints, 'hint')}` : ''} in ${p.w} x ${p.h} px${size.size > 1 ? `, drawn in dots of ${size.size} px` : ''}.`];
  for (const n of notes) { if (n.box) n.number = ++k; lines.push(`${n.fault ? 'FAULT' : 'hint'}${n.number ? ` ${n.number}` : ''}  ${n.text}${n.box ? ` [${part(n.box, p)}: ${n.box.join(', ')}]` : ''}\n    ${n.mend}`); }
  if (p.hero) lines.push(p.hero);
  if (not.length) lines.push(`Not judged: ${not.join('; ')}.`);
  lines.push('This counts only what can be counted. No fault does not mean beautiful: shapes, light, style and life no number sees. LOOK at the picture, large, and name what you would not show anybody.');
  return lines.join('\n');
}
