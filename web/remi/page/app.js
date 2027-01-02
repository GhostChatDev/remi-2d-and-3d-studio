/* Puts the parts together: what is chosen now, undo, what is kept in this browser, the game, Remi's answers. */
(function (root) {
  'use strict';
  var Remi = root.Remi, all = Remi.all, C = Remi.choices, by = function (id) { return document.getElementById(id); }, html = document.documentElement;
  var now = C.first(), past = [], next = [], id = '', merged = '', mergedAt = 0, way = { done: false }, verdict = null, wayTimer = 0, wayRun = 0, drawing = false, sign = '#', wishes = [], shelf, opened = '', full = false, keepTimer = 0, prefs = {}, paper, sent = 0, sendTimer = 0, inking = false, was = { mode: '' }, stroke = null, returnTo = null, ready = false, guest = false, torn = '', linked = { game: null, text: '' }, mine = false, taken = false, lookTimer = 0, helped = null;      // helped: see "the helper". mine: changed here since it was last kept. taken: it lies here as another tab wrote it

  // --- kept in this browser, if it may be: shelf.js ----------------------------------------------------------------------------------------
  function keepHere() {
    clearTimeout(keepTimer); keepTimer = 0;
    if (guest) return;                                                     // a friend's game: nothing is kept before somebody makes it theirs
    var did = store(taken), called = now.name;
    if (did === 'newer' && !mine) { takeOver(); return; }
    if (did === 'newer') {                                                 // both tabs were changed: neither is lost
      id = 'g' + Date.now().toString(36); now = C.change(now, { name: shelf.copied(called) }); if (helped) helped.without = C.change(helped.without, { name: now.name }); did = store(); send(); show();
      say('You changed "' + called + '" in another tab too. What you made here is "' + now.name + '" now.', { must: true, pose: 'think' });
    }
    if (did === 'ok') mine = false;
    if (did === 'full' && !full) say('No room left in this browser. Delete an old game, or save this one as a file.', { must: true, pose: 'oops', acts: [['Open Keep', function () { open('keep'); }]] });
    full = did === 'full'; listGames();
  }
  /** A change of the helper that nobody has kept yet does not lie on the shelf as the game, only as a step for Redo: whoever goes away and comes back finds the game from before,
      and what was paid for is one tap away. */
  function store(still) {
    if (!helped) return shelf.put(id, now, wishes, past, next, still);
    var old = past.slice(0, Math.max(past.indexOf(helped.from), 0)); shelf.set('helped', id); shelf.set('paid', (Remi.helper.state().card || {}).cost || '');
    return shelf.put(id, helped.without, wishes, alike(helped.from, helped.without) ? old : old.concat(helped.from), [now], still);
  }
  /** The open game as another tab has left it, with its steps. */
  function takeOver() {
    var t = shelf.at(id); if (!t) return;
    if (helped && !alike(t.game, helped.without) && !alike(t.game, now)) {      // the change of the helper that lies there unkept is laid over what the other tab made
      var before = helped.without; past = shelf.steps(id).past.concat(t.game); next = []; now = Remi.helper.lay(before, now, C.clean(t.game)).game; helped = { from: t.game, without: C.clean(t.game) }; shelf.know(id); taken = true; mine = false; wishes = t.wishes; merged = ''; after({}, true); listGames();
      say('You changed "' + now.name + '" in another tab. It is all in here, and the new change waits for you: keep it, or take it back.', { must: true, pose: 'think' }); return;
    }
    if (helped && alike(t.game, now)) { helped = null; Remi.helper.gone(true); }      // it was kept over there
    if (alike(t.game, helped ? helped.without : now)) { shelf.know(id); taken = true; mine = false; listGames(); return; }      // it was only opened there
    var steps = shelf.steps(id); shelf.know(id); taken = true; mine = false; now = C.clean(t.game); wishes = t.wishes; past = steps.past; next = steps.next; merged = ''; verdict = null; after({}, true); listGames();
    say('You changed "' + now.name + '" in another tab. Here it is.');
  }
  /** The same game, whether its way was found already or not. */
  function alike(a, b) { return JSON.stringify(C.change(a, { way: 0 })) === JSON.stringify(C.change(b, { way: 0 })); }
  /** Another tab wrote something, or this one was away for a while. */
  function lookAgain() {
    shelf.look(); if (shelf.newer(id) && !guest && !keepTimer) takeOver(); else listGames();
  }
  /** Before another game comes, and before the page goes. */
  function keepNow() { if (keepTimer) keepHere(); }
  function listGames() {
    var box = by('games'), el = Remi.tools.el, lost = shelf.lost();
    box.textContent = '';
    if (!shelf.can) { box.append(el('p', { class: 'empty', text: 'This page may not keep anything here. Use Keep to save a file.' })); return; }
    shelf.list().forEach(function (k) {
      var t = shelf.at(k), g = t ? t.game : C.first(), name = shelf.name(k), a = all.worlds[g.world.mood][g.world.time].air, more = opened === k;
      box.append(el('div', { class: 'game' + (more ? ' more' : '') }, [
        el('button', { type: 'button', class: 'navItem', 'aria-current': k === id, html: '<i style="background:linear-gradient(' + a[6] + ',' + a[3] + ')"></i>', onclick: function () { if (k !== id) openGame(k, 'Here is "' + name + '" again.'); menu(false); } }, [el('span', { text: name })]),
        el('button', { type: 'button', class: 'icon dots', 'aria-expanded': more, 'aria-label': 'Copy or delete ' + name, title: 'Copy or delete', html: Remi.icon('dots'), onclick: function () { opened = more ? '' : k; listGames(); var b = box.querySelector(more ? '[aria-current=true]' : '.gameActs button'); if (b) b.focus(); } })
      ].concat(!more ? [] : [el('div', { class: 'gameActs' }, [
        el('button', { type: 'button', html: Remi.icon('copy') + 'Copy', disabled: t ? null : '', onclick: function () { copyGame(k); menu(false); } }),
        el('button', { type: 'button', html: Remi.icon('bin') + 'Delete', onclick: function () { dropGame(k); menu(false); } })])])));
    });
    if (lost) box.append(el('button', { type: 'button', class: 'navItem lost', html: Remi.icon('undo'), onclick: function () { bringBack(); menu(false); } }, [el('span', { text: 'Bring back "' + lost.name + '"' })]));
  }
  function openGame(k, words) {
    shelf.look(); var t = shelf.at(k);
    if (t) { load(t.game, words, k, t.wishes); unkept(); } else say('A newer Remi made "' + shelf.name(k) + '". Load this page again, then it opens.', { must: true, pose: 'think' });
  }
  /** Another game comes. Gives what there is to say about a wish that was still being worked on in the old one. */
  function load(game, words, as, asked) {
    var at = now.name, left = Remi.helper.leave(), more = left ? ' I stopped working on "' + at + '": ' + (left.good ? 'one try was ready, and it waits for you there.' : 'nothing was changed there.') + spent(left) : '';
    keepNow(); leave(); opened = ''; helped = null; Remi.helper.forget();
    var steps = as ? shelf.steps(as) : { past: [], next: [] };
    id = as || 'g' + Date.now().toString(36); past = steps.past; next = steps.next; now = C.clean(game); wishes = asked || []; verdict = null; taken = false; mine = !as; if (as) shelf.know(as); Remi.builder.forget(); after({ whole: true }); if (words || left) say((words + more).trim(), { pose: 'cheer', must: !!left }); return more;
  }
  function spent(left) { return left.cost ? ' It cost ' + left.cost + '.' : left.open ? ' Ghost Chat shows what it cost.' : ''; }
  function copyGame(k) {
    if (guest) { own(); return; }
    keepNow(); shelf.look(); var t = k && k !== id ? shelf.at(k) : { game: now, wishes: wishes }, name = shelf.copied(t.game.name);
    load(C.change(t.game, { name: name }), '"' + name + '" is a copy. Try something wild in it: "' + t.game.name + '" stays as it is.', '', t.wishes.slice());
  }
  function dropGame(k) {
    if (guest) { say('This one lives in its link. On your shelf there is nothing to delete.'); return; }
    k = k || id; var left = k === id && Remi.helper.leave(true); keepHere();      // also one that was never kept can be brought back
    var name = shelf.name(k), to; if (!name) { opened = ''; listGames(); return; }      // a second click: it is gone already
    shelf.drop(k); opened = '';
    if (k === id) { to = shelf.list().filter(shelf.at)[0]; if (to) openGame(to, ''); else load({ remi: 1, name: another() }, ''); }
    listGames();
    say('"' + name + '" is gone.' + (left ? ' I stopped working on it.' + spent(left) : '') + (k === id || !to ? '' : ' Here is "' + now.name + '".'), { must: true, acts: [['Bring it back', bringBack, true]] });
  }
  function bringBack() {
    if (!shelf.lost()) { ACT.undo(); return; }
    keepNow(); var k = shelf.back(); openGame(k, '"' + shelf.name(k) + '" is back.'); listGames();
  }

  // --- changing ---------------------------------------------------------------------------------------------------------------------------
  /** The only way to change anything. key: changes with the same key within a second are one step for Undo (a slider, a name being written). */
  function set(parts, key) {
    var to = changed(now, parts), t = Date.now();
    if (JSON.stringify(to) === JSON.stringify(now)) { Remi.tools.update(); return false; }
    if (!(key && key === merged && t - mergedAt < 1200)) { past.push(now); if (past.length > 80) past.splice(helped && past[0] === helped.from ? 1 : 0, 1); }
    if (C.kind(to) !== C.kind(now)) leftBehind(now);
    merged = key || ''; mergedAt = t; next = [];
    var old = now; now = to; mine = true; taken = false; aside(old); after({ room: old.room !== to.room || old.feel !== to.feel, old: old });
    return true;
  }
  function changed(game, parts) { return C.change(game, parts.kind && parts.kind !== C.kind(game) && !parts.room ? Object.assign({}, there(parts.kind), parts) : parts); }
  /** What another kind of game brings along when somebody only picks it. A kind with a room of another size: as he left it, or else
      the place and the tune of its first beginning. */
  function there(kind) {
    var roomless = !all.games[C.kind(now)].room, wide = C.rules(kind).wide, starts = all.games[kind].room && all.games[kind].starts, first = starts && starts[Object.keys(starts)[0]].game, was = past.filter(function (g) { return C.kind(g) === kind; }).pop() || (shelf.get('rooms') || {})[id + '/' + kind];
    if (was && (all.games[kind].wide || wide !== now.room[0].length)) return { room: was.room, world: was.world, sound: { tune: was.sound.tune }, gun: was.gun, halls: was.halls };
    if (was && roomless) return { room: was.room };                          // he comes from a run: the room is the one that was left
    return first && !was ? { room: first.room, world: first.world, sound: { tune: first.sound.tune } } : {};
  }
  /** What a kind of this game looked like when another was picked: Undo holds only so many steps, and only twenty of them over a reload. */
  function leftBehind(g) {
    if (!all.games[C.kind(g)].room || guest) return;
    var rooms = shelf.get('rooms') || {};
    delete rooms[id + '/' + C.kind(g)]; rooms[id + '/' + C.kind(g)] = C.clean(g);      // the latest stands last
    Object.keys(rooms).slice(0, -40).forEach(function (k) { delete rooms[k]; });
    shelf.set('rooms', rooms);
  }
  function step(from, to, words) {
    if (guest) return;
    if (!from.length) { say(from === next ? 'There is nothing more to bring back.' : 'There is nothing more to take back.'); return; }
    var old = now;
    to.push(now); now = from.pop(); Remi.helper.moved(old, now); merged = ''; mine = true; taken = false; aside(old); after({}); say(words, { line: Remi.exact.receipt(old, now) });
  }
  function after(what, kept) {
    var old = what.old;
    if (!old || C.kind(old) !== C.kind(now) || JSON.stringify(old.room) !== JSON.stringify(now.room) || JSON.stringify(old.feel) !== JSON.stringify(now.feel)) find();
    clearTimeout(keepTimer); keepTimer = kept ? 0 : setTimeout(keepHere, 400);      // first: whatever goes wrong in drawing the page, nothing is lost
    Remi.frog.settle(); send(); show(); if (Remi.tools.which() === 'keep') packed();
  }
  /** Not more than ten times a second: a slider sends faster than anybody sees. While a line is drawn not twice a second: each time the game builds the whole room anew, and the paper shows the line at once. */
  function send() {
    var wait = (inking ? 600 : 90) - (Date.now() - sent);
    clearTimeout(sendTimer);
    if (wait > 0) { sendTimer = setTimeout(send, wait); return; }
    sent = Date.now(); Remi.game.send({ do: 'choose', choices: now, best: now.road ? bests()[id] || 0 : undefined });
  }
  /** Is this a game without a room, in which he runs by himself? */
  function runs(g) { return !all.games[C.kind(g || now)].room; }
  /** How far somebody came, of each game on the shelf. */
  function bests() { return shelf.get('best') || {}; }
  function farther(n) { if (!guest && now.road && n > (bests()[id] || 0)) { var b = bests(); Object.keys(b).forEach(function (k) { if (!shelf.name(k) && k !== id) delete b[k]; }); b[id] = n; shelf.set('best', b); } }
  /** Another kind of game: its buttons for thumbs, its tools, and what one could say to him. */
  var kind = '';
  function dress() {
    if (kind === C.kind(now)) return;
    var first = !kind; kind = C.kind(now); document.body.dataset.kind = kind; by('canvas').setAttribute('aria-label', all.games[kind].canvas); var hit = by('pad').querySelector('[data-act=attack]'); if (hit) hit.setAttribute('aria-label', now.gun ? 'Shoot' : 'Hit'); var hard = by('pad').querySelector('[data-act=shoot]'); if (hard) hard.setAttribute('aria-label', now.bout ? 'Throw' : runs() ? 'Kick' : 'Heavy');
    by('ideas').textContent = '';
    (now.bout ? ['A better rival', 'An easier rival', 'Longer rounds', 'A narrow stage', 'Make it evening', 'Back to a room'] : runs() ? ['More boxes', 'No spikes', 'Make it night', 'Jump higher', 'Blue hero', 'Back to a room'] : now.gun ? ['Shoot faster', 'Heavier shots', 'One more flyer', 'A weaker boss', 'Make it evening', 'Back to a room'] : now.halls ? ['Higher second jump', 'Weaker foes', 'One more umbrella', 'One more seat', 'Make it evening', 'Back to a room'] : ['Make it night', 'Make it an endless run', 'Make it run and shoot', 'Make it a castle', 'Make it a duel', 'Jump higher', 'More foes', 'Blue hero', 'Call it Moss Bell']).forEach(function (t) { by('ideas').append(Remi.tools.el('button', { type: 'button', text: t, onclick: function () { wish(t); } })); });
    if (first) return;
    if (drawing) draw(false);
    Remi.tools.open(Remi.tools.which());
  }
  function show() {
    dress();
    by('gameName').textContent = now.name; document.title = now.name + ' · Remi Game Studio';
    by('undo').disabled = !past.length; by('redo').disabled = !next.length;
    Remi.tools.update(); if (paper) paper.show(now.room);
  }

  // --- the helper: helper.js ----------------------------------------------------------------------------------------------------------------
  /* His change is one step for Undo, however many tries it took. Until somebody keeps it, two more things are known: from, the game in `past` right before it, and without, the
     game as it would be without it. Whatever a person does by hand meanwhile goes into both, so taking his change back never takes theirs. */
  function aside(old) {
    if (!helped) return;
    if (past.indexOf(helped.from) < 0) { helped = null; shelf.set('helped', ''); Remi.helper.gone(); } else helped.without = Remi.helper.lay(old, helped.without, now).game;      // gone: taken back by the Undo above the game
  }
  function land(to) { var old = now; past.push(now); if (past.length > 80) past.splice(helped && past[0] === helped.from ? 1 : 0, 1); next = []; merged = ''; helped = { from: now, without: now }; now = to; mine = true; taken = false; if (drawing && runs()) draw(false); after({ old: old }); }
  function keepHelp() { helped = null; shelf.set('helped', ''); mine = true; taken = false; clearTimeout(keepTimer); keepTimer = setTimeout(keepHere, 400); }
  function takeBack(quiet) {
    var h = helped, old = now; if (!h) return;
    if (past[past.length - 1] === h.from && alike(h.from, h.without)) { past.pop(); next.push(now); now = h.from; } else { past.push(now); next = []; now = h.without; }
    helped = null; shelf.set('helped', ''); merged = ''; mine = true; taken = false; after({}); Remi.helper.gone(); if (!quiet) say(alike(h.from, h.without) ? 'Taken back. Your game is as it was.' : 'Taken back. What you did yourself meanwhile stays.', { line: Remi.exact.receipt(old, now), must: true });
  }
  /** The page goes while a wish is worked on. A try that was good already waits behind Redo, as every change that nobody has kept; else he says at the next visit what became of it. */
  function goes() {
    var left = Remi.helper.leave(); if (left && !left.good) shelf.set('helping', { id: id, cost: left.cost, open: left.open });
    keepNow();
  }
  /** Somebody left with a change that was neither kept nor taken back: it waits behind Redo. */
  function unkept() {
    var left = shelf.get('helping'), paid = shelf.get('paid');
    if (left && left.id === id) { shelf.set('helping', ''); say('Welcome back. You left while I worked, so nothing was changed. Your wish is still in the box.' + spent(left), { must: true, pose: 'think', acts: [['Open Build', function () { open('build'); }, true]] }); return true; }
    if (shelf.get('helped') !== id || !next.length) return false;
    shelf.set('helped', ''); say('You never kept my last change. Put it in?' + (typeof paid === 'string' && paid ? ' It cost ' + paid + '.' : ''), { must: true, pose: 'think', acts: [['Put it in', ACT.redo, true]] }); return true;
  }
  /** One line over the game, for somebody who plays: his bubble is not seen there. */
  function news(text) {
    var e = by('news'); if (!e) { e = Remi.tools.el('div', { id: 'news', role: 'status' }); document.body.append(e); }
    e.textContent = text; e.hidden = false; clearTimeout(newsTimer); newsTimer = setTimeout(function () { e.hidden = true; }, 7000);
  }
  var newsTimer;
  function helperSays(what) {
    if (what === 'ready') { news('Your wish is ready. Close the game with X, and I show it.'); return; }
    var open_ = Remi.tools.which() === 'build', card = Remi.helper.state().card, look = open_ ? [] : [['Look', function () { open('build'); }, true]], line = {
      start: ['I pass it on. Go on playing or changing things, I tell you when it is there.', 'think'], done: ['There it is, and it runs already. Keep it, or take it back?', 'cheer'], same: ['Nothing was changed this time.', 'think'], big: ['That is a bigger thing. Ghost Code builds it.', 'think'],
      kept: ['Kept. What next?', 'cheer'], more: ['Kept. What shall be changed now?', 'cheer'], empty: ['Tell me first what shall be different.', 'think'], stopped: ['Stopped. Nothing was changed.', 'idle'], no: ['All right, then not. Your wish is still there.', 'idle'], price: ['The price has changed, so I asked nobody yet. Read it again.', 'think'],
      yes: ['Ghost Chat asks you first. Say yes over there, then it goes on. I wait.', 'think'], goes: ['Thank you. It is being worked on now.', 'cheer'], sign_in: ['Sign in first. Your wish waits here.', 'think'] }[what] || ['That did not work. Your game is as it was, and your wish is still there.', 'oops'];
    say(line[0], { must: true, pose: line[1], line: what === 'done' && card && card.cost ? card.cost : '', acts: /^(start|empty|yes|goes)$/.test(what) ? [] : what === 'done' ? look.concat([['Play', function () { play(true); }, open_]]) : look });
  }

  // --- is there a way to the light? ---------------------------------------------------------------------------------------------------------
  var NO_START = Remi.way.WHY;
  function find() {
    var mine = ++wayRun, search;
    way = { done: false, start: 'ground' }; clearTimeout(wayTimer);
    if (runs()) { way = { done: true, way: null, start: 'run' }; verdict = null; now.way = []; return; }       // no light, no way: nothing to look for
    wayTimer = setTimeout(function slice() {
      if (mine !== wayRun) return;
      if (!search) search = Remi.way.search(now.room, C.numbers(now.feel), C.body(now));
      var end = performance.now() + 7;
      while (!search.done && performance.now() < end) search.next();
      if (!search.done) { wayTimer = setTimeout(slice, 0); return; }
      search.next(); way = { done: true, way: search.way, seen: search.seen, start: search.start, foes: search.foes };
      now.way = search.way || []; keepHere(); Remi.tools.map();
      var before = verdict; verdict = !!way.way;                                 // what he said last, also when somebody drew on while he was still looking
      if (before !== false && !way.way) say(way.start === 'ground' ? "Wait. Like this I can't find a way to the light." : NO_START[way.start], { must: true, pose: 'oops', acts: [['Undo', function () { step(past, next, 'Taken back.'); }]].concat(drawing ? [] : [['Draw', function () { open('room'); }]]) });
      else if (before === false && way.way) say('Now it works! The light can be reached.', { must: true, pose: 'cheer', acts: [['Show me', showWay, true]] });
    }, 260);
  }

  /** What is saved carries the way with it, for the tests of the game: so it waits until the search is over. */
  function settled() {
    var g = now, search;                                                   // the game as it is at the tap: whatever is opened or changed meanwhile, this one is packed
    return new Promise(function (go) {
      (function look() {
        if (g === now ? way.done || !ready : runs(g)) { go(g); return; }
        if (g === now) { setTimeout(look, 30); return; }
        if (!search) search = Remi.way.search(g.room, C.numbers(g.feel), C.body(g));
        var end = performance.now() + 7; while (!search.done && performance.now() < end) search.next();
        if (!search.done) { setTimeout(look, 0); return; }
        search.next(); g.way = search.way || []; go(g);
      })();
    });
  }

  // --- the game -----------------------------------------------------------------------------------------------------------------------------
  /** Does a person play this run? The game goes on beside the tools as well, and there he runs by himself until something stops him. */
  var began = 0, pressed = 0;
  function played() { return document.body.classList.contains('playing') || pressed > 0 && pressed > began - 800; }
  function heard(w) {
    Remi.animate.heard(w); Remi.noises.heard(w);
    var frog = Remi.frog;
    if (w.e === 'jump') frog.hop();
    if (w.e === 'hurt') frog.pose('oops', 900);
    if (w.e === 'loud') set({ sound: { loud: w.loud, music: w.music } }, 'loud');      // somebody turned it in the pause menu
    if (w.e === 'foe') { frog.pose('cheer', 1300); frog.remark(w.left ? 'One less. ' + w.left + ' to go.' : Remi.room.count(now.room, 'B') ? 'That was the last small one.' : 'That was the last one!'); }
    if (w.e === 'big') { if (w.how === 'wakes') frog.say('There it is! Not too near. It always shows what comes next.', { pose: 'oops' }); else if (w.how === 'down') frog.say('The big one is down! Now to the light.', { pose: 'cheer' }); else frog.remark('It is getting angry. New tricks!'); }
    if (w.e === 'skill') frog.say(w.sign === 'j' ? 'Wings! Jump, and once more in the air.' : 'Claws! Hold a wall, and jump off it, higher and higher.', { pose: 'cheer' });
    if (w.e === 'seat') frog.remark('A good place to rest. If he falls, he wakes here.');
    if (w.e !== 'now') return;
    if (typeof w.coins === 'number' && !runs() && was.coins !== undefined && w.coins > was.coins && w.coins === was.all) frog.say('Every single coin!', { pose: 'cheer' });
    if (w.best > 0) { if (played()) farther(w.best); else if (runs() && !guest && w.best > (bests()[id] || 0)) { w.best = bests()[id] || 0; send(); } }      // he ran against something while nobody played: that counts for nothing, and the flag goes back
    if (w.mode && w.mode !== was.mode) {
      if (w.mode === 'won') frog[played() ? 'say' : 'remark']('You are there! ' + w.time + ' seconds.' + (was.all && (w.coins === undefined ? was.coins : w.coins) < was.all ? ' Some coins are still waiting.' : ''), { pose: 'cheer' });
      if (w.mode === 'lost' && !played()) setTimeout(function () { if (was.mode === 'lost' && !played() && !drawing) Remi.game.send({ do: 'title' }); }, 1500);      // nobody lost: the game waits again for whoever plays
      else if (now.bout && (w.mode === 'lost' || w.mode === 'won')) { var r = w.rounds || was.rounds || [0, 0]; frog.say(w.mode === 'won' ? r[0] + ' to ' + r[1] + '. You win! A better rival you find in Stage.' : r[0] + ' to ' + r[1] + '. Guard when he winds up, then strike. Again?', { pose: w.mode === 'won' ? 'cheer' : 'oops' }); }
      else if (w.mode === 'lost' && runs()) { var far = w.metres === undefined ? was.metres : w.metres; frog.say(far + ' metres. ' + (far > 0 && far >= was.best0 ? 'That is the farthest so far!' : 'Jump to run again.'), { pose: far >= was.best0 ? 'cheer' : 'oops' }); }
      else if (w.mode === 'lost') frog.remark('Down. It happens to the best. ' + (document.body.classList.contains('touch') ? 'Tap' : 'Jump') + ' to try again.', { pose: 'oops' });
    }
    if (w.mode === 'play') { was.best0 = was.best || 0; began = Date.now(); }      // the best before this run
    Object.keys(w).forEach(function (k) { was[k] = w[k]; }); document.body.dataset.mode = was.mode;
    if (w.cx !== undefined || w.cy !== undefined) { if (paper && drawing) paper.show(null, { x: was.cx, y: was.cy }); if (drawing) Remi.tools.map(); }
  }
  function draw(on) {
    if (on === drawing || on && runs()) return;
    drawing = on; document.body.classList.toggle('drawing', on);
    Remi.game.send({ do: 'draw', on: on }); paper.open(on);
    if (on) { paper.show(now.room, { x: was.cx || 0, y: was.cy === undefined ? 306 : was.cy }); Remi.frog.look(by('grid')); } else by('canvas').focus({ preventScroll: true });
    Remi.tools.update();
  }
  var WHY = { needed: 'That one has to stay. Take its own sign to move it.', edge: 'The outer wall stays, or he falls out of the world.', coins: 'My purse is full: 99 coins.', foes: 'Twelve foes are enough for one room.' };
  function stamp(cells, what, first) {
    var room = now.room, why = '', at = null;
    cells.forEach(function (c) { var r = Remi.room.put(room, c[0], c[1], what, now.kind); room = r.room; if (r.why) { why = r.why; at = c; } });
    if (first) { stroke = 'stroke' + Date.now(); inking = true; }              // a stroke of a finger or the mouse; it ends with end()
    mergedAt = Date.now();                                                 // a stroke is one step for Undo, however long it takes
    if (room !== now.room) set({ room: room }, stroke);
    if (why && (first || why !== 'needed')) { paper.warn(at[0], at[1]); if (first) say(why === 'foes' && now.halls ? 'Enough of those for one castle.' : why === 'foes' && now.gun ? 'Enough of those for one roof.' : why === 'edge' && now.gun ? 'The outer walls stay, and so does the sky.' : WHY[why], { pose: 'think' }); }
  }

  var begun = -1000, ended = -1000;
  /** While somebody plays, the studio lies dark behind the game: no thumb that slips off a button may reach anything there. It once made another game of the one that was played. */
  function away(on) { document.querySelectorAll('.sidebar, .pageHeader, .ownRow, .panel, .composerWrap').forEach(function (n) { n.inert = on; }); }
  function play(on) {
    if (on) {
      if (!ready) return;
      away(true);
      returnTo = document.activeElement; draw(false); begun = performance.now(); document.body.classList.add('playing'); Remi.frog.clear();
      Remi.game.send({ do: 'play' }); by('canvas').focus();
      var want = html.requestFullscreen || html.webkitRequestFullscreen;
      if (want) try { Promise.resolve(want.call(html)).then(function () { if (screen.orientation && screen.orientation.lock) screen.orientation.lock('landscape').catch(function () {}); }).catch(function () {}); } catch (e) { /* the window is large enough too */ }
    } else {
      away(false); document.body.classList.remove('playing'); ended = performance.now();
      if (was.mode === 'pause') Remi.game.send({ do: 'play' });            // nobody finds the pause menu from out here
      if (document.fullscreenElement) document.exitFullscreen().catch(function () {});
      by('canvas').focus({ preventScroll: true });
    }
  }

  // --- words --------------------------------------------------------------------------------------------------------------------------------
  function say(words, how) { Remi.frog.say(words, how); }
  /** What is asked for and Remi cannot do himself. It is kept with the game, so that it is still there after a sign-in. */
  function asks(list) { if (list) { wishes = Remi.builder.lines(list.join('\n')); mine = true; taken = false; Remi.tools.update(); clearTimeout(keepTimer); keepTimer = setTimeout(keepHere, 400); } return wishes; }
  var ACT = {
    copy: function () { copyGame(); }, drop: function () { dropGame(); }, back: function () { bringBack(); },
    undo: function (a) { step(past, next, a && a.says || 'Taken back.'); }, redo: function () { step(next, past, 'There it is again.'); }, play: function () { play(true); },
    way: function () { showWay(); }, 'new': fresh, send: sendIt, project: function () { open('keep'); by('projectIt').click(); }, great: function () { great(); }, keep: function () { open('keep'); }, moves: function () { open('moves'); }, dance: function () { Remi.animate.pick('cheer'); open('moves'); }, aim: function () { Remi.animate.pick('aim_f'); open('moves'); },
    open: function (a) { open(a.tool); }, begin: function (a) { beginning(a.start); }, surprise: function () { var a = Remi.words.surprise(now); set(a.changes); say(a.says, { pose: a.pose, acts: offered(a), must: true }); },
    three: function () { location.href = '3d.html'; },
    noise: function (a) { Remi.tools.sounds(a.sound); open('sound'); Remi.game.send({ do: 'hear', sound: a.sound }); }
  };
  /** The buttons under his words: a wish that is said for you, or a thing to do. */
  var COPIES = /^\s*(?:(?:please|can you|could you|now) )*(?:copy|duplicate|clone|(?:make|give me|save)(?: me)? (?:a|another) (?:copy|duplicate))\b/i;
  function offered(a) { return (a.offers || []).map(function (o, i) { return [o.label, function () { if (o.say) wish(o.say); else ACT[o.act](o); }, i === 0]; }); }
  function hand() { return { touch: document.body.classList.contains('touch') || matchMedia('(pointer: coarse)').matches }; }
  /** Only the panel moves. scrollIntoView would push the whole page up too, and no finger brings it down again. */
  function intoSight(e) { var p = by('panel'), a = e.getBoundingClientRect(), b = p.getBoundingClientRect(); p.scrollTop += a.top + a.height / 2 - (b.top + b.height / 2); }
  /** The order for a builder: the wish goes into the box, and the button that goes on comes into sight. */
  function toBuild(order) {
    var busy = Remi.helper.state().at === 'work', alone = !Remi.ghost.inside();
    if (wishes.indexOf(order) < 0) asks(wishes.concat(order));
    open('build');
    if (busy) { say('I am still at your last wish. This one waits in the box until then.', { must: true, pose: 'think' }); return; }
    if (alone) say('It stands in the box. Copy the order below and take it to Ghost Code, there it is built.', { must: true });
    setTimeout(function () { var b = by('handIt') && !by('handIt').hidden ? by('handIt') : document.querySelector('#panel [data-builds]'); if (!b) return; if (b.closest('details')) b.closest('details').open = true; intoSight(b); }, 60);
  }
  function wish(text) {
    var old = now, a = Remi.helper.sure(text, Remi.wish(text, now, hand()), now), acts = offered(a), changed, asked = Remi.ghost.changes() && Remi.helper.state().at !== 'work' && !a.act && (a.order || Object.keys(a.changes).length || /I don't know what to do\.$/.test(a.says)) && /^(?:ask|part)$/.test(Remi.helper.sort(text, now, hand()).way);
    if (a.then) { ACT.undo(); return wish(a.then); }                         // "undo and make it night"
    if (a.act === 'new') { fresh(); delete a.changes.room; }                 // "a new game called Moss": the changes are for the new one
    if (a.act === 'copy' && COPIES.test(text)) { ACT.copy(); a.act = ''; }      // "copy it and make it night": the night is the copy's. "make it night and copy it" keeps its order
    if (a.act === 'drop' || a.act === 'back') a.changes = {};                  // what else was said was meant for no game that goes or comes back: nothing of it is laid over one
    old = now; changed = Object.keys(a.changes).length ? set(a.changes) : false;
    if (asked) {                                                           // what costs nothing comes first
      acts.push(askFor(text, changed ? { was: old, to: now } : null)); acts[acts.length - 1][2] = acts.length === 1;
      if (a.order === text) a.says = a.says.replace(/^I can't do that one here\. The builders.*$/, 'That one I can not do by myself. Shall I ask for help?');
      var most = Remi.ghost.changes().tries; a.says += most > 1 ? ' ' + ['', '', 'Two', 'Three'][Math.min(most, 3)] + ' tries at most.' : '';      // each try costs, so it is said before the tap
    } else if (a.order) acts.push(['Let ' + Remi.ghost.AGENTS[Remi.ghost.fits(a.order)].name + ' build it', function () { toBuild(a.order); }, !acts.length, true]);
    if (a.changes.room || a.changes.road || a.changes.bout) Remi.tools.which() !== 'room' && open('room', true);
    if (changed && a.act !== 'new') Remi.helper.told(text, old, now, !!asked);
    if (a.act && a.act !== 'new') ACT[a.act](a);
    if (a.says && a.act !== 'undo' && a.act !== 'redo' && !(a.act === 'new' && !changed)) say(a.says, { pose: a.pose || (changed ? 'cheer' : ''), acts: acts, must: true, line: changed ? Remi.exact.receipt(old, now) : '', undo: changed ? ACT.undo : null });
  }
  /** His own half out of the game, or in again (on): one step for Undo, and what a person has done since stays. */
  function putHalf(h, on) {
    var from = on ? h.was : h.to, to = on ? h.to : h.was, old = now;
    if (!alike(now, from) || !on && past[past.length - 1] !== h.was) { set(Remi.helper.lay(from, to, now).game); return; }
    if (on) { past.push(now); now = to; } else now = past.pop();
    merged = ''; mine = true; taken = false; after({ old: old });
  }
  /** The button under his words when he does not understand a wish whole, but Ghost Chat's helper is there: the same round as in Build, and never without this tap. half: what he has done of the wish
      by himself already. That goes back first (helper.js does it), or it would be done twice. */
  function askFor(text, half, wait) {
    var since = performance.now();
    var offer = Remi.ghost.changes(), card = Remi.helper.state().at === 'card', best = Remi.ghost.fits(text), agent = offer.agents.indexOf(best) >= 0 ? best : offer.agents[0];
    var small = matchMedia('(max-width: 620px)').matches;                  // on a phone there is room for the price or for the name, and the price is what counts
    return [(card ? 'Keep that, and ask' : 'Ask') + (small ? '' : ' ' + Remi.ghost.AGENTS[agent].name) + ', ' + offer.price, function () {
      if (performance.now() - since < (wait || 0)) { since = performance.now(); return; }                    // the second half of a double tap buys nothing at a price that nobody could read yet
      var on = Remi.ghost.changes(), at = Remi.helper.state().at;
      if (at === 'work') { say('One after the other. I am still at the last one.', { must: true, pose: 'think', acts: [['Look', function () { open('build'); }, true]] }); return; }
      if (on && (on.price !== offer.price || (at === 'card') !== card)) { say(at === 'card' ? 'My last change still waits for you.' : on.price !== offer.price ? 'The price has changed. Read it again.' : 'Shall I ask now?', { must: true, pose: 'think', acts: [askFor(text, half, 1000)] }); return; }
      if (card) Remi.helper.keep(true);
      if (wishes.indexOf(text) < 0) asks(wishes.concat(text));
      open('build'); Remi.helper.go(text, agent, [text], half);
    }, true, true];
  }
  function great() { var f = {}; Object.keys(all.feel).forEach(function (k) { f[k] = 50; }); say(set({ feel: f }) ? 'The feel of the great ones. Those are the numbers we tested.' : 'It already has the feel of the great ones.', { pose: 'cheer' }); }
  function showWay() { if (now.bout) { Remi.game.send({ do: 'way', way: [] }); say('Watch me. I guard when he winds up, and strike when he is done.'); return; } if (runs()) { Remi.game.send({ do: 'way', way: [] }); say('Watch me. I jump late, and I cut what I can.'); return; } if (!way.way) { say(way.done ? "I can't find one myself." : 'One moment, I am still looking.', { pose: 'think' }); return; } draw(false); Remi.game.send({ do: 'way', way: way.way }); say(now.gun ? (way.foes ? 'Watch me. I stop, point, and shoot.' : 'Watch me. This is one way.') + (Remi.room.count(now.room, 'B') ? ' The big one sleeps on: it is yours.' : '') : way.foes ? 'I only show the way. The ' + (way.foes > 1 ? 'foes are' : 'foe is') + ' yours.' : 'Watch me. This is one way, there may be better ones.'); }
  /** Another beginning for this game: hero, world, feel, tune and room. Its name, own moves, own sounds and how loud it is stay, and one Undo brings all of it back. */
  function beginning(id) {
    var on = Object.keys(all.games).filter(function (k) { return all.games[k].starts && all.games[k].starts[id]; })[0] || 'side-action', s = all.starts[id] || (all.games[on].starts || {})[id];
    if (!s && (now.gun || now.halls)) on = now.kind;                                         // an empty room of this kind
    var did = set(s ? Object.assign({ kind: on }, s.game, { sound: { tune: s.game.sound.tune } }) : { kind: on, room: Remi.room.empty(on) });
    verdict = null;                                                          // another room: what he said about the last one is over
    if (did) say(s ? s.name + ': ' + s.says + '.' : 'A clean room. Draw your first block in Room.', { pose: 'cheer', acts: s ? [['Play', function () { play(true); }, true]] : [['Draw', function () { open('room'); }, true]] });
  }
  /** A name that no game on the shelf has. */
  function another() {
    var taken = shelf.list().map(shelf.name).concat(now.name, shelf.lost() ? shelf.lost().name : ''), free = Remi.tools.NAMES.filter(function (n) { return taken.indexOf(n) < 0; }), n = free.length ? free : Remi.tools.NAMES, one = n[Math.floor(Math.random() * n.length)];
    return free.length ? one : shelf.copied(one);
  }
  function fresh() { var more = load({ remi: 1, name: another() }, 'A fresh game. Pick how it begins, or just press Play.'); open('name'); if (more) say('A fresh game.' + more, { must: true, pose: 'cheer' }); menu(false); }

  /** A game that comes in as text. What of it was broken he tells, for it does not look as it did. */
  function openText(text) {
    var torn = [], g;
    try { g = C.read(text, torn); } catch (e) { say(e.message, { pose: 'oops' }); return false; }
    load(g, '"' + g.name + '" is open.' + (torn.length ? ' Not all of it was whole. I mended the ' + torn.join(', the ').replace(/, ([^,]*)$/, ' and $1') + '.' : '')); return true;
  }

  function openFile(f) { if (f.size > 200000) say('That file is far too big for one of my games.', { must: true, pose: 'oops' }); else f.text().then(openText); }

  // --- a game as a link --------------------------------------------------------------------------------------------------------------------
  /** Made as soon as Keep is open: a browser lets a page share or copy only right after the tap. */
  function packed() { var g = now; if (linked.game !== g) Remi.link.pack(g).then(function (t) { if (now === g) linked = { game: g, text: t }; }); }
  function sendIt() {
    var home = Remi.link.home(), local = /^https?:\/\/(localhost|127\.0\.0\.1)[:/]/.test(home), phone = matchMedia('(pointer: coarse)').matches;
    if (!home) { say('From here I can make no link. Pack your game and send that: it opens in any browser.', { acts: [['A file to play anywhere', function () { open('keep'); by('zipIt').click(); }, true]] }); return; }
    (linked.game === now ? { then: function (go) { go(linked.text); } } : Remi.link.pack(now)).then(function (t) {
      var url = home + '#game=' + t, long = url.length > 2000, card = { title: now.name, text: 'I made a small game: ' + now.name + '. Play it here:', url: url };
      var done = function () { say(local ? 'Copied. But this page runs on your own computer, so the link works only here.' : long ? 'Copied. It is a long link, for your own moves and rooms travel in it. If a chat cuts it off, send the packed game.' : 'Copied. Paste it to a friend: they play at once, and can make their own from it.', { pose: 'cheer' }); };
      if (phone && navigator.share) navigator.share(card).then(function () { say('Off it goes!', { pose: 'cheer' }); }, function (e) { if (e && e.name !== 'AbortError') copied(); }); else copied();
      function copied() { Remi.share.copy(url).then(function (ok) { if (ok) done(); else { open('keep'); showText(url); say('I may not copy here. The link stands ready, take it by hand.'); } }); }
    });
  }
  /** Somebody opened such a link: that game is shown and can be played, and no game of theirs is touched. */
  function arrive() {
    var there = /^#game=(.*)$/.exec(location.hash); if (!there) return Promise.resolve();
    return Remi.link.unpack(there[1]).then(function (g) {
      guest = true; document.body.classList.add('guest'); by('tap').querySelector('span').textContent = 'Play'; now = g; wishes = []; show(); say('Somebody made "' + g.name + '" and sent it to you.', { must: true, pose: 'wave' });
    }, function (e) { torn = e.message; history.replaceState(null, '', location.pathname + location.search); });
  }
  function leave() {
    if (!guest) return;
    guest = false; document.body.classList.remove('guest'); by('tap').querySelector('span').textContent = 'Tap to play'; history.replaceState(null, '', location.pathname + location.search);
  }
  function own() { var g = now; if (document.body.classList.contains('playing')) play(false); load(g, 'Now "' + g.name + '" is yours too. Change whatever you like.'); if (ready) { Remi.game.send({ do: 'play' }); Remi.tour.first(); } }      // a friend's link brought him: now this is his first visit

  // --- the panel "Keep" ---------------------------------------------------------------------------------------------------------------------
  var showText = function () {};
  function takePicture() {
    var name = Remi.share.slug(now.name) + '.png';
    Remi.game.picture(1280).then(function (picture) { Remi.share.down(name, picture.blob); })
      .then(function () { say(root.RemiShell ? 'Choose where your picture shall lie.' : 'Picture saved.', { pose: 'cheer' }); })
      .catch(function () { say("I couldn't save the picture. Try again.", { pose: 'oops' }); });
  }
  var picker;      // kept, so that it is still there when the phone comes back with the file
  function pick() {
    picker = document.createElement('input'); picker.type = 'file'; picker.accept = '.json,application/json,text/plain';
    picker.addEventListener('change', function () { if (picker.files[0]) openFile(picker.files[0]); }); picker.click();
  }
  function saveFile() { settled().then(function (g) { Remi.share.down(Remi.share.slug(g.name) + '.remi.json', new Blob([Remi.share.text(g)], { type: 'application/json' })); }); say(root.RemiShell ? 'Choose where it shall lie. Open a file brings it back.' : 'Look in your downloads. If nothing came, this page may not save: use Copy the text.'); }
  function keepPanel(into, el, button) {
    var box = el('textarea', { class: 'box', spellcheck: 'false', 'aria-label': 'Text of a game', placeholder: 'Put the text of a game here, then press Open the text.' }), pick = el('input', { type: 'file', accept: '.json,application/json,text/plain', hidden: '' });
    showText = function (t) { box.value = t; box.focus(); box.select(); };
    pick.addEventListener('change', function () { var f = pick.files[0]; if (f) openFile(f); pick.value = ''; });
    packed();
    /** A button for something large: it waits until he knows the way, tells each step and gives the file. */
    function packing(id, icon, label, make, ending, done) {
      var b = button('quiet wide', icon, label, function () {
        b.disabled = true; say('Let me pack that for a moment.', { pose: 'think' });
        var g = null;
        settled().then(function (it) { g = it; return make(g, function (w) { say(w, { pose: 'think' }); }); }).then(function (bytes) {
          b.disabled = false; Remi.lastZip = bytes; Remi.share.down(Remi.share.slug(g.name) + ending, new Blob([bytes], { type: 'application/zip' })); say(done(Math.round(bytes.length / 1e6)), { pose: 'cheer' });
        }).catch(function (e) { console.warn(e); b.disabled = false; say(e.plain ? e.message : 'Oops, a piece is missing. Your game is safe. Check the net and try once more.', { pose: 'oops' }); });
      });
      b.id = id; return b;
    }
    var zip = packing('zipIt', 'page', 'A file to play anywhere', Remi.share.zip, '.zip', function (mb) { return 'Packed, ' + mb + ' MB. Unpack it and open index.html. For a game site leave it packed.'; });
    var whole = !Remi.sizes.project ? [] : [packing('projectIt', 'box', 'As a Godot project', Remi.share.project, '-godot.zip', function (mb) { return 'All of it, ' + mb + ' MB. Unpack it, then open project.godot in Godot 4.7.'; }),
      el('p', { class: 'hint', text: 'Everything to build on: code, pictures, sounds and tests, with all you chose. For Godot 4.7, which is free.' })];
    if (Remi.editor && whole.length) whole.push(button('quiet wide', 'open', 'Open in the big workshop', workshop), el('p', { class: 'hint', text: 'The whole editor of Godot in a tab of its own, with this game in it. For a computer with a mouse. 54 MB come the first time.' }));
    into.append(el('div', { class: 'stack' }, [
      button('primary wide', 'send', 'Send to a friend', sendIt), el('p', { class: 'hint', text: 'A link with your whole game in it. Your friend plays at once, and can make their own from it.' }),
      zip, el('p', { class: 'hint', text: 'Your game as a page, packed (zip). It runs in any browser, also without the internet. For itch.io load the zip up as it is, as HTML, and tick "This file will be played in the browser".' })].concat(whole, [
      button('quiet wide', 'camera', 'Take a picture', takePicture),
      button('quiet wide', 'keep', 'Save the file', saveFile),
      button('quiet wide', 'copy', 'Copy the text', function () { var t = Remi.share.text(now); Remi.share.copy(t).then(function (ok) { if (ok) say('Copied. Paste it anywhere to keep it.', { pose: 'cheer' }); else { showText(t); say('I may not copy here. The text stands ready, take it by hand.'); } }); }),
      button('quiet wide', 'build', 'Let Ghost Code build on', function () { open('build'); }), el('p', { class: 'hint', text: 'A ready order with everything you chose, and the wishes I could not do.' })])),
    el('h3', { text: 'Open a game' }), el('div', { class: 'stack' }, [button('quiet wide', 'open', 'Open a file', function () { pick.click(); }), pick, box, button('quiet wide', 'file', 'Open the text', function () { if (openText(box.value)) box.value = ''; })]));
  }
  /** The tab opens at once, or the browser would hold it back; it waits there until the game is packed. */
  function workshop() {
    if (matchMedia('(pointer: coarse)').matches && !matchMedia('(any-pointer: fine)').matches) { say('The big workshop needs a computer with a mouse. Here you have everything else.', { pose: 'think' }); return; }
    var tab = window.open(Remi.editor + '#coming', 'remi-workshop'); if (!tab) { say('The browser held the new tab back. Allow it for this page, then press once more.', { pose: 'oops' }); return; }
    say('I carry your game over to the big workshop.', { pose: 'think' });
    var g = null, whole = settled();
    Remi.box.empty().then(function () { return whole; }).then(function (it) { g = it; return Remi.share.project(g, function (w) { say(w, { pose: 'think' }); }); }).then(function (zip) { return Remi.box.put({ name: g.name, folder: Remi.share.slug(g.name), zip: zip }); })
      .then(function () { say('Your game is over there. What you change there stays there: take it home with the button at the top.', { pose: 'cheer' }); })
      .catch(function (e) { console.warn(e); Remi.box.put({ failed: true }).catch(function () {}); say(e.plain ? e.message : 'That did not work. Your game here is safe. Try once more.', { pose: 'oops' }); });
  }
  function credits() {
    var el = Remi.tools.el;
    var box = el('pre', { text: 'One moment.' }), d = el('details', {}, [el('summary', { text: 'All licences' }), box]);
    d.addEventListener('toggle', function () { fetch('licences.txt').then(function (r) { return r.text(); }).then(function (t) { box.textContent = t; }).catch(function () { box.textContent = 'The text lies beside this page as licences.txt.'; }); }, { once: true });
    other('Credits', 'Who made what.', [el('div', { class: 'credits' }, [el('p', { text: 'Remi, the heroes, the places and the tunes are our own.' }), el('p', { text: 'Made with Godot Engine (MIT licence). Remi Game Studio is not made or approved by the Godot project.' }), el('p', { text: 'Letters: Inter (SIL Open Font License).' }), d])]);
  }
  /** Something that is no tool, in the place of one. */
  function other(title, lead, nodes) {
    open('keep'); by('panel').dataset.other = title; by('panelTitle').textContent = title; document.querySelector('.panel .lead').textContent = lead;
    var body = document.querySelector('.tool'); body.textContent = ''; nodes.forEach(function (n) { body.append(n); });
  }

  // --- what he says to what one does ----------------------------------------------------------------------------------------------------
  var told = {}, HELLO = {
    name: 'Pick how it begins, and give it a name. Look, it stands on the title.', hero: 'Pick somebody. Then tap a colour, he changes at once.', world: 'When is it, and how is the air?',
    room: 'Draw with your finger or the mouse. I watch that the light can be reached.', feel: 'My favourite. Move one, then jump in the game.', sound: 'Turn it up a little. Every tune is ours.', moves: 'Take his hand and pull. The round button shows the move.', build: 'Say it in your own words. Small things happen right here, for big ones there is Ghost Code.', keep: 'Take your game with you. It is yours.' };
  var GUNNER = { room: 'One long roof. Draw who waits on it. Leave the ground out, and there is a gap.', feel: 'Five of these are for the gun. Move one, then shoot.', moves: 'How he points is a move too: look for "With the gun".', name: 'Three roofs to begin with, or an empty one.' };
  var KEEPER = { room: 'An opening in a wall is a door. Tap the small map, and you draw in that room.', feel: 'Four of these are for the castle. Move one, then try it.', name: 'Three castles to begin with, or an empty one.' };
  var FEELS = { jump: ['Small, careful hops.', 'Up he goes!'], air: ['Floaty, like a leaf.', 'Snappy! Up and down like a spring.'], speed: ['A stroll in the evening.', 'Quick feet!'], blow: ['Light as a feather.', 'Now that is a blow.'], shake: ['Quite still.', 'Hold on tight!'] };
  function react(p) {
    if (p.kind) { say(p.kind === 'endless-run' ? 'Endless run! He runs by himself. Jump, jump once more in the air, and cut.' : p.kind === 'run-shoot' ? 'Run and shoot! ' + (document.body.classList.contains('touch') ? 'Hold Shoot' : 'X shoots, the arrows point. Hold X') + ' for a big one.' : p.kind === 'duel' ? 'A duel! ' + (document.body.classList.contains('touch') ? 'Cut and Hard strike.' : 'X cuts, C cuts hard.') + ' When he strikes, tap Guard at the last moment. Two rounds win.' : p.kind === 'castle' ? 'A castle! You will see the light soon. Find the wings and the claws, then come back for it.' : 'Back in the room. Find the light.', { pose: 'cheer', must: true, acts: [['Play', function () { play(true); }, true]], undo: ACT.undo }); return; }
    if (p.hero && p.hero.look) say(p.hero.look === 'remi' ? "That's me! I brought my pencil." : all.heroes[p.hero.look].name + ', ' + all.heroes[p.hero.look].says + '.', { pose: 'cheer' });
    else if (p.hero) Remi.frog.pose('cheer', 700);
    if (p.world) say(p.world.time ? { morning: 'First light over the yard.', noon: 'High noon it is.', evening: 'The sun goes down. Nice and warm.', night: 'Night it is. I lit the moon.' }[p.world.time] : all.moods[p.world.mood].name + '. A whole new air.', { pose: 'cheer' });
    if (p.sound && p.sound.tune) say(p.sound.tune === 'none' ? 'Only steps and blows.' : 'Listen: ' + all.tunes[p.sound.tune].says + '.');
    if (p.feel) Object.keys(p.feel).forEach(function (k) { var v = p.feel[k]; if (Object.keys(p.feel).length === 1 && (v < 30 || v > 70)) { var line = FEELS[k][v > 70 ? 1 : 0]; if (by('says').textContent !== line) say(line); } });
  }

  // --- the page ---------------------------------------------------------------------------------------------------------------------------
  function open(tool, soft) {
    menu(false);
    if (tool !== 'room') draw(false);
    Remi.game.supply('moves', tool === 'moves');                              // before the game paints
    if (Remi.tools.which() !== tool || by('panel').dataset.other) { delete by('panel').dataset.other; Remi.tools.open(tool); }
    if ((tool === 'name' || tool === 'moves' && runs()) && ready && !soft) Remi.game.send({ do: 'title' }); else if (ready && was.mode === 'title') Remi.game.send({ do: 'play' });
    if (tool === 'room' && ready && !soft) draw(true);
    Remi.tools.update(); Remi.frog.look(by('panel'));
    if (ready && !soft && !told[tool]) { told[tool] = true; say(tool === 'room' && now.bout ? 'A duel has a stage, no room to draw. Here you say how good he is, how long a round is and how wide the stage. Its colours are in World.' : tool === 'room' && runs() ? 'What shall lie on his way? The road lays itself, new each time.' : now.gun && GUNNER[tool] || now.halls && KEEPER[tool] || HELLO[tool]); }
    if (tool === 'keep' && !soft && Remi.helper.state().at === 'card') say('My last change still waits for you: keep it, or take it back?', { must: true, pose: 'think', acts: [['Look', function () { open('build'); }, true]] });
  }
  function menu(on) { document.body.classList.toggle('menuOpen', on); by('scrim').hidden = !on; if (on) by('new').focus(); }
  function look() {
    var dark = prefs.dark === undefined ? matchMedia('(prefers-color-scheme: dark)').matches : prefs.dark;
    html.dataset.theme = dark ? 'dark' : 'light'; document.querySelector('meta[name=theme-color]').content = dark ? '#10241f' : '#fff6e4';
    by('theme').innerHTML = Remi.icon(dark ? 'sun' : 'moon') + '<span>' + (dark ? 'Light' : 'Dark') + '</span>';
    html.classList.toggle('quietRemi', !!prefs.quiet); by('bubbles').setAttribute('aria-pressed', !prefs.quiet);
    html.classList.toggle('calm', !!prefs.calm); by('calm').setAttribute('aria-pressed', !!prefs.calm); Remi.frog.still(!!prefs.calm);
    Remi.game.send({ do: 'calm', on: !!prefs.calm || matchMedia('(prefers-reduced-motion: reduce)').matches });
  }
  function pref(k, v) { prefs[k] = v; shelf.set('prefs', prefs); look(); }

  function start() {
    var first = !shelf.at(id), broken = function (e) {
      console.warn(e); document.body.classList.add('broken'); Remi.frog.say(e && e.plain ? e.message : 'Oops, that was me. A piece of my workshop did not come.', { must: true }); Remi.frog.pose('oops');
      by('loadSays').textContent = shelf.can ? 'Your games are safe in this browser.' : 'Nothing of yours is lost.'; by('again').hidden = false; by('bar').hidden = true;
    };
    by('again').hidden = true; by('bar').hidden = false; document.body.classList.remove('broken');
    Remi.game.open({ canvas: by('canvas'), start: now, studio: true, onEvent: heard, onProgress: function (p) {
      if (document.body.classList.contains('broken')) return;
      var n = Math.round(p * 100); by('bar').setAttribute('aria-valuenow', n); by('bar').firstChild.style.width = n + '%';
      by('loadSays').textContent = p < 1 ? 'Remi is unpacking his workshop: ' + n + ' %' : 'All here. He lights the lamps.'; Remi.frog.look(by('bar'));
    } }).then(function () {
      ready = true; by('play').disabled = false; document.body.classList.remove('loading'); Remi.game.fit(by('canvas')); look(); send(); Remi.animate.wake(); Remi.game.send({ do: guest ? 'title' : 'play' });
      if (matchMedia('(pointer: fine)').matches) by('canvas').focus({ preventScroll: true });
      if (Remi.tools.which() === 'name') { Remi.tools.open('hero'); Remi.tools.update(); }
      if (guest) say('Here it is. ' + (document.body.classList.contains('touch') ? 'Tap' : 'Press') + ' Play, ' + (now.bout ? 'and win two rounds.' : runs() ? 'and see how far you come.' : now.gun ? 'and shoot your way to the light.' : now.halls ? 'and find the wings and the claws.' : 'and find the light.'), { must: true, pose: 'wave' });
      else if (torn) say(torn, { must: true, pose: 'oops' });
      else if (first || !unkept()) say(first ? document.body.classList.contains('touch') ? 'It runs! Tap it to play. Or change something first.' : (now.bout ? 'It runs! X cuts, F guards. Tap F just before he hits you.' : runs() ? 'It runs, and so does he. Jump with Z or space.' : now.gun ? 'It runs! X shoots, the arrows point. Hold X for a big one.' : now.halls ? 'It runs! Look for the wings and the claws. A seat heals you.' : 'It runs! Walk with the arrows, jump with Z or space. Then change something.') : 'Welcome back. "' + now.name + '" is where you left it.' + (prefs.tour ? '' : ' New here?'), { pose: 'wave', acts: first || prefs.tour ? [] : [['How it works', function () { Remi.tour.begin(); }]] });
      find();
      if (drawn) showDrawing();
      else if (!guest && first && !torn) Remi.tour.first(); else if (!guest && !torn && !prefs.tour) { prefs.tour = 1; shelf.set('prefs', prefs); }      // whoever has a game already is asked once
    }).catch(broken);
  }

  // --- drawings from outside ----------------------------------------------------------------------------------------------------------------
  var drawn = null, HIGH = [30, 46, 62];                                    // the one that waits for a yes: {image, game, at: which height}
  /** Remi has it, small already, and shows it as soon as his workshop is open. Nothing in the game changes before somebody says so. */
  function cameDrawing(d) {
    if (drawn && drawn.loads) return Promise.resolve('busy');
    var mine = drawn = { loads: true, game: d.game, at: 1 };
    var best = d.views.filter(function (v) { return v.view === 'side'; })[0] || d.views.filter(function (v) { return v.view === 'front'; })[0] || d.views[0];
    return Remi.drawing.read(best.picture).then(function (im) {
      mine.image = im; mine.loads = false;
      if (!Remi.drawing.make(im, HIGH[1])) { drawn = null; return 'bad'; }
      if (ready) showDrawing(); return 'ok';
    }).catch(function (e) { drawn = null; return e && e.message === 'size' ? 'big' : 'bad'; });
  }
  function showDrawing() {
    if (!drawn || drawn.loads) return;
    var d = drawn, thing = Remi.drawing.make(d.image, HIGH[d.at]), c = Remi.drawing.paint(document.createElement('canvas'), thing), room = all.games[C.kind(now)].room, other = d.game && d.game !== id && shelf.name(d.game), full = (now.things || []).length >= all.things.most;
    c.style.width = Math.min(c.width * 2, 128) + 'px'; c.setAttribute('role', 'img'); c.setAttribute('aria-label', 'The drawing, as it looks in the game');
    var size = [d.at === 2 ? 'Smaller' : 'Bigger', function () { d.at = (d.at + 1) % 3; showDrawing(); }], no = ['Not now', function () { drawn = null; say('All right. Your game is as it was.'); }];
    if (guest) { say('A drawing came! This game belongs to somebody else. Make it yours first, then it can go in.', { must: true, all: true, show: c, acts: [['Make it mine', function () { own(); showDrawing(); }, true], no] }); return; }
    if (other) { say('A drawing came for "' + other + '".', { must: true, all: true, show: c, acts: [['Open that game', function () { openGame(d.game, ''); d.game = ''; showDrawing(); }, true], ['Use it here', function () { d.game = ''; showDrawing(); }], no] }); return; }
    if (!room) { say('A nice drawing! In this kind of game nothing can stand yet. In a room, on roofs and in a castle it can.', { must: true, all: true, show: c, acts: [['All right', function () { drawn = null; say('Your game is as it was.'); }, true]] }); return; }
    if (full) { say('There are ' + all.things.most + ' drawings in this game already. Take one away in Room, then send it again.', { must: true, all: true, show: c, acts: [['Open Room', function () { drawn = null; open('room'); }, true], no] }); return; }
    say('A drawing came! This is how it looks in your game.', { must: true, all: true, pose: 'cheer', show: c, acts: [['Use it in my game', function () { useDrawing(thing); }, true], size, no] });
  }
  function useDrawing(thing) {
    var at = Remi.drawing.beside(now, thing);
    if (!at) { say('I find no free ground for it near your hero. Make some room, or take it smaller.', { must: true, all: true, show: Remi.drawing.paint(document.createElement('canvas'), thing), acts: [['Smaller', function () { drawn.at = 0; showDrawing(); }, true], ['Not now', function () { drawn = null; say('Your game is as it was.'); }]] }); return; }
    drawn = null; set({ things: (now.things || []).concat(Object.assign({}, thing, at)) });
    say('There it stands, beside your hero. You can move it in Room.', { must: true, pose: 'cheer', undo: ACT.undo, acts: [['Move it', function () { open('room'); }]] });
  }

  function begin() {
    var box = null, t; try { box = localStorage; } catch (e) { /* forbidden: the shelf says so */ }
    shelf = Remi.shelf(box); prefs = shelf.get('prefs') || {}; id = shelf.last(); t = shelf.at(id);
    if (t) { now = t.game; wishes = t.wishes; past = shelf.steps(id).past; next = shelf.steps(id).next; } else id = 'g' + Date.now().toString(36);
    Remi.icons(); Remi.frog.begin();
    paper = Remi.paper.begin({ canvas: by('grid'), draw: stamp, end: function () { merged = ''; if (inking) { inking = false; sent = 0; send(); } }, pan: function (x, y) { was.cx = x; was.cy = y; Remi.game.send({ do: 'show', x: x, y: y }); Remi.tools.map(); } });
    Remi.tools.begin({ now: function () { return now; }, set: function (parts, key) { var did = set(parts, key); if (did) react(parts); return did; }, say: say, open: open, great: great, begin: beginning, keep: keepPanel, build: { now: function () { return now; }, was: function () { return helped ? helped.without : now; }, way: function () { return way; }, wishes: asks, settled: function () { keepNow(); return settled(); }, say: say, copy: Remi.share.copy, show: function (t) { open('keep'); showText(t); } }, showWay: showWay, way: function () { return way; }, drawing: function () { return drawing; }, draw: draw, corner: function () { return paper.corner(); },
      goTo: function (x, y) { if (!drawing) draw(true); var c = paper.corner(); paper.pan(x - c.x, y - c.y); }, sign: function (s) { if (s) { sign = s; paper.sign = s; by('grid').classList.toggle('hand', s === 'hand'); if (!drawing) draw(true); Remi.tools.update(); } return sign; }, calm: function () { return !!prefs.calm || matchMedia('(prefers-reduced-motion: reduce)').matches; } });
    Remi.helper.begin({ now: function () { return now; }, change: changed, land: land, back: takeBack, keep: keepHelp, wishes: asks, wish: wish, say: helperSays, how: hand, look: Remi.eyes.look, ask: Remi.ghost.change, offer: Remi.ghost.changes, half: putHalf,
      playing: function () { return document.body.classList.contains('playing'); }, hidden: function () { return document.hidden; }, draw: function () { Remi.tools.update(); } });
    Remi.ghost.begin(root, function () {                                    // Ghost Chat says who is there: the panel anew, the pen stays where it was
      if (Remi.tools.which() !== 'build') return;
      var pen = by('asks') === document.activeElement ? by('asks') : null; Remi.tools.open('build');
      if (pen) { by('asks').value = pen.value; by('asks').focus({ preventScroll: true }); by('asks').setSelectionRange(pen.selectionStart, pen.selectionEnd); }
    }, cameDrawing);
    Remi.tour.start({ kind: function () { return C.kind(now); }, open: function (tool) { open(tool, true); }, drawing: function () { return drawing; }, draw: draw, was: function () { return !!prefs.tour; }, came: function () { prefs.tour = 1; shelf.set('prefs', prefs); } });
    by('how').addEventListener('click', function () { menu(false); Remi.tour.begin(); });
    Remi.tools.open('hero'); show(); look(); listGames(); Remi.tools.faces().then(Remi.tools.update);
    Remi.game.pad(by('pad'), Remi.game.send);

    by('dice').addEventListener('click', ACT.surprise);
    var TIPS = { 'side-action': ['Make it night', 'How do I win?', 'Jump higher', 'Blue frog', 'More coins'], 'endless-run': ['Make it night', 'How do I win?', 'More boxes', 'Blue frog', 'No spikes'], 'run-shoot': ['How do I shoot?', 'Heavier shots', 'One more flyer', 'How do I win?', 'A weaker boss', 'No recoil'], 'castle': ['How do I win?', 'Higher second jump', 'Weaker foes', 'One more seat', 'Make it evening'], 'duel': ['How do I win?', 'An easier rival', 'Longer rounds', 'Blue frog', 'Make it evening'] }, tip = 0;
    setInterval(function () { if (!by('wish').value && document.activeElement !== by('wish') && !document.hidden) { var tips = ['Tell Remi what to change'].concat(TIPS[C.kind(now)] || []); by('wish').placeholder = (tip = (tip + 1) % tips.length) ? 'Say: ' + tips[tip].toLowerCase().replace(/\bi\b/, 'I') : tips[0]; } }, 5000);
    by('composer').addEventListener('submit', function (e) { e.preventDefault(); var t = by('wish').value.trim(); if (!t) return; wish(t); by('wish').value = ''; by('send').disabled = true; if (hand().touch) by('wish').blur(); });      // the keyboard goes, or it hides his answer and its buttons
    by('wish').addEventListener('input', function () { by('send').disabled = !by('wish').value.trim(); });
    by('undo').addEventListener('click', ACT.undo); by('redo').addEventListener('click', ACT.redo);
    var starts = function () { if (performance.now() - ended > 450) play(true); };      // the second half of a double tap on X lands on Play
    by('play').addEventListener('click', starts); by('tap').addEventListener('click', starts); by('leave').addEventListener('click', function () { if (performance.now() - begun > 450) play(false); });      // the second half of a double tap on Play lands here
     by('anew').addEventListener('click', function () { Remi.game.send({ do: 'again' }); by('canvas').focus({ preventScroll: true }); });
    [['mFriend', sendIt], ['mWay', function () { showWay(); }], ['mHow', function () { wish('how do I play?'); }], ['mPicture', takePicture], ['mFile', saveFile], ['mOpen', pick]].forEach(function (m) { by(m[0]).addEventListener('click', function () { menu(false); m[1](); }); });      // on a phone, where the tools are the row below the game
    by('new').addEventListener('click', fresh); by('menu').addEventListener('click', function () { menu(true); }); by('scrim').addEventListener('click', function () { menu(false); });
    by('theme').addEventListener('click', function () { pref('dark', html.dataset.theme !== 'dark'); }); by('calm').addEventListener('click', function () { pref('calm', !prefs.calm); });
    by('bubbles').addEventListener('click', function () { pref('quiet', !prefs.quiet); if (!prefs.quiet) say('Here I am again.', { pose: 'wave' }); });
    by('credits').addEventListener('click', function () { credits(); menu(false); }); by('again').addEventListener('click', function () { Remi.device.mend().then(start); });
    Remi.device.begin({ say: say, panel: function (title, lead, nodes) { menu(false); other(title, lead, nodes); } });
    var touched = null;
    by('canvas').addEventListener('pointerdown', function (e) { by('canvas').focus({ preventScroll: true }); touched = e.pointerType === 'touch' ? [e.clientX, e.clientY] : null; if (touched && document.body.classList.contains('playing')) Remi.game.send({ do: 'tap' }); });
    by('canvas').addEventListener('pointerup', function (e) { if (touched && !document.body.classList.contains('playing') && Math.hypot(e.clientX - touched[0], e.clientY - touched[1]) < 12) play(true); touched = null; });
    document.addEventListener('fullscreenchange', function () { if (!document.fullscreenElement && document.body.classList.contains('playing')) play(false); });
    var tall = {};                                                         // how high the page is at this width when no keyboard lies over it
    addEventListener('resize', function () {
      var e = document.activeElement, box = e && /^(INPUT|TEXTAREA)$/.test(e.tagName) && e.type !== 'range' && e.closest('.panel');
      tall[innerWidth] = Math.max(tall[innerWidth] || 0, innerHeight);
      document.body.classList.toggle('typing', !!box && innerHeight < tall[innerWidth] - 120);
      Remi.frog.refit();                                                  // another width, or the keyboard has gone: his buttons are laid out anew
      if (box && (innerHeight <= 470 || document.body.classList.contains('typing'))) e.scrollIntoView({ block: 'center' });      // a phone's keyboard opened
    });
    tall[innerWidth] = innerHeight;
    addEventListener('keydown', function (e) {
      var writing = /^(INPUT|TEXTAREA)$/.test(e.target.tagName) && e.target.type !== 'range';
      if ((e.ctrlKey || e.metaKey) && !writing && /^[zy]$/i.test(e.key)) { e.preventDefault(); (e.key.toLowerCase() === 'y' || e.shiftKey ? ACT.redo : ACT.undo)(); }
      var playing = document.body.classList.contains('playing');
      if (e.target === by('canvas') && !/^(Tab|Shift|Control|Alt|Meta|Escape)$/.test(e.key)) pressed = Date.now();
      if (e.key === 'Tab' && (playing || e.target === by('canvas'))) {      // the game would swallow it, and nobody could get out without a mouse
        e.stopPropagation();
        if (playing) {
          e.preventDefault(); var stops = ['canvas', 'endAgain', 'endOwn', 'anew', 'leave'].map(by).filter(function (b) { return b.offsetWidth; });
          stops[(stops.indexOf(e.target) + (e.shiftKey ? stops.length - 1 : 1)) % stops.length].focus();
        }
      }
      if (e.key === 'Escape') { if (document.body.classList.contains('menuOpen')) { menu(false); by('menu').focus(); } else if (playing && !document.fullscreenElement) { e.stopPropagation(); play(false); } }
    }, true);
    addEventListener('hashchange', function () { if (guest || /^#game=/.test(location.hash)) location.reload(); });
    by('own').addEventListener('click', own); by('endOwn').addEventListener('click', own); by('endAgain').addEventListener('click', function () { Remi.game.send({ do: 'again' }); by('canvas').focus({ preventScroll: true }); });
    addEventListener('dragover', function (e) { e.preventDefault(); });
    addEventListener('drop', function (e) { e.preventDefault(); var f = e.dataTransfer.files[0]; if (f) openFile(f); });
    addEventListener('pageshow', function (e) { if (e.persisted && shelf.can) location.reload(); });      // out of the browser's own store it would come back as it was left, with a helper who is not there any more
    addEventListener('pagehide', goes); document.addEventListener('visibilitychange', function () { if (document.hidden) keepNow(); else lookAgain(); });
    addEventListener('storage', function (e) { if (!e.key || /^remi\.(games|gone|steps)$/.test(e.key)) { clearTimeout(lookTimer); lookTimer = setTimeout(lookAgain, 120); } });      // a game and its steps come one after the other
    addEventListener('error', function (e) { if (ready && e.message) console.warn('Remi heard: ' + e.message); });
    arrive().then(start);
  }
  Remi.app = { now: function () { return now; }, set: set, open: open, wish: wish, way: function () { return way; }, game: function () { return was; }, drawing: function () { return drawing; }, openText: openText };
  begin();
})(globalThis);
