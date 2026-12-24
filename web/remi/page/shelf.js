/* The shelf with the games of this browser. All that is kept here goes in and out through it.
     var shelf = Remi.shelf(box)                 box: localStorage, or something like it. Reads all, and makes it whole
     shelf.put(id, game, wishes, past, next)     keeps one: 'ok', 'full' (no room left), 'shut' (this page may not keep anything) or 'newer' (another tab has
                                                 changed it since this page read it: nothing is written). With true at the end the same game again is not written
     shelf.look(), newer(id), know(id)           reads what other tabs wrote; is there a newer one than this page knows? This page shows it now
     shelf.list(), last()                        all games, the latest first; the one that was open
     shelf.at(id), name(id), strange(id)         {at, game, wishes}; its name; is it of a newer Remi? Such a one is kept as it is, but not opened
     shelf.steps(id)                             {past, next}: what Undo and Redo need, twenty steps far
     shelf.drop(id), back(), lost()              delete one; the last deleted one again; what that would be: {id, name}
     shelf.copied(name)                          the name of a copy: "Moss Bell 2"
     shelf.get(key), set(key, value)             small things, like the switches
   Several tabs write into one store. So whoever writes first lays together what is there: of each game the later one wins, and what was deleted stays away. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var C = node ? require('./choices.js') : Remi.choices, text = JSON.stringify;
  var GAMES = 99, STEPS = 20, LETTERS = 300000, LOST = 5, LONG = 30 * 86400000;      // letters: all steps of all games together; LONG: a deleted game is gone for good after a month
  var is = function (v) { return !!v && typeof v === 'object' && !Array.isArray(v); };

  // --- steps -----------------------------------------------------------------------------------------------------------------------------
  /** Of each step only the parts in which it differs from the one after it. The last one of a list is the nearest. */
  function pack(list, now) {
    var out = [], on = now;
    for (var i = list.length - 1; i >= 0 && out.length < STEPS; i--) {
      var step = {}; Object.keys(list[i]).forEach(function (k) { if (text(list[i][k]) !== text(on[k])) step[k] = list[i][k]; });
      Object.keys(on).forEach(function (k) { if (!(k in list[i])) step[k] = null; });       // another kind of game: that part was not there
      out.unshift(step); on = list[i];
    }
    return out;
  }
  function unpack(list, now) {
    var out = [], on = now;
    for (var i = Array.isArray(list) ? Math.min(list.length, STEPS) - 1 : -1; i >= 0; i--) { on = C.clean(Object.assign({}, on, is(list[i]) ? list[i] : {})); out.unshift(on); }
    return out;
  }

  function shelf(box) {
    var me = { can: true }, games = {}, gone = {}, known = {};      // known: of each game the time at which this page last read or wrote it
    var by = function (of) { return function (a, b) { return of[b].at - of[a].at; }; };

    me.get = function (k) { var v; try { v = box.getItem('remi.' + k); } catch (e) { me.can = false; return null; } try { return JSON.parse(v); } catch (e) { return null; } };
    me.set = function (k, v) {
      try { box.setItem('remi.' + k, text(v)); return 'ok'; } catch (e) { if (/quota/i.test(e && e.name) && box.length) return 'full'; me.can = false; return 'shut'; }
    };
    function forget(k) { try { box.removeItem('remi.' + k); } catch (e) { me.can = false; } }

    function newer(t) { return C.newer(t.game); }
    /** A game as it lies in the store, whole again, with what was asked for. */
    function tidy(t) { return newer(t) ? t : { at: typeof t.at === 'number' ? t.at : 0, game: C.clean(t.game), wishes: (Array.isArray(t.wishes) ? t.wishes : []).filter(function (w) { return typeof w === 'string'; }).slice(-20) }; }
    function join() {
      var there = me.get('games'), dead = me.get('gone');
      gone = is(dead) ? dead : gone;
      Object.keys(gone).forEach(function (k) { if (!is(gone[k]) || typeof gone[k].at !== 'number' || Date.now() - gone[k].at > LONG) delete gone[k]; });
      if (is(there)) Object.keys(there).forEach(function (k) { var t = there[k]; if (is(t) && is(t.game) && !(games[k] && games[k].at >= t.at)) games[k] = tidy(t); });
      Object.keys(games).forEach(function (k) { if (gone[k] && !(games[k].at > gone[k].at)) delete games[k]; });
    }
    /** Writes games and what was deleted. Without room the steps go first, then the deleted games. */
    function write() {
      var tries = [function () {}, function () { forget('steps'); }, function () { Object.keys(gone).forEach(function (k) { delete gone[k].was; }); me.set('gone', gone); }], did = '';
      for (var i = 0; i < tries.length && did !== 'ok' && did !== 'shut'; i++) { tries[i](); did = me.set('games', games); if (did === 'ok') did = me.set('gone', gone); }
      return did;
    }

    me.list = function () { return Object.keys(games).sort(by(games)); };
    me.strange = function (id) { return !!games[id] && newer(games[id]); };
    me.at = function (id) { return games[id] && !newer(games[id]) ? games[id] : null; };
    me.name = function (id) { return games[id] ? C.word(String(games[id].game.name)) : ''; };
    me.last = function () { var id = me.get('now'); return typeof id === 'string' && me.at(id) ? id : ''; };

    me.look = join;
    me.know = function (id) { if (games[id]) known[id] = games[id].at; };
    me.newer = function (id) { return !!games[id] && games[id].at > (known[id] || 0); };

    me.put = function (id, game, wishes, past, next, still) {
      join(); var old = games[id], at = old ? old.at : 0;
      if (old && still && !newer(old) && text([old.game, old.wishes]) === text([game, wishes])) { me.know(id); me.set('now', id); return 'ok'; }
      if (old && me.newer(id)) return 'newer';
      games[id] = { at: Math.max(Date.now(), at + 1), game: game, wishes: wishes }; delete gone[id]; me.know(id);
      me.list().slice(GAMES).forEach(function (k) { delete games[k]; });
      var did = write();
      if (did === 'ok') { me.set('now', id); if (me.set('steps', steps(id, past, next)) === 'full') forget('steps'); }
      return did;
    };
    /** The steps of all games, for the store. What is too long loses its oldest: first other games, then this one. */
    function steps(id, past, next) {
      var all = me.get('steps'), sum = 0, size = {}, mine;
      if (!is(all)) all = {};
      all[id] = mine = { at: games[id].at, past: pack(past, games[id].game), next: pack(next, games[id].game) };
      Object.keys(all).forEach(function (k) { if (!is(all[k]) || !games[k] && !(gone[k] && gone[k].was)) delete all[k]; else sum += size[k] = text(all[k]).length + k.length + 4; });
      Object.keys(all).filter(function (k) { return k !== id; }).sort(by(all)).reverse().forEach(function (k) { if (sum > LETTERS) { sum -= size[k]; delete all[k]; } });
      while (sum > LETTERS && mine.past.length + mine.next.length) sum -= text((mine.next.length > mine.past.length ? mine.next : mine.past).shift()).length + 1;
      return all;
    }
    me.steps = function (id) {
      var all = me.get('steps'), s = is(all) && is(all[id]) ? all[id] : null, t = me.at(id);
      return s && t && s.at === t.at ? { past: unpack(s.past, t.game), next: unpack(s.next, t.game) } : { past: [], next: [] };      // another time: it was changed without its steps
    };

    function dead() { return Object.keys(gone).filter(function (k) { return is(gone[k].was) && is(gone[k].was.game); }).sort(by(gone)); }
    me.lost = function () { var k = dead()[0]; return k ? { id: k, name: C.word(String(gone[k].was.game.name)) } : null; };
    me.drop = function (id) {
      join(); if (!games[id]) return;
      gone[id] = { at: Math.max.apply(null, [Date.now()].concat(Object.keys(gone).map(function (k) { return gone[k].at + 1; }))), was: games[id] }; delete games[id];
      dead().slice(LOST).forEach(function (k) { delete gone[k].was; });
      write();
    };
    me.back = function () {
      join(); var k = dead()[0]; if (!k) return '';
      games[k] = tidy(gone[k].was); delete gone[k]; me.know(k); write(); return k;
    };

    me.copied = function (name) {
      var m = /^(.*?)(?: (\d{1,3}))?$/.exec(name), taken = me.list().map(function (k) { return me.name(k).toLowerCase(); }), n = m[2] ? +m[2] + 1 : 2, base, out;
      do { base = m[1]; while (base && C.word(out = base + ' ' + n) !== out) base = base.slice(0, -1).replace(/ +$/, ''); n++; } while (taken.indexOf(out.toLowerCase()) >= 0);
      return out;
    };

    join(); Object.keys(games).forEach(me.know);
    return me;
  }

  Remi.shelf = shelf;
  if (node) module.exports = shelf;
})(typeof globalThis !== 'undefined' ? globalThis : this);
