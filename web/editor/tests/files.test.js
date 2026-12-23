// What comes in a zip: unpacked right, nothing leads out of its folder, the game is found wherever it lies in it.   node --test web/editor/tests/files.test.js
const { test } = require('node:test'), assert = require('node:assert');
globalThis.Remi = { zip: require('../../remi/page/zip.js') };
const Remi = require('../page/files.js'), bytes = (t) => new TextEncoder().encode(t), text = (b) => new TextDecoder().decode(b);

test('a game in a folder of the zip is found, with what belongs to it', async () => {
  const zip = await Remi.zip.zip([['readme.txt', 'no'], ['a/project.godot', 'config'], ['a/game/x.gd', 'extends Node\n'.repeat(99)], ['a/addons/demo/project.godot', 'other'], ['../out.txt', 'bad'], ['/root.txt', 'bad']].map(([name, t]) => ({ name, bytes: bytes(t) })));
  const all = await Remi.files.unzip(zip), game = Remi.files.game(all);
  assert.deepStrictEqual(all.map((f) => f.name), ['readme.txt', 'a/project.godot', 'a/game/x.gd', 'a/addons/demo/project.godot']);
  assert.deepStrictEqual(game.map((f) => f.name), ['project.godot', 'game/x.gd', 'addons/demo/project.godot']);
  assert.strictEqual(text(game[1].bytes), 'extends Node\n'.repeat(99));
  assert.strictEqual(Remi.files.game(all.slice(0, 1)), null);
});
test('a broken zip is said, not opened', async () => {
  const zip = await Remi.zip.zip([{ name: 'project.godot', bytes: bytes('abcdefgh') }]); zip[30 + 'project.godot'.length + 2] ^= 1;
  await assert.rejects(Remi.files.unzip(zip), /broken/);
});
