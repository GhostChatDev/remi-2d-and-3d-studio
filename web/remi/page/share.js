/* Keep and share: a file down and up, the text, the game as a page in a zip, the order for an agent. Nothing leaves this browser by itself. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {};
  var slug = function (name) { return name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'my-game'; };
  /** remi.json as text: easy to read, and each pose of an own move on one line, for there are many numbers in it. */
  function text(now) {
    var poses = Object.keys(now.moves).map(function (clip) { return '  "' + clip + '": [\n' + now.moves[clip].map(function (k) { return '   ' + JSON.stringify(k); }).join(',\n') + '\n  ]'; });
    return JSON.stringify(Object.assign({}, now, { moves: {} }), null, 1).replace(/\[\s+(-?\d+),\s+(-?\d+)\s+\]/g, '[$1, $2]').replace('\n "moves": {}', function (empty) { return poses.length ? '\n "moves": {\n' + poses.join(',\n') + '\n }' : empty; }) + '\n';
  }

  /** Our own apps (apps/) say themselves where a file goes: RemiShell.save(name, blob). */
  function down(name, blob) {
    if (root.RemiShell && root.RemiShell.save) { root.RemiShell.save(name, blob); return; }
    var a = document.createElement('a'), url = URL.createObjectURL(blob);
    a.href = url; a.download = name; document.body.appendChild(a); a.click(); a.remove();
    setTimeout(function () { URL.revokeObjectURL(url); }, 60000);
  }
  /** True when it lies in the clipboard. Some pages may not write there: then the text is shown to be copied by hand. */
  function copy(words) {
    if (!navigator.clipboard || !navigator.clipboard.writeText) return Promise.resolve(false);
    return navigator.clipboard.writeText(words).then(function () { return true; }, function () { return false; });
  }

  /** brief: without the poses of own moves, where the whole text would not fit. */
  function order(now, wishes, brief) {
    var own = Object.keys(now.moves).map(function (clip) { return Remi.choices.table()[clip].name; });
    if (brief) { now = Object.assign({}, now, { moves: {} }); delete now.things; }
    return ['Build this game further. It was begun in Remi Game Studio; the text at the end (remi.json) holds every choice: name, hero, colours, own moves, own sounds, room, feel and tune.', '',
      '1. Save the text at the end as remi.json.' + (brief && own.length ? ' The hero has moves of his own that are too long for this text: ' + own.join(', ') + '. Ask for the file from Remi Game Studio (Keep, Save the file) and take that one instead.' : ''),
      '2. In the game studio repository, make the whole Godot 4.7 project from it:',
      '   godot --headless -s tools/studio.gd -- new ' + Remi.choices.kind(now) + ' ../' + slug(now.name) + ' "' + now.name + '" from=remi.json',
      '3. In the new folder read AGENTS.md, then run: godot --headless -s tools/studio.gd -- check',
      '   Everything has to be green before and after your work. Never weaken a test.',
      wishes && wishes.length ? '4. Then build what was asked for and Remi Game Studio could not do:\n' + wishes.map(function (w) { return '   - ' + w; }).join('\n') : now.gun ? '4. Then ask what the game should get next: another foe, a second gun, a story?' : now.halls ? '4. Then ask what the game should get next: more rooms, a third skill, a lord who guards the light?' : now.bout ? '4. Then ask what the game should get next: a second rival, a lesson, two players?' : '4. Then ask what the game should get next: a second room, a boss, a story?',
      '5. Keep the feel numbers as they are unless asked. Show pictures of what you changed.', '', 'remi.json:', '```json', text(now).trim(), '```', ''].join('\n');
  }

  function html(now) {
    var frog = document.querySelector('#mascot svg.remi').cloneNode(true), name = now.name.replace(/&/g, '&amp;').replace(/</g, '&lt;');
    frog.setAttribute('data-pose', 'wave'); frog.querySelectorAll('.remi-pupil').forEach(function (p) { p.removeAttribute('style'); });
    return '<!DOCTYPE html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n<title>' + name + '</title>\n<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover, user-scalable=no">\n<style>\n' +
      'html,body{margin:0;height:100%;background:#07070c;color:#fff3d9;font:500 16px/1.4 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;overflow:hidden;touch-action:none}\n' +
      '#frame{position:fixed;inset:0;margin:auto;width:min(100vw,177.78vh);width:min(100dvw,177.78dvh);aspect-ratio:16/9}\n@media(orientation:portrait) and (pointer:coarse){#frame{margin-top:max(12vh,env(safe-area-inset-top))}}\n#anew{position:fixed;top:max(10px,env(safe-area-inset-top));right:max(10px,env(safe-area-inset-right));display:none;width:44px;height:44px;align-items:center;justify-content:center;border:0;border-radius:50%;background:rgba(16,36,31,.55);color:#fff3d9}.touch #anew{display:flex}#anew svg{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}\n.thumb.want{border-color:#ffd15c;box-shadow:0 0 0 6px rgba(255,209,92,.28),0 0 26px rgba(255,209,92,.75);animation:want .8s ease-in-out infinite alternate}@keyframes want{to{background:rgba(255,209,92,.6);color:#10241f}}\n' +
      'canvas{width:100%;height:100%;display:block;outline:none}\n#wait{position:fixed;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:16px;background:#fff6e4;color:#17352f;text-align:center;padding:24px}\n#wait svg{width:200px;height:195px}\nh1{margin:0;font-size:28px}\n#wait p{margin:0;max-width:34em}\n' +
      '#bar{width:260px;height:10px;border-radius:5px;background:#ddf1d5;overflow:hidden}#bar i{display:block;height:100%;width:0;background:#1f7a58}\n[hidden]{display:none!important}\n.thumb{position:fixed;touch-action:none;display:none;align-items:center;justify-content:center;border:2px solid rgba(255,243,217,.55);border-radius:50%;background:rgba(16,36,31,.42);color:#fff3d9;font:700 14px system-ui,sans-serif;user-select:none;-webkit-user-select:none}.thumb.down{background:#4db87a;color:#10241f}.touch .thumb{display:flex}\n.thumb svg{width:26px;height:26px;fill:none;stroke:currentColor;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}\n' +
      '#made{position:fixed;right:10px;bottom:6px;font-size:12px;opacity:.55}\n[data-kind=endless-run] .thumb:not([data-act=jump]):not([data-act=attack]){display:none}\n' +
      '.thumb .cuts,.thumb:is([data-act=shoot],[data-act=special]){display:none}.touch[data-kind=duel] .thumb:is([data-act=shoot],[data-act=special]){display:flex}.touch[data-kind=side-action] .thumb[data-act=special]{display:flex;width:62px!important;height:62px!important;bottom:calc(var(--low) + 108px)!important;right:calc(max(18px,env(safe-area-inset-right)) + 97px)!important;font-size:13px}.touch[data-kind=duel] .thumb.ring{display:block;background:rgba(16,36,31,0.34);color:#fff3d9}[data-kind=duel] .thumb:is([data-act=left],[data-act=right],[data-act=up],[data-act=down],[data-act=jump]),[data-kind=duel] .thumb .hits{display:none}[data-kind=duel] .thumb .cuts{display:inline}[data-kind=duel] .thumb:is([data-act=attack],[data-act=dash]){width:76px !important;height:76px !important;bottom:calc(var(--low) + 10px) !important;right:max(18px,env(safe-area-inset-right)) !important}[data-kind=duel] .thumb[data-act=dash]{right:calc(max(18px,env(safe-area-inset-right)) + 86px) !important}@media (orientation:landscape) and (max-height:500px){[data-kind=duel] .thumb:is([data-act=attack],[data-act=dash],[data-act=shoot],[data-act=special]){--side:max(14px,env(safe-area-inset-right));width:min(64px,17.5vh) !important;height:min(64px,17.5vh) !important;bottom:max(3px,env(safe-area-inset-bottom) / 2) !important}[data-kind=duel] .thumb[data-act=attack]{right:var(--side) !important}[data-kind=duel] .thumb[data-act=dash]{right:calc(var(--side) + 148px) !important}[data-kind=duel] .thumb[data-act=shoot]{right:calc(var(--side) + 222px) !important}[data-kind=duel] .thumb[data-act=special]{right:calc(var(--side) + 74px) !important}[data-kind=duel] .thumb.ring{width:132px !important;height:132px !important;bottom:max(3px,env(safe-area-inset-bottom) / 2) !important}}\n' +
      '.thumb.ring,.thumb .shoots{display:none}[data-kind=run-shoot] .thumb .shoots{display:inline}.touch[data-kind=run-shoot] .thumb.ring{display:block;background:rgba(16,36,31,.34);color:#fff3d9}[data-kind=run-shoot] .thumb:is([data-act=left],[data-act=right],[data-act=up],[data-act=down]),[data-kind=run-shoot] .thumb .hits{display:none}\n' +
      '.thumb.ring i{position:absolute;width:26px;height:26px;inset:0;margin:auto;opacity:.75}.thumb.ring i:nth-child(1){left:-104px}.thumb.ring i:nth-child(2){right:-104px}.thumb.ring i:nth-child(3){top:-104px}.thumb.ring i:nth-child(4){bottom:-104px}.thumb.ring[data-way~=left] i:nth-child(1),.thumb.ring[data-way~=right] i:nth-child(2),.thumb.ring[data-way~=up] i:nth-child(3),.thumb.ring[data-way~=down] i:nth-child(4){color:#ffd15c;opacity:1}\n' +
      '@media(orientation:landscape) and (max-height:500px){[data-kind=run-shoot] .thumb:is([data-act=jump],[data-act=attack],[data-act=dash]){--side:max(14px,env(safe-area-inset-right));width:min(64px,17.5vh)!important;height:min(64px,17.5vh)!important;bottom:max(3px,env(safe-area-inset-bottom)/2)!important}[data-kind=run-shoot] .thumb[data-act=jump]{right:var(--side)!important}[data-kind=run-shoot] .thumb[data-act=attack]{right:calc(var(--side) + 74px)!important}[data-kind=run-shoot] .thumb[data-act=dash]{right:calc(var(--side) + 148px)!important}[data-kind=run-shoot] .thumb.ring{width:132px!important;height:132px!important;bottom:max(3px,env(safe-area-inset-bottom)/2)!important}.thumb.ring i:nth-child(1){left:-84px}.thumb.ring i:nth-child(2){right:-84px}.thumb.ring i:nth-child(3){top:-84px}.thumb.ring i:nth-child(4){bottom:-84px}}\n</style>\n</head>\n<body data-kind="' + Remi.choices.kind(now) + '">\n<div id="frame"><canvas id="canvas" tabindex="0" width="960" height="540"></canvas></div>\n<div id="pad"></div>\n<button id="anew" type="button" aria-label="From the start">' + Remi.icon('again') + '</button>\n<div id="wait">' + frog.outerHTML + '<h1>' + name + '</h1><div id="bar"><i></i></div><p id="says">One moment, the lamps are being lit.</p></div>\n<div id="made">Made with Godot Engine</div>\n' +
      '<script src="game/start.js"></script>\n<script src="game/icons.js"></script>\n<script src="game/loader.js"></script>\n<script src="game/play.js"></script>\n</body>\n</html>\n';
  }

  /** Runs in the page of the game itself, see the zip. */
  function player() {
    var by = function (id) { return document.getElementById(id); }, parts = ['worklets', 'game', 'engine'], n = 0;
    var bad = function (e) { by('says').textContent = (e && e.plain ? e.message : 'Oops, the game did not begin. Load this page again; if it still does not, try another browser.'); by('wait').querySelector('svg').setAttribute('data-pose', 'oops'); if (window.console) console.warn(e); };
    var next = function () {
      if (n < parts.length) { var s = document.createElement('script'); s.src = 'game/' + parts[n++] + '.js'; s.onload = function () { by('bar').firstChild.style.width = n * 25 + '%'; next(); }; s.onerror = bad; document.head.appendChild(s); return; }
      Remi.game.open({ canvas: by('canvas'), start: Remi.start, studio: false, onProgress: function () { by('bar').firstChild.style.width = '90%'; }, onEvent: function () {} })
        .then(function () { by('wait').hidden = true; Remi.game.fit(by('canvas')); by('canvas').focus(); }).catch(bad);
    };
    Remi.game.pad(by('pad'), Remi.game.send);
    by('canvas').addEventListener('pointerdown', function (e) { by('canvas').focus(); if (e.pointerType === 'touch') Remi.game.send({ do: 'tap' }); });
    by('anew').addEventListener('click', function () { Remi.game.send({ do: 'again' }); by('canvas').focus(); });
    next();
  }

  /** The whole game as a zip: open index.html in it and play, also without any net. */
  function zip(now, onStep) {
    var enc = new TextEncoder(), get = function (f) { return fetch(f).then(function (r) { if (!r.ok) throw new Error(f + ' did not come'); return r.arrayBuffer(); }).then(function (b) { return new Uint8Array(b); }); };
    var word = function (f) { return get(f).then(function (b) { return new TextDecoder().decode(b); }); }, none = function () {};
    var packed = function (o) { return enc.encode('Remi.packed = Remi.packed || {};\n' + Object.keys(o).map(function (k) { return 'Remi.packed[' + JSON.stringify(k) + '] = "' + Remi.zip.base64(o[k]) + '";\n'; }).join('')); };
    var who = Remi.heroOf(now);
    onStep('I pick up the pieces.');
    return Promise.all([Remi.game.get('engine', none), Remi.game.get('game', none), get('game/godot.js'), get('game/godot.audio.worklet.js'), get('game/godot.audio.position.worklet.js'), word('loader.js'), word('icons.js'), word('licences.txt'), now.sound.tune === 'none' ? null : Remi.game.get('tunes/' + now.sound.tune, none), Remi.game.get('heroes/' + who, none), Remi.game.get('heroes/' + who + '.png', none)]).then(function (p) {
      onStep('I fold them small. This takes a few seconds.');
      return new Promise(function (go) { setTimeout(go, 60); }).then(function () {
        var files = [['index.html', enc.encode(html(now))], ['game/start.js', enc.encode('var Remi = { sizes: ' + JSON.stringify({ engine: Remi.sizes.engine, game: Remi.sizes.game }) + ', start: ' + JSON.stringify(now) + ' };\n')], ['game/icons.js', enc.encode(p[6])], ['game/loader.js', enc.encode(p[5])], ['game/play.js', enc.encode('(' + player.toString() + ')();\n')],
          ['game/worklets.js', packed({ 'godot.audio.worklet.js': p[3], 'godot.audio.position.worklet.js': p[4] })], ['game/engine.js', packed({ engine: p[0] })], ['game/game.js', packed(Object.assign({ game: p[1], ['heroes/' + who]: p[9], ['heroes/' + who + '.png']: p[10] }, p[8] && { ['tunes/' + now.sound.tune]: p[8] }))], ['game/godot.js', p[2]],
          ['remi.json', enc.encode(text(now))], ['LICENCES.txt', enc.encode(p[7])],
          ['READ ME.txt', enc.encode(now.name + '\n\nUnpack the zip, then open index.html in a browser. It also works without the internet.\n\nFor a game site like itch.io: load the zip up as it is, do not unpack it.\nChoose HTML as the kind of project, tick "This file will be played in the browser",\nset the size to 960 x 540, and tick the buttons for fullscreen and for phones.\nFor any other place for web pages: unpack it and load everything up.\n\nremi.json holds your choices: open it in Remi Game Studio to go on.\n\n' + Remi.all.games[Remi.choices.kind(now)].keys + ', Esc pauses. A controller works too.\n\nMade in Remi Game Studio. Made with Godot Engine. All licences: LICENCES.txt\n')]];
        return Remi.zip.zip(files.map(function (f) { return { name: f[0], bytes: f[1] }; }));      // index.html on top: game sites look for it there
      });
    });
  }

  /** The whole Godot project, as tools/studio.gd makes it on a computer. The game itself writes the choices in (godot/project.gd); here the parts are laid together. */
  function project(now, onStep) {
    if (!Remi.game.running()) return Promise.reject(Object.assign(new Error('The game is still loading. Try it again in a moment.'), { plain: true }));
    var get = function (part) { return fetch('project/' + part + '.zip').then(function (r) { if (!r.ok) throw new Error(part + ' did not come'); return r.arrayBuffer(); }).then(function (b) { return new Uint8Array(b); }); };
    onStep('I fetch the tools that it runs on.');
    return Remi.game.tune(now.sound.tune).then(function () { return Promise.all(Remi.sizes.project.map(function (part) { return part === 'game' && now.kind ? Promise.all([get('game'), get('game-' + now.kind)]).then(function (b) { return Remi.zip.lay(b[0], b[1]); }) : get(part); })); }).then(function (parts) {
      onStep('I write everything you chose into it.');
      Remi.game.file('/remi/project.zip', parts[0]);
      return Remi.game.ask({ do: 'project', zip: '/remi/project.zip', choices: now }, 'project', { left: function (n) { onStep('I still paint your moves, ' + n + ' to go.'); } }).then(function (made) {
        if (made.problems.length) throw new Error(made.problems.join(' | '));
        Object.keys(made.files).forEach(function (f) { made.files[f] = Remi.zip.bytes(made.files[f]); });
        return Remi.zip.join(parts, made.files, slug(now.name) + '/', /^studio\//);
      });
    });
  }

  Remi.share = { project: project, slug: slug, text: text, down: down, copy: copy, order: order, zip: zip };
})(globalThis);
