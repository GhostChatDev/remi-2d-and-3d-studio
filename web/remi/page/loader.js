/* Brings the game to life: fetches engine and game (packed, *.bin), shows how far it really is, unpacks them here, and speaks with the game.
     Remi.game.open({start: remi.json, studio: true, onProgress, onEvent}).then(...)      Remi.game.send({do: 'play'})
   Everything lies beside this page. In the zip there is no server: the files then come as text (Remi.packed, see zip.js). */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, FILES = { 'godot.wasm': 'engine', 'godot.pck': 'game' }, bytes = {}, plain = root.fetch && root.fetch.bind(root), opened = false;

  /** One of the two big files, packed. Kept, for the zip needs it again. */
  function get(name, onBytes) {
    if (bytes[name]) return Promise.resolve(bytes[name]);
    if (Remi.packed && Remi.packed[name]) {
      var text = atob(Remi.packed[name]), all = new Uint8Array(text.length);
      for (var i = 0; i < text.length; i++) all[i] = text.charCodeAt(i);
      delete Remi.packed[name];
      onBytes(all.length); bytes[name] = all;
      return Promise.resolve(all);
    }
    return plain('game/' + name + '.bin').then(function (answer) {
      if (!answer.ok) throw new Error('part ' + name + ' did not come (' + answer.status + ')');
      var reader = answer.body.getReader(), parts = [], sum = 0;
      return (function next() {
        return reader.read().then(function (r) {
          if (!r.done) { parts.push(r.value); sum += r.value.length; onBytes(r.value.length); return next(); }
          var all = new Uint8Array(sum), at = 0;
          parts.forEach(function (p) { all.set(p, at); at += p.length; });
          bytes[name] = all;
          return all;
        });
      })();
    });
  }
  /** Some hosts unpack by themselves: then it is plain already. */
  function unpack(all, type) {
    var stream = new Blob([all]).stream();
    if (all[0] === 0x1f && all[1] === 0x8b) stream = stream.pipeThrough(new DecompressionStream('gzip'));
    return new Response(stream, { status: 200, headers: { 'content-type': type } });
  }

  function missing() {
    var c = document.createElement('canvas');
    if (typeof WebAssembly === 'undefined' || typeof DecompressionStream === 'undefined') return 'This browser is too old for my workshop. Any browser from the last two years will do.';
    if (!c.getContext('webgl2')) return 'This browser does not let me paint (WebGL 2 is off). Another browser will do, or switch on hardware acceleration.';
    return '';
  }

  function script(src) {
    return new Promise(function (fine, bad) {
      var s = document.createElement('script');
      s.src = src; s.onload = fine; s.onerror = function () { s.remove(); bad(new Error('part ' + src + ' did not come')); };
      document.head.appendChild(s);
    });
  }

  /** Asks the game for something and waits for the word that answers. */
  var waits = {}, engine = null;
  function ask(what, word) {
    return new Promise(function (fine, bad) {
      var late = setTimeout(function () { delete waits[word]; bad(new Error('no answer: ' + word)); }, 120000);
      waits[word] = function (w) { clearTimeout(late); delete waits[word]; fine(w); }; Remi.game.send(what);
    });
  }

  function open(o) {
    var no = missing(), sum = Remi.sizes.engine[1] + Remi.sizes.game[1], came = 0;
    if (no) return Promise.reject(Object.assign(new Error(no), { plain: true }));
    var onBytes = function (n) { came += n; o.onProgress(Math.min(came / sum, 1)); };
    try { navigator.serviceWorker.getRegistration = function () { return Promise.resolve(undefined); }; } catch (e) { /* none here at all */ }     // the engine asks for one; some hosts answer with an error
    return Promise.all([get('engine', onBytes), get('game', onBytes), root.Engine ? null : script('game/godot.js')]).then(function () {
      root.fetch = function (what, init) {
        var name = String(what && what.url || what).split('?')[0].split('/').pop();
        return FILES[name] ? Promise.resolve(unpack(bytes[FILES[name]], name === 'godot.wasm' ? 'application/wasm' : 'application/octet-stream')) : plain(what, init);
      };
      if (Remi.packed && root.AudioWorklet) {                       // from a folder on the disk no worklet may be loaded: it comes as text too
        var add = AudioWorklet.prototype.addModule;
        AudioWorklet.prototype.addModule = function (src, how) {
          var text = Remi.packed[String(src).split('/').pop()];
          return add.call(this, text ? 'data:text/javascript;base64,' + text : src, how);
        };
      }
      return new Promise(function (fine, bad) {
        var late = setTimeout(function () { bad(new Error('the game did not begin')); }, 90000);
        root.RemiPage = { start: JSON.stringify(o.start), studio: o.studio, tell: null, heard: function (line) {
          var word; try { word = JSON.parse(line); } catch (e) { return; }
          if (word.e === 'ready') { clearTimeout(late); opened = true; letGo(o.canvas); Remi.game.send({ do: 'touch', on: thumbs }); fine(word); }
          if (word.e === 'want') document.querySelectorAll('.thumb').forEach(function (b) { b.classList.toggle('want', word.acts.indexOf('act_' + b.dataset.act) >= 0); });
          if (waits[word.e]) waits[word.e](word);
          o.onEvent(word);
        } };
        engine = new root.Engine({ args: [], canvas: o.canvas, canvasResizePolicy: 0, executable: 'game/godot', experimentalVK: false, fileSizes: { 'game/godot.pck': Remi.sizes.game[0], 'game/godot.wasm': Remi.sizes.engine[0] },
          focusCanvas: false, gdextensionLibs: [], serviceWorker: '', ensureCrossOriginIsolationHeaders: false,
          onPrintError: function () { console.warn.apply(console, arguments); }, onExit: function () { opened = false; } });
        engine.startGame({ onProgress: function () {} }).catch(function (e) { clearTimeout(late); bad(e instanceof Error ? e : new Error(String(e))); });
      });
    });
  }

  /** The canvas has as many points as the screen shows of it, but not more than the game can use. */
  function fit(canvas) {
    var set = function () {
      var r = canvas.getBoundingClientRect(), k = Math.min(root.devicePixelRatio || 1, 1920 / Math.max(r.width, 1));
      var w = Math.max(Math.round(r.width * k), 160), h = Math.max(Math.round(r.height * k), 90);
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    };
    new ResizeObserver(set).observe(canvas); set();
  }

  /** Who looks elsewhere has let go of every key: the game gets no key up from there, and he would run on for ever. */
  function letGo(canvas) {
    var held = {};
    canvas.addEventListener('keydown', function (e) { held[e.code] = e.key; }, true);
    canvas.addEventListener('keyup', function (e) { delete held[e.code]; }, true);
    canvas.addEventListener('keydown', function (e) { if (e.isTrusted) hand(false); }, true);
    canvas.addEventListener('blur', function () { Object.keys(held).forEach(function (code) { canvas.dispatchEvent(new KeyboardEvent('keyup', { code: code, key: held[code], bubbles: true, cancelable: true })); }); });
  }

  /** Thumbs or keys: the page and the game speak of what was used last. */
  var thumbs = false;
  function hand(on) {
    if (on === thumbs) return;
    thumbs = on; document.body.classList.toggle('touch', on); Remi.game.send({ do: 'touch', on: on });
  }

  /** Buttons for thumbs over the picture, for playing by touch. The one that the game waits for is lit. */
  function pad(into, send) {
    var icon = Remi.icon || function () { return ''; };
    var B = [['left', 'Left', 'left:max(18px,env(safe-area-inset-left));bottom:calc(var(--low) + 34px);width:76px;height:76px', icon('left')], ['right', 'Right', 'left:calc(max(18px,env(safe-area-inset-left)) + 92px);bottom:calc(var(--low) + 34px);width:76px;height:76px', icon('right')],
      ['up', 'Up', 'left:calc(max(18px,env(safe-area-inset-left)) + 60px);bottom:calc(var(--low) + 116px);width:50px;height:50px', icon('high')], ['down', 'Down', 'left:calc(max(18px,env(safe-area-inset-left)) + 60px);bottom:calc(var(--low) - 22px);width:50px;height:50px', icon('down')],
      ['jump', 'Jump', 'right:max(18px,env(safe-area-inset-right));bottom:calc(var(--low) + 20px);width:88px;height:88px', 'Jump'], ['attack', 'Hit', 'right:calc(max(18px,env(safe-area-inset-right)) + 98px);bottom:calc(var(--low) + 6px);width:72px;height:72px', 'Hit'], ['dash', 'Dash', 'right:calc(max(18px,env(safe-area-inset-right)) + 22px);bottom:calc(var(--low) + 118px);width:66px;height:66px', 'Dash']];
    into.style.setProperty('--low', 'max(26px, env(safe-area-inset-bottom))');
    addEventListener('pointerdown', function (e) { hand(e.pointerType === 'touch'); }, true);
    if (matchMedia('(pointer: coarse)').matches) hand(true);
    var fingers = {};                                                      // which finger is on which button
    var press = function (el, down) { el.classList.toggle('down', down); send({ do: 'press', act: el.dataset.act, down: down }); };
    var walks = function (el) { return el && (el.dataset.act === 'left' || el.dataset.act === 'right'); };
    addEventListener('pointermove', function (e) {                         // the thumb slides from left to right without lifting. The browser holds a finger where it began, so we ask what lies under it
      var from = fingers[e.pointerId], to = walks(from) && document.elementFromPoint(e.clientX, e.clientY);
      to = to && to.closest('.thumb');
      if (walks(to) && to !== from) { press(from, false); fingers[e.pointerId] = to; press(to, true); }
    });
    ['pointerup', 'pointercancel'].forEach(function (w) { addEventListener(w, function (e) { if (fingers[e.pointerId]) { press(fingers[e.pointerId], false); delete fingers[e.pointerId]; } }); });
    B.forEach(function (b) {
      var el = document.createElement('button');
      el.type = 'button'; el.dataset.act = b[0]; el.className = 'thumb'; el.style.cssText = b[2]; el.setAttribute('aria-label', b[1]); el.innerHTML = b[3];
      el.addEventListener('pointerdown', function (e) { e.preventDefault(); fingers[e.pointerId] = el; press(el, true); });
      el.addEventListener('contextmenu', function (e) { e.preventDefault(); });
      into.appendChild(el);
    });
  }

  Remi.game = {
    open: open, fit: fit, pad: pad, get: get, ask: ask,
    file: function (path, all) { engine.copyToFS(path, all); },              // a file for the game to read
    send: function (what) { if (opened && root.RemiPage && root.RemiPage.tell) root.RemiPage.tell(JSON.stringify(what)); },
    running: function () { return opened; }
  };
})(globalThis);
