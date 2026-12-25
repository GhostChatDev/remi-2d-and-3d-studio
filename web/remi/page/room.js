/* What can be done to a room: one sign, many foes, a fresh floor. Rooms are 24 lines of signs and are never changed in place.
   kind: the kind of game they belong to; without one it is the first. How long they are and what may stand in them: rules() in choices.js. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var choices = node ? require('./choices.js') : Remi.choices, all = choices.all, HIGH = all.room.high;
  var at = function (room, x, y) { return y < 0 || y >= HIGH || x < 0 || x >= room[0].length ? '#' : room[y][x]; };
  var inside = function (x, y, wide) { return x > 0 && y > 0 && x < (wide || all.room.wide) - 1 && y < HIGH - 1; };
  var count = function (room, sign) { return room.join('').split(sign).length - 1; };
  var holds = function (c) { return c === '#' || c === '-'; };

  /** One sign at one place. Start and light move; they are never drawn over by accident, only by each other's own sign.
      The big one moves too, for there is only one. Gives {room, why}: why says in a few words what did not work. */
  function put(room, x, y, sign, kind) {
    var of = choices.rules(kind), most = of.most, why = '', out = room.slice(), old;
    if (of.open && y === HIGH - 1) y--;                                    // both lines of the ground are one
    old = at(room, x, y);
    var set = function (i, j, c) { out[j] = out[j].slice(0, i) + c + out[j].slice(i + 1); };
    if (!inside(x, y, room[0].length)) return { room: room, why: 'edge' };
    if (old === sign || ((old === 'P' || old === 'G') && sign === '.')) return { room: room, why: old === sign ? '' : 'needed' };
    if (old === 'P' || old === 'G') return { room: room, why: 'needed' };
    if (!of.signs[sign] && all.room.hidden.indexOf(sign) < 0) why = 'edge';
    else if (sign === 'o' && count(room, 'o') >= most.o) why = 'coins';
    else if (most[sign] > 1 && count(room, sign) >= most[sign]) why = 'foes';
    if (why) return { room: room, why: why };
    if (most[sign] === 1) for (var j = 0; j < HIGH; j++) if (out[j].indexOf(sign) >= 0) set(out[j].indexOf(sign), j, '.');
    set(x, y, sign);
    if (of.open && y === HIGH - 2) set(x, HIGH - 1, '#^'.indexOf(sign) >= 0 ? '#' : '.');       // no block in the line of the ground: a gap
    if (!holds(sign) && 'lw'.indexOf(at(out, x, y + 1)) >= 0) set(x, y + 1, '.');       // a lamp without its beam is gone
    return { room: out, why: '' };
  }

  /** All cells between two, so that a fast finger leaves no holes. */
  function line(x0, y0, x1, y1) {
    var out = [], n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
    for (var i = 0; i <= n; i++) out.push([Math.round(x0 + (x1 - x0) * i / n), Math.round(y0 + (y1 - y0) * i / n)]);
    return out;
  }

  /** Places on the ground with air above them, spread over the room, far from the start. */
  function places(room, tall) {
    var out = [], start = null;
    room.forEach(function (l, y) { if (l.indexOf('P') >= 0) start = [l.indexOf('P'), y]; });
    for (var y = 3; y < HIGH - 1; y++) for (var x = 2; x < room[0].length - 2; x++) {
      if (at(room, x, y) !== '.' || !holds(at(room, x, y + 1))) continue;      // nearly every place falls out here
      var free = true;
      for (var k = 0; k < tall && free; k++) free = at(room, x, y - k) === '.' && '#^'.indexOf(at(room, x - 1, y - k)) < 0 && '#^'.indexOf(at(room, x + 1, y - k)) < 0;
      if (free && holds(at(room, x, y + 1)) && holds(at(room, x - 1, y + 1)) && holds(at(room, x + 1, y + 1)) && Math.abs(x - start[0]) + Math.abs(y - start[1]) > 9) out.push([x, y]);
    }
    return out;
  }

  /** n more of a sign, each as far from its like as there is room. Coins also hang in the air, as low as every jump reaches, once the ground is full. */
  function more(room, sign, n, kind) {
    var out = room, wide = room[0].length;
    for (var i = 0; i < n; i++) {
      var hall, like = [], best = null, far = -1, ground = places(out, 'fyr'.indexOf(sign) >= 0 ? sign === 'y' ? 7 : 3 : 1);
      out.forEach(function (l, y) { for (var x = 0; x < wide; x++) if (l[x] === sign) like.push([x, y]); });
      var look = function (p) {
        var d = like.reduce(function (m, q) { return Math.min(m, Math.abs(p[0] - q[0]) + 2 * Math.abs(p[1] - q[1])); }, wide - Math.abs(p[0] - wide / 2) / 2);
        if (d > far + 0.01 && d > 2) { far = d; best = p; }
      };
      if ('fyr'.indexOf(sign) >= 0 && (hall = out.reduce(function (m, l) { return Math.max(m, l.indexOf('B')); }, -1)) >= 0) {      // a new foe stands on his way, not in the hall of the big one, as long as there is room
        var before = ground.filter(function (p) { return p[0] < hall - 15; }); before.forEach(look); if (best) ground = [];
      }
      ground.forEach(look);
      if (!best && sign === 'o') ground.forEach(function (p) { for (var up = 1; up < 4 && at(out, p[0], p[1] - up) === '.'; up++) if (up > 1) look([p[0], p[1] - up]); });
      if (!best) break;
      var did = put(out, best[0], sign === 'y' ? best[1] - 6 : best[1], sign, kind).room;                  // that one flies
      if (did === out) break;                                                  // twelve foes are there: looking for more room is for nothing
      out = did;
    }
    return out;
  }

  function fewer(room, sign, n) {
    var out = room.slice();
    for (var i = 0; i < n; i++) for (var y = 0; y < HIGH; y++) if (out[y].lastIndexOf(sign) >= 0) { var x = out[y].lastIndexOf(sign); out[y] = out[y].slice(0, x) + '.' + out[y].slice(x + 1); break; }
    return out;
  }

  /** Floor, walls, a start and a light: a clean sheet. */
  function empty(kind) {
    var out = [], of = choices.rules(kind), wide = of.wide;
    for (var y = 0; y < HIGH; y++) out.push(y === 0 && !of.open || y >= HIGH - 2 ? '#'.repeat(wide) : '#' + '.'.repeat(wide - 2) + '#');
    out[21] = '#...P...a' + '.'.repeat(5) + 'G' + '.'.repeat(wide - 16) + '#';
    return out;
  }

  Remi.room = { put: put, line: line, more: more, fewer: fewer, empty: empty, count: count, at: at, inside: inside };
  if (node) module.exports = Remi.room;
})(typeof globalThis !== 'undefined' ? globalThis : this);
