/* The eyes: what a game looks like and how it plays, for whoever has just changed it (helper.js) and has to look before a person does. No guesses and nothing that thinks:
   the pictures and facts come from the game itself, out of a second room behind the scenes (godot/eyes.gd). The game that the person sees goes on untouched.
     Remi.eyes.look({game, before, wish}) -> Promise, with .stop()      before: what an earlier look() gave (best: then faults() knows what grew worse), or the game before, or nothing
        picture   {w, h, url}: left the start, right the place that changed (or the hero from near); at most 960 x 270. url '' if there is none
        was       the same two places in the game before, for the person: before and after (in another kind of game: its own start). null without a before
        facts     numbers and words, see gather() below
        says      the same in short plain sentences, for the text of the model
        stopped   true: somebody called stop(), or began another look
        blind     true: nobody saw the page for a while, so the game stood still and something is missing. Look again when somebody is there
     Remi.eyes.faults(facts, before) -> [what must be mended before a person sees it]      only what broke or grew worse; a hard game that a person made is no fault
   It always answers, also when the game does not. While nobody looks at the page the game stands still, and so does this. While somebody plays on the whole screen there is no
   test player. How much time it took: facts.ms. Works in node too, without look(): for the tests. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var C = node ? require('./choices.js') : Remi.choices, ways = node ? require('./way.js') : Remi.way, all = C.all, T = all.room.tile;
  var W = 480, H = 270, SLICE = 7, MOST = 5000, WAIT = 8000;                                 // px of one of the two pictures; ms: of the search at a time, for the test player, for an answer
  var FOES = { f: 'foe', y: 'flyer', r: 'stove', B: 'big one' }, THINGS = { o: 'coin', '^': 'spike', '%': 'box', _: 'hole' }, ROAD = { foes: 'f', boxes: '%', spikes: '^', holes: '_', coins: 'o' };
  var same = function (a, b) { return JSON.stringify(a) === JSON.stringify(b); };
  var runs = function (g) { return !all.games[C.kind(g)].room; };
  var tenth = function (n) { return Math.round(n * 10) / 10; };
  var many = function (n, word) { return n + ' ' + word + (n === 1 ? '' : word === 'box' ? 'es' : 's'); };
  var times = function (n) { return n === 1 ? 'once' : n === 2 ? 'twice' : n + ' times'; };

  // --- what is different, and where --------------------------------------------------------------------------------------------------------------
  /** Which parts of a game are not as before. */
  function parts(was, now) {
    var out = C.kind(was) !== C.kind(now) ? ['kind'] : [];
    ['name', 'hero', 'world', 'room', 'feel', 'road', 'gun', 'halls', 'bout', 'sound', 'noises', 'moves'].forEach(function (k) { if (!same(was[k], now[k])) out.push(k); });
    return out;
  }
  /** What decides how a game plays: the same rules, the same walk to the light. */
  function rules(g) { return JSON.stringify([C.kind(g), runs(g) ? 0 : g.room, g.feel, g.road, g.gun, g.halls, g.bout]); }
  /** Which signs of a room are not as before: [[x, y], ...]. */
  function cells(was, now) {
    var out = [];
    now.forEach(function (line, y) { for (var x = 0; x < line.length; x++) if (!was[y] || was[y][x] !== line[x]) out.push([x, y]); });
    return out;
  }
  /** The corner, in px, of the picture that shows most of these signs, with them in its middle. Of two that show as many the lower one: there one walks. */
  function around(list, wide, high) {
    var w = Math.floor(W / T) - 2, h = Math.floor(H / T) - 2, step = Math.ceil(list.length / 150), best = [];
    for (var i = list.length - 1; i >= 0; i -= step) {
      var in_ = list.filter(function (p) { return p[0] >= list[i][0] && p[0] < list[i][0] + w && p[1] <= list[i][1] && p[1] > list[i][1] - h; });
      if (in_.length > best.length) best = in_;
    }
    var mid = function (k) { var v = best.map(function (p) { return p[k]; }); return (Math.min.apply(null, v) + Math.max.apply(null, v) + 1) / 2 * T; };
    return [Math.round(Math.max(0, Math.min(mid(0) - W / 2, wide * T - W))), Math.round(Math.max(0, Math.min(mid(1) - H / 2, high * T - H)))];
  }
  /** What the second picture shows: {views, near, words}. views: for the game, beside the start. near: the hero from near, and in the place of which of the two. */
  function second(now, was) {
    var diff = was ? parts(was, now) : ['kind'], hero = diff.indexOf('hero') >= 0 || diff.indexOf('moves') >= 0, room = diff.indexOf('room') >= 0, other = diff.indexOf('kind') >= 0, at;
    if (now.bout) return { views: [], near: hero && !other ? 1 : -1, words: hero && !other ? 'the hero from near' : '' };      // both always stand in the first one
    if (!other && diff.indexOf('road') < 0 && (!room || runs(now))) return { views: [], near: hero ? 1 : -1, words: hero ? 'the hero from near' : '' };
    if (runs(now)) return { views: ['busy' + (other ? '' : Object.keys(now.road).filter(function (k) { return now.road[k] > was.road[k]; }).map(function (k) { return ROAD[k]; }).join(''))], near: hero && !other ? 0 : -1, words: 'a piece of the road farther on' };
    var list = !other ? cells(was.room, now.room) : [];
    if (!list.length) now.room.forEach(function (l, y) { if (l.indexOf('G') >= 0) list = [[l.indexOf('G'), y]]; });
    at = around(list, now.room[0].length, now.room.length);
    return { views: [at], near: hero && !other ? 0 : -1, words: !other ? 'the place that changed' : 'where the light stands' };
  }

  // --- facts ------------------------------------------------------------------------------------------------------------------------------------
  /** How high and how far one jump carries him, in blocks: played with his real legs on plain ground. */
  function leap(g) {
    var flat = []; for (var y = 0; y < 24; y++) flat.push((y > 21 ? '#' : '.').repeat(80));
    var legs = new ways.Legs(new ways.World(flat), C.numbers(g.feel), all.body).stand(60, 22 * T), R = 2, JUMP = 16, top = 0, from = 0, i;
    for (i = 0; i < 20; i++) legs.step(R);
    for (from = legs.x, i = 0; i < 400 && (i < 3 || !legs.ground); i++) { legs.step(R | (i < 40 ? JUMP : 0)); top = Math.max(top, 22 * T - legs.y); }
    return { high: Math.floor(top / T * 10) / 10, far: Math.floor((legs.x - from) / T * 10) / 10 };
  }
  /** Everything in blocks. seen: from the game (godot/eyes.gd), search: from way.js, tried: the test player; each may be missing, then so are its facts.
      {kind, hero, world, wish, changed, start: {x, y, in}, light: {x, y, reached, legs, foes, why}, things: {coin: 3, foe: 2, ...}, near: {coin: [right, up], ...}, jump: {high, far}, run,
       play: {end, seconds, hits, falls, hearts, coins, foesLeft, passes, metres, x, y, alone}}   end: light, down, far, time, lost or late; passes: he ran past the foes;
       alone: does he get there when nobody hurts him */
  function gather(g, seen, search, tried, more) {
    var l = leap(g), s = seen && seen.start, f = { kind: C.kind(g), hero: g.hero, world: g.world, start: null, light: null, things: null, near: {}, play: null }, block = function (p) { return [Math.floor(p[0] / T), Math.round(p[1] / T) - 1]; };
    f.jump = runs(g) ? { high: tenth((seen ? seen.jump : C.numbers(g.feel).jump_height) / T) } : l; f.run = tenth((seen ? seen.run : C.numbers(g.feel).run_speed) * 60 / T);
    if (g.bout) f.bout = g.bout; else if (runs(g)) f.road = g.road;
    if (search) f.light = { reached: !!search.way, legs: search.way ? search.way.filter(function (k) { return k.length > 2; }).length : 0, foes: search.foes, why: search.start === 'ground' ? '' : search.start };
    if (seen) {
      f.start = { x: block(s)[0], y: block(s)[1], in: seen.hero.in };
      if (f.light && seen.light) { f.light.x = block(seen.light)[0]; f.light.y = block(seen.light)[1]; }
      f.things = {};
      Object.keys(Object.assign({}, FOES, THINGS)).forEach(function (sign) {
        var list = seen.things[sign] || [], name = FOES[sign] || THINGS[sign]; if (!list.length) return;
        var best = list.slice().sort(function (a, b) { return Math.hypot(a[0] - s[0], a[1] - s[1]) - Math.hypot(b[0] - s[0], b[1] - s[1]); })[0];
        f.things[name] = list.length; f.near[name] = [Math.round((best[0] - s[0]) / T), Math.round((s[1] - best[1]) / T)];
      });
      if (g.road) f.long = Math.round(seen.size[0] / T);
    }
    if (tried && tried.end) f.play = { end: tried.end, seconds: tried.time, hits: tried.hits, falls: tried.falls, hearts: tried.hearts, rounds: tried.rounds, coins: tried.coins, foesLeft: tried.foes, passes: tried.hand === 'passes', metres: tried.metres, x: Math.floor(tried.x / T), y: Math.round(tried.y / T) - 1, alone: tried.walk && !tried.walk.late ? tried.walk.there : tried.end === 'light' ? true : null };
    return Object.assign(f, more);
  }

  // --- in words ---------------------------------------------------------------------------------------------------------------------------------
  function where(near) { var x = near[0], y = near[1]; return [x ? Math.abs(x) + (x > 0 ? ' right' : ' left') : '', y ? Math.abs(y) + (y > 0 ? ' up' : ' down') : ''].filter(Boolean).join(' and ') || 'at the start'; }
  function tint(k) { return all.colours[k] ? all.colours[k].name.toLowerCase() : 'as painted'; }
  function told(p) {
    var hurt = (p.hits ? 'hit ' + times(p.hits) : 'never hit') + (p.falls ? ', fell ' + times(p.falls) : '');
    if (p.rounds) return (p.end === 'light' ? 'won ' : p.end === 'down' ? 'lost ' : 'had ') + p.rounds.join(' to ') + ' after ' + p.seconds + ' s, ' + hurt;
    if (p.end === 'light') return 'came to the light after ' + p.seconds + ' s, ' + hurt + ', ' + many(p.hearts, 'heart') + ' left' + (p.passes ? '. He ran past the foes: fighting them he got nowhere' : '');
    if (p.end === 'far') return 'ran ' + p.metres + ' metres and could have gone on, ' + hurt;
    if (p.end === 'late') return 'was still playing when the time to look was over (' + p.seconds + ' s played)';
    return (p.end === 'down' ? 'was down after ' + (p.metres === undefined ? p.seconds + ' s' : p.metres + ' metres') : 'did not get on any more after ' + p.seconds + ' s') + ', at block ' + p.x + ', ' + p.y + ', ' + hurt + (p.alone ? '. When nobody hurts him he gets to the light' : p.alone === false ? '. Also when nobody hurts him he does not get to the light' : '');
  }
  /** Short plain sentences for the model. shown: the words of the two pictures; before: the facts of the game before. */
  function says(f, before, shown) {
    var h = all.heroes[f.hero.look], out = [], t = f.things, n = [];
    if (shown && shown[0]) out.push('The picture shows ' + (shown[1] ? 'left ' + shown[0] + ', right ' + shown[1] : shown[0]) + '. Blocks are ' + T + ' pixels.');
    else out.push('There is no picture this time.');
    if (f.changed && f.changed.length === 0) out.push('Nothing in the game has changed.');
    out.push('The hero is ' + h.name + ': ' + h.zones[0][0].toLowerCase() + ' ' + tint(f.hero.main) + ', ' + h.zones[1][0].toLowerCase() + ' ' + tint(f.hero.second) + '. The place is ' + all.moods[f.world.mood].name + ', ' + all.times[f.world.time].name.toLowerCase() + '.');
    out.push('He jumps ' + f.jump.high + ' blocks high' + (f.jump.far ? ' and ' + f.jump.far + ' far' : '') + ' and runs ' + f.run + ' blocks a second.');
    if (f.bout) out.push('It is a duel on a stage, one against one. Rival ' + f.bout.rival + ', health ' + f.bout.health + ', damage ' + f.bout.harm + ', time of a round ' + f.bout.clock + ', width of the stage ' + f.bout.stage + ', each 0 to 100, 50 as tested.');
    if (t && !f.bout) {
      Object.keys(t).forEach(function (k) { n.push(many(t[k], k) + (runsHere(f) ? '' : ' (the nearest ' + where(f.near[k]) + ')')); });
      out.push((runsHere(f) ? 'On the first ' + f.long + ' metres: ' : 'In the room, seen from the start: ') + (n.join(', ') || 'nobody and nothing') + '.');
    }
    if (f.start && f.start.in) out.push(START[f.start.in]);
    else if (f.light && f.light.why) out.push(START[f.light.why]);
    if (f.light) out.push(f.light.reached ? 'The light can be reached, with ' + many(f.light.legs, 'jump') + (f.light.foes ? ' and past ' + many(f.light.foes, 'foe') : '') + '.' : 'The light can not be reached.');
    if (f.play) out.push('A test player ' + told(f.play) + '.' + (before && before.play && !same(before.play, f.play) ? ' Before the change he ' + told(before.play) + '.' : ''));
    else out.push(f.light && !f.light.reached ? 'No test player: there is no way.' : 'No test player this time.');
    return out;
  }
  function runsHere(f) { return !all.games[f.kind].room; }
  var START = { wall: 'At the start the hero stands in a wall. He needs three blocks of air there.', head: 'At the start the hero stands in a wall. He needs three blocks of air there.', spikes: 'At the start the hero stands in spikes.', air: 'There is no ground under the start, the hero falls.', foe: 'A foe stands right on the start.' };

  // --- faults -----------------------------------------------------------------------------------------------------------------------------------
  var WORD = { foe: '(?:foes?|enem(?:y|ies)|monsters?|bad guys?)', coin: '(?:coins?)', spike: '(?:spikes?)' }, BETWEEN = '(?:\\s+(?:a|an|the|of|some|new|few|small|big|other|two|three|four|five|six|\\d+|(?:coins?|foes?|enemies|monsters?|spikes?)\\s*(?:,|and|&)?|and)){0,3}\\s+';
  /** Did the wish ask for more or for fewer of these? Only when it says so plainly, for a fault may cost the person another try: "no foes near the light" moves them,
      "another foe that throws bombs" is a new kind, and "don't add foes" is no wish for foes. */
  var ENDS = '(?=\\s*(?:$|[,&]|and\\b|but\\b|please\\b|now\\b|at all\\b|any ?more\\b|anywhere\\b|in (?:the|my|this) (?:room|game)\\b))', OTHER = '(?!\\s+(?:that|who|which|with|health|speed|power|li(?:fe|ves)|hits?|colou?rs?|sounds?|kinds?|types?))';
  function asks(wish, thing) {
    var w = ' ' + String(wish || '').toLowerCase().replace(/[\u2018\u2019']/g, '').replace(/[.!?;:]+/g, ',').replace(/[^a-z0-9 ,&]/g, ' '), is = function (how, then) { return new RegExp('\\b(?:' + how + ')' + BETWEEN + WORD[thing] + '\\b' + then).test(w); };
    if (is('no more|fewer|less|no|without|remove|remove all|delete|not so many', ENDS)) return -1;
    if (/\b(?:dont|do not|never|not|no|without)\b/.test(w)) return 0;
    return is('more|add|another|extra|many more|lots of|plenty of', OTHER) ? 1 : 0;
  }
  function count(f, thing) {
    if (runsHere(f)) return f.road ? f.road[thing + 's'] : null;
    return f.things ? thing === 'foe' ? Object.keys(FOES).reduce(function (n, s) { return n + (f.things[FOES[s]] || 0); }, 0) : f.things[thing] || 0 : null;
  }
  function atOnce(p) { return !!p && p.end === 'down' && p.seconds < 4; }
  /** What must be mended before a person sees it, in plain words. Both may be facts or what look() gave. */
  function faults(facts, before) {
    var f = facts && facts.facts || facts, b = before && before.facts || before || null, out = [], bad = function (g) { return g ? g.start && g.start.in || g.light && g.light.why || '' : ''; }, now = bad(f), was = bad(b);
    if (!f || !f.kind) return out;
    if (f.answers === false && (!b || b.answers !== false)) out.push('The game itself does not answer any more.');
    if (now && !(was && (was === now || (now === 'wall' || now === 'head') && (was === 'wall' || was === 'head')))) out.push(START[now]);
    else if (f.light && !f.light.reached && !now && !(b && b.light && !b.light.reached)) out.push('The light can not be reached' + (b && b.light ? ' any more' : '') + '. He jumps ' + f.jump.high + ' blocks high and ' + f.jump.far + ' far.');
    if (atOnce(f.play) && b && b.play && !atOnce(b.play)) out.push('A test player was down after ' + f.play.seconds + ' s, at block ' + f.play.x + ', ' + f.play.y + '. That is too soon after the start.');
    Object.keys(WORD).forEach(function (thing) {
      var way = asks(f.wish, thing), n = count(f, thing), had = b && b.kind === f.kind ? count(b, thing) : null, full = runsHere(f) ? 100 : thing === 'foe' ? all.room.foes : thing === 'coin' ? all.room.coins : 1e9;
      if (!way || n === null) return;
      if (way > 0 && (n === 0 || had !== null && n <= had && n < full)) out.push('The wish asks for more ' + thing + 's, and there are ' + (n === 0 ? 'none' : 'not more than before') + '.');
      if (way < 0 && had !== null && had > 0 && n >= had) out.push('The wish asks for fewer ' + thing + 's or none, and there are as many as before.');
    });
    return out;
  }

  // --- looking ----------------------------------------------------------------------------------------------------------------------------------
  var known = {}, order = [], last = null, soon = function (ms) { return new Promise(function (go) { setTimeout(go, ms); }); };
  /** What was found out about these rules already: the way, and the test player. Another colour changes neither. */
  function remember(key) {
    if (!known[key]) { known[key] = {}; order.push(key); if (order.length > 6) delete known[order.shift()]; }
    return known[key];
  }
  /** The way to the light, in slices, so that the page never stands still. The page looks for it too, as soon as the game is changed (app.js, find): then its answer is waited for. */
  function find(g, to, over) {
    if (runs(g) || to.search) return Promise.resolve(to.search || null);
    var search = null, key = rules(g), n = 0;
    return new Promise(function (go) {
      (function slice() {
        if (over()) { go(null); return; }
        if (!search) {
          var there = Remi.app && Remi.app.way && rules(Remi.app.now()) === key ? Remi.app.way() : null;
          if (there && there.done) { to.search = { way: there.way, start: there.start, foes: there.foes }; go(to.search); return; }
          if (there && n++ < 200) { setTimeout(slice, 40); return; }
          search = ways.search(g.room, C.numbers(g.feel), C.body(g));
        }
        var end = performance.now() + SLICE;
        while (!search.done && performance.now() < end) search.next();
        if (!search.done) { setTimeout(slice, 0); return; }
        search.next(); to.search = { way: search.way, start: search.start, foes: search.foes }; go(to.search);
      })();
    });
  }
  function image(src) { return new Promise(function (go) { var i = new Image(); i.onload = function () { go(i); }; i.onerror = function () { go(null); }; i.src = src; }); }
  /** The smaller one of both: for these painted pictures that is now this, now that. */
  function text(c) { var png = c.toDataURL('image/png'), jpg = c.toDataURL('image/jpeg', 0.9); return { w: c.width, h: c.height, url: jpg.length < png.length ? jpg : png }; }
  /** One picture of one or two. near: in the place of this one the hero, twice as large. */
  function join(answer, near) {
    var views = answer && answer.views || [], hero = answer && answer.facts && answer.facts.hero;
    if (!views.length) return Promise.resolve(null);
    return Promise.all(views.map(function (v) { return image('data:image/png;base64,' + v.data); })).then(function (list) {
      if (!list[0]) return null;
      var c = document.createElement('canvas'), g = c.getContext('2d'), n = Math.max(near + 1, list.filter(Boolean).length); c.width = W * n; c.height = H;
      for (var i = 0; i < n; i++) {
        if (i === near) {
          var x = hero.x - views[0].x - W / 4, y = hero.y - hero.h / 2 - views[0].y - H / 4; g.imageSmoothingEnabled = false;
          g.drawImage(list[0], Math.max(0, Math.min(x, views[0].w - W / 2)), Math.max(0, Math.min(y, views[0].h - H / 2)), W / 2, H / 2, i * W, 0, W, H);
        } else { g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high'; g.drawImage(list[i], i * W, 0, W, H); }
        if (i) { g.fillStyle = '#0b1020'; g.fillRect(i * W - 1, 0, 2, H); }
      }
      return text(c);
    });
  }

  /** No answer from behind the scenes: what the person sees now is better than nothing. */
  function plain() {
    if (!Remi.game.running()) return Promise.resolve(null);
    return Remi.game.picture(640).then(function (p) {
      var at = URL.createObjectURL(p.blob);
      return image(at).then(function (i) {
        URL.revokeObjectURL(at); if (!i) return null;
        var c = document.createElement('canvas'); c.width = p.w; c.height = p.h; c.getContext('2d').drawImage(i, 0, 0);
        return Object.assign(text(c), { plain: true });
      });
    }).catch(function () { return null; });
  }

  function look(o) {
    o = o || {};
    if (last) last.stop();
    var g = C.clean(o.game || Remi.app.now()), b = o.before && o.before.facts ? o.before : null, was = b ? b.game : o.before && o.before.room ? C.clean(o.before) : null, view = second(g, was), to = remember(rules(g)), t0 = performance.now(), ms = {}, stopped = false, asking = false, over = function () { return stopped; };
    var took = function (what, from) { ms[what] = Math.round(performance.now() - from); };
    var ask = function (what, wait) { asking = true; return Remi.game.ask(what, what.do, { wait: wait || WAIT }).then(function (w) { asking = false; return w.error ? null : w; }, function () { asking = false; Remi.game.send({ do: 'unlook' }); return null; }); };
    var asleep = document.hidden, nap = function () { asleep = asleep || document.hidden; }, twin = !!was && C.kind(was) === C.kind(g); document.addEventListener('visibilitychange', nap);
    var playing = function () { return document.body.classList.contains('playing'); }, watch = 0, seen = null, old = null, shots = [null, null];
    var work = Promise.resolve().then(function () {
      if (!Remi.game.running()) return null;
      Remi.game.supply('eyes', true);                                      // a room is built in the time in which music would be mixed: the browser holds some in stock
      return soon(80);
    }).then(function () { var t = performance.now(); return find(g, to, over).then(function () { took('way', t); }); }).then(function () {
      if (stopped || !Remi.game.running()) return null;
      var t = performance.now();
      return ask({ do: 'look', id: 'look', choices: g, views: view.views }).then(function (w) {
        seen = w; took('look', t);
        return w && was && !stopped ? ask({ do: 'look', id: 'was', choices: was, views: twin ? view.views : second(was, null).views }) : null;
      }).then(function (w) { old = w; });
    }).then(function () {
      if (stopped || !seen || to.tried || playing() || !(to.search && to.search.way || runs(g))) return null;
      var t = performance.now(); watch = setInterval(function () { if (playing()) Remi.game.send({ do: 'unlook' }); }, 150);      // somebody wants to play now: the machine is his
      return ask({ do: 'try', id: 'try', choices: g, way: to.search ? to.search.way : [], most: MOST }, MOST + WAIT).then(function (w) { clearInterval(watch); took('play', t); if (w && w.end !== 'late') to.tried = w; return w; });
    }).then(function (tried) {
      return Promise.all([seen || stopped ? join(seen, view.near) : plain(), join(old, twin ? view.near : -1), tried || to.tried || null]);
    }).then(function (all_) {
      shots = all_; ms.all = Math.round(performance.now() - t0);
      return all_[2];
    }, function (e) { console.warn('Remi could not look: ' + (e && e.stack || e)); return null; }).then(function (tried) {
      if (!last || last === work) Remi.game.supply('eyes', false);          // else somebody looks already anew, and needs the stock
      var facts = gather(g, seen && seen.facts, to.search, tried, { answers: !!(seen || shots[0]), wish: String(o.wish || ''), changed: was ? parts(was, g) : null, ms: ms });
      document.removeEventListener('visibilitychange', nap); nap();
      var none = { w: 0, h: 0, url: '' }, lack = !shots[0] || shots[0].plain || was && !shots[1] || !tried && !playing() && (runs(g) || to.search && to.search.way), names = [view.near === 0 ? 'the hero from near' : 'the start', view.words];
      return { picture: shots[0] || none, was: was ? shots[1] || b && b.picture || null : null, facts: facts, says: says(facts, b && b.facts, !shots[0] ? null : shots[0].plain ? ['the game as it stands on the screen now'] : names), game: g, stopped: stopped, blind: !!(asleep && lack && !stopped) };
    });
    work.stop = function () { stopped = true; if (asking) Remi.game.send({ do: 'unlook' }); };      // the game answers at once, and all that is left ends by itself
    last = work; work.then(function () { if (last === work) last = null; });
    return work;
  }

  Remi.eyes = { look: look, faults: faults, gather: gather, says: says, parts: parts, around: around, cells: cells, second: second, asks: asks, leap: leap };
  if (node) module.exports = Remi.eyes;
})(typeof globalThis !== 'undefined' ? globalThis : this);
