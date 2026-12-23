// What the studio gives: a new game from a starter, the check of everything, its kits, and the shelf with art and add-ons of others.
import { existsSync, readFileSync, readdirSync, realpathSync, rmSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { store } from '../lib/files.mjs';
import { blank, program, wasImported } from '../lib/godot.mjs';
import { copyIn, hash, kitsOf, KITS, withNeeds } from '../lib/kits.mjs';
import { FROM, Misread, Refusal, meant } from '../lib/words.mjs';

const json = (path) => JSON.parse(readFileSync(path, 'utf8'));
const facts = (project) => (existsSync(join(project, 'studio.json')) ? json(join(project, 'studio.json')) : { kits: {}, slow: [] });

function starters(studio) {
  const home = join(studio, 'starters');
  return Object.fromEntries(readdirSync(home).filter((k) => existsSync(join(home, k, 'starter.json'))).map((k) => [k, json(join(home, k, 'starter.json'))]));
}

const kinds = (ctx) => Object.entries(starters(ctx.studio)).map(([kind, s]) => `${kind}: ${s.says}`).join('\n');

/** tools/studio.gd does the work, here as in a shell; its lines are the answer. */
async function command(ctx, script, words, project) {
  const said = await ctx.godot(['-s', script, '--', ...words], {
    project: blank(), limit: 1_500_000,
    onText: (text) => { const last = /^(?:ok|RED) +(.*)$/m.exec(text); if (last) ctx.progress(last[1]); },
  });
  const text = said.out.split(/\r?\n/).filter((line) => !/^Godot Engine v/.test(line)).join('\n').trim();
  const own = said.errors.filter((e) => /(studio|shelf|addon)\.gd$/.test(e.file));
  if (said.late) return { text: `${text}\nStopped: it took longer than 25 minutes.`, red: true };
  if (project && existsSync(join(project, '.godot'))) wasImported(realpathSync.native(project));
  return { text: [text, ...own.map((e) => `${e.file}:${e.line} ${e.text}`)].join('\n'), red: said.code !== 0 || own.length > 0 };
}

async function make(ctx, { kind, folder, title = '' }) {
  const all = Object.keys(starters(ctx.studio));
  if (!all.includes(kind)) throw new Misread(`There is no kind "${kind}".${meant(kind, all)} There is: ${all.join(', ')}.`);
  ctx.progress('making the game and running its tests');
  const home = resolve(ctx.cwd, folder);
  return command(ctx, join(ctx.studio, 'tools', 'studio.gd'), ['new', kind, home, title], home);
}

function check(ctx, { words = '' }) {
  const own = join(ctx.project, 'tools', 'studio.gd');
  return command(ctx, existsSync(own) ? own : join(ctx.studio, 'tools', 'studio.gd'), ['check', ctx.project, ...words.split(/[\s,]+/).filter(Boolean)], ctx.project);
}

/** tools/ready.gd looks at everything with Godot; when that is what is missing, only this can say so. */
async function ready(ctx) {
  try { program(); } catch (error) { return { text: `MISSING  ${error.message} Nothing works without it, so nothing else was looked at.\nok       Node ${process.versions.node}\nREADY: NO`, red: true }; }
  const own = ctx.maybe && join(ctx.maybe, 'tools', 'studio.gd');
  return command(ctx, own && existsSync(join(ctx.maybe, 'tools', 'ready.gd')) ? own : join(ctx.studio, 'tools', 'studio.gd'), ['ready']);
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

/** tools/shelf.gd finds and copies, for the shell and for us; the picture of what it shows comes along when that is one thing, or two. */
async function onShelf(ctx, words, project = '') {
  const said = await command(ctx, join(ctx.studio, 'tools', 'studio.gd'), words, project);
  const pictures = [...new Set([...said.text.matchAll(/^ *See it: (.+)$/gm)].map((m) => m[1]))];
  const text = said.text.replace(/^shelf <name> shows.*$/m, 'op=shelf words=<name> shows how to use one, op=shelf_add item=<name> puts it into the game.');
  return { ...said, text, pictures: pictures.length < 3 ? pictures.filter((p) => existsSync(p)) : [] };
}

const shelf = (ctx, { words = '' }) => onShelf(ctx, ['shelf', ...words.split(/[\s,]+/).filter(Boolean)]);

function shelfAdd(ctx, { item }) {
  for (const way of ['art/shelf', 'addons']) ctx.toWrite(way);                  // not through a link out of the game
  return onShelf(ctx, ['add', item, ctx.project], ctx.project);
}

const WHICH = { type: 'string', says: 'its name', required: true };

export default {
  name: 'studio',
  says: 'Makes a small game that already plays, checks a whole game, adds our kits and free art of others. The first step of a new game and the last of every change.',
  ops: {
    kinds: { says: 'Kinds of game that `new` can start.', args: {}, example: {}, reads: true, run: kinds },
    new: {
      says: 'Makes a new game in an empty folder and tests it. About 15 to 60 seconds.',
      args: { kind: { type: 'string', says: 'one of kinds', required: true }, folder: { type: 'string', says: 'a new folder, seen from where you are', required: true }, title: { type: 'string', says: 'name of the game' } },
      example: { kind: 'side-action', folder: '../my-game', title: 'My Game' }, runs: true, run: make,
    },
    check: {
      says: 'Imports, reads all code and scenes, runs all tests, compares the kits. Before every pull request.',
      args: { words: { type: 'string', says: 'only tests with one of these words in their path' } },
      example: { words: 'rules' }, runs: true, narrow: 'Say words= for fewer tests.', run: check,
    },
    ready: { says: 'Is all here: Godot, pictures, Node, Python, ffmpeg, export templates; what is missing and what for.', args: {}, example: {}, reads: true, run: ready },
    kits: { says: 'Our tested building blocks, what they need, and which ones this game has.', args: {}, example: {}, reads: true, run: kits },
    kit_add: { says: 'Copies a kit into kit/, with the ones it needs.', args: { kit: WHICH }, example: { kit: 'look' }, run: kitAdd },
    shelf: {
      says: 'Free art and add-ons, checked: bodies, moves, props, shaders, lights, sounds, letters, code. A name shows how to use one, and its picture.',
      args: { words: { type: 'string', says: 'what it is about, or the name of one' }, from: FROM }, example: { words: 'water' }, reads: true, run: shelf,
    },
    shelf_add: { says: 'Copies one into the game, thanks its maker in CREDITS.md, keeps its licence, and shows the lines to use it.', args: { item: WHICH }, example: { item: 'water_2d' }, runs: true, run: shelfAdd },
  },
};
