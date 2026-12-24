/* Remi Studio as an app for Mac, Windows and Linux: one window, and in it the page of web/remi, which lies inside the app. No internet is needed or used.
   The page is served under an address of its own, remi://studio/, so that it keeps its games in one place, whatever folder the app lies in.
   It gets no power over the computer: no Node, a closed sandbox, no way out but links that open in the browser. What it wants to save goes through the
   window of the system that asks where to. Built by make.js, tried by test/app.cjs. */
'use strict';
const { app, BrowserWindow, Menu, dialog, protocol, screen, session, shell } = require('electron'), fs = require('fs'), path = require('path');

const PAGE = path.join(__dirname, 'page'), HOME = 'remi://studio/', NAME = 'Remi Studio', MOST = 200000;      // letters of a game, as in page/app.js
const TYPES = { html: 'text/html; charset=utf-8', js: 'text/javascript; charset=utf-8', css: 'text/css; charset=utf-8', json: 'application/json', webmanifest: 'application/manifest+json', svg: 'image/svg+xml', png: 'image/png', jpg: 'image/jpeg', woff2: 'font/woff2', txt: 'text/plain; charset=utf-8', zip: 'application/zip' };
const RULES = "default-src 'none'; script-src 'self' blob: 'wasm-unsafe-eval'; worker-src 'self' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; media-src 'self' data: blob:; font-src 'self'; connect-src 'self' data: blob:; base-uri 'none'; form-action 'none'";
let win = null;

app.setName(NAME); app.setAppUserModelId('tech.ghostchat.remi');
app.commandLine.appendSwitch('enable-unsafe-swiftshader');                  // a computer without a graphics card paints slowly instead of not at all. "Unsafe" is meant for foreign pages; here is only ours
if (process.platform === 'darwin') app.commandLine.appendSwitch('use-mock-keychain');      // no secrets are kept here, so nobody shall be asked for the keychain's password
protocol.registerSchemesAsPrivileged([{ scheme: 'remi', privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true } }]);

// --- the window: as large and in the place where it was -----------------------------------------------------------------------------------
const kept = () => path.join(app.getPath('userData'), 'window.json');
function place() {
  let was = {}; try { was = JSON.parse(fs.readFileSync(kept(), 'utf8')); } catch { /* the first time */ }
  const room = screen.getPrimaryDisplay().workAreaSize, b = was.bounds, whole = b && ['x', 'y', 'width', 'height'].every((k) => Number.isFinite(b[k]));
  const seen = whole && screen.getAllDisplays().some(({ workArea: a }) => b.x < a.x + a.width - 80 && b.x + b.width > a.x + 80 && b.y >= a.y - 20 && b.y < a.y + a.height - 80);      // a screen may be gone since
  return { bounds: seen ? { x: b.x, y: b.y, width: b.width, height: b.height } : { width: Math.min(1360, room.width - 40), height: Math.min(860, room.height - 40) }, large: was.large === true };
}
function remember() {
  if (!win || win.isDestroyed()) return;
  try { fs.writeFileSync(kept(), JSON.stringify({ bounds: win.getNormalBounds(), large: win.isMaximized() })); } catch { /* then it opens as the first time */ }
}

const ours = (url) => url.startsWith(HOME);
const outside = (url) => { if (/^https:\/\//.test(url)) shell.openExternal(url); };

function open() {
  const { bounds, large } = place();
  win = new BrowserWindow({ ...bounds, minWidth: 380, minHeight: 520, title: NAME, backgroundColor: '#fff6e4', show: false, icon: process.platform === 'linux' ? path.join(__dirname, 'icon.png') : undefined,
    webPreferences: { contextIsolation: true, sandbox: true, nodeIntegration: false, webSecurity: true, webviewTag: false, spellcheck: false, navigateOnDragDrop: false, devTools: !app.isPackaged } });
  if (large) win.maximize();
  win.once('ready-to-show', () => win.show());
  let late = 0; for (const what of ['resize', 'move', 'maximize', 'unmaximize']) win.on(what, () => { clearTimeout(late); late = setTimeout(remember, 300); });
  win.on('close', remember); win.on('closed', () => { win = null; });
  win.on('page-title-updated', (e, title) => { e.preventDefault(); win.setTitle(title); });
  const page = win.webContents, falls = [];
  page.setWindowOpenHandler(({ url }) => { outside(url); return { action: 'deny' }; });
  page.on('will-navigate', (e) => { if (!ours(e.url)) { e.preventDefault(); outside(e.url); } });
  page.on('render-process-gone', (_, why) => {                              // the page is loaded anew; its games are kept as soon as they change
    if (why.reason === 'clean-exit' || !win) return;
    const now = Date.now(); falls.push(now);
    if (falls.filter((t) => now - t < 60000).length < 3) { page.reload(); return; }
    dialog.showErrorBox(NAME, 'Remi fell down three times in a minute. Your games are safe. Close other programs, then open Remi Studio again.'); app.quit();
  });
  win.loadURL(HOME + 'index.html');
}

function serve() {
  protocol.handle('remi', async (ask) => {
    const url = new URL(ask.url), name = decodeURIComponent(url.pathname).slice(1) || 'index.html', file = path.join(PAGE, name);
    if (url.host !== 'studio' || !file.startsWith(PAGE + path.sep)) return new Response('', { status: 404 });
    try {
      return new Response(await fs.promises.readFile(file), { headers: { 'content-type': TYPES[path.extname(file).slice(1)] || 'application/octet-stream', 'content-security-policy': RULES, 'x-content-type-options': 'nosniff', 'cache-control': 'no-cache' } });
    } catch { return new Response('', { status: 404 }); }
  });
  const all = session.defaultSession, may = (what) => ['fullscreen', 'clipboard-sanitized-write', 'persistent-storage'].includes(what);
  all.setPermissionRequestHandler((page, what, answer) => answer(may(what) && ours(page.getURL())));
  all.setPermissionCheckHandler((_, what, from) => may(what) && (from + '/').startsWith(HOME));
  all.webRequest.onBeforeRequest((ask, answer) => answer({ cancel: !/^(remi|blob|data|devtools|chrome-extension):/.test(ask.url) }));      // nothing goes out, nothing comes in
  all.on('will-download', (_, item) => {
    const name = path.basename(item.getFilename()) || 'game', end = path.extname(name).slice(1);
    item.setSaveDialogOptions({ title: 'Save', defaultPath: path.join(app.getPath('downloads'), name), filters: [{ name: end === 'zip' ? 'Zip' : 'Game of Remi Studio', extensions: [end || '*'] }] });
    item.once('done', (_e, how) => { if (how === 'interrupted') dialog.showErrorBox(NAME, 'The file could not be saved. Is there room on the disk? Try another place.'); });
  });
}

// --- the menu: it presses the buttons of the page, so there is one way to do each thing -----------------------------------------------------
const run = (code) => { if (win) win.webContents.executeJavaScript(code, true).catch(() => {}); };
const press = (id) => () => run(`document.getElementById('${id}').click()`), show = (tool) => () => run(`Remi.app.open('${tool}')`);
/** In a box Undo is meant for the letters, everywhere else for the game. */
const step = (what) => () => run(`(function (e) { if (/^(INPUT|TEXTAREA)$/.test(e.tagName) && e.type !== 'range') document.execCommand('${what}'); else document.getElementById('${what}').click(); })(document.activeElement)`);
async function openGame() {
  if (!win) return;
  const { filePaths: [file] } = await dialog.showOpenDialog(win, { title: 'Open a game', properties: ['openFile'], filters: [{ name: 'Game of Remi Studio', extensions: ['json', 'txt'] }] });
  if (!file) return;
  let text = ''; try { if (fs.statSync(file).size > MOST) throw new Error('too big'); text = fs.readFileSync(file, 'utf8'); } catch { /* he says that he can't read it */ }
  run(`Remi.app.openText(${JSON.stringify(text)})`);
}
function licences() {
  shell.openPath(path.join(process.resourcesPath, 'LICENSES.chromium.html'));      // of Electron and all that is in it; the page's own ones stand in "Who Made What"
}
function menu() {
  const mac = process.platform === 'darwin', line = { type: 'separator' };
  return Menu.buildFromTemplate([
    ...(mac ? [{ role: 'appMenu' }] : []),
    { label: '&File', submenu: [{ label: 'New Game', accelerator: 'CmdOrCtrl+N', click: press('new') }, { label: 'Open a Game…', accelerator: 'CmdOrCtrl+O', click: openGame }, line,
      { label: 'Save, Share, Take Along…', accelerator: 'CmdOrCtrl+S', click: show('keep') }, line, mac ? { role: 'close' } : { role: 'quit' }] },
    { label: '&Edit', submenu: [{ label: 'Undo', accelerator: 'CmdOrCtrl+Z', click: step('undo') }, { label: 'Redo', accelerator: mac ? 'Cmd+Shift+Z' : 'Ctrl+Y', click: step('redo') }, line,
      { role: 'cut' }, { role: 'copy' }, { role: 'paste' }, { role: 'selectAll' }] },
    { label: '&View', submenu: [{ label: 'Play', accelerator: 'CmdOrCtrl+Return', click: press('play') }, line, { role: 'zoomIn' }, { role: 'zoomOut' }, { role: 'resetZoom' }, line, { role: 'togglefullscreen' }] },
    ...(mac ? [{ role: 'windowMenu' }] : []),
    { role: 'help', submenu: [{ label: 'Who Made What', click: press('credits') }, { label: 'Licences of the App', click: licences }] }
  ]);
}
if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => { if (!win) { open(); return; } if (win.isMinimized()) win.restore(); win.show(); win.focus(); });
  app.on('web-contents-created', (_, page) => { page.on('will-attach-webview', (e) => e.preventDefault()); });
  app.on('window-all-closed', () => { if (process.platform !== 'darwin') app.quit(); });
  app.on('activate', () => { if (!win && app.isReady()) open(); });
  app.whenReady().then(() => { app.setAboutPanelOptions({ applicationName: NAME, applicationVersion: app.getVersion(), copyright: 'Made with Godot Engine and Electron.' }); serve(); Menu.setApplicationMenu(menu()); open(); });
}
