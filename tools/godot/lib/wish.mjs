// A land out of one sentence, for the games made from the start `adventure`: "a snowy village, a high tower one sees from the beginning, the way goes round, few foes".
//   lands(wish)        three of them, the best first: { land, things, sky, tones, says, facts }
//   walk(land, a, b)   how far it is on foot for our hero (a step of 1 up, a gap of one square), or -1
// No machine that thinks is asked: the words choose a skeleton (where the way turns, how high it goes) and what stands there; dice do the rest, always the same for the
// same sentence. Then each land is walked. One whose way is too short, whose light can not be reached or not be seen from the beginning, is thrown away.
import { createHash } from 'node:crypto';

const WIDE = 34, HIGH = 22;
const WORDS = {
  snow: /snow|winter|ice|frost|cold/i, sand: /desert|sand|dune|oasis|dry/i, wood: /forest|wood|tree|jungle|grove/i, houses: /village|town|house|city|market|hamlet/i,
  high: /tower|castle|mountain|peak|hill|high|climb|summit|church|temple/i, round: /round|circle|spiral|around|ring|loop|wind|wander|detour/i, straight: /straight|direct|short way|simple/i,
  islands: /island|isle|sea|harbou?r|jump|gap|coast|lake|river|bridge/i, night: /night|dark|moon/i, evening: /evening|sunset|dusk|dawn|autumn/i,
  calm: /calm|peaceful|no foe|no enem|quiet|cosy|cozy|without foe/i, few: /few|some foe|easy/i, many: /many|danger|hard|war|foes everywhere|battle/i, small: /small|tiny|little|short/i, large: /large|big|huge|long/i,
  secret: /secret|hidden|treasure|chest/i };
const TONES = {
  snow: { grass: '#e6eef5', earth: '#8a90a4', stone: '#b9c4d4' }, sand: { grass: '#e2c484', earth: '#b98a58', stone: '#a08a70' }, wood: { grass: '#6fae58', earth: '#8a6a48', stone: '#7f8a86' } };

const dice = (text) => { let s = createHash('sha256').update(text).digest().readUInt32LE(0) || 1; return () => { s ^= s << 13; s ^= s >>> 17; s ^= s << 5; return (s >>> 0) / 4294967296; }; };

const at = (land, x, z) => (land[z]?.[x] ?? -1);

/** From one square to the next as our hero can: up a step of 1, down any, over one square of water when the other side is no higher than a step. */
export function walk(land, from, to) {
  const far = new Map([[from.join(), 0]]), row = [from];
  for (const [x, z] of row) {
    const h = at(land, x, z), d = far.get(`${x},${z}`);
    if (x === to[0] && z === to[1]) return d;
    for (const [dx, dz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      for (const k of [1, 2]) {
        const n = [x + dx * k, z + dz * k], hn = at(land, ...n);
        if (k === 2 && at(land, x + dx, z + dz) >= 0) break;
        if (hn < 0 || hn > h + 1 || far.has(n.join())) continue;
        far.set(n.join(), d + k);
        row.push(n);
      }
    }
  }
  return -1;
}

/** Can one who stands here see the light over there? */
export function seen(land, [ax, az], [bx, bz]) {
  const a = at(land, ax, az) + 1.6, b = at(land, bx, bz) + 1.8, n = 80;
  for (let i = 1; i < n; i++) {
    const t = i / n, x = Math.floor(ax + 0.5 + (bx - ax) * t), z = Math.floor(az + 0.5 + (bz - az) * t);
    if ((x !== bx || z !== bz) && at(land, x, z) > a + (b - a) * t) return false;
  }
  return true;
}

/** Where the way turns: [x, z] in parts of the picture, by what the sentence wants. */
function skeleton(is, roll) {
  const flip = roll() < 0.5;
  let turns;
  if (is.high) {                                                       // along the edges, then up round a tower: all turns lie in line with the one before
    const n = (v) => v + (roll() - 0.5) * 0.10, [a, b, c, d, e] = [n(0.14), n(0.86), n(0.80), n(0.24), n(0.46)];
    turns = is.straight ? [[a, e], [0.78, e]] : is.round ? [[a, c], [b, c], [b, d], [n(0.36), d]] : [[a, c], [n(0.46), c], [0, d], [b, d]].map((t, i, all) => (i === 2 ? [all[1][0], d] : t));
    return turns.map(([x, z]) => [flip ? 1 - x : x, z]);
  }
  if (is.straight) turns = [[0.10, 0.70], [0.35, 0.62], [0.62, 0.50], [0.88, 0.28]];
  else if (is.round) turns = [[0.12, 0.62], [0.30, 0.86], [0.66, 0.84], [0.88, 0.58], [0.80, 0.20], [0.44, 0.22]];
  else turns = [[0.10, 0.78], [0.42, 0.84], [0.50, 0.48], [0.22, 0.30], [0.52, 0.14], [0.88, 0.24], [0.84, 0.56]].slice(0, is.small ? 5 : is.large ? 7 : 6);
  return turns.map(([x, z]) => [flip ? 1 - x : x, z]).map(([x, z]) => [x + (roll() - 0.5) * 0.05, z + (roll() - 0.5) * 0.05]);
}

function build(is, roll) {
  const wide = is.small ? 26 : is.large ? WIDE : 30, high = is.small ? 17 : is.large ? HIGH : 20;
  const turns = skeleton(is, roll).map(([x, z]) => [Math.min(wide - 3, Math.max(2, Math.round(x * (wide - 1)))), Math.min(high - 3, Math.max(2, Math.round(z * (high - 1))))]);
  const climb = is.straight && !is.high ? 2 : is.high ? 1 + Math.floor(roll() * 2) : 2 + Math.floor(roll() * 3);
  const land = Array.from({ length: high }, () => Array(wide).fill(-1));
  // the way: along and then across, square by square, and it climbs a step now and then, most of it late
  const way = [[...turns[0]]], corners = [];
  for (let i = 1; i < turns.length; i++) {
    const [ax, az] = way.at(-1), [bx, bz] = turns[i], first = Math.abs(bx - ax) > Math.abs(bz - az) ? 'x' : 'z';
    let x = ax, z = az;
    for (const axis of first === 'x' ? ['x', 'z'] : ['z', 'x']) {
      while (axis === 'x' ? x !== bx : z !== bz) { if (axis === 'x') x += Math.sign(bx - x); else z += Math.sign(bz - z); way.push([x, z]); }
      if ((ax !== bx && az !== bz && axis === first) || axis !== first) corners.push(way.length - 1);
    }
  }
  const long = way.length, heights = way.map((_, i) => 1 + Math.round(climb * Math.max(0, (i - 4) / (long - 7)) ** 1.35)).map((h) => Math.min(h, 1 + climb));
  for (let i = 1; i < long; i++) heights[i] = Math.min(heights[i], heights[i - 1] + 1);
  way.forEach(([x, z], i) => { if (at(land, x, z) < 0) land[z][x] = heights[i]; });
  const fill = (cx, cz, r, h, own = 0.9) => { for (let z = 1; z < high - 1; z++) for (let x = 1; x < wide - 1; x++) if (land[z][x] < 0 && ((x - cx) / r) ** 2 + ((z - cz) / (r * own)) ** 2 < 1 + (roll() - 0.5) * 0.4) land[z][x] = h; };
  const wet = is.islands ? new Set() : null;
  if (wet) {                                                          // a gap to jump on straight and level pieces, away from the turns
    for (let i = 6; i < long - 5 && wet.size < (is.large ? 4 : 3); i++) {
      const [a, b, c] = [way[i - 1], way[i], way[i + 1]];
      if ((a[0] === c[0] || a[1] === c[1]) && heights[i - 1] === heights[i + 1] && corners.every((k) => Math.abs(k - i) > 2) && roll() < 0.30) { wet.add(`${b[0]},${b[1]}`); i += 5; }
    }
  }
  way.forEach(([x, z], i) => {                                        // as wide as two or three, never over a gap
    if (wet?.has(`${x},${z}`)) return;
    for (const [dx, dz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (at(land, x + dx, z + dz) < 0 && x + dx > 0 && x + dx < wide - 1 && z + dz > 0 && z + dz < high - 1 && roll() < 0.72 && !(wet && [...wet].some((w) => { const [a, b] = w.split(',').map(Number); return Math.abs(a - x - dx) + Math.abs(b - z - dz) < 2; }))) land[z + dz][x + dx] = heights[i];
  });
  if (wet) for (const w of wet) { const [x, z] = w.split(',').map(Number); land[z][x] = -1; }
  const rooms = turns.map((t) => [t, heights[way.findIndex(([x, z]) => x === t[0] && z === t[1])]]);
  rooms.forEach(([[x, z], h], i) => fill(x, z, i === 0 ? 4.6 : 2.6 + roll() * 1.5 + (is.houses && i < 3 ? 1.4 : 0), h));
  if (wet) for (const w of wet) { const [x, z] = w.split(',').map(Number); land[z][x] = -1; }
  if (is.high) {                                                     // the tower: from the last turn on round one square, a step up each time, and the light stands on its top
    const [ex, ez] = way.at(-1), [bx, bz] = way.at(-2), dx = Math.sign(ex - bx), dz = Math.sign(ez - bz), side = roll() < 0.5 ? 1 : -1, sx = -dz * side, sz = dx * side;
    let h = heights.at(-1);
    const from = way.length;
    for (const [a, b] of [[1, 0], [2, 0], [3, 0], [3, 1], [3, 2], [2, 2], [2, 1]]) {      // a: on, b: to the side
      const x = ex + dx * a + sx * b, z = ez + dz * a + sz * b;
      if (x < 1 || z < 1 || x > wide - 2 || z > high - 2) return null;
      h = Math.min(9, h + 1);
      way.push([x, z]); heights.push(h); land[z][x] = h;
    }
    corners.push(from + 2, from + 4, from + 5);
  }
  // a place beside the way, for who looks round
  let nook = null;
  for (let t = 0; t < 60 && !nook; t++) {
    const x = 2 + Math.floor(roll() * (wide - 4)), z = 2 + Math.floor(roll() * (high - 4));
    const near = way.reduce((m, [a, b], i) => { const d = Math.abs(a - x) + Math.abs(b - z); return d < m[0] ? [d, i] : m; }, [99, 0]);
    if (near[0] > 3 && near[0] < 7 && at(land, x, z) < 0) {
      const [a, b] = way[near[1]], h = heights[near[1]];
      if (a !== x && b !== z || wet?.has(`${a},${b}`)) continue;
      for (let k = 0; k <= near[0]; k++) { const p = [a + Math.sign(x - a) * k, b + Math.sign(z - b) * k]; if (at(land, ...p) < 0) land[p[1]][p[0]] = h; }
      fill(x, z, 1.7, h);
      nook = [x, z];
    }
  }
  return { land, way, heights, corners, rooms, nook, climb, wet: wet?.size ?? 0 };
}

function dress(is, roll, l) {
  const { land, way, corners, rooms, nook } = l, high = land.length, wide = land[0].length;
  const things = land.map((r) => r.map(() => '.'));
  const start = way[0], end = way.at(-1);
  const free = (x, z) => at(land, x, z) >= 0 && things[z][x] === '.';
  const room = (x, z) => Math.hypot(x - start[0], z - start[1]) > 3.6;                   // nothing high between the hero and the camera behind him, when it begins
  const put = (x, z, sign) => { if (free(x, z)) { things[z][x] = sign; return true; } return false; };
  put(...start, 'P');
  put(...end, 'G');
  const marks = corners.filter((c) => c < way.length - 1);
  if (!marks.every((c, i) => put(...way[c], String(i + 1)))) return null;                      // the way turns twice in one square, or over water
  const on = new Set(way.map((p) => p.join()));
  const beside = (x, z) => [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => on.has(`${x + a},${z + b}`));
  const some = (test) => { for (let t = 0; t < 300; t++) { const x = 1 + Math.floor(roll() * (wide - 2)), z = 1 + Math.floor(roll() * (high - 2)); if (free(x, z) && !on.has(`${x},${z}`) && test(x, z)) return [x, z]; } return null; };
  const flat = (x, z) => [-1, 0, 1].every((a) => [-1, 0, 1].every((b) => at(land, x + a, z + b) === at(land, x, z)));
  if (nook) put(...nook, 'C');
  else { const p = some((x, z) => !beside(x, z)); if (p) put(...p, 'C'); }
  for (let i = 0; i < (is.houses ? 4 : is.calm ? 1 : 0); i++) {
    const p = some((x, z) => flat(x, z) && !beside(x, z) && [-1, 0, 1].every((a) => [-1, 0, 1].every((b) => things[z + b][x + a] === '.' && !on.has(`${x + a},${z + b}`))) && room(x, z));
    if (p) put(...p, 'H');
  }
  const inLand = land.flat().filter((h) => h >= 0).length;
  for (let i = 0; i < inLand * (is.wood ? 0.10 : is.sand ? 0.015 : 0.035); i++) { const p = some((x, z) => room(x, z) && (!beside(x, z) || is.wood && roll() < 0.3)); if (p) put(...p, 'T'); }
  corners.forEach((c) => { const [x, z] = way[c]; const p = [[1, 1], [-1, 1], [1, -1], [-1, -1]].map(([a, b]) => [x + a, z + b]).find(([a, b]) => free(a, b) && !on.has(`${a},${b}`)); if (p && roll() < 0.6) put(...p, 'L'); });
  const foes = is.calm ? 0 : is.few || is.small ? 2 : is.many ? 6 : 4;
  let left = foes;
  for (const [[x, z]] of rooms.slice(1).concat(rooms.slice(2))) { if (left <= 0) break; const p = [[1, 0], [0, 1], [-1, 0], [0, -1], [2, 0], [0, 2]].map(([a, b]) => [x + a, z + b]).find(([a, b]) => free(a, b) && at(land, a, b) === at(land, x, z) && !(a === end[0] && b === end[1])); if (p && put(...p, 'f')) left--; }
  way.forEach(([x, z], i) => { if (i > 3 && i % 5 === 0) put(x, z, 'o'); });
  for (let i = 0; i < 3; i++) { const p = some((x, z) => beside(x, z)); if (p) put(...p, 'B'); }
  return { things, foes: foes - left, start, end };
}

/** Three lands for a sentence. */
export function lands(wish, many = 3) {
  const is = Object.fromEntries(Object.entries(WORDS).map(([k, r]) => [k, r.test(wish)]));
  if (is.calm) is.many = is.few = false;
  const good = [];
  for (let i = 0; i < 160 && good.length < many * 4; i++) {
    const roll = dice(`${wish.toLowerCase().trim()} ${i}`), l = build(is, roll);
    if (!l) continue;
    const d = dress(is, roll, l);
    if (l.corners.filter((c) => c < l.way.length - 1).length > 9) continue;                 // the test player knows the signs 1 to 9
    const goes = l.way.every(([x, z], n) => { const next = l.way[n + 1]; return !next || at(l.land, x, z) < 0 || at(l.land, ...next) <= at(l.land, x, z) + 1; });
    if (!d || !goes) continue;                                                                    // one part of the way was built over by another
    const foot = walk(l.land, d.start, d.end), air = Math.hypot(d.start[0] - d.end[0], d.start[1] - d.end[1]);
    const view = seen(l.land, d.start, d.end), chest = d.things.flatMap((r, z) => r.map((s, x) => [s, x, z])).find(([s]) => s === 'C');
    const box = chest ? walk(l.land, d.start, [chest[1], chest[2]]) : -1;
    if (foot < 0 || foot < (is.straight ? 12 : air * 1.15) || is.high && !view || is.secret && box < 0) continue;
    if (is.islands && l.wet === 0) continue;
    good.push({ l, d, facts: { squares: foot, around: foot / air, seen: view, climb: Math.max(...l.heights) - 1, gaps: l.wet, foes: d.foes, chest: box }, i });
  }
  good.sort((a, b) => (b.facts.seen - a.facts.seen) || b.facts.around - a.facts.around);
  const apart = [];
  for (const g of good) if (apart.length < many && apart.every((o) => o.l.climb !== g.l.climb || Math.abs(o.facts.squares - g.facts.squares) > 2 || o.facts.gaps !== g.facts.gaps)) apart.push(g);
  for (const g of good) if (apart.length < many && !apart.includes(g)) apart.push(g);
  const ground = is.snow ? 'snow' : is.sand ? 'sand' : is.wood ? 'wood' : '';
  return apart.map((g) => ({
    land: g.l.land.map((r) => r.map((h) => (h < 0 ? '~' : String(Math.min(h, 9)))).join('')), things: g.d.things.map((r) => r.join('')),
    sky: is.night ? 'night' : is.evening ? 'evening' : 'day', tones: ground ? TONES[ground] : {}, says: wish.trim().replace(/["\\\n]/g, ' ').slice(0, 90), facts: g.facts,
    heard: Object.keys(is).filter((k) => is[k]) }));
}

/** Land and things in one picture of signs: what stands there, or how high it is. */
export const drawn = (l) => l.land.map((r, z) => [...r].map((h, x) => (l.things[z][x] === '.' ? (h === '~' ? ' ' : h) : l.things[z][x])).join('')).join('\n');
