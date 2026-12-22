class_name BlaMoves
extends RefCounted
## The patterns only this game has, signed in to ActPattern.extra: func(foe, pattern, t) -> bool, true when it is over.
## Places are chosen when the warning starts (mem), so what is marked is what comes.
##   swing   a wide blow with an arc       roll     across the room, low, dizzy at the wall
##   quake   a leap, then waves to both sides                                             heart   beats the floor: waves and falling embers
##   dive    down along a marked line      skim     across the room at the hero's height  gale    wind that pushes, and needles
##   storm   one crossing after another    copies   two false ones                        facets  floats up and turns with arms of glass
##   waves   blades low, high, low         pillars  light out of the floor                last_light  one half of the room burns, then the other

const RED: Color = Color("#ff4f64")


static func sign_in() -> void:
	if ActPattern.extra.has("quake"):
		return
	for name_: String in ["swing", "roll", "quake", "heart", "dive", "skim", "gale", "storm", "copies", "facets", "waves", "pillars", "last_light"]:
		ActPattern.extra[name_] = Callable(BlaMoves, "_" + name_)


static func _floor(b: BlaBoss) -> float:
	return b.arena.end.y


static func _swing(b: BlaBoss, p: Dictionary, t: int) -> bool:
	if t == 0 and b.fx != null:
		b.fx.arc(b.position + Vector2(b.facing * 8, -b.size.y * 0.5), b.facing, p.arc, -150.0, 70.0, 22.0, b.data.colour, 0.9)
		SndBox.play("whoosh", b.position)
	return ActPattern._strike(b, p, t)


## Rolls through the room, low enough to be jumped over, and is dizzy when a wall stops it.
static func _roll(b: BlaBoss, p: Dictionary, t: int) -> bool:
	if t == 0:
		b.size = Vector2i(30, 32)
	return ActPattern._charge(b, p, t)


static func _quake(b: BlaBoss, p: Dictionary, t: int) -> bool:
	if not ActPattern._leap(b, p, t):
		return false
	SndBox.play("blast", b.position)
	if b.fx != null:
		b.fx.crater(b.position)
	ActPattern._wave(b, {"type": "wave", "sides": 2, "speed": 2.7, "shot": {"damage": 2}}, 0)
	return true


static func _heart(b: BlaBoss, p: Dictionary, t: int) -> bool:
	b.vel.x = 0.0
	b.fall_and_move()
	var every: int = p.every
	if t % every == 0:
		var beat := t / every
		SndBox.play("blast", b.position)
		ActJuice.shake(0.6)
		if b.fx != null:
			b.fx.crater(b.position + Vector2(b.facing * 26, 0))
		ActPattern._wave(b, {"type": "wave", "sides": 2, "speed": 2.3 + 0.35 * (beat % 3), "shot": {"damage": 2}}, 0)
		for k in 3:
			var x := b.arena.position.x + 24.0 + fposmod((beat * 3 + k) * 97.0, b.arena.size.x - 48.0)
			ActShots.current.fire(ActBox.FOE, Vector2(x, b.arena.position.y + 14), Vector2(0, 1.9), {"damage": 2, "size": 9, "clip": "ember", "owner": b})
	return t >= every * (int(p.beats) - 1)


static func _dive(b: BlaBoss, p: Dictionary, t: int) -> bool:
	if t == 0:
		b.mem["v"] = b.middle().direction_to(b.mem.goal - Vector2(0, 12)) * float(p.speed)
		SndBox.play("dash", b.position)
	b.vel = b.mem.v
	b.move(b.vel)
	ActPattern._blow(b, p, b.hurt.rect())
	if (t > 3 and b.on_floor) or b.wall != 0:
		ActJuice.shake(0.35)
		ActJuice.dust(b.position, 1.0)
		ActJuice.dust(b.position, -1.0)
		b.vel = Vector2.ZERO
		return true                       # stuck in the floor: the moment to strike
	return t >= int(p.steps) - 1


## Goes to the edge first (that is the warning), then across at the height the hero had.
static func _skim(b: BlaBoss, p: Dictionary, t: int) -> bool:
	if t == 0:
		SndBox.play("dash", b.position)
		b.mem["dir"] = b.facing
		b.size.y = 28                      # flat in the air: a jump goes over
	b.vel = Vector2(b.mem.dir * float(p.speed), 0.0)
	b.facing = b.mem.dir
	b.move(b.vel)
	ActPattern._blow(b, p, Rect2i(b.box()).grow_individual(6, -2, 6, -2))
	var x := b.position.x
	return b.wall != 0 or (b.mem.dir > 0 and x > b.arena.end.x - 22) or (b.mem.dir < 0 and x < b.arena.position.x + 22) or t > 90


static func _gale(b: BlaBoss, p: Dictionary, t: int) -> bool:
	b.vel = Vector2.ZERO
	b.fall_and_move()
	var h := ActWorld.hero as BlaHero
	if h != null:
		h.wind.x = signf(h.position.x - b.position.x) * float(p.push)
	if t % int(p.every) == int(p.every) / 2:
		ActShots.current.aimed(ActBox.FOE, b.muzzle(), b.target_middle(), {"damage": 2, "owner": b}.merged(p.shot, true))
		SndBox.play("shot", b.position)
	return t >= int(p.steps) - 1


## Lines across the room, each shown before she flies along it.
static func _storm(b: BlaBoss, p: Dictionary, t: int) -> bool:
	var every: int = p.every
	var i := t / every
	var k := t % every
	if k == 0:
		if i >= int(p.lines):
			b.ghost = false
			b.place(Vector2(b.arena.get_center().x, _floor(b) - 40))
			b.hurt.on = true
			return true
		var goal := b.target_middle()
		var side := -1.0 if i % 2 == 0 else 1.0
		var mid := b.arena.get_center().x
		var from := Vector2(mid + side * (b.arena.size.x * 0.5 - 16), clampf(goal.y - [0.0, 70.0, 0.0][i % 3], b.arena.position.y + 20, _floor(b) - 16))
		var way := from.direction_to(goal)
		if absf(way.x) < 0.5:
			way = Vector2(-side, 0)
		b.mem["line"] = [from, way]
		b.ghost = true
		b.position = (from + Vector2(0, b.size.y / 2)).round()
		b.facing = int(-side)
	var from_: Vector2 = b.mem.line[0]
	var way_: Vector2 = b.mem.line[1]
	if k < 14:
		b.vel = Vector2.ZERO
		return false
	if k == 14:
		SndBox.play("dash", b.position)
	var at := from_ + way_ * (k - 13) * float(b.arena.size.x) / (every - 14)
	b.position = (at + Vector2(0, b.size.y / 2)).round()
	b.ghost_step(1)
	ActPattern._blow(b, p, b.hurt.rect())
	return false


static func _copies(b: BlaBoss, p: Dictionary, t: int) -> bool:
	b.vel = Vector2.ZERO
	if t == 0:
		b.visible = false
		b.hurt.on = false
		ActJuice.burst(b.middle(), 12, b.data.colour)
		SndBox.play("catch", b.position)
	if t < 18:
		return false
	b.children = b.children.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.st != "dead")
	var places: Array[float] = [0.18, 0.5, 0.82]
	var mine := b.dice.randi_range(0, 2)
	for i in 3:
		var at := Vector2(b.arena.position.x + b.arena.size.x * places[i], _floor(b) - (46 if i == 1 else 0))
		if i == mine:
			b.place(Vector2(at.x, _floor(b)))
		elif b.children.size() < int(p.count):
			var c := BlaFoe.create("copy")
			c.fx = b.fx
			b.get_parent().add_child(c)
			c.place(at)
			c.go("move")
			c.rest_left = 14 + i * 14
			b.children.append(c)
			ActJuice.burst(c.middle(), 8, b.data.colour)
	b.face_target()
	return true


static func _facets(b: BlaBoss, p: Dictionary, t: int) -> bool:
	var goal := Vector2(b.arena.get_center().x, _floor(b) - 62)
	if t < 24:
		b.ghost = true
		b.position = b.position.lerp(goal, 0.2).round()
		return false
	b.vel = Vector2.ZERO
	if (t - 24) % int(p.every) == 0:
		var i := (t - 24) / int(p.every)
		var turn: float = p.turn * (1.0 if t < 24 + int(p.steps) / 2 else -1.0)
		ActShots.current.ring(ActBox.FOE, b.middle(), {"damage": 2, "owner": b, "count": p.arms}.merged(p.shot, true), i * turn)
		if i % 2 == 0:
			SndBox.play("shot", b.position)
	if t >= 24 + int(p.steps):
		b.ghost = false
		b.vel = Vector2(0, 1)
		return true
	return false


static func _waves(b: BlaBoss, p: Dictionary, t: int) -> bool:
	b.vel.x = 0.0
	b.fall_and_move()
	if t % int(p.every) == 0:
		var i := t / int(p.every)
		var up := -14 if i % 2 == 0 else -40
		if b.fx != null:
			b.fx.arc(b.position + Vector2(b.facing * 6, up), b.facing, 40.0, -90.0, 80.0, 14.0, b.data.colour, 0.7)
		SndBox.play("slash", b.position)
		ActShots.current.fire(ActBox.FOE, b.position + Vector2(b.facing * 24, up), Vector2(b.facing * 3.3, 0), {"damage": p.damage, "size": 18, "clip": "wave_blade", "owner": b})
	return t >= int(p.every) * (int(p.shots) - 1)


static func pillar_places(b: ActFoe, p: Dictionary) -> Array[float]:
	var out: Array[float] = []
	for i in int(p.count):
		out.append(float(b.mem.goal.x) + (i - (int(p.count) - 1) * 0.5) * float(p.gap))
	return out


static func _pillars(b: BlaBoss, p: Dictionary, t: int) -> bool:
	b.vel.x = 0.0
	b.fall_and_move()
	if t == 0:
		SndBox.play("blast", b.position)
		ActJuice.shake(0.5)
	for x in pillar_places(b, p):
		ActPattern._blow(b, p, Rect2i(int(x) - 7, b.arena.position.y, 14, b.arena.size.y))
	return t >= 14


static func burning(b: BlaBoss, sweep: int) -> Rect2i:
	var half := b.arena.size.x / 2
	return Rect2i(b.arena.position.x + (half if sweep % 2 == 0 else 0), b.arena.position.y, half, b.arena.size.y)


static func _last_light(b: BlaBoss, p: Dictionary, t: int) -> bool:
	var goal := Vector2(b.arena.get_center().x, _floor(b) - 70)
	b.ghost = true
	b.position = b.position.lerp(goal, 0.15).round()
	b.vel = Vector2.ZERO
	var every: int = p.every
	var k := t % every
	if t / every >= int(p.sweeps):
		b.ghost = false
		return true
	if k == BlaBlaze.WARN:
		SndBox.play("blast", b.position)
		ActJuice.flash(0.22, Color("#ffd060"))
		ActJuice.shake(0.8)
		b.mem.done = {}
	if k >= BlaBlaze.WARN and k < BlaBlaze.WARN + BlaBlaze.BURN:
		ActPattern._blow(b, p, burning(b, t / every), "heavy")
	return false


## What the player sees coming. k 0..1 of the warning; the place 0,0 is the boss.
static func mark(b: BlaBoss, p: Dictionary, k: float) -> void:
	var soft := Color(RED, 0.2 + 0.35 * k)
	var warn := b.st == "warn"
	var here := b.position
	match p.type:
		"swing":
			if warn:
				var r := Rect2(ActAttack.turned(p.box, Vector2.ZERO, b.facing))
				b.draw_rect(Rect2(r.position.x, -2, r.size.x, 2), soft)
				b.draw_rect(Rect2(r.position.x + (0.0 if b.facing > 0 else r.size.x * (1.0 - k)), -3, r.size.x * k, 3), RED)
		"quake":
			if warn:
				var at: Vector2 = b.mem.goal - here
				var wide: float = float(p.shock) * k
				b.draw_rect(Rect2(at.x - wide, at.y - 2, wide * 2.0, 3), soft)
				b.draw_polyline([Vector2(at.x - 6, at.y - 18 + 8 * k), Vector2(at.x, at.y - 12 + 8 * k), Vector2(at.x + 6, at.y - 18 + 8 * k)], RED, 2.0)
		"dive":
			if warn:
				_dots(b, b.middle() - here, b.mem.goal - Vector2(0, 12) - here, k)
		"skim", "roll":
			if warn:
				var y := -b.size.y * 0.5
				_dots(b, Vector2(b.facing * 20, y), Vector2(b.facing * 260, y), k)
		"gale", "heart", "facets", "copies":
			if warn:
				b.draw_arc(Vector2(0, -b.size.y * 0.5), 46.0 - 24.0 * k, 0, TAU, 20, soft, 2.0)
		"waves":
			if warn:
				b.draw_rect(Rect2(0 if b.facing > 0 else -70, -18, 70 * k, 3), soft)
		"storm":
			if b.st == "attack" and b.t % int(p.every) < 14 and b.mem.has("line"):
				var from: Vector2 = b.mem.line[0] - here
				_dots(b, from, from + b.mem.line[1] * 420.0, 1.0)
		"pillars":
			for x in pillar_places(b, p):
				var r := Rect2(x - 7 - here.x, b.arena.position.y - here.y, 14, b.arena.size.y)
				if warn:
					b.draw_rect(Rect2(r.position.x, r.end.y - 3, 14, 3), RED)
					b.draw_rect(Rect2(r.position.x + 7 - 7 * k, r.position.y, 14 * k, r.size.y), Color(RED, 0.12 + 0.12 * k))
				else:
					var thin := maxf(1.0 - b.t / 15.0, 0.1)
					b.draw_rect(Rect2(r.get_center().x - 9 * thin, r.position.y, 18 * thin, r.size.y), Color("#ff7a3c"))
					b.draw_rect(Rect2(r.get_center().x - 5 * thin, r.position.y, 10 * thin, r.size.y), Color.WHITE)
		"last_light":
			if warn:
				b.draw_arc(Vector2(0, -b.size.y * 0.5), 60.0 - 40.0 * k, 0, TAU, 24, Color("#ffd060"), 3.0)
			else:
				var step := b.t % int(p.every)             # the wall itself is BlaBlaze, behind the figures
				var r := Rect2(burning(b, b.t / int(p.every)))
				r.position -= here
				if step < BlaBlaze.WARN:
					for x in range(0, int(r.size.x), 16):
						b.draw_rect(Rect2(r.position.x + x + (b.t % 16), r.end.y - 4, minf(8, r.size.x - x - b.t % 16), 4), RED) if x + b.t % 16 < r.size.x else null
				else:
					BlaBlaze.tongues(b, r, BlaBlaze.power(step))


static func _dots(b: BlaBoss, from: Vector2, to: Vector2, k: float) -> void:
	var n := int(from.distance_to(to) / 9.0)
	for i in int(n * k) + 1:
		var at := from.lerp(to, float(i) / maxi(n, 1)).round()
		b.draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 3)), RED if (i + b.t / 3) % 3 else Color.WHITE)
