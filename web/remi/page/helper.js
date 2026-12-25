/* The round: somebody says a wish in the box "Build", the game is changed, looked at and mended, and only then the person sees before and after and keeps it or takes it back.
     Remi.helper.sort(text, game)      who does it: {way: 'free' | 'answer' | 'big' | 'ask', game, says, big}. Nothing is asked and nothing is changed by that
     Remi.helper.go(text, agent)       the tap: does what sort() says. force(): the same wish once more, but asked for in any case
     Remi.helper.stop() keep(more) undo() take()      what the buttons do. gone(), forget(): app.js says that the change was taken back by the other Undo, or that another game is open
     Remi.helper.state()               {at: 'box' | 'work' | 'card', n, note, work, card}: what builder.js draws. n is another one whenever it has to be drawn anew
     Remi.helper.lay(base, to, mine)   what somebody else made of a game, laid over what a person did with it meanwhile. The person wins: {game, both: [where both were at work]}
   The rules of the round:
   1. What Remi's own words (wish.js) understand whole is done by them, and costs nothing. So is what plainly is too big for here: it goes to Ghost Code without a question before.
   2. The tries happen beside the person's game (eyes.js looks at a game that nobody sees). Theirs is changed once, in one step for Undo, when code finds nothing wrong any more.
      So a stop, a reload or a try that went wrong can never leave half a change behind: until then there is none.
   3. Every ask costs the person something. A second one comes only if
        a) code found something broken (the light is out of reach, he stands in a wall), or nothing of the answer could be used;
        b) blocks or planks were drawn by hand and there is a picture: code knows that the apron is blue, for it set it itself, but only an eye sees whether a tower looks like one.
           Once for each wish. Bent moves are not asked for: the picture does not show them.
      Whatever did not fit but broke nothing (a coin without a good place) is said to the person, not paid for once more. An answer that has no more ideas ends the round.
   No page in here, so tests/helper.test.js plays whole rounds in node. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports, need = function (name, file) { return node ? require(file) : Remi[name]; };
  var C = need('choices', './choices.js'), wish = need('wish', './wish.js'), words = need('words', './words.js'), exact = need('exact', './exact.js'), rooms = need('room', './room.js'), hands = need('hands', './hands.js'), eyes = need('eyes', './eyes.js'), all = C.all;
  var LOOK = 'Code found nothing wrong. Look at the picture yourself: is it what the wish asks for? If it is, change nothing more: {}. If not, mend it.', LATE = 110000, SLOW = 15000;
  var same = function (a, b) { return JSON.stringify(a) === JSON.stringify(b); }, copy = function (v) { return JSON.parse(JSON.stringify(v)); };
  /** The same game, whether its way was found already or not. */
  var alike = function (a, b) { return a === b || same(Object.assign({}, a, { way: 0 }), Object.assign({}, b, { way: 0 })); };
  var set = function (s) { var o = Object.create(null); s.trim().split(/\s+/).forEach(function (w) { o[w] = true; }); return o; };

  // --- what costs nothing -----------------------------------------------------------------------------------------------------------------------
  /* wish.js is made for a box where nothing costs anything: it takes the words that it knows and may leave out the rest. Here a wish counts as understood only when every
     word of it is one that the rules use: "a story with a wizard" is no wish for a witch, and "spikes before the light" says where. */
  var USED = set('a about all also an and any are as at be bit but can could do does every everywhere everything exactly extra for from get gets getting give go good has have he her hers him his i id im in into instead is isnt it its just lets let like little look looks lot lots make makes ' +
    'many me more most much my new no none not nothing now of off on one only other our out please pls plus put quite really she should so some than that the them then there they this to too turn us very want wanna way we what with without would you your need needs feel feels remi play ' +
    'add another alot change keep use reset delete destroy erase clear kill rid drop increase decrease reduce raise remove set take switch swap replace away again back enough few fewer less least half halve twice double triple times percent max maximum min minimum full zero possible sick dont ' +
    'two three four five six seven eight nine ten eleven twelve fifteen twenty thirty fifty hundred up down by ' +
    'music tune song melody sound sounds bell bells laser glass wooden effects volume loud louder quiet quieter silent mute calm calmer slow slower slowly sad happy happier tense scary harp clock ' +
    'foe foes enemy enemies monster monsters kettle kettles baddies guys bad coin coins money gold spike spikes trap traps thorns flyer flyers stove stoves box boxes crate crates hole holes gap gaps boss sparks shots bullets shoot shoots shooting gun recoil weak weaker strong stronger ' +
    'jump jumps jumping hop hops height block blocks tiles strength small smaller short shorter tiny high higher highest low lower run runs running speed fast faster fastest slowest quick quicker hit hits blow blows punch weight hard harder heavy heavier soft softer light lighter shake shakes shaking screen gravity air float floaty snappy fall falls difficult easy easier game level room road ' +
    'hero frog knight witch wanderer tin nettle character player skin coat armour armor hood cape apron pencil scarf feather suit clothes colour color coloured colored ' +
    'world place sky time night day morning evening noon midday midnight sunset sunrise dawn dusk spring magic dark darker bright brighter sunny mist misty fog foggy forest meadow ember autumn lilac desert moonlight ' +
    'blue green red purple violet pink rose orange yellow golden sand beige brown white silver grey gray black turquoise teal cyan navy pale deep endless runner runandshoot normal tested usual');
  var TINT = /\b(blue|green|red|purple|violet|lilac|pink|rose|orange|gold|golden|yellow|sand|beige|brown|white|silver|gr[ae]y|black|turquoise|teal|cyan)\b/g, NAMED = /\b(call|name|rename|title|called)\b.*$/;
  var UNSURE = /\bbut not\b(?! (too|so)\b)|(?!\bsounds? like\b)\b\w+ like (a|an|the|on|in)\b/;
  /** "to loud" is too loud. */
  var TOO = /\b(is|its|it's|are|was|feels?|goes|looks?|way|much|bit) to (?=(loud|quiet|strong|weak|hard|easy|fast|slow|high|low|dark|bright|big|small|many|much|floaty|snappy|heavy|soft)\b)/gi;
  /* What nothing here can do, said as plainly as this: no need to pay for the answer that it is big. */
  var BIG = /\b(second|2nd|third|next|more|two|three|four|five|ten|many|several|\d+) (different )?(rooms?|levels?|worlds?|stages?|chapters?)\b|\b(second|2nd|another|new) (guns?|weapons?|roads?)\b|\blevels\b|\b(stor(y|ies)|quests?|dialogues?|talk(s|ing)? (to|with)|shops?|inventory|multiplayer|online|(two|2) players?|save ?(points?|games?|slots?)|3 ?-?d|double jumps?|new moves?|more (lives|hearts)|pets?)\b/i, BOSS = /\bboss(es)?\b/i;
  function big(t, game) { return !(/\broom\b/.test(t) && /\b(empty|clear)\b/.test(t)) && (BIG.test(t) || !game.gun && BOSS.test(t) || !!exact.whose(C.plain(t).toLowerCase())); }

  function known(text, changes) {
    var t = words.abroad(text) || words.quick(text), ears = [words.hear(t, true) || t, words.hear(t) || t];      // typing mistakes mended, and once more as another language
    return ears.some(function (e) { return used(e.toLowerCase(), changes); });
  }
  function used(t, changes) {
    var inks; if (has(changes, 'name')) t = t.replace(NAMED, '');
    if (UNSURE.test(t)) return false;
    inks = (t.match(TINT) || []).length;                                   // "a black knight in a red world": two colours want two places
    if (inks > 1 && !/\b(from|instead|into|not|to)\b/.test(t) && inks > ['main', 'second'].filter(function (k) { return has(changes.hero || {}, k); }).length + (has(changes.world || {}, 'mood') ? 1 : 0)) return false;
    return t.replace(/'/g, '').split(/[^a-z]+/).every(function (w) { return !w || USED[w] || /^(s|t|x|px)$/.test(w); });
  }
  function has(o, k) { return !!o && Object.prototype.hasOwnProperty.call(o, k); }

  /** One line of the box. */
  function one(line, game, how) {
    var text = line.replace(TOO, function (all, a) { return a + ' too '; }), a = wish(text, game, how), to = Object.keys(a.changes).length ? host.change(game, a.changes) : game, some = !alike(to, game), sure = !/I don't know what to do\.$/.test(a.says) && (!a.act || a.act === 'noise'), vague = a.act === 'noise' && !some;
    var rest = a.order ? a.order.split(', ') : [], small = a.order ? rest.reduce(function (t, r) { return t.replace(r, ' '); }, text) : text;
    if (some && sure && known(small, a.changes) && rest.every(function (r) { return big(r, game); })) return { way: 'free', game: to, says: a.order ? alone(small.replace(/^[\s,]*(and|then|but)?\s+/i, ''), game, how) : a.says, big: rest };
    if (!some && a.order && big(text, game) && !/\band\b|,/.test(text)) return { way: 'big', big: [line] };
    if (!a.order && (a.act && !some && !(vague && !known(text, {})) || !some && (words.question(text) || known(text, {})) || has(ACTS, a.act))) return { way: 'answer', act: !!a.act };
    return { way: 'ask' };
  }
  /** What he says to the part that he does himself. */
  function alone(text, game, how) { var a = wish(text, game, how); return a.order ? '' : a.says; }
  var ACTS = { 'new': 1, copy: 1, drop: 1, surprise: 1 };
  function sort(text, game, how) {
    var lines = String(text || '').split('\n').map(function (l) { return l.trim(); }).filter(Boolean), out = { way: '', game: game, says: [], big: [] }, free = 0;
    if (!lines.length) return { way: 'none' };
    if (lines.length === 1) { out = one(lines[0], game, how); return Object.assign(out, { says: out.says || '' }); }
    for (var i = 0; i < lines.length; i++) {                               // all or nothing: half of a wish done for free and half of it asked for would come in two pieces
      var r = lines[i].length < 300 ? one(lines[i], out.game, how) : { way: 'ask' };
      if (r.way === 'free') { free++; out.game = r.game; if (r.says) out.says.push(r.says); } else if (r.way !== 'big') return { way: 'ask' };
      out.big = out.big.concat(r.big);
    }
    return { way: free ? 'free' : 'big', game: out.game, says: out.says.slice(0, 2).join(' '), big: out.big };
  }

  // --- two hands in one game --------------------------------------------------------------------------------------------------------------------
  var PART = { name: 'the name', hero: 'the hero', world: 'the world', room: 'the room', feel: 'the feel', sound: 'the sound', road: 'the road', gun: 'the gun', moves: 'his moves', noises: 'the sounds', kind: 'the kind of game' };
  function lay(base, to, mine) {
    var both = [], out, kb = C.kind(base), kt = C.kind(to), km = C.kind(mine), frame, met = function (what) { if (both.indexOf(PART[what]) < 0) both.push(PART[what]); };
    if (alike(base, mine)) return { game: to, both: both };
    if (alike(base, to) || alike(to, mine)) return { game: mine, both: both };
    if (km !== kb && (kt !== kb || !same(base.room, to.room) || !same(base.road, to.road) || !same(base.gun, to.gun))) met('kind');
    if (km === kb && kt !== kb && !same(base.room, mine.room)) met('room');
    frame = km !== kb ? mine : to; out = copy(frame);                      // another kind of game has a room and dials of its own: those of whoever changed it
    var pick = function (what, b, t, m) { if (!same(b, m) && !same(b, t) && !same(t, m)) met(what); return same(b, m) ? t : m; };
    out.name = pick('name', base.name, to.name, mine.name);
    ['hero', 'world', 'feel', 'sound', 'road', 'gun'].forEach(function (g) { if (base[g] && to[g] && mine[g]) Object.keys(base[g]).forEach(function (k) { out[g][k] = pick(g, base[g][k], to[g][k], mine[g][k]); }); });
    ['moves', 'noises'].forEach(function (g) { Object.keys(Object.assign({}, base[g], to[g], mine[g])).forEach(function (k) { var v = pick(g, base[g][k], to[g][k], mine[g][k]); if (v === undefined) delete out[g][k]; else out[g][k] = v; }); });
    if (km === kb && kt === kb) out.room = cells(base.room, to.room, mine.room, base.kind, function () { met('room'); });
    out.way = [mine, to].filter(function (g) { return same([C.kind(g), g.room, g.feel], [C.kind(out), out.room, out.feel]); }).map(function (g) { return g.way; })[0] || [];
    return { game: C.clean(out), both: both };
  }
  /** Sign by sign. What there is only once moves as a whole; where that does not come out even, the room stays as the person drew it. */
  function cells(base, to, mine, kind, met) {
    if (same(base, mine)) return to; if (same(base, to)) return mine;
    var most = C.rules(kind).most, find = function (r, s) { var y = r.findIndex(function (l) { return l.indexOf(s) >= 0; }); return y < 0 ? '' : r[y].indexOf(s) + ',' + y; }, out;
    var theirs = Object.keys(most).filter(function (s) { return most[s] === 1 && find(base, s) !== find(mine, s); });
    out = mine.map(function (l, y) { return l.split('').map(function (c, x) { var t = to[y][x]; if (c !== base[y][x]) { if (t !== base[y][x] && t !== c) met(); return c; } return theirs.indexOf(t) >= 0 ? '.' : t; }).join(''); });
    if ('PG'.split('').every(function (s) { return rooms.count(out, s) === 1; }) && Object.keys(most).every(function (s) { return rooms.count(out, s) <= most[s]; })) return out;
    met(); return mine;
  }

  // --- what is shown ----------------------------------------------------------------------------------------------------------------------------
  var host = { change: C.change }, me = { at: 'box', n: 0, note: null, work: null, card: null }, run = null, seen = null, last = { text: '', agent: '' };
  function show(at, more) { me = { at: at, n: me.n + 1, note: null, work: null, card: null }; Object.keys(more || {}).forEach(function (k) { me[k] = more[k]; }); host.draw(); }
  function note(kind, text, acts) { show('box', { note: { kind: kind, text: text, acts: acts || [] } }); }
  /** One line for the whole wish: "116 credits for 2 tries". */
  function sum(costs) {
    var n = costs.map(function (c) { var m = /^(\d+) credits?$/.exec(c); return m ? +m[1] : NaN; }), all = n.reduce(function (a, b) { return a + b; }, 0);
    return !costs.length ? '' : costs.length === 1 ? costs[0] : isNaN(all) ? costs.join(' and ') : all + ' credits for ' + costs.length + ' tries';
  }
  var spent = function (r) { return r.costs.length ? ' It cost ' + sum(r.costs) + '.' : ''; };
  /** Are both halves of the picture worth a look: the hero from near, and the place that changed? */
  function two(parts) { var on = function (k) { return parts.indexOf(k) >= 0; }; return !on('kind') && on('hero') && (on('room') || on('road')); }
  /** The two pictures, and which halves of them show something: the place that changed. null: this change can't be seen in a picture. */
  function pictures(was, game, look) {
    var parts = eyes.parts(was, game), on = function (k) { return parts.indexOf(k) >= 0; }, p = look && look.picture, wide;
    if (!['kind', 'hero', 'world', 'room', 'road', 'moves'].some(on)) return null;
    if (!p || !p.url) return { none: true };
    wide = p.w > p.h * 2.5;
    return { before: look.was && look.was.url ? look.was.url : '', after: p.url, halves: !wide ? ['all'] : on('kind') ? ['left'] : two(parts) ? ['left', 'right'] : ['right'] };
  }

  // --- the round --------------------------------------------------------------------------------------------------------------------------------
  function step(r, at, asks) { r.work.step = at; r.work.been[at] = true; r.work.nth = r.nth; r.work.asks = !!asks; r.work.said = ''; r.work.slow = false; clearTimeout(r.slow); if (at !== 'read') r.slow = setTimeout(function () { if (run === r) { r.work.slow = true; host.draw(); } }, SLOW); host.draw(); }
  function ask(text, agent) {
    var game = host.now(), r = run = { of: 'w' + Date.now().toString(36) + Math.random().toString(36).slice(2, 8), wish: text, agent: agent, nth: 0, tries: [], costs: [], big: [], odd: [], both: [], base: game, game: game, first: null, seen: null, good: null, faults: null, words: '', again: 0, job: null };
    r.work = { wish: text, agent: agent, step: '', been: {}, nth: 0, asks: false, said: '', slow: false, waits: false };
    show('work', { work: r.work }); step(r, 'read'); host.say('start');
    r.job = seen && alike(seen.game, game) && seen.picture.url ? Promise.resolve(seen) : host.look({ game: game, wish: text });
    then(r, function (s) { r.first = r.seen = seen = s; next(r); });
  }
  /** Goes on when the thing he waits for is done, unless somebody has stopped him since. */
  function then(r, f) { r.job.then(function (v) { if (run === r) f(v); }).catch(function (e) { console.warn(e); if (run === r) fail(r, 'failed'); }); }
  function next(r) {
    var from = Date.now(), offer = host.offer(), s = r.seen;
    if (!offer) { fail(r, 'gone'); return; }
    r.nth++; step(r, r.nth === 1 ? 'change' : r.eye ? 'look' : 'mend', true);
    r.job = host.ask({ of: r.of, nth: r.nth, agent: r.agent, wish: r.wish, ask: hands.brief(r.game, { wish: r.wish, facts: s ? s.says : [], tries: r.tries, before: r.base }), picture: s && s.picture.url || '',
      onWords: function (t) { if (run === r) { r.work.said = hands.said(t); r.work.slow = false; host.draw(); } } });
    then(r, function (a) {
      if (a.cost) r.costs.push(a.cost);
      if (a.ok) answered(r, hands.read(a.text, r.game)); else if (r.good) land(r); else fail(r, a.error === 'failed' && Date.now() - from > LATE ? 'late' : a.error);
    });
  }
  function more(r) { var offer = host.offer(); return !!offer && r.nth < offer.tries; }
  function answered(r, got) {
    var to = host.change(r.game, got.parts);
    got.big.forEach(function (b) { if (r.big.indexOf(b) < 0) r.big.push(b); });
    if (!alike(to, r.game)) { r.words = got.words || r.words; r.odd = got.problems; r.game = to; check(r); return; }
    if (r.good) land(r);                                                   // he has looked, and it is as it should be
    else if (!r.faults && r.big.length) { over(r); tooBig(r.big, got.words, r.agent, sum(r.costs)); }
    else if (got.problems.length && !r.lost && more(r)) { r.lost = true; r.tries.push({ words: got.words, problems: got.problems }); next(r); }      // one answer may get lost, not two
    else if (r.faults) fail(r, 'broken');                                  // something is wrong, and he has no more ideas
    else if (!got.problems.length) { over(r); note('same', (got.words || 'Nothing had to be changed.') + spent(r)); host.say('same'); }
    else fail(r, got.words ? 'unfit' : 'odd');
  }
  /** Did somebody change something by hand meanwhile? Then the answer lies on top of that, and theirs stays. */
  function laid(r) {
    var mine = host.now(), l; if (alike(mine, r.base)) return false;
    l = lay(r.base, r.game, mine); r.game = l.game; r.base = mine; l.both.forEach(function (b) { if (r.both.indexOf(b) < 0) r.both.push(b); });
    return true;
  }
  function check(r) {
    if (host.playing()) { r.work.waits = true; host.draw(); r.job = new Promise(function (go) { setTimeout(go, 300); }); then(r, function () { check(r); }); return; }      // whoever plays is not disturbed
    r.work.waits = false; laid(r); if (alike(r.game, r.base)) { over(r); note('same', (r.both.length ? 'You changed ' + r.both.join(' and ') + ' yourself meanwhile, so yours stays and my change is left out.' : 'You have done that yourself meanwhile.') + spent(r)); host.say('same'); return; }
    step(r, 'look');
    r.job = host.look({ game: r.game, before: r.first && alike(r.first.game, r.base) ? r.first : r.base, wish: r.wish });
    then(r, function (s) {
      if (!alike(host.now(), r.base) && r.again++ < 3 || host.playing()) { check(r); return; }
      var wrong = eyes.faults(s, r.first).filter(function (f) { return !/does not answer/.test(f); });      // a game that stands still is no fault of the answer
      r.seen = s;
      if (!wrong.length) {
        r.good = { game: r.game, look: s, words: r.words, odd: r.odd };
        if (r.nth !== 1 || !more(r) || !drawn(r.base, r.game) || !s.picture.url) { land(r); return; }
        r.eye = true; r.tries.push({ words: r.words, problems: r.odd, faults: [LOOK] }); next(r); return;
      }
      if (r.good) { land(r); return; }                                     // his second look made it worse: the first one was fine, so nobody pays for a third
      r.faults = wrong; r.tries.push({ words: r.words, problems: r.odd, faults: wrong });
      if (more(r)) next(r); else fail(r, 'broken');
    });
  }
  /** Were blocks or planks drawn by hand? A ready room and an empty one are tested, so nobody has to look at them. */
  function drawn(was, now) {
    var bare = function (g) { return g.room.join().replace(/[^#\-,]/g, '.'); }, of = all.games[C.kind(now)];
    if (C.kind(was) !== C.kind(now) || !of.room || bare(was) === bare(now) || bare(now) === bare({ room: rooms.empty(now.kind) })) return false;
    var starts = of.starts || all.starts; return !Object.keys(starts).some(function (k) { return bare(starts[k].game) === bare(now); });
  }
  function over(r) { clearTimeout(r.slow); run = null; }
  function land(r) {
    var g = r.good; r.game = g.game; r.words = g.words; r.odd = g.odd;
    if (!alike(host.now(), r.base) && r.again < 3) { r.nth = Math.max(r.nth, 2); check(r); return; }      // the second question took a while, and somebody drew on: once more, without a third one
    laid(r); over(r); host.land(r.game); seen = g.look;
    show('card', { card: { wish: r.wish, agent: r.agent, words: r.words, picture: pictures(r.base, r.game, g.look), cost: sum(r.costs), free: false, big: r.big, odd: r.odd, both: r.both } }); host.say('done');
  }
  var WHY = {
    sign_in: 'Sign in first, then tap once more. Your wish waits here.', credits: 'There are not enough credits for this one. Get some in Ghost Chat, or say it as simply as you can: many small things I do myself, for free.',
    busy: 'Another wish is still being worked on. Wait a moment, then tap once more.', stopped: 'Stopped. Your game is as it was.', bad_request: 'That one did not go through. Say it in fewer words, or give it to Ghost Code.',
    failed: 'There was no answer this time. Your game is as it was. Try once more in a moment.', late: 'That took too long, so I stopped it. Your game is as it was. Try once more, or say it in fewer words.', gone: 'Changing here is switched off just now. Your game is as it was, and Ghost Code can still build it.',
    odd: 'I could make no sense of the answer, so I changed nothing. Try other words, or give it to Ghost Code.', unfit: 'Nothing of the answer fits into your game, so I changed nothing. Try other words, or give it to Ghost Code.', broken: 'That did not work out, so your game stays as it was.'
  };
  function fail(r, why) {
    var bad = why === 'broken' && r.faults ? ' What stayed wrong: ' + r.faults[0].replace(/ He jumps [\d.]+ blocks high.*$/, '') + ' Ghost Code can take its time with it.' : '', name = has(WHY, why) ? why : 'failed';
    over(r); note(name, WHY[name] + bad + spent(r), ['broken', 'odd', 'unfit', 'bad_request', 'gone'].indexOf(name) >= 0 ? ['build'] : []); host.say(name);
  }
  function tooBig(list, said, agent, cost) { host.wishes(list); note('big', (said || 'That is a bigger thing. It is built in Ghost Code.') + (cost ? ' It cost ' + cost + '.' : ''), ['build'].concat(said ? [] : ['force'])); host.say('big'); }

  function free(plan, text, agent) {
    var was = host.now(), here; host.land(plan.game);
    here = { wish: text, agent: agent, words: plan.says, picture: pictures(was, plan.game, null), cost: '', free: true, big: plan.big, odd: [], both: [] };
    if (here.picture) here.picture = { waits: two(eyes.parts(was, plan.game)) ? 2 : 1 };
    show('card', { card: here }); host.say('done');
    if (here.picture) host.look({ game: plan.game, before: was, wish: '' }).then(function (s) { if (!s.stopped) { here.picture = pictures(was, plan.game, s); seen = s; if (me.card === here) host.draw(); } });
  }
  function go(text, agent) {
    if (me.at !== 'box' || run) return '';                                  // a second tap never asks twice
    text = String(text || '').trim().slice(0, 4000); var plan = sort(text, host.now(), host.how()), offer = host.offer(); last = { text: text, agent: agent };
    if (plan.way === 'none') host.say('empty');
    else if (plan.way === 'free') free(plan, text, agent);
    else if (plan.way === 'big') tooBig(plan.big, '', agent, '');
    else if (plan.way === 'answer') { note('answer', 'That I answered up there, for free.' + (offer ? ' Not what you meant?' : ''), offer ? ['force'] : []); if (plan.act) host.wishes([]); host.wish(text); }
    else if (offer) ask(text, agent); else { note('gone', WHY.gone, ['build']); host.say('gone'); }
    return plan.way;
  }
  /** The same wish, and now it is asked for: he understood it wrongly by himself. */
  function force() {
    if (run || !host.offer() || !last.text) return;
    if (me.at === 'card') host.back(true);
    host.wishes(last.text.split('\n')); ask(last.text, last.agent);
  }
  function stop() {
    var r = run, done; if (!r) return;
    done = r.good; over(r); if (r.job && r.job.stop) r.job.stop();
    note('stopped', WHY.stopped + (done ? ' One try was ready already.' : '') + spent(r), done ? ['take'] : []); if (done) me.ready = r; host.say('stopped');
  }
  /** Stopped while he looked at a good one: it is paid for, and one tap brings it. */
  function take() { var r = me.ready; if (!r || run) return; run = r; r.nth = 9; show('work', { work: r.work }); land(r); }
  function keep(on) { var c = me.card; if (!c) return; host.wishes(c.big); host.keep(); show('box', c.big.length && !on ? { note: { kind: 'rest', text: 'Kept. The bigger part waits here.', acts: ['build'] } } : {}); host.say(on ? 'more' : 'kept'); }
  function undo() { if (me.card) host.back(); }
  function gone() { if (me.card) show('box'); }
  function forget() { var r = run; if (r) { over(r); if (r.job && r.job.stop) r.job.stop(); } seen = null; if (me.at !== 'box' || me.note) show('box'); return !!r; }

  Remi.helper = { begin: function (h) { host = Object.assign({ change: C.change, how: function () { return {}; } }, h); me = { at: 'box', n: me.n + 1, note: null, work: null, card: null }; run = null; seen = null; }, sort: sort, lay: lay, go: go, force: force, stop: stop, take: take, keep: keep, undo: undo, gone: gone, forget: forget, drawn: drawn, working: function () { return !!run; }, state: function () { return me; } };
  if (node) module.exports = Remi.helper;
})(typeof globalThis !== 'undefined' ? globalThis : this);
