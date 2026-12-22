class_name BlaBot
extends RefCounted
## Plays Emberline with the buttons alone. think() reads the world and answers with the buttons to hold (bits of ActInput).
## On the way it tries out jumps in its head with the hero's own numbers and takes the one that lands nearest to the next point of the route.

## Points on the way, in cells (a foot stands in that cell). A third part tells how: "climb" kicks up between walls to that row,
## "air" goes up in rising air, "A" and "B" strike a flower until that bridge is lit, "fall" steps off, "break" slams down.
const ROUTE: Dictionary = {
	"foundry": [[13, 18], [30, 18], [34, 18], [42, 18], [46, 18], [66, 18], [92, 18], [102, 18], [105, 8, "climb"], [119, 8], [124, 8], [133, 8], [143, 8], [147, 8], [164, 8], [183, 8], [190, 19], [213, 19], [262, 19], [269, 18], [282, 16], [299, 16], [312, 16], [328, 16], [336, 16]],
	"spires": [[22, 23], [30, 23], [35, 23], [43, 13, "air"], [56, 13], [62, 15], [68, 13], [74, 11], [80, 14], [94, 14], [100, 15], [109, 15], [118, 14], [127, 14], [134, 14], [147, 14], [160, 14], [177, 14], [186, 9, "air"], [191, 7], [199, 7], [210, 7], [218, 11], [231, 13], [239, 13], [247, 12], [257, 7, "air"], [264, 19], [277, 19], [285, 19], [293, 19], [301, 19], [307, 19], [317, 19], [329, 19], [333, 19], [341, 19]],
	"garden": [[23, 19], [28, 19], [29, 18], [29, 18, "B"], [35, 19], [38, 19], [56, 19], [56, 19, "A"], [59, 17], [60, 15, "B"], [63, 16], [64, 14, "A"], [67, 15], [68, 13, "B"], [71, 14], [75, 12], [88, 12], [91, 15], [97, 15], [99, 13], [107, 13], [109, 17], [115, 17], [119, 15], [136, 15], [150, 15], [151, 15, "B"], [157, 15], [159, 15, "A"], [165, 15], [167, 15, "B"], [173, 15], [190, 15], [194, 15], [194, 15, "A"], [200, 15], [201, 15, "B"], [205, 14], [206, 14, "A"], [211, 13], [216, 12], [217, 12], [225, 11, "B"], [229, 12], [231, 12, "A"], [235, 11], [240, 11], [257, 11], [262, 19], [266, 19, "A"], [265, 16], [269, 14], [271, 14, "B"], [275, 13], [279, 12], [283, 12], [287, 13], [293, 13], [306, 13], [322, 13], [331, 13], [340, 13]],
	"dusk": [[20, 21], [29, 12, "air"], [38, 12], [72, 12], [73, 12, "A"], [77, 12], [79, 12, "B"], [83, 11], [84, 11, "A"], [89, 10], [94, 10], [107, 12], [116, 12], [125, 12], [138, 12], [150, 12], [158, 12], [166, 6, "air"], [171, 6], [174, 6], [181, 6], [188, 6], [194, 15], [201, 15], [218, 15]],
}

var game: BlaGame
var at: int = 0                      # next point of the route
var plan: Dictionary = {}            # the jump that runs
var plan_t: int = 0
var tapped: int = 0                  # buttons that must be let go first
var last_point_step: int = 0
var steps: int = 0
var falls: Array[String] = []        # where it lost a life
var hurts: Dictionary = {}           # what hurt it, how often
var log_on: bool = false
var _lost: int = 0
var _calm: int = 0                   # steps without a fight
var _posts: Vector2 = Vector2.ZERO
var _low: int = 0


func _init(g: BlaGame) -> void:
	game = g


func start(stage: BlaStage) -> void:
	at = 0
	plan = {}
	last_point_step = steps
	stage.hero.was_hurt.connect(func(d: int) -> void:
		var h := stage.hero
		var why := "(%d,%d)" % [h.position.x / 16, h.position.y / 16]
		if is_instance_valid(stage.boss):
			why = str(stage.boss.pattern_name) if "pattern_name" in stage.boss else str(stage.boss.pattern.get("type", ""))
		hurts[why] = hurts.get(why, 0) + d
		plan = {})
	stage.fell.connect(func() -> void: falls.append("%s (%d,%d) %s" % [stage.id, stage.hero.position.x / 16, stage.hero.position.y / 16, stage.boss.pattern.get("type", "") if is_instance_valid(stage.boss) else ""]))


func think() -> int:
	steps += 1
	var s := game.stage
	if game.mode != BlaGame.Mode.PLAY:           # menus and talks: press, let go
		return ActInput.JUMP if steps % 8 < 3 and game.steps > 12 else 0
	if s == null or game.wipe > 0 or s.hero.st == "dead":
		plan = {}
		return 0
	var h := s.hero
	if s.post != _posts:
		_posts = s.post
	var bits := 0
	var foe := _enemy(s)
	if foe != null and (not _planned() or h.on_floor):
		plan = {}
		_calm = 0
		last_point_step = maxi(last_point_step, steps - 200)
		bits = _duel(s, foe as BlaBoss) if foe is BlaBoss else _fight(s, foe)
	else:
		_calm += 1
		bits = _travel(s)
	return _edges(bits)


## A button that must be pressed anew is held two steps and let go for two, as the quickest finger does.
func _edges(bits: int) -> int:
	for b: int in [ActInput.JUMP, ActInput.ATTACK, ActInput.DASH, ActInput.SPECIAL, ActInput.SHOOT]:
		if bits & b and _want_new & b and (tapped | _before) & b and not (tapped & b and not _before & b):
			bits &= ~b
	_want_new = 0
	_before = tapped
	tapped = bits
	return bits


var _want_new: int = 0
var _tired: int = 0                  # steps until it thinks again when no jump was good
var _before: int = 0


func _new(b: int) -> int:
	_want_new |= b
	return b


func _way(d: float) -> int:
	return ActInput.RIGHT if d > 0.0 else (ActInput.LEFT if d < 0.0 else 0)


func _planned() -> bool:
	return not plan.is_empty()


# --- the way ---------------------------------------------------------------------------------------------------

static func spot(p: Array) -> Vector2:
	return Vector2(p[0] * 16 + 8, p[1] * 16 + 16)


func _next(route: Array) -> void:
	at = mini(at + 1, route.size() - 1)
	last_point_step = steps
	plan = {}
	if log_on and OS.get_environment("TR") == "":
		print("  point ", at, " ", route[at], " step ", steps)


func _travel(s: BlaStage) -> int:
	var h := s.hero
	var route: Array = ROUTE[s.id]
	# after a fall it stands further back
	if h.on_floor and steps - last_point_step > 480 or (at > 0 and h.position.x < spot(route[at - 1]).x - 200):
		var best := 0
		for i in route.size():
			if spot(route[i]).x <= h.position.x + 40 and (i <= at):
				best = i
		if best != at or steps - last_point_step > 480:
			at = maxi(best - (1 if steps - last_point_step > 480 else 0), 0)
			plan = {}
			last_point_step = steps
			if log_on:
				print("  back to point ", at, " from ", h.position / 16)
	var p: Array = route[at]
	var goal := spot(p)
	var how: String = p[2] if p.size() > 2 else ""
	var off := goal - h.position
	if how in ["A", "B"]:
		if s.bridge == how:
			_next(route)
			return 0
		return _flower(s, goal)
	if absf(off.x) < 9.0 and absf(off.y) < 12.0 and (h.on_floor or how != ""):
		_next(route)
		return 0
	if h.on_floor and at + 1 < route.size() and off.x < 0.0 and off.y < -40.0 and (route[at + 1] as Array).size() == 2:
		_next(route)                              # fell down past it
		return 0
	if how == "climb":
		if h.position.y <= goal.y + 2.0:
			return _way(off.x) | (ActInput.JUMP if not h.on_floor else 0)
		return _climb(h)
	if how == "air":
		return _rise(s, goal)
	if _planned():
		return _follow(h, goal)
	if not h.on_floor:
		return _way(off.x if absf(off.x) > 4.0 else 0.0)
	if h.st not in ["stand", "crouch", "attack"]:
		return 0
	var b := h.box()
	if absf(off.x) < 24.0 and off.y > 20.0 and not ActWorld.solid(Rect2i(b.position.x, b.end.y, b.size.x, 1)):
		return ActInput.DOWN | (_new(ActInput.JUMP) if h.st == "crouch" else 0)       # through the plank
	var press := _press_ahead(s, signf(off.x))
	if press != 0:
		return 0 if press == 1 else (_way(off.x) | (_new(ActInput.DASH) if h.st == "stand" else ActInput.DASH))
	if _walkable(h, off):
		var fast: bool = absf(off.x) > 90.0 and s.id != "x"
		return _way(off.x) | (ActInput.DASH if fast and steps % 34 < 22 else 0)
	if _tired > 0:
		_tired -= 1
		return 0
	_choose(s, goal)
	if not _planned():
		_tired = 12
	return _follow(h, goal) if _planned() else 0


## 0 nothing, 1 wait, 2 now through
func _press_ahead(s: BlaStage, dir: float) -> int:
	for n in s.get_children():
		if n is BlaThings.Press:
			var p := n as BlaThings.Press
			var d := (p.position.x + 16.0 - s.hero.position.x) * dir
			if p.position.y > s.hero.position.y or d < -20.0 or d > 62.0:
				continue
			if absf(d) < 24.0:
				return 2
			if (p.state == "wait" and p.t < 30) or (p.state == "rise" and p.position.y < s.hero.position.y - 60.0):
				return 2
			return 1 if d < 46.0 else 0
	return 0


## Is there floor all the way to the point on this height (steps down are fine when the point is lower)?
func _walkable(h: BlaHero, off: Vector2) -> bool:
	if off.y < -12.0:
		return false
	var b := h.box()
	var dir := signi(int(off.x))
	var y := b.end.y
	for i in range(0, int(absf(off.x)) + 1, 6):
		var x := b.position.x + dir * i
		if ActWorld.solid(Rect2i(x, y - b.size.y, b.size.x, b.size.y - 1)):
			return false
		if ActWorld.spikes(Rect2i(x, y - 10, b.size.x, 10)):
			return false
		if not _floor_at(x, y, b.size.x):
			var down := 0
			while down < 200 and not _floor_at(x, y + down, b.size.x):
				down += 4
				if ActWorld.spikes(Rect2i(x, y + down, b.size.x, 4)):
					return false
			if down >= 200 or y + down > b.end.y + off.y + 8:
				return false
			y += down
	return true


func _floor_at(x: int, y: int, wide: int) -> bool:
	return ActWorld.solid(Rect2i(x, y, wide, 1)) or ActWorld.one_way(y, x, x + wide)


func _choose(s: BlaStage, goal: Vector2) -> void:
	var h := s.hero
	var dir := signi(int(goal.x - h.position.x))
	if dir == 0:
		dir = 1
	var now := _worth(h.position, goal)
	var best := now - 6.0
	for kind: String in ["run", "dash", "dash_air", "run_air"]:
		for hold: int in [3, 9, 24]:
			for stop: int in [200, 34, 24, 14]:
				var land := simulate(h, dir, kind, hold, stop)
				if land.is_empty():
					continue
				var worth: float = _worth(land.at, goal) + land.t * 0.06
				if worth < best:
					best = worth
					plan = {"dir": dir, "kind": kind, "hold": hold, "stop": stop, "at": land.at}
	plan_t = 0
	if not _planned() and h.on_floor:            # nothing lands: go to the edge first
		var x := h.box()
		if _floor_at(x.position.x + dir * 6, x.end.y, x.size.x) and not h.wall_near(dir):
			plan = {"walk": dir, "steps": 5}


func _worth(p: Vector2, goal: Vector2) -> float:
	return absf(p.x - goal.x) + absf(p.y - goal.y) * 1.6


## The hero's own fall, in the head: where does this jump land? {} for a bad end.
static func simulate(h: BlaHero, dir: int, kind: String, hold: int, stop: int) -> Dictionary:
	var f := h.feel
	var p := h.position
	var rest := Vector2.ZERO
	var g := f.gravity()
	var fast := kind.begins_with("dash")
	var top := f.dash_speed if fast else f.run_speed
	var v := Vector2(dir * top, -f.speed_for(f.jump_height))
	var size := h.size
	var cut := false
	var air := kind.ends_with("air")
	var dash_left := 0
	for i in 130:
		if i >= hold and not cut and v.y < 0.0:
			v.y *= f.jump_cut
			cut = true
		if air and v.y >= 0.0:
			dash_left = f.air_dash_steps
			air = false
		if dash_left > 0:
			dash_left -= 1
			v = Vector2(dir * f.dash_speed, 0.0)
			if dash_left == 0:
				v.x = dir * f.run_speed
				top = f.run_speed
		else:
			v.x = dir * top if i < stop else move_toward(v.x, 0.0, top / f.air_stop)
			if i > 0:
				v.y = minf(v.y + g * (f.fall_ratio if v.y >= 0.0 else 1.0), f.fall_max)
		rest += v + Vector2(h.wind.x, 0.0)
		var n := Vector2i(roundi(rest.x), roundi(rest.y))
		rest -= Vector2(n)
		var b := Rect2i(int(p.x) - size.x / 2 + n.x, int(p.y) - size.y, size.x, size.y)
		if ActWorld.solid(b):
			n.x = 0
			b.position.x = int(p.x) - size.x / 2
		p.x += n.x
		for k in absi(n.y):
			var down := signi(n.y)
			if down > 0 and v.y >= 0.0 and (ActWorld.solid(Rect2i(b.position.x, b.end.y, size.x, 1)) or ActWorld.one_way(b.end.y, b.position.x, b.end.x)):
				if ActWorld.spikes(b):
					return {}
				return {"at": p, "t": i}
			if down < 0 and ActWorld.solid(Rect2i(b.position.x, b.position.y - 1, size.x, 1)):
				v.y = 0.0
				break
			b.position.y += down
			p.y += down
		if ActWorld.spikes(b) or p.y > ActWorld.bottom():
			return {}
	return {}


func _follow(h: BlaHero, goal: Vector2) -> int:
	plan_t += 1
	if plan.has("walk"):
		if plan_t > plan.steps:
			plan = {}
			return 0
		return _way(plan.walk)
	var dir: int = plan.dir
	var fast: bool = (plan.kind as String).begins_with("dash")
	if plan_t == 1:
		plan["air_t"] = -1
		return _way(dir) | (_new(ActInput.DASH) if fast else 0)
	if plan.air_t < 0:
		if not h.on_floor and h.st == "air" and h.vel.y < 0.0:
			plan.air_t = 0
		elif plan_t > 16:
			plan = {}
			return 0
		else:
			return _way(dir) | (ActInput.DASH if fast else 0) | (_new(ActInput.JUMP) if not fast or plan_t > 2 else 0)
	plan.air_t += 1
	var n: int = plan.air_t
	if h.on_floor or h.st in ["wall", "hurt"] or n > 140:
		var stuck: bool = h.st == "wall"
		plan = {}
		return _new(ActInput.JUMP) if stuck else 0
	var bits := ActInput.JUMP if n < int(plan.hold) else 0
	if (plan.kind as String).ends_with("air") and h.vel.y >= 0.0 and not plan.has("dashed"):
		plan["dashed"] = true
		return bits | _way(dir) | _new(ActInput.DASH)
	if h.st == "dash":
		return bits | _way(dir) | ActInput.DASH
	# in the air she steers to where the jump was meant to land
	var ahead: float = (plan.at.x - h.position.x) * dir
	if n < int(plan.stop) or ahead > 10.0:
		bits |= _way(dir)
	elif ahead < -5.0:
		bits |= _way(-dir)
	return bits


func _climb(h: BlaHero) -> int:
	if h.on_floor:
		return ActInput.RIGHT | (_new(ActInput.JUMP) if h.wall_near(1, 4) else 0)
	return ActInput.RIGHT | (_new(ActInput.JUMP) if h.st == "wall" else ActInput.JUMP)


## Into the shaft of air, up over the edge, and out.
func _rise(s: BlaStage, goal: Vector2) -> int:
	var h := s.hero
	var shaft := Rect2()
	for r: Rect2 in s.airs:
		if s.wind_cells[Vector2i(r.position / 16)] == "U" and r.position.x < goal.x and r.position.x > goal.x - 160.0 and (shaft.size.x == 0.0 or r.position.x > shaft.position.x):
			shaft = r
	var mid := shaft.get_center().x
	if h.position.y < goal.y - 14.0:
		return _way(goal.x - h.position.x) | ActInput.JUMP
	var off := mid - h.position.x
	if h.on_floor:
		if absf(off) > 60.0 and _walkable(h, Vector2(off - signf(off) * 40.0, 0)):
			return _way(off)
		return _way(off) | _new(ActInput.JUMP)
	return (_way(off) if absf(off) > 5.0 else 0) | ActInput.JUMP


func _flower(s: BlaStage, goal: Vector2) -> int:
	var h := s.hero
	var flower := Vector2.INF
	for d in s.things:
		if d.kind == "o" and (d.at as Vector2).distance_to(goal) < flower.distance_to(goal):
			flower = d.at
	var off := flower - h.position
	if h.st == "attack":
		return _way(0.0)
	if absf(off.x) > (15.0 if h.on_floor else 26.0) or (absf(off.x) > 8.0 and signi(int(off.x)) != h.facing):
		if h.on_floor and not _floor_at(h.box().position.x + signi(int(off.x)) * 8, h.box().end.y, h.size.x):
			return _new(ActInput.JUMP) if off.y < -30.0 else _new(ActInput.ATTACK)
		return _way(off.x)
	if off.y < -34.0 and h.on_floor:
		return _new(ActInput.ATTACK) | ActInput.UP if off.y > -56.0 and h.feel.has("rise") else _new(ActInput.JUMP)
	return _new(ActInput.ATTACK)


# --- fights ----------------------------------------------------------------------------------------------------

func _enemy(s: BlaStage) -> ActFoe:
	if is_instance_valid(s.boss) and s.boss.hp > 0:
		return s.boss
	var h := s.hero
	var closed := false
	for f in s.fights:
		closed = closed or (f.on and not f.done)
	var best: ActFoe = null
	var near := 320.0 if closed else 74.0
	for a in ActWorld.actors:
		var f := a as BlaFoe
		if f == null or f.hp <= 0 or f.kind == "dummy":
			continue
		var d := f.middle() - h.middle()
		if not closed and (absf(d.y) > 34.0 or (d.x < -30.0 and f.st != "attack") or not _walkable(h, Vector2(d.x, 0.0))):
			continue
		if absf(d.x) + absf(d.y) * 0.5 < near:
			near = absf(d.x) + absf(d.y) * 0.5
			best = f
	return best


func _danger(h: BlaHero) -> int:
	if ActShots.current == null:
		return 0
	for shot in ActShots.current.list:
		if shot.team == ActBox.HERO:
			continue
		var d: Vector2 = shot.at - h.middle()
		var v: Vector2 = shot.v
		if v.length() < 0.1 or d.length() > 58.0 or d.dot(v) >= 0.0:
			continue
		if shot.get("ground", false) or not shot.get("can_cut", true) or String(shot.get("clip", "")).begins_with("wave"):
			if absf(d.x) < 40.0 and (shot.at.y > h.position.y - 34.0 or not h.on_floor):
				return 2
		else:
			return 1 if absf(d.x) > absf(d.y) * 0.6 else 3
	return 0


func _fight(s: BlaStage, foe: ActFoe) -> int:
	var h := s.hero
	var d := foe.position - h.position
	var side := signf(d.x) if d.x != 0.0 else 1.0
	match _danger(h):
		1: return _way(side) | _new(ActInput.ATTACK) if h.st != "attack" else 0
		2: return _new(ActInput.JUMP) if h.on_floor else ActInput.JUMP
	if foe.st in ["attack", "warn"] and foe.pattern.get("type", "") == "charge":
		if foe.st == "attack" and absf(d.x) < 70.0:
			return ActInput.JUMP if not h.on_floor else _new(ActInput.JUMP)
		if foe.st == "warn":
			return _way(-side) if absf(d.x) < 60.0 else 0
	if foe.kind == "gatekeeper" and foe.st in ["move", "warn"] and foe.facing == -int(side) and absf(d.x) < 60.0:
		return _over(h, side)
	return _strike(h, foe, d, side)


func _over(h: BlaHero, side: float) -> int:
	if h.on_floor:
		return _way(side) | _new(ActInput.JUMP)
	return _way(side) | ActInput.JUMP


func _strike(h: BlaHero, foe: ActFoe, d: Vector2, side: float) -> int:
	var high := h.position.y - (foe.position.y - foe.size.y * 0.5)       # how far its middle is over her feet
	var gap := absf(d.x) - foe.size.x * 0.5
	if h.st == "attack":
		return (_new(ActInput.ATTACK) if h.connected else 0) | (_way(side) if gap > 14.0 else 0)
	if gap > 32.0:
		var fast := gap > 80.0 and h.on_floor
		return _way(side) | (ActInput.DASH if fast else 0)
	if signi(int(side)) != h.facing and absf(d.x) > 8.0:
		return _way(side)
	if high > 50.0:
		return (_new(ActInput.JUMP) if h.on_floor else ActInput.JUMP | (_new(ActInput.ATTACK) if h.vel.y > -1.0 else 0)) | (_way(side) if gap > 10.0 else 0)
	if high > 36.0 and h.on_floor:
		return ActInput.UP | _new(ActInput.ATTACK)
	return _new(ActInput.ATTACK) | (_way(side) if gap > 20.0 else 0)


## Against a warden the blade is held ready while she dodges and let go when he is open.
func _duel(s: BlaStage, b: BlaBoss) -> int:
	var h := s.hero
	var d := b.position - h.position
	var side := signf(d.x) if d.x != 0.0 else 1.0
	var open: bool = b.st in ["recover", "dizzy", "stun"] and absf(b.middle().y - h.middle().y) < 60.0
	var gap := absf(d.x) - b.size.x * 0.5
	if open:
		if h.power >= BlaFeel.POWER:
			if gap < 44.0 and (signi(int(side)) == h.facing or absf(d.x) < 14.0):
				return 0                                    # let go: the great slash
			return _way(side) | ActInput.ATTACK | (ActInput.DASH if gap > 70.0 else 0)
		return _boss(s, b)
	var bits := _boss(s, b)
	if bits & ActInput.SPECIAL or (bits & ActInput.ATTACK and (_danger(h) == 1 or bits & (ActInput.UP | ActInput.DOWN))):
		return bits
	_want_new &= ~ActInput.ATTACK
	if b.st in ["move", "warn"] and not (b.st == "warn" and b.t > int(b.pattern.get("warn", 20)) - 16):      # keep a step away
		bits &= ~(ActInput.JUMP | ActInput.LEFT | ActInput.RIGHT | ActInput.DASH)
		var mid := float(s.hall.get_center().x)
		if gap < 62.0 and (h.position.x - mid) * -side < 118.0:
			bits |= _way(-side)
		elif gap > 96.0:
			bits |= _way(side)
	return bits | ActInput.ATTACK


func _boss(s: BlaStage, b: BlaBoss) -> int:
	var h := s.hero
	var d := b.position - h.position
	var side := signf(d.x) if d.x != 0.0 else 1.0
	var kind: String = b.pattern.get("type", "")
	var warn := int(b.pattern.get("warn", 20))
	var busy := b.st == "attack" or (b.st == "warn" and b.t > warn - 16)
	var mid := float(s.hall.get_center().x)
	if b.st == "sleep" or b.st == "change":
		return 0
	var danger := _danger(h)
	if danger == 2:
		return (_new(ActInput.JUMP) if h.on_floor else ActInput.JUMP)
	if danger == 3 and h.on_floor:
		for shot in ActShots.current.list:
			if shot.team != ActBox.HERO and absf(shot.at.x + shot.v.x * 10.0 - h.position.x) < 24.0 and shot.at.y < h.position.y - 20.0:
				var to := -1.0 if shot.at.x + shot.v.x * 10.0 > h.position.x else 1.0
				if h.wall_near(int(to), 12):
					to = -to
				return _way(to) | (_new(ActInput.DASH) if h.st == "stand" else ActInput.DASH)
	if danger == 1 and h.st != "attack":
		return _way(side) | _new(ActInput.ATTACK)
	if busy:
		match kind:
			"swing", "strike":
				if absf(d.x) < 92.0 and b.st == "warn" or (b.st == "attack" and b.t < 8 and absf(d.x) < 80.0):
					return _away(h, side, mid)
			"blink":
				if b.st == "attack" and b.t >= int(b.pattern.get("steps", 24)):
					return _away(h, side, mid)
				return 0
			"roll", "skim":
				if b.st == "attack" and absf(d.x) < 84.0 and signi(int(-d.x)) == b.facing:
					return _new(ActInput.JUMP) if h.on_floor else ActInput.JUMP | _way(side)
				return 0
			"quake", "dive":
				var goal: Vector2 = b.mem.get("goal", h.position)
				if absf(goal.x - h.position.x) < 54.0:
					return _run_from(h, goal.x, mid)
			"pillars":
				var near := 999.0
				for x in BlaMoves.pillar_places(b, b.pattern):
					if absf(x - h.position.x) < absf(near):
						near = x - h.position.x
				if absf(near) < 18.0:
					return _way(-near if near != 0.0 else 1.0)
				return 0
			"beam":
				if b.st == "attack" or b.t > warn - 12:
					return _new(ActInput.JUMP) if h.on_floor else ActInput.JUMP
			"last_light":
				if b.st == "attack":
					var r := BlaMoves.burning(b, b.t / int(b.pattern.every))
					var goal_x := r.position.x - 26.0 if r.position.x > b.arena.position.x + 10 else r.end.x + 26.0
					if absf(goal_x - h.position.x) > 10.0:
						return _way(goal_x - h.position.x) | (ActInput.DASH if absf(goal_x - h.position.x) > 50.0 else 0)
					return 0
			"storm":
				if b.st == "attack":
					return _new(ActInput.JUMP) if h.on_floor and b.t % int(b.pattern.every) == 12 else ActInput.JUMP
	if b.open_rest <= 0 and h.feel.has(b.data.weak) and b.data.weak != "":
		var bits := _weak(h, b, d, side)
		if bits >= 0:
			return bits
	for thing in s.things:                       # a heart lies there
		if thing.kind == "h" and thing.on and h.hp < h.feel.max_hp - 3 and absf(thing.at.x - h.position.x) < 170.0 and (thing.at.x - h.position.x) * side < 24.0:
			return _way(thing.at.x - h.position.x)
	return _strike(h, b, d, side)


## The blow the warden can not bear; -1 when it is not the moment.
func _weak(h: BlaHero, b: BlaBoss, d: Vector2, side: float) -> int:
	match b.data.weak:
		"rush":
			if h.rush_rest <= 0 and absf(d.x) < 80.0 and absf(b.middle().y - h.middle().y) < 26.0:
				return _way(side) | (_new(ActInput.SPECIAL) if signi(int(side)) == h.facing else 0)
		"anvil":
			if absf(d.x) < 44.0:
				if h.on_floor and h.st != "attack":
					return _way(side) | _new(ActInput.JUMP)
				if h.st == "air" and h.vel.y > -1.5:
					return ActInput.DOWN | _new(ActInput.ATTACK)
				return ActInput.JUMP | (_way(side) if absf(d.x) > 14.0 else 0)
		"gale":
			if absf(d.x) < 30.0:
				if h.on_floor and h.st != "attack":
					return _new(ActInput.JUMP)
				if h.st == "air":
					return ActInput.UP | _new(ActInput.ATTACK)
				return 0
	return -1


func _away(h: BlaHero, side: float, mid: float) -> int:
	var to := -side
	if (h.position.x - mid) * to > 105.0:           # a wall is behind: through him
		to = side
	return _way(to) | (_new(ActInput.DASH) if h.st == "stand" else ActInput.DASH)


func _run_from(h: BlaHero, x: float, mid: float) -> int:
	var to := signf(h.position.x - x)
	if to == 0.0:
		to = signf(mid - h.position.x)
	if (h.position.x - mid) * to > 110.0:
		to = -to
	return _way(to) | (_new(ActInput.DASH) if h.st == "stand" else ActInput.DASH)


# --- keys ------------------------------------------------------------------------------------------------------

const KEYS: Dictionary = {ActInput.LEFT: KEY_LEFT, ActInput.RIGHT: KEY_RIGHT, ActInput.UP: KEY_UP, ActInput.DOWN: KEY_DOWN, ActInput.JUMP: KEY_Z, ActInput.ATTACK: KEY_X, ActInput.SHOOT: KEY_V, ActInput.DASH: KEY_C, ActInput.SPECIAL: KEY_F}
var _held: int = 0


## Sends real key events for what changed.
func send(bits: int) -> void:
	for b: int in KEYS:
		if (bits ^ _held) & b:
			var e := InputEventKey.new()
			e.physical_keycode = KEYS[b]
			e.keycode = KEYS[b]
			e.pressed = bits & b != 0
			Input.parse_input_event(e)
	_held = bits
	Input.flush_buffered_events()
