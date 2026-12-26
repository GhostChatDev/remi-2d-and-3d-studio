class_name MapImpact
extends Node2D
## What a blow does to the one who takes it, to be seen: it is squashed and jolted back, a white star bursts where it is met, and drops of its own ink fly off. A duelist whose
## balance is gone wears a red seal where the last stroke goes. With less motion chosen (ActJuice.calm) it stays still and only the drops fly, fewer.
##   MapImpact.on(foe, its_picture)        its_picture: the PntSkin or MapPaper that is squashed (feet at its own zero)

const JOLT: int = 10                     # steps the squash lasts
const BURST: int = 6                     # steps the white star at the contact lasts
const ENTER: int = 30                    # steps of its greeting when it first comes close: crouch, spring up, settle
const MEETS: float = 640.0               # px from the hero at which it notices him
const SEAL: Color = Color("#d8283a")

var foe: CmbFoe
var picture: Node2D
var jolt: int = 0
var heavy: bool = false
var _way: float = 1.0
var greets: bool = true                  # it has not noticed him yet
var rises: int = 0                       # steps of its greeting still to go (with a little wait before it)
var _at: Vector2 = Vector2.ZERO            # where the last blow met it
var _burst: int = 0
var _turn: float = 0.0
var _drops: Array[Dictionary] = []       # {"at", "vel", "size", "life"}
var _pack := ActBatch.new()
var _t: int = 0
var _dice := RandomNumberGenerator.new()


static func on(f: CmbFoe, picture_: Node2D) -> MapImpact:
	if picture_ == null:
		return null
	var me := MapImpact.new()
	me.name = "impact"
	me.foe = f
	me.picture = picture_
	me.z_index = 1
	me.process_physics_priority = 100             # after the skin has laid his picture for this step
	me._dice.seed = f.get_instance_id()
	f.add_child(me)
	f.was_hit.connect(me._hit)
	return me


func _hit(damage: int, result: String) -> void:
	heavy = foe.hit_weight >= ActWeight.HEAVY
	var hero := ActWorld.hero
	_way = signf(foe.position.x - hero.position.x) if hero != null and foe.position.x != hero.position.x else 1.0
	jolt = JOLT if result == "hit" else JOLT / 2
	if result != "hit" or damage <= 0:
		return
	_at = Vector2(-_way * foe.size.x * 0.28, -foe.size.y * _dice.randf_range(0.48, 0.66))
	_burst = BURST
	_turn = _dice.randf() * TAU
	var many := (12 if heavy else 7) / (2 if ActJuice.calm else 1)
	var tall := float(foe.hero_px)
	var from := Vector2(-_way * foe.size.x * 0.2, -foe.size.y * _dice.randf_range(0.45, 0.65))
	for i in many:
		var vel := Vector2(_way * _dice.randf_range(1.5, 7.0), _dice.randf_range(-5.0, 2.0)) * tall / 240.0 * (1.35 if heavy else 1.0)
		_drops.append({"at": from + vel * _dice.randf_range(2.0, 7.0) + Vector2(_dice.randf_range(-8, 8), _dice.randf_range(-10, 10)), "vel": vel,
			"size": tall * _dice.randf_range(0.014, 0.034) * (1.35 if heavy else 1.0), "life": _dice.randi_range(14, 26)})


func _open() -> bool:
	return foe.duel != null and foe.duel.is_kneeling()


func _physics_process(_delta: float) -> void:
	_t += 1
	var running := ActStep.running()
	if running:
		for d: Dictionary in _drops:
			d.at += d.vel
			d.vel += Vector2(0, 0.22) * foe.hero_px / 240.0
			d.life -= 1
		_drops = _drops.filter(func(d: Dictionary) -> bool: return d.life > 0)
		_burst = maxi(_burst - 1, 0)
	if running:
		_greeting()
	_pose()
	if running and jolt > 0:
		jolt -= 1
	if not _drops.is_empty() or _burst > 0 or _open() or rises > 0 or _was_drawn:
		queue_redraw()


## The first time he is near: it gathers itself and springs up, so the fight has a beginning that is seen.
func _greeting() -> void:
	var hero := ActWorld.hero
	if greets and hero != null and foe.st != "dead" and absf(hero.position.x - foe.position.x) < MEETS:
		greets = false
		rises = ENTER + _dice.randi_range(0, 12)             # not all of them at the same moment
	elif rises > 0:
		rises -= 1


## The height of its greeting: below zero it crouches, above it stretches.
func _spring() -> float:
	if rises <= 0 or rises > ENTER or ActJuice.calm:
		return 0.0
	var u := 1.0 - float(rises) / ENTER
	if u < 0.40:
		return -sin(PI * u / 0.40) * 0.18
	return sin(PI * (u - 0.40) / 0.60) * 0.14


func _pose() -> void:
	if not is_instance_valid(picture):
		return
	var s := 0.0 if ActJuice.calm else pow(float(jolt) / JOLT, 2.0) * (1.4 if heavy else 1.0)
	var up := _spring()
	picture.scale = Vector2((1.0 + 0.17 * s) * (1.0 - up * 0.6), (1.0 - 0.13 * s) * (1.0 + up))
	if picture is PntSkin:                                    # show_state sets its place anew each step, so the shove never adds up
		picture.position += Vector2(_way * foe.hero_px * 0.075 * s, 0.0)
	else:
		picture.position = Vector2(_way * foe.hero_px * 0.075 * s, 0.0)


var _was_drawn: bool = false
func _draw() -> void:
	_was_drawn = false
	var ink: Color = foe.data.get("colour", Color("#4a3a6a"))
	for d: Dictionary in _drops:
		var a := clampf(d.life / 8.0, 0.0, 1.0)
		var at: Vector2 = d.at
		var vel: Vector2 = d.vel
		var r: float = d.size
		var side := vel.orthogonal().normalized() * r
		var tail := at - vel.normalized() * clampf(vel.length() * 3.2, r * 2.0, r * 7.0)
		var colour := Color(ink.darkened(0.25).lerp(Color(0.10, 0.07, 0.14), 0.35), a)
		_pack.poly(PackedVector2Array([tail, at + side, at + vel.normalized() * r, at - side]), colour)     # a thrown drop: round ahead, a thread behind
		_pack.round(at, r, colour)
		_pack.round(at + Vector2(-r * 0.25, -r * 0.3), r * 0.35, Color(ink.lightened(0.45), a))
		_was_drawn = true
	if rises > 0 and rises <= ENTER:                          # dust at its feet as it springs, and a glint where its eyes are
		var u := 1.0 - float(rises) / ENTER
		if u > 0.35:
			var k := (u - 0.35) / 0.65
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var at := Vector2(side * (foe.size.x * 0.35 + foe.hero_px * (0.18 + 0.10 * i) * k), -foe.hero_px * 0.04 * (i + 1) * k)
					_pack.round(at, foe.hero_px * (0.045 - 0.010 * i) * (1.0 + k), Color(0.86, 0.80, 0.68, 0.55 * (1.0 - k)))
		if u > 0.40 and u < 0.75:
			var glint := sin(PI * (u - 0.40) / 0.35)
			var eye := Vector2(foe.facing * foe.size.x * 0.10, -foe.size.y * 0.82)
			var long: float = foe.hero_px * 0.14 * glint
			for i in 4:
				var d := Vector2.from_angle(i * PI * 0.5)
				_pack.poly(PackedVector2Array([eye + d * long, eye + d.orthogonal() * long * 0.10, eye - d.orthogonal() * long * 0.10]), Color(1.0, 0.95, 0.75, 0.9 * glint))
		_was_drawn = true
	if _burst > 0:                                            # white and sharp, gone in a blink: the cut of the blow
		var u := float(_burst) / BURST
		var long: float = foe.hero_px * (0.40 if heavy else 0.27) * (1.25 - 0.45 * u)
		for i in 4:
			var d := Vector2.from_angle(_turn + i * PI * 0.5 + (0.0 if i % 2 == 0 else 0.35))
			var side := d.orthogonal() * long * 0.13 * u
			_pack.poly(PackedVector2Array([_at + d * long * (1.0 if i % 2 == 0 else 0.62), _at + side, _at - side]), Color(1, 1, 1, 0.95 * u))
		_pack.round(_at, long * 0.30 * u, Color(1, 1, 1, 0.35 * u))
		_pack.round(_at, long * 0.17 * u, Color(1, 1, 1, 0.95 * u))
		_was_drawn = true
	if _open():                                               # the place for the last stroke: a red wax seal that beats
		var at := Vector2(0, -foe.size.y * 0.56)
		var beat := 1.0 + 0.12 * sin(_t * 0.28)
		var r: float = foe.hero_px * 0.085 * beat
		_pack.round(at, r * 2.2, Color(SEAL, 0.16))
		_pack.round(at, r * 1.25, Color(0.12, 0.04, 0.06, 0.95))
		_pack.round(at, r, SEAL)
		_pack.line(at + Vector2(-r * 0.55, r * 0.35), at + Vector2(r * 0.55, -r * 0.35), Color(1, 0.93, 0.85, 0.95), r * 0.24)
		_pack.round(at + Vector2(-r * 0.30, -r * 0.34), r * 0.16, Color(1, 0.85, 0.85, 0.9))
		_was_drawn = true
	_pack.flush(self)
