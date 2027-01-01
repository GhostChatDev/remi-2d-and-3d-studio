#!/usr/bin/env node
/* Builds Remi Game Studio: one folder that any web host can show, or a claude.ai page.
     node web/remi/tools/build.js --out <page folder> [--work <folder for the Godot project>] [--page]       --page: only the page, the game stays as it is
   1 makes a game with tools/studio.gd as everybody does, from the first choices   2 puts the ear for the page (godot/bridge.gd) and all heroes and tunes in
   3 exports it for the web with the template named in remi.build.json             4 packs engine and game (.bin) and lays the page around them
   Needs node and Godot 4.7 (GODOT, or godot on the path). Nothing is fetched from anywhere. */
'use strict';
const fs = require('fs'), path = require('path'), zlib = require('zlib'), crypto = require('crypto'), { spawnSync } = require('child_process');

const WEB = path.resolve(__dirname, '..'), STUDIO = path.resolve(WEB, '../..'), START = path.join(STUDIO, 'starters/side-action');
const arg = (name, otherwise) => { const i = process.argv.indexOf('--' + name); return i < 0 ? otherwise : process.argv[i + 1]; };
const OUT = path.resolve(arg('out', path.join(WEB, 'build'))), WORK = path.resolve(arg('work', path.join(require('os').tmpdir(), 'remi-studio')));
const GAME = path.join(WORK, 'game'), WEBOUT = path.join(WORK, 'export'), GAME3 = path.join(WORK, 'game3'), WEBOUT3 = path.join(WORK, 'export3'), GODOT = process.env.GODOT || 'godot';
const read = (file) => fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
const write = (file, text) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, text); };
const copy = (from, to) => { fs.mkdirSync(path.dirname(to), { recursive: true }); fs.copyFileSync(from, to); };
const TITLE = 'Q7 Title';                                                       // of the plain project; the same word in godot/project.gd
const settings = JSON.parse(read(path.join(WEB, 'remi.build.json')));
const choices = JSON.parse(read(path.join(WEB, 'choices.json')));

function godot(args, cwd) {
  const run = spawnSync(GODOT, ['--headless', ...args], { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  const said = (run.stdout || '') + (run.stderr || ''), bad = said.match(/^.*(SCRIPT ERROR|Parse Error|^ERROR|FAIL|RED ).*(\n +at: .*)?/gm);
  if (run.status !== 0 || bad) { console.error(said.slice(-6000)); throw new Error('Godot: ' + args.join(' ').slice(0, 200)); }
  return said;
}
function edit(file, changes) {
  let text = read(file);
  for (const [a, b] of changes) {
    if (text.split(a).length !== 2) throw new Error(`${file}: has to stand there once: ${a}`);
    text = text.replace(a, () => b);
  }
  write(file, text);
}

/** The body of a hero with numbers instead of colours: green 254, blue 1, red says which tone. godot/paint.gdshader turns them back. */
function numbered(text) {
  const own = {}; let n = 0;
  const out = text.replace(/"(\w+)": (\["#[0-9a-f]{6}"(?:, "#[0-9a-f]{6}"){4}\])/g, (_, name, list) => {
    own[name] = JSON.parse(list);
    return `"${name}": [${own[name].map(() => `"#${(10 + 6 * n++).toString(16).padStart(2, '0')}fe01"`).join(', ')}]`;
  });
  if (n > 40) throw new Error('a hero has at most 8 ramps');
  return { body: out, own };
}

/** His dance, which the library of the kit does not have (tools/moves.gd, CHEER): every hero gets it. The same as dance() in tools/remi.gd. */
function dancing(text) {
  const files = [['side-action/game/moves.gd', 'GameMoves'], ['run-shoot/game/aims.gd', 'GameAims'], ['duel/game/steps.gd', 'GameSteps']].map(([f, name]) => [read(path.join(STUDIO, 'starters', f)).split('const FOE')[0], name]);
  const named = (like, what) => files.flatMap(([t, name]) => t.includes('const ' + what) ? [...t.matchAll(like)].map((a) => `"${a[1]}": ${name}.${what}.${a[1]}`) : []).join(', ');
  const aims = named(/^\t"(\w+)": \{"phases"/gm, 'ALL'), poses = named(/^\t"(\w+)": \{(?!"phases")/gm, 'POSES');      // guard, fall and arrival, how he points while he shoots, the moves of a duel. The same as files() in tools/remi.gd
  const m = choices.moves.cheer, keys = m.keys.map((k) => [k.at / m.steps, k.pose, k.hold ? { ease: k.ease, hold: k.hold } : { ease: k.ease }]);
  return text.replace(/^\t"own_moves": Game.*\n/m, '').replace('const BODY: Dictionary = {\n', () => `const BODY: Dictionary = {\n\t"own_moves": {${aims}, "cheer": ${JSON.stringify({ ...m.kit, keys })}},\n\t"own_poses": {${poses}},\n`);
}

/** The other kinds of game lie beside the first one, in the same pack: each only what its folder in starters/ has of its own. Their classes have names of their own; the
    numbers of a kind are read by the bridge, so data.gd loses its name here. */
function layKinds(own) {
  for (const id of Object.keys(choices.games).filter((k) => k !== 'side-action')) {
    const from = path.join(STUDIO, 'starters', id), to = path.join(own, 'kinds', id);
    for (const f of fs.readdirSync(path.join(from, 'game')).filter((f) => f.endsWith('.gd') && f !== 'place.gd')) copy(path.join(from, 'game', f), path.join(to, f));
    for (const f of fs.readdirSync(path.join(from, 'art')).filter((f) => /\.(png|json)$/.test(f))) copy(path.join(from, 'art', f), path.join(to, f));
    copy(path.join(from, 'tests/bot.gd'), path.join(to, 'bot.gd'));
    edit(path.join(to, 'data.gd'), [['class_name GameData\n', ''], ['static var WEAPON', 'const WEAPON'], ['static var INK', 'const INK']]);      // these two the hero on the page decides
    if (choices.games[id].bout) { edit(path.join(to, 'bout.gd'), [['const RIVAL: int', 'static var RIVAL: int'], ['const TIMES: Dictionary', 'static var TIMES: Dictionary']]); fs.rmSync(path.join(to, 'hero.png')); fs.rmSync(path.join(to, 'hero.json')); fs.rmSync(path.join(to, 'hero_body.gd')); }      // his hero is one of the page's own
    if (choices.games[id].road) edit(path.join(to, 'road.gd'), [['const MANY: Dictionary', 'static var MANY: Dictionary']]);
    if (choices.games[id].halls) edit(path.join(to, 'halls.gd'), [['const TIMES: Dictionary', 'static var TIMES: Dictionary']]);
    if (choices.games[id].gun) edit(path.join(to, 'kitchen.gd'), [['const TIMES: Dictionary', 'static var TIMES: Dictionary']]);
  }
}

/** Both folders are emptied before they are filled. Whoever types a wrong name must not lose what lies there: only an earlier build goes. */
function ours(folder, sign) {
  if (fs.existsSync(folder) && !(fs.statSync(folder).isDirectory() && (!fs.readdirSync(folder).length || fs.existsSync(path.join(folder, sign))))) throw new Error(`${folder} is not empty and no earlier build. Choose another folder.`);
}

function makeGame() {
  fs.rmSync(GAME, { recursive: true, force: true });
  write(path.join(WORK, 'first.json'), JSON.stringify({ remi: 1, name: choices.name.first, ...choices.first, room: choices.room.starter }));
  console.log('the game'); godot(['-s', 'tools/studio.gd', '--', 'new', 'side-action', GAME, choices.name.first, 'from=' + path.join(WORK, 'first.json')], STUDIO);
  // What the game keeps lies in one folder, whatever it is called: the folder of a game follows its name, and here the name changes while it runs.
  edit(path.join(GAME, 'project.godot'), [['[application]\n', '[application]\n\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="remi-studio"']]);
  const own = path.join(GAME, 'remi');
  for (const file of ['choices.gd', 'bridge.gd', 'moves.gd', 'project.gd', 'way_bot.gd', 'behind.gd', 'eyes.gd', 'paint.gdshader']) copy(path.join(WEB, 'godot', file), path.join(own, file));
  copy(path.join(WEB, 'choices.json'), path.join(own, 'choices.json'));
  copy(path.join(GAME, 'tests/bot.gd'), path.join(own, 'bot.gd'));
  layKinds(own);
  fs.cpSync(path.join(STUDIO, 'proof/arcade/kit/fight'), path.join(GAME, 'kit/fight'), { recursive: true, filter: (f) => !/[\\/]fight[\\/]tests$/.test(f) });      // the rules of the duel: the one kit that the first game has not
  for (const gone of ['tests', 'art/hero.png', 'art/hero.png.import', 'art/hero.json', 'game/tune.res', 'game/tune.txt', 'remi.json', 'tools/look_stage.gd', 'tools/film.gd']) fs.rmSync(path.join(GAME, gone), { recursive: true, force: true });
  edit(path.join(GAME, 'game/data.gd'), ['HERO: Dictionary', 'FEEL: Dictionary', 'HINTS: Dictionary', 'PICTURE: Vector2i', 'FOE: Dictionary', 'PLACE: String', 'ROOM: Array[String]', 'MUSIC: String', 'WORDS: Dictionary', 'BLOW: float', 'SHAKE: float', 'THINGS: Array'].map((n) => [`const ${n}`, `static var ${n}`]));
  edit(path.join(GAME, 'game/main.tscn'), [['res://game/main.gd', 'res://remi/bridge.gd']]);
  const text = read(path.join(GAME, 'export_presets.cfg')).split('[preset.1]')[0];
  const template = settings.template ? path.resolve(WEB, settings.template) : '';
  write(path.join(GAME, 'export_presets.cfg'), text.replace('exclude_filter="', 'exclude_filter="remi/tunes/*.res,kit/sound/songs/*,kit/sound/bands/*,game/hero_body.gd,kit/draw/bodies/*,kit/stage/places/*,')
    .replace(/custom_template\/release="[^"]*"/, `custom_template/release="${template}"`));
  godot(['--import'], GAME);
  // The bones and moves of everybody: one body. How each looks is painted already (heroes/, tools/heroes.py); one of them comes along, the page fetches the others.
  write(path.join(own, 'heroes', 'body.gd'), numbered(dancing(read(path.join(START, 'game/hero_body.gd')))).body);
  const first = `${choices.first.hero.look}.side-action`;
  for (const end of ['.png', '.json']) copy(path.join(WEB, 'heroes', first + end), path.join(own, 'heroes', first + end));
  for (const look of Object.keys(choices.heroes)) copy(path.join(WEB, 'heroes', look + '.ramps.json'), path.join(own, 'heroes', look + '.ramps.json'));
  write(path.join(own, 'heroes', 'have.json'), JSON.stringify(fs.readdirSync(path.join(WEB, 'heroes')).filter((f) => f.endsWith('.png')).map((f) => f.slice(0, -4)).sort()));      // what the page can fetch
  for (const id of Object.keys(choices.tunes).filter((t) => t !== 'none')) {
    copy(id === 'run' ? path.join(START, 'game/tune.txt') : path.join(WEB, 'godot/tunes', id + '.txt'), path.join(own, 'tunes', id + '.txt'));
    if (id === 'run') copy(path.join(START, 'game/tune.res'), path.join(own, 'tunes/run.res'));
    else { console.log('tune ' + id); godot(['-s', 'kit/sound/tools/make_sounds.gd', '--', `res://remi/tunes/${id}.txt`], GAME); }
  }
  godot(['--import'], GAME);
  godot(['-s', path.join(WEB, 'tools/faces.gd'), '--', 'from=' + path.join(WEB, 'heroes'), 'out=' + path.join(WORK, 'faces.json'), Object.keys(choices.heroes).join(',')], GAME);
  godot(['-s', path.join(WEB, 'tools/licences.gd'), '--', 'out=' + path.join(WORK, 'licences.txt')], GAME);
}

/** An engine of our own leaves out what no game of ours uses. Whether this one uses it after all is asked before the export, not in the browser of a player. */
function lacking(game = GAME, template = settings.template) {
  const small = path.resolve(WEB, template), about = small.replace(/\.zip$/, '.json');
  if (!fs.existsSync(small)) throw new Error(`remi.build.json names ${template}, but it is not there`);
  if (!fs.existsSync(about)) return;
  write(path.join(WORK, 'lacking.gd'), `extends SceneTree\nfunc _init() -> void:\n\tvar out: Array[String] = load(${JSON.stringify(path.join(STUDIO, 'tools/web/web.gd'))}).new().missing(${JSON.stringify(game)}, JSON.parse_string(FileAccess.get_file_as_string(${JSON.stringify(about)})))\n\tfor line in out:\n\t\tprinterr("the small engine lacks  " + line)\n\tquit(1 if out.size() > 0 else 0)\n`);
  godot(['-s', path.join(WORK, 'lacking.gd')], game);
}

function exportGame() {
  if (settings.template) lacking();
  console.log('the web game');
  fs.rmSync(WEBOUT, { recursive: true, force: true }); fs.mkdirSync(WEBOUT, { recursive: true });
  godot(['--path', GAME, '--export-release', 'Web', path.join(WEBOUT, 'index.html')], GAME);
}

/** The 3D game for page/3d.html: the start `adventure` as it is, the other bodies, and the ear for the page (godot3d/page.gd). A pack of its own, fetched only by whoever opens that page. */
function makeThree() {
  fs.rmSync(GAME3, { recursive: true, force: true }); fs.rmSync(WEBOUT3, { recursive: true, force: true }); fs.mkdirSync(WEBOUT3, { recursive: true });
  console.log('the 3D game'); godot(['-s', 'tools/studio.gd', '--', 'new', 'adventure', GAME3, 'Lantern Isles'], STUDIO);
  for (const f of fs.readdirSync(path.join(WEB, 'godot3d/people')).filter((f) => f.endsWith('.glb'))) copy(path.join(WEB, 'godot3d/people', f), path.join(GAME3, 'remi/people', f));
  copy(path.join(WEB, 'godot3d/page.gd'), path.join(GAME3, 'remi/page.gd'));
  const songs = path.join(GAME3, 'kit/sound/songs'), song = /const MUSIC: String = "(\w+)"/.exec(read(path.join(GAME3, 'game/data.gd')))[1];
  for (const f of fs.readdirSync(songs)) if (!f.startsWith(song + '.')) fs.rmSync(path.join(songs, f));
  edit(path.join(GAME3, 'project.godot'), [['[application]\n', '[autoload]\n\nRemiPage="*res://remi/page.gd"\n\n[application]\n']]);
  write(path.join(GAME3, 'export_presets.cfg'), read(path.join(GAME3, 'export_presets.cfg')).split('[preset.1]')[0].replace('exclude_filter="', 'exclude_filter="kit/sound/bands/*,').replace(/custom_template\/release="[^"]*"/, `custom_template/release="${path.resolve(WEB, settings.template3)}"`));
  godot(['--import'], GAME3); lacking(GAME3, settings.template3);
  godot(['--path', GAME3, '--export-release', 'Web', path.join(WEBOUT3, 'index.html')], GAME3);
}
function layThree() {
  const sizes = {};
  for (const [name, file] of [['engine', 'index.wasm'], ['game', 'index.pck']]) { const bytes = fs.readFileSync(path.join(WEBOUT3, file)), small = zlib.gzipSync(bytes, { level: 9 }); sizes[name] = [bytes.length, small.length]; write(path.join(OUT, 'game3d', name + '.bin'), small); }
  for (const file of ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js']) copy(path.join(WEBOUT3, file), path.join(OUT, 'game3d', file.replace('index.', 'godot.')));
  write(path.join(OUT, 'game3d/sizes.js'), `(function (root) { (root.Remi = root.Remi || {}).sizes3 = ${JSON.stringify(sizes)}; })(globalThis);\n`);
  console.log(`in 3D: engine ${(sizes.engine[1] / 1e6).toFixed(1)}, game ${(sizes.game[1] / 1e6).toFixed(1)} MB`);
}

/** The plain project in parts, for "As a Godot project" (page/share.js, godot/project.gd): the game itself, each kit, the tools. */
async function projects() {
  const into = path.join(WORK, 'project'), Zip = require(path.join(WEB, 'page/zip.js')), when = new Date(Date.UTC(2026, 0, 1, 12));
  fs.rmSync(into, { recursive: true, force: true }); fs.mkdirSync(into, { recursive: true });
  for (const kind of Object.keys(choices.games)) {
    const plain = path.join(WORK, 'plain'); fs.rmSync(plain, { recursive: true, force: true });
    console.log('the project ' + kind); godot(['-s', 'tools/studio.gd', '--', 'new', kind, plain, TITLE], STUDIO);
    const agents = path.join(plain, 'AGENTS.md'), away = path.relative(plain, STUDIO).split(path.sep).join('/');
    const link = [`\`${away}\``, `\`${away}/\``].find((part) => read(agents).includes(part));
    edit(agents, [[link || `\`${away}\``, '`../remi-2d-and-3d-studio`']]);
    const parts = { game: [] }, all = (dir) => fs.readdirSync(dir, { recursive: true }).map((f) => f.split(path.sep).join('/')).filter((f) => !f.startsWith('.godot/') && fs.statSync(path.join(dir, f)).isFile()).sort();
    for (const f of all(plain)) { if (f === 'art/hero.png') continue;      // the running game lays its own there, always
       const m = /^(kit\/(\w+)|tools)\//.exec(f), part = m ? (m[2] ? 'kit-' + m[2] : 'tools') : 'game'; const own = part.startsWith('kit-') && kind !== 'side-action' && !fs.existsSync(path.join(into, part + '.zip')); (parts[own ? 'game' : part] = parts[own ? 'game' : part] || []).push({ name: f, bytes: fs.readFileSync(path.join(plain, f)) }); }
    const lent = ['tools/remi.gd', 'web/remi/choices.json', 'starters/side-action/game/data.gd', 'starters/side-action/game/tune.txt', ...(choices.games[kind].gun || choices.games[kind].halls ? [`starters/${kind}/game/data.gd`, 'starters/side-action/tests/bot.gd'] : []), ...all(path.join(WEB, 'godot')).filter((f) => /^(tunes|drawn)\/|^(choices|juice|sounds|way_bot)\.gd$/.test(f)).map((f) => 'web/remi/godot/' + f)];
    for (const f of lent) parts.game.push({ name: 'studio/' + f, bytes: fs.readFileSync(path.join(STUDIO, f)) });
    if (kind !== 'side-action') { fs.writeFileSync(path.join(into, 'game-' + kind + '.zip'), await Zip.zip(parts.game, when)); continue; }      // kits and tools are the same
    for (const [part, files] of Object.entries(parts)) fs.writeFileSync(path.join(into, part + '.zip'), await Zip.zip(files, when));
  }
}

/** The game of another kind holds only what is not as in the first one; what that one has too much stands in it as an empty file below gone/. page/share.js lays both together. */
async function thin(first, other) {
  const Zip = require(path.join(WEB, 'page/zip.js')), had = Zip.list(new Uint8Array(first)), has = Zip.list(new Uint8Array(other)), mark = (f) => `${f.name} ${f.sum} ${f.size}`, same = new Set(had.map(mark)), names = new Set(has.map((f) => f.name));
  return Zip.zip([...has.filter((f) => !same.has(mark(f))), ...had.filter((f) => !names.has(f.name)).map((f) => ({ name: 'gone/' + f.name, bytes: new Uint8Array(0) }))], new Date(Date.UTC(2026, 0, 1, 12)));
}

/** Engine and game packed, the page around them. All names are flat enough for any host; no hidden files, no source maps. */
async function layPage() {
  fs.rmSync(OUT, { recursive: true, force: true }); write(path.join(OUT, 'game/sizes.js'), '');      // the sign of a build, also of one that breaks off
  const from = path.join(WEB, 'page');
  for (const file of fs.readdirSync(from, { recursive: true })) if (fs.statSync(path.join(from, file)).isFile()) copy(path.join(from, file), path.join(OUT, file));
  write(path.join(OUT, 'choices.data.js'), `/* made by tools/build.js from choices.json */\n(function (root) { (root.Remi = root.Remi || {}).all = ${JSON.stringify(choices)}; })(globalThis);\n`);
  write(path.join(OUT, 'licences.txt'), read(path.join(WORK, 'licences.txt')) + '\nTHE LETTERS of Remi Game Studio are Inter.\n\n' + read(path.join(from, 'fonts/Inter-LICENSE.txt')));
  const faces = JSON.parse(read(path.join(WORK, 'faces.json')));
  for (const face of Object.values(faces)) face.cells = zlib.gzipSync(Buffer.from(face.cells, 'base64'), { level: 9 }).toString('base64');
  write(path.join(OUT, 'game/faces.js'), `(function (root) { (root.Remi = root.Remi || {}).faces = ${JSON.stringify(faces)}; })(globalThis);\n`);
  edit(path.join(OUT, 'index.html'), [['<!--remi-->', read(path.join(from, 'remi.svg')).replace(/<!--[\s\S]*?-->\s*/, '')]]);
  // The picture that chats show under a link wants its whole address. Vercel says it while it builds; without one the picture is left out.
  const home = process.env.REMI_HOME || (process.env.VERCEL_PROJECT_PRODUCTION_URL ? `https://${process.env.VERCEL_PROJECT_PRODUCTION_URL}/` : '');
  if (/^https:\/\/[a-z0-9.-]+\/$/.test(home)) edit(path.join(OUT, 'index.html'), [['<meta property="og:type"', `<meta property="og:image" content="${home}card.jpg">\n<meta property="og:image:width" content="1200">\n<meta property="og:image:height" content="630">\n<meta name="twitter:card" content="summary_large_image">\n<meta property="og:type"`]]);
  const sizes = {};
  for (const [name, file] of [['engine', 'index.wasm'], ['game', 'index.pck']]) {
    const bytes = fs.readFileSync(path.join(WEBOUT, file));
    sizes[name] = [bytes.length, (sizes[name] = zlib.gzipSync(bytes, { level: 9 })).length];
    write(path.join(OUT, 'game', name + '.bin'), zlib.gzipSync(bytes, { level: 9 }));
  }
  // The heroes too, each for each way of playing: its picture as it is, its numbers packed. page/loader.js, hero
  for (const f of fs.readdirSync(path.join(WEB, 'heroes')).filter((f) => /^\w+\.[\w-]+\.(png|json)$/.test(f) && !/\.ramps\./.test(f))) {
    if (f.endsWith('.png')) copy(path.join(WEB, 'heroes', f), path.join(OUT, 'game/heroes', f + '.bin'));
    else write(path.join(OUT, 'game/heroes', f.replace('.json', '.bin')), zlib.gzipSync(fs.readFileSync(path.join(WEB, 'heroes', f)), { level: 9 }));
  }
  // The tunes lie beside the game, each by itself: page/loader.js, tune
  for (const id of Object.keys(choices.tunes).filter((t) => t !== 'none')) write(path.join(OUT, 'game/tunes', id + '.bin'), zlib.gzipSync(fs.readFileSync(path.join(GAME, 'remi/tunes', id + '.res')), { level: 9 }));
  for (const file of ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js']) copy(path.join(WEBOUT, file), path.join(OUT, 'game', file.replace('index.', 'godot.')));
  edit(path.join(OUT, 'game/godot.audio.worklet.js'), [                    // room for a longer stock of music, and a word when it runs dry: page/loader.js, supply
    ['this.output = new RingBuffer(p_data[0], p_data[0].length, false);', 'const size = p_data[0].length; const ring = new Float32Array(Math.max(size, 131072)); ring.set(p_data[0]); this.output = new RingBuffer(ring, size, false); this.output.wpos = size % ring.length;'],
    ["// this.port.postMessage('Output buffer has not enough frames! Skipping output frame.'); // Uncomment this line to debug output buffer.", "if (!this.threads) this.port.postMessage({ 'cmd': 'dry' });"]]);
  if (home) sizes.web = home;
  if (settings.project) sizes.project = fs.readdirSync(path.join(WORK, 'project')).map((f) => f.replace('.zip', '')).filter((f) => !f.startsWith('game-')).sort((a, b) => (b === 'game') - (a === 'game') || (a < b ? -1 : 1));      // the game first: the maker reads that one
  if (settings.project) for (const f of fs.readdirSync(path.join(WORK, 'project'))) {
    copy(path.join(WORK, 'project', f), path.join(OUT, 'project', f));
    if (f.startsWith('game-')) fs.writeFileSync(path.join(OUT, 'project', f), await thin(fs.readFileSync(path.join(WORK, 'project/game.zip')), fs.readFileSync(path.join(WORK, 'project', f))));
  }
  if (settings.template3) { layThree(); sizes.three = true; } else for (const f of ['3d.html', 'three.js', 'three.css', 'people']) fs.rmSync(path.join(OUT, f), { recursive: true, force: true });
  // "Templates and tools" (tools/templates.js) is copied in below. Where it was not made, the link to it goes, before sw.js takes the sum of index.html.
  const ready = settings.templates && fs.existsSync(path.join(WORK, 'templates'));
  if (!ready) edit(path.join(OUT, 'index.html'), [['      <a class="navItem" id="templates" href="templates/"><svg data-icon="box"></svg><span>Templates</span></a>\n', '']]);
  // The first page is the games (tools/games.js), the studio beside it as studio.html. Before sw.js takes its list: the first page is kept on a device too.
  const games = settings.games && fs.existsSync(path.join(WORK, 'games/play'));
  if (games) require('./games.js').lay(OUT, /^https:\/\/[a-z0-9.-]+\/$/.test(home) ? home : '');
  // remi.ghostchat.tech/light (tools/games.js, light). Made after the first page is laid, so its way back to the studio is the same as on /connect.
  write(path.join(OUT, 'light/index.html'), require('./games.js').light(read(path.join(OUT, 'connect/index.html'))));
  const THREE = /^(game3d|people)\/|^3d\.html$|^three\./;      // needs the net: too much to keep on every device for whoever never opens it
  const list = () => fs.readdirSync(OUT, { recursive: true }).map((f) => f.split(path.sep).join('/')).filter((f) => fs.statSync(path.join(OUT, f)).isFile()).sort(), kept = list().filter((f) => !['sw.js', 'card.jpg', 'connect.js'].includes(f) && !f.startsWith('connect/') && !f.startsWith('light/') && !THREE.test(f));
  sizes.device = settings.device ? Math.ceil(kept.reduce((n, f) => n + fs.statSync(path.join(OUT, f)).size, 0) / 1e6) : 0;
  write(path.join(OUT, 'game/sizes.js'), `(function (root) { (root.Remi = root.Remi || {}).sizes = ${JSON.stringify(sizes)}; })(globalThis);\n`);
  copy(path.join(STUDIO, 'tools/connect.js'), path.join(OUT, 'connect.js'));      // for `curl ... | node - <app>`: always the newest, so sw.js never keeps it
  // sw.js keeps these on a device, each under its sum: the list comes last of all.
  const parts = Object.fromEntries(kept.map((f) => [f, crypto.createHash('sha256').update(fs.readFileSync(path.join(OUT, f))).digest('hex').slice(0, 20)]));
  edit(path.join(OUT, 'sw.js'), [['null /*parts*/', settings.device ? JSON.stringify(parts) : 'null']]);
  const all = list();
  // A page of its own beside him, 8 MB, only for whoever opens it: it stands in no list above, so no device keeps it.
  if (settings.room3d && fs.existsSync(path.join(WORK, 'room3d/page'))) fs.cpSync(path.join(WORK, 'room3d/page'), path.join(OUT, '3d-test'), { recursive: true });
  // "Templates and tools" (tools/templates.js): a page of its own too, in no list above.
  if (ready) fs.cpSync(path.join(WORK, 'templates'), path.join(OUT, 'templates'), { recursive: true });
  // The games to play: big, so no device keeps them. Each is fetched when somebody taps Play.
  if (games) fs.cpSync(path.join(WORK, 'games/play'), path.join(OUT, 'play'), { recursive: true });
  const sum = all.reduce((n, f) => n + fs.statSync(path.join(OUT, f)).size, 0);
  console.log(`the page: ${all.length} files, ${(sum / 1e6).toFixed(1)} MB; engine ${(sizes.engine[1] / 1e6).toFixed(1)}, game ${(sizes.game[1] / 1e6).toFixed(1)}\n${OUT}`);
}

if (require.main === module) (async () => {
  ours(OUT, 'game/sizes.js'); ours(WORK, 'first.json');
  if (!process.argv.includes('--page')) { makeGame(); exportGame(); if (settings.template3) makeThree(); if (settings.project) await projects();
    if (settings.templates) { console.log('templates and tools'); await require('./templates.js').build(path.join(WORK, 'templates')); }
    if (settings.room3d) { console.log('the 3D test'); require('../../room3d/build.js').build(path.join(WORK, 'room3d/page'), path.join(WORK, 'room3d/work')); }
    if (settings.games) require('./games.js').build(path.join(WORK, 'games')); }
  await layPage();
})().catch((e) => { console.error(e); process.exit(1); });
module.exports = { numbered, makeThree, layThree };
