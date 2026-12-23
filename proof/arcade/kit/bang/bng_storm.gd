class_name BngStorm
extends MultiMeshInstance2D
## Loose bits for a whole world, in one draw: shells, splinters, plates, clods, drops, sparks. They fall, bounce, come to rest and go. The oldest makes room.
##   BngStorm.on(world).casing(muzzle, Vector2(-1.4, -2.6))                 a shell out of the gun; px a step
##   BngStorm.on(world).bit("plate", place, Vector2(2, -4), Color("#c9a67c"))   shard, splinter, plate, clod, cartridge too
##   BngStorm.on(world).spark(place, Vector2(3, -2))    drop(place, speed)
##   BngStorm.on(world).burst("metal", place, 56)       what a blast of that kind throws; BngBlast does it by itself
## The screen card works out where each one is. This script looks where the ground is, for each every fourth step, and starts it anew where it bounces.

signal bounced(name: String, place: Vector2, speed: float)

const MOST: int = 600
const LOOKS_AHEAD: int = 4             # steps
const FALL: float = 0.17               # px a step and step in a picture of pixels
const LIVES: Dictionary = {"casing": 260, "cartridge": 320, "shard": 120, "splinter": 110, "plate": 260, "clod": 170, "drop": 60, "spark": 34}
const SPRINGS: Dictionary = {"casing": 0.42, "cartridge": 0.36, "shard": 0.4, "splinter": 0.32, "plate": 0.26, "clod": 0.2, "drop": 0.0, "spark": 0.4}
const FREE: float = 99.0               # as turning speed: it looks where it flies
## name, how many, least and most speed, fan in degrees, colour
const BURSTS: Dictionary = {
	"fuel": [["spark", 14, 2.0, 4.6, -165, -15, ""], ["shard", 9, 1.6, 4.2, -160, -20, "6c5c5c"], ["splinter", 5, 1.6, 3.8, -150, -30, "54464a"]],
	"ground": [["clod", 16, 1.6, 4.6, -135, -45, "a87c54"], ["shard", 7, 1.6, 4.4, -150, -30, "b8a48c"], ["spark", 6, 2.0, 4.0, -160, -20, ""]],
	"air": [["spark", 14, 1.6, 4.0, 0, 360, ""], ["shard", 7, 1.0, 3.4, 0, 360, "7c727a"]],
	"metal": [["spark", 24, 2.0, 5.4, 0, 360, ""], ["shard", 12, 1.4, 4.4, -200, 20, "b8c4cc"], ["plate", 5, 1.4, 3.6, -160, -20, "98a2ac"], ["splinter", 6, 1.6, 4.4, -170, -10, "98a2ac"]],
	"water": [["drop", 26, 1.4, 4.8, -140, -40, "d4f4ff"]],
	"small": [["spark", 7, 1.2, 3.2, 0, 360, ""], ["shard", 4, 0.8, 2.6, -170, -10, "8c8084"]]}

static var NAMES: Array = BngBits.FORMS.keys()           # number of a bit -> its name
static var all: Dictionary = {}        # world -> BngStorm

var pixel: float = 1.0                 # px of one pixel of the picture
var now: int = 0
var _start := PackedVector2Array()
var _speed := PackedVector2Array()
var _born := PackedInt32Array()
var _dies := PackedInt32Array()
var _fall := PackedFloat32Array()
var _kind := PackedByteArray()
var _turn := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _flies := PackedByteArray()        # 1: it still moves
var _tint: PackedColorArray = []
var _next: int = 0
var _land: Array[PackedInt32Array] = [[], [], [], [], []]          # which ones touch something in the next steps
var _full: Dictionary = {}             # a place of 10 x 10 pixels -> the ground in it
var _wide: Dictionary = {}             # a part of the level -> its blocks
var _cell: float = 10.0
var _heard: int = -99
var _dice := RandomNumberGenerator.new()


static func on(world: Node) -> BngStorm:
	var s: BngStorm = all.get(world.get_instance_id())
	if not is_instance_valid(s):
		s = BngStorm.new()
		s._make(is_instance_valid(ActWorld.camera) and ActWorld.camera.smooth)
		all[world.get_instance_id()] = s
		world.add_child(s)
	return s


func _make(smooth: bool) -> void:
	top_level = true
	z_index = 29                                  # behind the fire: it comes out of it
	pixel = ActJuice.unit() * 0.75 if smooth else 1.0
	_cell = 10.0 * pixel
	texture = BngSheet.picture(BngSheet.HOME.path_join("bits_%s.webp" % ("painted" if smooth else "pixel")))
	texture_filter = TEXTURE_FILTER_LINEAR if smooth else TEXTURE_FILTER_NEAREST
	var m := ShaderMaterial.new()
	m.shader = load("res://kit/bang/bng_storm.gdshader")
	m.set_shader_parameter("cells", Vector2(BngBits.TURNS, BngBits.FORMS.size()))
	m.set_shader_parameter("side", BngBits.CELL.pixel * pixel)
	m.set_shader_parameter("pixel", 0.0 if smooth else 1.0)
	m.set_shader_parameter("embers", PackedColorArray(BngKinds.RAMPS.fire.slice(1, 6).filter(func(c: String) -> bool: return c != "ffb038")))
	material = m
	multimesh = MultiMesh.new()
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = MOST
	for a: Variant in [_start, _speed, _born, _dies, _fall, _kind, _turn, _spin, _flies, _tint]:
		a.resize(MOST)
	for i in MOST:
		_dies[i] = -1
		_send(i)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-1e6, -1e6, 2e6, 2e6))


func _exit_tree() -> void:
	all.erase(get_parent().get_instance_id())


func casing(place: Vector2, speed: Vector2, large: bool = false) -> void:
	bit("cartridge" if large else "casing", place, speed)


func spark(place: Vector2, speed: Vector2) -> void:
	bit("spark", place, speed, Color(1, 1, 1, 0.5))


func drop(place: Vector2, speed: Vector2, colour: Color = Color("#d4f4ff")) -> void:
	bit("drop", place, speed, colour)


## Speeds are px a step in the world. Colour below half clear: it glows and cools down, as a spark does. `later`: steps until it is there.
func bit(what: String, place: Vector2, speed: Vector2, colour: Color = Color.WHITE, later: int = 0) -> void:
	var kind := NAMES.find(what)
	if kind < 0:
		return push_error("BngStorm: there is no bit '%s', only %s" % [what, ", ".join(NAMES)])
	var i := _next
	_next = (_next + 1) % MOST
	if later > 0:                                  # so that it is looked at in its first step
		later += posmod(i - now - later, LOOKS_AHEAD)
	_start[i] = place
	_speed[i] = speed
	_born[i] = now + later
	_dies[i] = _born[i] + int(LIVES[what] * _dice.randf_range(0.7, 1.2))
	_fall[i] = FALL * pixel * (0.6 if what == "spark" else 1.0)
	_kind[i] = kind
	_turn[i] = _dice.randf_range(0, BngBits.TURNS)
	_spin[i] = FREE if what in ["spark", "drop"] else speed.x / pixel * _dice.randf_range(0.08, 0.2)
	_tint[i] = colour
	_flies[i] = 1
	_send(i)
	if later == 0:
		_look(i)


func burst(kind: String, place: Vector2, size: float = 64.0) -> void:
	for w: Array in BURSTS.get(kind, []):
		var many := ceili(w[1] * clampf(size / pixel / BngKinds.ALL[kind].size, 0.3, 1.5) * (0.5 if ActJuice.calm else 1.0))
		for i in many:
			var way := Vector2.from_angle(deg_to_rad(lerpf(w[4], w[5], (i + _dice.randf()) / many)))
			var speed := way * _dice.randf_range(w[2], w[3]) * sqrt(size / pixel / BngKinds.ALL[kind].size) * pixel
			if w[6] == "":
				spark(place + way * size * 0.12, speed)
			else:
				bit(w[0], place + way * size * 0.6, speed, Color(w[6]), _dice.randi_range(5, 9))          # out of the fire, not before it


func alive() -> int:
	var n := 0
	for i in MOST:
		n += int(_dies[i] > now)
	return n


func place_of(i: int, step: int = now) -> Vector2:
	var t := step - _born[i]
	return _start[i] + _speed[i] * t + Vector2(0, 0.5 * _fall[i] * t * t)


func _send(i: int) -> void:
	multimesh.set_instance_transform_2d(i, Transform2D(_speed[i], Vector2(_born[i], _fall[i]), _start[i]))
	multimesh.set_instance_color(i, _tint[i])
	multimesh.set_instance_custom_data(i, Color(_kind[i], _turn[i], _spin[i], _dies[i] - _born[i]))


func _physics_process(_delta: float) -> void:
	if not ActStep.running():
		return
	now += 1
	(material as ShaderMaterial).set_shader_parameter("now", float(now))
	if now % 10 == 0:                              # blocks may have moved
		_full.clear()
		_wide.clear()
	var landing := _land[now % 5]
	_land[now % 5] = PackedInt32Array()
	for i in landing:
		if _flies[i]:
			_bounce(i)
	for i in range(now % LOOKS_AHEAD, MOST, LOOKS_AHEAD):
		if _flies[i]:
			if _dies[i] <= now:
				_flies[i] = 0
			else:
				_look(i)


## Is there ground on its way in the next four steps?
func _look(i: int) -> void:
	var t: float = now - _born[i]
	if t < 0.0:
		return
	var from := _start[i]
	var speed := _speed[i]
	var half := _fall[i] * 0.5
	if speed.y + 2.0 * half * t > 14.0 * pixel:            # it fell out of the world
		_dies[i] = now
	var a := t + 2.0
	var b := t + 4.0
	if _near(from.x + speed.x * a, from.y + speed.y * a + half * a * a).is_empty() and _near(from.x + speed.x * b, from.y + speed.y * b + half * b * b).is_empty():
		return
	var before := from + speed * t + Vector2(0, half * t * t)
	for k in range(1, LOOKS_AHEAD + 1):
		t += 1.0
		var then := from + speed * t + Vector2(0, half * t * t)
		if _blocked(before, then):
			if not _blocked(before, before):          # else it was born in the ground: it flies on
				_land[(now + k) % 5].append(i)
			return
		before = then


## Which blocks stand in this part of the level, 8 places wide.
func _blocks(x: float) -> Array:
	if _wide.is_empty():
		for s in ActWorld.solids:
			if s.on:
				var r := s.rect()
				for i in range(floori(r.position.x / _cell / 8.0), floori(r.end.x / _cell / 8.0) + 1):
					if not _wide.has(i):
						_wide[i] = []
					_wide[i].append(s)
		_wide[INF] = []                            # it was built, even if there is none
	return _wide.get(floori(x / _cell / 8.0), [])


## What is in the place of 10 x 10 pixels around this one: its blocks, and null for a map. [] for air.
func _near(x: float, y: float) -> Array:
	var cell := floori(x / _cell) << 20 | floori(y / _cell) & 0xfffff
	var there: Variant = _full.get(cell)
	if there != null:
		return there
	var side := ceili(_cell)
	var r := Rect2i(floori(floorf(x / _cell) * _cell), floori(floorf(y / _cell) * _cell), side, side)
	var full := []
	for s: Variant in _blocks(x):
		if is_instance_valid(s) and (s as ActSolid).rect().intersects(r):
			full.append(s)
	if ActWorld.maps.any(func(m: ActMap) -> bool: return m.solid(r) or m.touches(r, ActMap.ONE_WAY) or m.touches(r, ActMap.LADDER)):
		full.append(null)
	_full[cell] = full
	return full


func _blocked(from: Vector2, to: Vector2) -> bool:
	var there := _near(to.x, to.y)
	if there.is_empty() and floori(from.y / _cell) == floori(to.y / _cell):
		return false
	var x := floori(to.x)
	var y := floori(to.y)
	var above := floori(from.y)
	for what: ActSolid in there:
		if what == null:
			if ActWorld.maps.any(func(m: ActMap) -> bool: return m.solid(Rect2i(x, y, 1, 1))):
				return true
		elif is_instance_valid(what) and not what.one_way and what.on and what.rect().has_point(Vector2i(x, y)):
			return true
	if y > above:                                  # shelves only stop what falls
		for what: ActSolid in there if floori(from.y / _cell) == floori(to.y / _cell) else there + _near(to.x, from.y):
			if what == null:
				for row in range(above + 1, y + 1):
					if ActWorld.maps.any(func(m: ActMap) -> bool: return m.one_way(row, x, x + 1)):
						return true
			elif is_instance_valid(what) and what.one_way and what.on:
				var r := what.rect()
				if r.position.y > above and r.position.y <= y and r.position.x <= x and r.end.x > x:
					return true
	return false


## Now it touches: it starts anew from here, slower, or stays.
func _bounce(i: int) -> void:
	var from := place_of(i, now - 1)
	var to := place_of(i)
	var speed := _speed[i] + Vector2(0, _fall[i] * (now - _born[i]))
	var what: String = NAMES[_kind[i]]
	var spring: float = SPRINGS[what] * _dice.randf_range(0.7, 1.2)
	bounced.emit(what, to, speed.length())
	if what == "casing" and now - _heard > 5 and SndBox.has("casing"):
		_heard = now
		SndBox.play("casing", to, 0.2)
	if spring == 0.0:
		_dies[i] = now
	elif _blocked(from, Vector2(to.x, from.y)) and not _blocked(from, Vector2(from.x, to.y)):          # a wall
		speed.x *= -0.5
		to = from
	else:
		if speed.y > 0.0:
			var y := floorf(from.y)
			while y < to.y + 1.0 and not _blocked(Vector2(to.x, y - 1.0), Vector2(to.x, y)):
				y += 1.0
			to.y = y - 0.01
		else:
			to = from
		speed = Vector2(speed.x * 0.62, -speed.y * spring)
	var rests := absf(speed.y) < 0.55 * pixel and to.y > from.y - 1.0
	_turn[i] = roundf((_turn[i] + _spin[i] * (now - _born[i])) / 4.0) * 4.0 if rests else _turn[i] + _spin[i] * (now - _born[i])
	if _spin[i] != FREE:
		_spin[i] = 0.0 if rests else -_spin[i] * _dice.randf_range(0.6, 1.2)
	_dies[i] = maxi(_dies[i], now)
	_start[i] = to - Vector2(0, pixel if rests else 0.0)
	_speed[i] = Vector2.ZERO if rests else speed
	_fall[i] = 0.0 if rests else _fall[i]
	_flies[i] = 0 if rests else 1
	_born[i] = now
	_send(i)
