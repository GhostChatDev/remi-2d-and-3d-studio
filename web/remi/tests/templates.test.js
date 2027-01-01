// The page "Templates and tools" (tools/templates.js): every ready start is on it with a page of its own, and shared files lie in one part each.
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), os = require('os'), path = require('path');
const T = require('../tools/templates.js'), Zip = require('../page/zip.js');

test('every template has a card with a name of its kind and Download, and its name for an AI where Connect can make it; the tools are listed; no game of the arcade is named', () => {
  const all = T.list(), tools = T.tools(), page = T.index(all, {}, tools);
  assert.ok(all.length >= 23, String(all.length));
  for (const t of all) {
    assert.ok(t.label && t.says, t.kind);
    assert.ok(page.includes(`data-kind="${t.kind}"`), t.kind);
    assert.strictEqual(page.includes(`<code>new ${t.kind}</code>`), t.light, `${t.kind}: an AI is only told to make what Remi Studio Light can make`);
  }
  assert.strictEqual(all.filter((t) => t.light).length, 11, 'the kinds that Remi Studio Light has');
  assert.strictEqual(page.split('Download it, then open its folder in your AI app.').length - 1, all.length - 11);
  for (const name of ['studio', 'look', 'test']) assert.ok(tools.some((h) => h.name === name) && page.includes(`<code>${name}</code>`), name);
  const home = path.resolve(__dirname, '../../../proof/arcade/games');
  for (const game of fs.readdirSync(home)) assert.ok(!page.includes(JSON.parse(fs.readFileSync(path.join(home, game, 'game.json'), 'utf8')).title), game + ' is shown');
  // The owner asked for photos of each template (before this the page showed no picture at all): only the template's own, and nothing to play here.
  for (const src of [...page.matchAll(/<img src="([^"]+)"/g)].map((m) => m[1])) assert.ok(src === '../icon_small.svg' || /^photos\/[a-z0-9-]+-1\.jpg$/.test(src), src);
  assert.ok(!/play\.html/.test(page));
});

test('each template has a page with three photos, a ready prompt with all its parts, Copy prompt and Make it in Ghost Code', () => {
  const all = T.list(), most = require('../page/ghost.js').MOST, names = new Set();
  assert.deepStrictEqual(Object.keys(require('../prompts.json').prompts).sort(), all.map((t) => t.kind).sort(), 'a prompt for every template and for nothing else');
  const home = path.resolve(__dirname, '../../../proof/arcade/games'), theirs = fs.readdirSync(home).map((g) => JSON.parse(fs.readFileSync(path.join(home, g, 'game.json'), 'utf8')).title);
  for (const t of all) {
    const text = T.prompt(t), page = T.one(t);
    for (const part of ['Hero: ', 'World: ', 'Controls: ', 'First small version: ', 'Look: ', 'What to test: ', 'Never weaken a test']) assert.ok(text.includes(part), `${t.kind}: ${part}`);
    assert.ok(text.length < most / 4, `${t.kind}: Ghost Code takes it`);
    assert.strictEqual(text.includes('remi-studio-light ../studio'), t.light, `${t.kind}: from the studio that can make it`);
    assert.ok(text.includes(t.light ? `"kind":"${t.kind}"` : `new ${t.kind} `), t.kind);
    assert.strictEqual(text.includes('node ../studio/get-tools.mjs'), !t.light, `${t.kind}: the full studio fetches its tools before they can be used`);
    const name = require('../prompts.json').prompts[t.kind].name;
    assert.ok(/^[A-Za-z ]+$/.test(name) && !names.has(name) && !theirs.includes(name), `${t.kind}: a name of its own that is safe in a command`); names.add(name);
    assert.strictEqual(T.photos(t.kind).length, 3);
    for (const file of T.photos(t.kind)) assert.ok(fs.statSync(file).size > 3000 && fs.statSync(file).size < 120000, file);
    for (const n of [1, 2, 3]) assert.ok(page.includes(`src="../photos/${t.kind}-${n}.jpg"`), `${t.kind}: photo ${n}`);
    assert.ok(page.includes('>Copy prompt</button>') && page.includes('>Make it in Ghost Code</button>') && page.includes('<textarea id="prompt"'), t.kind);
    for (const title of theirs) assert.ok(!page.includes(title), `${t.kind}: ${title}`);
  }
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
