#!/usr/bin/env node
// The film on /connect:  node web/remi/tools/connect_film/make.mjs <a new folder>      about two minutes; writes page/connect/film.mp4 and film.jpg
// 1. A real round: the calls below go to tools/godot/server.mjs as an AI app sends them. Their answers and times stand in the film as they were.
// 2. The game that came out of it is filmed while its own test player plays.   3. film.html puts both together, picture by picture.
// Needs Godot 4.7, Playwright, ffmpeg, and on a Linux machine without a screen xvfb-run.
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url)), STUDIO = path.resolve(HERE, '../../../..'), PAGE = path.join(STUDIO, 'web/remi/page'), OUT = path.resolve(process.argv[2] || '');
if (!process.argv[2] || fs.existsSync(OUT)) { console.error('make.mjs <a folder that is not there yet>'); process.exit(1); }
const GAMES = path.join(OUT, 'games'), GAME = path.join(GAMES, 'dark-castle'); fs.mkdirSync(GAMES, { recursive: true });
const CUTS = [[30, 264], [640, 836], [1290, 1410]];            // steps of the test player's run: up to the first fight, the wings, one more fight

// --- 1. the round
const app = spawn(process.execPath, [path.join(STUDIO, 'tools/godot/server.mjs')], { cwd: '/', env: { ...process.env, REMI_GAMES: GAMES }, stdio: ['pipe', 'pipe', 'inherit'] }), waiting = new Map(); let rest = '', id = 0;
app.stdout.on('data', (d) => { rest += d; const lines = rest.split('\n'); rest = lines.pop(); for (const l of lines) { const m = JSON.parse(l); waiting.get(m.id)?.(m); } });
const ask = (method, params) => new Promise((done) => { waiting.set(++id, done); app.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n'); });
await ask('initialize', { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 'film', version: '1' } }); app.stdin.write('{"jsonrpc":"2.0","method":"notifications/initialized"}\n');
async function call(name, args) {
  const from = Date.now(), { result } = await ask('tools/call', { name, arguments: args }), text = result.content.filter((c) => c.type === 'text').map((c) => c.text).join('\n'), pic = result.content.find((c) => c.type === 'image');
  if (result.isError) throw new Error(`${name}: ${text}`); if (pic) fs.writeFileSync(path.join(OUT, 'shot.png'), Buffer.from(pic.data, 'base64')); return { text, s: (Date.now() - from) / 1000 };
}
const time = (...all) => `${all.reduce((n, a) => n + a.s, 0).toFixed(1)} s`, project = GAME, rows = [];
rows.push(['studio new', 'a castle with joined rooms', time(await call('studio', { op: 'new', kind: 'castle', folder: 'dark-castle', title: 'Dark Castle' }))]);
const data = path.join(GAME, 'game/data.gd'); let text = fs.readFileSync(data, 'utf8');
for (const [a, b] of [['WEAPON: String = "saber"', 'WEAPON: String = "hammer"'], ['"run_speed": 5.75', '"run_speed": 6.5']]) { if (!text.includes(a)) throw new Error('data.gd has no ' + a); text = text.replace(a, b); } fs.writeFileSync(data, text); rows.push(['game/data.gd', 'hammer, run speed 5.75 to 6.5', '']);
const read = await call('script', { op: 'check', project, match: 'game/**' }); if (!/^No errors/.test(read.text)) throw new Error(read.text); rows.push(['script check', 'no errors', time(read)]);
const won = await call('test', { op: 'run', project, words: 'play' }); if (!/^All green/.test(won.text)) throw new Error(won.text); rows.push(['test run play', 'the test player wins', time(won)]);
const start = await call('game', { op: 'start', project }), step = await call('game', { op: 'step', project, n: 40 }), shot = await call('game', { op: 'shot', project }); rows.push(['game start, shot', 'a picture', time(start, step, shot)]);
await call('game', { op: 'stop', project }); app.stdin.end(); console.log(rows.map((r) => r.join('   ')).join('\n'));

// --- 2. the test player, two pictures out of four steps; what is not kept is not painted
fs.writeFileSync(path.join(GAME, 'film.gd'), `extends SceneTree
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	GameMain.settings_file = "user://film.cfg"
	var g: Node = load("res://game/main.tscn").instantiate()
	root.add_child(g)
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps 60
	for i in 20: await physics_frame
	g.start()
	var bot: RefCounted = load("res://tests/bot.gd").new(g.room)
	g.room.hero.control = bot.think
	DirAccess.make_dir_recursive_absolute("res://film")
	var cuts: Array = ${JSON.stringify(CUTS)}
	for i in int(cuts[-1][1]) + 1:
		var kept: bool = i % 2 == 0 and cuts.any(func(c: Array) -> bool: return i >= c[0] and i <= c[1])
		RenderingServer.render_loop_enabled = kept
		await physics_frame
		await process_frame
		if kept:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://film/%05d.png" % i)
	quit()
`);
const godot = [process.env.GODOT || 'godot', '--rendering-driver', 'opengl3', '--audio-driver', 'Dummy', '--resolution', '960x540', '--fixed-fps', '60', '--path', GAME, '-s', 'film.gd'], blind = process.platform === 'linux' && !process.env.DISPLAY;
if (blind) godot.unshift('xvfb-run', '-a', '-s', '-screen 0 960x540x24');
spawnSync(godot[0], godot.slice(1), { stdio: ['ignore', 'ignore', 'inherit'] }); const steps = CUTS.flatMap(([a, b]) => Array.from({ length: (b - a) / 2 + 1 }, (_, i) => a + i * 2));
for (const i of steps) if (!fs.existsSync(path.join(GAME, 'film', String(i).padStart(5, '0') + '.png'))) throw new Error(`step ${i} was not painted`);

// --- 3. together
const TYPES = { '.html': 'text/html', '.svg': 'image/svg+xml', '.png': 'image/png', '.woff2': 'font/woff2' }, roots = { film: HERE, page: PAGE, out: OUT };
const server = http.createServer((q, r) => { const [, where, ...more] = decodeURIComponent(q.url.split('?')[0]).split('/'); fs.readFile(path.join(roots[where] || HERE, ...more), (e, b) => { r.writeHead(e ? 404 : 200, { 'content-type': TYPES[path.extname(q.url)] || 'text/plain' }); r.end(b); }); }); await new Promise((r) => server.listen(0, r));
const { chromium } = createRequire(import.meta.url)('playwright'), browser = await chromium.launch(), HANDS = 4; fs.mkdirSync(path.join(OUT, 'f'));
await Promise.all(Array.from({ length: HANDS }, async (_, k) => {
  const p = await browser.newPage({ viewport: { width: 960, height: 960 } }); await p.addInitScript((d) => { window.FILM = d; }, { rows, steps }); await p.goto(`http://localhost:${server.address().port}/film/film.html`); await p.waitForFunction('window.ready');
  const n = Math.floor(await p.evaluate('ALL') * 30); for (let i = k; i < n; i += HANDS) { await p.evaluate((t) => paint(t), i / 30); await p.screenshot({ path: path.join(OUT, 'f', String(i).padStart(4, '0') + '.jpg'), type: 'jpeg', quality: 95 }); }
}));
await browser.close(); server.close(); const into = path.join(PAGE, 'connect');
for (const args of [['-framerate', '30', '-i', path.join(OUT, 'f/%04d.jpg'), '-c:v', 'libx264', '-preset', 'slow', '-crf', '25', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', path.join(into, 'film.mp4')], ['-i', path.join(OUT, 'f/0400.jpg'), '-q:v', '4', path.join(into, 'film.jpg')]]) { const r = spawnSync('ffmpeg', ['-y', '-loglevel', 'error', ...args], { stdio: 'inherit' }); if (r.status !== 0) process.exit(1); }
console.log(`${into}/film.mp4  ${(fs.statSync(path.join(into, 'film.mp4')).size / 1e6).toFixed(1)} MB. LOOK at it.`);
