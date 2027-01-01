#!/usr/bin/env node
/* The photos on the template pages (web/remi/photos/<kind>-1.jpg to -3.jpg): each template is made with tools/studio.gd as everybody does, played by the
   hands below and photographed at three moments. Nothing is drawn for a photo. LOOK at them afterwards.
     node web/remi/tools/photos.js [kinds...]          Needs Godot 4.7, a screen (on Linux xvfb) and python3 with Pillow. About half a minute a template */
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), { spawnSync } = require('child_process');
const WEB = path.resolve(__dirname, '..'), STUDIO = path.resolve(WEB, '../..'), GODOT = process.env.GODOT || 'godot', INTO = path.join(WEB, 'photos');

/* One line of hands each, in order: a number lets the game run that many steps (60 a second); "=Word" clicks the button with that word; "shot" takes
   the next photo; anything else goes to `game input` as it is. */
const RUN = ['hold right for 40, tap jump at 8', 'tap attack at 2, tap attack at 16', 'shot', 'hold right for 80, tap jump at 20', 'tap attack at 4', 'shot', 'hold right for 70, tap dash at 10, tap jump at 30, tap attack at 44', 'shot'];
const THREE_D = ['hold up for 60, tap jump at 20', 'shot', 'hold up for 70', 'tap attack at 2, tap attack at 20', 'shot', 'hold right for 50, hold up for 50, tap jump at 10', 'shot'];
const HANDS = {
  adventure: ['tap jump', 90, ...THREE_D],
  'blade-run': ['=PLAY', 60, 'tap jump', 60, 'tap jump', 90, 'tap jump', 60, 'tap jump', 60, 'tap jump', 60, 'tap jump', 60, 'tap jump', 60, 'tap jump', 120, 'tap jump', 200, ...RUN],
  blank: ['tap act', 30, 'shot', 'tap right at 2, tap right at 12, tap down at 22, tap right at 32', 'shot', 'tap up at 2, tap up at 12, tap right at 22, tap right at 32', 'shot'],
  castle: ['tap jump', 90, ...RUN],
  'collect-run': ['tap jump', 240, 'tap jump', 40, 'hold right for 40, tap jump at 10', 'shot', 'hold right for 60, tap jump at 30', 'shot', 'hold right for 70, tap jump at 10', 'shot'],
  combo: ['=PLAY', 60, 'tap attack', 90, ...RUN],
  creatures: ['=PLAY', 60, 'tap mur_a', 60, 'tap mur_a', 40, 'tap mur_a', 40, 'tap mur_a', 40, 'tap mur_a', 60, 'shot', 'tap mur_a at 2, tap mur_a at 30, tap mur_a at 60, tap mur_a at 90', 40, 'hold mur_down for 40', 'hold mur_right for 50', 'hold mur_down for 60', 60, 'shot', 'hold mur_down for 90', 'hold mur_right for 90', 'hold mur_up for 40', 40, 'shot'],
  duel: ['tap jump', 150, 'hold right for 20', 'tap attack at 2', 6, 'shot', 'tap aim at 2, tap attack at 20', 'shot', 'tap jump at 2, tap attack at 14', 16, 'shot'],
  'endless-run': ['tap jump', 60, 'tap jump at 20', 30, 'shot', 'tap jump at 40, tap attack at 70', 'shot', 'tap jump at 30, tap jump at 44', 'shot'],
  fighter: ['=PLAY', 90, 'tap str_p1_lp', 60, 'tap down at 2, tap down at 10, tap down at 18', 10, 'tap enter', 60, 'tap str_p1_lp', 60, 'tap str_p1_lp', 60, 'tap str_p1_lp', 60, 'tap str_p1_lp', 300, 'hold str_p1_right for 40', 'tap str_p1_hp at 2', 8, 'shot', 'hold str_p1_right for 30', 'tap str_p1_hk at 2', 10, 'shot', 'tap str_p1_lantern at 2', 30, 'shot'],
  'fighter-3d': ['=PLAY', 120, 'tap s at 2, tap s at 14', 20, 'tap enter', 60, 'tap enter', 60, 'tap enter', 60, 'tap enter', 300, 'hold arn_p1_right for 40', 'tap arn_p1_rp at 2', 10, 'shot', 'tap arn_p1_rk at 2', 12, 'shot', 'tap arn_p1_lamp at 2', 30, 'shot'],
  jazz: ['tap jump', 90, 'hold right for 60', 30, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 30, ...RUN],
  'one-minute': ['=PLAY', 360, 'tap jump', 120, ...RUN],
  'online-duel': ['=PLAY', 90, '=TWO PLAYERS HERE', 90, 'tap enter', 360, 'hold nd1_right for 30', 'tap nd1_rp at 2', 8, 'shot', 'tap nd1_rk at 2, tap nd2_lp at 20', 14, 'shot', 'hold nd2_left for 30', 'tap nd1_lp at 2, tap nd2_rk at 4', 14, 'shot'],
  platform: ['tap jump', 30, 'shot', 'hold right for 24', 'hold right for 30, tap jump at 1', 'hold right for 14, tap jump at 1', 'shot', 'hold right for 34, tap jump at 2', 'hold right for 34, tap jump at 2', 8, 'shot'],
  'relay-3d': ['=Play', 90, 'shot', 'hold move_forward for 50', 'shot', 'hold look_left for 24', 'hold move_forward for 30, tap jump at 10', 12, 'shot'],
  roguelite: ['=PLAY', 60, 'tap jump', 90, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 'tap jump', 45, 60, ...RUN],
  'run-gun': ['=PLAY', 60, 'tap run_ok', 90, 'tap run_ok', 120, 'hold run1_fire for 60, hold run1_right for 30', 'shot', 'hold run1_fire for 40, tap run1_jump at 10', 12, 'shot', 'hold run1_right for 20, hold run1_fire for 50', 'shot'],
  'run-shoot': ['tap jump', 90, 'hold right for 40, hold attack for 40', 'shot', 'hold right for 60, hold attack for 60, tap jump at 20', 'shot', 'hold right for 60, hold up for 60, hold attack for 60', 'shot'],
  'side-action': ['tap jump', 90, ...RUN],
  'sneak-shoot': ['click 640 360', 60, 'hold w for 60', 'shot', 'mouse 900 300', 'click 900 300', 'hold d for 40', 'shot', 'hold w for 70', 'click 700 160', 8, 'shot'],
  'sword-3d': ['=PLAY', 90, 'tap enter', 120, 'tap enter', 120, 'tap enter', 240, 'hold war_up for 70', 'shot', 'tap war_light at 2, tap war_light at 24', 'shot', 'hold war_up for 60, tap war_roll at 30', 'shot'],
  town: ['tap jump', 60, 'tap jump', 150, 'shot', 'hold up for 60', 'hold left for 50', 'shot', 'hold right for 90, tap jump at 30', 'shot'],
  'training-room': ['=PLAY', 60, 'tap jump', 90, ...RUN],
  village: ['=PLAY', 60, '=New game', 150, 'tap jump', 60, 'shot', 'hold right for 90', 'tap up at 2', 40, 'shot', 'tap jump at 2, tap jump at 40, tap jump at 80', 'hold right for 90', 'shot'],
};

function run(program, args, cwd) {
  const out = spawnSync(program, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26, timeout: 900000 });
  return { ok: out.status === 0, said: (out.stdout || '') + (out.stderr || '') };
}

function photograph(kind, title) {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-photo-')), game = path.join(work, 'game');
  const made = run(GODOT, ['--headless', '-s', 'tools/studio.gd', '--', 'new', kind, game, title], STUDIO);
  if (!made.ok) throw new Error(`${kind}: not made\n${made.said.slice(-2000)}`);
  const play = (...args) => run(process.execPath, [path.join(STUDIO, 'tools/godot/cli.mjs'), 'game', ...args, '--project', game], STUDIO);
  const must = (...args) => { const r = play(...args); if (!r.ok) throw new Error(`${kind}: game ${args.join(' ')}\n${r.said.slice(-2000)}`); return r; };
  let shot = 0;
  try {
    must('start', 'size=1280x720', 'patience=180');
    for (const hand of HANDS[kind]) {
      if (typeof hand === 'number') must('step', `n=${hand}`);
      else if (hand === 'shot') { must('shot', 'to=photo.png'); save(path.join(game, 'photo.png'), path.join(INTO, `${kind}-${++shot}.jpg`)); }
      else if (hand[0] === '=') must('click', `text=${hand.slice(1)}`);
      else must('input', `do=${hand}`);
    }
  } finally { play('stop'); fs.rmSync(work, { recursive: true, force: true }); }
  if (shot !== 3) throw new Error(`${kind}: ${shot} photos, three wanted`);
}

function save(from, to) {
  const r = run('python3', ['-I', '-c', 'import sys\nfrom PIL import Image\nImage.open(sys.argv[1]).convert("RGB").resize((640,360),Image.LANCZOS).save(sys.argv[2],quality=80,optimize=True)', from, to], STUDIO);
  if (!r.ok) throw new Error('no photo: ' + r.said.slice(-1000));
}

module.exports = { HANDS, INTO };
if (require.main === module) {
  const all = require('./templates.js').list(), asked = process.argv.slice(2);
  fs.mkdirSync(INTO, { recursive: true });
  let bad = 0;
  for (const t of all.filter((x) => !asked.length || asked.includes(x.kind))) {
    try { photograph(t.kind, t.label); console.log('photos of ' + t.kind); } catch (e) { bad++; console.log(String(e.message || e)); }
  }
  process.exit(bad ? 1 : 0);
}
