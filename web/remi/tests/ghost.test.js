// The four game builders of Ghost Code and the talk with Ghost Chat's page (page/ghost.js).   node --test web/remi/tests/ghost.test.js
'use strict';
const test = require('node:test'), assert = require('node:assert/strict');
const C = require('../page/choices.js'); globalThis.Remi.all = C.all;
require('../page/share.js');
const ghost = require('../page/ghost.js'), builder = require('../page/builder.js'), fs = require('node:fs'), path = require('node:path');
const GC = 'https://ghostchat.tech';
/** A window in a frame; `said` is what it told the page around it. */
function win(origin, more) {
  const said = [], ears = [], timers = [], parent = { postMessage: (m, to) => said.push([m, to]) };
  return Object.assign({ said, ears, timers, parent, location: { ancestorOrigins: origin ? [origin] : [] }, document: { referrer: '' }, addEventListener: (_, f) => ears.push(f), setTimeout: (f, ms) => timers.push([f, ms]), clearTimeout: () => {},
    hears(data, e) { ears.forEach((f) => f({ origin: GC, source: parent, data, ...e })); } }, more);
}

test('the four builders the owner asked for, in plain words', () => {
  assert.deepEqual(Object.keys(ghost.AGENTS), ['gamer', 'slash', 'architect', 'duo']);
  assert.deepEqual(Object.values(ghost.AGENTS).map((a) => a.name), ['Ghost Gamer', 'Ghost Slash', 'Ghost Architect', 'Ghost Duo']);
  for (const a of Object.values(ghost.AGENTS)) { assert.ok(a.good.length <= 44, a.good); assert.doesNotMatch(a.good + a.how, /\u2014|claude|gpt|opus|sonnet|qwen/i); }
});

test('who fits what is asked for', () => {
  for (const [words, who] of [['add a boss who throws bells', 'gamer'], ['', 'gamer'], ['make it 3D', 'slash'], ['more particles when I hit', 'slash'], ['ten levels and saving', 'architect'], ['a story with talking frogs', 'architect'], ['the jump is broken', 'duo'], ['the door does not open', 'duo'], ["the foe doesn\u2019t move", 'duo'], ['a sword that saves energy', 'gamer'],
    ["the door won\u2019t open", 'duo'], ["the jump isn't working", 'duo'], ['he cant move any more', 'duo'], ['light effects when I hit', 'slash'], ['snow and glowing lamps', 'slash'], ['save my progress', 'architect'], ['a light sword', 'gamer'], ['the boss never stops shooting', 'gamer'], ['a wrong turn that leads to a secret', 'gamer']]) assert.equal(ghost.fits(words), who, words);
});

test('the order holds the game, the wishes, the word for that agent, and works without the studio', () => {
  const now = C.first();
  for (const id of Object.keys(ghost.AGENTS)) {
    const t = ghost.order(now, ['Add a boss who throws bells'], id);
    assert.ok(t.includes('For ' + ghost.AGENTS[id].name + ': '), id);
    assert.ok(t.includes('Add a boss who throws bells'));
    assert.match(t, /from=remi\.json/);
    assert.match(t, /neither in this repository nor among its references/);
    for (const s of ['# block', '- plank', '^ spikes', 'o coin', 'f foe', 'P start', 'G the light']) assert.ok(t.includes(s), s);
    assert.deepEqual(C.read(/```json\n([\s\S]+?)\n```/.exec(t)[1]), now, 'the game itself comes out of it whole');
    assert.ok(t.length < 6000, `${t.length} letters`);
  }
});

test('the order for a run and shoot says what is special in it', () => {
  const now = C.change(C.first(), { kind: 'run-shoot' }), t = ghost.order(now, [], 'gamer');
  for (const s of ['new run-shoot ../', 'eight directions', 'y flyer', 'r stove', 'B the big one', '- gun: 0 to 100', 'a second gun', 'a gap']) assert.ok(t.includes(s), s);
  assert.deepEqual(C.read(/```json\n([\s\S]+?)\n```/.exec(t)[1]), now); assert.ok(t.length < 9000, `${t.length} letters`);
  assert.ok(!ghost.order(C.first(), [], 'gamer').includes('gun:'), 'the first kind keeps its order as it was');
});

test('only Ghost Chat around the page counts as Ghost Chat', () => {
  assert.equal(ghost.hostOf(win(GC)), GC);
  assert.equal(ghost.hostOf(win('https://www.ghostchat.tech')), 'https://www.ghostchat.tech');
  for (const bad of ['https://evil.example', 'https://ghostchat.tech.evil.example', 'http://ghostchat.tech', '']) assert.equal(ghost.hostOf(win(bad)), null, bad);
  assert.equal(ghost.hostOf(win('', { document: { referrer: GC + '/remi' } })), GC, 'a browser without ancestorOrigins');
  const local = (hostname) => { const w = win('http://localhost:3000'); w.location.hostname = hostname; return ghost.hostOf(w); };
  assert.equal(local('127.0.0.1'), 'http://localhost:3000', 'both at home, while we build it'); assert.equal(local('remi.ghostchat.tech'), null, 'the real page does not talk to whatever runs on somebody\u2019s computer');
  const alone = win(GC); alone.parent = alone;
  assert.equal(ghost.hostOf(alone), null, 'in a tab of its own');
});

test('inside Ghost Chat: calls until somebody answers, hands over, and hears the answer to its own order only', async () => {
  const w = win(GC); let news = 0;
  ghost.begin(w, () => news++);
  assert.deepEqual(w.said, [[{ type: 'remi:ready', drawings: true }, GC]]);
  w.timers.shift()[0](); assert.equal(w.said.length, 2, 'the page around was still waking up');
  assert.equal(ghost.inside(), false);
  w.hears({ type: 'ghostchat:remi', agents: ['duo', 'gamer', 'constructor', 7] }, { origin: 'https://evil.example' }); assert.equal(ghost.inside(), false, 'another site');
  w.hears({ type: 'ghostchat:remi', agents: ['duo', 'gamer'] }, { source: {} }); assert.equal(ghost.inside(), false, 'another window');
  w.hears({ type: 'ghostchat:remi', agents: ['duo', 'gamer', 'constructor', 7] });
  assert.deepEqual(ghost.offered(), ['gamer', 'duo']); assert.equal(news, 1);
  w.hears({ type: 'ghostchat:remi', agents: ['duo', 'gamer'] }); assert.equal(news, 1, 'the same answer again changes nothing');
  w.timers.shift()[0](); assert.equal(w.said.length, 2, 'it stops calling');
  const asked = ghost.build('gamer', 'Build it'), [m, to] = w.said[2];
  assert.equal(to, GC); assert.deepEqual({ ...m, id: 0 }, { type: 'remi:build', id: 0, agent: 'gamer', order: 'Build it' });
  for (const other of ['toString', 'b0']) w.hears({ type: 'ghostchat:remi-build', id: other, ok: true });
  w.hears({ type: 'ghostchat:remi-build', id: m.id, ok: false, error: 'sign_in' });
  assert.equal(await asked, 'sign_in');
  const late = ghost.build('duo', 'x'); w.timers.pop()[0](); assert.equal(await late, 'no', 'nobody answered: it is copied instead');
  assert.equal(await ghost.build('slash', 'x'), 'no', 'not offered there');
  assert.equal(await ghost.build('gamer', 'x'.repeat(ghost.MOST + 1)), 'no');
});

test('Ghost Chat answers that nobody can build now (Ghost Code is switched off): he stops asking and offers nobody', () => {
  const w = win(GC); let news = 0;
  ghost.begin(w, () => news++);
  w.hears({ type: 'ghostchat:remi', agents: [] });
  assert.equal(ghost.inside(), true); assert.deepEqual(ghost.offered(), []); assert.equal(news, 1, 'the panel is drawn anew');
  w.timers.shift()[0](); assert.equal(w.said.length, 1, 'an answer is an answer');
  w.hears({ type: 'ghostchat:remi', agents: ['duo'] }); assert.deepEqual(ghost.offered(), ['duo']); assert.equal(news, 2, 'switched on again');
});

test('on its own website nothing is said to anybody, and all four stand there', async () => {
  const w = win('https://somewhere.example');
  ghost.begin(w);
  assert.deepEqual([w.said.length, w.ears.length, ghost.inside(), ghost.offered().length], [0, 0, false, 4]);
  assert.equal(await ghost.build('gamer', 'x'), 'no');
});

test('one wish on each line; and the new files fetch nothing, the address of Ghost Code is only opened by a tap', () => {
  assert.deepEqual(builder.lines(' a boss \n\n  more foes\n'), ['a boss', 'more foes']);
  const many = builder.lines(Array.from({ length: 50 }, (_, i) => 'wish ' + i).join('\n')); assert.equal(many.length, 20); for (let i = 0; i < 50; i++) assert.ok(many.join('; ').split('; ').includes('wish ' + i), 'wish ' + i + ' is not lost');
  const both = ['ghost.js', 'builder.js'].map((f) => fs.readFileSync(path.join(__dirname, '../page', f), 'utf8')).join('\n');
  assert.doesNotMatch(both, /\bfetch\(|XMLHttpRequest|sendBeacon|WebSocket|\.src\s*=|innerHTML/);
  assert.deepEqual(both.match(/https?:\/\/[^'\s]+/g), ['https://ghostchat.tech/code']);
  assert.equal(both.match(/ghost\.CODE/g).length, 1); assert.match(both, /\['Open Ghost Code', function \(\) \{ root\.open\(ghost\.CODE/);
});

// ------------------------------------------------------------------------------------- a small change right here (the contract: web/remi/ASK.md)
const OFFER = { agents: ['gamer', 'duo'], price: 'about 60 credits a try', tries: 3 };
/** Inside Ghost Chat, with changing on offer. asks() is what was sent since. */
function inside(change = OFFER) {
  const w = win(GC); let news = 0; ghost.begin(w, () => news++); w.hears({ type: 'ghostchat:remi', agents: ['gamer', 'duo'], change }); w.timers.length = 0; w.said.length = 0;
  return Object.assign(w, { news: () => news, asks: () => w.said.map(([m]) => m), answers: (m, more) => w.hears({ type: 'ghostchat:remi-change', id: m.id, ok: true, text: 'Done.', cost: '58 credits', ...more }) });
}
const TRY = { of: 'w1', nth: 1, agent: 'gamer', wish: 'make it night', ask: 'the whole text', picture: '' }, failed = (error, cost = '') => ({ ok: false, text: '', cost, error });

test('changing right here is there only when Ghost Chat offers it, with a price beside it', () => {
  const w = win(GC); let news = 0; ghost.begin(w, () => news++); assert.equal(ghost.changes(), null, 'before anybody answered');
  const hello = (change, e) => w.hears({ type: 'ghostchat:remi', agents: ['gamer', 'duo'], change }, e);
  hello(undefined); assert.equal(ghost.changes(), null, 'as today'); assert.equal(news, 1);
  hello(OFFER, { origin: 'https://evil.example' }); hello(OFFER, { source: {} }); assert.equal(ghost.changes(), null, 'somebody else');
  hello(OFFER); assert.deepEqual(ghost.changes(), OFFER); assert.equal(news, 2, 'the panel is drawn anew'); hello({ ...OFFER }); assert.equal(news, 2, 'the same offer again changes nothing');
  ghost.changes().agents.push('slash'); assert.deepEqual(ghost.changes().agents, ['gamer', 'duo'], 'nobody bends the offer');
  hello({ ...OFFER, price: 'about 90 credits a try' }); assert.equal(ghost.changes().price, 'about 90 credits a try'); assert.equal(news, 3, 'a new price is shown at once');
  hello({ agents: ['toString', 'slash', 7], price: ' a \n b ', tries: 9 }); assert.deepEqual(ghost.changes(), { agents: ['slash'], price: 'a b', tries: 3 }, 'never more than three tries');
  for (const tries of [0, -1, NaN, '2', null, undefined, 1e9]) { hello({ ...OFFER, tries }); assert.equal(ghost.changes().tries, 3, String(tries)); } hello({ ...OFFER, tries: 2.7 }); assert.equal(ghost.changes().tries, 2);
  for (const none of [null, {}, [], 'gamer', { agents: [] }, { agents: 'gamer', price: 'x' }, { agents: ['magic'], price: 'x' }, { agents: ['gamer'] }, { agents: ['gamer'], price: '  ' }, { agents: ['gamer'], price: 60 }]) { hello(none); assert.equal(ghost.changes(), null, JSON.stringify(none)); }
  assert.deepEqual(ghost.offered(), ['gamer', 'duo'], 'the builders do not depend on it');
});
test('one try goes over exactly as agreed, and its answer comes back', async () => {
  const w = inside(), words = [], p = ghost.change({ ...TRY, nth: 2, picture: 'data:image/jpeg;base64,AAAA', onWords: (t) => words.push(t) }), [m, to] = w.said[0];
  assert.equal(to, GC); assert.ok(typeof m.id === 'string' && m.id.length > 6 && m.id.length <= 64); assert.deepEqual(m, { type: 'remi:change', id: m.id, of: 'w1', try: 2, agent: 'gamer', wish: 'make it night', ask: 'the whole text', picture: 'data:image/jpeg;base64,AAAA' });
  for (const text of ['It is', 'It is night', 7, 'x'.repeat(200001)]) w.hears({ type: 'ghostchat:remi-change-words', id: m.id, text }); assert.deepEqual(words, ['It is', 'It is night']);
  w.answers(m, { text: 'Night.' }); assert.deepEqual(await p, { ok: true, text: 'Night.', cost: '58 credits', error: '' });
  w.hears({ type: 'ghostchat:remi-change-words', id: m.id, text: 'too late' }); w.answers(m); assert.equal(words.length, 2); assert.equal(w.said.length, 1, 'nothing more is sent');
  const q = ghost.change({ ...TRY, onWords() { throw new Error('the panel is gone'); } }), log = console.warn; console.warn = () => {}; w.hears({ type: 'ghostchat:remi-change-words', id: w.asks()[1].id, text: 'a' }); console.warn = log; w.answers(w.asks()[1], { cost: undefined }); assert.deepEqual(await q, { ok: true, text: 'Done.', cost: '', error: '' });
});
test('an answer from anybody else, or of an odd shape, is none', async () => {
  const w = inside(); let done = false; const p = ghost.change(TRY), m = w.asks()[0]; p.then(() => { done = true; });
  w.hears({ type: 'ghostchat:remi-change', id: m.id, ok: true, text: 'x' }, { origin: 'https://evil.example' }); w.hears({ type: 'ghostchat:remi-change', id: m.id, ok: true, text: 'x' }, { source: {} });
  for (const id of ['toString', '__proto__', 'c0', undefined, 5, null, {}]) w.hears({ type: 'ghostchat:remi-change', id, ok: true, text: 'x' }); w.hears(null); w.hears('ghostchat:remi-change'); await null; await null; assert.equal(done, false);
  w.hears({ type: 'ghostchat:remi-change', id: m.id, ok: true, text: { toString: 1 } }); assert.deepEqual(await p, failed('failed'));
  for (const [more, error] of [[{ ok: false, error: 'sign_in' }, 'sign_in'], [{ ok: false, error: 'credits' }, 'credits'], [{ ok: false, error: 'busy' }, 'busy'], [{ ok: false, error: 'stopped' }, 'stopped'], [{ ok: false, error: 'bad_request' }, 'bad_request'], [{ ok: false, error: 'failed' }, 'failed'], [{ ok: false, error: 'something new' }, 'failed'], [{ ok: false }, 'failed'], [{ ok: 'yes' }, 'failed'], [{ text: 'x'.repeat(200001) }, 'long'], [{ text: undefined }, 'failed']]) {
    w.said.length = 0; const q = ghost.change(TRY); w.answers(w.asks()[0], { cost: undefined, ...more }); assert.deepEqual(await q, failed(error), JSON.stringify(more).slice(0, 60));
  }
  w.said.length = 0; const paid = ghost.change(TRY); w.answers(w.asks()[0], { ok: false, error: 'failed', cost: ' nothing \n' }); assert.deepEqual(await paid, failed('failed', 'nothing'), 'what it cost is said also when it went wrong');
});
test('several at once are never mixed, in whatever order they are answered', async () => {
  const w = inside(), heard = {}, all = ['a', 'b', 'c'].map((k) => ghost.change({ ...TRY, of: k, wish: k, onWords: (t) => { heard[k] = t; } })), m = w.asks(); assert.equal(new Set(m.map((x) => x.id)).size, 3);
  for (const i of [2, 0, 1]) { w.hears({ type: 'ghostchat:remi-change-words', id: m[i].id, text: 'words of ' + m[i].wish }); w.answers(m[i], { text: 'for ' + m[i].wish }); }
  assert.deepEqual((await Promise.all(all)).map((r) => r.text), ['for a', 'for b', 'for c']); assert.deepEqual(heard, { a: 'words of a', b: 'words of b', c: 'words of c' });
});
test('Stop is told to Ghost Chat once, and what comes afterwards is not heard', async () => {
  const w = inside(), words = [], p = ghost.change({ ...TRY, onWords: (t) => words.push(t) }), other = ghost.change({ ...TRY, of: 'w2' }), [m, n] = w.asks();
  p.stop(); p.stop(); assert.deepEqual(await p, failed('stopped')); assert.deepEqual(w.asks().slice(2), [{ type: 'remi:stop', id: m.id }]);
  w.hears({ type: 'ghostchat:remi-change-words', id: m.id, text: 'late' }); w.answers(m); assert.deepEqual(words, []); w.answers(n); assert.equal((await other).ok, true, 'the other one goes on');
  other.stop(); assert.equal(w.said.length, 3, 'one that is over is not stopped any more');
});
test('whoever does not answer in two minutes is stopped, so that nobody goes on paying', async () => {
  const w = inside(), p = ghost.change(TRY), [f, ms] = w.timers[0]; assert.equal(ms, 120000); f(); assert.deepEqual(await p, failed('failed')); assert.deepEqual(w.asks()[1], { type: 'remi:stop', id: w.asks()[0].id });
  const q = ghost.change(TRY), late = w.timers[1][0]; w.answers(w.asks()[2]); assert.equal((await q).ok, true); late(); assert.equal(w.said.length, 3, 'an answered one is not stopped');
});
test('sizes are checked before anything is sent: a long text is refused whole, a picture that does not fit stays at home', async () => {
  const w = inside(), url = (n) => 'data:image/png;base64,' + 'A'.repeat(n - 22);
  for (const bad of [{ ask: 'x'.repeat(24001) }, { ask: '' }, { ask: ' \n' }, { ask: 5 }, { ask: undefined }, { wish: '' }, { wish: 'x'.repeat(4001) }, { wish: null }, { of: '' }, { of: 'x'.repeat(65) }, { of: 3 }, { nth: 0 }, { nth: 4 }, { nth: 1.5 }, { nth: '1' }, { nth: NaN }]) assert.deepEqual(await ghost.change({ ...TRY, ...bad }), failed('bad_request'), JSON.stringify(bad).slice(0, 40));
  for (const agent of ['slash', 'toString', undefined]) assert.deepEqual(await ghost.change({ ...TRY, agent }), failed('failed'), 'not offered: ' + agent); assert.equal(w.said.length, 0);
  const sent = (o) => { ghost.change({ ...TRY, ...o }); return w.said.pop()[0]; }; assert.equal(sent({ ask: 'x'.repeat(24000) }).ask.length, 24000);
  assert.equal(sent({ picture: url(400000) }).picture.length, 400000);
  for (const picture of [url(400001), 'data:image/webp;base64,AAAA', 'data:image/svg+xml;base64,AAAA', 'data:image/png;base64,', 'data:image/png;base64,AA"><b>', 'data:image/png;base64,AA\nAA', 'https://evil.example/a.png', 7, null, undefined]) { const m = sent({ picture }); assert.equal(m.picture, '', String(picture).slice(0, 40)); assert.equal(m.ask, 'the whole text'); }
});
test('without Ghost Chat around it, or without an offer, nothing goes out and stop() does no harm', async () => {
  for (const w of [win('https://somewhere.example'), win(GC)]) { ghost.begin(w); w.said.length = 0; assert.equal(ghost.changes(), null); const p = ghost.change(TRY); p.stop(); assert.deepEqual(await p, failed('failed')); assert.equal(w.said.length, 0); }
  const gone = inside(); gone.hears({ type: 'ghostchat:remi', agents: ['gamer', 'duo'] }); assert.equal(ghost.changes(), null); assert.equal(gone.news(), 2, 'taken back while the panel is open'); assert.deepEqual(await ghost.change(TRY), failed('failed'));
});
test('the longest brief goes over, and a pretend answer comes back through it into the game', async () => {
  const H = require('../page/hands.js'), P = require('./pretend.js'), w = inside(), now = C.first(), wish = 'make the foes slower and give Remi a blue scarf', p = ghost.change({ ...TRY, wish, ask: H.brief(now, { wish }) });
  assert.equal(H.MOST, 24000); P.reply(w.asks()[0]).forEach((m) => w.hears(m)); const r = await p, got = H.read(r.text, now); assert.equal(r.cost, '58 credits'); assert.equal(C.change(now, got.parts).hero.second, 'sky'); assert.equal(got.big.length, 1);
});
test('Ghost Chat asks the person for a yes: the clock stands still, and with the yes the two minutes begin anew', async () => {
  const w = inside(), said = [], off = []; w.clearTimeout = (n) => off.push(n); const p = ghost.change({ ...TRY, onWaits: (on) => said.push(on) }), m = w.asks()[0], waits = (on, id = m.id, e) => w.hears({ type: 'ghostchat:remi-change-waits', id, on }, e), clocks = () => w.timers.filter(([, ms]) => ms === 120000).length;
  waits(false); waits(true, 'c0'); waits(true, '__proto__'); waits('yes'); waits(undefined); waits(true, m.id, { origin: 'https://evil.example' }); assert.deepEqual([said, off, clocks()], [[], [], 1], 'nothing of that counts');
  waits(true); waits(true); assert.deepEqual([said, off.length, clocks()], [[true], 1, 1], 'it stands still'); waits(false); waits(false); assert.deepEqual([said, clocks()], [[true, false], 2], 'two minutes from the yes, once');
  w.timers.at(-1)[0](); assert.deepEqual(await p, failed('failed')); assert.deepEqual(w.asks()[1], { type: 'remi:stop', id: m.id }); waits(true); assert.equal(said.length, 2, 'over is over');
  const q = ghost.change({ ...TRY, onWaits() { throw new Error('the panel is gone'); } }), log = console.warn; console.warn = () => {}; waits(true, w.asks()[2].id); console.warn = log; w.answers(w.asks()[2], { ok: false, error: 'stopped', cost: undefined }); assert.deepEqual(await q, failed('stopped'), 'a no');
});
test('what was on offer at the first try holds for the later ones of the same wish, and for no other', async () => {
  const w = inside(), change = (c) => w.hears({ type: 'ghostchat:remi', agents: ['gamer', 'duo'], change: c }); ghost.change(TRY); change({ agents: ['duo'], price: 'about 6000 credits a try', tries: 1 }); w.said.length = 0;
  ghost.change({ ...TRY, nth: 2 }); assert.equal(w.asks().length, 1, 'the second try of w1 goes over'); assert.deepEqual(await ghost.change({ ...TRY, nth: 4 }), failed('bad_request')); assert.deepEqual(await ghost.change({ ...TRY, of: 'w2', nth: 2, agent: 'duo' }), failed('bad_request'), 'w2 never had that offer'); assert.deepEqual(await ghost.change({ ...TRY, of: 'w2' }), failed('failed'));
  change(undefined); assert.deepEqual(await ghost.change({ ...TRY, nth: 2 }), failed('failed'), 'switched off is off');
});

test('a drawing from Pip: taken once, whole or not at all, and only from Ghost Chat', async () => {
  const w = win(GC), came = []; let answer = 'ok'; ghost.begin(w, () => {}, (d) => { came.push(d); return answer === 'throw' ? Promise.reject(new Error('x')) : Promise.resolve(answer); });
  const png = 'data:image/png;base64,iVBORw0KGgo=', send = async (d, e) => { const n = w.said.length; w.hears({ type: 'ghostchat:remi-drawing', ...d }, e); await new Promise((r) => setTimeout(r, 0)); return w.said.slice(n).map((s) => s[0]); };
  assert.deepEqual(await send({ id: 'a', game: 'gabc12', views: [{ picture: png }, { view: 'front', picture: png }] }), [{ type: 'remi:drawing-got', id: 'a', ok: true }]);
  assert.deepEqual(came, [{ views: [{ view: 'side', picture: png }, { view: 'front', picture: png }], game: 'gabc12' }]);
  assert.deepEqual(await send({ id: 'a', views: [{ picture: png }] }), [{ type: 'remi:drawing-got', id: 'a', ok: true }], 'sent twice: the same answer'); assert.equal(came.length, 1, 'and shown once');
  for (const [id, views, why] of [['b', [], 'bad'], ['c', Array(5).fill({ picture: png }), 'bad'], ['d', [{ picture: 'https://evil.example/a.png' }], 'bad'], ['e', [{ picture: png, view: 'inside' }], 'bad'], ['f', [{ picture: png + 'A'.repeat(400001) }], 'big'], ['g', 'x', 'bad'], ['h', [null], 'bad'], ['i', [{ picture: 'data:image/svg+xml;base64,AAAA' }], 'bad']])
    assert.deepEqual(await send({ id, views }), [{ type: 'remi:drawing-got', id, ok: false, why }], id);
  assert.equal(came.length, 1); assert.deepEqual(await send({ views: [{ picture: png }] }), [], 'without a number there is no answer'); assert.deepEqual(await send({ id: 'j', views: [{ picture: png }] }, { origin: 'https://evil.example' }), []);
  await send({ id: 'k', game: '../x', views: [{ picture: png }] }); assert.equal(came[1].game, '', 'no such game');
  for (const [a, why] of [['busy', 'busy'], ['big', 'big'], ['odd', 'bad'], ['throw', 'bad']]) { answer = a; assert.deepEqual(await send({ id: 'z' + a, views: [{ picture: png }] }), [{ type: 'remi:drawing-got', id: 'z' + a, ok: false, why }]); }
});
