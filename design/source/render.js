// Redraws the handbook pictures (needs Node and Playwright with Chromium). usage: node render.js g 01 02 ...   or  node render.js s 01 ...
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const NAMES = {
  g: {'01':'01-precision-platformer','02':'02-metroidvania','03':'03-action-roguelite','04':'04-run-and-gun','05':'05-beat-em-up','06':'06-shmup','07':'07-endless-runner','08':'08-kart-racing','09':'09-puzzle-platformer','10':'10-horror-platformer','11':'11-top-down-adventure','12':'12-tower-defense','13':'13-farming-life-sim','14':'14-deckbuilder','15':'15-fighting-game','16':'16-physics-puzzle','17':'17-survivors-like','18':'18-twin-stick-shooter','19':'19-stealth','20':'20-tactics-rpg','21':'21-party-rpg','22':'22-rhythm-action','23':'23-tile-matching-puzzle','24':'24-city-builder','25':'25-visual-novel','26':'26-arcade-sports','27':'27-co-op-party'},
  s: {'01':'01-16-bit-pixel','02':'02-32-bit-pixel','03':'03-low-res-pixel-horror','04':'04-hand-drawn-cartoon-hd','05':'05-90s-cartoon-thick-outlines','06':'06-cut-out-vector-puppet','07':'07-silhouette','08':'08-neon-synthwave','09':'09-painterly-watercolor','10':'10-chibi-cute','11':'11-pre-rendered-3d-sprites','12':'12-ink-brush-and-paper','13':'13-4-colour-handheld-pixel','14':'14-isometric-pixel','15':'15-papercraft','16':'16-flat-geometric','17':'17-comic-halftone','18':'18-rubber-hose-1930s','19':'19-woodblock-print','20':'20-low-poly-flat'},
};
const OUT = { g: path.join(__dirname, '..', 'genres'), s: path.join(__dirname, '..', 'styles') }; // design/genres and design/styles
(async () => {
  const [set, ...ids] = process.argv.slice(2);
  const list = ids.length ? ids : Object.keys(NAMES[set]);
  fs.mkdirSync(OUT[set], { recursive: true });
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
  p.on('pageerror', e => console.log('PAGEERROR', e.message));
  p.on('console', m => { if (m.type() === 'error' || m.type() === 'log') console.log('console:', m.text()); });
  for (const id of list) {
    await p.goto('file://' + path.join(__dirname, 'index.html') + `?g=${id}&set=${set}`);
    await p.waitForFunction('window.DONE === true', null, { timeout: 120000 });
    const err = await p.evaluate('window.ERR'); if (err) { console.log(id, 'ERROR', err); continue; }
    const info = await p.evaluate('window.INFO');
    const file = path.join(OUT[set], NAMES[set][id] + '.png');
    await (await p.$('canvas')).screenshot({ path: file });
    console.log(id, file, (fs.statSync(file).size / 1024).toFixed(0) + ' KB', info || '');
  }
  await b.close();
})();
