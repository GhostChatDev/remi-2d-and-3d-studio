class_name ActPattern
extends RefCounted
## The attacks of foes and bosses, as data: {"type": "fan", "count": 5, "warn": 30, "recover": 40, ...}.
## Every pattern lives in three parts: warn (begin() has chosen its places), attack (run() for each step) and recover.
## So what is announced is what comes: a target chosen at the start of the warning does not move any more.
## Types and their numbers (all optional):
##   strike  box, active, lunge                  a blow ahead            charge  speed, steps, dizzy            runs until a wall stops it
##   leap    steps, shock                        jumps on the hero       swoop   speed, steps                   dives where the hero stood
##   aimed   shots, every, shot                  one after the other     fan     count, spread, shots, every    several at once
##   ring    count, shots, every, turn           to all sides            spiral  arms, steps, every, turn       turning arms
##   lob     count, spread, steps                falls on the hero       rain    columns, every, gap            from the top of the picture
## `shot` is shot data for ActShots. A game may add its own: ActPattern.extra["name"] = func(foe: ActFoe, p: Dictionary, t: int) -> bool (true: done).

const TYPES: Array[String] = ["strike", "charge", "leap", "swoop", "aimed", "fan", "ring", "spiral", "lob", "rain"]
const CLIPS: Dictionary = {"strike": "hook", "charge": "shoulder", "leap": "jump", "swoop": "flying_kick", "aimed": "projectile", "fan": "projectile", "lob": "throw_item", "wave": "overhead", "blink": "dash"}
const RED: Color = Color("#ff4f64")

static var extra: Dictionary = {}


static func clip(p: Dictionary) -> String:
	return p.get("clip", CLIPS.get(p.type, "super_pose"))


static func problems(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not p.has("type"):
		out.append("a pattern has no type")
	elif not p.type in TYPES and not extra.has(p.type):
		out.append("nobody knows the pattern type '%s'" % p.type)
	if int(p.get("warn", 24)) < 15:
		out.append("a warning of %d steps is too short to see, 15 is the least" % p.warn)
	return out


## Start of the warning: turns to the hero and chooses the places.
static func begin(a: ActFoe, p: Dictionary) -> void:
	a.mem = {"at": a.position, "done": {}, "goal": a.target_feet()}
	a.face_target()
	if p.type == "rain":
		var n: int = p.get("columns", 5)
		var gap: float = p.get("gap", 36.0)
		var view := ActWorld.view()
		var spots: Array[float] = []
		for i in n:
			spots.append(clampf(a.mem.goal.x + (i - (n - 1) * 0.5) * gap, view.position.x + 10.0, view.end.x - 10.0))
		a.mem["spots"] = spots


## One step of the attack; t counts from 0. True when it is over.
static func run(a: ActFoe, p: Dictionary, t: int) -> bool:
	if extra.has(p.type):
		return extra[p.type].call(a, p, t)
	match p.type:
		"strike": return _strike(a, p, t)
		"charge": return _charge(a, p, t)
		"leap": return _leap(a, p, t)
		"swoop": return _swoop(a, p, t)
		_: return _fire(a, p, t)


static func _blow(a: ActFoe, p: Dictionary, r: Rect2i, freeze: int = 4) -> void:
	var dir := a.facing if absf(a.vel.x) < 0.1 else signi(roundi(signf(a.vel.x)))
	ActBox.strike(a.hurt.team, r, {"name": p.type, "damage": p.get("damage", a.data.damage), "dir": dir, "kind": "blow", "from": a, "strength": p.get("strength", 2),
		"freeze": p.get("freeze", freeze), "pierces_guard": p.get("pierces_guard", false)}, a.mem.done)


static func _strike(a: ActFoe, p: Dictionary, t: int) -> bool:
	var n: int = p.get("active", 6)
	a.vel.x = a.facing * float(p.get("lunge", 1.2)) if a.flies() or a.ground_ahead(a.facing) else 0.0
	a.fall_and_move()
	_blow(a, p, ActAttack.turned(p.get("box", Rect2i(0, -a.size.y, a.size.x + 14, a.size.y - 4)), a.position, a.facing))
	return t >= n - 1


static func _charge(a: ActFoe, p: Dictionary, t: int) -> bool:
	a.vel.x = a.facing * float(p.get("speed", 3.0))
	a.fall_and_move()
	if t % 5 == 0:
		ActJuice.dust(a.position, -a.facing)
	_blow(a, p, a.box().grow(1))
	if a.wall != 0 and p.get("dizzy", 0) > 0:
		ActJuice.shake(0.5)
		a.stagger(p.dizzy)
		return false
	if a.wall != 0 or (not p.get("over_edges", false) and not a.ground_ahead(a.facing, 6)):
		return true
	return t >= int(p.get("steps", 70)) - 1


static func _leap(a: ActFoe, p: Dictionary, t: int) -> bool:
	var n: int = p.get("steps", 36)
	if t == 0:
		var way: Vector2 = a.mem.goal - a.position
		a.vel = Vector2(clampf(way.x / n, -5.0, 5.0), way.y / n - a.pull() * (n + 1) / 2.0)
		a.on_floor = false
	else:
		a.vel.y += a.pull()
	var x := a.vel.x
	a.move(a.vel)
	a.vel.x = x if a.wall == 0 else 0.0
	_blow(a, p, a.hurt.rect())
	if a.on_floor and t > 2:
		a.vel.x = 0.0
		ActJuice.shake(0.2 if a.size.y < 40 else 0.55)
		var shock: int = p.get("shock", 0)
		if shock > 0:
			_blow(a, p, Rect2i(int(a.position.x) - shock, int(a.position.y) - 10, shock * 2, 10))
			ActJuice.dust(a.position + Vector2(-shock * 0.5, 0), -2.0)
			ActJuice.dust(a.position + Vector2(shock * 0.5, 0), 2.0)
		return true
	return t > n * 4


static func _swoop(a: ActFoe, p: Dictionary, t: int) -> bool:
	if t == 0:
		a.mem["v"] = a.middle().direction_to(a.mem.goal - Vector2(0, 10)) * float(p.get("speed", 3.0))
	a.vel = a.mem.v
	a.move(a.vel)
	_blow(a, p, a.hurt.rect())
	return t >= int(p.get("steps", 34)) - 1 or a.wall != 0 or a.head_hit or (t > 4 and a.on_floor and a.mem.v.y > 0.3)


## aimed, fan, ring, spiral, lob and rain: volleys from the pool.
static func _fire(a: ActFoe, p: Dictionary, t: int) -> bool:
	if not a.flies():
		a.vel.x = 0.0
		a.fall_and_move()
	var pool := ActShots.current
	var every: int = maxi(p.get("every", 10), 1)
	var n: int = p.get("shots", 1)
	match p.type:
		"spiral": n = int(p.get("steps", 90)) / every
		"rain": n = (a.mem.spots as Array).size()
	if pool == null or n <= 0:
		return true
	if t % every == 0:
		var i := t / every
		var team := a.hurt.team
		var from := a.muzzle()
		var to := a.target_middle() if p.get("follow", true) else Vector2(a.mem.goal) - Vector2(0, 14)
		var shot: Dictionary = {"damage": a.data.damage, "owner": a}.merged(p.get("shot", {}), true)
		match p.type:
			"aimed": pool.aimed(team, from, to, shot)
			"fan": pool.fan(team, from, to, shot.merged({"count": p.get("count", 5), "spread": p.get("spread", 60.0)}, true))
			"ring": pool.ring(team, a.middle(), shot.merged({"count": p.get("count", 12)}, true), i * float(p.get("turn", 15.0)))
			"spiral": pool.ring(team, a.middle(), shot.merged({"count": p.get("arms", 3)}, true), i * float(p.get("turn", 13.0)))
			"lob":
				var many: int = p.get("count", 1)
				for k in many:
					pool.arc(team, from, to + Vector2((k - (many - 1) * 0.5) * float(p.get("spread", 40.0)), 14), shot.merged({"steps": p.get("steps", 50)}, true))
			"rain":
				var top := Vector2i(int(a.mem.spots[i]), maxi(ActWorld.view().position.y + 4, int(to.y) - 170))
				while ActWorld.solid(Rect2i(top - Vector2i(4, 4), Vector2i(8, 8))) and top.y < to.y:
					top.y += 4                 # out from under the ceiling
				pool.fire(team, Vector2(top), Vector2(0, shot.get("speed", 2.6)), shot)
		a.fired.emit(p.type)
	return t >= (n - 1) * every
