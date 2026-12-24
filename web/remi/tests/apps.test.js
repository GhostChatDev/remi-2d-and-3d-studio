/* What Remi's apps and the installable page promise, without a browser, a Mac or a phone: node --test web/remi/tests/apps.test.js
   The rest is tried with hands: tests/device.cjs (the page on a device), apps/desktop/test/ (the desktop app, the signature of the Mac app). */
'use strict';
const test = require('node:test'), assert = require('node:assert'), fs = require('fs'), os = require('os'), path = require('path'), vm = require('vm'), { spawnSync } = require('child_process');
const ROOT = path.join(__dirname, '../../..'), PAGE = path.join(ROOT, 'web/remi/page'), IOS = path.join(ROOT, 'apps/ios'), read = (...f) => fs.readFileSync(path.join(...f), 'utf8');
const size = (file) => { const b = fs.readFileSync(file); assert.strictEqual(b.toString('latin1', 1, 4), 'PNG', file); return [b.readUInt32BE(16), b.readUInt32BE(20), b[25]]; };      // the last: 2 has no holes, 6 has

test('the page can be installed: names, start, icons of the size they say', () => {
  const m = JSON.parse(read(PAGE, 'manifest.webmanifest')), index = read(PAGE, 'index.html');
  assert.strictEqual(m.name, 'Remi Studio'); assert.strictEqual(m.display, 'standalone'); assert.strictEqual(m.start_url, './');
  for (const i of m.icons) assert.strictEqual(size(path.join(PAGE, i.src)).slice(0, 2).join('x'), i.sizes, i.src);
  assert.ok(m.icons.some((i) => i.sizes === '512x512' && !i.purpose) && m.icons.some((i) => i.purpose === 'maskable') && m.icons.some((i) => i.sizes === '192x192'));
  assert.ok(index.includes('rel="manifest" href="manifest.webmanifest"')); assert.deepStrictEqual(size(path.join(PAGE, 'icon_180.png')), [180, 180, 2]); assert.strictEqual(size(path.join(PAGE, 'icon_mask.png'))[2], 2, 'no holes: a phone cuts it');
});
test('what is packed as a game knows nothing of the device', () => {
  const share = read(PAGE, 'share.js'); assert.ok(!/device\.js|sw\.js|manifest\./.test(share));
  for (const f of ['loader.js', 'icons.js']) assert.ok(!/serviceWorker\.register|sw\.js/.test(read(PAGE, f)), f);
});

/** page/sw.js in a world of its own, with a store and a net that count. */
function worker(parts, net, stored = {}) {
  const ears = {}, asked = [], state = { gone: false }, HERE = 'https://x.test/remi/', key = (k) => (typeof k === 'string' ? k : k.url), clients = [];
  const store = { keys: async () => Object.keys(stored).map((url) => ({ url })), put: async (k, v) => { stored[key(k)] = v; }, delete: async (k) => delete stored[key(k)], match: async (k) => stored[key(k)] };
  const self = { registration: { scope: HERE, unregister: async () => { state.gone = true; } }, clients: { claim: async () => {}, matchAll: async () => clients }, skipWaiting: () => { state.skipped = true; }, addEventListener: (n, f) => { ears[n] = f; } };
  vm.runInNewContext(read(PAGE, 'sw.js').replace('null /*parts*/', JSON.stringify(parts)), { self, crypto: globalThis.crypto, URL, Response, Set, Promise, Uint8Array, Array, Object, Error,
    fetch: async (r) => { const name = key(r).slice(HERE.length); asked.push(name); return name in net ? new Response(net[name], { headers: { 'content-type': 'text/plain' } }) : new Response('', { status: 404 }); }, caches: { open: async () => store, delete: async () => { Object.keys(stored).forEach((k) => delete stored[k]); return true; }, match: async (k) => stored[key(k)] } });
  const fire = async (name, more = {}) => { let given; ears[name]({ ...more, waitUntil: (p) => { given = p; }, respondWith: (p) => { given = p; } }); return given; };
  return { fire, asked, stored, state, clients, HERE };
}
const sum = (t) => require('crypto').createHash('sha256').update(t).digest('hex').slice(0, 20);

test('the worker takes only what is missing, checks it, and throws the old away', async () => {
  const w = worker({ 'index.html': sum('new'), 'a.js': sum('same') }, { 'index.html': 'new', 'a.js': 'same' }, { ['https://x.test/remi/a.js?v=' + sum('same')]: new Response('same'), 'https://x.test/remi/index.html?v=old': new Response('old') });
  await w.fire('install'); assert.deepStrictEqual(w.asked, ['index.html']); assert.ok(!w.state.skipped, 'it waits for the next start');
  await w.fire('activate'); assert.deepStrictEqual(Object.keys(w.stored).sort(), [w.HERE + 'a.js?v=' + sum('same'), w.HERE + 'index.html?v=' + sum('new')]);
  const get = async (url, more) => { const r = await w.fire('fetch', { request: { url, method: 'GET', mode: 'cors', destination: '', ...more } }); return r && r.text(); };
  assert.strictEqual(await get(w.HERE), 'new'); assert.strictEqual(await get(w.HERE + 'a.js?x=1'), 'same');
  assert.strictEqual(await get(w.HERE + 'sw.js'), undefined, 'not its own file'); assert.strictEqual(await get('https://y.test/remi/a.js'), undefined, 'nothing of others'); assert.strictEqual(await get(w.HERE, { destination: 'iframe' }), undefined, 'not in a frame');
  w.clients.push(1, 2); await w.fire('message', { data: 'go' }); assert.ok(!w.state.skipped, 'open twice: it waits'); w.clients.pop(); await w.fire('message', { data: 'go' }); assert.ok(w.state.skipped);
});
test('a file of another build is not taken, and what was taken stays for the next try', async () => {
  const w = worker({ 'a.js': sum('a'), 'b.js': sum('b') }, { 'a.js': 'a', 'b.js': 'something else' }); await assert.rejects(w.fire('install'), /b\.js/); assert.deepStrictEqual(Object.keys(w.stored), [w.HERE + 'a.js?v=' + sum('a')]);
});
test('?fresh and an empty list are the ways back', async () => {
  const w = worker({ 'index.html': sum('x') }, { '?fresh': 'net' }, { k: 1 }); assert.strictEqual(await (await w.fire('fetch', { request: { url: w.HERE + '?fresh', method: 'GET', mode: 'navigate', destination: 'document' } })).text(), 'net'); assert.ok(w.state.gone && !Object.keys(w.stored).length);
  const off = worker(null, {}, { k: 1 }); await off.fire('install'); assert.ok(off.state.skipped); await off.fire('activate'); assert.ok(off.state.gone && !Object.keys(off.stored).length);
});

test('the desktop app keeps the page in its room', () => {
  const main = read(ROOT, 'apps/desktop/main.js'), { SUMS, layPage } = require('../../../apps/desktop/make.js');
  for (const line of ['contextIsolation: true', 'sandbox: true', 'nodeIntegration: false', 'webSecurity: true', 'requestSingleInstanceLock', "action: 'deny'"]) assert.ok(main.includes(line), line);
  assert.ok(!/preload|ipcMain/.test(main), 'the page has no way into the program'); for (const s of Object.values(SUMS)) assert.match(s, /^[0-9a-f]{64}$/);
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-lay-')); layPage(PAGE, path.join(dir, 'page')); const there = fs.readdirSync(path.join(dir, 'page')); assert.ok(there.includes('app.js') && !['sw.js', 'card.jpg', 'manifest.webmanifest'].some((f) => there.includes(f))); assert.ok(!read(dir, 'page/index.html').includes('manifest')); fs.rmSync(dir, { recursive: true });
});

/** apps/ios/RemiStudio/Bridge.js, with a page and an app that are only pretended. */
function bridge(kept, has = {}) {
  const box = { ...has }, said = []; class Storage { getItem(k) { return k in box ? box[k] : null; } setItem(k, v) { box[k] = String(v); } }
  class FileReader { readAsDataURL(b) { b.arrayBuffer().then((a) => { this.result = 'data:x;base64,' + Buffer.from(a).toString('base64'); this.onload(); }); } }
  const window = { webkit: { messageHandlers: { remi: { postMessage: async (m) => { said.push(m); return true; } } } } }, navigator = { audioSession: { type: 'auto' } };
  const code = read(IOS, 'RemiStudio/Bridge.js'); assert.strictEqual(code.split('/*KEPT*/null').length, 2);
  vm.runInNewContext(code.replace('/*KEPT*/null', kept ? JSON.stringify(kept) : 'null'), { window, navigator, localStorage: new Storage(), Storage, FileReader, setTimeout: (f) => { setTimeout(f, 5); return 1; }, clearTimeout() {}, console, Date, Math, Object, JSON, Promise });
  return { box, said, window, navigator, Storage };
}
test('iPhone: a file goes over in pieces and is whole again', async () => {
  const b = bridge(), bytes = require('crypto').randomBytes(2000001); assert.strictEqual(b.navigator.audioSession.type, 'playback'); await b.window.RemiShell.save('moss.zip', new Blob([bytes]));
  assert.strictEqual(b.said.length, 3); assert.deepStrictEqual(b.said.map((m) => m.last), [false, false, true]); assert.ok(b.said.every((m) => m.does === 'piece' && m.name === 'moss.zip' && m.id === b.said[0].id && /^[a-z0-9]+$/.test(m.id))); assert.ok(Buffer.concat(b.said.map((m) => Buffer.from(m.text, 'base64'))).equals(bytes));
});
test('iPhone: the second copy of the games comes back only when the shelf is empty', async () => {
  assert.strictEqual(bridge({ 'remi.games': '{"a":1}' }).box['remi.games'], '{"a":1}'); assert.strictEqual(bridge({ 'remi.games': 'old' }, { 'remi.games': 'mine' }).box['remi.games'], 'mine');
  const b = bridge(), s = new b.Storage(); s.setItem('remi.games', '{"b":2}'); s.setItem('remi.steps', 'long'); await new Promise((r) => setTimeout(r, 40)); const last = b.said.at(-1); assert.strictEqual(last.does, 'keep'); assert.deepStrictEqual(JSON.parse(last.text), { 'remi.games': '{"b":2}' });
});
test('iPhone: project, icon and page fit together', () => {
  const yml = read(IOS, 'project.yml'), swift = read(IOS, 'RemiStudio/Pages.swift') + read(IOS, 'RemiStudio/Studio.swift'); assert.ok(yml.includes('PRODUCT_BUNDLE_IDENTIFIER: tech.ghostchat.remi') && yml.includes('TARGETED_DEVICE_FAMILY: "1,2"'));
  assert.deepStrictEqual(size(path.join(IOS, 'RemiStudio/Assets.xcassets/AppIcon.appiconset/icon.png')), [1024, 1024, 2]); for (const w of ['"keep"', '"piece"', '"remi"', 'forResource: "Bridge"', '/*KEPT*/null']) assert.ok(swift.includes(w), w);
  const types = [...swift.matchAll(/"(\w+)": "[\w-]+\/[^"]+"/g)].map((m) => m[1]); for (const f of fs.readdirSync(PAGE, { recursive: true }).filter((f) => /\.\w+$/.test(f) && !/webmanifest$/.test(f))) assert.ok(types.includes(f.split('.').pop()), f);
});

/** install.sh on a Mac that is only pretended: small programs of the same names stand in front. */
function install(mac, words = []) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'remi-mac-')), bin = path.join(dir, 'bin'), at = path.join(dir, 'app'), said = path.join(dir, 'said'); fs.mkdirSync(bin); fs.mkdirSync(path.join(at, 'page'), { recursive: true });
  fs.copyFileSync(path.join(IOS, 'install.sh'), path.join(at, 'install.sh')); if (mac.page !== false) fs.writeFileSync(path.join(at, 'page/index.html'), '');
  const device = { result: { devices: [{ identifier: 'W-1', hardwareProperties: { deviceType: 'appleWatch', udid: 'w' }, connectionProperties: {}, deviceProperties: {} }].concat(mac.device || []) } };
  const tools = { uname: 'echo Darwin', 'xcode-select': 'echo ' + (mac.xcode || '/Applications/Xcode.app/Contents/Developer'), xcodegen: 'exit 0', security: mac.cert === false ? 'exit 1' : 'echo cert', openssl: '[ -n "$(cat)" ] && echo "subject=UID = X, CN = Apple Development: a@b (Q), OU = ABCDE12345, O = Me"', open: 'exit 0', ditto: `echo "ditto $*" >>${said}`,
    xcodebuild: `[ "$1" = "-version" ] && { echo Xcode 27; exit 0; }; echo "xcodebuild $*" >>${said}; ${mac.build || 'exit 0'}`, xcrun: `echo "xcrun $*" >>${said}; case "$*" in *"list devices"*) printf '%s' '${JSON.stringify(device)}' >"$5";; *launch*) exit ${mac.trusted === false ? 1 : 0};; esac`,
    plutil: `node -e 'let v = JSON.parse(require("fs").readFileSync(process.argv[3], "utf8")); for (const k of process.argv[1].split(".")) v = v === undefined || v === null ? undefined : v[k]; if (v === undefined) process.exit(1); console.log(v)' "$2" x "$6"` };
  for (const [n, body] of Object.entries(tools)) if (!(mac.without || []).includes(n)) fs.writeFileSync(path.join(bin, n), '#!/bin/bash\n' + body + '\n', { mode: 0o755 });
  const run = spawnSync('bash', [path.join(at, 'install.sh'), ...words], { encoding: 'utf8', env: { ...process.env, PATH: bin + ':' + process.env.PATH, HOME: dir, TEAM: '' } }), out = { text: run.stdout + run.stderr, status: run.status, did: fs.existsSync(said) ? fs.readFileSync(said, 'utf8') : '' }; fs.rmSync(dir, { recursive: true, force: true }); return out;
}
const pad = (more = {}) => ({ identifier: 'P-1', hardwareProperties: { deviceType: 'iPad', udid: 'UDID-1', reality: 'physical' }, connectionProperties: { transportType: 'wired', pairingState: 'paired', ...more }, deviceProperties: { name: 'My iPad', developerModeStatus: more.mode || 'enabled' } });
test('install.sh says what is missing, and puts it on the one that is plugged in', { skip: process.platform === 'win32' }, () => {
  const fine = install({ device: [pad()] }); assert.strictEqual(fine.status, 0, fine.text); assert.match(fine.text, /Found: My iPad[\s\S]*Done/); assert.match(fine.did, /-destination id=UDID-1 -allowProvisioningUpdates DEVELOPMENT_TEAM=ABCDE12345 build/); assert.match(fine.did, /install app --device P-1 .*Remi Studio\.app/);
  assert.match(install({ device: [pad()], trusted: false }).text, /VPN & Device Management/);
  for (const [mac, words] of [[{ page: false }, /folder 'page' is missing/], [{ xcode: '/Library/Developer/CommandLineTools' }, /Xcode is missing/], [{ without: ['xcodegen'] }, /brew install xcodegen/], [{}, /no iPhone or iPad/], [{ device: [pad({ pairingState: 'unpaired' })] }, /does not trust/], [{ device: [pad({ mode: 'disabled' })] }, /Developer Mode/],
    [{ device: [pad()], cert: false }, /Accounts/], [{ device: [pad()], build: 'echo "error: No Account for Team"; exit 65' }, /sign the app/]]) { const r = install(mac); assert.strictEqual(r.status, 1, r.text); assert.match(r.text, words); assert.match(r.text, /start this again/); }
});
