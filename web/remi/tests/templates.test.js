// The page "Templates and tools" (tools/templates.js): every ready start is on it without showing a game, and shared files lie in one part each.
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), os = require('os'), path = require('path');
const T = require('../tools/templates.js'), Zip = require('../page/zip.js');

test('every template has a card with a name of its kind, Download and its name for an AI; the tools are listed; no game is shown', () => {
  const all = T.list(), tools = T.tools(), page = T.index(all, {}, tools);
  assert.ok(all.length >= 23, String(all.length));
  for (const t of all) {
    assert.ok(t.label && t.says, t.kind);
    for (const part of [`data-kind="${t.kind}"`, `<code>new ${t.kind}</code>`]) assert.ok(page.includes(part), part);
  }
  for (const name of ['studio', 'look', 'test']) assert.ok(tools.some((h) => h.name === name) && page.includes(`<code>${name}</code>`), name);
  const home = path.resolve(__dirname, '../../../proof/arcade/games');
  for (const game of fs.readdirSync(home)) assert.ok(!page.includes(JSON.parse(fs.readFileSync(path.join(home, game, 'game.json'), 'utf8')).title), game + ' is shown');
  assert.ok(!/<img [^>]*(?<!icon_small\.svg")[^>]*>|play\.html/.test(page.replace(/<img src="\.\.\/icon_small\.svg"[^>]*>/, '')), 'no picture or play of a game');
});

test('a file that several templates have lies here once, and each gets all of its own', async () => {
  const out = fs.mkdtempSync(path.join(os.tmpdir(), 'parts-'));
  fs.mkdirSync(path.join(out, 'parts'));
  const file = (name, kinds) => [name, { name, bytes: Buffer.from(name), kinds }];
  const parts = await T.lay(new Map([file('kit', ['a', 'b']), file('one', ['a']), file('two', ['b'])]), out);
  for (const [kind, want] of [['a', ['a/kit', 'a/one']], ['b', ['b/kit', 'b/two']]]) {
    const zips = parts[kind].map((n) => new Uint8Array(fs.readFileSync(path.join(out, 'parts', n + '.zip'))));
    assert.deepStrictEqual(Zip.list(await Zip.join(zips, {}, kind + '/', /^$/)).map((f) => f.name).sort(), want);
  }
  fs.rmSync(out, { recursive: true, force: true });
});
