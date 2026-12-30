// node --test tools/godot/tests/alone.test.mjs      needs no Godot: which files come along, and that the page can not lose its parts
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { comes, kits, lossy } from '../../alone/alone.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url)), ARCADE = path.resolve(HERE, '../../../proof/arcade');
const about = JSON.parse(fs.readFileSync(path.join(ARCADE, 'games/tide_duel/game.json'), 'utf8'));

test('a kit brings what it needs', () => assert.deepEqual(kits(['net']).sort(), ['fight', 'net', 'test']));

test('only what the game names comes along', () => {
  const a = { places: ['village'], songs: ['menu'] };
  for (const f of ['kit/world/wld_place.gd', 'kit/world/places/village/sky.webp', 'kit/sound/songs/menu.wav', 'kit/sound/wav/ko.wav']) assert.ok(comes(f, a), f);
  for (const f of ['kit/world/places/tower/sky.webp', 'kit/sound/songs/town.wav', 'kit/sound/bands/x.res', 'kit/paint/cast/remi/paint.webp', 'kit/world/tests/test_a.gd', 'kit/paint/tools/a.gd']) assert.ok(!comes(f, a), f);
});

test('Tide Duel names everything its code asks for', () => {
  const dir = path.join(ARCADE, 'games/tide_duel/scripts'), code = fs.readdirSync(dir).filter((f) => f.endsWith('.gd')).map((f) => fs.readFileSync(path.join(dir, f), 'utf8')).join('\n');
  for (const m of code.matchAll(/res:\/\/kit\/world\/places\/([\w-]+)/g)) assert.ok(about.alone.places.includes(m[1]), m[1]);
  const songs = [...code.matchAll(/SndBox\.music\("(\w+)"/g)].map((m) => m[1]).concat([.../const SONGS.*\{(.*)\}/.exec(code)[1].matchAll(/: "(\w+)"/g)].map((m) => m[1]));
  assert.ok(songs.length >= 4); for (const s of songs) { assert.ok(about.alone.songs.includes(s), s); assert.ok(fs.existsSync(path.join(ARCADE, `kit/sound/songs/${s}.wav`)), s); }
  assert.ok(!/\bLauncher\b/.test(code), 'the game does not lean on the arcade');
});

test('a painted picture is packed smaller', () => assert.equal(lossy('compress/mode=0\ncompress/lossy_quality=0.7\n'), 'compress/mode=1\ncompress/lossy_quality=0.9\n'));

test('the page has its blanks', () => { const p = fs.readFileSync(path.join(HERE, '../../alone/page.html'), 'utf8'); for (const b of ['{{title}}', '{{line}}', '/*sizes*/{}']) assert.ok(p.includes(b), b); assert.ok(!/https?:\/\//.test(p), 'nothing is fetched from elsewhere'); });
