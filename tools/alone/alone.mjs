#!/usr/bin/env node
// Takes one game out of the arcade, as a project and as a page of its own. Needs node and Godot 4.7 (GODOT, or godot on the path).
//   node tools/alone/alone.mjs tide_duel ../tide-duel                       the project: the game, the kits it needs, nothing else
//   node tools/alone/alone.mjs tide_duel ../tide-duel --page ../tide-page   and a page: any web host shows it, a phone plays it
// The arcade stays as it is. A game says in its game.json what it takes from the kits:
//   "alone": {"kits": ["action", "paint"], "places": ["village"], "songs": ["menu"], "cast": [], "bands": []}
// What is missing there is said by Godot, in red, when the project is read for the first time.
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url)), STUDIO = path.resolve(HERE, '../..'), ARCADE = path.join(STUDIO, 'proof/arcade');
const MARK = 'made-by-alone.txt', QUALITY = 0.9;
const json = (file) => JSON.parse(fs.readFileSync(file, 'utf8'));

/** All kits with what they need themselves. */
export function kits(wanted) {
  const out = [], open = [...wanted];
  while (open.length) {
    const kit = open.shift();
    if (out.includes(kit)) continue;
    out.push(kit); open.push(...(json(path.join(ARCADE, 'kit', kit, 'kit.json')).needs || []));
  }
  return out;
}

/** Which files of a kit come along. */
export function comes(file, alone) {
  const m = (re, list) => { const f = re.exec(file); return !f || (list || []).includes(f[1]); };
  return !/^kit\/\w+\/(tests|tools|shots)\//.test(file) && m(/^kit\/world\/places\/([\w-]+)\//, alone.places) && m(/^kit\/sound\/songs\/([\w-]+)\./, alone.songs)
    && m(/^kit\/sound\/bands\/([\w-]+)\./, alone.bands) && m(/^kit\/paint\/cast\/([\w-]+)\//, alone.cast);
}

/** Painted pictures go into the page as good lossy ones: a third of the size, and on a phone nobody sees it. */
export const lossy = (text) => text.replace('compress/mode=0', 'compress/mode=1').replace(/compress\/lossy_quality=[\d.]+/, `compress/lossy_quality=${QUALITY}`);

export function godot(args, cwd) {
  const run = spawnSync(process.env.GODOT || 'godot', ['--headless', ...args], { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  const said = (run.stdout || '') + (run.stderr || ''), bad = said.match(/^.*(SCRIPT ERROR|Parse Error|^ERROR).*(\n +at: .*)?/gm);
  if (run.error || run.status !== 0 || bad) throw new Error('Godot: ' + args.join(' ') + '\n' + (run.error || (bad || [said.slice(-1500)]).join('\n')));
}

function clear(folder) {
  if (fs.existsSync(folder) && fs.readdirSync(folder).length && !fs.existsSync(path.join(folder, MARK))) throw new Error(`${folder} is not empty, and not made by me. Name a new folder`);
  const way = path.relative(STUDIO, folder);
  if (!way.startsWith('..') && !path.isAbsolute(way)) throw new Error('Name a folder outside of the studio');
  fs.rmSync(folder, { recursive: true, force: true }); fs.mkdirSync(folder, { recursive: true });
  fs.writeFileSync(path.join(folder, MARK), 'Made by tools/alone/alone.mjs of Remi Studio. It may replace this whole folder; take this file away and it will not.\n');
}

export function project(name, to) {
  const from = path.join(ARCADE, 'games', name), about = json(path.join(from, 'game.json')), alone = about.alone;
  if (!alone) throw new Error(`games/${name}/game.json has no "alone": what the game takes from the kits`);
  clear(to);
  const take = (dir) => { for (const f of fs.readdirSync(path.join(ARCADE, dir), { withFileTypes: true })) {
    const file = `${dir}/${f.name}`;
    if (f.isDirectory()) take(file); else if (comes(file, alone) && !/^games\/\w+\/shots\//.test(file)) { fs.mkdirSync(path.join(to, dir), { recursive: true }); fs.copyFileSync(path.join(ARCADE, file), path.join(to, file)); }
  } };
  kits(alone.kits).forEach((kit) => take(`kit/${kit}`)); take(`games/${name}`);
  for (const f of ['front/icon.png', 'front/icon.png.import']) { fs.mkdirSync(path.join(to, 'front'), { recursive: true }); fs.copyFileSync(path.join(ARCADE, f), path.join(to, f)); }
  const settings = fs.readFileSync(path.join(ARCADE, 'project.godot'), 'utf8').replace(/^;.*\n/, `; ${about.title}, taken out of the arcade of Remi Studio\n`)
    .replace(/config\/name=.*/, `config/name="${about.title}"`).replace(/run\/main_scene=.*/, `run/main_scene="${about.scene}"\nconfig/quit_on_go_back=false`)
    .replace('window/stretch/mode=', 'window/handheld/orientation=4\nwindow/stretch/mode=');
  fs.writeFileSync(path.join(to, 'project.godot'), settings);
  fs.writeFileSync(path.join(to, 'export_presets.cfg'), fs.readFileSync(path.join(ARCADE, 'export_presets.cfg'), 'utf8').replace(/(name="Web"[\s\S]*?custom_template\/release=)""/, '$1"res://tools/web/web_3d.zip"'));
  fs.mkdirSync(path.join(to, 'tools')); fs.cpSync(path.join(STUDIO, 'tools/web'), path.join(to, 'tools/web'), { recursive: true });
  fs.writeFileSync(path.join(to, '.gitignore'), '.godot/\nbuild/\n');
  godot(['--import'], to);
  return about;
}

export function page(about, from, to) {
  clear(to);
  const work = to + '.work'; fs.rmSync(work, { recursive: true, force: true });
  try {
    fs.cpSync(from, path.join(work, 'game'), { recursive: true, filter: (f) => path.basename(f) !== '.godot' });
    const all = fs.readdirSync(path.join(work, 'game'), { recursive: true }).filter((f) => f.endsWith('.webp.import'));
    for (const f of all) { const file = path.join(work, 'game', f); fs.writeFileSync(file, lossy(fs.readFileSync(file, 'utf8'))); }
    fs.mkdirSync(path.join(work, 'web'));
    godot(['--import'], path.join(work, 'game')); godot(['--export-release', 'Web', path.join(work, 'web/index.html')], path.join(work, 'game'));
    const sizes = {};
    for (const [name, file] of [['engine', 'index.wasm'], ['game', 'index.pck']]) {
      const bytes = fs.readFileSync(path.join(work, 'web', file)), small = zlib.gzipSync(bytes, { level: 9 });
      fs.writeFileSync(path.join(to, name + '.bin'), small); sizes[file] = [name + '.bin', small.length, bytes.length];
    }
    for (const f of ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'index.icon.png']) fs.copyFileSync(path.join(work, 'web', f), path.join(to, f));
    fs.copyFileSync(path.join(STUDIO, 'tools/web/COPYRIGHT.txt'), path.join(to, 'licences.txt'));
    fs.writeFileSync(path.join(to, 'index.html'), fs.readFileSync(path.join(HERE, 'page.html'), 'utf8').replaceAll('{{title}}', about.title).replaceAll('{{line}}', about.line).replace('/*sizes*/{}', JSON.stringify(sizes)));
    return sizes;
  } finally { fs.rmSync(work, { recursive: true, force: true }); }
}

if (process.argv[1] && import.meta.url === pathToFileURL(fs.realpathSync(process.argv[1])).href) try {
  const words = process.argv.slice(2), at = words.indexOf('--page'), out = at < 0 ? '' : words.splice(at, 2)[1];
  if (words.length !== 2 || out === undefined) { console.log('node tools/alone/alone.mjs <game> <new folder> [--page <new folder>]'); process.exit(2); }
  const about = project(words[0], path.resolve(words[1])); console.log(`${about.title}: ${path.resolve(words[1])}`);
  if (out) { const s = page(about, path.resolve(words[1]), path.resolve(out)); console.log(`page: ${path.resolve(out)}, ${(Object.values(s).reduce((n, x) => n + x[1], 0) / 1e6).toFixed(1)} MB to load`); }
} catch (e) { console.error('REFUSED: ' + e.message); process.exit(1); }
