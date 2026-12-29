#!/usr/bin/env node
// Makes Remi Studio Light out of a checkout of the full studio. What is taken stands in the lists below; nothing else comes along.
//   node tools/make_light.mjs --from <full studio folder> [--to <folder>]     (--to: this light studio, if not said)
// The light studio's own files (OWN) are kept, and copied along when --to is another folder. made-from.json says from which commit.
import { execFileSync } from 'node:child_process';
import { copyFileSync, existsSync, lstatSync, mkdirSync, readFileSync, rmSync, rmdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const STAMP = 'made-from.json';

// The files of the light studio itself. They are written here, not taken from the full one.
export const OWN = [
  'tools/make_light.mjs', 'studio.mjs', 'mcp.mjs', 'light/tools.mjs', 'light/sheet.gd', 'light/AGENTS.head.md',
  'SKILL.md', 'README.md', 'tests/light.test.mjs',
];

// What is taken from the full studio. `**` is any depth, `*` is one name.
export const TAKE = [
  'starters/**', 'proof/arcade/kit/**', 'proof/arcade/CONTRACT.md',
  'tools/studio.gd', 'tools/studio.gd.uid', 'tools/cast.gd', 'tools/cast.gd.uid', 'tools/level.gd', 'tools/level.gd.uid', 'tools/setup.mjs', 'tools/.gdignore',
  'tools/godot/**', 'tools/pictures/**', 'tools/apps/**', 'tools/web/**', 'tools/blender/**',
  '[0-9][0-9]-*.md', 'CONTENTS.md', 'CLAUDE.md', 'people/**', 'things/**',
  '.mcp.json', '.cursor/mcp.json', '.vscode/mcp.json', '.codex/config.toml', '.gemini/settings.json', 'opencode.json', '.gitignore',
  'LICENSE*', 'NOTICE*',                                    // the full studio has none of its own today
];

// Not taken: tests of the tools, and sounds and pictures that Godot alone makes again. The painted figures and places of the kits paint and world
// are taken although a command makes them too: that command needs Python with numpy and scipy, and the kits' own tests are red without them.
export const LEAVE = [
  'tools/godot/tests/**', 'tools/pictures/tests/**',
  // tools/studio.gd makes these by itself when a new game lacks them
  'starters/*/game/tune.res', 'starters/jazz/art/boss.png', 'starters/jazz/art/boss.json',
  // godot --headless -s kit/sound/tools/make_sounds.gd -- <name>
  'proof/arcade/kit/sound/bands/*.res',
  ...['menu', 'fight_1', 'fight_2', 'run_gun', 'blade', 'castle', 'boss'].flatMap((s) => [`proof/arcade/kit/sound/songs/${s}.wav`, `proof/arcade/kit/sound/songs/${s}.wav.import`]),
];

// Lines that name what the light studio does not have (the shelf of other people's add-ons).
const DROP_LINES = [{ files: 'starters/*/AGENTS.md', has: '-- shelf' }];

export function shape(pattern) {
  const out = pattern.replace(/\*\*\/|\*\*|\*|\[0-9\]|[.+^$(){}|?\\[\]]/g, (m) => ({ '**/': '(?:.*/)?', '**': '.*', '*': '[^/]*', '[0-9]': '[0-9]' })[m] ?? `\\${m}`);
  return new RegExp(`^${out}$`);
}
const any = (patterns) => { const all = patterns.map(shape); return (path) => all.some((s) => s.test(path)); };

/** The two tables of the full AGENTS.md (the handbook tool reads them), without the column of examples that are not here. */
function tables(full) {
  const out = [];
  let part = null, drop = -1;
  for (const line of full.split(/\r?\n/)) {
    if (/^## [AB]\. /.test(line)) { part = line; out.push('', line, ''); drop = -1; continue; }
    if (line.startsWith('## ')) part = null;
    if (!part || !line.startsWith('|')) continue;
    const cells = line.replace(/^\||\|\s*$/g, '').split('|');
    if (drop < 0) drop = cells.findIndex((c) => c.includes('Example in'));
    if (drop >= 0) cells.splice(drop, 1);
    out.push(`|${cells.join('|')}|`);
  }
  if (out.filter((l) => l.startsWith('|')).length < 20) throw new Error('The two tables of AGENTS.md were not found in the full studio. Has its shape changed?');
  return out.join('\n');
}

export function make(from, to = HERE) {
  from = resolve(from);
  to = resolve(to);
  if (to === from || to.startsWith(from + sep) || from.startsWith(to + sep)) throw new Error('--to must lie outside of the full studio, and not hold it.');
  const git = (...words) => execFileSync('git', ['-c', 'core.quotepath=off', '-C', from, ...words], { encoding: 'utf8', maxBuffer: 64 << 20 });
  if (!existsSync(join(from, 'CONTENTS.md')) || !existsSync(join(from, 'tools', 'studio.gd'))) throw new Error(`${from} is not the full studio (no CONTENTS.md or tools/studio.gd).`);
  const commit = git('rev-parse', 'HEAD').trim();
  const changed = git('status', '--porcelain', '--untracked-files=no').trim() !== '';
  const taken = any(TAKE), left = any(LEAVE);
  const files = git('ls-files', '-z').split('\0').filter((f) => f && taken(f) && !left(f) && lstatSync(join(from, f)).isFile()).sort();

  const stamp = join(to, STAMP);
  const before = existsSync(stamp) ? JSON.parse(readFileSync(stamp, 'utf8')).files : [];
  const wanted = new Set([...files, 'AGENTS.md', ...OWN]);
  for (const old of before) {
    if (wanted.has(old)) continue;
    rmSync(join(to, old), { force: true });
    for (let folder = dirname(join(to, old)); folder !== to; folder = dirname(folder)) try { rmdirSync(folder); } catch { break; }
  }
  const write = (file, data) => { mkdirSync(dirname(join(to, file)), { recursive: true }); writeFileSync(join(to, file), data); };
  const drops = DROP_LINES.map((d) => ({ ...d, is: shape(d.files) }));
  for (const file of files) {
    mkdirSync(dirname(join(to, file)), { recursive: true });
    const drop = drops.find((d) => d.is.test(file));
    if (drop) write(file, readFileSync(join(from, file), 'utf8').split('\n').filter((l) => !l.includes(drop.has)).join('\n'));
    else copyFileSync(join(from, file), join(to, file));
  }
  if (to !== HERE) for (const file of OWN) if (existsSync(join(HERE, file))) { mkdirSync(dirname(join(to, file)), { recursive: true }); copyFileSync(join(HERE, file), join(to, file)); }
  write('AGENTS.md', `${readFileSync(join(HERE, 'light', 'AGENTS.head.md'), 'utf8').trimEnd()}\n${tables(readFileSync(join(from, 'AGENTS.md'), 'utf8'))}\n`);
  const bytes = [...files, 'AGENTS.md', ...OWN].reduce((sum, f) => sum + (existsSync(join(to, f)) ? statSync(join(to, f)).size : 0), 0);
  write(STAMP, `${JSON.stringify({ studio: 'Remi 2D and 3D Studio', commit, uncommitted_changes: changed, bytes, files: [...files, 'AGENTS.md'] }, null, 1)}\n`);
  return { commit, changed, files: files.length, bytes };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const word = (name) => { const i = process.argv.indexOf(name); return i > 0 ? process.argv[i + 1] : undefined; };
  if (!word('--from')) { console.error('node tools/make_light.mjs --from <full studio folder> [--to <folder>]'); process.exit(2); }
  try {
    const made = make(word('--from'), word('--to'));
    console.log(`made from ${made.commit.slice(0, 7)}${made.changed ? ' (with changes that are not committed)' : ''}: ${made.files} files taken, ${(made.bytes / 1e6).toFixed(1)} MB in all`);
  } catch (error) { console.error(error.message); process.exit(1); }
}
