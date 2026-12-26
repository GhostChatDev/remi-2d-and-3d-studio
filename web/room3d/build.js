#!/usr/bin/env node
/* Builds the 3D test page: node web/room3d/build.js --out <folder> [--work <folder for the Godot project>]      about 15 seconds
   web/remi/tools/build.js calls it too, so the page lies beside the studio as 3d-test/. Needs node and Godot 4.7 (GODOT, or godot on the path). */
'use strict';
const fs = require('fs'), path = require('path'), zlib = require('zlib'), { spawnSync } = require('child_process');
const HERE = __dirname, STUDIO = path.resolve(HERE, '../..'), TEMPLATE = path.join(STUDIO, 'tools/web/web_3d.zip');

function godot(args) {
  const run = spawnSync(process.env.GODOT || 'godot', ['--headless', ...args], { encoding: 'utf8', maxBuffer: 1 << 26 }), said = (run.stdout || '') + (run.stderr || '');
  if (run.status !== 0 || /SCRIPT ERROR|Parse Error|^ERROR/m.test(said)) { console.error(said.slice(-4000)); throw new Error('Godot: ' + args.join(' ')); }
}

function build(out, work) {
  const game = path.join(work, 'game'), web = path.join(work, 'export');
  for (const [folder, sign] of [[out, 'sizes.js'], [work, 'game']]) {
    if (fs.existsSync(folder) && fs.readdirSync(folder).length && !fs.existsSync(path.join(folder, sign))) throw new Error(`${folder} is not empty and no earlier build. Choose another folder.`);
    fs.rmSync(folder, { recursive: true, force: true }); fs.mkdirSync(folder, { recursive: true });
  }
  fs.cpSync(path.join(HERE, 'game'), game, { recursive: true });
  fs.cpSync(path.join(STUDIO, 'proof/arcade/kit/rig'), path.join(game, 'kit/rig'), { recursive: true, filter: (f) => !/[\\/]rig[\\/](tests|tools)$/.test(f) });
  const presets = path.join(game, 'export_presets.cfg');
  fs.writeFileSync(presets, fs.readFileSync(presets, 'utf8').replace('TEMPLATE', TEMPLATE.split(path.sep).join('/')));
  fs.mkdirSync(web);
  godot(['--path', game, '--import']);
  // Our small engine leaves things out. What the yard uses of them is found here and not on somebody's phone.
  const ask = path.join(work, 'lacking.gd'), s = JSON.stringify;
  fs.writeFileSync(ask, `extends SceneTree\nfunc _init() -> void:\n\tvar out: Array[String] = load(${s(path.join(STUDIO, 'tools/web/web.gd'))}).new().missing(${s(game)}, JSON.parse_string(FileAccess.get_file_as_string(${s(TEMPLATE.replace('.zip', '.json'))})))\n\tfor line in out: print("FAIL lacks ", line)\n\tquit(1 if out else 0)\n`);
  godot(['--path', game, '-s', ask]);
  godot(['--path', game, '--export-release', 'Web', path.join(web, 'index.html')]);
  const sizes = {};
  for (const [name, file] of [['engine', 'index.wasm'], ['yard', 'index.pck']]) {
    const bytes = fs.readFileSync(path.join(web, file)), packed = zlib.gzipSync(bytes, { level: 9 });
    sizes[name] = bytes.length; sizes.packed = (sizes.packed || 0) + packed.length;
    fs.writeFileSync(path.join(out, name + '.bin'), packed);
  }
  for (const f of ['index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js']) fs.copyFileSync(path.join(web, f), path.join(out, f.replace('index.', 'godot.')));
  fs.cpSync(path.join(HERE, 'page'), out, { recursive: true });
  sizes.mb = Math.round(sizes.packed / 1e5) / 10;
  fs.writeFileSync(path.join(out, 'sizes.js'), `var Room3dSizes = ${JSON.stringify(sizes)};\n`);
  console.log(`the 3D test: ${sizes.mb} MB to load\n${out}`);
}
module.exports = { build };
if (require.main === module) {
  const arg = (n, otherwise) => { const i = process.argv.indexOf('--' + n); return i < 0 ? otherwise : process.argv[i + 1]; };
  if (!arg('out')) { console.error('where to? --out <folder>'); process.exit(1); }
  build(path.resolve(arg('out')), path.resolve(arg('work', path.join(require('os').tmpdir(), 'room3d'))));
}
