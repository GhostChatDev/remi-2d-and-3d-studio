#!/usr/bin/env node
// The tools and kits live in Remi Studio Light. This repository holds the website, the games, the templates and the handbook, and fetches one fixed version of
// Light into place before anything builds or tests:   node get-tools.mjs        Needs Node 18, git and GitHub; a second time it does nothing.
// To change a tool or a kit, change it in Light, then put its new commit into LIGHT below. Nothing fetched is committed here (.gitignore).
//   LIGHT_FROM=<folder or address>   another place to fetch from, for example a clone of Light beside this one
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const LIGHT = '8deeb27e4cc0d1a7f33ab0bdfbef38a67ff1bd6f';
export const FROM = 'https://github.com/GhostChatDev/remi-studio-light';
export const FOLDERS = ['tools', 'proof/arcade/kit', 'shelf', 'things', 'people', 'light/game'];      // light/game: the settings a new game gets for its AI app

const HERE = dirname(fileURLToPath(import.meta.url));

function git(folder, ...args) {
  const run = spawnSync('git', ['-C', folder, ...args], { encoding: 'utf8', maxBuffer: 1 << 26 });
  if (run.status !== 0) throw new Error(`git ${args[0]}: ${(run.stderr || run.error?.message || '').trim()}`);
  return run.stdout;
}

/** Lays the pinned version of Light into `into`. Files that this repository holds itself (tools/remi.gd) are never written over. */
export function get(into = HERE, { from = process.env.LIGHT_FROM || FROM, version = LIGHT, say = console.log } = {}) {
  const note = join(into, '.light.json'), before = existsSync(note) ? JSON.parse(readFileSync(note, 'utf8')) : null;
  if (before?.version === version && before.files.every((f) => existsSync(join(into, f)))) { say(`Remi Studio Light ${version.slice(0, 7)} is there`); return before.files; }
  const box = mkdtempSync(join(tmpdir(), 'remi-light-'));
  try {
    say(`fetching Remi Studio Light ${version.slice(0, 7)}`);
    git(box, 'init', '-q');
    git(box, 'fetch', '-q', '--depth', '1', from, version);
    git(box, '-c', 'core.autocrlf=false', 'checkout', '-q', 'FETCH_HEAD');
    const ours = existsSync(join(into, '.git')) ? new Set(git(into, 'ls-files', '-z', ...FOLDERS).split('\0')) : new Set(['tools/remi.gd']);
    const files = git(box, 'ls-files', '-z', ...FOLDERS).split('\0').filter((f) => f && !ours.has(f));
    for (const old of before?.files ?? []) if (!files.includes(old)) rmSync(join(into, old), { force: true });
    for (const f of files) { mkdirSync(dirname(join(into, f)), { recursive: true }); copyFileSync(join(box, f), join(into, f)); }
    // A copy of this repository without its pictures fetches them from here, not from Light (tools/studio.gd).
    const start = join(into, 'tools/studio.gd'), text = readFileSync(start, 'utf8'), theirs = 'raw.githubusercontent.com/GhostChatDev/remi-studio-light';
    if (!text.includes(theirs)) throw new Error('tools/studio.gd does not name the place it fetches pictures from as before: see get-tools.mjs');
    writeFileSync(start, text.replace(theirs, 'raw.githubusercontent.com/GhostChatDev/remi-2d-and-3d-studio'));
    writeFileSync(note, JSON.stringify({ version, files }) + '\n');
    say(`${files.length} files of Remi Studio Light are in place`);
    return files;
  } finally { rmSync(box, { recursive: true, force: true }); }
}

if (process.argv[1] && fileURLToPath(import.meta.url) === realpathSync(process.argv[1])) {      // also when it is named through a link
  try { get(); } catch (error) { console.error(`${error.message}\nThe tools could not be fetched. Without them nothing here builds or tests.`); process.exit(1); }
}
