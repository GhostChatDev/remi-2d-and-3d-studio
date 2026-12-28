/* Which app, which computer: the line that belongs to it. The apps and what one does after are the same as in tools/connect.js (tests/connect.test.js compares them). */
(function (root) {
  'use strict';
  var APPS = {
    'claude-code': ['Claude Code', 'Start claude in the folder where your game shall live. /mcp shows remi.'],
    'claude-desktop': ['Claude Desktop', 'Quit Claude completely and open it again.'],
    cursor: ['Cursor', 'Open Cursor again, and the folder where your game shall live.'],
    codex: ['Codex', 'Start codex in the folder where your game shall live.'],
    gemini: ['Gemini CLI', 'Start gemini in the folder where your game shall live. /mcp shows remi.'],
    vscode: ['VS Code', 'Open VS Code again, and the folder where your game shall live. The tools are there in Agent mode.'],
    windsurf: ['Windsurf', 'Open Windsurf again.']
  };
  var FROM = 'https://remi.ghostchat.tech/connect.js', SYSTEMS = { mac: ['Mac or Linux', 'the Terminal', 'curl -fsSL '], windows: ['Windows', 'PowerShell', 'irm '] };
  function line(app, system) { return SYSTEMS[system][2] + FROM + ' | node - ' + app; }
  if (typeof module !== 'undefined' && module.exports) { module.exports = { APPS: APPS, SYSTEMS: SYSTEMS, line: line }; return; }

  var by = function (id) { return document.getElementById(id); }, app = 'claude-code', system = /Win/.test(navigator.platform || navigator.userAgent) ? 'windows' : 'mac', late;
  try { var p = JSON.parse(localStorage.getItem('remi.prefs')); var dark = p && p.dark !== undefined ? p.dark : matchMedia('(prefers-color-scheme: dark)').matches; } catch (e) { dark = matchMedia('(prefers-color-scheme: dark)').matches; }
  document.documentElement.dataset.theme = dark ? 'dark' : 'light'; document.querySelector('meta[name=theme-color]').content = dark ? '#10241f' : '#fff6e4';
  function show() { by('command').textContent = line(app, system); by('where').textContent = 'Paste it into ' + SYSTEMS[system][1] + ' and press Enter. It says what it will do and asks you first.'; by('after').textContent = 'Then: ' + APPS[app][1]; }
  function chips(box, all, now, pick) {
    var names = Object.keys(all), made = names.map(function (id) { var b = document.createElement('button'); b.type = 'button'; b.setAttribute('role', 'radio'); b.textContent = all[id][0]; b.addEventListener('click', function () { pick(id); mark(id); show(); }); box.append(b); return b; });
    function mark(id) { made.forEach(function (b, i) { b.setAttribute('aria-checked', names[i] === id); b.tabIndex = names[i] === id ? 0 : -1; }); }
    box.addEventListener('keydown', function (e) { var d = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key]; if (!d) return; e.preventDefault(); var to = made[(made.indexOf(document.activeElement) + d + made.length) % made.length]; to.focus(); to.click(); });
    mark(now);
  }
  chips(by('apps'), APPS, app, function (id) { app = id; }); chips(by('systems'), SYSTEMS, system, function (id) { system = id; }); show();
  by('away').hidden = !(matchMedia('(pointer: coarse)').matches && !matchMedia('(any-pointer: fine)').matches);

  function toast(t) { by('toast').textContent = t; by('toast').classList.add('on'); clearTimeout(late); late = setTimeout(function () { by('toast').classList.remove('on'); }, 2200); }
  function mark(e) { var r = document.createRange(), s = getSelection(); r.selectNodeContents(e); s.removeAllRanges(); s.addRange(r); toast('Marked. Copy it with your keys.'); }
  document.querySelectorAll('.copy').forEach(function (b) { b.addEventListener('click', function () { var e = by(b.dataset.of); if (!navigator.clipboard) return mark(e); navigator.clipboard.writeText(e.textContent).then(function () { toast('Copied'); }, function () { mark(e); }); }); });

  // The film runs by itself only where nobody asked for less motion.
  var film = by('film'), hold = by('hold');
  function face() { var on = !film.paused; hold.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="' + (on ? 'M6 4h4v16H6zM14 4h4v16h-4z' : 'M7 4l13 8-13 8z') + '"/></svg>'; hold.setAttribute('aria-label', on ? 'Stop the film' : 'Play the film'); }
  film.addEventListener('play', face); film.addEventListener('pause', face); hold.addEventListener('click', function () { if (film.paused) film.play(); else film.pause(); }); face();
  if (!matchMedia('(prefers-reduced-motion: reduce)').matches) film.play().catch(function () { /* the button is there */ });
})(typeof globalThis !== 'undefined' ? globalThis : this);
