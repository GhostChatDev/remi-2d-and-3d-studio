'use strict';
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const test = require('node:test');
const vm = require('node:vm');
const png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMB/6X2mAAAAABJRU5ErkJggg==';

async function bridge() {
  const timers = new Map(), sent = [];
  let clock = 0, next = 0;
  const ctx = vm.createContext({ Blob, atob, ArrayBuffer,
    setTimeout(fn, ms) { timers.set(++next, { fn, when: clock + ms }); return next; },
    clearTimeout(id) { timers.delete(id); },
    fetch: async () => ({ ok: true, body: { getReader: () => ({ read: async () => ({ done: true }) }) } }),
    document: { querySelectorAll: () => [], createElement: () => ({}) },
  });
  // Give the test the same reply entry point used by the game's JSON listener.
  const code = readFileSync(`${__dirname}/../page/loader.js`, 'utf8');
  vm.runInContext(code.replace('})(globalThis);', 'root.reply = function (word) { receivePicture(word); }; })(globalThis);'), ctx);
  ctx.Remi.game.send = (word) => sent.push(word);
  return { game: ctx.Remi.game, reply: ctx.reply, sent, timers, advance(ms) {
    clock += ms;
    for (const [id, t] of timers) if (t.when <= clock) { timers.delete(id); t.fn(); }
  } };
}

test('picture replies find their own requests even when returned out of order', async () => {
  const b = await bridge(), a = b.game.picture(320), c = b.game.picture(640);
  assert.equal(b.sent.length, 2);
  assert.equal(b.sent[0].do, 'picture');
  assert.equal(b.sent[0].wide, 320);
  assert.equal(b.sent[1].wide, 640);
  assert.notEqual(b.sent[0].id, b.sent[1].id);
  b.reply({ e: 'picture', id: 'unknown', error: 'none' });
  b.reply({ e: 'picture', id: b.sent[1].id, w: 640, h: 360, data: png });
  b.reply({ e: 'picture', id: b.sent[0].id, w: 320, h: 180, data: png });
  const [first, second] = await Promise.all([a, c]);
  assert.deepEqual([first.w, first.h, second.w, second.h], [320, 180, 640, 360]);
  assert.equal(first.blob.type, 'image/png');
  assert.deepEqual(Buffer.from(await first.blob.arrayBuffer()), Buffer.from(png, 'base64'));
  assert.equal(b.timers.size, 0);
});

test('no screen and the 5-second deadline reject and clean up', async () => {
  const b = await bridge(), missing = assert.rejects(b.game.picture());
  b.reply({ e: 'picture', id: b.sent[0].id, error: 'none' });
  await missing;
  const expired = assert.rejects(b.game.picture());
  b.advance(4999);
  assert.equal(b.timers.size, 1);
  b.advance(1);
  await expired;
  assert.equal(b.timers.size, 0);
  b.reply({ e: 'picture', id: b.sent[1].id, w: 1, h: 1, data: png });
});
