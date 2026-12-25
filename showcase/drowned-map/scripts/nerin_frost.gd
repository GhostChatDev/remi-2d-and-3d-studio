class_name NerinFrost
extends Node2D
## Who is wet and who is ice. A wet foe drips; frost turns it into a block of ice for a while, and Remi's next real blow breaks the ice and counts double.
## Sparks and drops do not break it. The one who leads is ice only for a moment; who duels is thrown off his balance by the cold instead.
##   frost.wets(foe)        frost.freezes(foe)        frost.is_ice(foe)        frost.broke.connect(...)

signal froze(foe: CmbFoe)
signal broke(foe: CmbFoe)

const BLUE := Color("#bfe9f2")
const DEEP := Color("#3f93ad")
const MOST_BITS: int = 60

var hero: RemiHero
var numbers: Dictionary = {}
var _wet: Dictionary = {}                  # foe -> steps left
var _ice: Dictionary = {}                  # foe -> {left, all, seed, box}
var _cold: Dictionary = {}                 # who duels -> steps until the cold can throw him again
var _bits: Array[Dictionary] = []          # splinters and drops: {at, v, age, life, size, turn, spin, ice}
var _pack := ActBatch.new()
var _dice := RandomNumberGenerator.new()
var _shown: bool = false


func _init() -> void:
	top_level = true
	z_index = 9
	_dice.seed = 23


func _exit_tree() -> void:
	for f: Variant in _ice.keys():
		if is_instance_valid(f):
			_free(f)
	_ice.clear()


func is_wet(f: CmbFoe) -> bool:
	return _wet.has(f)


func is_ice(f: CmbFoe) -> bool:
	return _ice.has(f)


func many_wet() -> int:
	return _wet.size()


func wets(f: CmbFoe, long: int = 420) -> void:
	if f.st != "dead":
		_wet[f] = maxi(long, _wet.get(f, 0))


func freezes(f: CmbFoe) -> bool:
	if f.st == "dead" or _ice.has(f) or f.has_meta("no_ice"):
		return false
	var n: Dictionary = numbers.ice
	if f.duel != null:
		if _cold.has(f) or f.duel.is_kneeling() or f.duel.stop or f.st in ["rise", "dizzy"]:
			return false
		_cold[f] = int(n.duel)
		f.duel.was_answered("cold")
		splash(f.middle(), 14, true)
		froze.emit(f)
		return true
	var long := int(n.wet if _wet.has(f) else n.dry)
	if f is MapFoe and (f as MapFoe).leads():
		long = int(n.leader)
	f.turn = false
	f.vel = Vector2.ZERO
	f.stun_len = 20
	f.go("stun")
	f.set_meta("ice", true)
	_stops(f, true)
	_wet.erase(f)
	_ice[f] = {"left": long, "all": long, "seed": _dice.randi() % 1000}
	if not f.struck.is_connected(_struck):
		f.struck.connect(_struck)
	SndBox.play("duel_ice", f, 0.08)
	splash(f.middle(), 6, true)
	froze.emit(f)
	return true


## It and everything it wears stand still.
func _stops(f: CmbFoe, yes: bool) -> void:
	f.set_physics_process(not yes)
	for c in f.get_children():
		if c is PntSkin or c is MapFoeSkin:
			c.set_physics_process(not yes)


func _free(f: CmbFoe) -> void:
	_stops(f, false)
	f.remove_meta("ice")


## The blow that breaks it. This is told before the foe looks whether it still stands, so what comes on top counts at once.
func _struck(f: CmbFoe, hit: Dictionary, _guarded: bool) -> void:
	if not _ice.has(f) or hit.get("soft", false):
		return
	_ice.erase(f)
	_free(f)
	f.hp -= roundi(float(hit.get("damage", 1)) * (float(numbers.ice.breaks) - 1.0))
	splash(f.middle(), 16, true)
	SndBox.play("duel_ice_breaks", f, 0.06)
	ActJuice.shake(0.35)
	broke.emit(f)


func splash(at: Vector2, many: int, ice: bool) -> void:
	var tall := float(hero.feel.size.y)
	for i in many:
		if _bits.size() >= MOST_BITS:
			_bits.pop_front()
		var way := Vector2.from_angle(_dice.randf_range(-PI, 0.0) if not ice else _dice.randf_range(-PI, PI))
		_bits.append({"at": at + way * tall * _dice.randf_range(0.02, 0.22), "v": way * tall * _dice.randf_range(0.012, 0.042) + Vector2(0, -0.012 * tall), "age": 0, "life": _dice.randi_range(20, 40),
			"size": tall * _dice.randf_range(0.018, 0.050 if ice else 0.028), "turn": _dice.randf() * TAU, "spin": _dice.randf_range(-0.2, 0.2), "ice": ice})


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		for book: Dictionary in [_wet, _cold]:
			for f: Variant in book.keys():
				if not is_instance_valid(f) or f.st == "dead" or book[f] <= 0:
					book.erase(f)
				else:
					book[f] -= 1
		for f: Variant in _ice.keys():
			if not is_instance_valid(f):
				_ice.erase(f)
				continue
			_ice[f].left -= 1
			if _ice[f].left <= 0 or f.st == "dead":
				_ice.erase(f)
				_free(f)
				splash(f.middle(), 5, true)
		var pull := float(hero.feel.size.y) * 0.0022 if is_instance_valid(hero) else 0.5
		for b in _bits:
			b.age += 1
			b.at += b.v
			b.v.y += pull
			b.turn += b.spin
		_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	var any := not (_wet.is_empty() and _ice.is_empty() and _bits.is_empty())
	if any or _shown:
		queue_redraw()
	_shown = any


func _tone(c: Color) -> Color:
	return hero.skill._light(c)


func _draw() -> void:
	if not is_instance_valid(hero):
		return
	for f: Variant in _wet:
		if is_instance_valid(f) and not _ice.has(f):
			_drips(f)
	for f: Variant in _ice:
		if is_instance_valid(f):
			_block(f, _ice[f])
	for b in _bits:
		_bit(b)
	_pack.flush(self)


func _drips(f: CmbFoe) -> void:
	var r := Rect2(f.box())
	for k in 3:
		var u := fposmod(f.steps * 0.022 + k * 0.37, 1.0)
		var at := Vector2(r.position.x + r.size.x * (0.2 + 0.3 * k), r.position.y + r.size.y * (0.25 + 0.75 * u))
		var s := r.size.y * 0.030
		_pack.poly(PackedVector2Array([at + Vector2(0, -s * 2.2), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)]), _tone(Color(0.55, 0.84, 0.92, 0.85 * sin(PI * u))))


## Clear ice with edges: one sees who is in it.
func _block(f: CmbFoe, o: Dictionary) -> void:
	var r := Rect2(f.box())
	var ends := smoothstep(0.0, 45.0, o.left)
	var grows := smoothstep(0.0, 8.0, float(o.all) - float(o.left))
	var trembles := 0.0 if ends >= 1.0 or ActJuice.calm else 2.5 * sin(float(o.left) * 1.7) * (1.0 - ends)
	var mid := r.get_center() + Vector2(trembles, 0)
	if f is MapFoe:
		mid += Vector2(0, (f as MapFoe).depth())
	var half := r.size * Vector2(0.72, 0.66) * (0.7 + 0.3 * grows)
	var edge := PackedVector2Array()
	var n := 9
	for i in n:
		var a := TAU * i / n + 0.35
		var k := 1.0 + 0.16 * sin(i * 2.7 + float(o.seed))
		edge.append(mid + Vector2(cos(a) * half.x, sin(a) * half.y) * k * Vector2(1.10, 1.06))
	for i in n:                                               # it stands on the ground, not in it
		if not f.flies():
			edge[i].y = minf(edge[i].y, r.end.y + 8.0 + (0.0 if not f is MapFoe else (f as MapFoe).depth()))
	_pack.poly(edge, _tone(Color(BLUE, 0.46 * grows)))
	var heart := mid + Vector2(-half.x * 0.22, -half.y * 0.18)
	for i in n:
		var next: Vector2 = edge[(i + 1) % n]
		if i % 2 == 0:
			_pack.poly(PackedVector2Array([edge[i], next, heart]), _tone(Color(Color.WHITE if i < 4 else DEEP, 0.16 * grows)))
		_pack.line(edge[i], next, _tone(Color(1, 1, 1, 0.80 * grows)), 4.0)
		if i % 3 != 1:
			_pack.line(edge[i], edge[i].lerp(heart, 0.82), _tone(Color(1, 1, 1, 0.34 * grows)), 2.0)
	_pack.line(edge[5].lerp(heart, 0.25), edge[6].lerp(heart, 0.25), _tone(Color(1, 1, 1, 0.85 * grows)), 6.0)
	if ends < 1.0:                                            # it cracks before it lets go
		for i in 3:
			_pack.line(heart, edge[(i * 3 + 1) % n], _tone(Color(DEEP, 0.8 * (1.0 - ends))), 3.0)


func _bit(b: Dictionary) -> void:
	var fade := 1.0 - pow(float(b.age) / b.life, 2.0)
	var way := Vector2.from_angle(b.turn) * float(b.size)
	var side := way.orthogonal() * (0.45 if b.ice else 0.8)
	_pack.poly(PackedVector2Array([b.at - way, b.at + side, b.at + way, b.at - side]), _tone(Color(BLUE if b.ice else Color(0.62, 0.86, 0.93), 0.92 * fade)))
	if b.ice:
		_pack.line(b.at - way * 0.8, b.at + way * 0.8, _tone(Color(1, 1, 1, 0.8 * fade)), 2.0)
