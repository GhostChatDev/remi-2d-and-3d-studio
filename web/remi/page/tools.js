/* The nine tools beside the game. Each draws its panel once and is told of every change: Remi.tools.open('hero'), Remi.tools.update().
   A tool changes nothing by itself: it calls o.set({part of remi.json}), and o does the checking, the undo and the game. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, all = Remi.all, o = null, panel, open = null, fresh = [], cells = {}, clock = 0, part = 'tune';
  var LIST = [['name', 'Name', 'What is your game called?'], ['hero', 'Hero', 'Who do you play?'], ['moves', 'Moves', 'Pull him into a pose. He finds the way between.'], ['world', 'World', 'Where does it happen, and when?'], ['room', 'Room', 'Draw the way to the light.'], ['feel', 'Feel', 'How does it feel in the hands?'], ['sound', 'Sound', 'What does one hear?'], ['build', 'Build', 'Say it, and the game changes. Big things go to Ghost Code.'], ['keep', 'Keep', 'Save it, share it, take it with you.']];
  var NAMES = ['Moss Bell', 'Night Frog', 'The Last Lamp', 'Pencil Quest', 'Red Lantern', 'Pond of Stars', 'Quick Tin', 'Under the Arches', 'Ember Steps', 'Leaf and Blade', 'The Long Jump Home', 'Silver Reeds'];
  var PLACE = ['jump', 'air', 'speed', 'blow', 'shake'];

  var runs = function () { return !all.games[Remi.choices.kind(o.now())].room; };
  /** What the tool is called and asks. A game without a room has a road there. */
  function about(l) { return l[0] === 'room' && o.now().bout ? ['room', 'Stage', 'Who waits there, and for how long?'] : l[0] === 'room' && runs() ? ['room', 'Road', 'What lies on his way?'] : l; }

  function el(tag, attrs, kids) {
    var e = document.createElement(tag);
    Object.keys(attrs || {}).forEach(function (k) { if (k === 'html') e.innerHTML = attrs[k]; else if (k === 'text') e.textContent = attrs[k]; else if (k.slice(0, 2) === 'on') e.addEventListener(k.slice(2), attrs[k]); else if (attrs[k] !== null) e.setAttribute(k, attrs[k]); });
    (kids || []).forEach(function (c) { if (c) e.appendChild(typeof c === 'string' ? document.createTextNode(c) : c); });
    return e;
  }
  var button = function (cls, icon, text, fn) { return el('button', { type: 'button', class: cls, html: icon ? Remi.icon(icon) : '', onclick: fn }, [el('span', { text: text })]); };

  /** One of several, with arrows as in a list of radio buttons. */
  function group(label, cls, items, chosen, pick) {
    var box = el('div', { role: 'radiogroup', 'aria-label': label, class: cls }), show = function () { var now = chosen(); items.forEach(function (it) { var on = it.id === now; it.node.setAttribute('aria-checked', on); it.node.tabIndex = on ? 0 : -1; }); if (!items.some(function (i) { return i.id === now; })) items[0].node.tabIndex = 0; };
    items.forEach(function (it, i) {
      it.node.setAttribute('role', 'radio'); it.node.type = 'button';
      it.node.addEventListener('click', function () { pick(it.id); });
      it.node.addEventListener('keydown', function (e) { var d = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key]; if (d) { e.preventDefault(); var n = items[(i + d + items.length) % items.length]; n.node.focus(); pick(n.id); } });
      box.appendChild(it.node);
    });
    fresh.push(show); show();
    return box;
  }

  function slider(id, name, low, high, max, get, set, words) {
    var input = el('input', { type: 'range', class: 'range', id: 's-' + id, min: 0, max: max, step: 1 }), out = el('output', { for: 's-' + id }), show = function () { var v = get(); if (+input.value !== v || !input.style.getPropertyValue('--at')) input.value = v; input.style.setProperty('--at', v / max * 100 + '%'); out.textContent = words(v); input.setAttribute('aria-valuetext', words(v)); };
    input.addEventListener('input', function () { set(+input.value); });
    fresh.push(show); show();
    return el('div', { class: 'slide' }, [el('label', { for: 's-' + id }, [el('span', { text: name }), out]), input, low ? el('div', { class: 'ends', 'aria-hidden': 'true' }, [el('span', { text: low }), el('span', { text: high })]) : null]);
  }

  // --- the heroes as small pictures, painted here from numbers of tones -------------------------------------------------------------------
  function faces() {
    return Promise.all(Object.keys(Remi.faces).map(function (look) {
      var t = atob(Remi.faces[look].cells), b = new Uint8Array(t.length); for (var i = 0; i < t.length; i++) b[i] = t.charCodeAt(i);
      return new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer().then(function (a) { cells[look] = new Uint8Array(a); });
    }));
  }
  /** The colours of a hero as he is chosen, in the order of the numbers in his pictures. */
  function tones(hero) {
    var own = Remi.faces[hero.look].own, zones = all.heroes[hero.look].zones, out = [];
    Object.keys(own).forEach(function (n) { var ramp = own[n]; zones.forEach(function (z, i) { var c = i ? hero.second : hero.main; if (z[1].indexOf(n) >= 0 && c !== 'own') ramp = Remi.dyed(all.colours[c].ramp, own[n].length); }); out = out.concat(ramp); });
    return out.concat(new Array(40 - out.length).fill('#000000'));
  }
  function face(canvas, hero, step) {
    var f = Remi.faces[hero.look], data = cells[hero.look], g = canvas.getContext('2d'), clip = canvas.matches('.pick:hover canvas') ? f.clips.run : f.clips.idle;
    if (!data) return;
    var map = tones(hero).concat(f.fixed).map(function (c) { return [parseInt(c.slice(1, 3), 16), parseInt(c.slice(3, 5), 16), parseInt(c.slice(5, 7), 16)]; });
    canvas.width = f.w; canvas.height = f.h;
    var im = g.createImageData(f.w, f.h), from = (clip[0] + step % clip[1]) * f.w * f.h;
    for (var i = 0; i < f.w * f.h; i++) { var v = data[from + i]; if (v) { var c = map[v - 1]; im.data[i * 4] = c[0]; im.data[i * 4 + 1] = c[1]; im.data[i * 4 + 2] = c[2]; im.data[i * 4 + 3] = 255; } }
    g.putImageData(im, 0, 0);
  }

  var sky = function (mood, time) {
    var a = all.worlds[mood][time].air, s = all.times[time].sun, y = { morning: 34, noon: 16, evening: 42, night: 20 }[time];
    return '<svg class="sky" viewBox="0 0 150 62" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><path fill="' + a[4] + '" d="M0 0h150v62H0z"/><path fill="' + a[5] + '" d="M0 18h150v44H0z"/><path fill="' + a[6] + '" d="M0 34h150v28H0z"/><circle cx="104" cy="' + y + '" r="10" fill="' + s[3] + '"/><circle cx="104" cy="' + y + '" r="7.5" fill="' + s[5] + '"/><path fill="' + a[4] + '" d="M0 48l30-10 34 8 40-9 46 8v17H0z"/><path fill="' + a[2] + '" d="M0 62V22h12v14q8-10 16 0v18h8V36q8-10 16 0v18h6v8zM118 62V30h32v32z"/><path fill="' + a[1] + '" d="M0 55h150v7H0z"/><path fill="' + a[7] + '" d="M0 54.5h150v1.2H0z"/></svg>';
  };

  // --- the eight panels --------------------------------------------------------------------------------------------------------------------
  /** What he holds: a picture for each, from arms.png in the order of choices.json. */
  function weapons(into) {
    var ids = Object.keys(all.arms).concat(Object.keys(all.guns)), of = function () { return o.now().hero; };
    var items = function (from) { return Object.keys(from).map(function (id) { return { id: id, node: el('button', { class: 'pick arm', title: from[id].says }, [el('i', { 'aria-hidden': 'true', style: 'background-position-x:' + -88 * ids.indexOf(id) + 'px' }), el('b', { text: from[id].name }), el('small', { text: from[id].says })]) }; }); };
    if (o.now().gun) into.append(el('h3', { text: 'Gun' }), group('Gun', 'cards arms', items(all.guns), function () { return of().gun || 'pistol'; }, function (id) { o.set({ hero: { gun: id === 'pistol' ? 'own' : id } }); }));
    into.append(el('h3', { text: 'Weapon' }), group('Weapon', 'cards arms', items(all.arms), function () { return of().arm || all.heroes[of().look].arm; }, function (id) { o.set({ hero: { arm: id === all.heroes[of().look].arm ? 'own' : id } }); }));
  }

  var draw = {
    name: function (into) {
      var input = el('input', { class: 'field', id: 'nameField', maxlength: all.name.most, autocomplete: 'off', spellcheck: 'false', 'aria-label': 'Name of the game', value: o.now().name });
      input.addEventListener('input', function () {
        var plain = Remi.choices.plain(input.value).trim(); if (!plain) return;
        var w = Remi.choices.word(plain);
        if (w === all.name.first && plain !== w) return o.say('My game letters are A to Z and numbers.', { pose: 'think' });
        o.set({ name: w }, 'name');
      });
      input.addEventListener('blur', function () { input.value = o.now().name; });
      fresh.push(function () { if (document.activeElement !== input) input.value = o.now().name; });
      var kinds = Object.keys(all.games).map(function (id) { return { id: id, node: el('button', { class: 'pick kind', 'data-kind': id }, [el('img', { src: 'kinds/' + id + '.jpg', alt: '', width: 320, height: 180 }), el('b', { text: all.games[id].name }), el('small', { text: all.games[id].says })]) }; });
      into.append(el('h3', { text: 'What kind of game?', style: 'margin-top:0' }), group('What kind of game?', 'cards', kinds, function () { return Remi.choices.kind(o.now()); }, function (id) { if (id !== Remi.choices.kind(o.now())) { o.set({ kind: id }); var on = panel.querySelector('[data-kind="' + id + '"]'); if (on) { on.focus({ preventScroll: true }); on.scrollIntoView({ block: 'start' }); } } }), el('h3', { text: 'Its name' }));
      if (Remi.sizes && Remi.sizes.three && !Remi.packed) into.append(el('a', { class: 'pick kind three', href: '3d.html' }, [el('img', { src: 'people/isle_village.webp', alt: '', width: 288, height: 180 }), el('span', {}, [el('b', { text: 'New: a game in 3D' }), el('small', { text: 'Four heroes, three lands, day or night' })])]));
      var own = all.games[o.now().kind || 'side-action'];
      if (runs()) {
        var road = own.starts, ids = Object.keys(road), same = function (id) { var g = road[id].game, n = o.now(); return n.hero.look === g.hero.look && n.world.mood === g.world.mood && n.world.time === g.world.time && JSON.stringify(n.road || n.bout) === JSON.stringify(g.road || g.bout); };
        into.append(input, el('p', { class: 'hint', text: 'It stands on the title of your game. Up to ' + all.name.most + ' letters.' }), el('h3', { text: 'How it begins' }),
          group('How it begins', 'cards', ids.map(function (id) { var g = road[id].game; return { id: id, node: el('button', { class: 'pick begin', html: sky(g.world.mood, g.world.time) }, [el('b', { text: road[id].name }), el('small', { text: road[id].says })]) }; }), function () { return ids.filter(same)[0] || ''; }, o.begin), names());
        return;
      }
      var of = own.starts || all.starts, starts = Object.keys(of), clean = Remi.room.empty(o.now().kind), cards = starts.concat('empty').map(function (id) {
        var s = of[id], c = el('canvas', { class: 'map', 'aria-hidden': 'true' }), w = s ? s.game.world : { mood: 'mist', time: 'night' };
        Remi.paper.map(c, s ? s.game.room : clean, all.worlds[w.mood][w.time].air, null, null);
        return { id: id, node: el('button', { class: 'pick begin' }, [c, el('b', { text: s ? s.name : 'Empty room' }), el('small', { text: s ? s.says : 'you draw it all' })]) };
      });
      var which = function () { var room = o.now().room.join(), hit = starts.filter(function (id) { return of[id].game.room.join() === room; })[0]; return hit || (room === clean.join() ? 'empty' : ''); };
      into.append(input, el('p', { class: 'hint', text: 'It stands on the title of your game. Up to ' + all.name.most + ' letters.' }), el('h3', { text: 'How it begins' }), group('How it begins', 'cards', cards, which, o.begin), names());
      function names() { return el('div', {}, [el('h3', { text: 'Or take a name of mine' }), el('div', { class: 'chips' }, NAMES.slice(0, 8).map(function (n) { return el('button', { type: 'button', class: 'chip', text: n, onclick: function () { o.set({ name: n }); } }); }))]); }
    },
    hero: function (into) {
      var pics = [];
      into.append(group('Hero', 'cards', Object.keys(all.heroes).map(function (id) {
        var c = el('canvas', { 'aria-hidden': 'true' }); pics.push([id, c]);
        return { id: id, node: el('button', { class: 'pick' }, [c, el('b', { text: all.heroes[id].name }), el('small', { text: all.heroes[id].says })]) };
      }), function () { return o.now().hero.look; }, function (id) { o.set({ hero: { look: id, main: 'own', second: 'own', arm: 'own' } }); }));
      if (!o.now().bout) weapons(into);
      var zones = el('div'); into.append(zones);
      var was = '', show = function () {
        var h = o.now().hero;
        pics.forEach(function (p) { face(p[1], { look: p[0], main: p[0] === h.look ? h.main : 'own', second: p[0] === h.look ? h.second : 'own' }, clock); });
        if (was === h.look) return;
        was = h.look; zones.textContent = '';
        ['main', 'second'].forEach(function (key, i) {
          var hero = all.heroes[h.look], items = ['own'].concat(Object.keys(all.colours)).map(function (id) {
            var a = id === 'own' ? Remi.faces[h.look].own[hero.zones[i][1][0]] : all.colours[id].ramp, name = id === 'own' ? 'As he is' : all.colours[id].name;
            return { id: id, node: el('button', { class: 'swatch', 'aria-label': name, title: name, style: '--c1:' + a[2] + ';--c2:' + a[3], html: '<i></i>' }) };
          });
          zones.append(el('h3', { text: hero.zones[i][0] }), group(hero.zones[i][0], 'swatches', items, function () { return o.now().hero[key]; }, function (id) { var c = {}; c[key] = id; o.set({ hero: c }); }));
        });
      };
      fresh.push(show); draw.tick = show; show();
    },
    world: function (into) {
      var cards = function (label, of, key, svg) {
        var items = Object.keys(of).map(function (id) { return { id: id, node: el('button', { class: 'pick', html: '<span></span>' }, [el('b', { text: of[id].name })]) }; });
        var g = group(label, 'cards', items, function () { return o.now().world[key]; }, function (id) { var w = {}; w[key] = id; o.set({ world: w }); });
        var paint = function () { items.forEach(function (it) { it.node.firstChild.innerHTML = svg(it.id); }); }; fresh.push(paint); paint();
        return g;
      };
      into.append(el('h3', { text: 'Time of day', style: 'margin-top:0' }), cards('Time of day', all.times, 'time', function (id) { return sky(o.now().world.mood, id); }),
        el('h3', { text: 'Mood' }), cards('Mood', all.moods, 'mood', function (id) { return sky(id, o.now().world.time); }));
    },
    room: function (into) {
      if (runs()) {
        var named = o.now().bout ? 'bout' : 'road', dials = all.games[o.now().kind][named];
        into.append(el('div', { class: 'stack' }, Object.keys(dials).map(function (id) {
          var d = dials[id];
          return slider(named + '-' + id, d[0], d[1], d[2], 100, function () { return (o.now()[named] || {})[id] || 0; }, function (v) { var c = {}, to = {}; c[id] = v; to[named] = c; o.set(to, named + '.' + id); }, function (v) { return id === 'rival' ? 'level ' + Math.round(v <= 50 ? 1 + v / 50 : 2 + (v - 50) / 50 * 3) + ' of 5' : v === 50 ? 'as tested' : v === 0 ? d[1] : v > 80 ? d[2] : named === 'bout' ? v < 50 ? 'less' : 'more' : v < 50 ? 'fewer' : 'more'; });
        }).concat([button('primary wide', 'way', 'Show me', o.showWay)])), el('p', { class: 'hint', text: named === 'bout' ? 'A duel has a stage and no room to draw. Its colours and the time of day are in World, his jump and his speed in Feel.' : 'The road lays itself from small pieces, each time another way. It gets faster every 100 metres. No hole is wider than he can jump.' }));
        return;
      }
      var rules = Remi.choices.rules(o.now().kind), wide = rules.wide, mine = all.games[o.now().kind || 'side-action'].signs;
      var tile = function (id) {
        var c = el('canvas', { width: 16, height: 16, 'aria-hidden': 'true' }), g = c.getContext('2d'), r = function (f, x, y, w, h) { g.fillStyle = f; g.fillRect(x, y, w, h); }, a = all.worlds.mist.morning.air;
        if (id === '#') { r(a[1], 0, 0, 16, 16); r(a[2], 0, 0, 16, 6); r(a[5], 0, 0, 16, 2); r(a[7], 0, 0, 16, 1); }
        if (id === '-') { r('#7a4a2a', 0, 5, 16, 5); r('#d4ae84', 0, 5, 16, 2); }
        if (id === '^') for (var i = 0; i < 3; i++) for (var y = 0; y < 9; y++) r('#8c9cbc', 1 + i * 5 + Math.floor((8 - y) / 4), 6 + y, 1 + Math.floor(y / 2.2), 1);
        if (id === 'o') { r('#5a3414', 4, 2, 8, 12); r('#ffd15c', 5, 3, 6, 10); r('#f2a53c', 7, 5, 2, 6); }
        if (id === 'f') { r('#43365a', 4, 3, 8, 12); r('#786a86', 4, 3, 8, 3); r('#ff6a4d', 5, 7, 2, 2); r('#ff6a4d', 9, 7, 2, 2); r('#1d1330', 6, 11, 4, 1); }
        if (id === 'f' && mine && mine.f[0] === 'kettle') { r('#a8605c', 3, 6, 9, 8); r('#e88a4c', 4, 4, 7, 3); r('#ffd29a', 6, 2, 3, 2); r('#e88a4c', 12, 7, 3, 2); r('#fff3d9', 5, 8, 2, 2); r('#fff3d9', 9, 8, 2, 2); }
        if (id === 'f' && mine && mine.j) { r('#5e2140', 4, 2, 8, 13); r('#9a3c46', 5, 1, 6, 13); r('#fbf2d2', 5, 3, 6, 5); r('#f04a3c', 6, 5, 1, 1); r('#f04a3c', 9, 5, 1, 1); r('#ffd468', 7, 10, 2, 3); r('#ffd468', 13, 2, 2, 9); }
        if (id === 'y' && mine.j) { r('#8440a0', 6, 3, 4, 8); r('#c274cc', 7, 2, 2, 8); r('#8440a0', 1, 4, 5, 3); r('#8440a0', 10, 4, 5, 3); r('#ffc23c', 6, 5, 1, 1); r('#ffc23c', 9, 5, 1, 1); r('#ac7448', 7, 11, 1, 3); r('#ac7448', 8, 14, 2, 1); return c; }
        if (id === 'j') { r('#1f5a80', 2, 3, 12, 9); r('#8fe4ff', 1, 3, 3, 2); r('#8fe4ff', 12, 3, 3, 2); r('#8fe4ff', 3, 5, 4, 2); r('#8fe4ff', 9, 5, 4, 2); r('#ffffff', 5, 7, 6, 2); r('#8fe4ff', 7, 9, 2, 3); }
        if (id === 'k') { r('#5a3416', 2, 2, 12, 12); r('#ffb86a', 3, 3, 2, 9); r('#ffb86a', 7, 3, 2, 10); r('#ffb86a', 11, 3, 2, 9); r('#ffffff', 3, 11, 2, 1); r('#ffffff', 7, 12, 2, 1); r('#ffffff', 11, 11, 2, 1); }
        if (id === 's') { r('#e8697a', 2, 5, 9, 2); r('#a8324a', 2, 7, 9, 2); r('#7a4a2a', 2, 9, 2, 5); r('#7a4a2a', 9, 9, 2, 5); r('#d4ae84', 13, 5, 1, 9); r('#ffd15c', 12, 2, 3, 3); }
        if (id === 'y') { r('#b8b0e0', 1, 4, 14, 2); r('#7a4a5a', 5, 6, 6, 5); r('#ff8a4a', 6, 8, 4, 2); r('#ffc566', 7, 13, 2, 2); }
        if (id === 'r') { r('#7a3a44', 2, 4, 11, 9); r('#ff8a4a', 9, 6, 4, 4); r('#ffe28a', 10, 7, 2, 2); r('#43365a', 3, 13, 3, 2); r('#43365a', 9, 13, 3, 2); r('#43365a', 4, 1, 2, 3); }
        if (id === 'B') { r('#a8605c', 3, 2, 10, 12); r('#e88a4c', 3, 2, 10, 2); r('#fff3d9', 5, 5, 2, 2); r('#fff3d9', 9, 5, 2, 2); r('#5a1a2a', 5, 9, 6, 4); r('#ffb454', 6, 10, 4, 2); }
        if (id === 'P') { r('#2f9168', 4, 5, 9, 9); r('#4db87a', 4, 5, 9, 5); r('#ffc24b', 4, 2, 4, 4); r('#ffc24b', 9, 2, 4, 4); r('#17352f', 6, 3, 2, 2); r('#17352f', 11, 3, 2, 2); r('#e8f5bc', 5, 11, 7, 2); }
        if (id === 'G') { r('#ffc24b', 5, 3, 6, 9); r('#ffe28a', 6, 5, 4, 6); r('#ffffff', 7, 7, 2, 3); r(a[2], 3, 13, 10, 2); }
        return c;
      };
      var mode = group('Draw or try', 'seg', [{ id: true, node: el('button', { text: 'Draw' }) }, { id: false, node: el('button', { text: 'Try it' }) }], function () { return o.drawing(); }, function (on) { o.draw(on); });
      var signs = group('What to draw', 'signs', Object.keys(rules.signs).concat('hand').map(function (id) {
        var s = id === 'hand' ? ['hand', 'Look around', 'move the picture'] : rules.signs[id];
        return { id: id, node: el('button', { class: 'sign', title: s[1] + ': ' + s[2], 'data-sign': s[0], html: id === 'hand' ? Remi.icon('hand') : id === '.' ? Remi.icon('broom') : '' }, [id === 'hand' || id === '.' ? null : tile(id), el('span', { text: s[1] })]) };
      }), function () { return o.sign(); }, function (id) { o.sign(id); });
      var map = el('canvas', { class: 'map', 'aria-label': 'The whole room, small. The frame shows what the picture shows.', role: 'img' }), state = el('div', { class: 'wayState', role: 'status' });
      var go = function (e) { if (e.type === 'pointermove' && !e.buttons) return; var r = map.getBoundingClientRect(), x = (e.clientX - r.left) / r.width, y = (e.clientY - r.top) / r.height; if (mine && mine.j) o.goTo(Math.floor(x * 5.999) * 480, y < 0.5 ? 0 : 306); else o.goTo(x * wide * 24 - 240, y * 576 - 135); };      // a castle: a whole picture, there one draws room by room
      map.addEventListener('pointerdown', go); map.addEventListener('pointermove', go);
      var show = function () {
        var w = o.way(); Remi.paper.map(map, o.now().room, all.worlds[o.now().world.mood][o.now().world.time].air, o.drawing() ? o.corner() : null, w.done && !w.way ? w.seen : null);
        state.className = 'wayState' + (w.done && !w.way ? ' no' : ''); state.textContent = '';
        state.insertAdjacentHTML('beforeend', Remi.icon(w.done && !w.way ? 'hand' : 'way'));
        state.append(el('span', { text: !w.done ? 'I look for a way to the light.' : w.way ? 'The light can be reached' + (w.foes ? ', past ' + w.foes + (w.foes > 1 ? ' foes' : ' foe') + (Remi.room.count(o.now().room, 'B') ? ' and the big one.' : '.') : '.') : w.start === 'ground' ? "I can't find a way to the light. The green lines show how far I come." : Remi.way.WHY[w.start] }));
        if (w.done && w.way) state.append(button('quiet', '', 'Show me', o.showWay));
      };
      fresh.push(show); draw.map = show; show();
      var drawn = el('div', { class: 'drawn' }), had = null, lay = function () {      // drawings that stand in the room
        var list = o.now().things || [], now = list.map(function (t) { return t.name + t.rows.length + t.rows[0]; }).join(); if (now === had) return;
        had = now; drawn.textContent = ''; if (!list.length) return;
        drawn.append(el('h3', { text: 'Your drawings' }));
        list.forEach(function (t, i) {
          var named = function (b, name) { b.setAttribute('aria-label', name); b.title = name; return b; }, move = function (by) { o.set({ things: Remi.drawing.moved(o.now(), i, by) }, 'thing.' + i); };
          var row = el('div', { class: 'drawnRow' }, [Remi.drawing.paint(el('canvas', { 'aria-hidden': 'true' }), t), named(button('quiet', 'left', '', function () { move(-1); }), 'Left'), named(button('quiet', 'right', '', function () { move(1); }), 'Right'),
            button('quiet', '', 'Take away', function () { o.set({ things: o.now().things.filter(function (x, n) { return n !== i; }) }); o.say('It is gone from the room. Undo brings it back.'); })]);
          drawn.append(row);
        });
      };
      fresh.push(lay); lay();
      into.append(mode, signs, map, state, drawn, el('div', { class: 'rowBtns' }, [button('quiet', 'broom', 'Empty room', function () { o.set({ room: Remi.room.empty(o.now().kind) }); o.say('A clean room. Draw your first block.'); }), button('quiet', 'star', 'My first room', function () { o.set({ room: rules.first }); })]));
    },
    feel: function (into) {
      var stack = el('div', { class: 'stack' }, [button('primary wide', 'star', 'The feel of the great ones', function () { o.great(); })]);
      var kind = all.games[o.now().kind || 'side-action'], part = kind.halls ? 'halls' : 'gun', gun = kind[part] || {};
      Object.keys(gun).forEach(function (id) {
        var d = gun[id];
        stack.append(slider(part + '-' + id, d[0], d[1], d[2], 100, function () { return (o.now()[part] || {})[id] || 0; }, function (v) { var c = {}, to = {}; c[id] = v; to[part] = c; o.set(to, part + '.' + id); }, function (v) { return v === 50 ? 'as tested' : v < 20 ? d[1] : v > 80 ? d[2] : 'towards ' + (v < 50 ? d[1] : d[2]); }));
      });
      PLACE.forEach(function (id) {
        var f = all.feel[id];
        stack.append(slider(id, f.name, f.low, f.high, 100, function () { return o.now().feel[id]; }, function (v) { var c = {}; c[id] = v; o.set({ feel: c }, 'feel.' + id); }, function (v) { return v === 50 ? 'as tested' : v < 20 ? f.low : v > 80 ? f.high : 'towards ' + (v < 50 ? f.low : f.high); }));
      });
      into.append(stack, el('p', { class: 'hint', text: 'Change something, then jump in the game. In the middle stand the numbers we tested.' }));
    },
    sound: function (into) {
      into.append(group('Music or sounds', 'seg', [{ id: 'tune', node: el('button', { text: 'Music' }) }, { id: 'noise', node: el('button', { text: 'Every sound' }) }], function () { return part; }, function (id) { part = id; show('sound'); panel.querySelector('.seg [aria-checked=true]').focus(); }));
      if (part === 'noise') { Remi.noises.panel(into, el, button, group, slider, { now: o.now, set: o.set, send: Remi.game.send, fresh: function (f) { fresh.push(f); }, refresh: function () { fresh.forEach(function (f) { f(); }); } }); return; }
      into.append(group('Tune', 'stack', Object.keys(all.tunes).map(function (id) { return { id: id, node: el('button', { class: 'pick row', html: Remi.icon(id === 'none' ? 'close' : 'sound') }, [el('span', {}, [el('b', { text: all.tunes[id].name }), el('small', { text: all.tunes[id].says })])]) }; }), function () { return o.now().sound.tune; }, function (id) { o.set({ sound: { tune: id } }); }));
      var loud = function (v) { return v === 0 ? 'off' : String(v); };
      into.append(el('h3', { text: 'How loud' }), el('div', { class: 'stack' }, [slider('music', 'Music', '', '', 10, function () { return o.now().sound.music; }, function (v) { o.set({ sound: { music: v } }, 'music'); }, loud), slider('loud', 'Steps and blows', '', '', 10, function () { return o.now().sound.loud; }, function (v) { o.set({ sound: { loud: v } }, 'loud'); }, loud)]));
    },
    moves: function (into) { fresh.push(Remi.animate.panel(into, el, button, group, slider, { now: o.now, set: o.set, say: o.say, send: Remi.game.send, tones: tones, refresh: function () { fresh.forEach(function (f) { f(); }); } })); },
    build: function (into) { fresh.push(Remi.builder.panel(into, el, button, group, o.build)); },
    keep: function (into) { o.keep(into, el, button); }
  };

  function show(id) {
    Remi.animate.leave(); Remi.noises.leave(); open = id; fresh = []; draw.tick = null; draw.map = null;
    var it = about(LIST.filter(function (l) { return l[0] === id; })[0]), body = el('div', { class: 'tool', id: 'tool-' + id });
    panel.textContent = '';
    panel.append(el('div', { class: 'tabs', role: 'tablist', 'aria-label': 'What to change' }, LIST.map(about).map(function (l) { return el('button', { type: 'button', role: 'tab', 'data-tool': l[0], 'aria-selected': l[0] === id, html: Remi.icon(l[0]) + '<span>' + l[1] + '</span>', onclick: function () { o.open(l[0]); } }); })),
      el('h2', { id: 'panelTitle', text: it[1] }), el('p', { class: 'lead', text: it[2] }), body);
    panel.scrollTop = 0;
    var tab = panel.querySelector('.tabs [aria-selected=true]'); tab.parentNode.scrollLeft = tab.offsetLeft - tab.parentNode.clientWidth / 2 + tab.offsetWidth / 2;      // on a narrow phone not all nine fit
    draw[id](body);
    document.querySelectorAll('#nav [role=tab]').forEach(function (b) { b.setAttribute('aria-selected', b.dataset.tool === id); b.tabIndex = b.dataset.tool === id ? 0 : -1; });
  }

  Remi.tools = {
    LIST: LIST, NAMES: NAMES, el: el, faces: faces, sounds: function (id) { part = 'noise'; Remi.noises.pick(id); },
    begin: function (host) {
      o = host; panel = document.getElementById('panel');
      var nav = document.getElementById('nav');
      LIST.forEach(function (l, i) {
        nav.append(el('button', { type: 'button', role: 'tab', class: 'navItem', 'data-tool': l[0], html: Remi.icon(l[0]) + '<span>' + l[1] + '</span><span class="state"></span>', onclick: function () { o.open(l[0]); },
          onkeydown: function (e) { var d = { ArrowDown: 1, ArrowUp: -1 }[e.key]; if (d) { e.preventDefault(); var n = nav.children[(i + d + LIST.length) % LIST.length]; n.focus(); o.open(n.dataset.tool); } } }));
      });
      setInterval(function () { if (draw.tick && !document.hidden && !o.calm()) { clock++; draw.tick(); } }, 130);
    },
    open: show, which: function () { return open; },
    map: function () { if (draw.map) draw.map(); },
    update: function () {
      fresh.forEach(function (f) { f(); });
      document.querySelector('#nav [data-tool=room] span').textContent = about(LIST[4])[1];
      var n = o.now(), own = Object.keys(n.moves).length, asks = o.build.wishes().length, s = { name: '', hero: all.heroes[n.hero.look].name, moves: own ? own + ' yours' : '', world: all.times[n.world.time].name, room: '', feel: PLACE.every(function (k) { return n.feel[k] === 50; }) && ['gun', 'halls', 'bout'].every(function (part) { return Object.keys(n[part] || {}).every(function (k) { return n[part][k] === 50; }); }) ? 'as tested' : 'yours', sound: Object.keys(n.noises).length ? Object.keys(n.noises).length + ' yours' : n.sound.tune === 'none' ? 'no tune' : '', build: { work: 'working', card: 'ready' }[Remi.helper.state().at] || (asks ? asks + (asks === 1 ? ' wish' : ' wishes') : ''), keep: '' };
      document.querySelectorAll('#nav .navItem').forEach(function (b) { b.querySelector('.state').textContent = s[b.dataset.tool]; });
    }
  };
})(globalThis);
