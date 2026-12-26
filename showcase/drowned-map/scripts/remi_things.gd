class_name RemiThings
extends Node2D
## What Remi has in his far hand or before his nose while he does the small things of life, painted: a lamp, the Map on the ground, a fly, letters of sleep, drops when he shakes himself.
##   RemiThings.wear(hero, skin)

const PAPER: Color = Color("#ecdcae")
const PAPER_DARK: Color = Color("#a98955")
const INK: Color = Color("#3a332f")
const FLAME: Color = Color("#ffcf6b")
const METAL: Color = Color("#5b4a3a")

var skin: PntFrogSkin
var hero: ActBody
var _t: int = 0


static func wear(who: ActBody, of: PntFrogSkin) -> RemiThings:
	var n := RemiThings.new()
	n.hero = who
	n.skin = of
	n.z_index = 3
	who.add_child(n)
	return n


func _physics_process(_delta: float) -> void:
	_t += 1
	_wets()
	if not ActStep.spares():
		queue_redraw()


const WETS: int = 70                       # steps until what his palms leave on a wall has dried
var _wet: Array[Dictionary] = []           # at (px of the world), age, first of a line


## His wet palms leave two stripes on the wall where he slips.
func _wets() -> void:
	for w in _wet:
		w.age += 1
	while not _wet.is_empty() and _wet[0].age > WETS:
		_wet.pop_front()
	if skin == null or not hero is RemiHero or hero.st != "wall" or hero.vel.y < 0.2:
		_slips = 0
		return
	_slips += 1
	var s := skin.body.solve as PntFrogSolve
	for side: String in ["l", "r"]:
		_wet.append({"at": hero.position + _at(s._palm(side)) + Vector2(skin.tall * 0.050 * hero.facing, 0), "age": 0, "of": side, "first": _slips == 1})


var _slips: int = 0


func _stripes(h: float) -> void:
	for side: String in ["l", "r"]:
		var line := PackedVector2Array()
		var much := 0.0
		for w in _wet:
			if w.of != side:
				continue
			if w.first:
				_stripe(line, much, h)
				line = PackedVector2Array()
			line.append(w.at - hero.position)
			much = 1.0 - float(w.age) / WETS
		_stripe(line, much, h)


## One smear of water: a pale broad one, a dark edge below it on the one side.
func _stripe(line: PackedVector2Array, much: float, h: float) -> void:
	if line.size() < 2 or line[0].distance_to(line[-1]) < 2.0:
		return
	draw_polyline(line, Color(0.66, 0.78, 0.76, 0.42 * much), h * 0.030, true)
	for i in line.size():
		line[i].x += h * 0.012 * hero.facing
	draw_polyline(line, Color(0.10, 0.14, 0.14, 0.45 * much), h * 0.008, true)


func _at(v: Vector3) -> Vector2:
	return PntSolve.seen(v) * skin.tall * Vector2(hero.facing, 1)


func _draw() -> void:
	if skin == null:
		return
	if not _wet.is_empty():
		_stripes(skin.tall)
	if skin.moves.act == "":
		return
	var s := skin.body.solve as PntFrogSolve
	var h := skin.tall
	var t: int = skin.moves.act_t
	match skin.moves.act:
		"lamp_up":
			if t > 9:                            # out from behind him, when his hand is on its way up
				_lamp(_at(s._palm("l")), h, 1.0)
		"light_lamp":
			_post(Vector2(0.62 * hero.facing, 0) * h, h)
			_lamp(Vector2(0.62 * hero.facing, -1.02) * h, h, smoothstep(24.0, 40.0, t))
			if t < 34:
				_glow(_at(s._palm("l")), h * 0.05, 1.0)
		"map": _map(Vector2(0.64 * hero.facing, -0.012) * h, h, smoothstep(0.0, 16.0, t), clampf((t - 30) / 110.0, 0.0, 1.0))
		"oar": _doodle(Vector2(0.62 * hero.facing, -0.012) * h, h, clampf((t - 32) / 150.0, 0.0, 1.0))
		"mote": _fly(s, h, t)
		"drink":
			if t > 9:
				_cup(s, h, t)
		"shake": _drops(s, h, t)


func _glow(at: Vector2, r: float, much: float) -> void:
	for i in 5:
		draw_circle(at, r * (3.2 - 0.55 * i), Color(FLAME, 0.07 * much), true, -1.0, true)
	draw_circle(at, r * 0.55, Color(FLAME, 0.95 * much), true, -1.0, true)
	draw_circle(at + Vector2(0, r * 0.1), r * 0.28, Color("#fff6d8", much), true, -1.0, true)


## A small lantern on a ring.
func _lamp(at: Vector2, h: float, lit: float) -> void:
	var sway := 0.12 * sin(_t * 0.09)
	draw_set_transform(at, sway)
	var r := h * 0.092
	draw_arc(Vector2(0, r * 0.55), r * 0.62, PI, TAU, 12, METAL, h * 0.011, true)
	_glow(Vector2(0, r * 2.0), h * 0.115, lit * (0.92 + 0.08 * sin(_t * 0.4)))
	draw_colored_polygon([Vector2(-r * 0.85, r * 0.75), Vector2(-r * 0.4, r * 0.35), Vector2(r * 0.4, r * 0.35), Vector2(r * 0.85, r * 0.75)], METAL)
	for x: float in [-0.78, 0.0, 0.78]:
		draw_line(Vector2(x * r, r * 0.75), Vector2(x * r * 0.92, r * 3.1), METAL, h * 0.008, true)
	draw_colored_polygon([Vector2(-r * 0.9, r * 3.0), Vector2(r * 0.9, r * 3.0), Vector2(r * 0.7, r * 3.5), Vector2(-r * 0.7, r * 3.5)], METAL)
	draw_set_transform(Vector2.ZERO)


## A sheet on the ground before him, and the crooked line of a coast that he draws.
func _map(at: Vector2, h: float, there: float, drawn: float) -> void:
	var w := h * 0.40 * there
	var d := h * 0.080
	var f := float(hero.facing)
	draw_colored_polygon([at + Vector2(-w, d * 0.55), at + Vector2(-w * 0.86 , -d), at + Vector2(w * 0.92, -d * 1.05), at + Vector2(w * 1.02, d * 0.45)], PAPER_DARK)
	draw_colored_polygon([at + Vector2(-w * 0.96, d * 0.40), at + Vector2(-w * 0.83 , -d * 0.92), at + Vector2(w * 0.89, -d * 0.95), at + Vector2(w * 0.98, d * 0.32)], PAPER)
	_line(at, w * 0.78, d * 0.62, drawn, h, f)


func _doodle(at: Vector2, h: float, drawn: float) -> void:
	_line(at, h * 0.30, h * 0.030, drawn, h, float(hero.facing))


func _line(at: Vector2, w: float, d: float, drawn: float, h: float, f: float) -> void:
	var pts := PackedVector2Array()
	for i in int(40 * drawn):
		var u := i / 39.0
		pts.append(at + Vector2((u * 2.0 - 1.0) * w * f, d * (0.6 * sin(u * 9.0) + 0.3 * sin(u * 23.0 + 1.0)) - d * 0.3))
	if pts.size() > 1:
		draw_polyline(pts, INK, h * 0.011, true)


## The fly that he watches, and then it is gone. Mote is offended.
func _fly(s: PntFrogSolve, h: float, t: int) -> void:
	var mouth := _at(s.carried("head", Vector3(0, 0.690, 0.150)))
	var at := mouth + Vector2(hero.facing * (0.66 + 0.10 * sin(t * 0.13)), -0.30 + 0.09 * sin(t * 0.21)) * h
	if t < 83:
		for side: float in [-1.0, 1.0]:
			draw_colored_polygon([at, at + Vector2(side * 0.030, -0.020 - 0.014 * (t % 2)) * h, at + Vector2(side * 0.014, -0.034) * h], Color(1, 1, 1, 0.6))
		draw_circle(at, h * 0.013, INK, true, -1.0, true)
	if t >= 80 and t < 92:
		var u := 1.0 - absf(t - 84.0) / 8.0
		var to := mouth.lerp(at, clampf(u * 1.4, 0.0, 1.0))
		draw_line(mouth, to, RemiTongue.DARK, h * 0.050, true)
		draw_line(mouth, to, RemiTongue.PINK, h * 0.034, true)
		draw_circle(to, h * 0.036, RemiTongue.DARK, true, -1.0, true)
		draw_circle(to, h * 0.028, RemiTongue.PINK, true, -1.0, true)


## The crooked stick on which the lamp by the way hangs.
func _post(at: Vector2, h: float) -> void:
	var f := float(hero.facing)
	var stick := PackedVector2Array([Vector2(0.17 * f, 0.02), Vector2(0.150 * f, -0.55), Vector2(0.165 * f, -1.02), Vector2(0.13 * f, -1.15), Vector2(0.04 * f, -1.165), Vector2(-0.005 * f, -1.125)])
	for i in stick.size():
		stick[i] = at + stick[i] * h
	draw_polyline(stick, INK, h * 0.046, true)
	draw_polyline(stick, Color("#7a5a3a"), h * 0.032, true)
	draw_polyline(stick.slice(0, 4), Color("#a37c4e"), h * 0.010, true)


## A tin cup, as wide as his hand and a half: he lifts it to his lips and tips it as he drinks.
func _cup(s: PntFrogSolve, h: float, t: int) -> void:
	var mouth := _at(s.carried("head", Vector3(0, 0.685, 0.165)))
	var hand := _at(s._palm("l")).lerp(_at(s._palm("r")), 0.5)
	var up: float = smoothstep(16.0, 30.0, t) * (1.0 - smoothstep(66.0, 76.0, t))
	var f := float(hero.facing)
	var w := h * 0.062
	var tips := -f * (0.15 + 1.05 * up * smoothstep(24.0, 60.0, t))
	draw_set_transform(hand + (mouth - hand) * 0.35 * up, tips)
	draw_arc(Vector2(w * 1.15 * f, 0), w * 0.55, -PI * 0.5, PI * 0.5, 12, METAL, h * 0.013, true)
	draw_colored_polygon([Vector2(-w * 1.05, -w * 1.15), Vector2(w * 1.05, -w * 1.15), Vector2(w * 0.86, w * 1.15), Vector2(-w * 0.86, w * 1.15)], INK)
	draw_colored_polygon([Vector2(-w * 0.95, -w * 1.05), Vector2(w * 0.95, -w * 1.05), Vector2(w * 0.77, w * 1.05), Vector2(-w * 0.77, w * 1.05)], TIN)
	draw_colored_polygon([Vector2(-w * 0.60, -w * 1.0), Vector2(-w * 0.15, -w * 1.0), Vector2(-w * 0.17, w), Vector2(-w * 0.50, w)], TIN_LIGHT)
	draw_line(Vector2(-w * 0.93, -w * 0.45), Vector2(w * 0.93, -w * 0.45), Color("#b4552f"), h * 0.012, true)
	draw_set_transform(Vector2.ZERO)


const TIN: Color = Color("#8d9a9c")
const TIN_LIGHT: Color = Color("#d3dcd6")
const DROPS: int = 12


## What flies off him when he shakes himself: from his head first, then from his hips, then from the scarf.
func _drops(s: PntFrogSolve, h: float, t: int) -> void:
	for i in DROPS:
		var born := 5 + i * 2
		var age := float(t - born)
		if age < 0.0 or age > 24.0:
			continue
		var from := _at(s.place("head" if i < 6 else ("hips" if i < 10 else "chest"))) - Vector2(0, h * (0.05 if i < 6 else 0.0))
		var way := -1.0 if i % 2 == 0 else 1.0
		var v := Vector2(way * (0.016 + 0.004 * (i % 3)), -0.020 - 0.003 * (i % 4)) * h
		var at := from + Vector2(way * 0.13 * h, 0) + v * age + Vector2(0, 0.00115 * h * age * age)
		var now := v + Vector2(0, 0.0023 * h * age)
		var r := h * (0.013 + 0.004 * (i % 3)) * (1.0 - smoothstep(16.0, 24.0, age) * 0.6)
		draw_line(at - now * 1.6, at, Color(0.70, 0.84, 0.88, 0.75), r * 1.1, true)
		draw_circle(at, r, Color(0.36, 0.55, 0.62, 0.9), true, -1.0, true)
		draw_circle(at - Vector2(r, r) * 0.25, r * 0.55, Color(0.90, 0.97, 0.98, 0.95), true, -1.0, true)
