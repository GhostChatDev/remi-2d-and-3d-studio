#!/usr/bin/env node
/* Runs tests/godot3d/*.gd in the 3D game that tools/build.js made:   node web/remi/tests/godot3d.js --work <the same folder as for build.js> */
'use strict';
const fs = require('fs'), path = require('path'), { spawnSync } = require('child_process');
const game = path.join(path.resolve(process.argv[process.argv.indexOf('--work') + 1]), 'game3'), from = path.join(__dirname, 'godot3d'); let red = 0;
fs.copyFileSync(path.join(__dirname, '../godot3d/page.gd'), path.join(game, 'remi/page.gd'));
for (const f of fs.readdirSync(from).filter((n) => /^test_.*\.gd$/.test(n))) {
  fs.copyFileSync(path.join(from, f), path.join(game, 'remi', f));
  const r = spawnSync(process.env.GODOT || 'godot', ['--headless', '--fixed-fps', '60', '-s', 'remi/' + f], { cwd: game, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 120000 }), said = (r.stdout || '') + (r.stderr || '');
  fs.rmSync(path.join(game, 'remi', f)); console.log(said.split('\n').filter((l) => /^(FAIL|RESULT)|SCRIPT ERROR|Parse Error|^\s+at: .*remi/.test(l)).join('\n'));
  if (!/RESULT: PASS/.test(said) || /SCRIPT ERROR|Parse Error/.test(said)) red++;
}
console.log(red ? 'RED' : 'GREEN'); process.exit(red ? 1 : 0);
