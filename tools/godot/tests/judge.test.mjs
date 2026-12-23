// The judge of ugly pictures: every fault is found in a picture made for it and gone when it is mended; good pictures of the studio pass.
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { STUDIO, app, folder, inStudio } from './helper.mjs';
import { toy } from './toy.mjs';
import { job } from '../lib/godot.mjs';
import { judge, verdict } from '../lib/judge.mjs';

const picture = (w, h, colour) => { const d = new Uint8Array(w * h * 4); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) d.set([...colour(x, y), 255], (y * w + x) * 4); return { w, h, d }; };
const at = (p, x, y) => { const i = (Math.min(p.h - 1, Math.max(0, y)) * p.w + Math.min(p.w - 1, Math.max(0, x))) * 4; return [p.d[i], p.d[i + 1], p.d[i + 2]]; };
const dice = (x, y, k = 0) => { let n = Math.imul(x + 101, 374761393) + Math.imul(y + 57, 668265263) + Math.imul(k + 7, 1274126177); n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 4294967296; };
const larger = (p, w, h, by) => picture(w, h, (x, y) => at(p, Math.floor(x / by), Math.floor(y / by)));
/** A room of dots, 320 x 180: a wall of stones of many sizes, a ground with an edge, things on it. */
const COLOURS = [[34, 40, 72], [44, 52, 92], [52, 66, 108], [40, 36, 66], [70, 84, 126], [28, 30, 56]];
const room = (x, y) => {
  if (y > 150) return y < 153 ? [200, 170, 110] : COLOURS[Math.floor(dice(x >> 2, y >> 1, 3) * 3)].map((v) => v + 12);
  const row = Math.floor(y / 11), along = x + Math.floor(dice(row, 1) * 40), stone = Math.floor(along / (14 + Math.floor(dice(row, 2) * 9)));
  return y % 11 === 0 ? [20, 20, 40] : dice(x, y, 5) > 0.93 ? [90, 104, 146] : COLOURS[Math.floor(dice(stone, row, 4) * 6)];
};
const small = picture(320, 180, room), good = larger(small, 1280, 720, 4);
const kinds = (p, more) => judge(p, more).notes.filter((n) => n.fault).map((n) => n.what);
const over = (p, box, colour) => picture(p.w, p.h, (x, y) => (x >= box[0] && y >= box[1] && x < box[0] + box[2] && y < box[1] + box[3] ? colour(x, y, at(p, x, y)) : at(p, x, y)));

test('a good room of dots has no fault, and the answer says that this is no beauty', () => {
  const found = judge(good); assert.deepEqual(found.notes.filter((n) => n.fault), []); assert.equal(found.dot.size, 4);
  assert.match(verdict(good, found), /^No fault.*dots of 4 px[^]*Not judged:.*hero[^]*No fault does not mean beautiful/);
});

test('a dark frame, blur, uneven and mixed dots are found, and nothing else', () => {
  const in640 = larger(small, 640, 360, 2);
  assert.deepEqual(kinds(picture(1280, 720, (x, y) => (x >= 320 && x < 960 && y >= 180 && y < 540 ? at(in640, x - 320, y - 180) : [6, 6, 10]))), ['frame']);
  const soft = picture(1280, 720, (x, y) => { const [u, v] = [(x + 0.5) / 4 - 0.5, (y + 0.5) / 4 - 0.5], [a, b] = [Math.floor(u), Math.floor(v)], [s, t] = [u - a, v - b]; return [0, 1, 2].map((k) => (at(small, a, b)[k] * (1 - s) + at(small, a + 1, b)[k] * s) * (1 - t) + (at(small, a, b + 1)[k] * (1 - s) + at(small, a + 1, b + 1)[k] * s) * t); });
  assert.deepEqual(kinds(soft), ['blur']);
  assert.deepEqual(kinds(soft, { lossy: true }), [], 'a jpg blurs by itself');
  assert.deepEqual(kinds(larger(small, 800, 450, 2.5)), ['uneven']);
  assert.deepEqual(kinds(over(good, [400, 200, 320, 256], (x, y) => COLOURS[Math.floor(dice(x >> 3, y >> 3, 9) * 6)].map((v) => v * 1.5))), ['mixed'], 'dots of 8 px among dots of 4');
  assert.deepEqual(kinds(over(good, [300, 200, 500, 300], (x, y, was) => ((x * 7 + y * 3) % 37 < 9 ? [230, 220, 200] : was))), ['mixed'], 'fine lines over dots');
});

test('a dark margin into which the drawing fades is no frame', () => {
  const at_ = (x, y) => Math.min(x - 30, 1249 - x, y - 30, 689 - y), page = picture(1280, 720, (x, y) => { const k = Math.min(1, Math.max(0, at_(x, y)) / 40); return at(good, x, y).map((v, i) => Math.round([8, 8, 30][i] * (1 - k) + v * k)); });
  assert.deepEqual(kinds(page), []);
  assert.deepEqual(kinds(picture(1280, 720, (x, y) => (x >= 540 && x < 740 && y >= 320 && y < 400 ? at(good, x, y) : [8, 8, 14]))), ['flat'], 'a small sign on a dark page is a page, no game in a frame');
});

test('bare parts, one piece again and again, and the grey of an empty scene are found', () => {
  assert.deepEqual(kinds(over(good, [0, 612, 1280, 108], () => [43, 49, 73])), ['flat']);
  assert.deepEqual(kinds(over(good, [100, 60, 900, 480], () => [43, 49, 73])), ['flat']);
  assert.deepEqual(kinds(over(good, [100, 60, 400, 480], () => [77, 77, 77])), ['grey']);
  assert.deepEqual(kinds(larger(picture(320, 180, (x, y) => (y > 90 ? COLOURS[Math.floor(dice(x % 16, y % 16, 6) * 6)] : room(x, y))), 1280, 720, 4)), ['again']);
  assert.deepEqual(kinds(picture(640, 360, () => [9, 9, 20])), ['nothing']);
});

test('in a painted picture a straight cut is found', () => {
  const [one, two] = [cloud(1), cloud(50)], painted = picture(960, 540, one);
  assert.deepEqual(kinds(painted), []);
  assert.deepEqual(kinds(picture(960, 540, (x, y) => (y < 270 ? one(x, y) : two(x, y).map((v) => v + 85)))), ['cut']);
  const shade = (n) => [[250, 180, 60], [240, 230, 150], [210, 250, 90], [250, 150, 220]][Math.floor(dice(n >> 5, 9) * 4)];
  assert.deepEqual(kinds(over(painted, [0, 400, 960, 5], (x, y, was) => shade(x)), { lossy: true }), [], 'the lit edge of a road is drawn, not cut');
  assert.deepEqual(kinds(picture(960, 540, (x, y) => ([90, 170, 410, 560, 610, 830].some((v) => x >= v && x < v + 2) ? shade(y) : one(x, y))), { lossy: true }), [], 'nor is a grid of lines');
  assert.deepEqual(kinds(over(painted, [0, 0, 330, 540], (x, y, was) => was.map((v, i) => Math.round(v * 0.45 + [20, 24, 44][i] * 0.55)))), [], 'nor the edge of a see-through panel');
  assert.deepEqual(kinds(picture(960, 540, (x, y) => (x < 330 ? one(x, y) : two(x, y).map((v) => v + 85)))), ['cut'], 'but two pictures side by side are');
});

test('letters with soft edges in a drawing of dots are found when the scene says that the font has them', () => {
  const dark = over(good, [400, 100, 480, 80], () => [24, 26, 44]), word = (soft) => [{ text: 'COINS 0', name: 'Coins', box: [480, 112, 164, 28], letter: 20, fits: true, soft, rim: null }];
  const hard = write(dark, 480, 116, 4, [240, 230, 200]), smooth = picture(1280, 720, (x, y) => { const q = at(hard, x, y), near = [at(hard, x - 4, y), at(hard, x + 4, y)]; return q[0] < 60 && y >= 116 && y < 136 && x >= 476 && x < 644 && near.some((v) => v[0] === 240) ? [120, 116, 110] : q; });
  assert.deepEqual(kinds(smooth, { words: word(true) }), ['soft']);
  assert.deepEqual(kinds(smooth, { words: word(false) }), [], 'a pixel font may have shades of its own');
  assert.deepEqual(kinds(hard, { words: word(true) }), [], 'a font that comes out hard is fine, whatever its settings');
});

test('smooth light over plain bars is no second kind of drawing', () => {
  const bars = picture(1280, 720, (x, y) => { const n = Math.floor((x - 60) / 100), r = Math.hypot(x - 640, y - 350), light = 70 * Math.max(0, 1 - r / 420) * (0.5 + 0.5 * Math.sin(Math.atan2(y - 350, x - 640) * 23)), bar = n >= 0 && n < 12 && (x - 60) % 100 < 50 && y >= 200 + n % 4 * 60 && y < 450 + n % 4 * 60; return (bar ? COLOURS[n % 6].map((v, i) => v + 60 + 20 * ((n + i) % 3)) : [58, 52, 94]).map((v) => Math.round(v + light)); });
  assert.ok(!kinds(bars).includes('mixed'), String(kinds(bars)));
});

const LETTERS = ['25755', '65656', '74647', '55755', '34553', '44447', '65557', '25552', '71717', '55222'];         // rows of three dots, one digit for a row
const write = (p, x0, y0, by, ink, rows = LETTERS) => over(p, [x0, y0, 10 * 4 * by, 5 * by], (x, y, was) => { const [a, b] = [Math.floor((x - x0) / by), Math.floor((y - y0) / by)]; return a % 4 < 3 && Number(rows[Math.floor(a / 4)][b]) & (4 >> a % 4) ? ink : was; });

test('letters: too small, too pale, and good ones', () => {
  const dark = over(good, [400, 100, 480, 80], () => [24, 26, 44]), fine = larger(over(small, [100, 20, 120, 24], () => [24, 26, 44]), 640, 360, 2);
  assert.deepEqual(kinds(write(dark, 480, 120, 4, [240, 230, 200])), []);
  assert.deepEqual(kinds(write(dark, 480, 120, 4, [52, 56, 80])), ['text']);
  assert.deepEqual(kinds(write(larger(fine, 1280, 720, 2), 480, 120, 2, [240, 230, 200])).includes('small'), true);
});

const cloud = (k) => (x, y) => { const v = (s, q) => { const [a, b] = [Math.floor(x / s), Math.floor(y / s)], [u, w] = [x / s - a, y / s - b].map((t) => t * t * (3 - 2 * t)); return (dice(a, b, q) * (1 - u) + dice(a + 1, b, q) * u) * (1 - w) + (dice(a, b + 1, q) * (1 - u) + dice(a + 1, b + 1, q) * u) * w; }; return [0, 1, 2].map((c) => 40 + 45 * v(160, k + c) + 60 * v(37, k + c + 5) + 8 * dice(x, y, k + 9)); };

test('what only stands in a row is no text: tufts of grass, dots of a print', () => {
  const night = over(picture(960, 540, cloud(1)), [40, 40, 700, 120], () => [40, 40, 58]);
  const blade = (x, y) => { const n = Math.floor(x / 26), top = Math.floor(dice(n, 1) * 3); return y > 14 && x % 26 > 3 && x % 26 < 19 || [5, 11, 17].some((c, i) => dice(n, i, 2) > 0.15 && y > top + dice(n, i, 4) * 3 && Math.abs(x % 26 - c - (dice(n, i, 3) - 0.5) * 7 * (17 - y) / 17) < 1.6); };
  assert.deepEqual(kinds(over(night, [60, 80, 390, 18], (x, y, was) => (blade(x - 60, y - 80) ? [66, 92, 58] : was)), { lossy: true }), [], 'grass');
  assert.deepEqual(kinds(over(night, [60, 80, 440, 18], (x, y, was) => (Math.hypot((x - 60) % 22 - 9, y - 89) < 5.5 + dice(Math.floor((x - 60) / 22), 1) * 3 ? [66, 70, 96] : was)), { lossy: true }), [], 'dots');
});

test('letters of larger dots are only a hint, whose box holds the whole line; a larger figure is a fault', () => {
  const plate = over(good, [300, 100, 760, 160], () => [24, 26, 44]), { notes } = judge(write(write(plate, 320, 116, 16, [240, 230, 200]), 480, 212, 8, [240, 230, 200])), one = notes.find((n) => n.what === 'mixed');
  assert.deepEqual([one?.fault, /letters/i.test(one?.text)], [false, true]);
  const same = ['25755', '65656', '74647', '65655', '65555', '65556', '65656', '25755', '74647', '65655'];         // letters of ten dots each
  assert.deepEqual(kinds(write(write(plate, 320, 116, 16, [240, 230, 200], same), 480, 212, 8, [240, 230, 200], same)), [], 'also when all letters have as many dots');
  const [x, y, w, h] = one.box; assert.ok(x <= 320 && x + w >= 944 && y <= 116 && y + h >= 196 && w < 740 && h < 180, String(one.box));
});

test('a hero who has the light and colour of what is behind him gets lost; a rim brings him back', () => {
  const body = (ink) => over(good, [600, 440, 64, 160], (x, y) => ink(x, y)), wall = over(good, [500, 380, 300, 232], () => [40, 44, 74]);
  const bare = wall, with_ = (ink) => over(wall, [600, 440, 64, 160], ink), ask = (p) => kinds(p, { bare, name: 'Hero' });
  assert.deepEqual(ask(with_(() => [44, 48, 80])), ['hero']);
  assert.deepEqual(ask(with_((x, y) => (x < 604 || x >= 660 || y < 444 ? [250, 220, 150] : [44, 48, 80]))), []);
  assert.deepEqual(ask(with_(() => [200, 90, 60])), []);
  assert.match(judge(wall, { bare, name: 'Hero' }).not.join(), /Hero: nothing of him/);
  assert.deepEqual(kinds(with_(() => [44, 48, 80]), { box: [600, 440, 64, 160] }), ['hero']);
  assert.deepEqual(kinds(body(() => [250, 220, 150]), { box: [600, 440, 64, 160] }), []);
});

test('good pictures of the studio have no fault, the bad one has its frame', { skip: !inStudio && 'the pictures lie in the studio' }, async () => {
  const shots = join(STUDIO, 'proof/arcade/games'), fine = ['arena/shots/2_low_furnace', 'blade/shots/2_spires', 'castle/shots/1_doorman', 'held_moon/shots/3_run', 'rungun/shots/2_train', 'street/shots/3_super', 'warden/shots/2_quarry'];
  const folder = mkdtempSync(join(tmpdir(), 'judge-')), all = [...fine, 'monsters/shots/1_battle'];
  try {
    const { value } = await job('pixels.gd', { read: all.map((f) => join(shots, `${f}.png`)), to: all.map((_, i) => join(folder, `${i}.png`)) });
    all.forEach((name, i) => { const [w, h] = value.sizes[i]; assert.deepEqual(kinds({ w, h, d: readFileSync(join(folder, `${i}.png.raw`)) }), i < fine.length ? [] : ['frame'], name); });
  } finally { rmSync(folder, { recursive: true, force: true }); }
});

test('in the marked picture every number has its own place, also when boxes lie on each other', async () => {
  const root = folder({}), png = join(root, 'a.png');
  writeFileSync(png, Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64'));
  const boxes = [[0, 0, 1, 1], [0, 0, 1, 1], [0, 0, 1, 1], [0, 0, 0.1, 0.1], [0.5, 0.5, 0.1, 0.1], [0.5, 0.5, 0.1, 0.1]];
  const { value } = await job('pixels.gd', { mark: png, boxes, numbers: [1, 2, 3, 4, 5, 6], faults: [true, true, false, true, false, true], to: join(root, 'b.png') });
  assert.equal(value.tags.length, 6); assert.deepEqual(value.size, [1280, 1280]);
  value.tags.forEach(([x, y, w, h], i) => value.tags.slice(i + 1).forEach(([X, Y, W, H]) => assert.ok(x + w <= X || X + W <= x || y + h <= Y || Y + H <= y, `${value.tags}`)));
});

const LABEL = (name, x, y, text, more = '') => `\n[node name="${name}" type="Label" parent="."]\noffset_left = ${x}.0\noffset_top = ${y}.0\noffset_right = ${x + 80}.0\noffset_bottom = ${y + 23}.0\ntext = "${text}"\n${more}`;
const BOX = (name, x, y, w, h, colour, parent = '.') => `\n[node name="${name}" type="Polygon2D" parent="${parent}"]\ncolor = Color(${colour}, 1)\npolygon = PackedVector2Array(${x}, ${y}, ${x + w}, ${y}, ${x + w}, ${y + h}, ${x}, ${y + h})\n`;

test('a scene tells more: words that run out, are covered or small, and the hero by his node', async () => {
  const stripes = Array.from({ length: 24 }, (_, i) => BOX(`S${i}`, (i * 53) % 300, (i * 37) % 200, 24 + (i % 5) * 9, 12 + (i % 3) * 7, `0.2${i % 7}, 0.3${i % 5}, 0.4${i % 9}`)).join('');
  const root = await toy({ 'shots/.gdignore': '', 'room.tscn': `[gd_scene format=3]\n\n[node name="Room" type="Node2D"]\n${BOX('Wall', 0, 0, 320, 240, '0.1, 0.12, 0.2')}${stripes}${BOX('Hero', 120, 120, 20, 60, '0.9, 0.7, 0.3')}${LABEL('Good', 20, 20, 'HELLO')}${LABEL('Out', 290, 60, 'FAR TOO LONG')}${LABEL('Tiny', 20, 100, 'tiny words', 'theme_override_font_sizes/font_size = 3\n')}${LABEL('Under', 200, 150, 'COVERED')}${BOX('Lid', 190, 140, 110, 50, '0.1, 0.12, 0.2')}` });
  const a = await app('old');
  try {
    const s = await a.call('look', { op: 'judge', project: root, scene: 'room.tscn', hero: 'Hero', to: 'shots/room.png' });
    assert.ok(s.red);
    assert.match(s.text, /"FAR TOO LONG" \(\S*Out\) runs out of the picture/); assert.match(s.text, /"COVERED" \(\S*Under\) should be there but is not to be seen/); assert.match(s.text, /too small: "tiny words"/);
    assert.deepEqual(s.text.split('\n').filter((l) => l.includes('HELLO')).map((l) => /soft edges in a drawing of dots/.test(l)), [true], 'the toy shows a small picture in large dots, and its font is smooth: nothing else is wrong with this word'); assert.match(s.text, /Hero: 0 % of his outline is lost/); assert.equal(s.content[1].type, 'image');
    assert.match(s.text, /Without them: .*shots\/room\.png\npicture: .*marked-/);
    assert.match((await a.call('look', { op: 'judge', project: root, scene: 'room.tscn', hero: 'Heros' })).text, /no node "Heros"/);
    assert.match((await a.call('look', { op: 'judge', project: root, picture: 'shots/room.png', hero: 'Hero' })).text, /A picture knows no nodes/);
    assert.match((await a.call('look', { op: 'judge', project: root, picture: 'shots/room.png', hero: '120,120,20,60' })).text, /a box is a rough measure/);
  } finally { await a.end(); }
});
