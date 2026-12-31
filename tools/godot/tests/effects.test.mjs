// library effects: without the add-on it says how to get it; with it (when it was fetched once on this machine) it makes one, finds a mistake and draws it.
import assert from 'node:assert/strict';
import { cpSync, existsSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { folder, read } from './helper.mjs';
import { call } from '../lib/call.mjs';
import { load } from '../lib/registry.mjs';

const tools = await load();
const FILE = 'config_version=5\n\n[application]\n\nconfig/name="Vfx"\n\n[rendering]\n\nrenderer/rendering_method="gl_compatibility"\n';
const ask = (project, op, args = {}) => call(tools, 'library', { op, ...args }, { cwd: project });

// tools/fetch.gd keeps what it fetched here (the cache of the person, not the throw-away one of the tests)
const kept = join(process.platform === 'darwin' ? join(homedir(), 'Library', 'Caches') : join(homedir(), '.cache'), 'remi-tools', 'addons');
const addon = existsSync(kept) && readdirSync(kept).filter((f) => f.startsWith('maneki_vfx-')).map((f) => join(kept, f, 'addons')).find(existsSync);

test('without the add-on it says how to get it', async () => {
  const r = await ask(folder({ 'project.godot': FILE }), 'effects');
  assert.equal(r.code, 1);
  assert.match(r.text, /shelf_add name=maneki_vfx/);
});

test('with it: made, checked, broken, drawn', { skip: !addon && 'maneki_vfx was never fetched on this machine: godot --headless -s tools/studio.gd -- add maneki_vfx <a game>' }, async () => {
  const project = folder({ 'project.godot': FILE });
  cpSync(addon, join(project, 'addons'), { recursive: true });
  const good = async (...all) => { const r = await ask(project, ...all); assert.equal(r.code, 0, r.text); return r; };
  assert.match((await good('effects', { match: 'explosion 3d' })).text, /^combat\/explosion_3d {3}3d, [\d.]+ s, \d+ layers/);
  assert.match((await good('effect', { name: 'ice_hit', like: 'impact_3d', colors: { primary: '#7fd0ff' }, style: 'toon' })).text, /vfx\/ice_hit\.vfx\.json is new, like impact_3d/);
  const spec = JSON.parse(read(project, 'vfx/ice_hit.vfx.json'));
  assert.deepEqual([spec.name, spec.style, spec.palette.primary], ['ice_hit', 'toon', '#7fd0ff']);
  for (const [args, says] of [[{ name: 'ice_hit', like: 'impact_3d' }, /there already/], [{ name: 'b', like: 'impct_3d' }, /Did you mean "impact_3d"/], [{ name: 'b', like: 'impact_3d', colors: { gold: '#fff' } }, /"gold" is no colour/], [{ name: 'b', like: 'impact_3d', style: 'oil' }, /no style "oil"/]]) {
    const r = await ask(project, 'effect', args);
    assert.equal(r.code, 1, r.text);
    assert.match(r.text, says);
  }
  const drawn = await good('effect_look', { path: 'vfx/ice_hit.vfx.json' });
  assert.ok(statSync(drawn.pictures[0]).size > 50_000);
  writeFileSync(join(project, 'vfx/bad.vfx.json'), JSON.stringify({ ...spec, name: 'bad', duration: 'long' }));
  const bad = await ask(project, 'effect_look', { path: 'vfx/bad.vfx.json' });
  assert.equal(bad.code, 1);
  assert.match(bad.text, /can not be played, so[\s\S]*duration/);
});
