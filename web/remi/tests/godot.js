#!/usr/bin/env node
/* Runs tests/godot/*.gd in the web game that tools/build.js made:   node web/remi/tests/godot.js --work <the same folder as for build.js>      --only moves: one file */
'use strict';
const fs = require('fs'), path = require('path'), { spawnSync } = require('child_process');
const work = path.resolve(process.argv[process.argv.indexOf('--work') + 1]), game = path.join(work, 'game'), into = path.join(game, 'remi_tests'), from = path.join(__dirname, 'godot');
fs.rmSync(into, { recursive: true, force: true }); fs.mkdirSync(into);
for (const f of ['choices.gd', 'bridge.gd', 'moves.gd', 'project.gd', 'way_bot.gd', 'behind.gd', 'eyes.gd']) fs.copyFileSync(path.join(__dirname, '../godot', f), path.join(game, 'remi', f));
fs.copyFileSync(path.join(__dirname, '../godot/sounds.gd'), path.join(game, 'game/sounds.gd'));
fs.copyFileSync(path.join(__dirname, '../choices.json'), path.join(game, 'remi/choices.json')); fs.copyFileSync(path.join(__dirname, '../tools/moves.gd'), path.join(into, 'moves_tool.gd'));
for (const f of fs.readdirSync(from)) fs.copyFileSync(path.join(from, f), path.join(into, f));
// The page fetches a hero's pictures when somebody plays that hero. Here there is no page: they lie beside the game for the run, and are taken away after it
// (the same folder is built from again, and they must not get into that game).
const painted = path.join(__dirname, '../heroes'), beside = path.join(game, 'remi/heroes'), lent = fs.readdirSync(painted).filter((n) => /\.(png|json)$/.test(n) && !fs.existsSync(path.join(beside, n)));
for (const f of lent) fs.copyFileSync(path.join(painted, f), path.join(beside, f));
let red = 0;
const run = (args) => { const r = spawnSync(process.env.GODOT || 'godot', ['--headless', '--fixed-fps', '60', ...args], { cwd: game, env: { ...process.env, REMI_STUDIO: path.join(__dirname, '../../..') }, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 600000 }); return (r.stdout || '') + (r.stderr || ''); };
run(['--import']);
const only = process.argv.includes('--only') ? process.argv[process.argv.indexOf('--only') + 1] : '';
for (const f of fs.readdirSync(from).filter((n) => n.startsWith('test_' + only) && n.endsWith('.gd'))) {
  const said = run(['-s', 'remi_tests/' + f]); console.log(said);
  if (!/RESULT: PASS/.test(said) || /SCRIPT ERROR|Parse Error/.test(said)) red++;
}
fs.rmSync(into, { recursive: true, force: true });
for (const f of lent) for (const end of ['', '.import']) fs.rmSync(path.join(beside, f + end), { force: true });
console.log(red ? 'RED' : 'GREEN'); process.exit(red ? 1 : 0);
