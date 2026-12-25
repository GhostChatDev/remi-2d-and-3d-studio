class_name RemiArts
extends Node2D
## What the later skills leave in the world and how long it lasts: bark on his skin, a paper bird, a blot, a tree, the sea out of a map, a thousand strokes. RemiSkill pays and casts,
## here it lives on. All of it is paper, pencil and air: no colour of its own but that of leaves and wood.
##   arts.begins("blot")      arts.bark > 0: nothing throws him       arts.holds: he is in the middle of an ultimate

const BARK: Vector2 = Vector2(300, 0.6)    # steps, and what is left of a blow
const HEALS: int = 35
const BIRD: Vector4 = Vector4(0.075, 170, 3, 16)       # body heights a step, steps it flies, foes it finds, damage
const BLOT: Vector3 = Vector3(360, 1.7, 0.9)           # steps, how far to each side, how far ahead
const STEPS_BEHIND: float = 0.95           # body heights behind the foe, leaf step
const SEES: float = 5.0
const THOUSAND: Vector4 = Vector4(120, 6, 2.7, 6)      # steps, steps from one round to the next, how far, damage of each
const TREE: Vector4 = Vector4(130, 24, 3.4, 26)        # steps it stands, steps it grows, how far it reaches, damage
const SEA: Vector4 = Vector4(116, 0.13, 1.15, 34)      # steps, body heights a step, how high, damage
const INK := Color("#3b3742")
const PAPER := Color("#f4eee0")
const WOOD := Color("#6b5644")
const LEAVES: Array = [Color("#7d9a4a"), Color("#a9b45c"), Color("#5d7a45"), Color("#c0a24a")]

var hero: RemiHero
var bark: int = 0
var holds: int = 0                         # steps an ultimate still has him
var _things: Array[Dictionary] = []        # {kind, at, age, ...}
var _slowed: Dictionary = {}               # foes that a blot holds
var _under := Node2D.new()
var _low := ActBatch.new()
var _pack := ActBatch.new()
var _dice := RandomNumberGenerator.new()
var _shown: bool = false


func _init() -> void:
	top_level = true
	z_index = 11
	_dice.seed = 11
	_under.top_level = true
	_under.z_index = -1
	_under.draw.connect(_draw_under)
	add_child(_under)


func _exit_tree() -> void:
	_lets_go()


func has(kind: String) -> bool:
	return _things.any(func(o: Dictionary) -> bool: return o.kind == kind)


func nearest(from: Vector2, far: float, without: Array = []) -> CmbFoe:
	var best: CmbFoe = null
	for f: CmbFoe in CmbFoe.all:
		if f.st != "dead" and not f in without and f.position.distance_to(from) < far:
			far = f.position.distance_to(from)
			best = f
	return best


## Could it do anything now? Else it costs nothing.
func may(id: String) -> bool:
	match id:
		"healing_colour": return hero.hp < hero.feel.max_hp
		"leaf_step": return nearest(hero.position, SEES * hero.feel.size.y) != null
		"bark": return bark <= 0
	return true


func begins(id: String) -> void:
	var tall := float(hero.feel.size.y)
	match id:
		"leaf_step": _steps_behind(tall)
		"bark":
			bark = int(BARK.x)
			SndBox.play("duel_block", hero, 0.03)
			hero.skill.puff(hero.position, 1)
			hero.skill.puff(hero.position, -1)
		"healing_colour":
			hero.heal(HEALS)
			SndBox.play("duel_mana_full", hero, 0.0)
			_things.append({"kind": "heals", "at": hero.position, "age": 0})
		"drawn_bird":
			SndBox.play("duel_gust", hero, 0.06)
			_things.append({"kind": "bird", "at": hero.position + Vector2(hero.facing * 0.5, -0.8) * tall, "v": Vector2(hero.facing * 0.6, -0.8) * BIRD.x * tall, "age": 0, "met": []})
		"blot":
			SndBox.play("map_splash", hero, 0.05)
			var at := hero.position + Vector2(hero.facing * BLOT.z * tall, 0)
			at.y = RemiSkill.floor_under(at)
			_things.append({"kind": "blot", "at": at, "age": 0, "seed": _dice.randi() % 1000})
		"thousand_strokes":
			holds = int(THOUSAND.x)
			_things.append({"kind": "strokes", "at": hero.position, "age": 0})
		"great_tree":
			holds = 60
			SndBox.play("duel_slam", hero, 0.0)
			ActJuice.shake(0.7)
			_things.append({"kind": "tree", "at": hero.position + Vector2(hero.facing * 0.35 * tall, 0), "age": 0, "done": {}, "again": {}, "limbs": _limbs(), "seed": _dice.randi() % 1000})
		"living_map":
			holds = 50
			SndBox.play("duel_wave", hero, 0.0)
			var way := hero.facing
			_things.append({"kind": "sea", "at": hero.position - Vector2(way * 4.5 * tall, 0), "from": hero.position, "way": way, "age": 0, "done": {}})


func _steps_behind(tall: float) -> void:
	var f := nearest(hero.position, SEES * tall)
	if f == null:
		return
	var side := signf(f.position.x - hero.position.x) if f.position.x != hero.position.x else float(hero.facing)
	hero.skill.puff(hero.position, int(side))
	for far: float in [STEPS_BEHIND, 0.6, -0.6]:              # behind it, or as near as there is ground
		var there := Vector2(f.position.x + side * (far * tall + f.size.x * 0.5), hero.position.y)
		there.y = RemiSkill.floor_under(there)
		if absf(there.y - hero.position.y) < 1.2 * tall and not ActWorld.solid(Rect2i(int(there.x) - hero.size.x / 2, int(there.y) - hero.size.y, hero.size.x, hero.size.y - 26)) and not RemiAir.wet(there):
			hero.place(there)
			break
	hero.facing = 1 if f.position.x > hero.position.x else -1
	hero.hurt.safe = maxi(hero.hurt.safe, 26)
	hero.sharp = maxi(hero.sharp, 30)
	SndBox.play("duel_slash_2", hero, 0.05)


## In each step of his, also while he can do nothing else.
func step() -> void:
	bark = maxi(bark - 1, 0)
	if holds > 0:
		holds -= 1
		hero.hurt.safe = maxi(hero.hurt.safe, 12)


func _physics_process(_delta: float) -> void:
	if hero == null or not ActStep.running():
		return
	var tall := float(hero.feel.size.y)
	for o in _things:
		o.age += 1
		match o.kind:
			"bird": _flies(o, tall)
			"strokes": _strikes(o, tall)
			"tree": _grows(o, tall)
			"sea": _rolls(o, tall)
	_holds_back(tall)
	_things = _things.filter(func(o: Dictionary) -> bool: return o.age < _long(o))
	var any := not _things.is_empty() or bark > 0
	if any or _shown:
		queue_redraw()
		_under.queue_redraw()
	_shown = any


func _long(o: Dictionary) -> float:
	return {"bird": BIRD.y, "blot": BLOT.x, "strokes": THOUSAND.x + 8, "tree": TREE.x, "sea": SEA.x, "heals": 50.0}[o.kind]


func _hit(id: String, damage: float, dir: int, more: Dictionary = {}) -> Dictionary:
	var tall := float(hero.feel.size.y)
	var hit := {"name": id, "damage": int(damage), "knock": dir * 1.0 * tall / 60.0, "lifts": 0.2 * tall, "pop": 0.4 * tall, "stun": 34, "freeze": 1, "weight": ActWeight.MID, "cost": 0.5, "from": hero, "dir": dir, "kind": "blow"}
	hit.merge(more, true)
	return hit


# --- the bird --------------------------------------------------------------------------------------------------------------------------------------

func _flies(o: Dictionary, tall: float) -> void:
	var f := nearest(o.at, 9.0 * tall, o.met)
	var to: Vector2 = f.middle() if f != null else (o.at as Vector2) + (o.v as Vector2) * 20.0 + Vector2(0, -20)
	var wish := ((to - o.at) as Vector2).normalized() * BIRD.x * tall
	o.v = (o.v as Vector2).lerp(wish, 0.10 if o.age > 8 else 0.0).normalized() * BIRD.x * tall
	o.at += o.v
	if o.age % 5 == 0:
		hero.skill._throws("leaf", o.at, -(o.v as Vector2) / tall * 0.2, 1)
	if f == null or f.middle().distance_to(o.at) > 0.42 * tall + f.size.x * 0.4:
		return
	var dir := 1 if o.v.x > 0 else -1
	ActBox.strike(ActBox.HERO, Rect2i(int(o.at.x - 0.4 * tall), int(o.at.y - 0.4 * tall), int(0.8 * tall), int(0.8 * tall)), _hit("bird", BIRD.w, dir, {"freeze": 3}), {})
	SndBox.play("duel_cut", hero, 0.08)
	o.met.append(f)
	if o.met.size() >= int(BIRD.z):
		o.age = int(BIRD.y)


# --- the blot --------------------------------------------------------------------------------------------------------------------------------------

## Whoever stands in it lives at half his speed: every second step he waits.
func _holds_back(tall: float) -> void:
	var inside := {}
	for o in _things:
		if o.kind == "blot":
			for f: CmbFoe in CmbFoe.all:
				if f.st != "dead" and not f.flies() and absf(f.position.x - o.at.x) < BLOT.y * tall and absf(f.position.y - o.at.y) < 0.5 * tall:
					inside[f] = true
	for f: Variant in _slowed.keys():
		if not is_instance_valid(f):
			_slowed.erase(f)
		elif not inside.has(f):
			f.set_physics_process(true)
			_slowed.erase(f)
	for f: CmbFoe in inside:
		_slowed[f] = true
		f.set_physics_process(false)              # from here it lives by hand
		if Engine.get_physics_frames() % 2 == 0:
			f._physics_process(1.0 / 60.0)


func _lets_go() -> void:
	for f: Variant in _slowed.keys():
		if is_instance_valid(f):
			f.set_physics_process(true)
	_slowed.clear()


# --- the ultimates ---------------------------------------------------------------------------------------------------------------------------------

func _strikes(o: Dictionary, tall: float) -> void:
	var n := int(THOUSAND.y)
	if o.age > THOUSAND.x:
		return
	o.at = hero.position
	var far := THOUSAND.z * tall
	var box := Rect2i(int(o.at.x - far), int(o.at.y - 1.9 * tall), int(far * 2), int(2.0 * tall))
	if o.age % n == 0 and o.age < THOUSAND.x - 14:
		for side: int in [-1, 1]:
			var half := Rect2i(box.position + Vector2i(0 if side < 0 else box.size.x / 2, 0), Vector2i(box.size.x / 2, box.size.y))
			ActBox.strike(ActBox.HERO, half, _hit("thousand", THOUSAND.w, side, {"knock": -side * 0.4 * tall / 60.0, "lifts": 0.18 * tall, "pop": 0.10 * tall, "cost": 0.0}), {})
		SndBox.play("duel_slash_%d" % (1 + (o.age / n) % 3), hero, 0.10)
		if (o.age / n) % 2 == 0:
			hero.facing = -hero.facing
		hero.go("stand" if hero.on_floor else "air")
		hero.start_attack(["tip", "swing", "eraser_end"][(o.age / n) % 3] if hero.on_floor else "air_stroke_1")
	elif o.age == int(THOUSAND.x) - 6:                          # all of it bursts at once
		for side: int in [-1, 1]:
			var half := Rect2i(box.position + Vector2i(0 if side < 0 else box.size.x / 2, 0), Vector2i(box.size.x / 2, box.size.y))
			ActBox.strike(ActBox.HERO, half, _hit("thousand_end", 30, side, {"knock": side * 6.0 * tall / 60.0, "lifts": 0.9 * tall, "pop": 0.8 * tall, "freeze": 8, "weight": ActWeight.FINISHER, "stun": 50}), {})
			hero.skill._band("ring", hero.position, side)
		SndBox.play("duel_final", hero, 0.0)
		ActJuice.shake(1.0)


func _grows(o: Dictionary, tall: float) -> void:
	var u := clampf(o.age / TREE.y, 0.0, 1.0)
	var far := TREE.z * tall * u
	if o.age <= TREE.y:
		for side: int in [-1, 1]:
			var r := Rect2i(int(o.at.x - (far if side < 0 else 0.0)), int(o.at.y - 2.6 * tall), int(far), int(2.7 * tall))
			ActBox.strike(ActBox.HERO, r, _hit("tree", TREE.w, side, {"knock": side * 1.8 * tall / 60.0, "lifts": 1.9 * tall, "pop": 1.2 * tall, "stun": 70, "freeze": 3, "weight": ActWeight.FINISHER}), o.done)
		if o.age % 4 == 0:
			hero.skill._throws("clod", o.at + Vector2(_dice.randf_range(-0.6, 0.6) * tall, 0), Vector2(_dice.randf_range(-0.02, 0.02), -0.05), 2)
	elif o.age > 60 and o.age % 7 == 0:
		hero.skill._throws("leaf", o.at + Vector2(_dice.randf_range(-1.6, 1.6), _dice.randf_range(-3.0, -2.0)) * tall, Vector2(_dice.randf_range(-0.006, 0.006), 0.004), 2)
	if o.age == 62:                                              # and once more, when the crown shakes
		SndBox.play("map_leaves", hero, 0.0)
		for side: int in [-1, 1]:
			var r := Rect2i(int(o.at.x - (TREE.z * tall if side < 0 else 0.0)), int(o.at.y - 3.2 * tall), int(TREE.z * tall), int(3.3 * tall))
			ActBox.strike(ActBox.HERO, r, _hit("tree_shakes", TREE.w, side, {"knock": side * 4.5 * tall / 60.0, "lifts": 0.6 * tall, "pop": 0.5 * tall, "weight": ActWeight.HEAVY}), o.again)


func _rolls(o: Dictionary, tall: float) -> void:
	if o.age < 16:                                               # first the circle is drawn
		return
	o.at.x += o.way * SEA.y * tall
	var r := Rect2i(int(o.at.x - 1.2 * tall), int(o.at.y - 2.4 * tall), int(1.5 * tall), int(2.6 * tall))
	ActBox.strike(ActBox.HERO, r, _hit("sea", SEA.w, o.way, {"knock": o.way * 5.0 * tall / 60.0, "lifts": 0.9 * tall, "pop": 0.6 * tall, "stun": 60, "freeze": 2, "weight": ActWeight.FINISHER}), o.done)
	if o.age % 3 == 0:
		hero.skill._throws("drop", o.at + Vector2(0, -SEA.z * 0.8 * tall), Vector2(o.way * 0.06, -0.035), 3)


# --- pictures --------------------------------------------------------------------------------------------------------------------------------------

func _light(c: Color) -> Color:
	return hero.skill._light(c)


## What lies on the ground, and the dusk of an ultimate, behind everybody.
func _draw_under() -> void:
	var tall := float(hero.feel.size.y)
	for o in _things:
		match o.kind:
			"strokes": _dusk(minf(o.age / 10.0, 1.0) * (1.0 - smoothstep(THOUSAND.x - 8.0, THOUSAND.x + 8.0, o.age)) * 0.50)
			"tree":
				_dusk(minf(o.age / 14.0, 1.0) * (1.0 - smoothstep(60.0, 100.0, o.age)) * 0.22)
				_tree(o, tall)
	if bark > 0:
		_rind(tall, false)
	_low.flush(_under)


func _dusk(much: float) -> void:
	var c := hero.position
	_low.poly(PackedVector2Array([c + Vector2(-2600, -1800), c + Vector2(2600, -1800), c + Vector2(2600, 1400), c + Vector2(-2600, 1400)]), Color(0.09, 0.09, 0.14, much))


func _draw() -> void:
	var tall := float(hero.feel.size.y)
	for o in _things:
		match o.kind:
			"bird": _bird(o, tall)
			"strokes": _lines(o, tall)
			"sea":
				_circle(o, tall)
				_water(o, tall)
			"blot": _blot(o, tall)
			"heals": _heal(o, tall)
	if bark > 0:
		_rind(tall, true)
	_pack.flush(self)


## Folded from a sheet of the map: two wings that beat, a beak, pencil lines at the folds.
func _bird(o: Dictionary, tall: float) -> void:
	var fade := 1.0 - smoothstep(BIRD.y - 14.0, BIRD.y, o.age)
	var way := (o.v as Vector2).normalized()
	var up := way.orthogonal() * (1.0 if way.x > 0 else -1.0)
	up = up if up.y < 0 else -up
	var s := 0.36 * tall
	var beat := sin(o.age * 0.42)
	var at: Vector2 = o.at
	var wing := at - way * s * 0.35 + up * s * (0.95 * beat + 0.15)
	_pack.poly(PackedVector2Array([at + way * s * 0.25, at - way * s * 0.55, wing + up * s * 0.1 - way * s * 0.15]), _light(Color(PAPER.darkened(0.16), fade)))
	_pack.poly(PackedVector2Array([at + way * s, at - way * s * 0.1 + up * s * 0.16, at - way * s * 0.95 + up * s * 0.22, at - way * s * 0.35 - up * s * 0.16]), _light(Color(PAPER, fade)))
	_pack.poly(PackedVector2Array([at + way * s * 0.35, at - way * s * 0.45, wing]), _light(Color(PAPER.lightened(0.05), fade)))
	for l: Array in [[at + way * s, at - way * s * 0.95 + up * s * 0.22], [at + way * s * 0.35, wing], [at - way * s * 0.45, wing], [at + way * s, at - way * s * 0.35 - up * s * 0.16]]:
		_pack.line(l[0], l[1], _light(Color(INK, 0.75 * fade)), tall * 0.008)


## A spill of soft lead that shines a little; its rim is uneven.
func _blot(o: Dictionary, tall: float) -> void:
	var u := smoothstep(0.0, 16.0, o.age) * (1.0 - smoothstep(BLOT.x - 40.0, BLOT.x, o.age))
	for ring: Array in [[1.0, 0.62], [0.94, 0.66], [0.62, 0.35]]:
		var edge := PackedVector2Array()
		for i in 30:
			var a := TAU * i / 30.0
			var r: float = BLOT.y * tall * u * ring[0] * (1.0 + 0.07 * sin(a * 3.0 + o.seed) + 0.05 * sin(a * 7.0 + o.seed * 2.0))
			var x := cos(a) * r
			var low := RemiSkill.floor_under(o.at + Vector2(x, 0)) - float(o.at.y)
			edge.append(o.at + Vector2(x, low - 7.0 + sin(a) * r * 0.082))
		_pack.poly(edge, _light(Color(INK.darkened(0.25), ring[1])))
	for k in 3:
		var x := (fposmod(o.age * 0.004 + k * 0.33, 1.0) * 1.6 - 0.8) * BLOT.y * tall * u
		var at: Vector2 = o.at + Vector2(x, 0)
		at.y = RemiSkill.floor_under(at) - 4.0 + 8.0 * sin(k * 2.0)
		_pack.line(at - Vector2(0.14 * tall * u, 0), at + Vector2(0.14 * tall * u, 0), _light(Color(1, 1, 1, 0.75)), 5.0)


## Fine cuts of light, everywhere at once, no two in one direction.
func _lines(o: Dictionary, tall: float) -> void:
	var dice := RandomNumberGenerator.new()
	for back in 9:
		var born := int(o.age / 2) - back
		if born < 0 or born * 2 > THOUSAND.x - 10:
			continue
		dice.seed = born * 77 + 5
		var fade := (1.0 - back / 9.0)
		for k in 2:
			var a := dice.randf_range(-1.1, 1.1) + (PI if dice.randf() < 0.5 else 0.0)
			var at: Vector2 = o.at + Vector2(dice.randf_range(-1.0, 1.0) * THOUSAND.z * 0.8, dice.randf_range(-1.5, -0.2)) * tall
			var way := Vector2.from_angle(a) * tall * dice.randf_range(0.5, 1.1)
			var side := way.orthogonal().normalized() * tall * 0.016 * fade
			_pack.poly(PackedVector2Array([at - way, at + side, at + way, at - side]), Color(1.0, 0.995, 0.97, 0.90 * fade * fade))


func _heal(o: Dictionary, tall: float) -> void:
	var u: float = o.age / 50.0
	for k in 14:
		var v := fposmod(u * 1.2 + k * 0.071, 1.0)
		var a := k * 2.4 + v * 4.0
		var at := hero.position + Vector2(cos(a) * 0.36 * tall * (1.0 - 0.4 * v), -v * 1.25 * tall)
		var c: Color = LEAVES[k % LEAVES.size()]
		var way := Vector2.from_angle(a * 1.7) * tall * 0.080
		var side := way.orthogonal() * 0.45
		_pack.poly(PackedVector2Array([at - way, at + side, at + way, at - side]), _light(Color(c, minf(sin(PI * v) * 1.8, 1.0) * (1.0 - smoothstep(0.75, 1.0, u)))))
		_pack.line(at - way, at + way, _light(Color(c.darkened(0.4), 0.8 * sin(PI * v) * (1.0 - smoothstep(0.75, 1.0, u)))), tall * 0.006)


## Pieces of bark go slowly round him, like a shield in plates: those before him clear, those behind him pale.
func _rind(tall: float, before: bool) -> void:
	var on := _pack if before else _low
	var fade := minf(bark / 40.0, 1.0) * minf((BARK.x - bark) / 12.0, 1.0)
	for k in 10:
		var a := TAU * k / 10.0 + bark * 0.022
		var near := sin(a)
		if (near > 0.0) != before:
			continue
		var row := (k % 3) - 1.0
		var at := hero.position + Vector2(cos(a) * 0.50, -0.36 + row * 0.17 + near * 0.05) * tall
		var wide := tall * 0.075 * (0.35 + 0.65 * absf(near))
		var high := tall * (0.13 + 0.02 * sin(k * 2.3))
		var clear := fade * (0.95 if before else 0.80)
		var edge := PackedVector2Array([at + Vector2(-wide * 0.7, -high), at + Vector2(wide * 0.2, -high * 0.82), at + Vector2(wide, -high * 0.9), at + Vector2(wide * 0.8, high * 0.1), at + Vector2(wide, high * 0.8), at + Vector2(wide * 0.1, high), at + Vector2(-wide * 0.8, high * 0.75), at + Vector2(-wide, -high * 0.1)])
		on.poly(edge, _light(Color(WOOD.darkened(0.12 * absf(row)), clear)))
		for i in edge.size():
			on.line(edge[i], edge[(i + 1) % edge.size()], _light(Color(WOOD.darkened(0.6), 0.9 * clear)), tall * 0.009)
		for l: float in [-0.4, 0.05, 0.45]:
			on.line(at + Vector2(wide * l, -high * 0.65), at + Vector2(wide * (l + 0.12), high * 0.6), _light(Color(WOOD.darkened(0.42), 0.7 * clear)), tall * 0.007)


## [from, to, thickness, when it begins to grow, how deep] in body heights, y up: the same tree each time a little other.
func _limbs() -> Array:
	var out: Array = []
	_branch(out, Vector2.ZERO, Vector2(0.03, 1.15), 0.30, 0.0, 0)
	return out


func _branch(out: Array, from: Vector2, way: Vector2, thick: float, when: float, deep: int) -> void:
	var to := from + way
	out.append([from, to, thick, when, deep])
	if deep >= 4:
		return
	for k in (3 if deep < 2 else 2):
		var turn: float = [-0.62, 0.55, -0.06][k] + _dice.randf_range(-0.16, 0.16)
		_branch(out, to, way.rotated(turn) * _dice.randf_range(0.60, 0.76), thick * 0.62, when + 0.17, deep + 1)


func _tree(o: Dictionary, tall: float) -> void:
	var u: float = o.age / TREE.y
	var fade := 1.0 - smoothstep(TREE.x - 28.0, TREE.x, o.age)
	var sway := 0.02 * sin(o.age * 0.07) + (0.05 * sin(o.age * 0.9) * (1.0 - smoothstep(62.0, 84.0, o.age)) if o.age > 60 else 0.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = o.seed
	for l: Array in o.limbs:
		var v := clampf((u - float(l[3])) / 0.24, 0.0, 1.0)
		var turn := dice.randf()
		if v <= 0.0:
			continue
		var a: Vector2 = l[0]
		var b: Vector2 = a.lerp(l[1], v)
		var from: Vector2 = o.at + Vector2(a.x + sway * a.y, -a.y) * tall
		var to: Vector2 = o.at + Vector2(b.x + sway * b.y, -b.y) * tall
		var side := (to - from).orthogonal().normalized() * float(l[2]) * tall * 0.5
		_low.poly(PackedVector2Array([from - side, from + side, to + side * 0.62, to - side * 0.62]), _light(Color(WOOD, fade)))
		_low.line(from + side * 0.55, to + side * 0.30, _light(Color(WOOD.darkened(0.42), 0.8 * fade)), maxf(float(l[2]) * tall * 0.10, 2.0))
		_low.line(from - side * 0.35, to - side * 0.25, _light(Color(WOOD.lightened(0.25), 0.6 * fade)), maxf(float(l[2]) * tall * 0.08, 1.5))
		if l[4] >= 3 and v >= 1.0:
			var grown := smoothstep(0.0, 0.5, u - float(l[3]) - 0.24)
			for k in 3:                               # a tuft: shade, leaves, and the light on its top
				var at: Vector2 = to + Vector2.from_angle(turn * TAU + k * 2.1) * [0.10, 0.07, 0.05][k] * tall + Vector2(-0.03, -0.04) * k * tall
				var r: float = tall * (0.15 + 0.06 * fposmod(turn * 7.0, 1.0)) * grown * [1.0, 0.80, 0.46][k]
				var edge := PackedVector2Array()
				for i in 20:
					edge.append(at + Vector2.from_angle(TAU * i / 20.0 + turn * 5.0 + k) * r * ((1.06 if i % 2 == 0 else 0.80) + 0.13 * sin(i * 1.9 + turn * 9.0)))
				var c: Color = (LEAVES[int(turn * 40.0) % LEAVES.size()] as Color).darkened(0.30) if k == 0 else (LEAVES[int(turn * 40.0 + k) % LEAVES.size()] as Color).lightened(0.10 * (k - 1))
				_low.poly(edge, _light(Color(c, [0.92, 0.95, 0.85][k] * fade)), at)


## The circle of the compass round him, drawn on the ground before the water comes.
func _circle(o: Dictionary, tall: float) -> void:
	var u := clampf(o.age / 16.0, 0.0, 1.0)
	var fade := 1.0 - smoothstep(40.0, 70.0, o.age)
	var last := Vector2.INF
	for i in int(40 * u) + 1:
		var a := TAU * i / 40.0
		var at: Vector2 = o.from + Vector2(cos(a) * 1.15, sin(a) * 0.17 - 0.07) * tall
		if last != Vector2.INF:
			_pack.line(last, at, _light(Color(INK, 0.85 * fade)), tall * 0.022)
		last = at


## Clear water that runs over the picture, knee-deep behind and breast-high at its front: two swells one behind the other, lighter where it is thin, foam on the crest, ripples in it.
func _water(o: Dictionary, tall: float) -> void:
	if o.age < 16:
		return
	var fade := smoothstep(16.0, 28.0, o.age) * (1.0 - smoothstep(SEA.x - 30.0, SEA.x, o.age))
	_swell(o, tall, -0.55, 1.16, 0.55 * fade, 1.7)
	_swell(o, tall, 0.0, 1.0, fade, 0.0)


func _swell(o: Dictionary, tall: float, ahead: float, large: float, fade: float, phase: float) -> void:
	var way: float = o.way
	const MANY: int = 44
	var tops := PackedVector2Array()
	var lows := PackedVector2Array()
	for i in MANY:
		var v := 1.0 - pow(1.0 - i / (MANY - 1.0), 2.2)            # close together where the front bends
		var back := (1.0 - v) * 7.5                               # body heights behind the front
		var x: float = o.at.x + way * (ahead - back) * tall
		var low := RemiSkill.floor_under(Vector2(x, o.from.y))
		var crest := exp(-pow((back - 0.55) / 0.50, 2.0)) + 0.34 * exp(-pow((back - 1.9) / 0.9, 2.0))          # one great wave, a lower one after it
		var high := tall * large * (SEA.z * 0.86 * crest + 0.24 * smoothstep(0.0, 0.5, back) + 0.030 * sin(back * 7.0 + o.age * 0.30 + phase))
		tops.append(Vector2(x + way * 0.26 * tall * crest * smoothstep(1.3, 0.2, back), low - high))
		lows.append(Vector2(x, low + 8.0))
	var last := PackedVector2Array(tops)
	for band: Array in [[0.14, 0.72], [0.42, 0.46], [1.0, 0.30]]:          # thin and light on top, deeper it is hardly there
		for i in MANY - 1:
			var a := tops[i].lerp(lows[i], band[0])
			var b := tops[i + 1].lerp(lows[i + 1], band[0])
			_pack.poly(PackedVector2Array([a, last[i], last[i + 1], b]), _light(Color(0.78, 0.88, 0.92, float(band[1]) * fade)))
		for i in MANY:
			last[i] = tops[i].lerp(lows[i], band[0])
	for i in MANY - 1:
		var near := smoothstep(0.3, 0.9, i / float(MANY - 1))
		_pack.line(tops[i], tops[i + 1], _light(Color(1, 1, 1, (0.55 + 0.45 * near) * fade)), tall * (0.008 + 0.020 * near))
		if i % 7 != 3:                                            # ripples: broken lines that follow its shape
			_pack.line(tops[i].lerp(lows[i], 0.30), tops[i + 1].lerp(lows[i + 1], 0.30), _light(Color(1, 1, 1, 0.26 * fade)), tall * 0.007)
		if (i + 3) % 5 > 1:
			_pack.line(tops[i].lerp(lows[i], 0.55), tops[i + 1].lerp(lows[i + 1], 0.55), _light(Color(0.35, 0.48, 0.56, 0.18 * fade)), tall * 0.008)
		if near > 0.35:                                          # foam
			var k := i * 1.7 + phase
			_pack.round(tops[i] + Vector2(sin(k * 3.1) * 7.0, 5.0 + 7.0 * absf(sin(k * 2.3 + o.age * 0.2))), tall * (0.014 + 0.016 * absf(sin(k * 5.0))), _light(Color(1, 1, 1, 0.55 * near * fade)))
