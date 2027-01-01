/* The first page of remi.ghostchat.tech: every game we made as a card (web/remi/games.json) with a picture, its name, one line and Play. tools/build.js calls it:
     build(into)       the games that have to be exported, into `into` (with Godot; a few minutes)
     lay(page)         the first page and its pictures into the built page; the studio that stood there is studio.html now
   The arcade games come as one pack (they share their kits), each other Godot game as its own; all share one engine in play/, so a phone loads it once. */
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), { spawnSync } = require('child_process');

const WEB = path.resolve(__dirname, '..'), STUDIO = path.resolve(WEB, '../..'), GODOT = process.env.GODOT || 'godot';
const LIST = path.join(WEB, 'games.json'), ARCADE = path.join(STUDIO, 'proof/arcade');
const TEMPLATE = path.join(STUDIO, 'tools/web/web_3d.zip');      // one small engine for all: some games are 3D
const AWAY = /(^|\/)(\.godot|tests|tools|shots|build)(\/|$)|\.md$/;
const safe = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

/** Each entry whole: {id, title, line, picture (a file), play (from the first page), arcade | godot | copy | at}. A hole in one is an error, not a card without it. */
function list(file = LIST) {
  return JSON.parse(fs.readFileSync(file, 'utf8')).games.map((entry) => {
    let e = { ...entry };
    if (e.arcade) {
      const about = JSON.parse(fs.readFileSync(path.join(ARCADE, 'games', e.arcade, 'game.json'), 'utf8'));
      e = { id: e.arcade.replace(/_/g, '-'), title: about.title, line: about.line, picture: path.join(ARCADE, 'front', e.arcade + '.jpg'), play: 'play/arcade/?game=' + e.arcade, arcade: e.arcade };
    } else {
      e.picture = path.join(WEB, 'games', e.id + '.jpg'); e.play = e.at || `play/${e.id}/`;
    }
    for (const key of ['id', 'title', 'line', 'picture', 'play']) if (!e[key]) throw new Error(`games.json: ${JSON.stringify(entry)} has no ${key}`);
    if (!fs.existsSync(e.picture)) throw new Error(`games.json: ${e.title} has no picture (${path.relative(STUDIO, e.picture)})`);
    return e;
  });
}

function godot(args) {
  const run = spawnSync(GODOT, ['--headless', ...args], { encoding: 'utf8', maxBuffer: 1 << 26 });
  const said = (run.stdout || '') + (run.stderr || '');
  if (run.status !== 0 || /SCRIPT ERROR|Parse Error/.test(said)) { console.error(said.slice(-4000)); throw new Error('Godot: ' + args.join(' ')); }
}

/** A project of the studio exported for the web, from a copy of it, so that nothing is written beside the sources. */
function exported(source, into) {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-game-')), game = path.join(work, 'game');
  fs.cpSync(source, game, { recursive: true, filter: (f) => !/[\\/]\.godot$/.test(f) });
  const preset = path.join(game, 'export_presets.cfg'), ours = fs.readFileSync(path.join(ARCADE, 'export_presets.cfg'), 'utf8').split('[preset.1]')[0];
  fs.writeFileSync(preset, (fs.existsSync(preset) ? fs.readFileSync(preset, 'utf8') : ours.replace(/exclude_filter="[^"]*"/, 'exclude_filter="*/tests/*,tests/*,*/tools/*,*/shots/*,gallery/*,build/*,*.md"'))
    .replace('custom_template/release=""', () => `custom_template/release="${TEMPLATE.replace(/\\/g, '/')}"`));
  fs.mkdirSync(into, { recursive: true });
  godot(['--path', game, '--import']);
  godot(['--path', game, '--export-release', 'Web', path.join(into, 'index.html')]);
  if (!fs.existsSync(path.join(into, 'index.wasm'))) throw new Error('nothing was exported of ' + source);
  fs.rmSync(work, { recursive: true, force: true });
}

/** The engine of every export is the same one: it lies once in play/, and each game page asks for it there. */
function share(play, folders) {
  const parts = { 'index.wasm': 'engine.wasm', 'index.audio.worklet.js': 'engine.audio.worklet.js', 'index.audio.position.worklet.js': 'engine.audio.position.worklet.js' };
  for (const folder of folders) {
    const at = path.join(play, folder);
    for (const [from, to] of Object.entries(parts)) {
      const file = path.join(at, from); if (!fs.existsSync(file)) continue;
      if (!fs.existsSync(path.join(play, to))) fs.copyFileSync(file, path.join(play, to));
      else if (!fs.readFileSync(file).equals(fs.readFileSync(path.join(play, to)))) throw new Error(`${folder}: ${from} is not the one the others have`);
      fs.rmSync(file);
    }
    const page = path.join(at, 'index.html'), html = fs.readFileSync(page, 'utf8'), found = /const GODOT_CONFIG = (\{.*\});/.exec(html);
    if (!found) throw new Error(folder + ': its page has no GODOT_CONFIG');
    const config = JSON.parse(found[1]), size = config.fileSizes['index.wasm'];
    delete config.fileSizes['index.wasm']; Object.assign(config, { executable: '../engine', mainPack: 'index.pck' }); config.fileSizes['../engine.wasm'] = size;
    fs.writeFileSync(page, html.replace(found[0], () => `const GODOT_CONFIG = ${JSON.stringify(config)};`));
  }
}

function build(into) {
  fs.rmSync(into, { recursive: true, force: true });
  const games = list(), play = path.join(into, 'play'), engines = [];
  if (games.some((g) => g.arcade)) { console.log('the arcade games'); exported(ARCADE, path.join(play, 'arcade')); engines.push('arcade'); }
  for (const g of games.filter((x) => x.godot)) { console.log('the game ' + g.title); exported(path.join(STUDIO, g.godot), path.join(play, g.id)); engines.push(g.id); }
  for (const g of games.filter((x) => x.copy)) {
    const from = path.join(STUDIO, g.copy);
    fs.cpSync(from, path.join(play, g.id), { recursive: true, filter: (f) => !AWAY.test(path.relative(from, f).split(path.sep).join('/')) });
  }
  share(play, engines);
}

/** Whoever comes with a game in the link, from inside Ghost Chat, with ?fresh, or into the installed app, came for the studio: it is at studio.html now. */
const TO_STUDIO = `(function () { var h = location.hash, q = location.search, app = window.matchMedia && matchMedia('(display-mode: standalone)').matches && !document.referrer;
  if (window.parent !== window || /^#game=/.test(h) || /[?&]fresh\\b/.test(q) || app) location.replace('studio.html' + q + h); })();`;

function first(games, home = '') {
  // The picture that chats show under a link wants its whole address, which Vercel says while it builds.
  const og = home ? `\n<meta property="og:title" content="Remi Game Studio: play our games"><meta property="og:image" content="${safe(home)}card.jpg"><meta name="twitter:card" content="summary_large_image">` : '';
  const card = (g, i) => `<li><a class="shot" href="${safe(g.play)}" tabindex="-1" aria-hidden="true"><img src="games/${safe(g.id)}.jpg" width="640" height="360" alt=""${i > 3 ? ' loading="lazy"' : ''}></a>
<h2>${safe(g.title)}</h2><p>${safe(g.line)}</p><p class="do"><a class="primary" href="${safe(g.play)}">Play<span class="sr"> ${safe(g.title)}</span></a></p></li>`;
  return `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><script>${TO_STUDIO}</script>
<title>Remi Game Studio: play our games</title><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"><meta name="theme-color" content="#fff6e4">
<meta name="description" content="Small games made with Remi Game Studio, to play in the browser."><link rel="icon" href="icon_32.png" type="image/png">${og}
<link rel="stylesheet" href="tokens.css"><link rel="stylesheet" href="connect/connect.css"><style>
.top, main { max-width: 1120px; } .top { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 0 16px; }
.ways { display: flex; flex-wrap: wrap; gap: 0 16px; } .ways a { display: inline-flex; align-items: center; min-height: 44px; } main h1 { margin-top: 20px; }
.games { list-style: none; padding: 0; margin: 0; display: grid; gap: 16px; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); }
.games li { background: var(--surface); border: 1px solid var(--border); border-radius: var(--radius-md); overflow: hidden; display: flex; flex-direction: column; }
.games img { width: 100%; height: auto; display: block; aspect-ratio: 16 / 9; object-fit: cover; }
.games h2 { margin: 12px 16px 4px; font-size: 20px; } .games p { margin: 0 16px 12px; } .games .do { margin-top: auto; padding-top: 4px; } .games .primary { min-width: 104px; justify-content: center; }
.sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }</style></head><body>
<header class="top"><a class="home" href="./"><img src="icon_small.svg" alt="" width="32" height="32"><span>Remi Game Studio</span></a>
<nav class="ways"><a href="studio.html">Make your own</a><a href="templates/">Templates</a><a href="light/">Remi Studio Light</a></nav></header>
<main><h1>Play our games</h1><p class="lead">Small games made with Remi Game Studio, here in your browser. The first one takes a moment to come; on a phone, turn it sideways.</p>
<ul class="games">
${games.map(card).join('\n')}
</ul></main></body></html>\n`;
}

/** The first page and its pictures into the built page; the studio that stood there becomes studio.html and points here. */
function lay(page, home = '') {
  const games = list(), studio = path.join(page, 'index.html');
  const edit = (file, from, to) => { const at = path.join(page, file); if (!fs.existsSync(at)) return; const text = fs.readFileSync(at, 'utf8'); if (!text.includes(from)) throw new Error(`${file} has no "${from}"`); fs.writeFileSync(at, text.replace(from, () => to)); };
  fs.renameSync(studio, path.join(page, 'studio.html'));
  fs.writeFileSync(studio, first(games, home));
  fs.mkdirSync(path.join(page, 'games'), { recursive: true });
  for (const g of games) fs.copyFileSync(g.picture, path.join(page, 'games', g.id + '.jpg'));
  edit('studio.html', '      <a class="navItem" id="connect"', '      <a class="navItem" id="play-games" href="./"><svg data-icon="play"></svg><span>Games</span></a>\n      <a class="navItem" id="connect"');
  edit('3d.html', 'id="home" href="./"', 'id="home" href="studio.html"');
  edit('connect/index.html', '<a class="primary" href="../">Open Remi Game Studio</a>', '<a class="primary" href="../studio.html">Open Remi Game Studio</a>');
  edit('manifest.webmanifest', '"start_url": "./"', '"start_url": "./studio.html"');
}

/** remi.ghostchat.tech/light: the page of Remi Studio Light. It is the page /connect under that name (both stay), so the line to paste is one and the same. */
function light(html) {
  const changes = [
    ['<title>Connect Remi to your AI and build a game</title>', '<title>Remi Studio Light: Remi\'s tools for your AI</title>'],
    ['<meta property="og:title" content="Connect Remi to your AI and build a game">', '<meta property="og:title" content="Remi Studio Light: Remi\'s tools for your AI">'],
    ['<h1>Connect Remi to your AI and build a game</h1>', '<h1>Remi Studio Light</h1>'],
    ['<p class="lead">Say what you want.', '<p class="lead">All of Remi\'s tools for your own AI app, in one line. Say what you want.'],
    ['<b>remi.ghostchat.tech/connect</b>', '<b>remi.ghostchat.tech/light</b>'],
  ];
  return changes.reduce((text, [from, to]) => { if (!text.includes(from)) throw new Error(`connect/index.html has no "${from}"`); return text.replace(from, () => to); }, html);
}

module.exports = { list, first, lay, build, share, light, TO_STUDIO };
if (require.main === module) { build(path.resolve(process.argv[2] || 'games-build')); }
