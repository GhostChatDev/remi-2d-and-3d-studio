/* The way finder: can the hero come from the start to the light? It plays his real moving, step by step, with the rules of kit/action
   (act_hero_move.gd, act_body.gd) and the numbers of the sliders, and finds presses that lead there. What it finds is played again by the real game in
   tests/godot/test_remi.gd, so a yes is a yes. Foes are left out: they fight, they block nothing. Whoever touches the light has won, also in a jump.
     var found = Remi.way.find(room, numbers, body)     found.way: [[x, y, [[buttons, steps], ...]], ..., [x, y]], or null; found.seen: [[y, x0, x1], ...]
     found.start: 'ground', or why he cannot stand there: 'head', 'spikes', 'air'         found.foes: how many stand on this way
   One finder for all rooms: it never needs more than some tenths of a second, and find.steps() gives it in slices. */
(function (root) {
  'use strict';
  var L = 1, R = 2, DOWN = 8, JUMP = 16, DASH = 128, T = 24, LIGHT = [14, 52];             // the light: half its width, its height (game/room.gd, reached)
  var round = function (v) { return v < 0 ? -Math.round(-v) : Math.round(v); };
  var toward = function (from, to, by) { return Math.abs(to - from) <= by ? to : from + Math.sign(to - from) * by; };

  function World(room) {
    this.w = room[0].length; this.h = room.length;
    this.k = new Uint8Array(this.w * this.h);                 // 1 block, 2 plank, 3 spikes
    for (var y = 0; y < this.h; y++) for (var x = 0; x < this.w; x++) this.k[y * this.w + x] = { '#': 1, '-': 2, '^': 3 }[room[y][x]] || 0;
  }
  World.prototype.kind = function (x, y) { return y < 0 || y >= this.h ? 0 : x < 0 || x >= this.w ? 1 : this.k[y * this.w + x]; };
  World.prototype.solid = function (x, y, w, h) {
    var x0 = Math.floor(x / T), x1 = Math.floor((x + w - 1) / T), y1 = Math.floor((y + h - 1) / T);
    for (var j = Math.floor(y / T); j <= y1; j++) for (var i = x0; i <= x1; i++) if (this.kind(i, j) === 1) return true;
    return false;
  };
  World.prototype.floor = function (x, y, w, through) {
    if (this.solid(x, y, w, 1)) return true;
    if (through || y % T !== 0) return false;
    for (var i = Math.floor(x / T); i <= Math.floor((x + w - 1) / T); i++) if (this.kind(i, y / T) === 2) return true;
    return false;
  };
  World.prototype.spikes = function (x, y, w, h) {
    for (var j = Math.floor(y / T); j <= Math.floor((y + h - 1) / T); j++) for (var i = Math.floor(x / T); i <= Math.floor((x + w - 1) / T); i++) {
      if (this.kind(i, j) === 3 && i * T + 2 < x + w && i * T + T - 2 > x && j * T + T / 2 < y + h && j * T + T > y) return true;
    }
    return false;
  };

  /** The hero's legs. n: the numbers of the sliders, b: the body (choices.json). */
  function Legs(world, n, b) {
    this.world = world; this.n = n; this.b = b;
    this.g = 2 * n.jump_height / (n.rise_steps * (n.rise_steps + 1));
  }
  Legs.prototype.speedFor = function (height) {
    var h = Math.max(height - 0.5 * this.b.apex * this.b.apex * this.g * (1 / this.n.apex_part - 1), height * 0.5);
    return this.g * (Math.sqrt(1 + 8 * h / this.g) - 1) / 2;
  };
  Legs.prototype.stand = function (x, y) {
    this.x = x; this.y = y; this.vx = 0; this.vy = 0; this.rx = 0; this.ry = 0; this.st = 'stand'; this.t = 20; this.face = 1; this.ground = true;
    this.coyote = this.b.coyote; this.lock = 0; this.carry = false; this.dashes = this.b.air_dashes; this.rest = 0; this.dir = 1; this.len = 0; this.side = 0;
    this.go_ = 0; this.fresh = false; this.cut = false; this.before = 0; this.bj = 0; this.bd = 0; this.drop = 0; this.held = 0; this.sx = 0; this.wall = 0;
    return this;
  };
  Legs.prototype.go = function (st) { this.st = st; this.t = 0; };
  Legs.prototype.hits = function (dx, dy) { return this.world.solid(this.x - this.b.w / 2 + dx, this.y - this.b.h + dy, this.b.w, this.b.h); };
  Legs.prototype.below = function () { return this.world.floor(this.x - this.b.w / 2, this.y, this.b.w, this.drop > 0); };
  Legs.prototype.near = function (side, reach) {
    return this.world.solid(side > 0 ? this.x + this.b.w / 2 : this.x - this.b.w / 2 - reach, this.y - this.b.h, reach, this.b.h);
  };
  /* The game keeps speeds and what is left of a step in 32 bits (Vector2). Without the same rounding a jump that just reaches a ledge here misses it there. */
  var f32 = Math.fround;
  Legs.prototype.move = function () {
    var i, d, k, s;
    this.vx = f32(this.vx); this.vy = f32(this.vy);
    this.wall = 0; this.rx = f32(this.rx + this.vx); this.ry = f32(this.ry + this.vy);
    var nx = round(this.rx), ny = round(this.ry);
    this.rx = f32(this.rx - nx); this.ry = f32(this.ry - ny);
    d = Math.sign(nx);
    for (i = 0; i < Math.abs(nx); i++) {
      if (this.hits(d, 0)) {
        var lift = 0;
        if (!this.ground && this.vy >= 0) for (k = 1; k <= this.b.corner; k++) if (!this.hits(d, -k)) { lift = k; break; }
        if (!lift) { this.wall = d; this.rx = 0; this.vx = 0; break; }
        this.y -= lift;
      }
      this.x += d;
    }
    d = Math.sign(ny);
    for (i = 0; i < Math.abs(ny); i++) {
      if (d > 0 && this.below()) { this.ry = 0; this.vy = 0; break; }
      if (d < 0 && this.hits(0, -1)) {
        var slip = 0;
        for (k = 1; k <= this.b.corner && !slip; k++) for (s = 1; s >= -1; s -= 2) if (!this.hits(k * s, -1) && !this.hits(k * s, 0)) { slip = k * s; break; }
        if (!slip) { this.ry = 0; this.vy = 0; break; }
        this.x += slip;
      }
      this.y += d;
    }
    this.ground = this.vy >= 0 && this.below();
  };
  Legs.prototype.speed = function (from, wanted, up, down, top) {
    var n = wanted !== 0 && (from === 0 || Math.sign(from) === Math.sign(wanted)) ? up : wanted !== 0 ? Math.min(up, down) : down;
    var v = toward(from, wanted, top / Math.max(n, 1));
    return Math.abs(v) < 0.001 ? 0 : v;
  };
  Legs.prototype.jump = function (height) {
    this.bj = 0; this.go('air'); this.vy = -this.speedFor(height); this.ground = false; this.ry = 0; this.coyote = 0; this.lock = 0; this.fresh = true; this.cut = true;
  };
  Legs.prototype.kickSide = function () {
    if (this.st === 'dash') return 0;
    if (this.st === 'wall') return this.side;
    var a = this.sx || this.face;
    return this.near(a, this.b.wall_reach) ? a : this.near(-a, this.b.wall_reach) ? -a : 0;
  };
  Legs.prototype.tryJump = function () {
    if (this.bj <= 0) return;
    var side;
    if (this.ground && this.held & DOWN && !this.world.solid(this.x - this.b.w / 2, this.y, this.b.w, 1)) {
      this.bj = 0; this.drop = 4; this.go('air'); this.vy = 1; this.coyote = 0; this.ground = false;
    } else if (this.ground || this.coyote > 0) {
      this.carry = this.st === 'dash'; this.jump(this.n.jump_height);
    } else if ((side = this.kickSide()) !== 0) {
      this.carry = (this.held & DASH) !== 0; this.jump(this.n.kick_height); this.lock = this.b.kick_lock; this.face = -side;
      this.vx = -side * (this.carry ? this.n.dash_speed : this.n.kick_speed);
    }
  };
  Legs.prototype.tryDash = function () {
    if (this.bd <= 0 || this.st === 'dash' || this.rest > 0) return;
    var air = !this.ground;
    if (air && this.dashes <= 0) return;
    this.bd = 0;
    if (air) this.dashes--;
    if (this.st === 'wall') this.face = -this.side; else if (this.sx) this.face = this.sx;
    this.dir = this.face; this.len = air ? this.b.air_dash_steps : this.b.dash_steps; this.carry = false; this.go('dash');
  };
  Legs.prototype.fall = function () {
    if (this.cut && this.vy < 0 && !(this.held & JUMP)) { this.vy *= this.b.jump_cut; this.cut = false; }
    if (!this.fresh) {
      var floats = this.n.apex_part < 1 && this.held & JUMP && Math.abs(this.vy) <= this.g * this.b.apex;
      this.vy = Math.min(this.vy + this.g * (floats ? this.n.apex_part : this.vy >= 0 ? this.n.fall_ratio : 1), this.b.fall_max);
    }
    this.fresh = false;
  };
  /** One step with these buttons held. */
  Legs.prototype.step = function (held) {
    this.bj = Math.max(this.bj - 1, 0); this.bd = Math.max(this.bd - 1, 0);
    var pressed = held & ~this.before;
    this.before = this.held = held; this.sx = (held & R ? 1 : 0) - (held & L ? 1 : 0);
    if (pressed & JUMP) this.bj = this.b.buffer + 1;
    if (pressed & DASH) this.bd = this.b.buffer + 1;
    this.t++; this.drop = Math.max(this.drop - 1, 0); this.rest = Math.max(this.rest - 1, 0); this.go_ = Math.max(this.go_ - 1, 0);
    if (this.ground || this.st === 'wall') this.dashes = this.b.air_dashes;
    if (this.ground) { this.tryDash(); this.tryJump(); } else { this.tryJump(); this.tryDash(); }
    if (!this.ground) this.coyote = Math.max(this.coyote - 1, 0);
    this[this.st + '_']();
    if (this.ground) this.coyote = this.b.coyote;
  };
  Legs.prototype.stand_ = function () {
    if (this.sx) this.face = this.sx;
    this.vx = this.speed(this.vx, this.sx && !this.near(this.sx, 1) ? this.sx * this.n.run_speed : 0, this.b.run_steps, this.b.stop_steps, this.n.run_speed);
    this.vy = 0; this.move();
    if (!this.ground) this.go('air');
  };
  Legs.prototype.air_ = function () {
    if (this.sx && this.lock <= 0) this.face = this.sx;
    if (this.lock > 0) this.lock--;
    else { var top = this.carry ? this.n.dash_speed : this.n.run_speed; this.vx = this.speed(this.vx, this.sx * top, this.b.air_steps, this.b.air_stop, top); }
    this.fall(); this.move();
    if (this.ground) { this.carry = false; this.lock = 0; this.go('stand'); }
    else if (this.vy > 0 && this.sx && this.lock <= 0 && this.near(this.sx, 1)) { this.side = this.sx; this.carry = false; this.vx = 0; this.go('wall'); }
  };
  Legs.prototype.wall_ = function () {
    this.face = this.side; this.go_ = this.sx === this.side ? 5 : this.go_;
    this.vx = 0; this.vy = Math.min(this.vy + this.g, this.b.wall_slide); this.move();
    if (this.ground) { this.carry = false; this.lock = 0; this.go('stand'); } else if (this.go_ <= 0 || !this.near(this.side, 1)) this.go('air');
  };
  Legs.prototype.dash_ = function () {
    this.vx = this.dir * this.n.dash_speed; this.vy = 0; this.move();
    if (this.t < this.len - 1 && this.wall === 0) return;
    this.rest = this.b.dash_rest; this.vx = this.sx === this.dir ? this.dir * this.n.run_speed : 0;
    this.go(this.ground ? 'stand' : 'air');
  };
  Legs.prototype.pricked = function () { return this.world.spikes(this.x - this.b.w / 2 + 2, this.y - this.b.h + 2, this.b.w - 4, this.b.h - 4); };

  // --- the search -----------------------------------------------------------------------------------------------------------------------
  /** What a pair of hands does on one flight: a function of the step and the legs. All of them end on the feet or not at all. */
  function hands() {
    var out = [];
    [1, -1].forEach(function (d) {
      var bit = d > 0 ? R : L;
      [999, 30, 20, 12, 6].forEach(function (until) { out.push(function (i) { return (i < until ? bit : 0) | (i < 40 ? JUMP : 0); }); });
      [8, 14, 20].forEach(function (from) { out.push(function (i) { return (i >= from ? bit : 0) | (i < 40 ? JUMP : 0); }); });
      out.push(function (i) { return bit | (i < 6 ? JUMP : 0); });                                                  // a hop
      out.push(function (i) { return bit; });                                                                       // over the edge
      out.push(function (i) { return i < 8 ? bit : 0; });
      [12, 19, 27].forEach(function (when) { out.push(function (i) { return bit | (i < 40 ? JUMP : 0) | (i === when ? DASH : 0); }); });
      out.push(function (i, legs) { return bit | (!legs.ground && legs.st === 'air' && i > 3 && legs.dashes && i % 2 ? DASH : 0); });         // over the edge and dash
      out.push(function (i) { return bit | (i < 2 ? DASH : 0) | (i > 5 && i < 45 ? JUMP : 0); });                     // dash, and jump out of it
      out.push(function (i, legs) {                                                                                 // up a wall, kick by kick
        if (legs.st === 'wall') return bit | (legs.before & JUMP ? 0 : JUMP);
        return bit | (i < 40 || legs.vy < 0 ? legs.lock > 0 || legs.vy < 0 || i < 2 ? JUMP : 0 : 0);
      });
      out.push(function (i, legs) {                                                                                 // from wall to wall
        var to = legs.kicked ? -legs.kicked : d;
        if (legs.st === 'wall') { if (legs.before & JUMP) return to > 0 ? R : L; legs.kicked = legs.side; return JUMP | (legs.side > 0 ? L : R); }
        return (to > 0 ? R : L) | (legs.vy < 0 || i < 2 ? JUMP : 0);
      });
    });
    out.push(function (i) { return i < 2 ? DOWN | JUMP : 0; });                                                      // through a plank
    return out;
  }

  /** The hand that presses what is written down, then lets go: [[buttons, steps], ...]. */
  function played(keys) {
    var ends = [], n = 0; keys.forEach(function (k) { ends.push(n += k[1]); });
    return function (i) { for (var k = 0; k < ends.length; k++) if (i < ends[k]) return keys[k][0]; return 0; };
  }

  /** All floors: runs of px on which he can stand and walk without a jump. */
  function floors(world, b) {
    var out = [];
    for (var row = 1; row < world.h; row++) {
      var y = row * T, run = null;
      for (var x = b.w / 2; x <= world.w * T - b.w / 2 + 1; x++) {
        var ok = x <= world.w * T - b.w / 2 && !world.solid(x - b.w / 2, y - b.h, b.w, b.h) && world.floor(x - b.w / 2, y, b.w, false) && !world.spikes(x - b.w / 2, y - b.h, b.w, b.h);
        if (ok && !run) { run = { y: y, x0: x, x1: x, id: out.length }; out.push(run); }
        if (ok) run.x1 = x; else run = null;
      }
    }
    return out;
  }

  /** Gives {done, way, seen} in slices: call next() until done. */
  function search(room, n, b) {
    var world = new World(room), legs = new Legs(world, n, b), all = floors(world, b), moves = hands(), at = {}, open = [], start = null, light = null;
    room.forEach(function (line, y) {
      if (line.indexOf('P') >= 0) start = [line.indexOf('P') * T + T / 2, y * T + T];
      if (line.indexOf('G') >= 0) light = [line.indexOf('G') * T + T / 2, y * T + T];
    });
    var on = function (x, y) { for (var i = 0; i < all.length; i++) if (all[i].y === y && x >= all[i].x0 && x <= all[i].x1) return all[i]; return null; };
    var lit = function (x, y) { return Math.abs(x - light[0]) < b.w / 2 + LIGHT[0] && y > light[1] - LIGHT[1] && y - b.h < light[1]; };
    var win = function (f) { return lit(Math.max(f.x0 + 4, Math.min(light[0], f.x1 - 4)), f.y); };
    var stuck = world.solid(start[0] - b.w / 2, start[1] - b.h, b.w, b.h) ? 'head' : '';
    legs.stand(start[0], start[1]); legs.ground = false; legs.st = 'air';
    for (var i = 0; i < 400 && !stuck && !legs.ground; i++) { legs.step(0); if (legs.pricked()) stuck = 'spikes'; }
    var first = !stuck && legs.ground ? on(legs.x, legs.y) : null, won = null, last = null, stood = first ? [legs.x, legs.y] : null;
    if (first) { at[first.id] = { from: null, x: legs.x }; open.push(first); if (win(first)) won = first; }

    function fly(f, x, hand) {
      legs.stand(x, f.y); legs.kicked = 0;
      var keys = [], left = false;
      for (var i = 0; i < 420; i++) {
        var bits = hand(i, legs);
        if (keys.length && keys[keys.length - 1][0] === bits) keys[keys.length - 1][1]++; else keys.push([bits, 1]);
        legs.step(bits);
        if (legs.pricked() || legs.y > world.h * T + 80 || keys.length > 38) return null;
        if (lit(legs.x, legs.y)) return { keys: keys, x: legs.x, y: legs.y, lit: true };
        left = left || !legs.ground;
        if (legs.ground && left && legs.st === 'stand') {
          for (var k = 0; k < 12 && legs.vx !== 0; k++) { legs.step(0); if (legs.pricked()) return null; }
          return legs.ground ? { keys: keys, x: legs.x, y: legs.y } : null;
        }
        if (legs.ground && i > 60) return null;
      }
      return null;
    }

    /** Nobody stands to the pixel: a flight counts only if the same presses also end there from one to the left and one to the right. `to`: a floor, or the light. */
    function same(f, x, keys, to) { var end = fly(f, x, played(keys)); return !!end && (to === LIGHT ? !!end.lit : !end.lit && on(end.x, end.y) === to); }

    function* work() {
      while (open.length && !won) {
        var f = open.shift(), xs = [], x;
        var off = Math.min(4, Math.floor((f.x1 - f.x0) / 2));                        // not from the last hair of an edge: whoever goes there may fall
        for (x = f.x0 + off; x <= f.x1 - off; x += 12) xs.push(x);
        xs.push(f.x1 - off);
        for (var m = 0; m < moves.length && !won; m++) {
          for (var i = 0; i < xs.length && !won; i++) {
            var end = fly(f, xs[i], moves[m]), to = end && !end.lit && on(end.x, end.y);
            if (end && end.lit && same(f, xs[i] - 1, end.keys, LIGHT) && same(f, xs[i] + 1, end.keys, LIGHT)) { won = f; last = [xs[i], f.y, end.keys]; }
            if (to && !at[to.id] && same(f, xs[i] - 1, end.keys, to) && same(f, xs[i] + 1, end.keys, to)) {
              at[to.id] = { from: f, x: end.x, off: xs[i], keys: end.keys }; open.push(to);
              if (win(to)) won = to;
            }
          }
          yield false;
        }
      }
      return true;
    }
    /** Foes that stand where he runs, takes off or comes down. */
    function past(path) {
      var n = 0;
      room.forEach(function (line, row) { for (var i = 0; i < line.length; i++) {
        if ('fyr'.indexOf(line[i]) < 0) continue;
        var x = i * T + T / 2, y = (row + 1) * T; while (y < world.h * T && !world.floor(x - b.w / 2, y, b.w, false)) y += T;
        n += +path.some(function (p, k) { var q = path[k - 1]; return q && (y === p[1] || y === q[1]) && x > Math.min(p[0], q[0]) - T && x < Math.max(p[0], q[0]) + T; });
      } });
      return n;
    }
    var run = work(), out = { done: !first, way: null, seen: null, start: first ? 'ground' : stuck || 'air', foes: 0 };
    out.next = function () {
      if (!out.done) out.done = !!run.next().done;
      if (out.done && !out.seen) {
        out.seen = all.filter(function (f) { return at[f.id]; }).map(function (f) { return [f.y / T - 1, Math.floor(f.x0 / T), Math.floor(f.x1 / T)]; });
        if (won) {
          var rim = Math.min(4, Math.floor((won.x1 - won.x0) / 2)), path = [];
          out.way = last ? [last, light] : [[Math.min(Math.max(light[0], won.x0 + rim), won.x1 - rim), won.y]];
          path = out.way.map(function (l) { return [l[0], l[1]]; });
          for (var f = won; at[f.id].from; f = at[f.id].from) { out.way.unshift([at[f.id].off, at[f.id].from.y, at[f.id].keys]); path.unshift([at[f.id].off, at[f.id].from.y], [at[f.id].x, f.y]); }
          out.foes = past([stood].concat(path));
        }
      }
      return out.done;
    };
    if (out.done) out.next();
    return out;
  }

  function find(room, n, b) { var s = search(room, n, b); while (!s.next()); return s; }

  /** Why nobody can stand at the start, in his words. */
  var WHY = { head: 'A block is too close above his head. Give him room at the start.', spikes: 'He starts on spikes. Ouch! Take them away.', air: "There is no ground under the start, he falls. Give him some." };
  var api = { WHY: WHY, find: find, search: search, Legs: Legs, World: World };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  (root.Remi = root.Remi || {}).way = api;
})(typeof globalThis !== 'undefined' ? globalThis : this);
