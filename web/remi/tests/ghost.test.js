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
  assert.deepEqual(w.said, [[{ type: 'remi:ready' }, GC]]);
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
