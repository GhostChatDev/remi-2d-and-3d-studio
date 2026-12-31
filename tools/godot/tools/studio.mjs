// What the studio gives: a new game from a starter, the check of everything, its kits and the shelf with outside add-ons.
import { existsSync, readFileSync, readdirSync, realpathSync, rmSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { store } from '../lib/files.mjs';
import { blank, wasImported } from '../lib/godot.mjs';
import { pictureFile } from '../lib/live_start.mjs';
import { copyIn, hash, kitsOf, KITS, withNeeds } from '../lib/kits.mjs';
import { drawn, lands } from '../lib/wish.mjs';
import { Misread, Refusal, count, meant } from '../lib/words.mjs';

const json = (path) => JSON.parse(readFileSync(path, 'utf8'));
const facts = (project) => (existsSync(join(project, 'studio.json')) ? json(join(project, 'studio.json')) : { kits: {}, slow: [] });

function starters(studio) {
  const home = join(studio, 'starters');
  return Object.fromEntries(readdirSync(home).filter((k) => existsSync(join(home, k, 'starter.json'))).map((k) => [k, json(join(home, k, 'starter.json'))]));
}

const kinds = (ctx) => Object.entries(starters(ctx.studio)).map(([kind, s]) => `${kind}: ${s.says}`).join('\n');

/** tools/studio.gd does the work, here as in a shell; its lines are the answer. */
async function command(ctx, script, words, project, from = blank()) {
  const said = await ctx.godot(['-s', script, '--', ...words], {
    project: from, limit: 1_500_000,
    onText: (text) => { const last = /^(?:ok|RED) +(.*)$/m.exec(text); if (last) ctx.progress(last[1]); },
  });
  const text = said.out.split(/\r?\n/).filter((line) => !/^Godot Engine v/.test(line)).join('\n').trim();
  const own = said.errors.filter((e) => e.file.endsWith('studio.gd'));
  if (said.late) return { text: `${text}\nStopped: it took longer than 25 minutes.`, red: true };
  if (project && existsSync(join(project, '.godot'))) wasImported(realpathSync.native(project));
  return { text: [text, ...own.map((e) => `${e.file}:${e.line} ${e.text}`)].join('\n'), red: said.code !== 0 || own.length > 0 };
}

async function make(ctx, { kind, folder, title = '', kits: more = [] }) {
  const all = Object.keys(starters(ctx.studio));
  if (!all.includes(kind)) throw new Misread(`There is no kind "${kind}".${meant(kind, all)} There is: ${all.join(', ')}.`);
  ctx.progress('making the game');
  const home = resolve(ctx.cwd, folder);
  return command(ctx, join(ctx.studio, 'tools', 'studio.gd'), ['new', kind, home, title, ...(more.length ? [`kits=${more.join(',')}`] : [])], home);
}

function check(ctx, { words = '' }) {
  const own = join(ctx.project, 'tools', 'studio.gd');
  return command(ctx, existsSync(own) ? own : join(ctx.studio, 'tools', 'studio.gd'), ['check', ctx.project, ...words.split(/[\s,]+/).filter(Boolean)], ctx.project);
}

/** `foe` and `hero` of tools/studio.gd work on the game they run in. */
function add(ctx, { what, name, like }) {
  const own = join(ctx.project, 'tools', 'studio.gd');
  if (!existsSync(join(ctx.project, 'game', 'cast.gd'))) throw new Refusal('This game has no game/cast.gd. It works in a new side-action game.');
  return command(ctx, own, [what, name, ...(like ? [like] : [])], ctx.project, ctx.project);
}

const list = (rows) => `[\n${rows.map((r) => `\t\t\t"${r}",`).join('\n')}\n\t\t]`;
const INTO = 'const ISLES: Dictionary = {\n', PLAYED = /static var ISLE: String = "\w*"/;

/** A sentence becomes a land of an adventure game. Which way it takes is thrown with dice and then walked: only what can be reached is shown. */
async function land(ctx, { wish, name, pick = 1 }) {
  const file = join(ctx.project, 'game', 'data.gd'), text = existsSync(file) ? readFileSync(file, 'utf8') : '';
  if (!text.includes(INTO) || !PLAYED.test(text) || !existsSync(join(ctx.project, 'tools', 'land.gd'))) throw new Refusal('This game has no lands like that. It works in a new adventure game: studio op=new kind=adventure.');
  if (!/^[a-z][a-z0-9_]*$/.test(name)) throw new Misread('name is small letters, digits and _, like "white_peak".');
  if (new RegExp(`^\\t"${name}": \\{`, 'm').test(text)) throw new Refusal(`There is a land "${name}" already in game/data.gd. Take another name.`);
  const three = lands(wish), one = three[pick - 1];
  if (!one) throw new Refusal(three.length ? `There are ${three.length} for these words, not ${pick}.` : 'No land for these words could be walked to its end. Say it in other words.');
  const colours = Object.entries(one.tones).map(([k, v]) => `"${k}": Color("${v}")`).join(', ');
  const entry = `\t"${name}": {"says": "${one.says}", "sky": "${one.sky}",${colours ? ` "tones": {${colours}},` : ''}\n\t\t"land": ${list(one.land)},\n\t\t"things": ${list(one.things)}},\n`;
  store(file, text.replace(INTO, () => INTO + entry).replace(PLAYED, `static var ISLE: String = "${name}"`));
  const tell = (l) => `${count(l.facts.squares, 'step')} of 2 m on foot, ${l.facts.around.toFixed(1)} times as far as a bird; ${l.facts.climb} up; ${count(l.facts.gaps, 'jump')} over water; ${count(l.facts.foes, 'foe')}; the light ${l.facts.seen ? 'is seen' : 'can NOT be seen'} from the beginning; chest ${l.facts.chest < 0 ? 'NOT on foot' : `after ${l.facts.chest}`}`;
  const picture = pictureFile(ctx, '', 'land');
  let shown = '';
  try {
    await ctx.imported();
    const said = await ctx.godot(['--resolution', '1280x720', '-s', 'res://tools/land.gd', '--', `isle=${name}`, `to=${picture}`], { project: ctx.project, screen: true, limit: 120_000 });
    if (!existsSync(picture)) shown = `\nNo picture came: ${said.text.slice(-300)}`;
  } catch (e) { shown = `\nNo picture: ${e.message}`; }
  return { text: [`"${name}" is in game/data.gd and is the one that is played (ISLE). Heard in your words: ${one.heard.join(', ') || 'nothing I know, so it is a land like any other'}.`, tell(one), drawn(one),
    ...three.map((l, i) => (l === one ? '' : `pick=${i + 1}: ${tell(l)}`)).filter(Boolean),
    `P hero, 1 2 3 the way, G the light, f foe, o coin, T tree, H house, L lantern, C chest, B barrel; the numbers else are heights. Change any sign by hand. Then let the test player walk it: test op=run words=play${shown}`].join('\n'), pictures: shown ? [] : [picture] };
}

function kits(ctx) {
  const there = ctx.maybe ? facts(ctx.maybe).kits : {};
  return Object.entries(kitsOf(ctx.studio)).map(([name, k]) => {
    const mine = there[name] ? `  [in this game${there[name].version === k.version ? '' : `: ${there[name].version}`}]` : '';
    return `${name} ${k.version}: ${k.says}${k.needs?.length ? ` Needs ${k.needs.join(', ')}.` : ''}${mine}`;
  }).join('\n');
}

function kitAdd(ctx, { kit }) {
  const all = kitsOf(ctx.studio), about = facts(ctx.project);
  if (!all[kit]) throw new Misread(`There is no kit "${kit}".${meant(kit, Object.keys(all))} There is: ${Object.keys(all).join(', ')}.`);
  const wanted = withNeeds(all, [kit]);
  const fresh = wanted.filter((k) => !about.kits?.[k]);
  const other = wanted.filter((k) => about.kits?.[k] && about.kits[k].version !== all[k].version).map((k) => `${k} stays at ${about.kits[k].version}; the studio has ${all[k].version}.`);
  if (!fresh.length) return [`${kit} is in this game already.`, ...other].join('\n');
  const homes = fresh.map((k) => ctx.toWrite(`kit/${k}`));
  const taken = homes.findIndex((home) => existsSync(home));
  if (taken >= 0) throw new Refusal(`kit/${fresh[taken]} is there, but studio.json does not know it. Take the folder away first, or keep it as your own.`);
  const done = [];
  try {
    about.kits ??= {};
    for (const [i, k] of fresh.entries()) {
      copyIn(join(ctx.studio, KITS, k), homes[i]);
      done.push(homes[i]);
      about.kits[k] = { version: all[k].version, sha256: hash(homes[i]) };
      about.slow = [...new Set([...(about.slow ?? []), ...(all[k].slow ?? [])])];
    }
    store(join(ctx.project, 'studio.json'), `${JSON.stringify(about, null, '\t')}\n`);
  } catch (error) {
    for (const home of done) rmSync(home, { recursive: true, force: true });
    throw error;
  }
  return [`In kit/ now: ${fresh.map((k) => `${k} ${all[k].version}`).join(', ')}. They stay unchanged; your own rules go into game/.`, ...other, `Not tried yet in this game: studio op=check words=kit/${kit}`].join('\n');
}

/** The shelf is tools/shelf.gd: the same words, the same licences, the same sums as in a shell. */
const shelf = (ctx, words, project = '') => command(ctx, join(ctx.studio, 'tools', 'studio.gd'), words, project);

const shelfList = (ctx, { words = '' }) => shelf(ctx, ['shelf', ...words.split(/[\s,]+/).filter(Boolean)]);

function shelfAdd(ctx, { item }) {
  ctx.progress(`adding ${item}`);
  return shelf(ctx, ['add', item, ctx.project], ctx.project);
}

const WHICH = { type: 'string', says: 'its name', required: true };

export default {
  name: 'studio',
  says: 'Makes a new game that plays, checks it, adds kits and foes.',
  ops: {
    kinds: { says: 'Kinds of game that `new` can start.', args: {}, example: {}, reads: true, run: kinds },
    new: {
      says: 'Makes a new game that can be played, in an empty folder or a repository with only README, licence, .gitignore. About 15 seconds; then op check.',
      args: { kind: { type: 'string', says: 'one of kinds', required: true }, folder: { type: 'string', says: 'a new folder, seen from where you are', required: true }, title: { type: 'string', says: 'name of the game' }, kits: { type: 'array', items: 'string', says: 'more kits than this kind has: pic,rig' } },
      example: { kind: 'side-action', folder: '../my-game', title: 'My Game' }, runs: true, run: make,
    },
    check: {
      says: 'Imports, reads all code and scenes, runs all tests, compares the kits. Before every pull request.',
      args: { words: { type: 'string', says: 'only tests with one of these words in their path' } },
      example: { words: 'rules' }, runs: true, narrow: 'Say words= for fewer tests.', run: check,
    },
    add: {
      says: 'One more foe or hero.',
      args: { what: { type: 'string', says: 'foe or hero', one_of: ['foe', 'hero'], required: true }, name: { type: 'string', says: 'the new one', required: true }, like: { type: 'string', says: 'foe: flyer, shooter; hero: a weapon' } },
      example: { what: 'foe', name: 'bat', like: 'flyer' }, runs: true, run: add,
    },
    land: {
      says: 'Adventure games: a land out of one sentence, with a way that was walked, foes, coins, light, and a picture.',
      more: 'It hears: snow, desert, forest; village; tower, mountain; islands, jumps; round, straight; night, evening; calm, few or many foes; small, large; a hidden chest. The same sentence gives the same three lands. It is a gray box to go on from: LOOK at the picture, then change signs in game/data.gd.',
      args: { wish: { type: 'string', says: 'the sentence, in English', required: true }, name: { type: 'string', says: 'of the land', required: true }, pick: { type: 'integer', says: 'the first if not said', min: 1, max: 3 } },
      example: { wish: 'a snowy village, a high tower one sees from the beginning, the way goes round, few foes', name: 'white_peak' }, runs: true, run: land,
    },
    kits: { says: 'Our tested building blocks, what they need, and which ones this game has.', args: {}, example: {}, reads: true, run: kits },
    kit_add: { says: 'Copies a kit into kit/, with the ones it needs.', args: { kit: WHICH }, example: { kit: 'look' }, run: kitAdd },
    shelf: {
      says: 'Tried things of other people: bodies, moves, shaders, pictures, add-ons. All their words must fit; one name shows how it is used.',
      args: { words: { type: 'string', says: 'water, or: body, or a name' } }, example: { words: 'behaviour trees' }, reads: true, narrow: 'Say words.', run: shelfList,
    },
    shelf_add: {
      says: 'Puts one into the game, with its licence, its thanks and its lines in project.godot. Some add-ons are fetched from their maker first.',
      args: { item: { type: 'string', says: 'its name on the shelf', required: true } }, example: { item: 'knight' }, runs: true, net: true, run: shelfAdd,
    },
  },
};
