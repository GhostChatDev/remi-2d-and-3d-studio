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
test('Remi never does the opposite of what one says', () => {
  const same = (t, from = now) => { const a = wish(t, from); assert.deepStrictEqual(C.change(from, a.changes), from, t); assert.ok(!a.order && a.says.length > 10, t); };
  for (const t of ["don't make it night", 'dont make it night', 'please do not jump higher', 'never make it night', 'not night', 'no night please', 'remove the fog', 'no knight', "don't add more foes", 'do not remove the coins', "don't jump higher and don't make it night"]) same(t);
  const night = C.change(now, { world: { time: 'night' } }), after = (t, from = now) => C.change(from, wish(t, from).changes);
  assert.strictEqual(after('the night is too dark', night).world.time, 'noon'); assert.strictEqual(after('not so dark', night).world.time, 'noon'); assert.strictEqual(after("don't make it so dark", night).world.time, 'noon'); assert.strictEqual(after('it is too bright').world.time, 'evening');
  assert.ok(after('no jumping').feel.jump < 50); assert.ok(after('not fast enough').feel.speed > 50); assert.ok(after('he should not run so fast').feel.speed < 50); assert.ok(after("don't jump so high").feel.jump < 50); assert.ok(R.count(after('not enough coins').room, 'o') > R.count(now.room, 'o'));
  assert.strictEqual(R.count(after("I don't want any foes").room, 'f'), 0); assert.strictEqual(after("I don't want music").sound.tune, 'none'); assert.strictEqual(after("don't shake").feel.shake, 0);
  assert.strictEqual(after('why not make it night').world.time, 'night');
  const clock = C.change(now, { sound: { tune: 'clock' } }), foes = (g) => R.count(g.room, 'f');
  assert.ok(after('he is too slow').feel.speed > 50); assert.ok(after('the blows are too weak').feel.blow > 50); assert.ok(after('the music is too quiet').sound.music > 6); assert.ok(after('it is too floaty').feel.air > 50);
  assert.ok(foes(after('it is too easy')) > foes(now)); assert.ok(foes(after('too hard')) < foes(now)); assert.strictEqual(after('the music is too fast', clock).sound.tune, 'pond'); assert.strictEqual(after('the tune is too sad').sound.tune, 'run');
  assert.doesNotMatch(wish('make it night, not day', now).says, /leave/);
  const tin = C.change(now, { hero: { look: 'tin' } }); for (const t of ['Remi, make it night', 'hey Remi! make it night', 'make it night, Remi']) { const g = after(t, tin); assert.deepStrictEqual([g.hero.look, g.world.time], ['tin', 'night'], t); }
});
test('Remi hears all of it, or says what he left out', () => {
  const after = (t, from = now) => C.change(from, wish(t, from).changes);
  let g = after('start in the forest at night with a blue witch'); assert.deepStrictEqual([g.world.mood, g.world.time, g.hero.look, g.hero.main], ['meadow', 'night', 'ysa', 'sky']);
  g = after('a red knight in the morning mist'); assert.deepStrictEqual([g.hero.look, g.hero.main, g.world.mood, g.world.time], ['tin', 'red', 'mist', 'morning']);
  g = after('purple knight'); assert.deepStrictEqual([g.hero.look, g.hero.main], ['tin', 'lilac']); assert.match(wish('purple knight', now).says, /Tin/);
  g = after('lilac hero'); assert.deepStrictEqual([g.hero.main, g.world], ['lilac', now.world]); g = after('dark blue hero'); assert.deepStrictEqual([g.hero.main, g.world], ['night', now.world]);
  g = after('make it night with more foes'); assert.ok(g.world.time === 'night' && R.count(g.room, 'f') > R.count(now.room, 'f'));
  assert.strictEqual(after('a hero with a red scarf').hero.second, 'red'); assert.match(wish('add 3 coins with a dragon', now).order, /dragon/); assert.deepStrictEqual(wish('change the music with something slow', now).changes, { sound: { tune: 'pond' } });
  for (const t of ['add a double jump', 'give him a wall jump']) { const a = wish(t, now); assert.ok(a.order && !Object.keys(a.changes).length, t); }
});
test('a dance and moves of one\'s own open the tool for them, a dancing dragon does not', () => {
  for (const [t, act] of [['make him dance', 'dance'], ['Can he dance when I win?', 'dance'], ['a victory dance please', 'dance'], ['custom animations', 'moves'], ['I want to animate Remi', 'moves'], ['make my own moves', 'moves']]) { const a = wish(t, now); assert.deepStrictEqual([a.act, a.changes, a.order], [act, {}, undefined], t); }
  for (const t of ['a dancing dragon', 'animate the clouds', 'dance music', 'call it Victory Road', "don't dance", 'make him faster', 'he moves too slowly']) assert.ok(!/^(dance|moves)$/.test(wish(t, now).act), t);
  assert.strictEqual(wish('call it Victory Road', now).changes.name, 'Victory Road');
});
test('one sound is asked for by its moment, and by what it shall be like', () => {
  for (const [t, id, kind] of [['make the coin sound like a bell', 'coin', 'bell'], ['the jump should sound like a laser', 'jump', 'zap'], ['I want a wooden sound for the steps', 'step', undefined], ['steps sound wooden', 'step', 'knock'], ['when a foe falls it should sound like breaking bones', 'fall', 'crunch'], ['change the jump sound', 'jump', undefined], ['can the light sound like a fanfare?', 'light', 'notes']]) {
    const a = wish(t, now); assert.deepStrictEqual([a.act, a.sound, a.changes.noises && a.changes.noises[id].kind, a.order], ['noise', id, kind, undefined], t); assert.deepStrictEqual(Object.keys(C.change(now, a.changes).noises), kind ? [id] : [], t);
  }
  const two = wish('make it night and the coins sound like glass', now); assert.deepStrictEqual([two.changes.world.time, two.changes.noises.coin.kind], ['night', 'bell']);
  for (const t of ['louder sounds', 'the music should sound like a bell', 'no sound', 'the jump is too loud', 'more coins', 'quieter steps', 'a slow tune']) assert.notStrictEqual(wish(t, now).act, 'noise', t);
});
test('every beginning is a whole game of its own, with a way to the light', () => {
  const W = require('../page/way.js'), rooms = new Set();
  for (const [id, s] of Object.entries(C.all.starts)) {
    const g = C.clean({ remi: 1, name: s.name, ...s.game }); for (const part of ['hero', 'world', 'feel', 'sound', 'room']) assert.deepStrictEqual(g[part], s.game[part], id + ' ' + part);
    assert.ok(W.find(g.room, C.numbers(g.feel), C.all.body).way, id); rooms.add(g.room.join()); const a = wish(s.name, now); assert.deepStrictEqual([a.act, a.start, a.order], ['begin', id, undefined], s.name);
  }
  assert.ok(rooms.size === Object.keys(C.all.starts).length && rooms.size >= 5); assert.deepStrictEqual(now.room, C.all.starts.steps.game.room); assert.strictEqual(wish("let's play the climb", now).start, 'climb'); assert.notStrictEqual(wish('climb the wall', now).act, 'begin');
  const parts = (id) => C.all.starts[id].game; assert.ok(parts('coins').room.join('').match(/o/g).length >= 50 && parts('hall').room.join('').match(/f/g).length === 5, 'what their words promise is in them');
});
test('the way finder says why nobody can start, counts the foes on the way, and a touch of the light is enough', () => {
  const W = require('../page/way.js'), n = C.numbers(now.feel), find = (r) => W.find(r, n, C.all.body), empty = R.empty(), put = (r, ...s) => s.reduce((q, [x, y, c]) => R.put(q, x, y, c).room, r);
  const px = empty.map((l) => l.indexOf('P')).find((x) => x > 0), py = empty.findIndex((l) => l.includes('P'));
  assert.strictEqual(find(empty).start, 'ground'); assert.ok(find(empty).way);
  for (const [room, why] of [[put(empty, [px, py - 2, '#']), 'head'], [put(empty, [px, py - 1, '#']), 'head']]) { const f = find(room); assert.deepStrictEqual([f.start, f.way, f.done], [why, null, true]); assert.ok(W.WHY[why]); }
  const spiked = find(put(empty, [px - 1, py, '^'], [px + 1, py, '^'])); assert.ok(spiked.start === 'ground' || W.WHY[spiked.start]);
  assert.strictEqual(find(empty).foes, 0); const gx = empty.map((l) => l.indexOf('G')).find((x) => x > 0), mid = Math.round((px + gx) / 2);
  assert.strictEqual(find(put(empty, [mid, py, 'f'])).foes, 1); assert.strictEqual(find(put(empty, [mid, py, 'f'], [mid + 4, py, 'f'])).foes, 2);
  assert.strictEqual(find(put(empty, [mid, 9, '#'], [mid, 8, 'f'])).foes, 0, 'one far above the way does not count');
  const hung = find(put(empty, [mid, py - 4, 'G'])); assert.ok(hung.way && hung.way.length === 2, 'a light that hangs over the ground is touched in a jump'); assert.strictEqual(find(put(empty, [mid, 5, 'G'])).way, null, 'one under the roof is not');
});
test('every way to give a name gives that name, and nothing else', () => {
  for (const [t, name] of [['name: Leap', 'Leap'], ['change the name to Frog Hero', 'Frog Hero'], ['my game is called Pond Run', 'Pond Run'], ['the title should be Moon Yard', 'Moon Yard'], ['please rename it to Night Jump', 'Night Jump'], ['Can you call it Red Knight?', 'Red Knight']]) {
    const a = wish(t, now); assert.deepStrictEqual([a.changes, a.order], [{ name }, undefined], t); assert.doesNotMatch(a.says, /can't/, t);
  }
  const two = wish('make it night and call it Blue Hour', now); assert.deepStrictEqual(two.changes, { world: { time: 'night' }, name: 'Blue Hour' });
  assert.ok(!wish('the title is too small', now).changes.name); assert.match(wish('what is your name', now).says, /I'm Remi/); assert.match(wish('who are you?', now).says, /I'm Remi/);
});
test('letters of other lands become letters of the game, none is lost', () => {
  for (const [from, to] of [['S\u00f8n', 'Son'], ['\u0141ukasz', 'Lukasz'], ['\u00c6bler', 'AEbler'], ['c\u0153ur', 'coeur'], ['\u0110or\u0111e', 'Dorde'], ['\u00deor', 'Thor'], ['a\u00f0a', 'ada'], ['k\u0131z', 'kiz'], ['Stra\u00dfe', 'Strasse'], ['Caf\u00e9', 'Cafe'], ['Salt & Iron', 'Salt and Iron'], ['Q&A', 'Q and A'], ['&', 'and']]) assert.strictEqual(C.word(C.plain(from)), to, from);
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
test('zips are joined as they are: what is changed takes the place of the old, what is only lent stays out', async () => {
  const text = (s) => new TextEncoder().encode(s), dir = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-')), f = path.join(dir, 'z.zip');
  // one made here, one by another program, and one of no bytes at all in it
  const one = await Z.zip([{ name: 'game/a.gd', bytes: text('old '.repeat(400)) }, { name: 'studio/lent.txt', bytes: text('not yours') }, { name: 'empty', bytes: new Uint8Array(0) }]);
  assert.strictEqual(spawnSync('python3', ['-c', 'import sys,zipfile; z=zipfile.ZipFile(sys.argv[1],"w",zipfile.ZIP_DEFLATED); z.writestr("kit/b.gd","kit "*900); z.writestr("kit/ü.gd","x"); z.comment=b"with a word at the end"', f]).status, 0);
  const all = await Z.join([one, new Uint8Array(fs.readFileSync(f))], { 'game/a.gd': text('new'), 'art/c.bin': new Uint8Array([7, 8]) }, 'moss/', /^studio\//);
  assert.deepStrictEqual(Z.list(all).map((x) => x.name).sort(), ['moss/art/c.bin', 'moss/empty', 'moss/game/a.gd', 'moss/kit/b.gd', 'moss/kit/ü.gd']);
  fs.writeFileSync(f, all);
  const run = spawnSync('python3', ['-c', 'import sys,zipfile; z=zipfile.ZipFile(sys.argv[1]); assert z.testzip() is None; r=lambda n: z.read("moss/"+n); print(r("game/a.gd").decode(), len(r("kit/b.gd")), r("kit/ü.gd").decode(), list(r("art/c.bin")), len(r("empty")))', f], { encoding: 'utf8' });
  assert.strictEqual(run.stdout.trim(), 'new 3600 x [7, 8] 0', run.stderr);
  assert.throws(() => Z.list(text('<!DOCTYPE html> no such page, says the host')), /no zip/); assert.throws(() => Z.list(new Uint8Array(0)), /no zip/);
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
test('grey words in an empty box can be read too: they take the colour that is tested above', () => {
  const css = read('app.css') + read('tools.css'); for (const box of ['.composer input', '.box', '.field']) assert.match(css, new RegExp(box.replace('.', '\\.') + '::placeholder[^{}]*\\{ color: var\\(--ink-faint\\)'), box);
});
test('the page fetches nothing from outside, and every part it names is there', () => {
  const made = ['choices.data.js', 'game/sizes.js', 'game/faces.js', 'game3d/sizes.js', 'templates/'];      // templates/: tools/templates.js, and without it build.js takes the link out
  for (const f of fs.readdirSync(PAGE).filter((n) => /\.(js|css|html|svg)$/.test(n))) {
    const text = f === 'ghost.js' ? read(f).replace("CODE = 'https://ghostchat.tech/code',", '') : read(f);      // one link that a person taps, never fetched: the next test
    assert.doesNotMatch(text.replace(/http:\/\/www\.w3\.org\/\S+/g, ''), /https?:\/\/|\beval\(|import\(/, f); assert.doesNotMatch(text, /\u2014/, f);
    for (const m of text.matchAll(/(?:src|href)="([^"#+]+)"|url\("([^"]+)"\)/g)) { const n = m[1] || m[2]; if (f !== 'share.js' && !made.includes(n)) assert.ok(fs.existsSync(path.join(PAGE, n)), f + ' names ' + n); }
  }
  const icons = read('icons.js'); for (const f of ['index.html', 'tools.js', 'app.js', 'loader.js', 'builder.js', '3d.html', 'three.js']) for (const m of read(f).matchAll(/data-icon="(\w+)"|\bicon\('(\w+)'\)/g)) assert.match(icons, new RegExp("\\b" + (m[1] || m[2]) + ": '"), m[0]);
});

test('a feel that is the same again does not lose the way to the light', () => {
  const g = { ...C.first() }; g.way = W.find(g.room, C.numbers(g.feel), all.body).way; assert.ok(g.way.length > 1); const whole = C.clean(g);
  assert.deepStrictEqual(C.change(whole, { feel: whole.feel }), whole); assert.deepStrictEqual(C.change(whole, { feel: { jump: 50 } }), whole); assert.deepStrictEqual(C.change(whole, { room: whole.room.slice() }), whole); assert.deepStrictEqual(C.change(whole, { feel: { shake: 50, jump: 50.2 } }).way, whole.way);
  assert.deepStrictEqual(C.change(whole, { feel: { jump: 60 } }).way, []); assert.deepStrictEqual(C.change(whole, { room: R.empty() }).way, []); assert.deepStrictEqual(C.change(whole, { feel: { jump: 60 }, way: whole.way }).way, whole.way);
});
test('a build empties only a folder of an earlier build', () => {
  const base = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-out-')), at = (n) => path.join(base, n), tool = path.join(__dirname, '../tools/build.js');
  const build = (out, work) => { const r = spawnSync(process.execPath, [tool, '--page', '--out', at(out), '--work', at(work)], { encoding: 'utf8' }); return [r.status, r.stderr]; };
  try {
    for (const d of ['mine', 'work', 'empty']) fs.mkdirSync(at(d));
    fs.writeFileSync(at('mine/letters.txt'), 'dear'); fs.writeFileSync(at('work/first.json'), '{}');
    const [code, said] = build('mine', 'work'); assert.ok(code === 1 && /not empty and no earlier build/.test(said), said); assert.strictEqual(fs.readFileSync(at('mine/letters.txt'), 'utf8'), 'dear');
    assert.match(build('new', 'mine')[1], /mine is not empty and no earlier build/); assert.strictEqual(fs.readFileSync(at('mine/letters.txt'), 'utf8'), 'dear');
    for (let i = 0; i < 2; i++) assert.doesNotMatch(build('empty', 'work')[1], /no earlier build/);      // the second time it finds what the first one, which broke off, has left
  } finally { fs.rmSync(base, { recursive: true, force: true }); }
});
test('a file of nothing but brackets is no game, and he says it in his own words', () => {
  for (const t of ['['.repeat(99000) + ']'.repeat(99000), '{"remi":1,"name":' + '['.repeat(90000) + ']'.repeat(90000) + '}', '{"remi":1,"x":' + '{"a":'.repeat(30000) + '1' + '}'.repeat(30000) + '}']) { try { C.read(t, []); } catch (e) { assert.match(e.message, /^(I can't read that text|That is a text, but)/, t.slice(0, 30)); } }
});
