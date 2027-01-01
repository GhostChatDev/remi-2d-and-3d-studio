/* remi.json in the page: what somebody chose, whole and inside its limits. The same rules as godot/choices.gd; both read choices.json
   (here Remi.all), and tests/test_remi.gd gives both the same broken texts and compares what they make of them. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var all = node ? require('../choices.json') : Remi.all;
  var is = function (v) { return v !== null && typeof v === 'object' && !Array.isArray(v); };
  var has = function (o, k) { return Object.prototype.hasOwnProperty.call(o, k); };
  var round = function (v) { return v < 0 ? -Math.round(-v) : Math.round(v); };
  var number = function (v) { return typeof v === 'number' && isFinite(v) && Math.abs(v) < 10000; };
  var one = function (v, of, otherwise) { return typeof v === 'string' && has(of, v) ? v : otherwise; };
  var whole = function (v, low, high, otherwise) { return typeof v === 'number' && isFinite(v) ? Math.min(Math.max(round(v), low), high) : otherwise; };

  /** A name in the letters that the game can draw. Accents are taken off first, so that a "Café" stays a "Cafe"; letters that are no accent have their own. */
  var LETTERS = { '\u00df': 'ss', '\u00f8': 'o', '\u00d8': 'O', '\u00e6': 'ae', '\u00c6': 'AE', '\u0153': 'oe', '\u0152': 'OE', '\u0142': 'l', '\u0141': 'L', '\u0111': 'd', '\u0110': 'D', '\u00f0': 'd', '\u00d0': 'D', '\u00fe': 'th', '\u00de': 'Th', '\u0131': 'i' };
  function plain(v) {
    return String(v).normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[\u2018\u2019]/g, "'").replace(/[\u2013\u2014]/g, '-').replace(/\s*&\s*/g, ' and ')
      .replace(/[^\x00-\x7f]/g, function (c) { return LETTERS[c] || c; });
  }
  function word(v) {
    var out = '';
    Array.from(typeof v === 'string' ? v : '').forEach(function (c) {
      if (c.toUpperCase().length === 1 && all.name.signs.indexOf(c.toUpperCase()) >= 0 && out.length < all.name.most && !(c === ' ' && (out === '' || out.slice(-1) === ' '))) out += c;
    });
    return out.trim() || all.name.first;
  }

  /** What may stand in a room of this kind of game: {wide, high, open, signs, most, first}. open: the sky is above it, and where no block lies in the line of the ground there is a gap. */
  var known = {};
  function rules(kind) {
    if (known[kind]) return known[kind];
    var game = all.games[kind] || {}, own = game.signs || {}, signs = {}, start = game.room && game.starts ? game.starts[Object.keys(game.starts)[0]].game.room : null;
    Object.keys(all.signs).forEach(function (c) { signs[c] = own[c] || all.signs[c]; if (c === 'f') Object.keys(own).forEach(function (n) { signs[n] = own[n]; }); });
    return known[kind] = { wide: game.wide || all.room.wide, high: all.room.high, open: !!game.open, signs: signs, most: Object.assign({ P: 1, G: 1, o: all.room.coins, f: all.room.foes }, game.most), first: start || all.room.first };
  }

  function room(v, kind) {
    var of = rules(kind), wide = of.wide, high = of.high, out = [], left = Object.assign({}, of.most), x, y;
    if (!Array.isArray(v) || v.length !== high || !v.every(function (l) { return typeof l === 'string' && Array.from(l).length === wide; })) return of.first.slice();
    all.room.hidden.split('').forEach(function (c) { left[c] = c === 'l' || c === 'w' ? 99 : 1; });
    for (y = 0; y < high; y++) {
      var line = '', from = Array.from(v[y]);
      for (x = 0; x < wide; x++) {
        var c = from[x];
        if (x === 0 || x === wide - 1) c = '#';
        else if (y === 0) c = of.open ? '.' : '#';
        else if (y === high - 1) c = !of.open || '#^'.indexOf(out[y - 1][x]) >= 0 ? '#' : '.';
        else if (!has(of.signs, c) && all.room.hidden.indexOf(c) < 0) c = '.';
        else if (has(left, c) && --left[c] < 0) c = '.';
        line += c;
      }
      out.push(line);
    }
    for (y = 1; y < high; y++) out[y] = out[y].split('').map(function (c, x) { return (c === 'l' || c === 'w') && '#-'.indexOf(out[y - 1][x]) < 0 ? '.' : c; }).join('');
    return left.P <= 0 && left.G <= 0 ? out : of.first.slice();
  }

  function way(v) {
    if (!Array.isArray(v) || v.length > 80) return [];
    var press = function (p) { return Array.isArray(p) && p.length === 2 && p.every(number); };
    var fine = v.every(function (l) { return Array.isArray(l) && l.length >= 2 && number(l[0]) && number(l[1]) && (l.length === 2 || (Array.isArray(l[2]) && l[2].length <= 40 && l[2].every(press))); });
    return fine ? v.map(function (l) {
      var at = [Math.trunc(l[0]), Math.trunc(l[1])];
      return l.length > 2 ? at.concat([l[2].map(function (p) { return [Math.trunc(p[0]) & 0x3ff, Math.min(Math.max(Math.trunc(p[1]), 1), 600)]; })]) : at;
    }) : [];
  }

  /** Own moves: {clip: [{at: step, pose: {channel: number or numbers}, ease, hold}, ...]}, in the order of the list and of the steps. A clip without a pose is left out. */
  function channel(v, of) {
    var list = Array.isArray(v) ? v : [v];
    if (list.length !== of.length || !list.every(number)) return null;
    var out = list.map(function (n, i) { return Math.min(Math.max(round(n * 1000) / 1000, of[i][0]), of[i][1]); });
    return of.length > 1 ? out : out[0];
  }
  var tenth = function (v, low, high) { return Math.min(Math.max(round(v * 10) / 10, low), high); };
  function keys(v, about) {
    var taken = {}, out = [];
    v.slice(0, 64).forEach(function (k) {
      if (!is(k) || !number(k.at) || !is(k.pose)) return;
      var at = tenth(k.at, about.loop ? 0 : -1, about.steps - 1), pose = {};
      Object.keys(all.pose).forEach(function (name) { var c = has(k.pose, name) ? channel(k.pose[name], all.pose[name]) : null; if (c !== null) pose[name] = c; });
      if (taken[at] || !Object.keys(pose).length || out.length >= all.keys) return;
      taken[at] = true; out.push({ at: at, pose: pose, ease: one(k.ease, all.eases, about.loop ? 'flow' : 'both'), hold: number(k.hold) ? tenth(k.hold, 0, about.steps) : 0 });
    });
    out.sort(function (a, b) { return a.at - b.at; });
    out.forEach(function (k, i) { k.hold = tenth((i + 1 < out.length ? out[i + 1].at : about.steps) - k.at - 0.5, 0, k.hold); });
    return out;
  }
  /** Every move there is, or those of one kind of game: some kinds have more than the others. */
  var tables = {};
  function table(kind) {
    var key = kind || '*'; if (tables[key]) return tables[key];
    var out = {}, add = function (from) { Object.keys(from || {}).forEach(function (c) { out[c] = from[c]; }); };
    add(all.moves); if (kind) add((all.games[kind] || {}).moves); else Object.keys(all.games).forEach(function (k) { add(all.games[k].moves); });
    return tables[key] = out;
  }
  function moves(v, kind) {
    var out = {};
    var known = table(kind); if (is(v)) Object.keys(known).forEach(function (clip) { var k = Array.isArray(v[clip]) ? keys(v[clip], known[clip]) : []; if (k.length) out[clip] = k; });
    return out;
  }

  /** Own sounds: only events and kinds that there are, four dials from 0 to 100. */
  function noises(v) {
    var out = {};
    if (is(v)) Object.keys(all.noises).forEach(function (id) {
      if (!is(v[id]) || !has(v[id], 'kind') || one(v[id].kind, all.kinds, '') === '') return;
      out[id] = { kind: v[id].kind }; Object.keys(all.dials).forEach(function (d) { out[id][d] = whole(v[id][d], 0, 100, 50); });
    });
    return out;
  }

  /** Parts of a remi.json that only some kinds have, each with dials of its own from 0 to 100. */
  var DIALS = ['road', 'gun', 'halls', 'bout'];
  /** Whatever comes in, whole and allowed choices come out. */
  function clean(v) {
    var c = is(v) ? v : {}, first = all.first, part = function (k) { return is(c[k]) ? c[k] : {}; };
    var hero = part('hero'), world = part('world'), sound = part('sound'), feel = part('feel'), out;
    var colour = function (v) { return v === 'own' ? v : one(v, all.colours, 'own'); };
    var kind = one(c.kind, all.games, 'side-action');
    out = {
      remi: all.games[kind].since, name: word(c.name),
      hero: { look: one(hero.look, all.heroes, first.hero.look), main: colour(hero.main), second: colour(hero.second) },
      world: { mood: one(world.mood, all.moods, first.world.mood), time: one(world.time, all.times, first.world.time) },
      room: room(c.room, kind), feel: {},
      sound: { tune: one(sound.tune, all.tunes, first.sound.tune), music: whole(sound.music, 0, 10, first.sound.music), loud: whole(sound.loud, 0, 10, first.sound.loud) },
      noises: noises(c.noises), moves: moves(c.moves, kind), way: way(c.way)
    };
    Object.keys(all.feel).forEach(function (k) { out.feel[k] = whole(feel[k], 0, 100, first.feel[k]); });
    if (kind !== 'side-action') out.kind = kind;                             // a game of the first kind stays the same text as ever
    DIALS.forEach(function (d) { if (all.games[kind][d]) { out[d] = {}; Object.keys(all.games[kind][d]).forEach(function (k) { out[d][k] = whole(part(d)[k], 0, 100, 50); }); } });
    [['arm', 'arms'], ['gun', 'guns']].forEach(function (a) { if (has(all[a[1]], hero[a[0]])) { out.hero[a[0]] = hero[a[0]]; out.remi = Math.max(out.remi, 7); } });      // only what somebody gave him; an older Remi does not know them
    var drawn = all.games[kind].room ? things(c.things, rules(kind).wide) : [];
    if (drawn.length) { out.things = drawn; out.remi = Math.max(out.remi, all.things.since); }      // an older Remi does not know them, and says so
    return out;
  }
  /** Drawings that stand in the room: {name, x, y, colours, rows}. Each sign of a row is one px: "." nothing, 0 to e a colour. Each whole, or not at all. page/drawing.js makes them, game/thing.gd shows them. */
  function things(v, wide) {
    var out = [];
    (Array.isArray(v) ? v : []).forEach(function (t) {
      if (out.length >= all.things.most || !is(t) || !Array.isArray(t.colours) || !Array.isArray(t.rows)) return;
      var most = all.things.px, across = typeof t.rows[0] === 'string' ? t.rows[0].length : 0, signs = '.' + '0123456789abcde'.slice(0, t.colours.length), name = '';
      if (t.colours.length < 1 || t.colours.length > 15 || t.rows.length < 1 || t.rows.length > most || across < 1 || across > most) return;
      if (!t.colours.every(function (c) { return typeof c === 'string' && /^[0-9a-f]{6}$/.test(c) && c.length === 6; })) return;
      if (!t.rows.every(function (r) { return typeof r === 'string' && r.length === across && r.split('').every(function (c) { return signs.indexOf(c) >= 0; }); })) return;
      (typeof t.name === 'string' ? t.name : '').split('').forEach(function (c) { if (name.length < 20 && /[a-z0-9 -]/i.test(c) && c < '\x7f' && !(c === ' ' && (name === '' || name.slice(-1) === ' '))) name += c; });
      out.push({ name: name.trim() || 'Thing', x: whole(t.x, 1, wide - 2, 1), y: whole(t.y, 1, all.room.high - 2, 1), colours: t.colours.slice(), rows: t.rows.slice() });
    });
    return out;
  }

  /** Was it made by a Remi who knows more than this one? */
  function newer(v) { return typeof v.remi === 'number' && v.remi > all.version || typeof v.kind === 'string' && !has(all.games, v.kind); }
  function kind(game) { return game.kind || 'side-action'; }
  /** Does everything of an own move or sound lie in what was made of it? A number may be rounded. */
  function same(v, w) {
    if (Array.isArray(v)) return Array.isArray(w) && v.length === w.length && v.every(function (x, i) { return same(x, w[i]); });
    if (is(v)) return is(w) && Object.keys(v).every(function (k) { return has(w, k) && same(v[k], w[k]); });
    return typeof v === 'number' && typeof w === 'number' ? Math.abs(v - w) <= 0.05 : v === w;
  }
  /** Which parts could not be taken as they were. What is left out is no fault. */
  function mended(v, whole) {
    return ['name', 'hero', 'world', 'room', 'feel', 'sound', 'road', 'gun', 'halls', 'bout', 'noises', 'moves', 'things'].filter(function (k) {
      if (!has(v, k) || !has(whole, k)) return false;
      if (k === 'moves' || k === 'noises') return !same(v[k], whole[k]);
      return is(whole[k]) ? !is(v[k]) || Object.keys(v[k]).some(function (n) { return has(whole[k], n) && v[k][n] !== whole[k][n]; }) : JSON.stringify(v[k]) !== JSON.stringify(whole[k]);
    });
  }
  /** A game between two fences ```, as chats show it, with words around it. Only places are looked for: a long text made for it would keep a pattern busy for minutes. */
  function fenced(text) {
    var a = text.indexOf('```'), from = text.indexOf('{', a), end = text.indexOf('```', from), to = text.lastIndexOf('}', end);
    if (a < 0 || from < 0 || end < 0 || to < from || !/^\w{0,9}\s*$/.test(text.slice(a + 3, Math.min(from, a + 200)))) return undefined;
    try { return JSON.parse(text.slice(from, to + 1)); } catch (e) { return undefined; }
  }
  /** The text of a file or of the clipboard. Throws in Remi's words when it is none of his. The names of the parts he had to mend go into `torn`. */
  function read(text, torn) {
    try { return reads(text, torn); } catch (e) { if (e instanceof RangeError) throw new Error("I can't read that text. It has to be a file that Keep has saved."); throw e; }      // nothing but brackets in brackets
  }
  function reads(text, torn) {
    var v;
    if (String(text).length > 200000) throw new Error('That text is far too long for one of my games.');
    text = String(text).replace(/^\uFEFF/, '');
    try { v = JSON.parse(text); } catch (e) { v = fenced(text); }
    if (v === undefined) throw new Error("I can't read that text. It has to be a file that Keep has saved.");
    if (!is(v) || !has(v, 'remi')) throw new Error("That is a text, but none of my games.");
    if (newer(v)) throw new Error('A newer Remi Game Studio made that game. This one is too old for it.');
    var game = clean(v);
    if (torn) mended(v, game).forEach(function (k) { torn.push(k); });
    return game;
  }

  /** Parts laid over choices, then cleaned: the only way in for tools, word rules and, one day, answers from a server. */
  function change(now, parts) {
    var out = JSON.parse(JSON.stringify(now));
    if (is(parts) && has(parts, 'kind')) { out.kind = parts.kind; out = clean(out); }
    if (is(parts)) ['name', 'room', 'way', 'things'].forEach(function (k) { if (has(parts, k)) out[k] = parts[k]; });
    if (is(parts)) ['hero', 'world', 'feel', 'sound'].concat(DIALS).forEach(function (k) { if (is(parts[k]) && out[k]) Object.keys(out[k]).forEach(function (n) { if (has(parts[k], n)) out[k][n] = parts[k][n]; }); });
    if (is(parts) && is(parts.hero)) ['arm', 'gun'].forEach(function (k) { if (has(parts.hero, k)) out.hero[k] = parts.hero[k]; });      // stands there only when it is not his own
    ['moves', 'noises'].forEach(function (k) { if (is(parts) && is(parts[k])) Object.keys(parts[k]).forEach(function (n) { if (parts[k][n] === null) delete out[k][n]; else out[k][n] = parts[k][n]; }); });      // null: the tested one again
    out = clean(out);
    if (!(is(parts) && has(parts, 'way')) && ['room', 'feel', 'kind'].some(function (k) { return JSON.stringify(out[k]) !== JSON.stringify(now[k]); })) out.way = [];      // only then the way has to be looked for anew
    return out;
  }

  function numbers(feel) {
    var out = {};
    Object.keys(all.feel).forEach(function (k) {
      Object.keys(all.feel[k].at).forEach(function (name) {
        var at = all.feel[k].at[name], v = feel[k] / 50, n = v <= 1 ? at[0] + (at[1] - at[0]) * v : at[1] + (at[2] - at[1]) * (v - 1);
        out[name] = name === 'rise_steps' ? round(n) : round(n * 100) / 100;
      });
    });
    return out;
  }

  /** Dials with their numbers at 0, 50 and 100, as times() in godot/choices.gd: how many times the tested number. */
  function times(dials, of) {
    var out = {};
    Object.keys(dials).forEach(function (k) { var at = of[k][3], v = dials[k] / 50; out[k] = round((v <= 1 ? at[0] + (at[1] - at[0]) * v : at[1] + (at[2] - at[1]) * (v - 1)) * 100) / 100; });
    return out;
  }
  /** The hero's body for way.js. A castle has one of its own: a second jump, as high as its dial says, and the letters of the skills that he has to find first. */
  function body(game) {
    var own = all.games[game.kind || 'side-action'].body, out = {};
    if (!own) return all.body;
    [all.body, own].forEach(function (from) { Object.keys(from).forEach(function (k) { out[k] = from[k]; }); });
    out.air_jump_height *= times(game.halls, all.games[game.kind].halls).wings;
    return out;
  }

  /** Which sheet a hero wears in this game: as _hero_of() in godot/bridge.gd. */
  Remi.heroOf = function (game) { return game.hero.look + '.' + (['run-shoot', 'duel'].indexOf(game.kind) >= 0 ? game.kind : 'side-action'); };

  /** A colour as cloth or steel of the heroes: so many tones, the dark ones darker. The same as dyed() in godot/choices.gd. */
  Remi.dyed = function (ramp, many) {
    var part = function (h, k) { return parseInt(h.slice(1 + 2 * k, 3 + 2 * k), 16); }, out = [];
    for (var i = 0; i < many; i++) {
      var at = i * (ramp.length - 1) / (many - 1), n = Math.floor(at), a = ramp[n], b = ramp[Math.min(n + 1, ramp.length - 1)], light = 0.62 + 0.38 * i / (many - 1);
      out.push('#' + [0, 1, 2].map(function (k) { return Math.floor((part(a, k) + (part(b, k) - part(a, k)) * (at - n)) * light + 0.5).toString(16).padStart(2, '0'); }).join(''));
    }
    return out;
  };

  Remi.choices = { all: all, rules: rules, body: body, table: table, clean: clean, newer: newer, kind: kind, read: read, change: change, numbers: numbers, word: word, plain: plain, first: function () { return clean({}); } };
  if (node) module.exports = Remi.choices;
})(typeof globalThis !== 'undefined' ? globalThis : this);
