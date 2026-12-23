#!/usr/bin/env node
// Everything the studio needs, with one command. Needs only node and curl; run it again as often as you like, it takes only what is missing.
//   node tools/setup.mjs                all of it
//   node tools/setup.mjs godot web      only these: godot, web (to make games for the browser), pictures (Pillow and numpy for tools/pictures)
//   node tools/setup.mjs editor         Godot's own editor for the browser, 54 MB (web/editor); only when it is named
//   node tools/setup.mjs blender        Blender without its window, 430 MB (1 GB on the disk), for the tool `blender`; only when it is named. One that is here already is taken
//   node tools/setup.mjs look           says what is there and changes nothing
//   node tools/setup.mjs path           the Godot that was found, for scripts: GODOT="$(node tools/setup.mjs path)"
// Every file comes from Godot's own releases and is kept only when its SHA-512 is the one that stands here. Blender comes from PyPI, with the sums in tools/blender/requirements.txt.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import zlib from 'node:zlib';
import { NEEDS, anyPython, find as findBlender, ours as blenderHome, python as blenderPython } from './godot/lib/blender.mjs';

export const VERSION = '4.7.2';
const FROM = `https://github.com/godotengine/godot/releases/download/${VERSION}-stable/Godot_v${VERSION}-stable_`;
const MAC = { url: FROM + 'macos.universal.zip', sha512: '38aa16e5bba2083941fc5b3e54be0089bd4cc35e32415f5b9fd9a8a6a7b9818255d44532ea8ef94b5aef56c4b407c2d634fa4f657e4ebe681ebbf59b7bac69ca', run: 'Godot.app/Contents/MacOS/Godot' };
export const WANTED = {
  godot: {
    'linux-x64': { url: FROM + 'linux.x86_64.zip', sha512: '9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65', run: `Godot_v${VERSION}-stable_linux.x86_64` },
    'linux-arm64': { url: FROM + 'linux.arm64.zip', sha512: 'dd59918da086bd49bde2f5450b5e567ff8650cbde9abbd7b8f4ca1197ff8c609baa38834666d032deafb47099078d7822279e2a0e06e5665745468f26533e7e2', run: `Godot_v${VERSION}-stable_linux.arm64` },
    'darwin-arm64': MAC, 'darwin-x64': MAC,
    'win32-x64': { url: FROM + 'win64.exe.zip', sha512: '83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993', run: `Godot_v${VERSION}-stable_win64_console.exe` },
  },
  // The pack of all templates is 1.3 GB. Only this one file of 10 MB is taken out of it, so the sum is the file's own.
  web: { url: FROM + 'export_templates.tpz', name: 'web_nothreads_release.zip', sha512: '33a52b6d9b1ce32d3683caaa3ea4b997a3f84c76a92a2e4a98a115b46da55d887854c9ef49bbf3b45b9629938110837978132c3a8cda26d278eb020bd6a9b8ea' },
  editor: { url: FROM + 'web_editor.zip', name: 'web_editor.zip', sha512: '03ad6b4b4d96f0f7d85bf4fdcf29535891b79d52ee94a11e96895463a2745347b8f601b455e7a58135bf641df43fc25296bc257bbfce593d477dfa64a2272268' },
};
const HOME = os.homedir(), DATA = process.env.XDG_DATA_HOME || path.join(HOME, '.local/share');
const OURS = path.join(process.platform === 'win32' ? process.env.LOCALAPPDATA || HOME : DATA, 'remi-tools', `godot-${VERSION}`);
const TEMPLATES = path.join({ win32: path.join(process.env.APPDATA || HOME, 'Godot'), darwin: path.join(HOME, 'Library/Application Support/Godot') }[process.platform] || path.join(DATA, 'godot'), 'export_templates', `${VERSION}.stable`);

export const EDITOR = path.join(OURS, WANTED.editor.name);

export function checked(bytes, sha512, name) {
  if (createHash('sha512').update(bytes).digest('hex') !== sha512) throw new Error(`${name} is not the file we know (its sum is another). Nothing was kept. Try again; if it stays so, tell us`);
  return bytes;
}

/** The rows of a zip's list. part(from, to) gives bytes of it. */
function rows(part, size) {
  const tail = part(Math.max(0, size - 66000), size), end = tail.lastIndexOf(Buffer.from([0x50, 0x4b, 5, 6]));
  if (end < 0) throw new Error('that is no zip');
  const from = tail.readUInt32LE(end + 16), list = part(from, from + tail.readUInt32LE(end + 12)), out = [];
  for (let i = 0; i < list.length;) {
    const n = list.readUInt16LE(i + 28);
    out.push({ name: list.toString('utf8', i + 46, i + 46 + n), way: list.readUInt16LE(i + 10), packed: list.readUInt32LE(i + 20), at: list.readUInt32LE(i + 42) });
    i += 46 + n + list.readUInt16LE(i + 30) + list.readUInt16LE(i + 32);
  }
  return out;
}

/** One file out of a zip, and only its own bytes are asked for. */
export function pick(part, size, name) {
  const row = rows(part, size).find((r) => r.name === name);
  if (!row) throw new Error(`${name} is not in it`);
  const head = part(row.at, row.at + 30), from = row.at + 30 + head.readUInt16LE(26) + head.readUInt16LE(28), body = part(from, from + row.packed);
  return row.way === 0 ? body : zlib.inflateRawSync(body);
}

function curl(...args) {
  const run = spawnSync('curl', ['-fsSL', '--retry', '3', ...args], { maxBuffer: 1 << 28 });
  if (run.error || run.status !== 0) throw new Error(run.error ? 'curl is missing' : `the download failed: ${String(run.stderr).trim()}`);
  return run.stdout;
}
const right = (godot) => (spawnSync(godot, ['--version'], { encoding: 'utf8' }).stdout || '').startsWith(`${VERSION}.stable`);
function found() {
  const want = WANTED.godot[`${process.platform}-${process.arch}`];
  return [process.env.GODOT, 'godot', want && path.join(OURS, want.run)].find((g) => g && right(g)) || '';
}
const python = () => ['python3', 'python'].find((p) => spawnSync(p, ['-c', 'import sys; sys.exit(sys.version_info < (3, 9))']).status === 0);

export const BLENDER_SUMS = fileURLToPath(new URL('./blender/requirements.txt', import.meta.url));
/** Why Blender as a module can not be here, in plain words; '' when it can. PyPI has it for these systems and this one Python. */
export function noBlender(system, py, other = '', free = Infinity) {
  const own = 'Or install Blender itself (4.2 or newer) from blender.org: our tools take that too';
  if (!['linux-x64', 'darwin-arm64', 'win32-x64', 'win32-arm64'].includes(system)) return `there is no Blender module for ${system}, only for Linux x64, Macs with an M chip and Windows. ${own}`;
  if (!py) return `it needs Python ${NEEDS}, just that one${other ? `; here is ${other}` : ''}. Get it from python.org (or: uv python install ${NEEDS}) and run this again. ${own}`;
  if (free < 2.5e9) return `it needs 2.5 GB of free space while it is unpacked, 1 GB after; here are ${(free / 1e9).toFixed(1)} GB`;
  return '';
}
const blenderHere = () => { try { return findBlender({ again: true }); } catch { return null; } };

const PARTS = {
  godot: {
    name: `Godot ${VERSION}`, there: () => !!found(),
    get() {
      const want = WANTED.godot[`${process.platform}-${process.arch}`];
      if (!want) throw new Error(`there is no Godot for ${process.platform} ${process.arch}`);
      const zip = checked(curl(want.url), want.sha512, 'Godot'), file = path.join(OURS, 'godot.zip');
      fs.mkdirSync(OURS, { recursive: true });
      if (process.platform === 'linux') fs.writeFileSync(path.join(OURS, want.run), pick((a, b) => zip.subarray(a, b), zip.length, want.run), { mode: 0o755 });
      else {      // an app of many files, or two programs that belong together: the system's own unpacker
        fs.writeFileSync(file, zip);
        const run = process.platform === 'darwin' ? spawnSync('ditto', ['-xk', file, OURS]) : spawnSync('tar', ['-xf', file, '-C', OURS]);
        fs.rmSync(file);
        if (run.status !== 0) throw new Error('Godot could not be unpacked');
      }
      const link = path.join(HOME, '.local/bin/godot');      // so that `godot` works by its name, where that folder is on the path
      if (process.platform !== 'win32' && (process.env.PATH || '').split(':').includes(path.dirname(link)) && !fs.existsSync(link)) { fs.mkdirSync(path.dirname(link), { recursive: true }); fs.symlinkSync(path.join(OURS, want.run), link); }
    },
    after: () => found() === 'godot' ? '' : `\n         start it with: ${found()}\n         or for our tools: export GODOT="${found()}"`,
  },
  web: {
    name: 'web template (games for the browser)', there: () => fs.existsSync(path.join(TEMPLATES, WANTED.web.name)),
    get() {
      const size = +(String(curl('-I', WANTED.web.url)).match(/content-length: *(\d+)/gi) || ['0']).pop().replace(/\D/g, '');
      const bytes = checked(pick((a, b) => curl('-r', `${a}-${b - 1}`, WANTED.web.url), size, 'templates/' + WANTED.web.name), WANTED.web.sha512, 'The web template');
      fs.mkdirSync(TEMPLATES, { recursive: true });
      fs.writeFileSync(path.join(TEMPLATES, 'version.txt'), `${VERSION}.stable\n`);
      fs.writeFileSync(path.join(TEMPLATES, WANTED.web.name), bytes);
    },
  },
  editor: {
    name: "Godot's editor for the browser", named: true, there: () => fs.existsSync(EDITOR),
    get() { const zip = checked(curl(WANTED.editor.url), WANTED.editor.sha512, 'The web editor'); fs.mkdirSync(OURS, { recursive: true }); fs.writeFileSync(EDITOR, zip); },
    after: () => `\n         ${EDITOR}`,
  },
  blender: {
    name: 'Blender without its window (models, lighter ones, shade, 2D sheets of 3D models)', named: true, there: () => !!blenderHere(),
    get() {
      const home = blenderHome(), base = path.dirname(home), py = blenderPython();
      fs.mkdirSync(base, { recursive: true });
      const no = noBlender(`${process.platform}-${process.arch}`, py, anyPython(), fs.statfsSync ? Number(fs.statfsSync(base).bavail) * Number(fs.statfsSync(base).bsize) : Infinity);
      if (no) throw new Error(no);
      console.log('         430 MB from PyPI, some minutes; into remi-tools, not into your Python');
      const beside = fs.mkdtempSync(path.join(base, 'blender-new-'));        // whole or not at all
      try {
        const words = ['install', '--require-hashes', '--only-binary', ':all:', '--no-cache-dir', '-r', BLENDER_SUMS, '--target', beside];
        const pip = spawnSync(py, ['-m', 'pip', '--version'], { cwd: beside }).status === 0;              // in that empty folder: -m also takes modules from where it starts
        if (!pip && spawnSync('uv', ['--version']).status !== 0) throw new Error(`Python ${NEEDS} is here, but without pip (Debian, Ubuntu: apt install python3-pip)`);
        const run = pip ? spawnSync(py, ['-m', 'pip', ...words, '--quiet', '--disable-pip-version-check', '--no-warn-script-location'], { encoding: 'utf8', cwd: beside }) : spawnSync('uv', ['pip', ...words.filter((w) => w !== '--no-cache-dir'), '--python', py, '--no-cache', '--quiet'], { encoding: 'utf8', cwd: beside });
        if (run.status !== 0) throw new Error(`pip could not do it: ${(run.stderr || '').trim().split('\n').filter((l) => !/^(WARNING|\[notice\])/.test(l)).slice(-2).join(' ')}`);
        fs.rmSync(home, { recursive: true, force: true });
        fs.renameSync(beside, home);
      } finally { fs.rmSync(beside, { recursive: true, force: true }); }
    },
    after() { const b = blenderHere(); return `\n         ${b.version} (${b.where}): ${b.where === 'tools/setup.mjs' ? blenderHome() : b.file}\n         see what it can do: node tools/godot/cli.mjs help blender`; },
  },
  pictures: {
    name: 'Pillow and numpy (heroes and places out of pictures)', there: () => !!python() && spawnSync(python(), ['-c', 'import PIL, numpy']).status === 0,
    get() {
      if (!python()) throw new Error('Python 3 is missing: python.org');
      const run = spawnSync(python(), ['-m', 'pip', 'install', '--user', 'pillow', 'numpy'], { encoding: 'utf8' });
      if (run.status !== 0) throw new Error(`pip could not do it: ${run.stderr.trim().split('\n').pop()}`);
    },
  },
};

function main(words) {
  if (words[0] === 'path') { console.log(found()); return found() ? 0 : 1; }
  const look = words[0] === 'look', wanted = look || !words.length ? Object.keys(PARTS).filter((p) => look || !PARTS[p].named) : words;
  if (wanted.some((w) => !PARTS[w])) { console.log('node tools/setup.mjs [look | path | godot | web | pictures | editor | blender ...]'); return 2; }
  let missing = 0;
  for (const part of wanted.map((w) => PARTS[w])) {
    let state = 'there  ', more = '';
    if (!part.there()) {
      if (look) state = 'missing';
      else try { console.log(`fetching ${part.name}`); part.get(); if (!part.there()) throw new Error('it is there now, but it does not start'); state = 'new    '; } catch (e) { state = 'missing'; more = `: ${e.message}`; }
    }
    if (state === 'missing') { if (!look || !part.named) missing++; } else more = part.after ? part.after() : '';
    console.log(`${state}  ${part.name}${more}`);
  }
  if (process.platform === 'linux' && !process.env.DISPLAY && spawnSync('which', ['xvfb-run']).status !== 0) console.log('note     no screen and no xvfb-run here: games run and are tested, pictures of them are "not checked"');
  return missing ? 1 : 0;
}
if (process.argv[1] && import.meta.url === pathToFileURL(fs.realpathSync(process.argv[1])).href) process.exitCode = main(process.argv.slice(2));
