// A game as a link: what comes out is what went in, and whatever is broken, too long or swollen is refused in plain words.
const { test } = require('node:test');
const assert = require('node:assert');
const zlib = require('node:zlib');
const C = require('../page/choices.js'), L = require('../page/link.js'), W = require('../page/words.js'), Z = require('../page/zip.js');
const first = C.first(), bare = (g) => ({ ...g, way: [] }), there = async (g) => { const t = await L.pack(g); assert.match(t, /^[01][A-Za-z0-9_-]+$/, 'only letters that every chat leaves alone'); return [t, await L.unpack(t)]; };
const link = (v, how = '1') => { const whole = Buffer.from(v), sum = Buffer.alloc(4); sum.writeUInt32BE(Z.crc(whole)); return how + Buffer.concat([sum, how === '1' ? zlib.deflateRawSync(whole) : whole]).toString('base64url'); };

test('packed and unpacked is the same game: the first one, every beginning, and a hundred dice', async () => {
  const [short, again] = await there(first); assert.deepStrictEqual(again, bare(first)); assert.ok(short.length < 420, 'the first game: ' + short.length);
  for (const id of Object.keys(C.all.starts)) { const g = C.change(C.change(first, C.all.starts[id].game), { name: 'Zoe & Ida 7' }), [t, out] = await there(g); assert.deepStrictEqual(out, bare(g), id); assert.ok(t.length < 1500, id + ' ' + t.length); }
  let seed = 11, g = first; const dice = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < 100; i++) { g = C.change(g, W.surprise(g, dice).changes); assert.deepStrictEqual((await there(g))[1], bare(g)); }
});

test('all own moves and all own sounds go along', async () => {
  const moves = {}, noises = {}; for (const id of Object.keys(C.all.moves)) moves[id] = C.all.moves[id].keys; for (const id of Object.keys(C.all.noises)) noises[id] = { kind: 'bell', high: 13, long: 77, slide: 4, rough: 91 };
  const g = C.change(first, { moves, noises }); assert.strictEqual(Object.keys(g.moves).length, Object.keys(C.all.moves).length); const [t, out] = await there(g); assert.deepStrictEqual(out, bare(g)); assert.ok(t.length < 14000, 'the longest link: ' + t.length);
});

test('without a browser that can pack it still goes, only longer', async () => {
  const kept = globalThis.CompressionStream; delete globalThis.CompressionStream; let t; try { t = await L.pack(first); } finally { globalThis.CompressionStream = kept; }
  assert.strictEqual(t[0], '0'); assert.deepStrictEqual(await L.unpack(t), bare(first));
});

test('a link that is torn, empty, far too long, swollen, from tomorrow or none of ours is refused in plain words', async () => {
  const id = Object.keys(C.all.starts).pop(), whole = await L.pack(C.change(first, C.all.starts[id].game)); assert.ok(whole.length > 100);
  const no = async (t, says) => { const e = await L.unpack(t).then(() => null, (x) => x); assert.ok(e, String(t).slice(0, 40)); assert.match(e.message, says); assert.doesNotMatch(e.message, /JSON|undefined|token|stream|Error/i, e.message); };
  for (const t of ['', '1', '1abc', 'x' + whole.slice(1), '1' + '%%%', whole.slice(0, whole.length >> 1), whole.slice(0, 40) + 'AAAA' + whole.slice(44)]) await no(t, /torn/);
  for (let i = 1; i < whole.length; i++) await no(whole.slice(0, i) + (whole[i] === 'A' ? 'B' : 'A') + whole.slice(i + 1), /torn|too long/);      // one letter that a chat has changed
  await no('1' + 'A'.repeat(200001), /too long/); await no('0' + 'A'.repeat(200001), /too long/);
  const at = Date.now(); await no(link(Buffer.alloc(60e6, 32)), /too long/); assert.ok(Date.now() - at < 1500, 'and it does not blow itself up first');
  for (const end of ['.', ')', '!"', ' ']) assert.strictEqual((await L.unpack(whole + end)).room.length, first.room.length, 'a chat that hangs ' + end + ' on it does no harm');
  await no(link('{"remi": 99}'), /newer/); await no(link('{"hello": 1}'), /none of my games/); await no(link('[1,2'), /torn/);
  assert.strictEqual((await L.unpack(link(JSON.stringify({ remi: 1, name: '<b>Bad</b>\u0000', room: ['###'], hero: { look: '__proto__' }, feel: { jump: 9999 } })))).feel.jump, 100, 'what comes in is cleaned like everything else');
});

test('words made to keep him busy are refused at once', async () => {
  const soon = (name, f) => { const at = Date.now(); const out = f(); const ms = Date.now() - at; assert.ok(ms < 200, `${name}: ${ms} ms`); return out; }, no = (t) => assert.throws(() => C.read(t), /can't read that text|none of my games/);
  const x = '{"remi":1,"name":"Moss Bell","x":"' + '```{'.repeat(25000) + '"' + '}'.repeat(99000), y = '```{'.repeat(20000) + '} '.repeat(59000);
  soon('fences and braces', () => no(x)); soon('fences and spaces', () => no(y)); soon('fences', () => no('```json {'.repeat(20000))); soon('spaces', () => no('```' + ' '.repeat(190000)));
  assert.strictEqual(soon('fences in a name', () => C.read('{"remi":1,"name":"Moss Bell","x":"' + '```{'.repeat(25000) + '"}')).name, 'Moss Bell');
  const at = Date.now(); for (const t of ['0' + '!'.repeat(200000), '1' + '!A'.repeat(100000), '!'.repeat(5e6)]) await assert.rejects(L.unpack(t), /torn|too long/); assert.ok(Date.now() - at < 200, Date.now() - at + ' ms');
});

test('a text out of a chat is read with its fence and the words around it', () => {
  const g = JSON.stringify({ remi: 1, name: 'Moss Bell' }), a = '```';
  for (const t of [g, '\uFEFF' + g, `${a}json\n${g}\n${a}`, `Here is my game:\n\n${a}\n${g}\n${a}\nHave fun { with } it!`, `${a}${g}${a}`, `a ${a}js\nlet a = {b: 1}\n${a}\n${g}`.replace(/^a .*\n.*\n.*\n/, ''), '  ' + g + '\n']) assert.strictEqual(C.read(t).name, 'Moss Bell', t);
  for (const t of ['', 'hello', '{', `${a}\nhello\n${a}`, `${a}{${a}`]) assert.throws(() => C.read(t), /can't read that text/, t);
});
