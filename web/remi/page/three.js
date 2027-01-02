/* Remi Game Studio in 3D: brings the 3D game to life (game3d/, made by tools/build.js from starters/adventure), and changes hero, land and feel while it runs.
   The game's side of the talk is godot3d/page.gd. What was chosen lies in this browser, and in the link that one sends: #three=... */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, by = function (id) { return document.getElementById(id); }, SHELF = 'remi-studio-3d', game = null, engine = null, playing = false;
  var PEOPLE = { mira: ['Mira', 'quick, with a long coat'], wanderer: ['Wanderer', 'wild blue hair'], bram: ['Bram', 'a knight with a hammer'], ysa: ['Ysa', 'a witch with a scythe'] };
  var ISLES = { isles: ['Two islands', 'and a jump between them'], tower: ['The tower', 'round and up'], village: ['The village', 'houses and hammers'] };
  var SKIES = { day: ['Day', '#7fc0e2', '#e8f4e4'], evening: ['Evening', '#6f6fb4', '#ffc890'], night: ['Night', '#141c44', '#39508c'] };
  var LOOKS = { smooth: ['Smooth', 'as it always was'], arcade: ['Arcade', 'pixels and a dark line'], dream: ['Dream', 'sunbeams and soft air'] };
  var PARTS = { hair: 'Hair', coat: 'Coat', iris: 'Eyes', legs: 'Trousers', boots: 'Boots', scarf: 'Scarf' };
  var COLOURS = { 'Leaf green': '#4db87a', Sea: '#2f8f98', 'Sky blue': '#4c8fd8', 'Night blue': '#34447e', Lilac: '#8a62c8', Rose: '#e07a9a', Red: '#c83c44', Orange: '#e07a34', Gold: '#e4b444', Sand: '#c8a878', Snow: '#e8ecf2', Coal: '#3c3a48' };
  var DIALS = { speed: ['How fast', 'strolls', 'races'], jump: ['How high', 'a hop', 'a leap'], foes: ['The foes', 'soft', 'fierce'] };
  var MOVES = { idle: 'Stand', run: 'Run', jump: 'Jump', sword_3: 'Cut', dash: 'Dash' };
  var FIRST = { three: 1, name: 'Lantern Isles', hero: { who: 'mira' }, isle: 'isles', sky: 'day', feel: { speed: 50, jump: 50, foes: 50 } };
  var has = function (o, k) { return Object.prototype.hasOwnProperty.call(o, k); }, is = function (o) { return !!o && typeof o === 'object' && !Array.isArray(o); };

  /** A game out of anything: a link may hold what it likes, only what is known stays. */
  function clean(from) {
    var g = is(from) ? from : {}, h = is(g.hero) ? g.hero : {}, f = is(g.feel) ? g.feel : {}, out = JSON.parse(JSON.stringify(FIRST));
    var name = String(typeof g.name === 'string' ? g.name : '').replace(/[^A-Za-z0-9 '!?-]/g, '').replace(/\s+/g, ' ').trim().slice(0, 24); if (name) out.name = name;
    if (typeof h.who === 'string' && has(PEOPLE, h.who)) out.hero.who = h.who;
    Object.keys(PARTS).forEach(function (p) { if (typeof h[p] === 'string' && /^#[0-9a-f]{6}$/.test(h[p])) out.hero[p] = h[p]; });
    if (typeof g.isle === 'string' && has(ISLES, g.isle)) out.isle = g.isle; if (typeof g.sky === 'string' && has(SKIES, g.sky)) out.sky = g.sky;
    if (g.look === 'arcade' || g.look === 'dream') out.look = g.look;                                 // smooth is not written down
    Object.keys(DIALS).forEach(function (d) { if (typeof f[d] === 'number' && isFinite(f[d])) out.feel[d] = Math.round(Math.min(Math.max(f[d], 0), 100)); });
    return out;
  }
  function packed(g) { return btoa(unescape(encodeURIComponent(JSON.stringify(g)))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, ''); }
  function unpacked(t) { try { return clean(JSON.parse(decodeURIComponent(escape(atob(String(t).slice(0, 4000).replace(/-/g, '+').replace(/_/g, '/')))))); } catch (e) { return null; } }
  Remi.three = { clean: clean, packed: packed, unpacked: unpacked, FIRST: FIRST, PEOPLE: PEOPLE, ISLES: ISLES, SKIES: SKIES, PARTS: PARTS, MOVES: MOVES, DIALS: DIALS, LOOKS: LOOKS };
  if (typeof module !== 'undefined' && module.exports) { module.exports = Remi.three; return; }

  function el(tag, a, kids) { var e = document.createElement(tag); Object.keys(a || {}).forEach(function (k) { if (k === 'text') e.textContent = a[k]; else if (k === 'on') e.addEventListener('click', a[k]); else if (a[k] != null) e.setAttribute(k, a[k]); }); (kids || []).forEach(function (k) { e.append(k); }); return e; }
  function toast(t) { var b = by('toast'); b.textContent = t; b.classList.add('on'); clearTimeout(toast.late); toast.late = setTimeout(function () { b.classList.remove('on'); }, 3200); }
  function send(what) { if (root.RemiThree && root.RemiThree.tell) root.RemiThree.tell(JSON.stringify(what)); }
  function keep() { try { localStorage.setItem(SHELF, JSON.stringify(game)); } catch (e) { /* a browser that keeps nothing */ } }
  function change(f) { f(game); game = clean(game); keep(); send({ do: 'wear', game: game }); }

  // --- what one can change ---------------------------------------------------------------------------------------------------------------------
  /** Cards of which one is chosen, for finger, mouse and arrow keys. */
  function group(label, kind, items, now, pick) {
    var box = el('div', { class: kind, role: 'radiogroup', 'aria-label': label }), all = [];
    items.forEach(function (i) { var b = i.node; b.setAttribute('type', 'button'); b.setAttribute('role', 'radio'); b.addEventListener('click', function () { pick(i.id); show(); }); all.push([i.id, b]); box.append(b); });
    function show() { var on = now(); all.forEach(function (a, n) { var me = a[0] === on; a[1].setAttribute('aria-checked', me); a[1].tabIndex = me || on == null && !n ? 0 : -1; }); if (!all.some(function (a) { return a[1].tabIndex === 0; })) all[0][1].tabIndex = 0; }
    box.addEventListener('keydown', function (e) {
      var d = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key]; if (!d) return; e.preventDefault();
      var at = all.findIndex(function (a) { return a[1] === document.activeElement; }), to = all[(at + d + all.length) % all.length]; to[1].focus(); to[1].click();
    });
    show(); return box;
  }
  var card = function (kids) { return el('button', {}, kids); };
  var tabs = {
    Hero: function (into) {
      into.append(group('Who do you play?', 'cards', Object.keys(PEOPLE).map(function (id) { return { id: id, node: card([el('img', { src: 'people/' + id + '.webp', alt: '', width: 288, height: 360 }), el('b', { text: PEOPLE[id][0] }), el('small', { text: PEOPLE[id][1] })]) }; }),
        function () { return game.hero.who; }, function (id) { change(function (g) { g.hero = { who: id }; }); }));
    },
    Colours: function (into) {
      Object.keys(PARTS).forEach(function (part) {
        if (part === 'scarf' && game.hero.who === 'bram') return;                 // he wears none
        into.append(el('h3', { text: PARTS[part] }), group(PARTS[part], 'colours', [{ id: '', node: el('button', { class: 'own', 'aria-label': 'As it was', title: 'As it was' }) }].concat(Object.keys(COLOURS).map(function (n) { return { id: COLOURS[n], node: el('button', { style: '--c:' + COLOURS[n], 'aria-label': n, title: n }) }; })),
          function () { return game.hero[part] || ''; }, function (c) { change(function (g) { if (c) g.hero[part] = c; else delete g.hero[part]; }); }));
      });
    },
    World: function (into) {
      into.append(el('h3', { text: 'Which land?' }), group('Which land?', 'cards', Object.keys(ISLES).map(function (id) { return { id: id, node: card([el('img', { src: 'people/isle_' + id + '.webp', alt: '', width: 288, height: 180, style: 'aspect-ratio:8/5' }), el('b', { text: ISLES[id][0] }), el('small', { text: ISLES[id][1] })]) }; }), function () { return game.isle; }, function (id) { change(function (g) { g.isle = id; }); }),
        el('h3', { text: 'What time is it?' }), group('What time is it?', 'cards', Object.keys(SKIES).map(function (id) { return { id: id, node: card([el('span', { class: 'sky', style: 'background:linear-gradient(' + SKIES[id][1] + ',' + SKIES[id][2] + ')' }), el('b', { text: SKIES[id][0] })]) }; }), function () { return game.sky; }, function (id) { change(function (g) { g.sky = id; }); }),
        el('h3', { text: 'Which look?' }), group('Which look?', 'cards', Object.keys(LOOKS).map(function (id) { return { id: id, node: card([el('b', { text: LOOKS[id][0] }), el('small', { text: LOOKS[id][1] })]) }; }), function () { return game.look || 'smooth'; }, function (id) { change(function (g) { g.look = id; }); }));
    },
    Feel: function (into) {
      Object.keys(DIALS).forEach(function (d) {
        var input = el('input', { type: 'range', min: 0, max: 100, step: 5, value: game.feel[d] }); input.value = game.feel[d];
        input.addEventListener('input', function () { change(function (g) { g.feel[d] = +input.value; }); });
        into.append(el('label', { class: 'dial' }, [el('span', { text: DIALS[d][0] }), input, el('span', {}, [el('small', { text: DIALS[d][1] }), el('small', { text: DIALS[d][2] })])]));
      });
      into.append(el('p', { class: 'quiet', text: 'You feel it when you press Play.' }));
    }
  };
  function open(name, focus) {
    Array.prototype.forEach.call(by('tabs').children, function (b) { var on = b.textContent === name; b.setAttribute('aria-selected', on); b.tabIndex = on ? 0 : -1; if (on && focus) b.focus(); });
    var into = by('tool'); into.textContent = ''; into.scrollTop = 0; into.setAttribute('aria-label', name); tabs[name](into);
  }

  // --- the game --------------------------------------------------------------------------------------------------------------------------------
  function fetched(name, onBytes) {
    return root.fetch('game3d/' + name + '.bin').then(function (a) {
      if (!a.ok) throw new Error(name + ' did not come (' + a.status + ')');
      var reader = a.body.getReader(), parts = [], sum = 0;
      return (function next() { return reader.read().then(function (r) { if (!r.done) { parts.push(r.value); sum += r.value.length; onBytes(r.value.length); return next(); } var all = new Uint8Array(sum), at = 0; parts.forEach(function (p) { all.set(p, at); at += p.length; }); return all; }); })();
    });
  }
  function opened(all, type) { var s = new Blob([all]).stream(); if (all[0] === 0x1f && all[1] === 0x8b) s = s.pipeThrough(new DecompressionStream('gzip')); return new Response(s, { status: 200, headers: { 'content-type': type } }); }
  function script(src) { return new Promise(function (fine, bad) { var s = document.createElement('script'); s.src = src; s.onload = fine; s.onerror = function () { bad(new Error(src + ' did not come')); }; document.head.appendChild(s); }); }

  function start() {
    var canvas = by('canvas'), bar = by('bar'), sizes = Remi.sizes3, came = 0, plain = root.fetch.bind(root);
    by('again').hidden = true; by('load').hidden = false; by('says').textContent = 'Remi is unpacking the 3D workshop';
    var fail = function (e) { console.warn(e); by('says').textContent = e.plain ? e.message : 'The 3D workshop did not come. Is the internet there?'; by('again').hidden = !!e.plain; };
    if (!sizes) return fail(Object.assign(new Error('The 3D workshop is not here.'), { plain: true }));
    if (typeof DecompressionStream === 'undefined' || typeof WebAssembly === 'undefined' || !document.createElement('canvas').getContext('webgl2')) return fail(Object.assign(new Error('This browser is too old for 3D. One from the last two years will do.'), { plain: true }));
    var onBytes = function (n) { came += n; var p = Math.min(Math.round(100 * came / (sizes.engine[1] + sizes.game[1])), 100); bar.setAttribute('aria-valuenow', p); bar.firstChild.style.width = p + '%'; if (p === 100) by('says').textContent = 'Nearly there'; };
    Promise.all([fetched('engine', onBytes), fetched('game', onBytes), root.Engine ? null : script('game3d/godot.js')]).then(function (got) {
      root.fetch = function (what, init) { var n = String(what && what.url || what).split('?')[0].split('/').pop(); return n === 'godot.wasm' ? Promise.resolve(opened(got[0], 'application/wasm')) : n === 'godot.pck' ? Promise.resolve(opened(got[1], 'application/octet-stream')) : plain(what, init); };
      return new Promise(function (fine, bad) {
        var late = setTimeout(function () { bad(new Error('the game did not begin')); }, 90000);
        root.RemiThree = { start: JSON.stringify(game), tell: null, heard: function (line) {
          var w; try { w = JSON.parse(line); } catch (e) { return; }
          if (w.e === 'ready') { clearTimeout(late); fine(); }
          if (w.e === 'mode') { canvas.dataset.mode = w.mode; canvas.dataset.coins = w.coins; }
          if (w.e === 'level') canvas.dataset.level = w.level;
        } };
        engine = new root.Engine({ args: [], canvas: canvas, canvasResizePolicy: 0, executable: 'game3d/godot', experimentalVK: false, fileSizes: { 'game3d/godot.pck': sizes.game[0], 'game3d/godot.wasm': sizes.engine[0] }, focusCanvas: false, gdextensionLibs: [], serviceWorker: '', ensureCrossOriginIsolationHeaders: false, onPrintError: function () { console.warn.apply(console, arguments); } });
        engine.startGame({ onProgress: function () {} }).catch(function (e) { clearTimeout(late); bad(e instanceof Error ? e : new Error(String(e))); });
      });
    }).then(function () { by('load').hidden = true; by('play').disabled = false; send({ do: 'wear', game: game }); document.body.dataset.ready = '1'; }, fail);
  }
  /** As many points as the screen shows, but a phone need not draw three for each: that is where the time goes in 3D. */
  function fit(canvas) {
    var set = function () { var r = canvas.getBoundingClientRect(), k = Math.min(root.devicePixelRatio || 1, 1.5, 1600 / Math.max(r.width, 1)), w = Math.max(Math.round(r.width * k), 160), h = Math.max(Math.round(r.height * k), 90); if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; } };
    new ResizeObserver(set).observe(canvas); set();
  }
  function play(on) {
    if (on === playing) return; playing = on; document.body.classList.toggle('playing', on); by('leave').hidden = !on;
    send({ do: on ? 'play' : 'studio' }); if (on) { by('canvas').focus({ preventScroll: true }); toast(matchMedia('(pointer: coarse)').matches ? 'Reach the light!' : 'Reach the light! Space jumps, X cuts, C dashes'); } else { shown('idle'); by('play').focus({ preventScroll: true }); }
  }
  function shown(clip) { Array.prototype.forEach.call(by('moves').children, function (b) { b.setAttribute('aria-pressed', b.dataset.clip === clip); }); send({ do: 'move', clip: clip }); }

  function begin() {
    var hash = /^#three=([\w-]+)$/.exec(location.hash), kept = null; try { kept = JSON.parse(localStorage.getItem(SHELF)); } catch (e) { /* nothing kept */ }
    game = hash && unpacked(hash[1]) || clean(kept); if (hash) { history.replaceState(null, '', location.pathname + location.search); keep(); }
    document.querySelectorAll('svg[data-icon]').forEach(function (s) { s.outerHTML = Remi.icon(s.dataset.icon); });
    var name = by('name'); name.value = game.name; name.addEventListener('input', function () { game.name = clean({ name: name.value }).name; keep(); }); name.addEventListener('blur', function () { name.value = game.name; });
    Object.keys(tabs).forEach(function (t) { by('tabs').append(el('button', { type: 'button', role: 'tab', text: t, on: function () { open(t); } })); });
    by('tabs').addEventListener('keydown', function (e) { var d = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (!d) return; var all = Object.keys(tabs), at = all.indexOf(document.activeElement.textContent); open(all[(at + d + all.length) % all.length], true); });
    Object.keys(MOVES).forEach(function (c) { by('moves').append(el('button', { type: 'button', 'data-clip': c, 'aria-pressed': c === 'idle', text: MOVES[c], on: function () { shown(c); } })); });
    open('Hero'); fit(by('canvas'));
    by('play').addEventListener('click', function () { play(true); }); by('leave').addEventListener('click', function () { play(false); }); by('again').addEventListener('click', start);
    by('send').addEventListener('click', function () {
      var url = location.origin + location.pathname + '#three=' + packed(game);
      (navigator.share && matchMedia('(pointer: coarse)').matches ? navigator.share({ title: game.name, url: url }) : navigator.clipboard.writeText(url).then(function () { toast('The link is copied. Whoever opens it plays your game.'); })).catch(function (e) { if (e && e.name !== 'AbortError') { root.prompt('This is the link to your game', url); } });
    });
    // a finger or the mouse turns him; while one plays, the game itself looks after that
    var stage = by('canvas'), last = null;
    stage.addEventListener('pointerdown', function (e) { if (!playing) { last = e.clientX; stage.setPointerCapture(e.pointerId); } });
    stage.addEventListener('pointermove', function (e) { if (last === null || playing) return; send({ do: 'turn', by: (e.clientX - last) * 0.6 }); last = e.clientX; });
    ['pointerup', 'pointercancel'].forEach(function (n) { stage.addEventListener(n, function () { last = null; }); });
    addEventListener('keydown', function (e) { if (e.key === 'Escape' && playing) { e.preventDefault(); e.stopPropagation(); play(false); } }, true);
    document.addEventListener('visibilitychange', function () { send({ do: 'loud', on: !document.hidden }); });
    start();
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', begin); else begin();
})(typeof globalThis !== 'undefined' ? globalThis : this);
