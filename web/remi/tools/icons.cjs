#!/usr/bin/env node
/* Every icon of Remi Game Studio out of our own drawings, page/remi.svg (his head) and page/icon_small.svg (up to 48 points, with bolder lines): for the page, for the desktop apps (icns for the Mac, ico for Windows) and for the iPhone.
     node web/remi/tools/icons.cjs          Needs playwright with chromium, and python3 with Pillow (few colours, a third of the size). The results are kept in the repository: only run it when the drawing changes. */
'use strict';
const fs = require('fs'), path = require('path'), { spawnSync } = require('child_process'), { chromium } = require('playwright');
const ROOT = path.resolve(__dirname, '../../..'), PAGE = path.join(ROOT, 'web/remi/page'), DESK = path.join(ROOT, 'apps/desktop'), IOS = path.join(ROOT, 'apps/ios');
const tiny = fs.readFileSync(path.join(PAGE, 'icon_small.svg'), 'utf8'), GROUND = '#FFE3AE';
const tile = (head, size, corner, at) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${size} ${size}">${corner}<g transform="${at}">${head}</g></svg>`;
/** His head in the middle of a tile. round: with round corners; whole: to the edges, a phone cuts its own shape; masked: and smaller, for it may cut a circle; mac: with a margin and a soft shadow. */
const DRAW = {
  round: (h) => tile(h, 512, `<rect width="512" height="512" rx="116" fill="${GROUND}"/>`, 'translate(238,403) scale(.943)'),
  whole: (h) => tile(h, 512, `<rect width="512" height="512" fill="${GROUND}"/>`, 'translate(238,403) scale(.943)'),
  masked: (h) => tile(h, 512, `<rect width="512" height="512" fill="${GROUND}"/>`, 'translate(242,366) scale(.72)'),
  mac: (h) => tile(h, 512, `<defs><filter id="s" x="-10%" y="-10%" width="120%" height="125%"><feDropShadow dx="0" dy="5" stdDeviation="5" flood-opacity=".28"/></filter></defs><rect x="50" y="50" width="412" height="412" rx="93" fill="${GROUND}" filter="url(#s)"/>`, 'translate(241.500,374) scale(.759)')
};
/** The drawing has few colours: 200 of them do, and the file is a third as big. rgb: without a palette, as Apple wants it. */
function small(png, rgb) {
  const run = spawnSync('python3', ['-I', '-c', `import sys,io\nfrom PIL import Image\ni=Image.open(io.BytesIO(sys.stdin.buffer.read()))\nr=${rgb ? 'True' : 'False'}\ni=i.convert('RGB').quantize(200,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB') if r else i\no=io.BytesIO()\ni.save(o,'PNG',optimize=True)\nsys.stdout.buffer.write(o.getvalue())`], { input: png, maxBuffer: 1 << 26 });
  if (run.status !== 0) throw new Error(String(run.stderr));
  return run.stdout;
}

const u32 = (n) => { const b = Buffer.alloc(4); b.writeUInt32BE(n); return b; };
/** Both kinds only hold PNG pictures one after the other. */
function icns(list) { const parts = list.map(([kind, png]) => Buffer.concat([Buffer.from(kind), u32(png.length + 8), png])), all = Buffer.concat(parts); return Buffer.concat([Buffer.from('icns'), u32(all.length + 8), all]); }
function ico(list) {
  const head = Buffer.alloc(6 + 16 * list.length); head.writeUInt16LE(1, 2); head.writeUInt16LE(list.length, 4); let at = head.length;
  list.forEach(([size, png], i) => { const o = 6 + 16 * i; head[o] = head[o + 1] = size % 256; head.writeUInt16LE(1, o + 4); head.writeUInt16LE(32, o + 6); head.writeUInt32LE(png.length, o + 8); head.writeUInt32LE(at, o + 12); at += png.length; });
  return Buffer.concat([head, ...list.map((l) => l[1])]);
}

(async () => {
  const browser = await chromium.launch(), page = await browser.newPage();
  await page.setContent(fs.readFileSync(path.join(PAGE, 'remi.svg'), 'utf8'));
  const head = await page.evaluate(() => {                                 // only what one sees when he stands still
    const h = document.querySelector('.remi-head'), hidden = [...h.querySelectorAll('*')].filter((e) => { const s = getComputedStyle(e); return s.display === 'none' || s.opacity === '0'; });
    hidden.forEach((e) => e.remove()); return h.outerHTML.replace(/ class="[^"]*"/g, '');
  });
  const draw = async (svg, size, whole) => { await page.setViewportSize({ width: size, height: size }); await page.setContent(`<style>*{margin:0}svg{display:block;width:${size}px;height:${size}px}</style>${svg}`); return small(await page.screenshot({ omitBackground: !whole }), whole); };
  const keep = (file, bytes) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, bytes); console.log(path.relative(ROOT, file), bytes.length); };
  keep(path.join(PAGE, 'icon_512.png'), await draw(DRAW.round(head), 512)); keep(path.join(PAGE, 'icon_mask.png'), await draw(DRAW.masked(head), 512, true)); keep(path.join(PAGE, 'icon_180.png'), await draw(DRAW.whole(head), 180, true));
  const m = {}; for (const s of [32, 64, 128, 256, 512, 1024]) m[s] = await draw(DRAW.mac(head), s);
  keep(path.join(DESK, 'icon.icns'), icns([['ic11', m[32]], ['ic12', m[64]], ['ic07', m[128]], ['ic08', m[256]], ['ic13', m[256]], ['ic09', m[512]], ['ic14', m[512]], ['ic10', m[1024]]]));
  const w = []; for (const s of [16, 24, 32, 48, 64, 256]) w.push([s, await draw(s > 48 ? DRAW.round(head) : tiny, s)]);
  keep(path.join(DESK, 'icon.ico'), ico(w));
  keep(path.join(IOS, 'RemiStudio/Assets.xcassets/AppIcon.appiconset/icon.png'), await draw(DRAW.whole(head), 1024, true));
  await browser.close();
})();
