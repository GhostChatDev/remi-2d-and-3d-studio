#!/usr/bin/env node
/* The boss fight of starters/jazz as a page of its own, so that it can be played on a phone: node web/remi/tools/boss.js --out <folder>
   It makes the game as everybody does (tools/studio.gd) and exports it for the web with our own small engine. Needs Godot 4.7 (GODOT, or godot on the path). */
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), { spawnSync } = require('child_process');

const WEB = path.resolve(__dirname, '..'), STUDIO = path.resolve(WEB, '../..'), GODOT = process.env.GODOT || 'godot';
const at = process.argv.indexOf('--out'), OUT = path.resolve(at < 0 ? path.join(WEB, 'build/boss') : process.argv[at + 1]);
const work = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-boss-')), game = path.join(work, 'game');

function godot(args, cwd) {
  const run = spawnSync(GODOT, ['--headless', ...args], { cwd, encoding: 'utf8', maxBuffer: 1 << 26 });
  const said = (run.stdout || '') + (run.stderr || '');
  if (run.status !== 0 || /SCRIPT ERROR|Parse Error/.test(said)) { console.error(said.slice(-4000)); throw new Error('Godot: ' + args.join(' ')); }
}

godot(['-s', 'tools/studio.gd', '--', 'new', 'jazz', game, 'The Last Set'], STUDIO);
const presets = path.join(game, 'export_presets.cfg'), template = path.join(STUDIO, 'tools/web/web_2d.zip').replace(/\\/g, '/');
fs.writeFileSync(presets, fs.readFileSync(presets, 'utf8').replace('custom_template/release=""', () => `custom_template/release="${template}"`));
fs.mkdirSync(OUT, { recursive: true });
godot(['--export-release', 'Web', path.join(OUT, 'index.html')], game);
if (!fs.existsSync(path.join(OUT, 'index.wasm'))) throw new Error('nothing was exported');
fs.rmSync(work, { recursive: true, force: true });
console.log('the boss: ' + OUT);
