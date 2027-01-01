#!/usr/bin/env node
/* Lays the big workshop into a built Remi Game Studio:  node tools/setup.mjs editor && node web/editor/tools/build.js --out web/remi/build
   The editor is Godot's own release, checked by tools/setup.mjs, not a letter of it changed; its big program is packed. */
'use strict';
const fs = require('fs'), path = require('path'), zlib = require('zlib'), { pathToFileURL } = require('url');
const STUDIO = path.resolve(__dirname, '../../..'), at = process.argv.indexOf('--out'), OUT = path.resolve(at > 0 ? process.argv[at + 1] : 'web/remi/build', 'editor');
(async () => {
  const { EDITOR } = await import(pathToFileURL(path.join(STUDIO, 'tools/setup.mjs')).href), zip = require('../../remi/page/zip.js');
  if (!fs.existsSync(EDITOR)) throw new Error('fetch it first: node tools/setup.mjs editor');
  if (!fs.existsSync(path.join(OUT, '..', 'zip.js'))) throw new Error(`${path.dirname(OUT)} is no built Remi Game Studio (node web/remi/tools/build.js)`);
  fs.rmSync(OUT, { recursive: true, force: true }); fs.mkdirSync(OUT, { recursive: true });
  for (const f of zip.list(new Uint8Array(fs.readFileSync(EDITOR)))) {
    if (!/^godot\.editor\.(js|wasm|audio\.worklet\.js|audio\.position\.worklet\.js)$/.test(f.name)) continue;
    const plain = f.how ? zlib.inflateRawSync(f.raw) : Buffer.from(f.raw);
    if (f.name.endsWith('.wasm')) { const small = zlib.gzipSync(plain, { level: 9 }); fs.writeFileSync(path.join(OUT, f.name + '.bin'), small); fs.writeFileSync(path.join(OUT, 'sizes.js'), `(window.Remi = window.Remi || {}).editorSize = ${small.length};\n`); }
    else fs.writeFileSync(path.join(OUT, f.name), plain);
  }
  for (const f of fs.readdirSync(path.join(__dirname, '../page'))) fs.copyFileSync(path.join(__dirname, '../page', f), path.join(OUT, f));
  const html = path.join(OUT, '..', 'index.html'), page = fs.readFileSync(html, 'utf8'), tag = '<script src="editor/files.js"></script>\n'; if (!page.includes(tag)) fs.writeFileSync(html, page.replace('<script src="icons.js">', () => tag + '<script src="icons.js">'));
  for (const f of ['LICENSE.txt', 'COPYRIGHT.txt']) fs.copyFileSync(path.join(STUDIO, 'tools/web', f), path.join(OUT, f));
  // Remi's page shows its button "Open in the big workshop" only when this line stands in sizes.js.
  const sizes = path.join(OUT, '..', 'game', 'sizes.js'), had = fs.readFileSync(sizes, 'utf8'), line = "globalThis.Remi.editor = 'editor/';\n"; if (!had.includes(line)) fs.writeFileSync(sizes, had + line);
  console.log(`the big workshop: ${(fs.readdirSync(OUT).reduce((n, f) => n + fs.statSync(path.join(OUT, f)).size, 0) / 1e6).toFixed(1)} MB in ${OUT}`);
})().catch((e) => { console.error(e.message); process.exit(1); });
