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

  /** Asks the game for something and waits for the word that answers. It may paint own moves first, which takes minutes on a slow phone: each painted one is a sign of life,
      and a page that nobody looks at stands still. how: left(n) is told how many are still to come; wait: ms without a sign until he gives up. */
  var waits = {}, engine = null;
  function ask(what, word, how) {
    how = how || {};
    return new Promise(function (fine, bad) {
      var late = 0, over = function () { clearTimeout(late); delete waits[word]; if (waits.painted === paints) delete waits.painted; document.removeEventListener('visibilitychange', wait); };
      var wait = function () { clearTimeout(late); late = document.hidden ? 0 : setTimeout(function () { over(); bad(Object.assign(new Error('The game did not answer. Your game is safe. Press once more.'), { plain: true })); }, how.wait || 120000); };
      var paints = function (w) { wait(); if (w.left > 0 && how.left) how.left(w.left); };
      waits.painted = paints; waits[word] = function (w) { over(); fine(w); };
      document.addEventListener('visibilitychange', wait); wait(); Remi.game.send(what);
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
      keepStock();
      return new Promise(function (fine, bad) {
        var late = setTimeout(function () { bad(new Error('the game did not begin')); }, 90000);
        root.RemiPage = { start: JSON.stringify(o.start), studio: o.studio, tell: null, heard: function (line) {
          var word; try { word = JSON.parse(line); } catch (e) { return; }
          if (word.e === 'ready') { clearTimeout(late); opened = true; letGo(o.canvas); Remi.game.send({ do: 'touch', on: thumbs }); fine(word); }
          if (word.e === 'want') document.querySelectorAll('.thumb').forEach(function (b) { b.classList.toggle('want', word.acts.some(function (a) { return b.dataset.act === 'ring' ? WAYS.indexOf(a.slice(4)) >= 0 : a === 'act_' + b.dataset.act; })); });
          if (word.e === 'tune') tune(word.id).catch(function () { setTimeout(function () { tune(word.id).catch(function () { /* he plays without */ }); }, 4000); });
          if (word.e === 'hero') hero(word.id).catch(function () { setTimeout(function () { hero(word.id).catch(function () { /* he keeps the look he has */ }); }, 4000); });
          if (word.e === 'paints') supply('paints', word.on);
          if (word.e === 'picture') { receivePicture(word); return; }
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

  /** A tune is 1.5 MB: only those that somebody hears are fetched, while the game runs already. */
  function tune(id) {
    if (id === 'none') return Promise.resolve();
    return get('tunes/' + id, function () {}).then(function (all) { return unpack(all, 'application/octet-stream').arrayBuffer(); }).then(function (b) {
      engine.copyToFS('/remi/tunes/' + id + '.res', b); Remi.game.send({ do: 'tune', id: id });
    });
  }

  /** The sheet of a hero for a way of playing ("bram.duel"), up to 1.5 MB: fetched when somebody plays him, while the game runs already. */
  function hero(id) {
    return Promise.all([get('heroes/' + id + '.png', function () {}), get('heroes/' + id, function () {}).then(function (all) { return unpack(all, 'application/octet-stream').arrayBuffer(); })]).then(function (b) {
      engine.copyToFS('/remi/heroes/' + id + '.png', b[0].slice().buffer); engine.copyToFS('/remi/heroes/' + id + '.json', b[1]); Remi.game.send({ do: 'hero', id: id });
    });
  }

  /** The music is mixed by the game itself, in portions of 0.05 s, and while the game paints a picture of an own move (0.1 s and more) it mixes nothing: the music
      would stop each time. So the browser holds a longer stock while somebody makes moves, and a short one again afterwards: what one does is heard sooner then.
      Runs it dry all the same, on a slow phone for example, the stock grows a little for good. The other sounds do not come this way. The game is asked for more
      with the engine's own word "read"; for less, its words are held back until enough is played. "dry" comes from our line in the worklet (tools/build.js). */
  var stock = { want: 0, more: 0, have: 0, node: null, why: {} }, DEEP = 0.45, MOST = 0.2;
  function fill() {
    var node = stock.node, ear = node && node.port.onmessage, all = Math.round(node ? (stock.want + stock.more) * node.context.sampleRate * 2 / 256 : 0) * 256;
    if (ear) while (stock.have < all) { stock.have += 256; ear.call(node.port, { data: { cmd: 'read', data: 256 } }); }
    stock.all = all;
  }
  function supply(who, on) {
    if (on) stock.why[who] = true; else delete stock.why[who];
    stock.want = Object.keys(stock.why).length ? DEEP : 0;
    if (who === 'paints') setTimeout(fill, 0); else fill();                // the game says "paints" in the middle of its own step: it is not asked back before that is over
  }
  function keepStock() {
    var Node = root.AudioWorkletNode;
    if (!Node || Node.stocked) return;
    root.AudioWorkletNode = function (context, name, how) {
      var node = new Node(context, name, how);
      if (name !== 'godot-processor') return node;
      stock.node = node; stock.have = 0;
      node.port.addEventListener('message', function (e) {                 // before the engine hears it
        var w = e.data || {};
        if (w.cmd === 'dry') {
          e.stopImmediatePropagation();
          if (stock.more < MOST && !document.hidden) { stock.more = Math.min(stock.more + 0.03, MOST); setTimeout(fill, 0); }
        } else if (w.cmd === 'read' && stock.have > stock.all) { e.stopImmediatePropagation(); stock.have -= w.data; }
      });
      return node;
    };
    root.AudioWorkletNode.prototype = Node.prototype; root.AudioWorkletNode.stocked = true;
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

  /** Buttons for thumbs over the picture, for playing by touch. The one that the game waits for is lit. Where one points eight ways (run-shoot, see app.css) a ring for
      one thumb takes the place of the four arrows: whoever slides on it points anew without lifting. In a duel the same ring walks, ducks and jumps, and there are four blows. */
  var WAYS = ['right', 'down', 'left', 'up'];
  function pad(into, send) {
    var icon = Remi.icon || function () { return ''; };
    var B = [['left', 'Left', 'left:max(18px,env(safe-area-inset-left));bottom:calc(var(--low) + 34px);width:76px;height:76px', icon('left')], ['right', 'Right', 'left:calc(max(18px,env(safe-area-inset-left)) + 92px);bottom:calc(var(--low) + 34px);width:76px;height:76px', icon('right')],
      ['up', 'Up', 'left:calc(max(18px,env(safe-area-inset-left)) + 60px);bottom:calc(var(--low) + 116px);width:50px;height:50px', icon('high')], ['down', 'Down', 'left:calc(max(18px,env(safe-area-inset-left)) + 60px);bottom:calc(var(--low) - 22px);width:50px;height:50px', icon('down')],
      ['jump', 'Jump', 'right:max(18px,env(safe-area-inset-right));bottom:calc(var(--low) + 20px);width:88px;height:88px', 'Jump'], ['attack', 'Hit', 'right:calc(max(18px,env(safe-area-inset-right)) + clamp(82px,100vw - 278px,98px));bottom:calc(var(--low) + clamp(-14px,100vw - 374px,6px));width:72px;height:72px', '<span class="hits">Hit</span><span class="shoots">Shoot</span><span class="cuts">Cut</span>'], ['dash', 'Dash', 'right:calc(max(18px,env(safe-area-inset-right)) + 22px);bottom:calc(var(--low) + 118px);width:66px;height:66px', '<span class="hits">Dash</span><span class="shoots">Dash</span><span class="cuts">Hard</span>'],
      ['special', 'Guard', 'right:max(18px,env(safe-area-inset-right));bottom:calc(var(--low) + 96px);width:76px;height:76px', 'Guard'], ['shoot', 'Throw', 'right:calc(max(18px,env(safe-area-inset-right)) + 86px);bottom:calc(var(--low) + 96px);width:76px;height:76px', '<span class="hits">Heavy</span><span class="cuts">Throw</span><span class="kicks">Kick</span>'],
      ['ring', 'Walk and point', 'left:max(14px,env(safe-area-inset-left));bottom:calc(var(--low) - 8px);width:156px;height:156px', '<i>' + icon('left') + '</i><i>' + icon('right') + '</i><i>' + icon('high') + '</i><i>' + icon('down') + '</i>']];
    into.style.setProperty('--low', 'max(26px, env(safe-area-inset-bottom))');
    addEventListener('pointerdown', function (e) { hand(e.pointerType === 'touch'); }, true);
    if (matchMedia('(pointer: coarse)').matches) hand(true);
    var fingers = {};                                                      // which finger is on which button
    var press = function (el, down) { el.classList.toggle('down', down); send({ do: 'press', act: el.dataset.act, down: down }); };
    var walks = function (el) { return el && (el.dataset.act === 'left' || el.dataset.act === 'right'); };
    var held = [], ring = function (el, e) {                               // the eight ways of the ring: which arrows are held where the thumb lies. e: null when it is gone
      var r = el.getBoundingClientRect(), x = e ? e.clientX - r.left - r.width / 2 : 0, y = e ? e.clientY - r.top - r.height / 2 : 0, now = [], a = Math.round(Math.atan2(y, x) / Math.PI * 4);
      if (Math.hypot(x, y) > r.width * 0.1) { if (Math.abs(a) <= 1) now.push('right'); if (Math.abs(a) >= 3) now.push('left'); if (a < 0 && a > -4) now.push('up'); if (a > 0 && a < 4) now.push('down'); }
      held.forEach(function (w) { if (now.indexOf(w) < 0) send({ do: 'press', act: w, down: false }); });
      now.forEach(function (w) { if (held.indexOf(w) < 0) send({ do: 'press', act: w, down: true }); });
      held = now; el.classList.toggle('down', !!now.length); el.dataset.way = now.join(' ');
    };
    addEventListener('pointermove', function (e) {
      if (fingers[e.pointerId] && fingers[e.pointerId].dataset.act === 'ring') ring(fingers[e.pointerId], e);
    });
    addEventListener('pointermove', function (e) {                         // the thumb slides from left to right without lifting. The browser holds a finger where it began, so we ask what lies under it
      var from = fingers[e.pointerId], to = walks(from) && document.elementFromPoint(e.clientX, e.clientY);
      to = to && to.closest('.thumb');
      if (walks(to) && to !== from) { press(from, false); fingers[e.pointerId] = to; press(to, true); }
    });
    ['pointerup', 'pointercancel'].forEach(function (w) { addEventListener(w, function (e) { var el = fingers[e.pointerId]; if (el) { if (el.dataset.act === 'ring') ring(el, null); else press(el, false); delete fingers[e.pointerId]; } }); });
    B.forEach(function (b) {
      var el = document.createElement('button');
      el.type = 'button'; el.dataset.act = b[0]; el.className = 'thumb' + (b[0] === 'ring' ? ' ring' : ''); el.style.cssText = b[2]; el.setAttribute('aria-label', b[1]); el.innerHTML = b[3];
      el.addEventListener('pointerdown', function (e) { e.preventDefault(); fingers[e.pointerId] = el; if (b[0] === 'ring') ring(el, e); else press(el, true); });
      el.addEventListener('contextmenu', function (e) { e.preventDefault(); });
      into.appendChild(el);
    });
  }

  var pictures = new Map(), pictureNumber = 0;

  function picture(wide) {
    return new Promise(function (resolve, reject) {
      var id = 'p' + (++pictureNumber);
      var late = setTimeout(function () { pictures.delete(id); reject(new Error('picture timed out')); }, 5000);
      pictures.set(id, { resolve: resolve, reject: reject, late: late });
      try { Remi.game.send({ do: 'picture', id: id, wide: wide }); }
      catch (e) { clearTimeout(late); pictures.delete(id); reject(e); }
    });
  }

  function receivePicture(word) {
    var request = pictures.get(word.id);
    if (!request) return;
    clearTimeout(request.late); pictures.delete(word.id);
    try {
      if (word.error || !Number.isInteger(word.w) || word.w < 1 || !Number.isInteger(word.h) || word.h < 1 || typeof word.data !== 'string') throw new Error('no picture');
      var text = atob(word.data);
      if (text.slice(0, 8) !== '\x89PNG\r\n\x1a\n') throw new Error('not a PNG');
      var png = Uint8Array.from(text, function (c) { return c.charCodeAt(0); });
      request.resolve({ w: word.w, h: word.h, blob: new Blob([png], { type: 'image/png' }) });
    } catch (e) { request.reject(e); }
  }

  Remi.game = {
    open: open, fit: fit, pad: pad, get: get, ask: ask, tune: tune, supply: supply, picture: picture,
    file: function (path, all) { engine.copyToFS(path, all); },              // a file for the game to read
    send: function (what) { if (opened && root.RemiPage && root.RemiPage.tell) root.RemiPage.tell(JSON.stringify(what)); },
    running: function () { return opened; }
  };
})(globalThis);
