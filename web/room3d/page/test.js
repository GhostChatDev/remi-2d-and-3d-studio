/* Loads the yard, counts its pictures for half a minute and says what that means. Nothing leaves this page: no storage, no other address (see the policy in index.html).
   Only pictures that the game itself reports are counted, and no verdict is given when something broke: a wrong "good" is worse than none.
   In the address: ?light starts with the light version, ?seconds=5 counts shorter (for the tests). */
(function () {
  'use strict';
  var WARM = 3000, SILENT = 6000, STALL = 20000, EMPTY = 30;             // ms to get warm; without a picture; without a byte; pictures in a row with nothing in them
  var words = new URLSearchParams(location.search), SECONDS = Math.min(Math.max(+words.get('seconds') || 30, 2), 60), light = words.has('light');
  var $ = function (id) { return document.getElementById(id); }, stage = 'ask';      // ask, load, build, run, done, no
  var sizes = Room3dSizes, canvas = $('canvas'), plain = fetch.bind(window), times = {}, most = { draws: 0, tris: 0 }, broken = '', shown = null, HERE = document.currentScript.src.replace(/[^/]*$/, '');
  $('dead').remove(); $('mb').textContent = sizes.mb.toFixed(1); now('ask');

  function now(what) { stage = document.body.dataset.now = what; }
  function fail(text) { if (stage === 'done' || stage === 'no') return; now('no'); $('why').textContent = text; sleep(); }
  function missing() {
    if (typeof WebAssembly === 'undefined' || typeof DecompressionStream === 'undefined') return 'This browser is too old for the test. Update it, or try another one.';
    var gl = document.createElement('canvas').getContext('webgl2');
    if (!gl) return 'This browser cannot paint in 3D (WebGL 2 is missing). Try another browser.';
    var about = gl.getExtension('WEBGL_debug_renderer_info');
    times.chip = String(gl.getParameter(about ? about.UNMASKED_RENDERER_WEBGL : gl.RENDERER) || '').slice(0, 60);
    var end = gl.getExtension('WEBGL_lose_context'); if (end) end.loseContext();
    return '';
  }

  // The screen has to stay on while nobody touches it. The browser takes that back whenever one looks away, so it is asked for again.
  var awake = null;
  function stay() {
    var no = function () { awake = null; $('touch').hidden = false; };
    if (!navigator.wakeLock) return no();
    navigator.wakeLock.request('screen').then(function (l) { awake = l; $('touch').hidden = true; if (stage === 'done' || stage === 'no') sleep(); }, no);
  }
  function sleep() { if (awake) awake.release().catch(function () {}); awake = null; }

  /** One packed file, with the bytes counted as they come. */
  function get(name, came) {
    return plain(HERE + name + '.bin').then(function (answer) {
      if (!answer.ok) throw new Error(name + ' did not come (' + answer.status + ')');
      var reader = answer.body.getReader(), parts = [];
      return (function next() { return reader.read().then(function (r) { if (r.done) return new Blob(parts); parts.push(r.value); came(r.value.length); return next(); }); })();
    });
  }
  /** Some hosts unpack by themselves: then it is plain already. */
  function unpack(blob, type) {
    return blob.slice(0, 2).arrayBuffer().then(function (b) {
      var sign = new Uint8Array(b), stream = blob.stream();
      if (sign[0] === 0x1f && sign[1] === 0x8b) stream = stream.pipeThrough(new DecompressionStream('gzip'));
      return new Response(stream, { headers: { 'content-type': type } });
    });
  }
  function script(src) {
    return new Promise(function (fine, bad) { var s = document.createElement('script'); s.src = HERE + src; s.onload = fine; s.onerror = function () { bad(new Error(src + ' did not come')); }; document.head.appendChild(s); });
  }
  function fit() {
    var k = Math.min(window.devicePixelRatio || 1, 1920 / Math.max(innerWidth, innerHeight, 1));      // as on the page of the studio: never more than 1920 points
    canvas.width = Math.round(innerWidth * k); canvas.height = Math.round(innerHeight * k);
  }

  var NET = 'It did not load. Is the internet there? Then try again.', ENGINE = 'This phone could not open the 3D engine, perhaps for lack of memory. Close other apps and try once more.', STOPPED = 'The yard stopped in the middle, so there is no verdict. Try once more.';
  function start() {
    var no = missing(), came = 0, began = performance.now(), byte = began, late = 0;
    if (no) return fail(no);
    now('load'); stay();
    var on = function (n) { came += n; byte = performance.now(); $('bar').value = Math.min(came / sizes.packed, 1); $('doing').textContent = 'Loading, ' + (came / 1e6).toFixed(1) + ' of ' + sizes.mb.toFixed(1) + ' MB'; };
    on(0);
    var watch = setInterval(function () {
      if (stage !== 'load') clearInterval(watch); else if (performance.now() - byte > STALL) { clearInterval(watch); fail('The internet is too slow or gone. Try again.'); }
    }, 1000);
    addEventListener('error', function (e) { if (stage === 'build') fail(ENGINE); else if (stage === 'run' && e.error) fail(STOPPED); });
    addEventListener('unhandledrejection', function () { if (stage === 'build') fail(ENGINE); });
    Promise.all([get('engine', on), get('yard', on), script('godot.js')]).then(function (got) {
      if (stage !== 'load') return null;
      now('build'); times.load = performance.now() - began; $('doing').textContent = 'Building the yard';
      var files = { 'godot.wasm': [got[0], 'application/wasm'], 'godot.pck': [got[1], 'application/octet-stream'] }, loaded = performance.now();
      window.fetch = function (what, how) { var f = files[String(what && what.url || what).split('?')[0].split('/').pop()]; return f ? unpack(f[0], f[1]) : plain(what, how); };
      fit(); addEventListener('resize', fit);
      var seen = 0; late = setInterval(function () { seen += document.hidden ? 0 : 1; if (stage === 'build' && seen > 90) fail(ENGINE); }, 1000);      // seconds that somebody looked: a hidden page stands still
      var count = counter();
      window.Room3d = { heard: function (draws, tris) {                  // from game/room.gd, once for every picture
        if (stage === 'build') { clearInterval(late); times.first = performance.now() - loaded; now('run'); count.begin(); }
        if (stage === 'run') count.picture(draws, tris);
        return stage === 'done' || stage === 'no';
      } };
      canvas.addEventListener('webglcontextlost', function (e) {         // before the engine hears it, which would open a window of its own
        e.stopImmediatePropagation();
        fail(document.hidden || count.away() ? 'The phone put the test away while you looked elsewhere. Try again.' : 'The phone gave up painting, so there is no verdict. Try once more. If it happens again, 3D is too much for it.');
      });
      return new Engine({ args: light ? ['--', 'light'] : [], canvas: canvas, canvasResizePolicy: 0, executable: HERE + 'godot', experimentalVK: false, focusCanvas: false, gdextensionLibs: [], serviceWorker: '',
        ensureCrossOriginIsolationHeaders: false, fileSizes: { [HERE + 'godot.pck']: sizes.yard, [HERE + 'godot.wasm']: sizes.engine },
        onPrintError: function () { var line = Array.prototype.join.call(arguments, ' '); console.warn(line); if (/shader|program/i.test(line) && /fail|error/i.test(line)) broken = line; }
      }).startGame({ onProgress: function () {} });
    }).catch(function (e) { console.warn(e); clearInterval(late); fail(stage === 'load' ? NET : ENGINE); });
  }

  /** Three seconds to get warm, then the half minute that counts. Whoever looks away in the middle gets a new half minute. */
  function counter() {
    var last = 0, warm, first, gaps, sum, part, shownAt = 0, heard = 0, left = -1e9, empty = 0;
    function anew() { last = 0; warm = 0; first = 0; gaps = []; sum = 0; part = []; }
    function look() { if (stage !== 'run') return; anew(); heard = left = performance.now(); if (document.hidden) return; stay(); $('left').textContent = '· you looked away, so it counts anew'; shownAt = performance.now() + 2500; }
    var me = {
      away: function () { return performance.now() - left < 3000; },
      begin: function () {
        anew(); heard = performance.now(); document.addEventListener('visibilitychange', look);
        var watch = setInterval(function () {
          if (stage !== 'run') clearInterval(watch); else if (!document.hidden && performance.now() - heard > SILENT) fail(STOPPED);
        }, 500);
      },
      picture: function (draws, tris) {
        var t = document.timeline && document.timeline.currentTime || performance.now(), gap = last ? t - last : 0;      // when the browser began this picture
        heard = performance.now(); if (document.hidden) return anew();
        last = t; if (!(gap > 0)) return;
        empty = draws > 0 ? 0 : empty + 1;
        if (broken || empty > EMPTY) return fail('This phone could not paint the yard as it should, so there is no verdict. Try another browser.');
        most.draws = Math.max(most.draws, draws); most.tris = Math.max(most.tris, tris);
        if (warm < WARM) { warm += gap; first = Math.max(first, gap); } else { gaps.push(gap); sum += gap; }
        part.push(gap);
        if (t - shownAt > 500) {
          $('fps').textContent = Math.round(1000 * part.length / part.reduce(function (a, b) { return a + b; }, 0)); part = []; shownAt = t;
          $('left').textContent = gaps.length ? '· ' + Math.max(Math.ceil(SECONDS - sum / 1000), 0) : '· getting warm';
        }
        if (sum >= SECONDS * 1000) { document.removeEventListener('visibilitychange', look); done(gaps, first); }
      }
    };
    return me;
  }

  function done(gaps, first) {
    var c = shown = Measure.card(Measure.sum(gaps), { mb: sizes.mb, load: times.load, first: times.first, start: first, light: light, screen: canvas.width + ' x ' + canvas.height, chip: times.chip, draws: most.draws, tris: most.tris });
    $('verdict').textContent = c.title; $('verdict').dataset.is = c.verdict; $('says').textContent = c.says;
    $('lines').replaceChildren.apply($('lines'), c.lines.map(function (l) { var li = document.createElement('li'); li.textContent = l; return li; }));
    $('hint').textContent = c.hint; $('note').textContent = c.note; $('small').textContent = c.small;
    $('other').textContent = light ? 'Try the usual version' : 'Try it lighter'; $('other').hidden = !light && c.verdict === 'good';
    now('done'); sleep(); removeEventListener('resize', fit); $('done').scrollTop = 0;
  }
  $('start').onclick = start;
  $('again').onclick = $('retry').onclick = function () { location.reload(); };                       // a fresh start each time, so that every round is measured alike
  $('other').onclick = function () { location.search = light ? '' : '?light'; };
  $('copy').onclick = function () {
    var said = Measure.text(shown), fine = function () { $('copy').textContent = 'Copied'; }, no = function () { $('copy').textContent = 'Take a picture of the screen instead'; };
    if (navigator.clipboard) navigator.clipboard.writeText(said).then(fine, no); else no();
  };
})();
