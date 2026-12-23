// The tool studio, on a tiny made-up studio in a throw-away folder: new, check, kits, the shelf.
import assert from 'node:assert/strict';
import { existsSync, readdirSync, symlinkSync } from 'node:fs';
import { join } from 'node:path';
import test from 'node:test';
import { STUDIO, cli, folder, inStudio, put, read, withTools } from './helper.mjs';
import { hash } from '../lib/kits.mjs';

const T = 'extends SceneTree\n\n\nfunc _initialize() -> void:\n\tprint("PASS: ", Low.new().n)\n\tprint("RESULT: PASS (1 checks)")\n\tquit(0)\n';
const KIT = (version, needs, slow = []) => JSON.stringify({ version, godot: '4.7', needs, says: `kit of ${version}.`, slow });
const only = { skip: !inStudio && 'the studio is not here' };
const APPS = ['.mcp.json', '.cursor/mcp.json', '.vscode/mcp.json', '.codex/config.toml', '.gemini/settings.json', 'opencode.json'];

const mine = withTools({});                                   // tools/godot in its own little studio
const home = join(mine, '..', '..');
const files = {
  'CONTENTS.md': '', 'starters/mini/starter.json': '{"says": "one line about it", "kits": ["top"]}', 'starters/mini/project.godot': 'config_version=5\n\n[application]\n\nconfig/name="{{name}}"\n',
  'starters/mini/AGENTS.md': '# {{title}}\nThey are in the studio, `{{studio}}`.\n', 'starters/mini/tests/test_mini.gd': T,
  'proof/arcade/kit/top/kit.json': KIT('1.0.0', ['low']), 'proof/arcade/kit/top/top.gd': 'class_name Top\nextends Low\n',
  'proof/arcade/kit/low/kit.json': KIT('2.1.0', []), 'proof/arcade/kit/low/low.gd': 'class_name Low\nextends RefCounted\r\n\nvar n: int = 7\n', 'proof/arcade/kit/low/.hidden': 'x',
  'proof/arcade/kit/more/kit.json': KIT('1.2.0', ['low', 'side'], ['test_long']), 'proof/arcade/kit/more/more.gd': 'class_name More\nextends Low\n', 'proof/arcade/kit/more/tests/test_more.gd': T.replace('Low', 'More'), 'proof/arcade/kit/more/tests/test_long.gd': T,
  'proof/arcade/kit/side/kit.json': KIT('1.0.0', []), 'proof/arcade/kit/side/data/a.txt': 'a\r\nb\n',
};
if (inStudio) for (const [path, text] of [...Object.entries(files), ['tools/studio.gd', read(STUDIO, 'tools', 'studio.gd')], ...APPS.map((a) => [a, read(STUDIO, a)])]) put(join(home, path), text);
const ask = (words, cwd = home) => cli(['studio', ...words], { cwd, tools: mine });
const game = join(home, '..', `game-${process.pid}`);

test('kinds and a wrong kind', only, () => {
  assert.deepEqual([ask(['kinds']).text, ask(['kinds']).code], ['mini: one line about it', 0]);
  const wrong = ask(['new', 'kind=mni', 'folder=../x']);
  assert.deepEqual([wrong.code, /Did you mean "mini"/.test(wrong.text), existsSync(join(home, '..', 'x'))], [2, true, false]);
});

test('new makes a game that has the tools itself, for every app', only, () => {
  const got = ask(['new', 'mini', `../game-${process.pid}`, "Moss & Iron's"]);
  assert.equal(got.code, 0, got.text);
  assert.match(got.text, /^made .*mini with the kits top, low\n[\s\S]*CHECK: PASS/);
  assert.match(read(game, 'project.godot'), /config\/name="Moss & Iron\\?'s"/);
  for (const app of APPS) assert.equal(read(game, app), read(STUDIO, app), app);
  assert.ok(existsSync(join(game, 'tools', 'godot', '.gdignore')) && !existsSync(join(game, 'tools', 'godot', 'tests')));
  const own = cli(['project', 'info'], { cwd: game, tools: join(game, 'tools', 'godot') });
  assert.match(own.text, /^Moss & Iron's[\s\S]*kits: low 2\.1\.0, top 1\.0\.0/, 'its own copy works');
  assert.match(cli(['studio', 'kinds'], { cwd: game, tools: join(game, 'tools', 'godot') }).text, /^mini:/, 'and finds the studio through its AGENTS.md');
  const again = ask(['new', 'mini', `../game-${process.pid}`]);
  assert.deepEqual([again.code, /not empty/.test(again.text)], [1, true]);
});

test('kits: a kit comes with its needs, and check finds it unchanged', only, () => {
  assert.match(ask(['kits'], game).text, /^low 2\.1\.0: .* {2}\[in this game\]\nmore 1\.2\.0: .* Needs low, side\.\nside/);
  const got = ask(['kit_add', 'more'], game);
  assert.equal(got.code, 0, got.text);
  assert.match(got.text, /In kit\/ now: more 1\.2\.0, side 1\.0\.0\./);
  const facts = JSON.parse(read(game, 'studio.json'));
  assert.deepEqual([Object.keys(facts.kits), facts.slow, facts.kind], [['low', 'top', 'more', 'side'], ['test_long'], 'mini']);
  assert.equal(hash(join(game, 'kit', 'low')), facts.kits.low.sha256, 'our number is the one of studio.gd');
  const check = ask(['check', 'more'], game);
  assert.equal(check.code, 0, check.text);
  assert.match(check.text, /kits unchanged: low 2\.1\.0, top 1\.0\.0, more 1\.2\.0, side 1\.0\.0[\s\S]*test_more[\s\S]*CHECK: PASS/);
  assert.match(cli(['project', 'import'], { cwd: game, tools: mine }).text, /Nothing new since the last import/, 'check has imported it');
  assert.match(ask(['kit_add', 'more'], game).text, /in this game already/);
  assert.equal(ask(['kit_add', 'mroe'], game).code, 2);
});

test('kit_add never writes over a folder, and check is red for a changed kit', only, () => {
  const other = folder({ 'project.godot': 'config_version=5\n', 'kit/side/mine.gd': 'mine' });
  const got = ask(['kit_add', 'more'], other);
  assert.deepEqual([got.code, /kit\/side is there/.test(got.text)], [1, true]);
  assert.deepEqual(readdirSync(join(other, 'kit')), ['side'], 'all or nothing');
  put(join(game, 'kit', 'low', 'low.gd'), 'class_name Low\nextends RefCounted\n\nvar n: int = 8\n');
  const check = ask(['check', 'mini'], game);
  assert.deepEqual([check.code, /RED +kit\/low was changed/.test(check.text)], [1, true]);
});

const DRUM = { name: 'drum', kind: 'sounds', says: 'One big drum.', when: 'Marches.', look: 'demo/drum.png', licence: 'CC0-1.0', credit: 'Drum by Ada Reed, CC0', from: 'ada/drum', commit: '0'.repeat(40), needs: [], files: ['hit.txt'], size_kb: 1, use: ['print("boom")'] };

test('the shelf: found by words, shown with its picture and its lines, copied with thanks, also from inside a game', only, () => {
  for (const [path, text] of [['tools/shelf.gd', read(STUDIO, 'tools', 'shelf.gd')], ['tools/addon.gd', read(STUDIO, 'tools', 'addon.gd')], ['shelf/shelf.json', '{"items": []}'], ['shelf/demo/drum.png', 'x'],
    ['shelf/items/drum.json', JSON.stringify(DRUM)], ['shelf/items/noise.json', JSON.stringify({ ...DRUM, name: 'noise', says: 'Much noise.', licence: 'CC-BY-NC-4.0' })],
    ['shelf/art/shelf/drum/LICENSE.txt', 'CC0 1.0 Universal\n'], ['shelf/art/shelf/drum/hit.txt', 'boom']]) put(join(home, path), text);
  const own = (words) => cli(['studio', ...words], { cwd: game, tools: join(game, 'tools', 'godot') });
  assert.match(own(['shelf']).text, /^drum +sounds .*One big drum\.\nnoise [\s\S]*op=shelf_add/);
  const one = own(['shelf', 'drum']);
  assert.match(one.text, /Drum by Ada Reed[\s\S]*print\("boom"\)[\s\S]*\npicture: .*drum\.png$/);
  assert.match(own(['shelf', 'marches big']).text, /^drum/, 'the words may stand anywhere in its text');
  assert.deepEqual([own(['shelf', 'xylophone']).code, own(['shelf_add', 'drums']).code], [1, 1]);
  assert.match(own(['shelf_add', 'drums']).text, /Did you mean drum\?/);
  const got = own(['shelf_add', 'drum']);
  assert.equal(got.code, 0, got.text);
  assert.ok(existsSync(join(game, 'art', 'shelf', 'drum', 'hit.txt')) && got.text.includes('print("boom")') && /picture: /.test(got.text));
  assert.match(read(game, 'CREDITS.md'), /Drum by Ada Reed/);
  assert.match(own(['shelf_add', 'drum']).text, /is there already/);
  assert.match(own(['shelf_add', 'noise']).text, /REFUSED: noise may not go into a game: its licence, CC-BY-NC-4\.0/);
});

test('shelf_add never writes through a link out of the game', { skip: only.skip || (process.platform === 'win32' && 'links need rights there') }, () => {
  const other = folder({ 'project.godot': 'config_version=5\n', 'AGENTS.md': '' });
  symlinkSync(folder({}), join(other, 'art'));
  assert.match(ask(['shelf_add', 'drum'], other).text, /not inside/);
});

test('the real shelf has art and add-ons', only, () => {
  assert.match(cli(['studio', 'shelf', 'water'], { cwd: STUDIO }).text, /^water_3d[\s\S]*^water_2d/m);
  assert.match(cli(['studio', 'shelf', 'tilemap_dual'], { cwd: STUDIO }).text, /addon[\s\S]*Use:[\s\S]*picture: .*addons\.png/);
});

test('the real studio lists its kinds and kits', only, () => {
  assert.match(cli(['studio', 'kinds'], { cwd: STUDIO }).text, /^side-action: /m);
  assert.match(cli(['studio', 'kits'], { cwd: STUDIO }).text, /^action \d[\s\S]*^test \d/m);
});

test('ready: what is there, what is missing and what for; without Godot it still answers', only, () => {
  put(join(home, 'tools/ready.gd'), read(STUDIO, 'tools', 'ready.gd'));
  const all = cli(['studio', 'ready'], { tools: mine });
  assert.match(all.text, /^ok +Godot 4\.\d+\.\d+: /m);
  assert.match(all.text, /^ok +Node \d+/m);
  assert.match(all.text, /^(ok|MISSING) +Pictures[^]*^READY: (yes|NO, \d+ needed)/m);
  assert.equal(all.code, /^MISSING/m.test(all.text) ? 1 : 0);
  const none = cli(['studio', 'ready'], { tools: mine, env: { GODOT: '/nowhere/godot' } });
  assert.equal(none.code, 1);
  assert.match(none.text, /^MISSING +GODOT is set to \/nowhere\/godot[^]*^READY: NO$/m);
});
