/* Every sound of the game, made by hand: when one hears it, what kind it is, four dials, and dice. The making is the game's (godot/sounds.gd); here are
   only the numbers, and the line of the sound that the game sends back: {"e": "noise", "sound": "jump", "wave": [0..100, ...]}. */
(function () {
  'use strict';
  var which = 'jump', s = null, wait = 0;

  /** A sound out of the hat that fits its place: no dial at its very end, a step stays short. */
  function dice(id, random) {
    var kinds = Object.keys(Remi.all.kinds), at = function (low, high) { return Math.round(low + random() * (high - low)); }, short = id === 'step' || id === 'swing';
    return { kind: kinds[Math.floor(random() * kinds.length)], high: at(18, 82), long: short ? at(15, 60) : at(25, 85), slide: at(8, 92), rough: at(10, 85) };
  }

  function panel(into, el, button, group, slider, o) {
    var all = Remi.all, own = function () { return o.now().noises[which] || null; }, marks = [];
    var hear = function () { clearTimeout(wait); o.send({ do: 'hear', sound: which }); };
    var put = function (how, key) { var n = {}; n[which] = how; o.set({ noises: n }, key); clearTimeout(wait); wait = setTimeout(hear, key ? 260 : 0); };
    var wave = el('canvas', { class: 'noise', width: 288, height: 64, role: 'img' });
    var events = group('Which sound', 'chips', Object.keys(all.noises).map(function (id) {
      var node = el('button', { class: 'chip', text: all.noises[id] }); marks.push(function () { var is = !!o.now().noises[id]; node.classList.toggle('mine', is); node.setAttribute('aria-label', all.noises[id] + (is ? ', yours' : '')); }); return { id: id, node: node };
    }), function () { return which; }, function (id) { which = id; s.wave = null; o.refresh(); hear(); });
    var kinds = group('What kind', 'chips', [{ id: '', node: el('button', { class: 'chip', text: 'As tested' }) }].concat(Object.keys(all.kinds).map(function (id) { return { id: id, node: el('button', { class: 'chip', text: all.kinds[id] }) }; })),
      function () { return own() ? own().kind : ''; }, function (id) { if (id === '') { put(null); return; } var n = JSON.parse(JSON.stringify(own() || { high: 50, long: 50, slide: 50, rough: 50 })); n.kind = id; put(n); });
    var dials = el('div', { class: 'stack' }, Object.keys(all.dials).map(function (d) {
      var t = all.dials[d];
      return slider('n-' + d, t[0], t[1], t[2], 100, function () { return own() ? own()[d] : 50; }, function (v) { if (!own()) return; var n = JSON.parse(JSON.stringify(own())); n[d] = v; put(n, 'noise.' + which + d); }, function (v) { return v === 50 ? 'middle' : String(v); });
    }));
    function show() {
      var g = wave.getContext('2d'), look = getComputedStyle(wave), w = s.wave, i, h;
      if (s && s.of !== (h = which + JSON.stringify(own()))) { if (s.of) { clearTimeout(wait); wait = setTimeout(hear, 0); } s.of = h; }      // it came from Undo: heard, and its line is asked for
      marks.forEach(function (m) { m(); }); dials.hidden = !own();
      wave.setAttribute('aria-label', all.noises[which] + (own() ? ', your sound' : ', as tested'));
      g.clearRect(0, 0, 288, 64); g.fillStyle = look.color;
      for (i = 0; i < 72; i++) { h = w && w.length ? Math.max(2, w[i] / 100 * 60) : own() ? 2 : 4 + 14 * Math.abs(Math.sin(i * 0.9) * Math.exp(-i / 26)); g.globalAlpha = w && w.length ? 1 : 0.45; g.fillRect(i * 4, 32 - h / 2, 3, h); }
    }
    s = { show: show, wave: null, of: '' }; o.fresh(show);
    into.append(events, el('div', { class: 'noiseRow' }, [button('primary', 'play', 'Hear it', hear), wave]), el('div', { class: 'rowBtns' }, [button('quiet', 'dice', 'Surprise me', function () { put(dice(which, Math.random)); })]),
      el('h3', { text: 'What kind' }), kinds, dials, el('p', { class: 'hint', text: 'Heavy blows sound deeper by themselves. A dot marks what is yours.' }));
    show();
  }
  function heard(w) { if (s && w.e === 'noise' && w.sound === which) { s.wave = w.wave; s.show(); } }

  window.Remi = window.Remi || {};
  Remi.noises = { pick: function (id) { if (Remi.all.noises[id]) which = id; }, panel: panel, heard: heard, dice: dice, leave: function () { s = null; clearTimeout(wait); } };
})();
