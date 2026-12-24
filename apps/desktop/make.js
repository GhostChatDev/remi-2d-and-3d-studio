#!/usr/bin/env node
/* Makes the desktop apps of Remi Studio on Linux, a Mac or Windows, each as one zip:
     node apps/desktop/make.js --page <built page> --out <folder> [--only mac-arm64,mac-x64,windows-x64,linux-x64] [--keep]
   The page comes from web/remi/tools/build.js. Before the first time: npm ci --ignore-scripts, in this folder.
   Electron comes from its own releases on GitHub and is taken only when its SHA-256 is the one that stands here. A Mac app is signed anew after it was changed
   (RCODESIGN: the program rcodesign of apple-codesign 0.29; on a Mac Apple's own codesign does it): without a whole signature an Apple chip starts nothing. --keep leaves the unpacked apps. */
'use strict';
const fs = require('fs'), os = require('os'), path = require('path'), { createHash } = require('crypto'), { spawnSync } = require('child_process');

const VERSION = '45.8.2', FROM = `https://github.com/electron/electron/releases/download/v${VERSION}/`;
const SUMS = {
  'darwin-arm64': '4b70082b29acbb746d1a0d4f20290ca7f988f2c07a29a2082b2b3b88bac79b1e', 'darwin-x64': '5f24b6b10fdc4c40ca1ff4927cc4f7f29a3743f63230a4970d10c282f5b8ab2f',
  'win32-x64': '995589212d0daceb6e37e828dcc565765c343aba9bf2b7acbc4f912c8b1be3b3', 'linux-x64': 'fac4e412c83c71d4fe78c098aba46486db84e76e7511bce28dfe914ee2c737a3'
};
const KINDS = { 'mac-arm64': ['darwin', 'arm64', 'Mac-Apple-chip'], 'mac-x64': ['darwin', 'x64', 'Mac-Intel'], 'windows-x64': ['win32', 'x64', 'Windows'], 'linux-x64': ['linux', 'x64', 'Linux'] };
const arg = (name, otherwise) => { const i = process.argv.indexOf('--' + name); return i < 0 ? otherwise : process.argv[i + 1]; };
const NAME = 'Remi Studio', { version } = require('./package.json');

function must(program, args, options = {}) {
  const run = spawnSync(program, args, { encoding: 'utf8', maxBuffer: 1 << 26, ...options });
  if (run.error || run.status !== 0) throw new Error(run.error ? `${program} is missing` : `${program} ${args[0]}: ${(run.stderr || run.stdout).trim().slice(-1500)}`);
  return run.stdout;
}
const sum = (file) => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
/** The zip of Electron, from the store of this computer or from the net. What has another sum is not used. */
function electron(kind, store) {
  const name = `electron-v${VERSION}-${kind}.zip`, file = path.join(store, name);
  if (fs.existsSync(file) && sum(file) === SUMS[kind]) return;
  fs.mkdirSync(store, { recursive: true }); console.log('takes ' + name); must('curl', ['-fsSL', '--retry', '3', '-o', file, FROM + name]);
  if (sum(file) !== SUMS[kind]) { fs.rmSync(file); throw new Error(`${name} is not the file we know. Nothing was kept`); }
}
/** The page without what only a website has: its installing, and the picture for chats. */
function layPage(page, into) {
  fs.cpSync(page, into, { recursive: true, filter: (f) => !/[\\/](sw\.js|card\.jpg|manifest\.webmanifest)$/.test(f) });
  const index = path.join(into, 'index.html'); fs.writeFileSync(index, fs.readFileSync(index, 'utf8').replace(/<link rel="manifest"[^>]*>\n?/, ''));
}
/** Only what the app needs: this program, the page, one picture. */
function lay(into, page) {
  fs.rmSync(into, { recursive: true, force: true }); fs.mkdirSync(into, { recursive: true });
  fs.copyFileSync(path.join(__dirname, 'main.js'), path.join(into, 'main.js')); fs.copyFileSync(path.join(page, 'icon_512.png'), path.join(into, 'icon.png'));
  fs.writeFileSync(path.join(into, 'package.json'), JSON.stringify({ name: 'remi-studio', productName: NAME, version, main: 'main.js' }));
  layPage(page, path.join(into, 'page'));
}
/** Electron speaks 50 languages in its own menus; ours are English. It takes en-US where another is missing. */
function thin(folder) { const at = path.join(folder, 'locales'); if (fs.existsSync(at)) for (const f of fs.readdirSync(at)) if (f !== 'en-US.pak') fs.rmSync(path.join(at, f)); }

/** Electron's own Info.plist speaks of camera, microphone and Bluetooth, and of any address. This app wants none of it. */
async function modest(app) {
  const { default: plist } = await import('plist'), file = path.join(app, 'Contents/Info.plist'), info = plist.parse(fs.readFileSync(file, 'utf8'));
  for (const k of Object.keys(info)) if (/UsageDescription$/.test(k) || k === 'NSAppTransportSecurity') delete info[k];
  fs.writeFileSync(file, plist.build(info));
}
function sign(app) {
  if (process.platform === 'darwin') { must('codesign', ['--force', '--deep', '--sign', '-', app]); must('codesign', ['--verify', '--deep', '--strict', app]); return; }
  must(process.env.RCODESIGN || 'rcodesign', ['sign', app]);
}

async function make(kind, page, out, work) {
  const [platform, arch, label] = KINDS[kind], { packager } = await import('@electron/packager'), { flipFuses, FuseVersion, FuseV1Options } = await import('@electron/fuses');
  electron(`${platform}-${arch}`, path.join(work, 'electron'));
  const [folder] = await packager({ dir: path.join(work, 'app'), out: path.join(work, 'made'), overwrite: true, quiet: true, prune: false, platform, arch, electronVersion: VERSION, electronZipDir: path.join(work, 'electron'), name: NAME, executableName: platform === 'linux' ? 'remi-studio' : NAME,
    appBundleId: 'tech.ghostchat.remi', appVersion: version, appCategoryType: 'public.app-category.developer-tools', appCopyright: 'Made with Godot Engine and Electron', asar: true, icon: path.join(__dirname, 'icon'), win32metadata: { CompanyName: 'Ghost Chat', FileDescription: NAME } });
  const mac = platform === 'darwin', app = mac ? path.join(folder, NAME + '.app') : folder, resources = mac ? path.join(app, 'Contents/Resources') : path.join(app, 'resources');
  thin(app); fs.renameSync(path.join(folder, 'LICENSES.chromium.html'), path.join(resources, 'LICENSES.chromium.html')); fs.renameSync(path.join(folder, 'LICENSE'), path.join(resources, 'LICENSE.electron.txt'));
  const run = mac ? app : path.join(folder, platform === 'win32' ? NAME + '.exe' : 'remi-studio');
  await flipFuses(run, { version: FuseVersion.V1, resetAdHocDarwinSignature: false, [FuseV1Options.RunAsNode]: false, [FuseV1Options.EnableNodeOptionsEnvironmentVariable]: false, [FuseV1Options.EnableNodeCliInspectArguments]: false,
    [FuseV1Options.EnableEmbeddedAsarIntegrityValidation]: platform !== 'linux', [FuseV1Options.OnlyLoadAppFromAsar]: true, [FuseV1Options.GrantFileProtocolExtraPrivileges]: false });
  if (mac) { await modest(app); sign(app); }
  const zip = path.join(out, `Remi-Studio-${label}.zip`), top = mac ? NAME + '.app' : NAME; fs.rmSync(zip, { force: true });
  if (!mac) { fs.rmSync(path.join(work, 'made', NAME), { recursive: true, force: true }); fs.renameSync(folder, path.join(work, 'made', NAME)); fs.chmodSync(path.join(work, 'made', NAME), 0o755); }      // the packer makes it for its owner alone
  must('zip', ['-r', '-y', '-q', '-9', zip, top], { cwd: mac ? folder : path.join(work, 'made') });      // -y: a Mac app holds links, and with copies in their place its signature is broken
  console.log(`${zip}  ${(fs.statSync(zip).size / 1e6).toFixed(0)} MB`);
  if (!process.argv.includes('--keep')) fs.rmSync(mac ? folder : path.join(work, 'made', NAME), { recursive: true, force: true });
}

if (require.main === module) (async () => {
  const page = path.resolve(arg('page', path.join(__dirname, '../../web/remi/build'))), out = path.resolve(arg('out', path.join(__dirname, 'out'))), work = path.resolve(arg('work', path.join(os.tmpdir(), 'remi-desktop')));
  if (!fs.existsSync(path.join(page, 'game/sizes.js'))) throw new Error(`${page} is no built page. First: node web/remi/tools/build.js --out <folder>`);
  fs.mkdirSync(out, { recursive: true }); lay(path.join(work, 'app'), page);
  for (const kind of arg('only', Object.keys(KINDS).join(',')).split(',')) { if (!KINDS[kind]) throw new Error('there is no ' + kind); await make(kind, page, out, work); }
})().catch((e) => { console.error(e.message || e); process.exit(1); });
module.exports = { VERSION, SUMS, lay, layPage };
