class_name RemiFeel
extends Node2D
## What Remi's feet and his pencil leave in the world, painted and not made of squares: a small cloud where his toes slap down, or a splash on wet ground, and scratches of graphite
## with an orange heart where a blow lands. Takes the place of FxFeel, whose dust and sparks are pixels.
##   var s := CmbScene.make(world, map, {"feel": false, "list": CmbList.open("res://data/hero.json")})
##   var feel := RemiFeel.wear(s.hero, PntSkin.wear(s.hero, "res://art/remi"))        feel.wet = true

const CLOUD: int = 24                      # steps a cloud lives
const DROP: int = 26
const SCRATCH: int = 11
const FIRM: int = 3                        # steps a scratch stands before it goes
const MOST: int = 70
const DUST: Array[Color] = [Color("#8f8266"), Color("#cdbf9a"), Color("#efe3c2")]
const WATER: Array[Color] = [Color("#3f7f86"), Color("#8cc9c4"), Color("#eefaf2")]
const LEAD: Color = Color("#2b2a30")
const HEART: Color = Color("#f08a2c")

var hero: ActBody
var tall: float = 240.0
var wet: bool = false
var tones: Array[Color] = DUST             # of the ground; a place may set its own
var bits: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()


static func wear(who: ActBody, skin: PntSkin) -> RemiFeel:
	var f := RemiFeel.new()
	f.hero = who
	f.tall = skin.tall
	f._dice.seed = 11
	f.top_level = true
	f.z_index = 12
	who.add_child(f)
	who.moved.connect(f._heard)
	if skin is PntFrogSkin:
		(skin as PntFrogSkin).slapped.connect(f._slapped)
	if ActJuice.current != null:
		ActJuice.current.numbers = false
		ActJuice.current.painter = f._juice
	return f


func _slapped(_side: String, at: Vector2) -> void:
	cloud(Vector2(at.x, hero.drawn_at().y), 0.7, -float(hero.facing))


func _heard(what: String, _how: Dictionary) -> void:
	var feet := hero.drawn_at()
	match what:
		"start": cloud(feet - Vector2(0.10 * tall * hero.facing, 0), 0.9, -float(hero.facing))
		"skid": cloud(feet + Vector2(0.28 * tall * hero.facing, 0), 1.0, float(hero.facing))
		"jump": cloud(feet, 0.9, 0.0)
		"land":
			cloud(feet - Vector2(0.14 * tall, 0), 1.0, -1.0)
			cloud(feet + Vector2(0.14 * tall, 0), 1.0, 1.0)


func _juice(what: String, at: Vector2, weight: int, dir: Vector2) -> void:
	if what == "hit":
		scratch(at, weight, dir)
	else:
		cloud(at, 0.6, dir.x)


## A cloud of a few soft lumps that roll away to one side, or drops if the ground is wet.
func cloud(at: Vector2, much: float, to: float) -> void:
	for i in (5 if wet else 7):
		var r := tall * 0.080 * much * _dice.randf_range(0.7, 1.35)
		var way := Vector2(to * _dice.randf_range(0.2, 1.0) + _dice.randf_range(-0.35, 0.35), -_dice.randf_range(0.15, 0.6))
		if wet:
			bits.append({"kind": "drop", "at": at + Vector2(0, -2), "v": Vector2(way.x * 0.011, -_dice.randf_range(0.010, 0.022)) * tall, "r": r * 0.22, "age": 0, "lives": DROP, "turn": 0.0})
		else:
			bits.append({"kind": "cloud", "at": at + Vector2((i - 2.0) * to * r * 0.55 + way.x * r * 0.5, -r * _dice.randf_range(0.15, 0.6)), "v": way * tall * 0.0062, "r": r * (1.0 - 0.09 * i), "age": -i / 3, "lives": CLOUD, "turn": _dice.randf() * TAU})
	while bits.size() > MOST:
		bits.pop_front()


## Lines of a pencil that fly apart from where the blow landed.
func scratch(at: Vector2, weight: int, dir: Vector2) -> void:
	var n := 4 + 2 * weight
	at += dir.normalized() * tall * 0.22         # inside the foe, so no line crosses his own face
	for i in n:
		var a := dir.angle() + (float(i) / (n - 1) - 0.5) * 3.6 + _dice.randf_range(-0.16, 0.16)
		bits.append({"kind": "scratch", "at": at, "v": Vector2.from_angle(a), "r": tall * (0.10 + 0.045 * weight) * _dice.randf_range(0.6, 1.2), "age": 0, "lives": SCRATCH, "turn": _dice.randf_range(-0.2, 0.2)})


func _physics_process(_delta: float) -> void:
	if ActStep.running() and not bits.is_empty():
		for b in bits:
			b.age += 1
			if b.kind == "cloud" and b.age > 0:
				b.at += b.v
				b.v *= 0.90
			elif b.kind == "drop":
				b.at += b.v
				b.v.y += tall * 0.0016
		bits = bits.filter(func(b: Dictionary) -> bool: return b.age < b.lives)
	queue_redraw()


func _draw() -> void:
	for tone in 3:                              # dark under light, all lumps of a cloud together, so they are one shape
		for b in bits:
			if b.kind == "cloud" and b.age > 0:
				_lump(b, tone)
	for b in bits:
		match b.kind:
			"drop": _drop(b)
			"scratch": _scratch(b)


## A lump with an uneven edge that opens and then crumbles from its middle outwards.
func _lump(b: Dictionary, tone: int) -> void:
	var u: float = float(b.age) / b.lives
	var r: float = b.r * (0.45 + 0.95 * sqrt(u)) * [1.0, 0.80, 0.46][tone] * (1.0 - 0.5 * smoothstep(0.6, 1.0, u))
	var mid: Vector2 = b.at + Vector2(-0.10, -0.16) * b.r * tone
	var edge := PackedVector2Array()
	for i in 14:
		var a: float = TAU * i / 14.0 + b.turn
		edge.append(mid + Vector2(cos(a), sin(a) * 0.62) * r * (1.0 + 0.13 * sin(a * 3.0 + b.turn * 2.0) + 0.07 * sin(a * 5.0 + tone)))
	draw_colored_polygon(edge, Color(tones[tone], [0.32, 0.50, 0.46][tone] * (1.0 - smoothstep(0.22, 1.0, u))))


func _drop(b: Dictionary) -> void:
	var u: float = float(b.age) / b.lives
	var way: Vector2 = (b.v as Vector2).normalized()
	var side: Vector2 = way.orthogonal() * b.r
	var fade := 1.0 - smoothstep(0.7, 1.0, u)
	for tone in 3:
		var k: float = [1.0, 0.72, 0.30][tone]
		var at: Vector2 = b.at - Vector2(0.2, 0.25) * b.r * tone
		draw_colored_polygon([at + way * b.r * 1.3 * k, at + side * k, at - way * b.r * 2.2 * k, at - side * k], Color(WATER[tone], 0.85 * fade))


func _scratch(b: Dictionary) -> void:
	var u: float = float(b.age) / b.lives
	var out: float = 0.35 + 0.65 * (1.0 - pow(1.0 - minf(u * 2.0, 1.0), 2.0))
	var from: float = b.r * (0.22 + 0.7 * smoothstep(0.15, 1.0, u))
	var to: float = b.r * out + from * 0.35
	if to <= from:
		return
	var way: Vector2 = b.v
	var bow: Vector2 = way.orthogonal() * b.r * b.turn
	var fade := 1.0 - smoothstep(float(FIRM) / b.lives, 1.0, u)
	for pass_: Array in [[LEAD, 0.050, 0.9], [HEART, 0.024, 0.95]]:
		var wide: float = b.r * pass_[1]
		var a: Vector2 = b.at + way * from
		var c: Vector2 = b.at + way * to
		var m: Vector2 = a.lerp(c, 0.42) + bow
		var side := way.orthogonal() * wide * 1.5
		draw_colored_polygon([a, m + side, c, m - side], Color(pass_[0], pass_[2] * fade))
