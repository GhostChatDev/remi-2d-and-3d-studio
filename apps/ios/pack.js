#!/usr/bin/env node
/* Packs the Xcode project with the built page in it, ready to be unpacked on a Mac:
     node apps/ios/pack.js --page <built page> --out <folder>          The page comes from web/remi/tools/build.js */
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), { spawnSync } = require('child_process');
const arg = (name, otherwise) => { const i = process.argv.indexOf('--' + name); return i < 0 ? otherwise : process.argv[i + 1]; };
const { layPage } = require('../desktop/make.js'), TOP = 'Remi-Studio-iPhone';

const page = path.resolve(arg('page', path.join(__dirname, '../../web/remi/build'))), out = path.resolve(arg('out', path.join(__dirname, 'out')));
if (!fs.existsSync(path.join(page, 'game/sizes.js'))) { console.error(`${page} is no built page. First: node web/remi/tools/build.js --out <folder>`); process.exit(1); }
const work = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-ios-')), into = path.join(work, TOP), zip = path.join(out, 'Remi-Studio-iPhone-project.zip');
for (const f of ['RemiStudio', 'project.yml', 'install.sh', 'README.md']) fs.cpSync(path.join(__dirname, f), path.join(into, f), { recursive: true });
fs.copyFileSync(path.join(__dirname, '../desktop/icon.icns'), path.join(into, 'icon.icns'));
layPage(page, path.join(into, 'page'));
fs.mkdirSync(out, { recursive: true }); fs.rmSync(zip, { force: true });
const run = spawnSync('zip', ['-r', '-q', '-9', zip, TOP], { cwd: work, encoding: 'utf8' }); fs.rmSync(work, { recursive: true, force: true });
if (run.error || run.status !== 0) { console.error(run.error ? 'zip is missing' : run.stderr); process.exit(1); }
console.log(`${zip}  ${(fs.statSync(zip).size / 1e6).toFixed(0)} MB`);
