// Effects from words: the agent writes one as text, looks at it frame by frame, mends it. They are played by the add-on maneki-vfx (MIT, from the shelf).
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { store, walk } from './files.mjs';
import { pictureFile } from './live_start.mjs';
import { toRead } from './paths.mjs';
import { FROM, Misread, Refusal, count, meant } from './words.mjs';

const HOME = 'addons/maneki_vfx';
const NAME = /^[a-z][a-z0-9_]*$/;

function home(ctx) {
  if (!existsSync(join(ctx.project, HOME, 'maneki_vfx.gd'))) throw new Refusal('The game has no maneki_vfx yet, which plays the effects. Get it once: studio op=shelf_add name=maneki_vfx (needs the net; MIT, by Pluh Inc.).');
  return join(ctx.project, HOME);
}

/** The ready ones: name -> { path, spec }. */
function ready(ctx) {
  const root = join(home(ctx), 'examples');
  return new Map(walk(root).filter((f) => f.endsWith('.vfx.json')).map((f) => [f.slice(0, -9), JSON.parse(readFileSync(join(root, f), 'utf8'))]));
}

const styles = (ctx) => readdirSync(join(home(ctx), 'styles')).filter((f) => f.endsWith('.json')).map((f) => f.slice(0, -5));
const words = (s) => `${s.space}, ${s.duration} s, ${count(s.layers?.length ?? 0, 'layer')}: ${(s.layers ?? []).map((l) => l.role ?? l.type).filter((r, i, all) => all.indexOf(r) === i).join(' ')}`;

function kinds(ctx, { match = '' }) {
  const all = [...ready(ctx)].filter(([name, s]) => match.toLowerCase().split(/\s+/).every((w) => name.includes(w) || s.space === w));
  if (!all.length) throw new Refusal(`No ready effect has "${match}" in its name.${meant(match, [...ready(ctx).keys()])}`);
  return `${all.map(([name, s]) => `${name}   ${words(s)}`).join('\n')}\n\nStyles: ${styles(ctx).join(', ')}\nBegin from the nearest: library op=effect name=<yours> like=<one of these>`;
}

function make(ctx, { name, like, colors = {}, style }) {
  if (!NAME.test(name)) throw new Misread('name is small letters, digits and _, like "ice_wall".');
  const all = ready(ctx);
  const key = all.has(like) ? like : [...all.keys()].find((k) => k.split('/').at(-1) === like);
  if (!key) throw new Refusal(`There is no ready effect "${like}".${meant(like, [...all.keys()])} All of them: library op=effects.`);
  if (style && !styles(ctx).includes(style)) throw new Refusal(`There is no style "${style}". There is: ${styles(ctx).join(', ')}.`);
  const path = `vfx/${name}.vfx.json`;
  const full = ctx.toWrite(path);
  if (existsSync(full)) throw new Refusal(`${path} is there already. Take another name, or change that file.`);
  const spec = { ...structuredClone(all.get(key)), name, ...(style ? { style } : {}) };
  const wrong = Object.keys(colors).filter((c) => !(c in (spec.palette ?? {})));
  if (wrong.length) throw new Refusal(`"${wrong[0]}" is no colour of this one. It has: ${Object.keys(spec.palette ?? {}).join(', ') || 'none'}.`);
  spec.palette = { ...spec.palette, ...colors };
  store(full, `${JSON.stringify(spec, null, 2)}\n`);
  return `${path} is new, like ${key} (${words(spec)}).\nIts colours: ${Object.entries(spec.palette).map(([k, v]) => `${k} ${v}`).join(', ')}\nNow LOOK: library op=effect_look path=${path}. Then change one thing in the file and look again.\nIn the game:\n${spec.space === '3d' ? '' : '(2D glows only with rendering/viewport/hdr_2d; look at the whole game before you keep that.)\n'}const Vfx = preload("res://${HOME}/maneki_vfx.gd")\nvar fx := Vfx.spawn("res://${path}", get_tree().current_scene, at)      # at: Vector${spec.space === '3d' ? 3 : 2}\nfx.hit_stop.connect(...)  fx.shake.connect(...)      your own freeze and shake`;
}

const lines = (text) => text.split('\n').map((l) => /(?:^|: )((?:ERROR|WARNING|roles): .*)/.exec(l)?.[1].trimEnd()).filter((l) => l && !/V-Sync/.test(l));

/** The add-on's own test of a file. */
async function read(ctx, path) {
  home(ctx);
  const full = toRead([ctx.project], path);
  if (!full.endsWith('.vfx.json')) throw new Misread('An effect is a .vfx.json, like vfx/ice_wall.vfx.json.');
  await ctx.imported();
  const said = await ctx.godot(['--script', `res://${HOME}/tools/validate.gd`, '--', full], { limit: 60_000 });
  return { full, code: said.code, said: lines(said.text) };
}

async function look(ctx, { path, style, at }) {
  const { full, code, said } = await read(ctx, path);
  if (code !== 0) return { text: [`${path} can not be played, so there is no picture:`, ...said].join('\n'), red: true };
  if (style && !styles(ctx).includes(style)) throw new Refusal(`There is no style "${style}". There is: ${styles(ctx).join(', ')}.`);
  const file = pictureFile(ctx, '', 'effect');
  const more = [...(style ? ['--style', style] : []), ...(at === undefined ? [] : ['--frame', String(at), '--size', '960x540'])];
  const drawn = await ctx.godot([`res://${HOME}/tools/render.tscn`, '--', '--spec', full, '--out', file, ...more], { screen: true, limit: 180_000 });
  if (!existsSync(file)) return { text: `No picture came.\n${lines(drawn.text).join('\n') || drawn.text.slice(-600)}`, red: true };
  return { text: [at === undefined ? 'Rows: the whole effect from the front, then from above; the last row is every single frame round the hit, 1/60 s each.' : `The moment at ${at} s.`, ...said, 'Judge: does ONE shape lead? Is the hit there in 1 to 3 frames, held, then gone faster than you think? Is the middle the brightest and the smallest? Mend the worst thing, look again; four rounds are enough.'].join('\n'), pictures: [file] };
}

const STYLE = { type: 'string', says: 'an effect: one of the twelve styles, op=effects has their names' };

/** They belong to the tool library. */
export const ops = {
  effects: { says: 'Ready effects to begin from, and the styles. Needs the add-on maneki_vfx (studio op=shelf_add).', args: { match: { type: 'string', says: 'words in the name, "2d" or "3d"' }, from: FROM }, example: { match: 'explosion 3d' }, reads: true, run: kinds },
  effect: {
    says: 'A new effect like a ready one, with its own colours. Then change the file and look.',
    more: 'The file is layers on a line of time. role says what a layer is (core glow sparks smoke debris flash ground light): one core leads. start, life and duration are seconds; the times in a curve go from 0 to 1 of the layer\'s life. 3D is metres, 2D pixels. Colours: write names of the palette, "$core", never numbers. All fields: addons/maneki_vfx/catalog.',
    args: { name: { type: 'string', says: 'small letters, digits, _', required: true }, like: { type: 'string', says: 'a name of op=effects', required: true }, colors: { type: 'object', says: 'of its palette: {"core": "#ffffff", "primary": "#7fd0ff"}' }, style: STYLE },
    example: { name: 'ice_hit', like: 'impact_3d', colors: { primary: '#7fd0ff', secondary: '#2f6fd0' } }, run: make,
  },
  effect_look: { says: 'Can it be played, what is weak in it, and a sheet of its moments; or one moment large.', args: { path: { type: 'string', says: 'the .vfx.json', required: true }, style: STYLE, at: { type: 'number', says: 'only this second, large', min: 0 } }, example: { path: 'vfx/ice_hit.vfx.json' }, runs: true, run: look },
};
