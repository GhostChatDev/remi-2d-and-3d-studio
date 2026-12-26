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
var _skin: PntFrogSkin = null
var wet: bool = false
var hers: bool = false                     # Nerin leads: no graphite where her water lands
var tones: Array[Color] = DUST             # of the ground; a place may set its own
var bits: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()
var _pack := ActBatch.new()
var _shown: bool = false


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
		f._skin = skin
		f._skin.slapped.connect(f._slapped)
	if ActJuice.current != null:
		ActJuice.current.numbers = false
		ActJuice.current.painter = f._juice
	return f


func _slapped(_side: String, at: Vector2) -> void:
	var stops: bool = _skin != null and (_skin.moves as PntFrogMoves).run.brake >= 0         # his heels push it before him
	cloud(Vector2(at.x, hero.drawn_at().y), 0.8 if stops else 0.7, float(hero.facing) * (0.6 if stops else -1.0))


func _heard(what: String, _how: Dictionary) -> void:
	var feet := hero.drawn_at()
	match what:
		"start": cloud(feet - Vector2(0.10 * tall * hero.facing, 0), 0.9, -float(hero.facing))
		"jump":
			if _how.get("kind", "") == "air":
				_kick = PntFrogAir.KICKS
			else:
				cloud(feet, 0.9, 0.0)
		"out_of_water":
			splash(feet, 1.0)
		"land":
			cloud(feet - Vector2(0.14 * tall, 0), 1.0, -1.0)
			cloud(feet + Vector2(0.14 * tall, 0), 1.0, 1.0)


func _juice(what: String, at: Vector2, weight: int, dir: Vector2) -> void:
	if what == "hit" and hers:
		splash(at + Vector2(0, tall * 0.1), 0.35 + 0.15 * weight)
	elif what == "hit":
		if _skin != null and (_skin.moves as PntFrogMoves).blow == "stone":      # a full stop: it is the point that hits
			at = PntSolve.seen((_skin.moves as PntFrogMoves).solve.point()) * Vector2(hero.facing, 1) * tall + hero.drawn_at()
			dir = Vector2.UP
			at += Vector2.DOWN * tall * 0.22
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


## Under the feet of the pond leap: a ring as on water, a few drops, and for a moment the faint outline of a lily leaf.
func ring(at: Vector2, much: float = 1.0) -> void:
	bits.append({"kind": "leaf", "at": at, "v": Vector2(hero.facing, 0), "r": tall * 0.40 * much, "age": 0, "lives": 24, "turn": 0.0})
	for i in 2:
		bits.append({"kind": "ring", "at": at + Vector2(0, tall * 0.02 * i), "v": Vector2.ZERO, "r": tall * (0.56 - 0.20 * i) * much, "age": -4 * i, "lives": 32, "turn": _dice.randf() * TAU})
	splash(at, 0.55 * much)


func splash(at: Vector2, much: float) -> void:
	for i in roundi(10 * much):
		var side := _dice.randf_range(-1.0, 1.0)
		bits.append({"kind": "drop", "at": at + Vector2(side * tall * 0.12, 0), "v": Vector2(side * 0.016, -_dice.randf_range(0.010, 0.028)) * tall, "r": tall * _dice.randf_range(0.010, 0.022), "age": 0, "lives": DROP, "turn": 0.0})


## The crash of the great swing: dust to both sides, splinters of wood and lead fly up.
func crash(at: Vector2, much: float) -> void:
	cloud(at, 1.25 * much, 1.0)
	cloud(at, 1.10 * much, -1.0)
	for i in roundi(9 * much):
		var side := _dice.randf_range(-0.8, 1.0) * hero.facing
		bits.append({"kind": "splinter", "at": at, "v": Vector2(side * 0.024, -_dice.randf_range(0.016, 0.044)) * tall, "r": tall * _dice.randf_range(0.018, 0.040), "age": 0, "lives": 30, "turn": _dice.randf() * TAU})


## What his skin knows better than any signal: when his toes kick, when the point of the pencil is on the floor.
func _looks() -> void:
	if _skin == null:
		return
	var m := _skin.moves as PntFrogMoves
	if _kick > 0:
		_kick -= 1
		if _kick == 0:
			ring(hero.drawn_at() + Vector2(-0.08 * tall * hero.facing, -0.02 * tall))
	var on: bool = (m.solve.strikes > 0.9 and m.blow in PntFrogBlow.CRASHES) or (m.blow == "stone" and m._phase == "recovery")
	if on and not _struck:
		var at := PntSolve.seen(m.solve.point()) * Vector2(hero.facing, 1) * tall + hero.drawn_at()
		at.y = hero.drawn_at().y
		crash(at, 1.0 if not _again else 0.5)
		if m.blow == "stone":
			bits.append({"kind": "dot", "at": at + Vector2(0, 0.012 * tall), "v": Vector2.ZERO, "r": tall * 0.21, "lies": _lies(at), "age": 0, "lives": 44, "turn": _dice.randf() * TAU})
		_again = true
	elif not m.blow in PntFrogBlow.CRASHES:
		_again = false
	_struck = on
	if m.blow == "whirligig" and m.life % 5 == 0:         # the wind under him reaches the ground
		var low := float(hero.position.y)
		for i in 9:
			if ActWorld.solid(Rect2i(int(hero.position.x) - 2, int(hero.position.y) + i * int(tall * 0.25), 4, 4)):
				low = hero.position.y + i * tall * 0.25
				for side: float in [-1.0, 1.0]:
					cloud(Vector2(hero.position.x + side * tall * _dice.randf_range(0.2, 0.6), low), 0.55, side)
				break


var _kick: int = 0
var _struck: bool = false
var _again: bool = false


const RESTS: int = 9                       # so many quiet steps on dry ground, then he shakes himself
var drips: int = 0                         # above 0: he was in the water and has not shaken himself yet
var _rests: int = 0


## Out of the water: he leaves wet drops, and as soon as he stands still on dry ground he shakes himself, once.
func _dries() -> void:
	if not hero is RemiHero or _skin == null:
		return
	var he := hero as RemiHero
	if he.in_water:
		drips = 1
		_rests = 0
	elif drips > 0:
		drips += 1
		if drips % 14 == 0 and drips < 200:
			splash(hero.drawn_at() + Vector2(0, -0.2 * tall), 0.12)
		_rests = _rests + 1 if he.st == "stand" and he.on_floor and he.held == 0 else 0
		if _rests >= RESTS:
			drips = 0
			_skin.play("shake")


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		_looks()
		_dries()
	if ActStep.running() and not bits.is_empty():
		for b in bits:
			b.age += 1
			if b.kind == "cloud" and b.age > 0:
				b.at += b.v
				b.v *= 0.90
			elif b.kind == "drop":
				b.at += b.v
				b.v.y += tall * 0.0016
			elif b.kind == "splinter":
				b.at += b.v
				b.v = Vector2(b.v.x * 0.97, b.v.y + tall * 0.0022)
				b.turn += b.v.x * 0.03
		bits = bits.filter(func(b: Dictionary) -> bool: return b.age < b.lives)
	if _shown or not bits.is_empty():
		queue_redraw()
	_shown = not bits.is_empty()


func _draw() -> void:
	for tone in 3:                              # dark under light, all lumps of a cloud together, so they are one shape
		for b in bits:
			if b.kind == "cloud" and b.age > 0:
				_lump(b, tone)
	for b in bits:
		match b.kind:
			"drop": _drop(b)
			"scratch": _scratch(b)
			"ring": _ring(b)
			"dot": _dot(b)
			"leaf": _leaf(b)
			"splinter": _splinter(b)
	_pack.flush(self)


## A lump with an uneven edge that opens and then crumbles from its middle outwards.
func _lump(b: Dictionary, tone: int) -> void:
	var u: float = float(b.age) / b.lives
	var r: float = b.r * (0.45 + 0.95 * sqrt(u)) * [1.0, 0.80, 0.46][tone] * (1.0 - 0.5 * smoothstep(0.6, 1.0, u))
	var mid: Vector2 = b.at + Vector2(-0.10, -0.16) * b.r * tone
	var edge := PackedVector2Array()
	for i in 14:
		var a: float = TAU * i / 14.0 + b.turn
		edge.append(mid + Vector2(cos(a), sin(a) * 0.62) * r * (1.0 + 0.13 * sin(a * 3.0 + b.turn * 2.0) + 0.07 * sin(a * 5.0 + tone)))
	_pack.poly(edge, Color(tones[tone], [0.32, 0.50, 0.46][tone] * (1.0 - smoothstep(0.22, 1.0, u))))


func _drop(b: Dictionary) -> void:
	var u: float = float(b.age) / b.lives
	var way: Vector2 = (b.v as Vector2).normalized()
	var side: Vector2 = way.orthogonal() * b.r
	var fade := 1.0 - smoothstep(0.7, 1.0, u)
	for tone in 3:
		var k: float = [1.0, 0.72, 0.30][tone]
		var at: Vector2 = b.at - Vector2(0.2, 0.25) * b.r * tone
		_pack.poly([at + way * b.r * 1.3 * k, at + side * k, at - way * b.r * 2.2 * k, at - side * k], Color(WATER[tone], 0.85 * fade))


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
		_pack.poly([a, m + side, c, m - side], Color(pass_[0], pass_[2] * fade))


## A ring that opens on water nobody sees: broader before than behind, uneven, light over dark.
func _ring(b: Dictionary) -> void:
	if b.age < 0:
		return
	var u: float = float(b.age) / b.lives
	var r: float = b.r * (0.30 + 0.85 * sqrt(u))
	var fade := 1.0 - smoothstep(0.45, 1.0, u)
	for tone in 3:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var wide: float = b.r * [0.150, 0.100, 0.042][tone] * (1.0 - 0.6 * u)
		for i in 33:
			var a := TAU * i / 32.0
			var k := maxf(wide * (0.75 + 0.45 * sin(a) + 0.35 * sin(a * 3.0 + float(b.turn))), tall * 0.0015)
			var on := Vector2(cos(a), sin(a) * 0.24)
			outer.append(b.at + on * (r + k))
			inner.append(b.at + on * (r - k * 0.5))
		for i in 32:
			_pack.poly([outer[i], outer[i + 1], inner[i + 1], inner[i]], Color(WATER[tone], [0.70, 0.95, 1.0][tone] * fade))


## The full stop he sets on the ground, pressed with a pencil: nearly black in its middle, where he pressed most, grainy at its edge, a small orange heart, a few crumbs of lead. It lies
## as the ground lies.
func _dot(b: Dictionary) -> void:
	var u: float = float(b.age) / b.lives
	var r: float = b.r * smoothstep(-0.05, 0.10, u) * (1.0 + 0.10 * sin(minf(u * 9.0, PI)))
	var fade := 1.0 - smoothstep(0.55, 1.0, u)
	_pack.lies = Transform2D(float(b.get("lies", 0.0)), Vector2(1.0, 0.30), 0.0, b.at)
	var grain := RandomNumberGenerator.new()
	grain.seed = int(float(b.turn) * 1000.0)
	for pass_: Array in [[1.0, 0.30], [0.90, 0.45], [0.78, 0.62], [0.60, 0.80]]:
		var edge := PackedVector2Array()
		for i in 40:
			edge.append(Vector2.from_angle(TAU * i / 40.0) * maxf(r * pass_[0] * grain.randf_range(0.93, 1.05), 1.0))
		_pack.poly(edge, Color(LEAD, pass_[1] * fade))
	for i in 34:                                  # the strokes of the lead go round, and their ends are seen at the edge
		var a := TAU * i / 34.0 + grain.randf_range(-0.1, 0.1)
		var far := r * grain.randf_range(0.74, 1.10)
		_pack.line(Vector2.from_angle(a) * far, Vector2.from_angle(a + grain.randf_range(0.14, 0.34)) * far * grain.randf_range(0.94, 1.04), Color(LEAD, 0.75 * fade), tall * grain.randf_range(0.006, 0.014))
	var heart := PackedVector2Array()
	for i in 18:
		heart.append(Vector2(-0.10, -0.08) * r + Vector2.from_angle(TAU * i / 18.0) * maxf(r * 0.24 * grain.randf_range(0.88, 1.1), 1.0))
	_pack.poly(heart, Color(HEART, 0.95 * fade))
	for i in 9:
		var a := grain.randf_range(0.0, TAU)
		_pack.round(Vector2.from_angle(a) * r * grain.randf_range(1.12, 1.55), tall * grain.randf_range(0.006, 0.014), Color(LEAD, 0.8 * fade))
	_pack.lies = Transform2D.IDENTITY


## How the ground lies there, radians.
func _lies(at: Vector2) -> float:
	var y: Array[float] = []
	for side: float in [-1.0, 1.0]:
		var x := int(at.x + side * tall * 0.2)
		var n := int(at.y - tall * 0.3)
		while n < int(at.y + tall * 0.3) and not ActWorld.solid(Rect2i(x, n, 1, 1)):
			n += 1
		y.append(float(n))
	var lies := atan2(y[1] - y[0], tall * 0.4)
	return lies if absf(lies) < 0.7 else 0.0


## A lily leaf nobody else sees: it carries him for a moment, dips under his toes and is gone. Painted, with its notch and its veins.
func _leaf(b: Dictionary) -> void:
	var u: float = float(b.age) / b.lives
	var fade := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.35, 1.0, u))
	var way: float = (b.v as Vector2).x
	var dips := tall * 0.05 * sin(PI * minf(u * 2.2, 1.0))
	var mid: Vector2 = b.at + Vector2(0, dips)
	for tone in 3:
		var edge := PackedVector2Array()
		for i in 29:
			var a := lerpf(0.30, TAU - 0.30, i / 28.0)
			edge.append(mid + Vector2(cos(a) * way, sin(a) * (0.24 - 0.06 * sin(PI * u))) * b.r * [1.0, 0.95, 0.80][tone] + Vector2(0, [0.016, 0.0, -0.004][tone] * tall))
		edge.append(mid + Vector2(0.12 * way, 0) * b.r)
		_pack.poly(edge, Color([Color("#2f6a4c"), Color("#7dbb7c"), Color("#a5d694")][tone], [0.45, 0.40, 0.30][tone] * fade), mid + Vector2(0.12 * way, 0) * b.r)
	for a: float in [1.1, 2.1, 3.14, 4.2, 5.2]:
		_pack.line(mid + Vector2(0.10 * way, 0) * b.r, mid + Vector2(cos(a) * way, sin(a) * 0.22) * b.r * 0.86, Color("#e6f6cf", 0.45 * fade), tall * 0.006)


func _splinter(b: Dictionary) -> void:
	var u: float = float(b.age) / b.lives
	var way: Vector2 = Vector2.from_angle(b.turn) * float(b.r)
	var side: Vector2 = way.orthogonal() * 0.22
	var fade := 1.0 - smoothstep(0.6, 1.0, u)
	var at: Vector2 = b.at
	_pack.poly([at + way * 1.2, at + side * 1.7, at - way, at - side * 1.7], Color(LEAD, 0.9 * fade))
	_pack.poly([at + way * 0.9, at + side, at - way * 0.7, at - side], Color(HEART, fade))
