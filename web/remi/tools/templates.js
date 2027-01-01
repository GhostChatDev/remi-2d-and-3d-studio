#!/usr/bin/env node
/* The page "Templates and tools" (templates/): every ready start in starters/, to download as a Godot project or to ask an AI for by its name, and Remi's
   tools. It shows no game: no names, pictures or play of one. Each template is made with tools/studio.gd as everybody does. The downloads share their files
   (kits, tools, tunes): each lies here once, in a part named after who has it, and the page puts one together.
     node web/remi/tools/templates.js --out <folder> [kinds...]       tools/build.js calls it ("templates" in remi.build.json). Needs Godot 4.7 */
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), crypto = require('crypto'), { spawnSync } = require('child_process');
const WEB = path.resolve(__dirname, '..'), STUDIO = path.resolve(WEB, '../..'), GODOT = process.env.GODOT || 'godot', Zip = require('../page/zip.js');
const safe = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

function run(program, args, cwd) {
  const out = spawnSync(program, args, { cwd, encoding: 'utf8', maxBuffer: 1 << 26 }), said = (out.stdout || '') + (out.stderr || '');
  if (out.status !== 0 || /SCRIPT ERROR|Parse Error|^RED |REFUSED/m.test(said)) { console.error(said.slice(-4000)); throw new Error(program + ' ' + args.join(' ')); }
  return said;
}

/** All templates of the studio, flat ones first. */
function list() {
  const home = path.join(STUDIO, 'starters');
  return fs.readdirSync(home).filter((kind) => fs.existsSync(path.join(home, kind, 'starter.json'))).map((kind) => {
    const about = JSON.parse(fs.readFileSync(path.join(home, kind, 'starter.json'), 'utf8'));
    // "Connect" gives an AI Remi Studio Light. It has every start that is not made from one of the example games, which stay here.
    return { kind, label: about.label || kind, says: about.says, three: !!about['3d'], light: !about.game && !about.whole };      // a start without a label still has its card
  }).sort((a, b) => a.three - b.three || (a.kind < b.kind ? -1 : 1));
}

/** What the tools are, in their own words. */
function tools() {
  return [...run(process.execPath, [path.join(STUDIO, 'tools/godot/cli.mjs'), 'list'], STUDIO).matchAll(/^([a-z_]+): (.+)$/gm)].map((m) => ({ name: m[1], says: m[2].split(/(?<=\.) /)[0] }));
}

function index(all, parts, helpers) {
  const card = (t) => `<li id="${t.kind}"><h3>${safe(t.label)}</h3><p>${safe(t.says)}</p><p class="do"><button class="primary get" type="button" data-kind="${t.kind}">Download</button></p>
<p class="ai">${t.light ? `Tell your AI: <code>new ${t.kind}</code>` : 'Download it, then open its folder in your AI app.'}</p></li>`;
  const part = (name, three) => `<section><h2>${name}</h2><ul class="cards">${all.filter((t) => t.three === three).map(card).join('\n')}</ul></section>`;
  return `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>Templates and tools</title><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"><link rel="icon" href="../icon_32.png" type="image/png">
<link rel="stylesheet" href="../tokens.css"><link rel="stylesheet" href="../connect/connect.css"><style>
.cards { list-style: none; padding: 0; margin: 0; display: grid; gap: 16px; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); }
.cards li { background: var(--surface); border: 1px solid var(--border); border-radius: var(--radius-md); padding: 14px 16px; display: flex; flex-direction: column; }
.cards h3, .cards p { margin: 0 0 8px; } .cards .do { margin-top: auto; } .cards .ai { color: var(--ink-muted); font-size: 14px; margin: 0; } .get { border: 0; font: inherit; font-weight: 600; cursor: pointer; }
.tools { padding-left: 20px; } .tools li { margin: 6px 0; overflow-wrap: anywhere; }</style></head><body>
<header class="top"><a class="home" href="../"><img src="../icon_small.svg" alt="" width="32" height="32"><span>Remi Studio</span></a></header>
<main><h1>Templates and tools</h1><p class="lead">Ready starting points for a Godot 4 game. Download one, or tell your AI its name where the card says so. Then give it your own hero, places and words.</p>
${part('2D', false)}
${part('3D', true)}
<section class="last"><h2>Tools</h2><p>Every download brings these tools with it: open its folder in your AI app and it can make, change, play and check the game. To make a game in any folder, <a href="../connect/">connect your AI</a>.</p>
<ul class="tools">${helpers.map((h) => `<li><code>${safe(h.name)}</code> ${safe(h.says)}</li>`).join('\n')}</ul></section></main>
<script src="../zip.js"></script><script>
var PARTS = ${JSON.stringify(parts)};
document.querySelectorAll('.get').forEach(function (b) {
  b.onclick = function () {
    var kind = b.dataset.kind; b.disabled = true; b.textContent = 'Packing...';
    Promise.all(PARTS[kind].map(function (n) { return fetch('parts/' + n + '.zip').then(function (r) { if (!r.ok) throw new Error(); return r.arrayBuffer(); }).then(function (a) { return new Uint8Array(a); }); }))
      .then(function (zips) { return Remi.zip.join(zips, {}, kind + '/', /^$/); }).then(function (bytes) {
        var a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([bytes], { type: 'application/zip' })); a.download = kind + '.zip'; document.body.appendChild(a); a.click(); a.remove();
        b.disabled = false; b.textContent = 'Download';
      }, function () { b.disabled = false; b.textContent = 'Did not come. Again?'; });
  };
});
</script></body></html>\n`;
}

function files(dir) {
  return fs.readdirSync(dir, { recursive: true }).map((f) => f.split(path.sep).join('/')).filter((f) => !/^(\.godot|build|tools\/web)\//.test(f) && fs.statSync(path.join(dir, f)).isFile()).sort();
}

/** have: "name sum" -> {name, bytes, kinds}. Files that the same templates have go into one part together. */
async function lay(have, out) {
  const groups = new Map(), parts = {};
  for (const f of have.values()) { const who = f.kinds.join(); if (!groups.has(who)) groups.set(who, []); groups.get(who).push(f); }
  let n = 0;
  for (const [who, list] of groups) {
    const name = 'p' + n++;
    fs.writeFileSync(path.join(out, 'parts', name + '.zip'), await Zip.zip(list.map((f) => ({ name: f.name, bytes: f.bytes })), new Date(Date.UTC(2026, 0, 1, 12))));
    for (const kind of who.split(',')) (parts[kind] = parts[kind] || []).push(name);
  }
  return parts;
}

async function build(out, only = []) {
  const all = list().filter((t) => !only.length || only.includes(t.kind)), work = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-templates-')), have = new Map();
  fs.rmSync(out, { recursive: true, force: true });
  fs.mkdirSync(path.join(out, 'parts'), { recursive: true });
  for (const t of all) {
    console.log('template ' + t.kind);
    const game = path.join(work, t.kind);
    run(GODOT, ['--headless', '-s', 'tools/studio.gd', '--', 'new', t.kind, game, 'My Game'], STUDIO);
    run(GODOT, ['--headless', '-s', 'tools/studio.gd', '--', 'web', 'full'], game);      // the download leaves our small web engine out: 7 MB that only an export wants
    const away = path.relative(game, STUDIO).split(path.sep).join('/');                  // where the studio lay on this machine is nobody's business
    for (const name of files(game)) {
      let bytes = fs.readFileSync(path.join(game, name));
      if (name === 'AGENTS.md') bytes = Buffer.from(bytes.toString('utf8').split(away).join('../remi-2d-and-3d-studio'));
      const key = name + ' ' + crypto.createHash('sha256').update(bytes).digest('hex');
      if (!have.has(key)) have.set(key, { name, bytes, kinds: [] });
      have.get(key).kinds.push(t.kind);
    }
    fs.rmSync(game, { recursive: true, force: true });
  }
  fs.writeFileSync(path.join(out, 'index.html'), index(all, await lay(have, out), tools()));
  fs.rmSync(work, { recursive: true, force: true });
}

if (require.main === module) {
  const at = process.argv.indexOf('--out');
  build(path.resolve(at < 0 ? path.join(WEB, 'build/templates') : process.argv[at + 1]), process.argv.slice(2).filter((a, i, all) => a !== '--out' && all[i - 1] !== '--out')).catch((e) => { console.error(e); process.exit(1); });
}
module.exports = { build, list, lay, index, tools };
