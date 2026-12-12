// Checks every picture link in the handbook.
// usage (from the repository root): node design/source/check-links.js
// Finds ![...](design/...) and src="design/..." / href="design/..." in every .md file,
// reports links to files that don't exist, and PNGs in design/ that no page links to.
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..', '..');

function walk(dir, ext, out = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.name === 'node_modules' || e.name === '.git') continue;
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, ext, out);
    else if (p.toLowerCase().endsWith(ext)) out.push(p);
  }
  return out;
}

const pattern = /!\[[^\]]*\]\((design\/[^)\s]+)\)|(?:src|href)="(design\/[^"]+)"/g;
const linked = new Set();
const broken = [];
let count = 0;
for (const md of walk(ROOT, '.md')) {
  const rel = path.relative(ROOT, md);
  if (rel.startsWith('_drafts')) continue;
  fs.readFileSync(md, 'utf8').split('\n').forEach((line, i) => {
    for (const m of line.matchAll(pattern)) {
      const target = m[1] || m[2];
      count++;
      linked.add(target);
      if (!fs.existsSync(path.join(ROOT, target))) broken.push(`${rel}:${i + 1} -> ${target}`);
    }
  });
}

// Leftover draft notes in the handbook (printed, not a failure: read each one).
const notes = [];
for (const md of walk(ROOT, '.md')) {
  const rel = path.relative(ROOT, md);
  if (rel.startsWith('_drafts')) continue;
  fs.readFileSync(md, 'utf8').split('\n').forEach((line, i) => {
    // Draft markers only: 09 rightly tells game makers to search their own game for "TODO", so a bare word is not a note.
    if (/NEW-[A-Z]\b|staged (text|handbook)|TODO:|_drafts\//.test(line)) notes.push(`${rel}:${i + 1}: ${line.trim().slice(0, 120)}`);
  });
}
console.log(`Leftover draft notes (NEW-, staged, TODO): ${notes.length}`);
for (const n of notes) console.log('NOTE: ' + n);

const unlinked = walk(path.join(ROOT, 'design'), '.png')
  .map((p) => path.relative(ROOT, p).split(path.sep).join('/'))
  .filter((p) => !linked.has(p));

console.log(`Picture links checked: ${count}, broken: ${broken.length}`);
for (const b of broken) console.log('BROKEN: ' + b);
console.log(`PNGs in design/ that no page links to: ${unlinked.length}`);
for (const u of unlinked) console.log('UNLINKED: ' + u);
// Fails on a broken link, an unlinked picture or a leftover draft note, so all three stay at 0.
process.exit(broken.length || unlinked.length || notes.length ? 1 : 0);
