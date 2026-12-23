// tools/setup.mjs: one command puts everything the studio needs on a computer, from addresses and sums that stand in this repository.
'use strict';
const test = require('node:test'), assert = require('node:assert/strict'), fs = require('fs'), os = require('os'), path = require('path'), zlib = require('zlib'), crypto = require('crypto');
const { spawnSync } = require('child_process');
const TOOL = path.join(__dirname, '../../tools/setup.mjs');
const load = () => import(TOOL);
const sum = (b) => crypto.createHash('sha512').update(b).digest('hex');

/** A small zip as Godot's are: local parts, the list, the end. */
function zip(files) {
  const parts = [], list = []; let at = 0;
  for (const [name, bytes, packed = true, mode = 0o644] of files) {
    const n = Buffer.from(name), body = packed ? zlib.deflateRawSync(bytes) : bytes, head = Buffer.alloc(30), row = Buffer.alloc(46);
    head.writeUInt32LE(0x04034b50, 0); head.writeUInt16LE(packed ? 8 : 0, 8); head.writeUInt32LE(body.length, 18); head.writeUInt32LE(bytes.length, 22); head.writeUInt16LE(n.length, 26); head.writeUInt16LE(5, 28);
    row.writeUInt32LE(0x02014b50, 0); row.writeUInt16LE(packed ? 8 : 0, 10); row.writeUInt32LE(body.length, 20); row.writeUInt32LE(bytes.length, 24); row.writeUInt16LE(n.length, 28); row.writeUInt32LE((mode << 16) >>> 0, 38); row.writeUInt32LE(at, 42);
    parts.push(head, n, Buffer.alloc(5), body); list.push(row, n); at += 35 + n.length + body.length;
  }
  const dir = Buffer.concat(list), end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(files.length, 8); end.writeUInt16LE(files.length, 10); end.writeUInt32LE(dir.length, 12); end.writeUInt32LE(at, 16);
  return Buffer.concat([...parts, dir, end]);
}

test('one file comes out of a huge pack without the rest being fetched', async () => {
  const { pick } = await load();
  const big = crypto.randomBytes(400000), pack = zip([['templates/other.zip', big, false], ['templates/web.zip', Buffer.from('the web template'.repeat(50))], ['templates/last.zip', big, false]]);
  let taken = 0;
  const part = (from, to) => { taken += to - from; return pack.subarray(from, to); };
  assert.equal(String(pick(part, pack.length, 'templates/web.zip')), 'the web template'.repeat(50));
  assert.ok(taken < 300000, `${taken} of ${pack.length} bytes`);
  assert.throws(() => pick(part, pack.length, 'templates/none.zip'), /is not in it/);
});

test('what came is only kept with the right sum', async () => {
  const { checked } = await load();
  const good = Buffer.from('godot');
  assert.equal(checked(good, sum(good), 'Godot'), good);
  assert.throws(() => checked(Buffer.from('godOt'), sum(good), 'Godot'), /Godot is not the file we know/);
});

test('every download has an official address and a full sum, for the three systems', async () => {
  const { WANTED, VERSION } = await load();
  assert.deepEqual(Object.keys(WANTED.godot).sort(), ['darwin-arm64', 'darwin-x64', 'linux-arm64', 'linux-x64', 'win32-x64']);
  for (const w of [...Object.values(WANTED.godot), WANTED.web]) {
    assert.match(w.url, new RegExp(`^https://github\\.com/godotengine/godot/releases/download/${VERSION}-stable/`));
    assert.match(w.sha512, /^[0-9a-f]{128}$/);
  }
  assert.equal(fs.readFileSync(path.join(__dirname, '../../.github/workflows/proof-checks.yml'), 'utf8').includes(`GODOT_VERSION: ${VERSION}-stable`), true, 'the same Godot as our checks use');
});

test('it says what is there and changes nothing with `look`', () => {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), 'setup-'));
  const run = spawnSync(process.execPath, [TOOL, 'look'], { encoding: 'utf8', env: { PATH: path.dirname(process.execPath), HOME: home } });
  assert.match(run.stdout, /missing +Godot 4\.7\.2/);
  assert.match(run.stdout, /missing +web template/);
  assert.equal(run.status, 1);
  assert.deepEqual(fs.readdirSync(home), []);
  fs.rmSync(home, { recursive: true });
});

test('a word it does not know changes nothing and shows the words', () => {
  const run = spawnSync(process.execPath, [TOOL, 'gdoot'], { encoding: 'utf8' });
  assert.equal(run.status, 2);
  assert.match(run.stdout, /look .*godot .*web .*pictures/s);
});
