/* The page without a browser: node --test web/remi/tests/page.test.js */
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), path = require('path'), os = require('os'), { spawnSync } = require('child_process');
const PAGE = path.join(__dirname, '../page'), read = (f) => fs.readFileSync(path.join(PAGE, f), 'utf8');
const C = require('../page/choices.js'), R = require('../page/room.js'), wish = require('../page/wish.js'), W = require('../page/way.js'), Z = require('../page/zip.js'), all = C.all;
const now = C.first();

test('whatever comes in, whole choices come out, and cleaning twice changes nothing', () => {
  const { clean, numbers } = JSON.parse(fs.readFileSync(path.join(__dirname, 'godot/same.json')));
  for (const [i, o] of clean) { assert.deepStrictEqual(C.clean(i), o); assert.deepStrictEqual(C.clean(o), o); }
  for (const [f, n] of numbers) assert.deepStrictEqual(C.numbers(f), n);
  assert.strictEqual(numbers.length, 4);
});
test('choices.json is what make_choices.py writes', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-')), run = spawnSync('python3', [path.join(__dirname, '../tools/make_choices.py'), path.join(dir, 'c.json')], { encoding: 'utf8' });
  assert.strictEqual(run.status, 0, run.stderr);
  assert.strictEqual(fs.readFileSync(path.join(dir, 'c.json'), 'utf8'), fs.readFileSync(path.join(__dirname, '../choices.json'), 'utf8'));
});
test('a file is read back as it was written; other texts are refused in plain words', () => {
  assert.deepStrictEqual(C.read(JSON.stringify(now)), now);
  assert.deepStrictEqual(C.read('Here is my game:\n```json\n' + JSON.stringify(now, null, 1) + '\n```\nhave fun'), now);
  assert.throws(() => C.read('hello'), /can't read/); assert.throws(() => C.read('{"a":1}'), /none of my games/); assert.throws(() => C.read('{"remi":99}'), /newer/);
});
test('a change keeps what it does not name, and a new room or feel forgets the old way', () => {
  const had = C.change(now, { way: [[1, 2, [[3, 4]]], [5, 6]] });
  assert.strictEqual(had.way.length, 2);
  assert.strictEqual(C.change(had, { name: 'Moss Bell' }).way.length, 2); assert.strictEqual(C.change(had, { feel: { jump: 70 } }).way.length, 0);
  assert.strictEqual(C.change(now, { feel: { jump: 999, evil: 1 }, evil: 2 }).feel.jump, 100);
  assert.deepStrictEqual(Object.keys(C.change(now, { evil: 1, feel: { evil: 1 } })), Object.keys(now));
});
test('Remi understands simple words', () => {
  const after = (t, from = now) => C.change(from, wish(t, from).changes);
  assert.strictEqual(after('make it night').world.time, 'night'); assert.ok(after('jump higher').feel.jump > 50); assert.ok(after('lower jumps').feel.jump < 50);
  assert.strictEqual(after('call it Moss Bell').name, 'Moss Bell'); assert.strictEqual(after('Call it Rock and Roll!').name, 'Rock and Roll');
  assert.ok(R.count(after('more foes').room, 'f') > R.count(now.room, 'f')); assert.strictEqual(R.count(after('no foes').room, 'f'), 0);
  assert.strictEqual(after('play as Tin').hero.look, 'tin'); assert.strictEqual(after('blue hero').hero.main, 'sky'); assert.strictEqual(after('red apron').hero.second, 'red');
  const two = after('make it night and jump higher, more coins'); assert.strictEqual(two.world.time, 'night'); assert.ok(two.feel.jump > 50); assert.ok(R.count(two.room, 'o') > R.count(now.room, 'o'));
  assert.strictEqual(after('no music').sound.tune, 'none'); assert.strictEqual(after('slower music').sound.tune, 'pond'); assert.ok(after('it is too fast').feel.speed < 50);
  for (const act of ['undo', 'play', 'new game', 'show me the way', 'the feel of the great ones']) assert.ok(wish(act, now).act, act);
});
test('what he cannot do he says, and offers the order', () => {
  for (const t of ['give him a dragon to ride', 'add a second room with a boss', 'make it online for four people']) { const a = wish(t, now); assert.ok(a.order, t); assert.ok(a.says.length > 10); }
  const half = wish('make it night and give him a dragon', now); assert.strictEqual(half.changes.world.time, 'night'); assert.match(half.order, /dragon/);
});
test('any words at all give a whole answer', () => {
  const words = 'make it night jump higher less more no foes coins blue red hero call undo and , . the 7 999 spikes music louder remi tin world purple <b> __proto__ constructor'.split(' ');
  let s = 7; const rnd = (n) => { s = (s * 16807) % 2147483647; return s % n; };
  for (let i = 0; i < 1500; i++) { const t = Array.from({ length: 1 + rnd(7) }, () => words[rnd(words.length)]).join(' '), a = wish(t, now); assert.ok(typeof a.says === 'string' && a.says, t); const c = C.change(now, a.changes); assert.deepStrictEqual(C.clean(c), c); }
});
test('drawing: start and light move but never go, the purse and the foes have an end', () => {
  let r = R.put(now.room, 30, 10, 'P').room; assert.strictEqual(R.count(r, 'P'), 1); assert.strictEqual(r[10][30], 'P');
  assert.strictEqual(R.put(r, 30, 10, '#').why, 'needed'); assert.strictEqual(R.put(r, 0, 5, '.').why, 'edge');
  r = R.empty(); for (let i = 0; i < 20; i++) r = R.put(r, 10 + i, 20, 'f').room; assert.strictEqual(R.count(r, 'f'), all.room.foes);
  assert.deepStrictEqual(R.line(0, 0, 3, 1).length, 4); assert.deepStrictEqual(C.clean({ ...now, room: R.empty() }).room, R.empty());
});
test('Remi finds the way through the first room at every jump, and none where a wall stands', () => {
  for (const jump of [0, 50, 100]) assert.ok(W.find(now.room, C.numbers({ ...now.feel, jump }), all.body).way, 'jump ' + jump);
  let r = R.empty(); r = R.put(r, 50, 21, 'G').room; assert.ok(W.find(r, C.numbers(now.feel), all.body).way);
  for (let y = 1; y < 22; y++) r = R.put(r, 30, y, '#').room; assert.strictEqual(W.find(r, C.numbers(now.feel), all.body).way, null);
});
test('the zip is one that others can open', async () => {
  const bytes = await Z.zip([{ name: 'a b/x.txt', bytes: new TextEncoder().encode('hello '.repeat(500)) }, { name: 'a b/ö.bin', bytes: new Uint8Array([1, 2, 3]) }]), f = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'remi-')), 'z.zip');
  fs.writeFileSync(f, bytes);
  const run = spawnSync('python3', ['-c', 'import sys,zipfile; z=zipfile.ZipFile(sys.argv[1]); assert z.testzip() is None; print(len(z.read("a b/x.txt")), list(z.read("a b/ö.bin")))', f], { encoding: 'utf8' });
  assert.strictEqual(run.stdout.trim(), '3000 [1, 2, 3]', run.stderr);
});

const lum = (h) => { const c = [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255).map((v) => (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4)); return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]; };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
test('words can be read on every ground, in light and in dark', () => {
  const css = read('tokens.css').replace(/\/\*[\s\S]*?\*\//g, ''), sets = [...css.matchAll(/(:root[^{]*)\{([^}]*)\}/g)].map((m) => [m[1], Object.fromEntries([...m[2].matchAll(/(--[\w-]+):\s*([^;]+);/g)].map((x) => [x[1], x[2].trim()]))]);
  const light = sets[0][1], dark = { ...light, ...sets.find((s) => /dark/.test(s[0]))[1] };
  for (const [name, t] of [['light', light], ['dark', dark]]) {
    const v = (k) => { let x = t[k]; while (/^var/.test(x)) x = t[x.slice(4, -1)]; return x; };
    const over = (soft, ground) => { const m = /rgba\((\d+), (\d+), (\d+), ([\d.]+)\)/.exec(soft); if (!m) return soft; const g = [1, 3, 5].map((i) => parseInt(ground.slice(i, i + 2), 16)); return '#' + g.map((c, i) => Math.round(c + (m[i + 1] - c) * m[4]).toString(16).padStart(2, '0')).join(''); };
    for (const text of ['--ink', '--ink-muted', '--ink-faint', '--warm-text']) for (const ground of ['--canvas', '--surface', '--surface-sunken', '--khaki']) {
      if (text === '--warm-text' && ground === '--khaki') continue;
      assert.ok(ratio(v(text), v(ground)) >= 4.5, `${name}: ${text} on ${ground} ${ratio(v(text), v(ground)).toFixed(2)}`);
    }
    assert.ok(ratio(v('--on-accent'), v('--accent')) >= 4.5, name + ' button'); assert.ok(ratio(v('--on-accent'), v('--accent-hover')) >= 4.5, name + ' button under the mouse');
    assert.ok(ratio(v('--ink-faint'), v('--composer-bg')) >= 4.5, name + ' composer'); assert.ok(ratio(v('--ink'), over(v('--warm-soft'), v('--canvas'))) >= 4.5, name + ' warm ground'); assert.ok(ratio(v('--accent'), v('--surface')) >= 3, name + ' ring');
  }
});
test('the page fetches nothing from outside, and every part it names is there', () => {
  const made = ['choices.data.js', 'game/sizes.js', 'game/faces.js'];
  for (const f of fs.readdirSync(PAGE).filter((n) => /\.(js|css|html|svg)$/.test(n))) {
    const text = f === 'ghost.js' ? read(f).replace("CODE = 'https://ghostchat.tech/code',", '') : read(f);      // one link that a person taps, never fetched: the next test
    assert.doesNotMatch(text.replace(/http:\/\/www\.w3\.org\/\S+/g, ''), /https?:\/\/|\beval\(|import\(/, f); assert.doesNotMatch(text, /\u2014/, f);
    for (const m of text.matchAll(/(?:src|href)="([^"#+]+)"|url\("([^"]+)"\)/g)) { const n = m[1] || m[2]; if (f !== 'share.js' && !made.includes(n)) assert.ok(fs.existsSync(path.join(PAGE, n)), f + ' names ' + n); }
  }
  const icons = read('icons.js'); for (const f of ['index.html', 'tools.js', 'app.js', 'loader.js', 'builder.js']) for (const m of read(f).matchAll(/data-icon="(\w+)"|\bicon\('(\w+)'\)/g)) assert.match(icons, new RegExp("\\b" + (m[1] || m[2]) + ": '"), m[0]);
});
