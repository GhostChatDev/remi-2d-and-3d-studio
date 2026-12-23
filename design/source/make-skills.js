// The skills: one source, .agents/skills/<name>/SKILL.md. This copies them for the apps that look only into a folder of their own, and writes the list in
// .agents/skills/README.md, for people and for apps that know no skills.
// usage: node design/source/make-skills.js [name ...]      copies all, then says how full each one is and what is wrong with it (or only with these)
//        skills.test.js is red when a skill was changed and this was not run
const fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..', '..');
const SOURCE = '.agents/skills';
const COPIES = ['.claude/skills'];        // which app reads which folder, and where that is written: .agents/skills/README.md
const [BEGIN, END] = ['<!-- skills: made by design/source/make-skills.js -->', '<!-- end of skills -->'];

/** One skill from its text: { name (its folder), said (the name it says), description, body }. */
function parse(name, text) {
  const m = text.replace(/\r\n/g, '\n').match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/);
  if (!m) throw new Error(`${name}: no front matter. The file begins with a line ---, then name: and description:, then --- again`);
  const facts = Object.fromEntries(m[1].split('\n').map((line) => { const at = line.indexOf(':'); return [line.slice(0, at).trim(), line.slice(at + 1).trim()]; }));
  return { name, said: facts.name ?? '', description: facts.description ?? '', keys: Object.keys(facts), body: m[2] };
}

const foldersIn = (folder) => (fs.existsSync(folder) ? fs.readdirSync(folder, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name).sort() : []);

/** All files below a folder, as paths from there with /. */
function filesIn(folder, below = '') {
  if (!fs.existsSync(path.join(folder, below))) return [];
  return fs.readdirSync(path.join(folder, below), { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? filesIn(folder, `${below}${e.name}/`) : [`${below}${e.name}`])).sort();
}

const skills = (root = ROOT) => foldersIn(path.join(root, SOURCE)).map((name) => parse(name, fs.readFileSync(path.join(root, SOURCE, name, 'SKILL.md'), 'utf8')));

/** Every file that belongs into a copy: [{ from, to }], paths from the root. The README of the source stays where it is. */
const copies = (root = ROOT) => COPIES.flatMap((place) => foldersIn(path.join(root, SOURCE)).flatMap((name) => filesIn(path.join(root, SOURCE, name)).map((file) => ({ from: `${SOURCE}/${name}/${file}`, to: `${place}/${name}/${file}` }))));

function copyFaults(root = ROOT) {
  const wanted = copies(root), out = [];
  for (const { from, to } of wanted) {
    if (!fs.existsSync(path.join(root, to))) out.push(`${to} is missing`);
    else if (!fs.readFileSync(path.join(root, to)).equals(fs.readFileSync(path.join(root, from)))) out.push(`${to} is not the same as ${from}`);
  }
  for (const place of COPIES) for (const file of filesIn(path.join(root, place))) if (!wanted.some((w) => w.to === `${place}/${file}`)) out.push(`${place}/${file} has no source`);
  return out;
}

/** The README with today's list in it. */
function page(root = ROOT) {
  const text = fs.readFileSync(path.join(root, SOURCE, 'README.md'), 'utf8');
  const list = [BEGIN, '| Skill | What it makes, and when to take it |', '|---|---|', ...skills(root).map((s) => `| \`${s.name}\` | ${s.description} |`), END].join('\n');
  return text.replace(new RegExp(`${BEGIN}[\\s\\S]*${END}`), () => list);
}

/** Only what differs is written, and what has no source goes: two people may run this at the same time. */
function make(root = ROOT) {
  const wanted = copies(root);
  for (const { from, to } of wanted) {
    const bytes = fs.readFileSync(path.join(root, from)), copy = path.join(root, to);
    if (fs.existsSync(copy) && fs.readFileSync(copy).equals(bytes)) continue;
    fs.mkdirSync(path.dirname(copy), { recursive: true });
    fs.writeFileSync(copy, bytes);
  }
  for (const place of COPIES) for (const name of foldersIn(path.join(root, place))) if (!foldersIn(path.join(root, SOURCE)).includes(name)) fs.rmSync(path.join(root, place, name), { recursive: true, force: true });
  for (const place of COPIES) for (const file of filesIn(path.join(root, place))) if (!wanted.some((w) => w.to === `${place}/${file}`)) fs.rmSync(path.join(root, place, file));
  const text = page(root), readme = path.join(root, SOURCE, 'README.md');
  if (fs.readFileSync(readme, 'utf8') !== text) fs.writeFileSync(readme, text);
}

module.exports = { ROOT, SOURCE, COPIES, parse, skills, copies, copyFaults, page, make };

async function main(only) {
  const { world, faultsOf, faultsOfAll, LIMITS } = require('./check-skills.js');
  const all = skills(), strange = only.filter((name) => !all.some((s) => s.name === name));
  if (strange.length) {
    console.log(`no skill is called ${strange.join(', ')}. usage: node design/source/make-skills.js [name ...]   There is: ${all.map((s) => s.name).join(', ')}`);
    process.exitCode = 2;
    return;
  }
  const known = await world();
  make();
  let bad = 0;
  for (const s of all.filter((one) => !only.length || only.includes(one.name))) {
    const faults = faultsOf(s, known);
    bad += faults.length;
    console.log(`${faults.length ? 'RED ' : 'ok  '} ${s.name.padEnd(20)} body ${s.body.length} of ${LIMITS.body}, description ${s.description.length} of ${LIMITS.description}${faults.map((f) => `\n       ${f}`).join('')}`);
  }
  const more = faultsOfAll(all);
  console.log([`${all.length} skills, descriptions ${all.reduce((n, s) => n + s.description.length, 0)} of ${LIMITS.descriptions}, copied to ${COPIES.join(', ')}`, ...more.map((f) => `RED  ${f}`)].join('\n'));
  process.exitCode = bad + more.length ? 1 : 0;
}
if (require.main === module) main(process.argv.slice(2));
