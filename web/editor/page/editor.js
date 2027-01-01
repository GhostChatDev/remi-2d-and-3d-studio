/* The big workshop: Godot's own editor in a tab of its own, with a game from Remi Game Studio, one that was kept here, or a zip.
   What one saves in the editor stays in this browser; "Take it home" gives the whole folder as a zip. */
(function () {
  'use strict';
  var $ = function (id) { return document.getElementById(id); }, Remi = window.Remi, engine = null, folder = '', plain = window.fetch.bind(window), running = false;
  var says = function (t) { $('says').textContent = t; };

  function button(text, first, on) { var b = document.createElement('button'); b.type = 'button'; b.textContent = text; if (first) b.className = 'first'; b.onclick = on; $('choices').appendChild(b); return b; }
  function clear() { $('choices').textContent = ''; }

  function missing() {
    if (typeof SharedArrayBuffer === 'undefined' || !window.crossOriginIsolated) return 'This address does not send the two safety headers that the editor needs (see web/editor/README.md), or this browser is too old for it.';
    if (typeof DecompressionStream === 'undefined') return 'This browser is too old for the editor. One from the last two years will do.';
    if (!document.createElement('canvas').getContext('webgl2')) return 'This browser does not let the editor paint (WebGL 2 is off).';
    return '';
  }

  /* The program comes packed, because many hosts do not pack a file of 96 MB. */
  window.fetch = function (what, how) {
    if (!/godot\.editor\.wasm$/.test(String(what.url || what))) return plain(what, how);
    return plain('godot.editor.wasm.bin').then(function (answer) {
      if (!answer.ok) throw new Error('the editor did not come (' + answer.status + ')');
      var got = 0, all = Remi.editorSize, count = new TransformStream({ transform: function (b, out) { got += b.length; $('done').style.width = Math.min(100, got / all * 100) + '%'; out.enqueue(b); } });
      var reader = answer.body.pipeThrough(count).getReader();
      return reader.read().then(function (first) {      // some hosts unpack by themselves
        var whole = new ReadableStream({ start: function (out) { if (first.value) out.enqueue(first.value); }, pull: function (out) { return reader.read().then(function (r) { if (r.done) out.close(); else out.enqueue(r.value); }); } });
        var packed = first.value && first.value[0] === 0x1f && first.value[1] === 0x8b;
        return new Response(packed ? whole.pipeThrough(new DecompressionStream('gzip')) : whole, { headers: { 'content-type': 'application/wasm' } });
      });
    });
  };

  function script(src) { return new Promise(function (fine, bad) { var s = document.createElement('script'); s.src = src; s.onload = fine; s.onerror = function () { bad(new Error(src + ' did not come')); }; document.head.appendChild(s); }); }
  function fit() { var c = $('canvas'), r = c.getBoundingClientRect(), k = window.devicePixelRatio || 1; if (r.width && (c.width !== Math.round(r.width * k) || c.height !== Math.round(r.height * k))) { c.width = Math.round(r.width * k); c.height = Math.round(r.height * k); } if (running) requestAnimationFrame(fit); }

  /** files: put these into the folder first; without them the folder is opened as it was left. */
  function start(where, files) {
    folder = where; clear(); $('way').hidden = false; says('Fetching the editor. The first time this takes a while.'); $('title').textContent = where;
    var cores = Math.min(Math.max(navigator.hardwareConcurrency || 1, 12), 24), again = false;
    var config = { unloadAfterInit: false, canvas: $('canvas'), canvasResizePolicy: 0, persistentPaths: ['/home/web_user'], emscriptenPoolSize: cores, godotPoolSize: Math.floor(cores / 3),
      onExecute: function () { again = true; }, onExit: function () { running = false; if (again) open({}); else closed(); } };
    function open(more) {
      engine = new window.Engine(config);
      return engine.init('godot.editor').then(function () {
        (more.files || []).forEach(function (f) { engine.copyToFS(Remi.files.TOP + where + '/' + f.name, f.bytes); });
        again = false; $('card').hidden = $('foot').hidden = true; $('bar').hidden = $('canvas').hidden = false; running = true; fit(); $('canvas').focus();
        return engine.start({ args: ['--editor', '--single-window', '--path', Remi.files.TOP + where], persistentDrops: true });
      });
    }
    return script('godot.editor.js').then(function () { return open({ files: files }); }).then(function () { $('kept').textContent = 'What you save stays in this browser.'; }).catch(function (e) {
      console.error(e); running = false; $('card').hidden = $('foot').hidden = false; $('bar').hidden = $('canvas').hidden = true; $('way').hidden = true; says('That did not work: ' + (e && e.message || e)); button('Try again', true, function () { location.reload(); });
    });
  }
  function closed() { $('canvas').hidden = $('bar').hidden = true; $('card').hidden = $('foot').hidden = false; $('way').hidden = true; says('The editor is closed. Your game is kept in this browser.'); clear(); button('Open it again', true, function () { location.reload(); }); button('Take it home', false, home); }

  function home() {
    return Remi.files.zip(folder).then(function (z) {
      var a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([z], { type: 'application/zip' })); a.download = folder + '.zip'; a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); }, 60000);
      $('kept').textContent = 'The whole game as you last saved it.';
    }).catch(function (e) { $('kept').textContent = 'That did not work: ' + e.message; });
  }
  $('home').onclick = home;
  $('full').onclick = function () { if (document.fullscreenElement) document.exitFullscreen(); else document.documentElement.requestFullscreen(); };
  window.addEventListener('beforeunload', function (e) { if (running) { e.preventDefault(); e.returnValue = ''; } });

  function zipped(bytes, name) {
    return Remi.files.unzip(bytes).then(function (all) { var g = Remi.files.game(all); if (!g) throw new Error('there is no project.godot in this zip'); return start(free(name), g); });
  }
  var kept = [];
  /** A name that is not taken yet, so that nothing kept is written over. */
  function free(name) {
    var base = String(name).toLowerCase().replace(/\.zip$/, '').replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 40) || 'game', out = base, n = 2;
    while (kept.some(function (g) { return g.folder === out; })) out = base + '-' + n++;
    return out;
  }

  var hello = $('says').textContent;
  /** Remi is still packing the game: looks each half second. */
  function coming(n) { says('Remi is bringing your game.'); return Remi.box.take().then(function (g) { return g || !n ? g : new Promise(function (r) { setTimeout(r, 500); }).then(function () { return coming(n - 1); }); }); }

  function begin() {
    var why = missing();
    if (why) { says(why); return; }
    Promise.all([location.hash === '#coming' ? coming(120) : Remi.box.take(), Remi.files.games()]).then(function (r) {
      var came = r[0]; kept = r[1]; says(hello); if (navigator.deviceMemory && navigator.deviceMemory < 8) $('small').textContent = 'This computer has little memory (' + navigator.deviceMemory + ' GB). The editor alone takes more than 1 GB: close other tabs first, or stay with Remi, who needs much less.'; if (came && came.failed) { came = null; Remi.box.empty(); } history.replaceState(null, '', location.pathname);
      if (came) button('Open “' + came.name + '” from Remi', true, function () { Remi.box.empty().then(function () { return zipped(came.zip, came.folder); }).catch(wrong); });
      kept.forEach(function (g, i) { button('Go on with ' + g.folder, !came && i === 0, function () { start(g.folder); }); });
      var pick = document.createElement('input'); pick.type = 'file'; pick.accept = '.zip'; pick.hidden = true; pick.id = 'pick'; document.body.appendChild(pick);
      pick.onchange = function () { var f = pick.files[0]; if (f) f.arrayBuffer().then(function (b) { return zipped(new Uint8Array(b), f.name); }).catch(wrong); };
      button('Open a zip with a Godot game', !came && !kept.length, function () { pick.click(); });
      document.body.dataset.ready = '1';
    }).catch(wrong);
  }
  function wrong(e) { console.error(e); says('That did not work: ' + (e && e.message || e)); }
  begin();
})();
