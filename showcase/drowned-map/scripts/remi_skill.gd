class_name RemiSkill
extends Node2D
## Remi's mana and what he does with it. Each skill is a move of his list (data/hero.json) with something on top; what it costs stands in data/skills.json.
##   L1 held and the stroke, the spark or the leap: his skill 1, 2, 3.   wish = 1 .. 3 does the same, for keys and thumbs.
##   skill.slots = ["wind_dash", "ink_wave", "pencil_slam"]        skill.gain(3)        skill.uses("wind_dash")

signal used(id: String)
signal refused(id: String)                 # not enough mana

const CHORDS: Dictionary = {ActInput.ATTACK: 0, ActInput.SHOOT: 1, ActInput.JUMP: 2}
const OLD: Array[String] = ["wind_dash", "ink_wave", "pencil_slam"]             # these live here, all others in RemiArts
const NOT_FROM: Array[String] = ["dead", "fallen", "thrown", "beetle", "up", "snatched", "hurt", "tongue", "swing", "ledge", "climb"]
const DASH: float = 0.165                  # body heights a step, in the wind
const RISE: Vector2 = Vector2(0.105, 13)   # before the slam: up, body heights a step, and for so many steps
const EARTH: Vector2 = Vector2(2.3, 0.95)  # the wave of earth: how far to each side, how high, body heights
const ROLLS: Vector3 = Vector3(0.090, 46, 1.30)      # the wave of ink: body heights a step, steps it rolls, how high
const INK: Color = Color("#3b3742")
const AIR: Array = [Color("#3b3742"), Color.WHITE, Color.WHITE]          # the bands have no colour, see pnt_frog_stroke.gdshader
const LEAVES: Array = [Color("#7d9a4a"), Color("#a9b45c"), Color("#c98f3c"), Color("#5d7a45")]
const CLODS: Array = [Color("#5a4230"), Color("#7a5a3e"), Color("#40302a")]
const GUSTS: Array = [[0.30, 0.9, 0.16], [0.56, 1.5, 0.24], [0.80, 1.1, 0.20], [1.02, 0.6, 0.13], [0.14, 0.5, 0.10]]          # lines of his wind: how high, how far behind the place he set off from, how large they curl
const MOST_BITS: int = 90

var hero: RemiHero
var mate: NerinMate = null                 # L1 and the roll: she does what he chose for her
var arts: RemiArts = null                 # what the later ones leave behind them
var _move: String = ""                     # the blow of his list that is seen while he casts
var _cast: bool = false
var mana: float = 40.0
var most: float = 100.0
var thrift: float = 0.0
var slots: Array[String] = ["", "", ""]
var wish: int = 0
var _id: String = ""                       # as it is called in the book of who leads
var now: String = ""                       # the one he is in
var _rising: int = 0
var _bands: Array[Dictionary] = []         # {node, at, age, kind, side, done}
var _from: Vector2 = Vector2.ZERO
var _was_held: int = 0
var _quake: bool = false
var _bits: Array[Dictionary] = []          # leaves, clods, drops, blades of grass: {kind, at, v, age, life, turn, spin, size, colour}
var _gusts: Array[Dictionary] = []         # {k, from, to, age, way, goes}
var _cracks: Array[Dictionary] = []
var _pack := ActBatch.new()
var _dice := RandomNumberGenerator.new()
var _shown: bool = false


func _init() -> void:
	top_level = true
	z_index = 12


func gain(n: float) -> void:
	var before := mana
	mana = clampf(mana + n, 0.0, most)
	if before < most and mana >= most:
		SndBox.play("duel_mana_full", hero, 0.0)


func fight_begins() -> void:
	if hero.get("gifts") == null:
		return
	if hero.gifts.has("starts"):
		mana = maxf(mana, most * float(hero.gifts.starts))
	if hero.gifts.has("rises") and hero.guard != null:
		hero.guard.wakes = 1


func cost(id: String) -> float:
	return float(SkillBook.row(id).get("cost", 0)) * (1.0 - thrift)


## In each step, before he does anything else. True: a skill began.
func tries() -> bool:
	var fresh := hero.held & ~_was_held
	_was_held = hero.held
	var which := wish - 1
	wish = 0
	if hero.form != null and hero.held & ActInput.SPECIAL and hero.held & ActInput.AIM and fresh & (ActInput.AIM | ActInput.SPECIAL):
		for bit: int in [ActInput.AIM, ActInput.SPECIAL]:
			if hero.buf.has(bit):
				hero.press(bit)
		if hero.st in ["tongue", "spin"]:                 # one shoulder was a little early: what it began is taken back
			hero.go("stand" if hero.on_floor else "air")
		if hero.form.swaps():
			hero.hushes()                                # and nothing else comes of the two while they are held
		return false
	if mate != null and hero.held & ActInput.SPECIAL and fresh & ActInput.DASH:
		hero.press(ActInput.DASH)
		mate.calls()
		return false
	if which < 0 and hero.held & ActInput.SPECIAL:
		for bit: int in CHORDS:
			if fresh & bit:
				which = CHORDS[bit]
				if slots[which] != "":
					hero.press(bit)                 # it is spent: no stroke and no leap comes of it
	if which < 0 or which >= slots.size() or slots[which] == "":
		return false
	return uses(slots[which])


func uses(id: String) -> bool:
	if now != "" or hero.st in NOT_FROM:
		return false
	if mana < cost(id):
		SndBox.play("duel_no_mana", hero, 0.0)
		refused.emit(id)
		return false
	if arts != null and not arts.may(SkillBook.row(id).get("does", id)):
		SndBox.play("duel_no_mana", hero, 0.0)
		return false
	mana -= cost(id)
	_id = id
	now = SkillBook.row(id).get("does", id)
	hero.forgets()
	if hero.stick.x != 0:
		hero.facing = hero.stick.x
	_from = hero.position
	_quake = false
	if now == "pencil_slam" and hero.on_floor:
		_rising = int(RISE.y)
		hero.go("air")
		hero.on_floor = false
		hero.vel = Vector2(0.0, -RISE.x * float(hero.feel.size.y))
		SndBox.play("duel_slash_1", hero, 0.03)
	else:
		_begins(now)
	used.emit(id)
	return true


func _begins(id: String) -> void:
	hero.go("stand" if hero.on_floor else "air")
	_move = SkillBook.row(_id).move
	_cast = false
	if id == "leaf_step":                       # first he is gone, then he strikes
		arts.begins(id)
		_cast = true
	hero.start_attack(_move)
	if id == "wind_dash":
		SndBox.play("duel_gust", hero, 0.03)
		hero.hurt.safe = maxi(hero.hurt.safe, 26)
		_band("wind", Vector2.ZERO, 0)
		for k in GUSTS.size():
			_gusts.append({"k": k, "from": hero.position, "to": hero.position, "age": 0, "way": hero.facing, "goes": true, "shake": _dice.randf() * TAU})


## After his own step.
func runs() -> void:
	var tall := float(hero.feel.size.y)
	if _rising > 0:
		_rising -= 1
		if hero.st != "air":
			hero.go("air")
		hero.on_floor = false
		hero.vel = Vector2(hero.facing * 0.012, -RISE.x * minf(1.0, _rising / 5.0)) * tall
		hero.hurt.safe = maxi(hero.hurt.safe, 4)
		if _rising == 0:
			_begins(now)
		return
	if arts != null:
		arts.step()
	if now == "":
		return
	if arts != null and arts.holds > 0:
		if now != "thousand_strokes" and hero.st != "attack" and hero.on_floor:
			hero.vel = Vector2.ZERO
		return
	var goes := hero.st == "attack" and hero.attack != null and hero.attack.name == _move
	if now == "pencil_slam" and not _quake and (hero.on_floor or not goes):
		_quake = true
		if hero.on_floor:
			_earth(tall)
	if not goes:
		now = ""
		return
	var t := hero.t - hero.attack.startup
	if t >= 0 and not _cast and not now in OLD:
		_cast = true
		arts.begins(now)
		return
	match now:
		"wind_dash":
			if t >= 0 and t < hero.attack.active:
				hero.move(Vector2(hero.facing * DASH * tall, 0.0))
				hero.vel = Vector2.ZERO
				if t % 2 == 0:
					_throws("leaf", hero.position + Vector2(-hero.facing * 0.2, -_dice.randf_range(0.1, 0.9)) * tall, Vector2(hero.facing * _dice.randf_range(0.004, 0.03), _dice.randf_range(-0.022, 0.004)), 2)
		"ink_wave":
			if t == 0:
				SndBox.play("duel_wave", hero, 0.03)
				for k in 3:
					_band("ink", hero.position + Vector2(hero.facing * (0.45 - 0.34 * k) * tall, 0), hero.facing)
					_bands[-1]["k"] = k


## The ground breaks open to both sides.
func _earth(tall: float) -> void:
	SndBox.play("duel_slam", hero, 0.02)
	ActJuice.shake(0.8)
	var done := {}
	for side: int in [-1, 1]:
		var r := Rect2i(int(hero.position.x + (0.0 if side > 0 else -EARTH.x * tall)), int(hero.position.y - EARTH.y * tall), int(EARTH.x * tall), int((EARTH.y + 0.1) * tall))
		ActBox.strike(ActBox.HERO, r, {"name": "earth", "damage": 14, "knock": side * 3.4 * tall / 60.0, "lifts": 1.15 * tall, "pop": 0.8 * tall, "stun": 46, "freeze": 5, "weight": ActWeight.FINISHER, "cost": 1.0,
			"from": hero, "dir": side, "kind": "blow"}, done)
		for k in 4:
			ActJuice.dust(hero.position + Vector2(side * (0.3 + 0.55 * k) * tall, 0), side * 1.8)
		for k in 11:                               # further out they fly later and lower
			var far := 0.25 + k * 0.17
			var from := hero.position + Vector2(side * far * tall, 0)
			from.y = floor_under(from)
			_throws("clod" if k % 3 else "grass", from, Vector2(side * _dice.randf_range(0.004, 0.020), -_dice.randf_range(0.030, 0.062) * (1.15 - 0.30 * far)), 2, k)
		_band("ring", hero.position, side)
		_cracks.append({"at": hero.position, "side": side, "age": 0, "seed": _dice.randi() % 1000})


func _band(kind: String, at: Vector2, side: int) -> void:
	var node := PntFrogStroke.new()
	node.colours.assign(AIR)
	node.position = at
	node.z_index = -13 if kind == "wind" else 0
	add_child(node)
	_bands.append({"node": node, "at": at, "age": 0, "kind": kind, "side": side, "done": {}})


func _physics_process(_delta: float) -> void:
	if hero == null or not ActStep.running():
		return
	var tall := float(hero.feel.size.y)
	for b in _bands.duplicate():
		b.age += 1
		match b.kind:
			"wind": _wind(b, tall)
			"ink": _rolls(b, tall)
			"ring": _ring(b, tall)
		(b.node as PntFrogStroke).step()
		if b.age > 6 and (b.node as PntFrogStroke).strokes.is_empty():
			b.node.queue_free()
			_bands.erase(b)
	for g in _gusts:
		g.age += 1
		g.goes = g.goes and now == "wind_dash"
		if g.goes:
			g.to = hero.position
	_gusts = _gusts.filter(func(g: Dictionary) -> bool: return g.age < 34)
	for c in _cracks:
		c.age += 1
	_cracks = _cracks.filter(func(c: Dictionary) -> bool: return c.age < 80)
	for b in _bits:
		b.age += 1
		if b.age <= 0:
			continue
		b.at += b.v
		b.turn += b.spin
		b.v.y += {"leaf": 0.0007, "drop": 0.0030, "clod": 0.0030, "grass": 0.0022}[b.kind] * tall
		b.v *= 0.95 if b.kind == "leaf" else 0.99
		if b.v.y > 0.0 and b.kind != "leaf" and b.at.y >= b.floor:
			b.at.y = b.floor
			b.v = Vector2(b.v.x * 0.35, -b.v.y * 0.22) if b.kind == "clod" and b.v.y > 0.02 * tall else Vector2.ZERO
			b.spin *= 0.3
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	var any := not (_bits.is_empty() and _gusts.is_empty() and _cracks.is_empty())
	if any or _shown:
		queue_redraw()
	_shown = any


## A breath of air and a few leaves where he was a moment ago.
func puff(at: Vector2, side: int) -> void:
	var tall := float(hero.feel.size.y)
	_band("ring", at - Vector2(side * 0.2 * tall, 0), -side)
	_throws("leaf", at - Vector2(0, 0.4 * tall), Vector2(-side * 0.02, -0.02), 6)


func _throws(kind: String, at: Vector2, v: Vector2, many: int, later: int = 0) -> void:
	var tall := float(hero.feel.size.y)
	if hero.form != null and hero.form.leads:
		kind = "drop"
	for i in many if not ActJuice.calm else 1:
		if _bits.size() >= MOST_BITS:
			_bits.pop_front()
		var colours: Array = LEAVES if kind in ["leaf", "grass"] else CLODS if kind == "clod" else [Color(0.95, 0.98, 1.0, 0.75), Color(0.86, 0.92, 0.96, 0.6), Color(0.55, 0.62, 0.70, 0.6)]
		_bits.append({"kind": kind, "at": at + Vector2(_dice.randf_range(-0.06, 0.06), _dice.randf_range(-0.05, 0.02)) * tall, "v": v.rotated(_dice.randfn(0.0, 0.22)) * tall * _dice.randf_range(0.75, 1.2), "age": -later, "floor": at.y,
			"life": _dice.randi_range(34, 58), "turn": _dice.randf() * TAU, "spin": _dice.randf_range(-0.22, 0.22), "size": _dice.randf_range(0.6, 1.25) * tall * {"leaf": 0.030, "drop": 0.020, "clod": 0.052, "grass": 0.070}[kind], "colour": colours[_dice.randi() % colours.size()]})


func _light(c: Color) -> Color:
	var skin: Node = hero.get_node_or_null("skin")
	var l: Color = skin.get("over").light if skin != null and skin.get("over") != null else Color.WHITE
	return Color(c.r * l.r, c.g * l.g, c.b * l.b, c.a)


func _draw() -> void:
	var tall := float(hero.feel.size.y)
	for c in _cracks:
		_crack(c, tall)
	for g in _gusts:
		_gust(g, tall)
	for b in _bits:
		if b.age > 0:
			_bit(b)
	_pack.flush(self)


## Lines of a pencil that break open from his feet, and close again.
func _crack(c: Dictionary, tall: float) -> void:
	var u := minf(c.age / 7.0, 1.0)
	var fade := 1.0 - smoothstep(45.0, 80.0, c.age)
	var dice := RandomNumberGenerator.new()
	dice.seed = c.seed
	for line in 3:
		var at: Vector2 = c.at + Vector2(c.side * 0.08 * tall, line * 3.0)
		var n := 9 - line * 2
		for i in int(n * u):
			var next := at + Vector2(c.side * dice.randf_range(0.10, 0.22), 0.0) * tall
			next.y = floor_under(next) + dice.randf_range(-0.004, 0.030) * tall + line * 4.0
			_pack.line(at, next, _light(Color(INK, 0.62 * fade)), tall * 0.014 * (1.0 - i / float(n + 1)))
			at = next


## A gust as one would draw it: a line that swells and thins, and at its old end it curls in.
func _gust(g: Dictionary, tall: float) -> void:
	var row: Array = GUSTS[g.k]
	var way: float = g.way
	var fade := (1.0 - smoothstep(14.0, 34.0, g.age))
	var end: Vector2 = g.to + Vector2(-way * 0.22, -row[0]) * tall
	var begin: Vector2 = g.from + Vector2(-way * row[1], -row[0]) * tall
	begin.x += way * maxf(g.age - 10.0, 0.0) * 0.012 * tall
	var points := PackedVector2Array()
	var r: float = row[2] * tall
	var up := -1.0 if g.k % 2 == 0 else 1.0
	for i in 14:                                  # the curl
		var a := lerpf(5.0, 0.0, i / 13.0)
		var rr := r * lerpf(0.22, 1.0, i / 13.0)
		points.append(begin + Vector2(-way * sin(a) * rr, up * (r - cos(a) * rr)))
	for i in range(1, 13):
		var u := i / 12.0
		points.append(begin.lerp(end, u) + Vector2(0, sin(u * 6.0 + g.shake) * 0.022 * tall))
	for i in points.size() - 1:
		var u := i / float(points.size() - 1)
		var wide := tall * 0.017 * sin(PI * clampf(u * 0.96 + 0.03, 0.0, 1.0)) * 1.5
		_pack.line(points[i], points[i + 1], _light(Color(0.97, 0.98, 0.93, 0.62 * fade)), wide * 2.1)
		_pack.line(points[i] + Vector2(0, wide), points[i + 1] + Vector2(0, wide), _light(Color(0.32, 0.42, 0.40, 0.50 * fade)), wide * 0.6)


func _bit(b: Dictionary) -> void:
	var fade := 1.0 - smoothstep(0.65, 1.0, float(b.age) / b.life)
	var c := _light(Color(b.colour, b.colour.a * 0.95 * fade))
	var way := Vector2.from_angle(b.turn) * float(b.size)
	var side := way.orthogonal()
	match b.kind:
		"leaf":
			var thin := 0.18 + 0.30 * absf(sin(b.age * 0.17 + b.turn))
			_pack.poly(PackedVector2Array([b.at - way, b.at - way * 0.2 + side * thin, b.at + way * 0.6 + side * thin * 0.7, b.at + way * 1.1, b.at + way * 0.4 - side * thin, b.at - way * 0.4 - side * thin * 0.8]), c)
			_pack.line(b.at - way, b.at + way * 1.0, Color(c.darkened(0.35), c.a * 0.8), b.size * 0.10)
		"grass":
			_pack.poly(PackedVector2Array([b.at - way * 0.9 + side * 0.09, b.at + way + side * 0.02, b.at - way * 0.9 - side * 0.09]), c)
		"clod":
			_pack.poly(PackedVector2Array([b.at - way, b.at - way * 0.3 + side * 0.8, b.at + way * 0.7 + side * 0.55, b.at + way * 0.95 - side * 0.2, b.at + way * 0.1 - side * 0.8]), c)
			_pack.poly(PackedVector2Array([b.at - way * 0.6 - Vector2(0, b.size * 0.2), b.at + side * 0.4 - Vector2(0, b.size * 0.25), b.at + way * 0.4 - Vector2(0, b.size * 0.2)]), Color(c.lightened(0.22), c.a * 0.7))
		"drop":
			var d: Vector2 = (b.v as Vector2).limit_length(b.size * 1.6)
			_pack.poly(PackedVector2Array([b.at + d, b.at + side * 0.42, b.at - d.normalized() * b.size * 0.5, b.at - side * 0.42]), Color(c, c.a * 0.85))


func _lays(b: Dictionary, way: Array, weight: int, part: Vector2 = Vector2(0, 1)) -> void:
	var node: PntFrogStroke = b.node
	node.strokes.clear()
	node.stroke(way, 40.0, 0.0, 0, false, weight, INF, part)


## One breath of colour behind him, low and thin.
func _wind(b: Dictionary, tall: float) -> void:
	if now != "wind_dash" or b.age > 24:
		return
	var way := float(hero.facing)
	var from := _from + Vector2(-way * 0.5, -0.48) * tall
	var to := hero.position + Vector2(-way * 0.05, -0.50) * tall
	var out: Array = []
	for i in 15:
		var u := i / 14.0
		var at := from.lerp(to, u) + Vector2(0, sin(u * 4.0) * 0.03 * tall)
		var half_ := 0.30 * tall * (0.15 + 0.85 * smoothstep(0.0, 0.8, u))
		out.append([at + Vector2(0, half_), at - Vector2(0, half_)])
	_lays(b, out, 2)


## Air that is pressed together, seen from the side: a sickle that bulges ahead, from the ground up. rise: how upright it stands.
func _sickle(way: int, high: float, bulge: float, thick: float) -> Array:
	var out: Array = []
	for i in 21:
		var a := lerpf(-1.25, 1.30, i / 20.0)
		var on := Vector2(way * (cos(a) - 0.35) * bulge, -high * 0.5 - sin(a) * high * 0.52)
		var inner := on - Vector2(way * cos(a), -sin(a) * 0.4).normalized() * thick * sin(PI * clampf(0.10 + i / 20.0 * 0.80, 0.0, 1.0))
		out.append([inner, on])
	return out


## The pressure of the slam runs out over the ground to both sides.
func _ring(b: Dictionary, tall: float) -> void:
	if b.age > 13:
		return
	var u := ease(b.age / 13.0, 0.4)
	var far := EARTH.x * 0.80 * tall * u
	b.node.position = Vector2(b.at.x + b.side * far, floor_under(b.at + Vector2(b.side * far, 0)) + 4.0)
	_lays(b, _sickle(b.side, 0.95 * tall * (1.0 - 0.45 * u), 0.55 * tall, (0.70 - 0.30 * u) * tall), 4, Vector2(0.25, 0.97))


## A wall of air that rolls ahead over the ground, three deep. It takes along whom it meets, and leaves and grass with it.
func _rolls(b: Dictionary, tall: float) -> void:
	if b.age > int(ROLLS.y):
		return
	var way: int = b.side
	var k: int = b.k
	var ends := smoothstep(ROLLS.y - 12.0, ROLLS.y, b.age)
	b.at.x += way * ROLLS.x * tall
	b.at.y = floor_under(b.at)
	b.node.position = b.at + Vector2(0, 4)
	b.node.modulate.a = (1.0 - ends) * [1.0, 0.75, 0.5][k]
	var high: float = ROLLS.z * tall * [1.0, 0.84, 0.62][k] * smoothstep(-2.0, 8.0, b.age - k * 2) * (1.0 + 0.04 * sin(b.age * 0.6 + k))
	_lays(b, _sickle(way, high, high * 0.62, high * 0.60), 4 - k, Vector2(0.22, 0.97))
	if k > 0:
		return
	if b.age % 2 == 0:
		_throws("grass" if b.age % 4 else "leaf", b.at + Vector2(way * 0.1 * tall, -0.05 * tall), Vector2(way * _dice.randf_range(0.03, 0.085), -_dice.randf_range(0.010, 0.040)), 2)
		var r := Rect2i(int(b.at.x - 0.45 * tall), int(b.at.y - 1.1 * tall), int(0.9 * tall), int(1.1 * tall))
		for got: Dictionary in ActBox.strike(ActBox.HERO, r, {"name": "ink", "damage": 13, "knock": way * 5.4 * tall / 60.0, "lifts": 0.5 * tall, "pop": 0.4 * tall, "stun": 44, "freeze": 2, "weight": ActWeight.HEAVY, "cost": 1.0,
				"from": hero, "dir": way, "kind": "blow"}, b.done):
			ActJuice.shake(0.25)
			_throws("leaf", got.at, Vector2(way * 0.03, -0.030), 5)
	if ActWorld.solid(Rect2i(int(b.at.x + way * 0.5 * tall) - 4, int(b.at.y - 0.5 * tall), 8, int(0.3 * tall))):
		b.age = int(ROLLS.y)


## The ground under or over a place near his feet: the ledge he stands on if it goes on there, else the way itself, uphill too.
static func floor_under(at: Vector2) -> float:
	for map in ActWorld.maps:
		if map.has_method("stands"):
			var y: float = map.call("stands", at.x, at.y - 60.0)
			if y < at.y + 40.0:
				return y
			var way: float = map.call("way", at.x) if map.has_method("way") else y
			if absf(way - at.y) < 320.0:
				return way
			if y < at.y + 260.0:
				return y
	return at.y
