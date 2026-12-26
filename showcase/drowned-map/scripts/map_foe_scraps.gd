class_name MapFoeScraps
extends Node2D
## What is left of a drawing that burns: small torn scraps with a glowing edge that rise with the warm air, turn over, and go out. It goes by itself.

const MANY: int = 18
const LIFE: Vector2i = Vector2i(34, 66)    # steps
const SHEET: Color = Color("#e8d8b4")
const CHAR: Color = Color("#2a1a1a")
const FIRE: Color = Color("#ff9a3c")

var tall: float = 240.0
var _all: Array[Dictionary] = []
var _t: int = 0
var _moved: Vector2 = Vector2.ZERO


## The body still falls: what comes loose later comes loose where it is then.
func follow(at: Vector2) -> void:
	_moved = at - position


func begin(at: Vector2, room: Vector2, hero_px: float, chance: float, key: Variant = null) -> void:
	tall = hero_px
	position = at
	z_index = 6
	var dice := RandomNumberGenerator.new()
	dice.seed = int(chance * 99991.0)
	var light := Color(key.x, key.y, key.z) if key is Vector3 else Color.WHITE
	for i in MANY / (2 if ActJuice.calm else 1):
		var edge := PackedVector2Array()
		var many := dice.randi_range(5, 7)
		var wide := dice.randf_range(0.022, 0.062) * tall
		for k in many:
			edge.append(Vector2.from_angle(TAU * k / many) * wide * dice.randf_range(0.55, 1.15) * Vector2(1.0, 0.72))
		var up := dice.randf()
		_all.append({"edge": edge, "at": Vector2(dice.randf_range(-0.5, 0.5), 0.5 - up) * room, "vel": Vector2(dice.randf_range(-0.5, 0.5), dice.randf_range(-1.7, -0.5)) * tall / 240.0, "turn": dice.randf_range(0, TAU), "spin": dice.randf_range(-0.09, 0.09),
			"born": int(up * 24.0) + dice.randi_range(0, 8), "lives": dice.randi_range(LIFE.x, LIFE.y), "colour": SHEET * light, "sways": dice.randf_range(0, TAU)})


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	_t += 1
	for one in _all:
		if _t < int(one.born):
			continue
		var age: int = _t - int(one.born)
		if age == 0:
			one.at += _moved
		one.vel = (one.vel as Vector2) * 0.985 + Vector2(cos(age * 0.13 + float(one.sways)) * 0.05, -0.012 + 0.0009 * age) * tall / 240.0 + PntSkin.wind * tall * 0.6
		one.at += one.vel
		one.turn += one.spin
	_all = _all.filter(func(one: Dictionary) -> bool: return _t - int(one.born) < int(one.lives))
	queue_redraw()
	if _all.is_empty():
		queue_free()


func _draw() -> void:
	for one in _all:
		var age: int = _t - int(one.born)
		if age < 0:
			continue
		var u := float(age) / float(one.lives)
		var flip := cos(age * 0.15 + float(one.sways))
		var way := Transform2D(one.turn, Vector2(1.0, 0.25 + 0.75 * absf(flip)), 0.0, one.at)
		var left := 1.0 - pow(u, 2.2)
		if left < 0.08:                          # too small to be seen, and too small to be cut into triangles
			continue
		var outer: PackedVector2Array = way * (Transform2D(0.0, Vector2.ONE * left * 1.18, 0.0, Vector2.ZERO) * (one.edge as PackedVector2Array))
		var inner: PackedVector2Array = way * (Transform2D(0.0, Vector2.ONE * left * 0.86, 0.0, Vector2(0.0, -1.0)) * (one.edge as PackedVector2Array))
		draw_colored_polygon(outer, FIRE.lerp(CHAR, smoothstep(0.45, 0.8, u)))
		draw_colored_polygon(inner, (one.colour as Color).darkened(0.0 if flip > 0.0 else 0.22).lerp(CHAR, smoothstep(0.15, 0.75, u)))
