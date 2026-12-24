#!/usr/bin/env node
/* Everything a person can install, from ONE page, and the proof that it is the same page in each file:
     node apps/all.js --out <folder> [--page <built page>] [--work <folder>]        without --page it is built first
     node apps/all.js --check <folder> [--page <built page>]                        only compares what lies there, with the page or with each other
   Makes Mac (two), Windows, Linux, the iPhone project and the Android app. Needs what each of them needs: apps/desktop/README.md, tools/apps/android/make.mjs. */
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), { createHash } = require('crypto'), { spawnSync } = require('child_process');
const ROOT = path.join(__dirname, '..'), WEB_ONLY = ['sw.js', 'card.jpg', 'manifest.webmanifest'];
const FILES = ['Remi-Studio-Mac-Apple-chip.zip', 'Remi-Studio-Mac-Intel.zip', 'Remi-Studio-Windows.zip', 'Remi-Studio-Linux.zip', 'Remi-Studio-iPhone-project.zip', 'Remi-Studio.apk'];
const sum = (bytes) => createHash('sha256').update(bytes).digest('hex');

/** The files in an asar, the one big file in which Electron keeps an app: four numbers, a list, then everything in a row. */
function asar(all) {
  const from = 8 + all.readUInt32LE(4), out = {};
  (function walk(list, at) { for (const [name, f] of Object.entries(list)) if (f.files) walk(f.files, at + name + '/'); else if (f.offset !== undefined) out[at + name] = all.subarray(from + Number(f.offset), from + Number(f.offset) + f.size); })(JSON.parse(all.toString('utf8', 16, 16 + all.readUInt32LE(12))).files, '');
  return out;
}
/** name -> sum, as the page was built. What an app leaves out or adds on purpose does not count: the three files of a website, and one line in index.html. */
function sums(files) {
  const out = {};
  for (const name of Object.keys(files).sort()) {
    if (WEB_ONLY.includes(name) || name === 'bridge.js') continue;
    out[name] = sum(name === 'index.html' ? Buffer.from(String(files[name]).replace(/<link rel="manifest"[^>]*>\n?/, '').replace('\n<script src="bridge.js"></script>', '')) : files[name]);
  }
  return out;
}
const part = (files, start) => Object.fromEntries(Object.entries(files).filter(([n]) => n.startsWith(start)).map(([n, b]) => [n.slice(start.length), b]));
function pageIn(folder) { return sums(Object.fromEntries(fs.readdirSync(folder, { recursive: true }).filter((f) => fs.statSync(path.join(folder, f)).isFile()).map((f) => [f.split(path.sep).join('/'), fs.readFileSync(path.join(folder, f))]))); }
/** The page inside a finished file: in an asar, in the Xcode project, or in the Android app. */
async function pageOf(file) {
  const { rows, pick } = await import('../tools/apps/games/fetch.mjs'), all = fs.readFileSync(file), read = (a, b) => all.subarray(a, b), names = rows(read, all.length).map((r) => r.name).filter((n) => !n.endsWith('/'));
  const box = names.find((n) => /\/app\.asar$/.test(n)); if (box) return sums(part(asar(pick(read, all.length, box)), 'page/'));
  const start = names.some((n) => n.startsWith('assets/page/')) ? 'assets/page/' : 'Remi-Studio-iPhone/page/';
  return sums(Object.fromEntries(names.filter((n) => n.startsWith(start)).map((n) => [n.slice(start.length), pick(read, all.length, n)])));
}
const differing = (a, b) => [...new Set([...Object.keys(a), ...Object.keys(b)])].filter((n) => a[n] !== b[n]).sort();

/** Says of each file whether it holds the page. Without a page the first file is the measure. Gives the number of those that don't. */
async function check(folder, page, say = console.log) {
  let red = 0, right = page && pageIn(page);
  for (const name of FILES) {
    if (!fs.existsSync(path.join(folder, name))) { say(`RED   ${name} is not there`); red++; continue; }
    const has = await pageOf(path.join(folder, name)); right = right || has;
    const other = differing(right, has), good = !other.length && has['game/game.bin']; if (!good) red++;
    say(good ? `same  ${name}  ${sum(JSON.stringify(has)).slice(0, 16)}` : `RED   ${name} holds another page: ${other.join(', ') || 'none at all'}`);
  }
  return red;
}

const arg = (name, otherwise) => { const i = process.argv.indexOf('--' + name); return i < 0 ? otherwise : path.resolve(process.argv[i + 1]); };
function run(script, ...args) { const r = spawnSync(process.execPath, [path.join(ROOT, script), ...args], { stdio: 'inherit' }); if (r.status !== 0) throw new Error(`${script} did not work`); }
if (require.main === module) (async () => {
  let page = arg('page'); const only = arg('check'), out = only || arg('out', path.join(__dirname, 'out')), work = arg('work', path.join(os.tmpdir(), 'remi-all'));
  if (!only) {
    if (!page) { page = path.join(work, 'page'); run('web/remi/tools/build.js', '--out', page, '--work', path.join(work, 'game')); }
    fs.mkdirSync(out, { recursive: true });
    run('apps/desktop/make.js', '--page', page, '--out', out, '--work', path.join(work, 'desktop')); run('apps/ios/pack.js', '--page', page, '--out', out); run('tools/apps/android/make.mjs', '--page', page, '--out', path.join(out, 'Remi-Studio.apk'));
    fs.copyFileSync(path.join(__dirname, 'HOW-TO-INSTALL.md'), path.join(out, 'HOW-TO-INSTALL.md'));
  }
  const red = await check(out, page); console.log(red ? `${red} RED. Make them all again from one page: node apps/all.js --out <folder>` : 'One page in all of them.'); process.exitCode = red ? 1 : 0;
})().catch((e) => { console.error('RED  ' + e.message); process.exit(1); });
module.exports = { asar, check, differing, FILES, pageIn, pageOf, sums };
