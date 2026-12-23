// What is wrong with a skill: its form, its size, and every name in it that is not in this tree. Used by make-skills.js and skills.test.js.
//   const known = await world();   faultsOf(skill, known)   one skill, a list of sentences
//   faultsOfAll(skills)            all of them together
// Read are the calls in `...` and in ``` blocks. A blank like <name> stands for what the reader fills in and is not looked up.
const fs = require('fs'), path = require('path');
const { pathToFileURL } = require('url');
const { ROOT, skills } = require('./make-skills.js');

const LIMITS = { description: 220, descriptions: 3600, body: 4000, sections: 4 };
const PARTS = ['Do this', 'Good looks like', 'Traps', 'Read more'];
const HOMES = ['', 'proof/arcade', 'shelf', ...fs.readdirSync(path.join(ROOT, 'starters'), { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => `starters/${e.name}`)];
const MADE = /^(shots|look_film|build)\//;                 // what the commands write
const CODE = /\.(gd|mjs|py|json|cfg|godot|gdshader|gdshaderinc|sh|tscn|tres|txt)$/;
const FILE = /\.(gd|mjs|js|py|json|cfg|godot|gdshader|sh|tscn|tres|res|txt|md|png|wav|mp4|zip|glb|html)$/;
// Names of the engine that no code of ours uses. Look each one up (`docs class`, `docs member`) before you write it here.
const ENGINE = [];

function walk(folder, found) {
  for (const e of fs.readdirSync(folder, { withFileTypes: true })) {
    if (['.godot', '.git', '__pycache__', 'node_modules'].includes(e.name)) continue;
    const file = path.join(folder, e.name);
    if (e.isDirectory()) walk(file, found); else found.push(file);
  }
  return found;
}

/** The skills that AGENTS.md sends to: the cells of every column "Skill". */
function namedInAgents(text = fs.readFileSync(path.join(ROOT, 'AGENTS.md'), 'utf8')) {
  const said = new Set();
  let column = -1;
  for (const line of text.split('\n')) {
    const cells = line.startsWith('|') ? line.split('|').slice(1, -1).map((c) => c.trim()) : [];
    if (!cells.length) column = -1;
    else if (cells.includes('Skill')) column = cells.indexOf('Skill');
    else if (column >= 0 && !/^-+$/.test(cells[column])) for (const name of cells[column].split(/,\s*/).filter(Boolean)) said.add(name);
  }
  return [...said];
}

/** Everything a skill may name, read once. */
async function world() {
  const load = (file) => import(pathToFileURL(path.join(ROOT, 'tools/godot/lib', file)).href);
  const [registry, typed, args, handbook] = await Promise.all(['registry.mjs', 'typed.mjs', 'args.mjs', 'handbook.mjs'].map(load));
  const files = ['proof', 'starters', 'shelf', 'tools'].flatMap((d) => walk(path.join(ROOT, d), []));
  const words = new Set(ENGINE), classes = new Map(), pages = new Map();
  for (const file of files.filter((f) => CODE.test(f))) {
    const text = fs.readFileSync(file, 'utf8');
    for (const word of text.match(/[A-Za-z_]\w*/g) ?? []) words.add(word);
    const own = text.match(/^class_name (\w+)/m);
    if (own) classes.set(own[1], { text, parent: text.match(/^(?:class_name \w+ )?extends (\w+)/m)?.[1] });
    pages.set(path.relative(ROOT, file).replaceAll('\\', '/'), text);
  }
  const studio = pages.get('tools/studio.gd');
  return {
    tools: await registry.load(), parse: typed.parse, understand: args.understand,
    sections: (what) => handbook.wanted(handbook.chapters(ROOT), what),
    words, classes, pages, fileNames: new Set(files.map((f) => path.basename(f))), chapters: fs.readdirSync(ROOT).filter((f) => /^\d\d-.*\.md$/.test(f)).map((f) => fs.readFileSync(path.join(ROOT, f), 'utf8')).join('\n'), text: [...pages.values()].join('\n'),
    skills: new Set([...skills().map((s) => s.name), ...namedInAgents()]),
    kinds: HOMES.filter((h) => h.startsWith('starters/')).map((h) => h.slice(9)),
    shelf: JSON.parse(pages.get('shelf/shelf.json')).items.map((i) => i.name),
    commands: [...studio.matchAll(/^\t\t((?:"\w+"(?:, )?)+)(?: when [^:]*)?: code = /gm)].flatMap((m) => m[1].match(/\w+/g)),
    hero: pages.get('tools/pictures/hero.py'),
  };
}

/** The words of a typed line, quotes taken off as a shell does. */
const typedWords = (line) => (line.match(/(?:[^\s"']+|"[^"]*"|'[^']*')+/g) ?? []).map((w) => w.replace(/"([^"]*)"|'([^']*)'/g, (_, a, b) => a ?? b));

const there = (way) => HOMES.some((home) => {
  const full = path.join(ROOT, home, way);
  if (fs.existsSync(full)) return true;                    // "art/hero" may mean art/hero.png and art/hero.json
  return fs.existsSync(path.dirname(full)) && fs.readdirSync(path.dirname(full)).some((f) => f.startsWith(`${path.basename(full)}.`));
});

function pathFault(way, known) {
  let plain = way.replace(/^res:\/\//, '').replace(/^\.\//, '').replace(/\/$/, '');
  if (MADE.test(`${plain}/`) || /^(user:|https?:|\.\.)/.test(plain)) return '';
  const own = plain.split('/').findIndex((p) => /[<*]/.test(p));
  if (own === 0) return '';
  if (own > 0) plain = plain.split('/').slice(0, own).join('/');
  if (plain.includes('/') || own > 0) return there(plain) || (own > 0 && known.text.includes(`${plain}/`)) ? '' : `there is no ${way}`;
  return [known.text, known.chapters].some((t) => t.includes(plain)) || known.fileNames.has(plain) || there(plain) ? '' : `there is no file ${way}`;
}

/** `tool op key=value`, as sent (op=start) or typed (start). `look move` alone, in a sentence, only names the op. */
function callFaults(words, known, inShell) {
  try {
    const { toolName, given } = known.parse(known.tools, words);
    const tool = known.tools.get(toolName);
    if (toolName === 'list' && words.length === 1) return [];
    if (!tool) return [`there is no tool ${toolName}: ${words.join(' ')}`];
    const { op, project, ...rest } = given;
    if (tool.ops && !tool.ops[op]) return [`the tool ${toolName} has no op ${op ?? '(none said)'}: ${words.join(' ')}`];
    if (tool.ops && !inShell && words.length === 2) return [];
    known.understand((tool.ops ? tool.ops[op] : tool).args ?? {}, tool.ops ? rest : { ...rest, ...(op ? { op } : {}) });
    return toolName === 'handbook' && op === 'read' ? sectionFaults(rest.what, known).faults : [];
  } catch (error) { return [`${words.join(' ')}: ${error.message}`]; }
}

function sectionFaults(what, known) {
  const { found, lists, problems } = known.sections(what);
  const faults = problems.map((p) => p.split('\n')[0].replace(/ Its parts:$/, ''));
  if (problems.length) faults.push(`gone or never there: ${what}`);
  if (lists.length || found.some((f) => !f.section)) faults.push(`${what}: a whole chapter is never the answer, name a section`);
  return { faults, names: found.map((f) => `${f.chapter.no} ${f.section?.label === '-' ? f.section.title : f.section?.label}`) };
}

function godotFaults(words, known) {
  const at = words.indexOf('-s'), out = [];
  if (at < 0) return out;
  const script = words[at + 1] ?? '', said = words.includes('--') ? words.slice(words.indexOf('--') + 1) : [];
  if (/tools\/studio\.gd$/.test(script)) {
    if (!known.commands.includes(said[0])) return [`tools/studio.gd has no command ${said[0] ?? '(none said)'}`];
    if (said[0] === 'new' && !/^</.test(said[1]) && !known.kinds.includes(said[1])) out.push(`there is no kind of game ${said[1]}`);
    if (said[0] === 'add' && !/^</.test(said[1]) && !known.shelf.includes(said[1])) out.push(`there is no ${said[1]} on the shelf`);
    return out;
  }
  const home = HOMES.find((h) => known.pages.has(path.posix.join(h, script)));
  if (home === undefined) return out;                      // the path itself is looked up with all others
  const text = known.pages.get(path.posix.join(home, script));
  for (const word of said) {
    const key = word.match(/^([a-z_]+)=/)?.[1];
    if (key && !new RegExp(`["']${key}["']|\\b(?:o|options|words)\\.${key}\\b|\\b${key}=`).test(text)) out.push(`${script} knows no ${key}=`);
  }
  return out;
}

function heroFaults(words, known) {
  const [command, ...rest] = words.slice(words.findIndex((w) => /hero\.py$/.test(w)) + 1);
  const out = new RegExp(`(?<!add_argument)\\("${command}"[,)]`).test(known.hero) ? [] : [`tools/pictures/hero.py has no command ${command}`];
  for (const word of rest) if (/^--\w/.test(word) && !known.hero.includes(`"${word.split('=')[0]}"`)) out.push(`tools/pictures/hero.py has no option ${word}`);
  return out;
}

/** Is this member written in the class, or in one it extends? What the engine gives to all of them (`new`, `position`) is a word we use but define nowhere. */
function inClass(known, name, member) {
  for (let c = known.classes.get(name); c; c = known.classes.get(c.parent)) if (new RegExp(`\\b${member}\\b`).test(c.text)) return true;
  return known.words.has(member) && !new RegExp(`\\b(?:func|var|const|signal|enum|class) ${member}\\b`).test(known.text);
}

/** Paths, file names, classes, functions and keys in one piece of code. */
function nameFaults(code, known) {
  const out = [];
  let rest = code.replace(/(?:res:\/\/|user:\/\/|https?:\/\/|(?:\.\.?\/)+)?[\w.*-]*(?:<[^>]*>[\w.*-]*)*(?:\/(?:<[^>]*>|[\w.*-])+)+\/?|[\w-]+\.[a-z]\w+\b/g, (way) => {
    if (!way.includes('/') && !FILE.test(way)) return way;
    if (/^[\d./]+$/.test(way)) return ' ';
    const fault = pathFault(way, known);
    if (fault) out.push(fault);
    return ' ';
  }).replace(/<[^>]*>/g, ' ');
  rest = rest.replace(/\b([A-Z]\w+)\.([a-zA-Z_]\w*)/g, (all, name, member) => {
    if (!known.classes.has(name)) return all;
    if (!inClass(known, name, member)) out.push(`${name} has no ${member}`);
    return ' ';
  });
  for (const [, dot, word, call] of rest.matchAll(/(\.)?(?<![\w-])([A-Za-z_]\w*)(\()?/g)) {
    const isName = dot || call || word.includes('_') || /^[A-Z][a-z0-9]+[A-Z]/.test(word) || /^[A-Z]{2,}[a-z]/.test(word);
    if (isName && !known.words.has(word)) out.push(`no code here knows ${word}`);
  }
  return out;
}

/** Everything that is code in a page: [{ line, block }]; a block line loses its remark after two spaces and #. */
function codeOf(body) {
  const out = [];
  const bare = body.replace(/^ *```\w*\n([\s\S]*?)^ *```$/gm, (_, block) => { for (const l of block.split('\n')) if (l.trim()) out.push({ line: l.replace(/\s{2,}#.*$/, '').trim(), block: true }); return ''; });
  for (const [, line] of bare.matchAll(/`([^`\n]+)`/g)) out.push({ line: line.trim() });
  return { code: out, bare };
}

function codeFaults(line, known) {
  const words = typedWords(line);
  const at = words.findIndex((w) => /^tools\/godot\/cli\.mjs$/.test(w));
  if (at >= 0) return words[at + 1] === undefined || /^</.test(words[at + 1]) ? [] : [...callFaults(words.slice(at + 1), known, true), ...nameFaults(words.slice(at + 2).join(' '), known)];
  if (known.tools.has(words[0]) && (/^op=/.test(words[1]) || known.tools.get(words[0]).ops?.[words[1]] || words.slice(1).some((w) => /^\w+=/.test(w)))) return [...callFaults(words, known), ...nameFaults(words.slice(1).join(' '), known)];
  if (/^op=/.test(words[1] ?? '')) return [`there is no tool ${words[0]}: ${line}`];
  if (/^[a-z0-9]+(-[a-z0-9]+)+$/.test(line)) return known.skills.has(line) || known.kinds.includes(line) ? [] : [`there is no skill and no kind of game ${line}`];
  const out = nameFaults(line, known);
  if (words.some((w) => /^(godot|\S*\/godot)$/.test(w))) out.push(...godotFaults(words, known));
  if (words.some((w) => /hero\.py$/.test(w)) && words.length > 2) out.push(...heroFaults(words, known));
  return out;
}

const items = (part, mark) => (part.match(mark) ?? []).length;

function faultsOf(skill, known) {
  const { name, said, description, body, keys } = skill, out = [];
  if (said !== name) out.push(`name: must be its folder, ${name}, not ${said}`);
  if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(name) || name.length > 64) out.push('name: only a-z, 0-9 and - between them');
  if (keys.join() !== 'name,description') out.push(`the front matter has only name and description, not ${keys.join(', ')}`);
  if (description.length > LIMITS.description) out.push(`description: ${description.length} characters, at most ${LIMITS.description}`);
  if (!/\bUse when\b/.test(description)) out.push('description: it says what the skill makes, and then "Use when ..." in words people type');
  if (/: | #|^["'&*!|>%@`[{-]/.test(description)) out.push('description: ": ", " #" or a sign at its start breaks YAML in some apps; use other words');
  if (/[<>]/.test(description)) out.push('description: no < and >, some apps show them wrong');
  if (body.length > LIMITS.body) out.push(`body: ${body.length} characters, at most ${LIMITS.body}`);
  if (/[\u2013\u2014]/.test(description + body)) out.push('a long dash: write a comma, a colon or two sentences');
  if (/[\u{1F000}-\u{1FFFF}\u2705\u274C]/u.test(description + body)) out.push('no pictograms');
  if (items(body, /^ *```/gm) % 2) out.push('a ``` that never ends');

  const { code, bare } = codeOf(body);
  const heads = [...bare.matchAll(/^## (.+)$/gm)].map((m) => m[1].trim());
  if (heads.join() !== PARTS.join()) out.push(`its parts: ${PARTS.join(', ')}, in this order; here: ${heads.join(', ')}`);
  const part = Object.fromEntries(bare.split(/^## /m).slice(1).map((p) => [p.split('\n')[0].trim(), p.slice(p.indexOf('\n') + 1)]));
  const top = bare.split(/^## /m)[0].trim().split('\n').filter((l) => l.trim());
  if (!/^# /.test(top[0] ?? '') || !top[1]) out.push('it begins with "# Title" and then the result in one line');
  if (part['Do this'] !== undefined && items(part['Do this'], /^\d+\. /gm) < 3) out.push('Do this: numbered steps, at least 3');
  const facts = items(part['Good looks like'] ?? '', /^- /gm);
  if (part['Good looks like'] !== undefined && (facts < 3 || facts > 6)) out.push(`Good looks like: 3 to 6 facts, not ${facts}`);
  if (part['Good looks like'] !== undefined && !/\d/.test(part['Good looks like'])) out.push('Good looks like: at least one fact has a number');
  if (part.Traps !== undefined && !items(part.Traps, /^- /gm)) out.push('Traps: a list, - in front of each');

  const reads = [...(part['Read more'] ?? '').matchAll(/`handbook read ("[^"]+")`/g)].map((m) => m[1].slice(1, -1));
  const count = new Set(reads.flatMap((what) => sectionFaults(what, known).names)).size;        // 01 has each section twice, empty and filled in
  if (part['Read more'] !== undefined && (!reads.length || count > LIMITS.sections)) out.push(`Read more: at most 4 sections, each as \`handbook read "36 §2"\`; here ${count}`);
  for (const [ref] of bare.matchAll(/\b\d\d (?:§\d+[a-z]?(?:-\d+)?|(?:part|step|recipe|genre|style) [A-Z\d]+|A\d+)\b/g)) out.push(...sectionFaults(ref, known).faults);
  for (const { line } of code) out.push(...codeFaults(line, known));
  if (code.some(({ line }) => known.tools.has(typedWords(line)[0]) && line.includes(' ')) && !code.some(({ line }) => line.includes('node tools/godot/cli.mjs'))) out.push('it uses the tools: show once how they are called in a shell, node tools/godot/cli.mjs <tool> <op>');
  return [...new Set(out)];
}

const SMALL = new Set('a an and are as at be by for from have in into is it its of on one or say says so somebody that the their them this to use wants what when with you your'.split(' '));
const subject = (text) => new Set(text.toLowerCase().match(/[a-z0-9]+/g).filter((w) => !SMALL.has(w)));

function faultsOfAll(all) {
  const out = [];
  const sum = all.reduce((n, s) => n + s.description.length, 0);
  if (sum > LIMITS.descriptions) out.push(`the descriptions together have ${sum} characters, at most ${LIMITS.descriptions}: they lie in the memory of the agent all the time`);
  all.forEach((a, i) => all.slice(i + 1).forEach((b) => {
    const [x, y] = [subject(a.description), subject(b.description)];
    const both = [...x].filter((w) => y.has(w));
    if (both.length >= Math.min(x.size, y.size) / 2) out.push(`${a.name} and ${b.name} have the same job, by their descriptions: ${both.join(', ')}`);
  }));
  return out;
}

module.exports = { LIMITS, world, faultsOf, faultsOfAll, namedInAgents };
