/* Own moves as numbers: {clip: [{at, pose, ease, hold}, ...]} of remi.json. Everything here takes a list of key poses and gives back a new one;
   choices.js cleans it, godot/moves.gd paints it. No page needed: tests/moves.test.js runs it in node.
     Remi.moves.keys(game, 'run')              the own ones, or the tested ones
     Remi.moves.pull(pose, 'hand_n', to, joints)   the pose after somebody pulled at a joint. to: [x, y] in px from the feet, joints: what the game answered */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports;
  var all = node ? require('./choices.js').all : Remi.all;
  var copy = function (v) { return JSON.parse(JSON.stringify(v)); }, about = function (clip) { return Remi.choices.table()[clip]; };
  var round = function (v) { return Math.round(v * 1000) / 1000; };
  var hold = function (v, low, high) { return Math.min(Math.max(v, low), high); };
  var low = function (clip) { return about(clip).loop ? 0 : -1; };

  /** What one can take hold of: name, its joint in the answer of the game, and what it is called. */
  var HOLDS = [['neck', 'neck', 'Chest'], ['hip', 'hip', 'Hips'], ['head', 'head', 'Head'], ['foot_f', 'shin_f', 'Far foot'], ['foot_n', 'shin_n', 'Near foot'], ['hand_f', 'lower_f', 'Far hand'], ['hand_n', 'lower_n', 'Near hand'], ['blade', 'tip', 'Point of the blade']];
  var place = function (joints, name) { var h = HOLDS.filter(function (x) { return x[0] === name; })[0], j = joints[h[1]]; return Array.isArray(j[0]) ? j[1] : j; };
  var angle = function (from, to) { return Math.atan2(to[1] - from[1], to[0] - from[0]) * 180 / Math.PI; };
  var turn = function (a) { return a - 360 * Math.round(a / 360); };

  function keys(game, clip) { return copy(game.moves[clip] || about(clip).keys); }
  var own = function (game, clip) { return !!game.moves[clip]; };

  /** The pose after a joint was pulled to a place. Only the channels of that joint change; the rest of the body answers in the game. */
  function pull(pose, name, to, joints) {
    var out = copy(pose), from = place(joints, name), spin = -(pose.spin || 0) * Math.PI / 180, dx = to[0] - from[0], dy = to[1] - from[1];
    var x = dx * Math.cos(spin) - dy * Math.sin(spin), y = dx * Math.sin(spin) + dy * Math.cos(spin);
    if (name === 'hand_n' || name === 'hand_f') {
      var v = [out[name][0] + x / joints.arm, out[name][1] + y / joints.arm], far = Math.hypot(v[0], v[1]);
      if (name === 'hand_f' && out.grip) out.grip = 0;                                 // the far hand lets go of the blade when somebody pulls at it
      out[name] = far > 0.985 ? [v[0] / far * 0.985, v[1] / far * 0.985] : v;
    } else if (name === 'foot_n' || name === 'foot_f') {
      var up = out[name][1] + y / joints.leg;
      out[name] = [out[name][0] + x / joints.leg, up > -0.045 && !(out.air > 0.5) ? 0 : up, out[name][2]];   // near the floor it stands
    } else if (name === 'hip') out.hip = [out.hip[0] + x / joints.leg, out.hip[1] + y / joints.leg];
    else if (name === 'neck') out.lean += turn(angle(joints.hip, to) - angle(joints.hip, from));
    else if (name === 'head') out.neck += turn(angle(joints.neck, to) - angle(joints.neck, from));
    else if (name === 'blade') out.blade += turn(angle(place(joints, 'hand_n'), to) - angle(place(joints, 'hand_n'), from));
    return tidy(out);
  }

  /** Every number inside its limits. */
  function tidy(pose) {
    Object.keys(pose).forEach(function (name) {
      var of = all.pose[name], one = !Array.isArray(pose[name]), v = (one ? [pose[name]] : pose[name]).map(function (n, i) { return round(hold(n, of[i][0], of[i][1])); });
      pose[name] = one ? v[0] : v;
    });
    return pose;
  }

  /** Which channels are different: only those are written into a key, so that a key that named little goes on naming little. */
  function changes(before, after) {
    var out = {};
    Object.keys(after).forEach(function (n) { if (JSON.stringify(before[n]) !== JSON.stringify(after[n])) out[n] = after[n]; });
    return out;
  }

  var which = function (list, at) { for (var i = 0; i < list.length; i++) if (Math.abs(list[i].at - at) < 0.05) return i; return -1; };
  /** The key nearest to a step. */
  var near = function (list, at) { var best = 0; list.forEach(function (k, i) { if (Math.abs(k.at - at) < Math.abs(list[best].at - at)) best = i; }); return best; };

  /** Where one lands who goes to a step: on the pose beside it, if there is one. A pose may lie between two steps; one gets away from it both ways. */
  function step(list, clip, at, to) {
    var k = list[near(list, to)].at;
    return Math.abs(k - to) < 0.55 && Math.abs(k - at) > 0.05 ? k : hold(to, low(clip), about(clip).steps - 1);
  }

  /** Parts of a pose into the key at a step; where there is none, a whole new one. */
  function put(list, clip, at, parts, whole) {
    var out = copy(list), i = which(out, at);
    if (i >= 0) { Object.keys(parts).forEach(function (n) { out[i].pose[n] = parts[n]; }); return out; }
    if (out.length >= all.keys) return null;
    out.push({ at: at, pose: Object.assign({}, whole, parts), ease: about(clip).loop ? 'flow' : 'both', hold: 0 });
    return out.sort(function (a, b) { return a.at - b.at; });
  }
  function take(list, i) { var out = copy(list); if (out.length > 1) out.splice(i, 1); return out; }
  /** A key earlier or later, never onto or over another one. */
  function shift(list, clip, i, by) {
    var out = copy(list), first = i ? out[i - 1].at + 1 : low(clip), last = i + 1 < out.length ? out[i + 1].at - 1 : about(clip).steps - 1, to = hold(Math.round(out[i].at + by), Math.ceil(first), Math.floor(last));
    if (first > last || Math.abs(to - out[i].at) < 0.05) return null;
    out[i].at = to; return out;
  }
  function ease(list, i, how) { var out = copy(list); out[i].ease = how; return out; }

  /** The whole move with more or less in it: every key goes away from the middle of all, or towards it. The first and the last pose of a move stay, for
      there another move takes over; a loop has no such ends. A foot on the ground stays on the ground. */
  function grow(list, clip, by) {
    var out = copy(list), loop = about(clip).loop, CH = ['hip', 'lean', 'curl', 'twist', 'neck', 'look', 'hand_n', 'hand_f', 'foot_n', 'foot_f', 'stretch', 'blade'];
    CH.forEach(function (name) {
      var sum = [], n = 0;
      out.forEach(function (k) { if (k.pose[name] !== undefined) { var v = [].concat(k.pose[name]); v.forEach(function (x, i) { sum[i] = (sum[i] || 0) + x; }); n++; } });
      if (!n) return;
      var mid = sum.map(function (s) { return s / n; });
      if (name === 'blade' && Math.max.apply(null, out.map(function (k) { return Math.abs((k.pose.blade === undefined ? mid[0] : k.pose.blade) - mid[0]); })) > 170) return;   // it goes all the way round: more of that would end elsewhere
      out.forEach(function (k, i) {
        if (k.pose[name] === undefined || (!loop && (i === 0 || i === out.length - 1))) return;
        var v = [].concat(k.pose[name]).map(function (x, c) {
          if (name.slice(0, 4) === 'foot' && (c === 1 ? x === 0 : c === 2 && k.pose[name][1] === 0)) return x;
          return mid[c] + (x - mid[c]) * by;
        });
        k.pose[name] = v.length > 1 ? v : v[0];
      });
    });
    out.forEach(function (k) { tidy(k.pose); });
    return out;
  }
  /** One channel of every key, by so much: the whole move leans forward. */
  function all_(list, name, by) { var out = copy(list); out.forEach(function (k) { if (typeof k.pose[name] === 'number') { k.pose[name] += by; tidy(k.pose); } }); return out; }

  /** Which picture is there at a step, of the steps at which each begins. A loop shows its last one until the first. */
  function shown(begins, at) { var i = 0; while (i < begins.length - 1 && at >= begins[i + 1] - 0.0001) i++; return i; }

  Remi.moves = { HOLDS: HOLDS, keys: keys, own: own, about: about, low: low, pull: pull, place: place, tidy: tidy, changes: changes, which: which, near: near, step: step, put: put, take: take, shift: shift, ease: ease, grow: grow, all: all_, shown: shown };
  if (node) module.exports = Remi.moves;
})(typeof globalThis !== 'undefined' ? globalThis : this);
