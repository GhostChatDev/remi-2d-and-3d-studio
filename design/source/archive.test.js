// How big is the studio when somebody copies it as one file (GitHub's "Download ZIP", an AI app that opens a repository that way)?
// Ghost Code opens nothing above 60 MB. .gitattributes leaves the pictures and sounds of the handbook and of the example games out of such a copy.
// Run: node --test design/source/archive.test.js      Outside a git clone it is NOT CHECKED (skipped, and it says so).
const { test } = require('node:test');
const assert = require('node:assert');
const { spawn, spawnSync } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const ROOT = path.join(__dirname, '..', '..');
const git = (...args) => spawnSync('git', args, { cwd: ROOT, encoding: 'utf8', maxBuffer: 1e8 });
const top = git('rev-parse', '--show-toplevel').stdout.trim();
const skip = top && fs.realpathSync(top) === fs.realpathSync(ROOT) ? false : 'NOT CHECKED: this is no git clone of the studio';
const MOST = 40e6;

// The files as they stand here, so that a line in .gitattributes counts before it is committed.
const pack = (file) => new Promise((done) => {
  const run = spawn('git', ['archive', '--worktree-attributes', '--format=tar.gz', '-o', file, 'HEAD'], { cwd: ROOT, stdio: 'inherit' });
  run.on('close', done);
});

test('a copy of the studio as one file', { skip }, async (t) => {
  const box = fs.mkdtempSync(path.join(os.tmpdir(), 'studio-copy-'));
  t.after(() => fs.rmSync(box, { recursive: true, force: true }));
  const file = path.join(box, 'copy.tar.gz');
  assert.strictEqual(await pack(file), 0);

  await t.test('is under 40 MB', () => {
    const size = fs.statSync(file).size;
    assert.ok(size < MOST, `${(size / 1e6).toFixed(1)} MB, at most ${MOST / 1e6}: something new and big needs a line in .gitattributes`);
  });

  const copy = path.join(box, 'copy');
  fs.mkdirSync(copy);
  assert.strictEqual(spawnSync('tar', ['-xzf', file, '-C', copy]).status, 0);

  await t.test('lacks only pictures and sounds of the handbook and the example games, and what a command makes anew', () => {
    const gone = git('ls-tree', '-r', '-z', '--name-only', 'HEAD').stdout.split('\0').filter((f) => f && !fs.existsSync(path.join(copy, f)));
    const wrong = gone.filter((f) => !/^((design|proof\/arcade\/games)\/.*\.(png|wav|ogg|res|glb)|handoff\/pictures\/[^/]+\.jpg|shelf\/demo\/[^/]+\.png|showcase\/[^/]+\/shots\/(?:[^/]+\/)*[^/]+\.jpg)$/.test(f));
    // What a command makes anew: allowed only while the text or code it is made from is in the copy.
    const madeFrom = (f) => {
      const [, place] = f.match(/^((?:proof\/arcade\/kit\/world|showcase\/[^/]+)\/places\/[^/]+\/)[^/]+\.webp$/) || [];
      const [, band] = f.match(/^(proof\/arcade\/kit\/sound\/bands\/[^/]+)\.res$/) || [];
      const [, figure] = f.match(/^(showcase\/[^/]+\/art\/[^/]+\/)(figure\.json|paint\.webp)$/) || [];
      const [, room, page] = f.match(/^(showcase\/[^/]+)\/places\/([^/]+\/[^/]+)\/things(?:_light)?\.webp$/) || [];
      const [, game, tune] = f.match(/^(showcase\/[^/]+)\/sounds\/([^/]+)\.ogg$/) || [], [, duel] = f.match(/^(showcase\/[^/]+)\/sounds_duel\/[^/]+\.ogg$/) || [], [, home, what] = f.match(/^(showcase\/[^/]+)\/((?:faces|things|ui)\/[^/]+)\.(?:webp|png)$/) || [];
      if (room) return [`${room}/places/${page}/level.txt`, room + '/tools/room_sheets.py'];
      if (tune) return [game + '/tools/make_sounds.gd', game + '/tools/noises.json'];
      if (duel) return [duel + '/sounds_duel/make_duel_sounds.gd', duel + '/data/duel_sounds.json'];
      const by = [[/^faces\//, 'make_faces.gd'], [/^things\//, 'make_things.py'], [/^ui\/map_/, 'make_map.py'], [/^ui\/(title|icon|splash)$/, 'make_title.py'], [/^ui\/(board|card|key|ring|sheet|slip)$/, 'make_paper.py']].find(([w]) => w.test(what || ''));
      if (home && by) return [home + '/tools/' + by[1], home + '/ui/remi_hand.ttf'];
      if (place) return [place + 'place.txt', 'tools/pictures/place.py'];
      if (figure) return [figure + 'figure.txt', 'tools/pictures/pnt_make.py'];
      if (band) return [band + '.txt', 'proof/arcade/kit/sound/tools/make_sounds.gd'];
      if (/^proof\/(relay-yard\/sound\/[^/]+|ember-post\/sound\/music)\.wav$/.test(f)) return ['proof/relay-yard/sound/make_sounds.gd'];
      return [];
    };
    const lost = wrong.filter((f) => !madeFrom(f).length || !madeFrom(f).every((from) => fs.existsSync(path.join(copy, from))));
    assert.deepStrictEqual(lost, []);
    for (const f of ['AGENTS.md', 'tools/studio.gd', 'starters/side-action/art/hero.png', 'starters/side-action/game/tune.res', 'proof/arcade/kit/sound/kit.json']) {
      assert.ok(fs.existsSync(path.join(copy, f)), f);
    }
  });

  await t.test('knows its commit, and its handbook checks itself without calling the pictures broken', () => {
    const { commit } = require(path.join(copy, 'design', 'source', 'copy.js'));
    assert.strictEqual(commit, require('./copy.js').commit || git('rev-parse', 'HEAD').stdout.trim());      // a copy of a copy keeps the first one
    const links = path.join(copy, 'design', 'source', 'check-links.js');
    const good = spawnSync(process.execPath, [links], { encoding: 'utf8' });
    assert.strictEqual(good.status, 0, good.stdout);
    assert.match(good.stdout, /NOT CHECKED: [1-9]\d* picture links/);
    fs.appendFileSync(path.join(copy, 'README.md'), '\n[page](design/nobody.html) <img src="design/nobody.svg">\n');
    const bad = spawnSync(process.execPath, [links], { encoding: 'utf8' });
    assert.strictEqual(bad.status, 1);
    assert.match(bad.stdout, /BROKEN: README\.md.*nobody\.svg/);
  });
});
