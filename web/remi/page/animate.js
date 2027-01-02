/* The panel "Moves": the hero as a puppet. One pulls at hands, feet, hips, head or blade, and the game paints the move anew (godot/moves.gd).
   A move is a few key poses on a line of time; the hero finds the way between them himself. All numbers come out of moves.js, all pictures out of the game:
   {e: 'clip'} says when each picture begins, {e: 'cell'} brings one, {e: 'pose'} is one pose with its joints.
   o: now() the game, set(parts, key), send(what) to the game, say(words, how), tones(hero) the forty colours of his ramps, refresh() what stands in the panel */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, WIDE = 176, HIGH = 132, FEET = [82, 116], NEAR = 26, clip = 'run', copied = null, s = null;
  var PHASE = { startup: 'He winds up.', active: 'Here the blow counts.', recovery: 'He finds back.' }, GROUPS = { ground: 'On the ground', air: 'In the air', blow: 'Blows', gun: 'With the gun', light: 'At the light' };
  var SHOW = { run: [['right', 900]], start: [['right', 250]], turn: [['right', 250], ['left', 300]], skid: [['right', 500]], crouch: [['down', 700]], cheer: [], jump: [['jump', 300]], apex: [['jump', 300]], fall: [['jump', 300]], land: [['jump', 300]], dash: [['dash', 60]], dash_end: [['dash', 60]],
    sword_1: [['attack', 60]], sword_2: [['attack', 60], ['attack', 60]], sword_3: [['attack', 60], ['attack', 60], ['attack', 60]],
    aim_f: [['attack', 60]], aim_up: [['up+attack', 200]], crouch_aim: [['down', 250], ['down+attack', 200]], air_f: [['jump', 250], ['attack', 60]], air_upf: [['jump', 250], ['right+up+attack', 90]], air_up: [['jump', 250], ['up+attack', 90]], air_downf: [['jump', 250], ['right+down+attack', 90]], air_down: [['jump', 250], ['down+attack', 90]] };
  var FINE = [['look', 0, 'Face', 'looks up', 'looks down', -60, 60], ['curl', 0, 'Back', 'bent back', 'a stoop', -60, 60], ['twist', 0, 'Shoulders', 'the far one ahead', 'the near one ahead', -1.2, 1.2], ['stretch', 0, 'Body', 'pressed together', 'drawn long', 0.8, 1.25],
    ['foot_n', 2, 'Near foot', 'toes up', 'heel up', -60, 100], ['foot_f', 2, 'Far foot', 'toes up', 'heel up', -60, 100]];

  /** A picture from the game in the colours of the hero. */
  function painted(cell, tones) {
    var text = atob(cell.data), c = document.createElement('canvas'), g = c.getContext('2d'), im;
    c.width = cell.w; c.height = cell.h; im = g.createImageData(cell.w, cell.h);
    for (var i = 0; i < text.length; i += 4) {
      if (!text.charCodeAt(i + 3)) continue;
      var r = text.charCodeAt(i), gr = text.charCodeAt(i + 1), b = text.charCodeAt(i + 2), t = gr === 254 && b === 1 ? tones[Math.round((r - 10) / 6)] : null;
      im.data[i] = t ? parseInt(t.slice(1, 3), 16) : r; im.data[i + 1] = t ? parseInt(t.slice(3, 5), 16) : gr; im.data[i + 2] = t ? parseInt(t.slice(5, 7), 16) : b; im.data[i + 3] = 255;
    }
    g.putImageData(im, 0, 0);
    return c;
  }

  function panel(into, el, button, group, slider, o) {
    var M = Remi.moves, all = Remi.all, me = s = { cells: [], begins: [], coming: null, answer: null, n: 0, playing: false, drag: null, over: 0 }, at = 0, slow = false, clock = 0, last = 0, timers = [], down = [];
    var about = function () { return M.about(clip); }, list = function () { return M.keys(o.now(), clip); }, key = function () { return M.which(list(), at); }, tones = null, toneOf = '', seen = '';
    var canvas = el('canvas', { 'aria-hidden': 'true' }), marks = el('canvas', { class: 'marks', 'aria-hidden': 'true' }), stage = el('div', { class: 'puppet' }, [canvas]), says = el('div', { class: 'puppetSays' });
    var line = el('input', { type: 'range', class: 'range time', 'aria-label': 'Time in the move', step: 1 }), place = el('p', { class: 'hint place', role: 'status' });
    var kind = Remi.choices.kind(o.now()), known = Remi.choices.table(kind), without = (all.games[kind] || {}).without || [], has = function (c) { return !!known[c] && without.indexOf(c) < 0; };
    if (!has(clip)) clip = has('run') ? 'run' : 'idle';       // a duel hero has no pictures of a run: asked for one, the game has none to send
    var pick = el('select', { class: 'field', id: 'movePick', 'aria-label': 'Which move' }, Object.keys(GROUPS).map(function (g) {
      return el('optgroup', { label: GROUPS[g] }, Object.keys(known).filter(function (c) { return has(c) && known[c].group === g; }).map(function (c) { return el('option', { value: c, text: known[c].name }); }));
    }).filter(function (g) { return g.children.length; }));
    var holds = M.HOLDS.map(function (h) {
      var b = el('button', { type: 'button', class: 'hold', 'data-hold': h[0], 'aria-label': h[2] + '. Arrows move it.' });
      b.addEventListener('keydown', function (e) {
        var d = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.key]; if (!d || !me.answer) return;
        e.preventDefault(); e.stopPropagation(); stop();
        var p = M.place(me.answer.joints, h[0]), k = e.shiftKey ? 5 : 1.5;
        edit(M.changes(me.answer.pose, M.pull(me.answer.pose, h[0], [p[0] + d[0] * k, p[1] + d[1] * k], me.answer.joints)), 'hold' + h[0]);
      });
      stage.append(b); return b;
    });

    // --- asking and changing ---------------------------------------------------------------------------------------------------------------
    function ask() { o.send({ do: 'pose', n: ++me.n, clip: clip, keys: list(), at: at, paint: true }); }
    function watch() { me.cells = []; me.begins = []; me.coming = null; me.answer = null; o.send({ do: 'clip', clip: clip }); ask(); }
    /** Parts of the pose at this moment. Where there is no key pose yet, one is made. */
    function edit(parts, as) {
      if (!me.answer || !Object.keys(parts).length) return false;
      var to = M.put(list(), clip, at, parts, me.answer.pose);
      if (!to) { o.say('Sixteen poses are enough for one move. Take one out first.', { pose: 'think' }); return false; }
      return keep(to, as);
    }
    function keep(to, as) { var m = {}; m[clip] = to; return o.set({ moves: m }, as ? 'move.' + clip + '.' + at + '.' + as : ''); }
    function go(step) {
      at = M.step(list(), clip, at, step);
      ask(); show();
    }
    function next(by) { stop(); var l = list(), i = key(), n = i >= 0 ? i + by : by > 0 ? l.findIndex(function (k) { return k.at > at; }) : l.filter(function (k) { return k.at < at; }).length - 1; go(l[(n + l.length) % l.length].at); }
    function stop() { if (me.playing) { me.playing = false; show(); } }

    // --- the picture -----------------------------------------------------------------------------------------------------------------------
    function colours() { var h = o.now().hero, now = JSON.stringify(h); if (now !== toneOf) { toneOf = now; tones = o.tones(h); me.cells.forEach(function (c) { if (c) c.canvas = null; }); if (me.answer && me.answer.cell) me.answer.cell.canvas = null; } }
    function stamp(g, cell, k, alpha) {
      if (!cell) return;
      if (!cell.canvas) cell.canvas = painted(cell, tones);
      g.globalAlpha = alpha; g.drawImage(cell.canvas, (FEET[0] - cell.x / cell.dots) * k, (FEET[1] - cell.y / cell.dots) * k, cell.w / cell.dots * k, cell.h / cell.dots * k); g.globalAlpha = 1;
    }
    function draw() {
      var wide = stage.clientWidth; if (!wide || me !== s) return;
      var k = Math.max(Math.round(wide * (root.devicePixelRatio || 1) / WIDE), 1), g = canvas.getContext('2d'), w = o.now().world, a = all.worlds[w.mood][w.time].air;
      HIGH = Math.round(stage.clientHeight / wide * WIDE); FEET[1] = HIGH - 16;                    // a phone has a lower stage
      if (canvas.width !== WIDE * k || canvas.height !== HIGH * k) { canvas.width = WIDE * k; canvas.height = HIGH * k; }
      colours(); g.imageSmoothingEnabled = false;
      var sky = g.createLinearGradient(0, 0, 0, HIGH * k); sky.addColorStop(0, a[8]); sky.addColorStop(1, a[6]); g.fillStyle = sky; g.fillRect(0, 0, WIDE * k, HIGH * k);
      g.fillStyle = a[3]; g.fillRect(0, FEET[1] * k, WIDE * k, HIGH * k); g.fillStyle = a[5]; g.fillRect(0, FEET[1] * k, WIDE * k, k);
      if (me.playing) { stamp(g, me.cells[M.shown(me.begins, clock)], k, 1); return; }
      var l = list(), i = M.near(l, at), loop = about().loop;
      [i - 1, i + 1].forEach(function (n) { var other = l[loop ? (n + l.length) % l.length : n]; if (other && l.length > 1) stamp(g, me.cells[M.shown(me.begins, Math.max(other.at, 0))], k, 0.2); });
      if (me.answer) { stamp(g, me.answer.cell, k, me.drag ? 0.45 : 1); if (me.drag) bones(g, k); }
    }
    /** While somebody pulls, the bones follow at once; the picture comes when he holds still. */
    function bones(g, k) {
      var j = me.answer.joints, p = function (v) { return [(FEET[0] + v[0]) * k, (FEET[1] + v[1]) * k]; };
      var way = function (points, wide, colour) { g.strokeStyle = colour; g.lineWidth = wide * k; g.beginPath(); points.map(p).forEach(function (q, n) { if (n) g.lineTo(q[0], q[1]); else g.moveTo(q[0], q[1]); }); g.stroke(); };
      g.lineCap = g.lineJoin = 'round';
      [['#ffffff', 2.4], ['#17352f', 0]].forEach(function (c) {
        ['_f', '_n'].forEach(function (side) { way([j['thigh' + side][0], j['thigh' + side][1], j['shin' + side][1]], 3 + c[1], c[0]); });
        way([j.upper_f[0], j.upper_f[1], j.lower_f[1]], 2.4 + c[1], c[0]); way([j.hip, j.neck], 5 + c[1], c[0]); way([j.upper_n[0], j.upper_n[1], j.lower_n[1]], 2.4 + c[1], c[0]); way([j.lower_n[1], j.tip], 1.6 + c[1], c[0]); way([j.neck, j.head], 9 + c[1], c[0]);
      });
    }
    function grips() {
      holds.forEach(function (b) {
        b.hidden = me.playing || !me.answer; if (b.hidden) return;
        var p = M.place(me.answer.joints, b.dataset.hold), x = (FEET[0] + p[0]) / WIDE, y = (FEET[1] + p[1]) / HIGH;
        b.style.left = Math.min(Math.max(x, 0.03), 0.97) * 100 + '%'; b.style.top = Math.min(Math.max(y, 0.04), 0.96) * 100 + '%';
        b.classList.toggle('held', !!me.drag && me.drag.name === b.dataset.hold);
      });
    }
    function time() {
      var a = about(), wide = marks.clientWidth, k = root.devicePixelRatio || 1, g = marks.getContext('2d'), from = M.low(clip), span = a.steps - 1 - from, css = getComputedStyle(marks), before = 0, l = list(), now = key();
      if (!wide) return;
      marks.width = wide * k; marks.height = 24 * k; g.scale(k, k);
      var x = function (step) { return 15 + (wide - 30) * Math.min(Math.max((step - from) / span, 0), 1); };
      Object.keys(a.kit.phases).forEach(function (name) { g.fillStyle = css.getPropertyValue(name === 'active' && a.contact >= 0 ? '--warm-soft' : '--accent-soft'); if (Object.keys(a.kit.phases).length > 1) g.fillRect(x(before) - 1, 0, x(before + a.kit.phases[name]) - x(before) - 1, 24); before += a.kit.phases[name]; });
      l.forEach(function (key_, i) { g.fillStyle = css.getPropertyValue(i === now ? '--accent' : '--ink-faint'); g.save(); g.translate(x(key_.at), 12); g.rotate(Math.PI / 4); var r = i === now ? 6 : 4.5; g.fillRect(-r, -r, 2 * r, 2 * r); g.restore(); });
    }

    // --- pulling ---------------------------------------------------------------------------------------------------------------------------
    var spot = function (e) { var r = stage.getBoundingClientRect(); return [(e.clientX - r.left) / r.width * WIDE - FEET[0], (e.clientY - r.top) / r.height * HIGH - FEET[1]]; };
    stage.addEventListener('pointerdown', function (e) {
      if (e.button || !me.answer) return;
      if (me.playing) { stop(); go(Math.round(clock)); return; }
      var p = spot(e), best = null, far = NEAR;
      M.HOLDS.forEach(function (h) { var j = M.place(me.answer.joints, h[0]), d = Math.hypot(j[0] - p[0], j[1] - p[1]); if (d < far) { far = d; best = h[0]; } });
      if (!best) return;
      e.preventDefault(); stage.setPointerCapture(e.pointerId);
      var j = M.place(me.answer.joints, best); me.drag = { name: best, off: [j[0] - p[0], j[1] - p[1]], first: me.answer.pose, to: null, id: e.pointerId }; draw(); grips();
    });
    stage.addEventListener('touchstart', function (e) { if (me.drag) e.preventDefault(); }, { passive: false });      // beside his joints the finger moves the page, not him
    stage.addEventListener('pointermove', function (e) {
      if (!me.drag || e.pointerId !== me.drag.id) return;
      var p = spot(e), asked = me.drag.to; me.drag.to = [p[0] + me.drag.off[0], p[1] + me.drag.off[1]];
      if (!asked) requestAnimationFrame(function () { if (me.drag && me.drag.to) { o.send({ do: 'pose', n: ++me.n, pose: M.pull(me.answer.pose, me.drag.name, me.drag.to, me.answer.joints) }); if (me.drag) me.drag.to = null; } });
    });
    var end = function (e) {
      if (!me.drag || e.pointerId !== me.drag.id) return;
      var d = me.drag, pose = d.to ? M.pull(me.answer.pose, d.name, d.to, me.answer.joints) : me.answer.pose; me.drag = null;
      me.answer.pose = d.first; if (e.type === 'pointercancel' || !edit(M.changes(d.first, pose))) ask();
      draw(); grips();
    };
    stage.addEventListener('pointerup', end); stage.addEventListener('pointercancel', end);

    // --- what can be tapped ----------------------------------------------------------------------------------------------------------------
    var play = el('button', { type: 'button', class: 'primary playIt', onclick: function () { me.playing = !me.playing; clock = Math.max(at, 0); last = 0; if (!me.playing) go(Math.round(clock)); show(); } });
    play.addEventListener('pointerdown', function (e) { e.stopPropagation(); });
    var add = button('quiet', 'plus', 'Add a pose here', function () { if (edit(me.answer ? me.answer.pose : {})) o.say('A new pose. Pull him where you want him.'); });
    var out = button('quiet', 'close', 'Take it out', function () { var l = list(), i = key(); if (i >= 0 && l.length > 1) { keep(M.take(l, i)); go(at); } });
    var move = function (text, by) { return button('quiet', '', text, function () { var l = list(), i = key(), to = i < 0 ? null : M.shift(l, clip, i, by); if (!to) return; at = to[i].at; keep(to); show(); }); }, early = move('Earlier', -1), late = move('Later', 1);
    var take = button('quiet', 'copy', 'Copy the pose', function () { if (me.answer) { copied = me.answer.pose; show(); o.say('I remember that pose. Go anywhere and put it down.'); } }), lay = button('quiet', 'keep', 'Put it here', function () { if (copied) edit(copied); });
    var back = button('quiet wide', 'undo', 'Back to the tested move', function () { keep(null); go(at); o.say('The tested move again.'); });
    var more = [['More of it', function (l) { return M.grow(l, clip, 1.2); }], ['Less of it', function (l) { return M.grow(l, clip, 0.82); }], ['Lean forward', function (l) { return M.all(l, 'lean', 8); }], ['Lean back', function (l) { return M.all(l, 'lean', -8); }]];
    var ways = group('How he gets to this pose', 'chips', Object.keys(all.eases).map(function (id) { return { id: id, node: el('button', { class: 'chip', text: all.eases[id] }) }; }), function () { var i = key(); return i < 0 ? '' : list()[i].ease; }, function (id) { var i = key(); if (i >= 0) keep(M.ease(list(), i, id)); });
    var fine = el('div', { class: 'stack' }, FINE.map(function (f) {
      var get = function () { var v = me.answer ? me.answer.pose[f[0]] : 0; v = Array.isArray(v) ? v[f[1]] : v; return Math.round(Math.min(Math.max((v - f[5]) / (f[6] - f[5]), 0), 1) * 100) || 0; };
      return slider('m-' + f[0], f[2], f[3], f[4], 100, get, function (v) {
        if (!me.answer) return; var to = f[5] + (f[6] - f[5]) * v / 100, parts = {}, was = me.answer.pose[f[0]];
        if (Array.isArray(was)) { parts[f[0]] = was.slice(); parts[f[0]][f[1]] = to; } else parts[f[0]] = to;
        stop(); if (edit(M.tidy(parts), f[0])) me.answer.pose[f[0]] = parts[f[0]];
      }, function (v) { return v < 25 ? f[3] : v > 75 ? f[4] : ''; });
    }));
    var elbow = function (text, name) { return button('quiet', '', text, function () { if (me.answer) { var p = {}; p[name] = me.answer.pose[name] > 0 ? -1 : 1; stop(); edit(p); } }); };
    function press(act, on) { down = down.filter(function (a) { return a !== act; }).concat(on ? act : []); o.send({ do: 'press', act: act, down: on }); }
    /** Nothing more is shown, and no key stays down. */
    me.hush = function () { timers.forEach(clearTimeout); timers = []; down.forEach(function (act) { press(act, false); }); };
    var tryIt = button('quiet', 'hand', 'See it in the game', function () {
      me.hush(); o.send({ do: clip === 'cheer' ? 'glad' : 'play' }); var t = 120;
      SHOW[clip].forEach(function (p) { [true, false].forEach(function (on) { p[0].split('+').forEach(function (act) { timers.push(setTimeout(press, t, act, on)); }); t += on ? p[1] : 170; }); });
    });
    var tempo = button('quiet', '', 'Slowly', function () { slow = !slow; show(); });
    pick.addEventListener('change', function () { clip = pick.value; at = 0; clock = 0; me.playing = false; line.min = M.low(clip); go(M.about(clip).contact > 0 ? M.about(clip).contact : 0); watch(); show(); });
    line.addEventListener('input', function () { me.playing = false; go(+line.value); });

    function show() {
      var l = list(), i = key(), a = about(), own = M.own(o.now(), clip), left = me.coming && me.coming.painting ? me.coming.begins.length - me.coming.cells.length : 0;
      if (pick.value !== clip) pick.value = clip;
      Array.from(pick.options).forEach(function (op) { op.textContent = known[op.value].name + (M.own(o.now(), op.value) ? ' (yours)' : ''); });
      line.min = M.low(clip); line.max = a.steps - 1; line.value = Math.round(me.playing ? clock : at); line.style.setProperty('--at', '0%');
      line.setAttribute('aria-valuetext', 'step ' + Math.round(at) + ' of ' + a.steps + (i >= 0 ? ', pose ' + (i + 1) : ''));
      if (play.dataset.on !== String(me.playing)) { play.dataset.on = me.playing; play.innerHTML = Remi.icon(me.playing ? 'stop' : 'play'); play.setAttribute('aria-label', me.playing ? 'Stop the move' : 'Play the move'); }
      add.hidden = i >= 0; out.hidden = i < 0; out.disabled = l.length < 2; early.disabled = i < 0 || !M.shift(l, clip, i, -1); late.disabled = i < 0 || !M.shift(l, clip, i, 1); lay.disabled = !copied; back.hidden = !own; tryIt.hidden = !SHOW[clip] || !!o.now().gun && known[clip].group === 'blow';      // his big button shoots there
      tempo.setAttribute('aria-pressed', slow); ways.parentNode.hidden = i < 0;
      var phase = '', before = 0; Object.keys(a.kit.phases).forEach(function (p) { if (at >= before && at < before + a.kit.phases[p] && a.contact >= 0) phase = PHASE[p] || ''; before += a.kit.phases[p]; });
      place.textContent = me.playing ? 'He does it over and over. Tap him to stop there.' : at < 0 ? 'How he comes in, from another move.' : (i >= 0 ? 'Pose ' + (i + 1) + ' of ' + l.length + '. ' : 'Between two poses. Pull at him and it becomes a pose. ') + phase;
      says.textContent = !Remi.game.running() ? 'One moment, the game is still coming.' : left > 0 ? 'I paint: ' + left + (left === 1 ? ' picture' : ' pictures') + ' to go.' : '';
      time(); draw(); grips();
    }

    stage.append(says, play); into.append(pick, stage, el('div', { class: 'timeline' }, [marks, line]), place,
      el('div', { class: 'rowBtns transport' }, [el('button', { type: 'button', class: 'quiet', 'aria-label': 'The pose before', html: Remi.icon('left'), onclick: function () { next(-1); } }), el('button', { type: 'button', class: 'quiet', 'aria-label': 'The next pose', html: Remi.icon('right'), onclick: function () { next(1); } }), tempo, tryIt]),
      el('h3', { text: 'This pose' }), el('div', { class: 'rowBtns' }, [add, out, early, late, take, lay]),
      el('div', {}, [el('h3', { text: 'How he gets here' }), ways]),
      el('h3', { text: 'The whole move' }), el('div', { class: 'rowBtns' }, more.map(function (m) { return button('quiet', '', m[0], function () { keep(m[1](list())); }); })),
      el('details', { class: 'fine' }, [el('summary', { text: 'Finer: face, back, shoulders, feet' }), fine, el('div', { class: 'rowBtns' }, [elbow('Bend the near elbow the other way', 'bend_n'), elbow('Bend the far elbow the other way', 'bend_f')])]),
      back, el('p', { class: 'hint', text: 'How long a move takes and when a blow counts stay as we tested it. So your game plays as well as before, only the pictures are yours.' }));

    /** Each moment while it plays: sixty steps a second, or a quarter of that. A blow stands still for a moment before it begins again. */
    (function tick(t) {
      if (me !== s || !canvas.isConnected) return;
      requestAnimationFrame(tick);
      if (!me.playing) return;
      var a = about(), by = last ? Math.min((t - last) / 1000, 0.1) * 60 * (slow ? 0.25 : 1) : 0; last = t; clock += by;
      if (clock >= a.steps + (a.loop ? 0 : 24)) clock = a.loop ? clock % a.steps : 0;
      line.value = Math.min(Math.round(clock), a.steps - 1); draw();
    })(0);
    new ResizeObserver(function () { if (me === s) { time(); draw(); } }).observe(stage);

    me.heard = function (w) {
      if (w.e === 'clip' && w.clip === clip) { me.coming = { round: w.round, begins: w.begins, cells: [], painting: w.painting }; if (!w.painting) me.cells = []; }
      if (w.e === 'cell' && me.coming && w.round === me.coming.round) {
        me.coming.cells[w.i] = w.cell;
        if (me.coming.cells.length === me.coming.begins.length) { me.cells = me.coming.cells; me.begins = me.coming.begins; me.coming = null; }
      }
      if (w.e === 'pose' && w.n === me.n) { me.answer = { pose: w.pose, joints: w.joints, cell: w.cell || (me.answer && me.answer.cell) }; }
      if (w.e === 'pose' && me.drag) { draw(); grips(); } else if (w.e === 'pose') o.refresh(); else if (w.e === 'clip' || w.e === 'cell') show();
      if (w.e === 'full') o.say('My sheet of paper is full. Give one of your moves back, then I can paint this one.', { pose: 'oops' });
    };
    me.wake = watch;
    var fresh = function () { var now = JSON.stringify([o.now().moves[clip], o.now().hero.look]); if (now !== seen) { var first = !seen; seen = now; if (!first && !me.drag) ask(); } show(); };
    at = about().contact > 0 ? about().contact : 0; watch(); fresh();
    return fresh;
  }

  Remi.animate = {
    panel: panel, heard: function (w) { if (s) s.heard(w); }, wake: function () { if (s) s.wake(); },
    leave: function () { if (s) { s.hush(); s = null; Remi.game.send({ do: 'clip', clip: '' }); } }, pick: function (c) { if (Remi.choices.table()[c]) clip = c; }
  };
})(globalThis);
