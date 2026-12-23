class_name MchPaint
extends RefCounted
## Paints the parts of a machine from data, lit pixels with a dark line (DrwInk), whole, turned, with bent barrels, and broken (MchWound).
##   var look := MchPaint.part(data.parts[0], MchPaint.ramps(data), {"angle": 0.2})      {"image", "middle": where its joint is in the image}
## A shape is a list of strokes, back to front: [word, number of the ramp, numbers, more]. All px, seen from the joint of the part, facing right:
##   poly [x,y, x,y, ...] round     a plate with corners; round: px of its body, 5 as usual        soft: the same with smooth corners
##   tube [x,y,r, x,y,r, ...] "mouth"      a pipe or a barrel, with a collar and a hole at its end
##   ball [x,y,r]    wheel [x,y,r]    lamp [x,y,r]    bolts [x,y, x,y, ...]    seam [x,y, x,y, ...]    slit [x,y,w,h]    grille [x,y,w,h, slats]
##   track [x0,x1,y,r]              a belt with its wheels; it runs with "phase"
##   leg [hip x,y, foot x,y, thigh, shin, bend 1 or -1, r, turn 0..1, stride]              walks with "phase"

const WORDS: Array[String] = ["poly", "soft", "tube", "ball", "wheel", "lamp", "bolts", "seam", "slit", "grille", "track", "leg"]
const PAIRS: Array[String] = ["poly", "soft", "bolts", "seam"]                     # their numbers are x, y, x, y ...


static func ramps(data: Dictionary) -> Array:
	return data.ramps.map(func(r: Array) -> PackedInt32Array: return DrwInk.ramp(r))


## Words: angle (radians), phase 0..1 of a step or a turn of the wheels, bent (radians its pipes give way), out: the lamps are dark, scale,
## room: px around it for plates that will be bent up.
static func part(p: Dictionary, ramps_: Array, words: Dictionary = {}) -> Dictionary:
	var scale: float = words.get("scale", 1.0)
	var box := Rect2()
	for s: Array in p.shape:
		var n: Array = s[2]
		var step := 2 if s[0] in PAIRS else (3 if s[0] == "tube" else n.size())
		for i in range(0, n.size() - 1, step):
			var r := Vector2.ONE * _reach(s, i)
			box = box.merge(Rect2(Vector2(n[i], n[i + 1]) - r, r * 2.0))
			if s[0] in ["slit", "grille"]:
				box = box.expand(Vector2(n[0] + n[2], n[1] + n[3]))
			elif s[0] == "track":
				box = box.expand(Vector2(n[0] - n[3] - 2, n[2] - n[3] - 2)).expand(Vector2(n[1] + n[3] + 2, n[2] + n[3] + 2))
			elif s[0] == "leg":
				box = box.expand(Vector2(n[2] - n[9] - n[7], n[3] + n[7])).expand(Vector2(n[2] + n[9] + n[7], n[3] - 4))
	var turned := Transform2D(words.get("angle", 0.0), Vector2.ZERO).scaled(Vector2.ONE * scale) * box
	if words.get("bent", 0.0) != 0.0:
		turned = turned.grow(maxf(box.size.x, box.size.y) * absf(sin(words.bent)) * scale)
	var room: float = 4.0 + words.get("room", 0.0) * scale
	turned = Rect2(turned.position.floor() - Vector2.ONE * room, turned.size.ceil() + Vector2.ONE * (room * 2.0 + 1.0)).abs()
	var me := MchPaint.new()
	me._ink = DrwInk.new(int(turned.size.x), int(turned.size.y))
	me._to = Transform2D(words.get("angle", 0.0), Vector2.ZERO).scaled(Vector2.ONE * scale)
	me._to.origin = -turned.position
	me._k = scale
	me._words = words
	for s: Array in p.shape:
		me.call("_" + s[0], ramps_[int(s[1])], s[2], s)
	me._ink.outline()
	return {"image": me._ink.image(), "middle": -turned.position}


## For painted games: what pixel art weaves out of two colours melts into the one between them, and every step gets a soft edge.
static func melt(im: Image) -> void:
	var w := im.get_width()
	var old := im.get_data().to_int32_array()
	var out := old.duplicate()
	for y in range(1, im.get_height() - 1):
		for i in range(y * w + 1, y * w + w - 1):
			var c := old[i]
			if c == 0:
				continue
			var a := old[i - 1]
			var b := old[i + 1]
			var d := old[i - w]
			var e := old[i + w]
			if c == a and c == b and c == d and c == e:
				continue
			var woven := int(c != a) + int(c != b) + int(c != d) + int(c != e) > 2 and int(c == old[i - w - 1]) + int(c == old[i - w + 1]) + int(c == old[i + w - 1]) + int(c == old[i + w + 1]) > 1
			var own := 4 if woven else 10
			var n := own
			var red := (c & 255) * own
			var green := (c >> 8 & 255) * own
			var blue := (c >> 16 & 255) * own
			var open := 0
			for to: int in [a, b, d, e]:
				if to == 0:
					open += 1
				else:
					n += 2
					red += (to & 255) * 2
					green += (to >> 8 & 255) * 2
					blue += (to >> 16 & 255) * 2
			if woven:
				for to: int in [old[i - w - 1], old[i - w + 1], old[i + w - 1], old[i + w + 1]]:
					if to != 0:
						n += 1
						red += to & 255
						green += to >> 8 & 255
						blue += to >> 16 & 255
			out[i] = red / n | green / n << 8 | blue / n << 16 | (255 - 45 * open) << 24
	im.set_data(w, im.get_height(), false, Image.FORMAT_RGBA8, out.to_byte_array())


## How far the paint of a stroke goes beyond its point.
static func _reach(s: Array, i: int) -> float:
	return {"tube": float(s[2][i + 2]) + 2.0 if s[0] == "tube" else 0.0, "soft": 3.0, "bolts": 1.0, "seam": 1.0, "leg": 24.0}.get(s[0], float(s[2][2]) + 1.0 if s[0] in ["ball", "wheel", "lamp"] else 0.0)


var _ink: DrwInk
var _to: Transform2D
var _k: float
var _words: Dictionary


func _points(n: Array, step: int = 2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, n.size(), step):
		out.append(_to * Vector2(n[i], n[i + 1]))
	return out


func _lay(outline: PackedVector2Array, ramp: PackedInt32Array, round_: float, how: Dictionary = {}) -> void:
	_ink.part([outline], ramp, round_ * _k, how)


func _disc(at: Vector2, r: float, ramp: PackedInt32Array, round_: float, how: Dictionary = {}) -> void:
	_lay(DrwInk.circle(_to * at, r * _k), ramp, round_, how)


func _poly(ramp: PackedInt32Array, n: Array, s: Array) -> void:
	_lay(_points(n), ramp, s[3] if s.size() > 3 else 5.0)


func _soft(ramp: PackedInt32Array, n: Array, s: Array) -> void:
	var p := _points(n)
	var round_ := PackedVector2Array([p[-1]]) + p + PackedVector2Array([p[0], p[1]])
	_lay(DrwInk.spline(round_, 6).slice(6, 6 * (p.size() + 1)), ramp, s[3] if s.size() > 3 else 9.0)


func _tube(ramp: PackedInt32Array, n: Array, s: Array) -> void:
	var p := _points(n, 3)
	var wide: Array[float] = []
	for i in range(2, n.size(), 3):
		wide.append(n[i] * _k)
	var bent: float = _words.get("bent", 0.0)
	if bent != 0.0:                                # it gives way in the middle of its last piece
		var from := p[-2]
		var knee := from.lerp(p[-1], 0.45)
		p.insert(p.size() - 1, knee)
		p[-1] = knee + (p[-1] - knee).rotated(bent)
		wide.insert(wide.size() - 1, minf(wide[-1], wide[-2]) * 0.72)
	var pipe := PackedVector2Array()
	var back := PackedVector2Array()
	for i in p.size():
		var way := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		pipe.append(p[i] + way.orthogonal() * wide[i])
		back.append(p[i] - way.orthogonal() * wide[i])
	back.reverse()
	_lay(pipe + back, ramp, wide.max() / _k)
	if s.size() > 3 and s[3] == "mouth":
		var way := (p[-1] - p[-2]).normalized()
		var side := way.orthogonal() * (wide[-1] + 1.4 * _k)
		var end := p[-1]
		_lay(PackedVector2Array([end - way * 3.0 * _k + side, end + way * _k + side, end + way * _k - side, end - way * 3.0 * _k - side]), ramp, 3.0, {"lift": 0.12})
		var hole := way.orthogonal() * (wide[-1] - 0.8 * _k)
		_lay(PackedVector2Array([end + hole, end + way * 1.6 * _k + hole, end + way * 1.6 * _k - hole, end - hole]), ramp, 1.0, {"flat": -1.0, "seam": false})


func _ball(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	_disc(Vector2(n[0], n[1]), n[2], ramp, n[2])


func _wheel(ramp: PackedInt32Array, n: Array, s: Array) -> void:
	var at := Vector2(n[0], n[1])
	_disc(at, n[2], DrwInk.ramp(["#100c18", "#262230", "#403a48", "#6a6470"]), n[2] * 0.5)
	_disc(at, n[2] * 0.62, ramp, n[2] * 0.4)
	_disc(at, n[2] * 0.36, ramp, 1.0, {"flat": -0.1})
	for i in 5:
		var a: float = TAU * (i + _words.get("phase", 0.0) * 5.0) / 5.0
		_disc(at + Vector2.from_angle(a) * n[2] * 0.36, maxf(n[2] * 0.12, 0.6), ramp, 1.0, {"flat": -1.0 if s.size() < 4 else 0.9, "seam": false})
	_disc(at, maxf(n[2] * 0.18, 0.8), ramp, 2.0, {"lift": 0.3})


func _lamp(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	var at := Vector2(n[0], n[1])
	var out: bool = _words.get("out", false)
	_disc(at, n[2] + 1.2, DrwInk.ramp(["#14101c", "#3a3444", "#6e6878"]), 2.0)
	_disc(at, n[2], ramp, n[2], {"flat": -1.0 if out else 0.4, "seam": false})
	_disc(at + Vector2(0.25, -0.2) * n[2], n[2] * (0.3 if out else 0.62), ramp, 1.0, {"flat": 0.3 if out else 1.0, "seam": false})


func _bolts(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	for i in range(0, n.size(), 2):
		var at := _to * Vector2(n[i], n[i + 1])
		if _k > 1.5:
			_lay(DrwInk.circle(at, 1.1 * _k), ramp, 1.0)
		else:
			_ink.dot(at + Vector2(0, 1), Color.hex(_swap(ramp[0])).to_html())
			_ink.dot(at, Color.hex(_swap(ramp[-1])).to_html())


static func _swap(abgr: int) -> int:
	return (abgr & 255) << 24 | (abgr >> 8 & 255) << 16 | (abgr >> 16 & 255) << 8 | 255


## The joint of two plates: a dark line, and the edge below it catches the light.
func _seam(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	var p := _points(n)
	for lower: float in [1.0, 0.0]:
		for i in p.size() - 1:
			var side := (p[i + 1] - p[i]).normalized().orthogonal() * 0.55 * _k
			var by := Vector2(0, lower * _k)
			_lay(PackedVector2Array([p[i] + side + by, p[i + 1] + side + by, p[i + 1] - side + by, p[i] - side + by]), ramp, 1.0, {"flat": 0.6 if lower > 0.0 else -1.0, "seam": false})


func _slab(n: Array, x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return _points([n[0] + x, n[1] + y, n[0] + x + w, n[1] + y, n[0] + x + w, n[1] + y + h, n[0] + x, n[1] + y + h])


func _slit(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	_lay(_slab(n, -1, -1, n[2] + 2, n[3] + 2), DrwInk.ramp(["#0c0a14", "#1c1826"]), 1.0, {"flat": -1.0})
	if not _words.get("out", false):
		_lay(_slab(n, 0, 0, n[2], n[3]), ramp, 1.0, {"flat": 0.6, "seam": false})
		_lay(_slab(n, n[2] * 0.55, 0, n[2] * 0.35, n[3]), ramp, 1.0, {"flat": 1.0, "seam": false})


func _grille(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	_lay(_slab(n, 0, 0, n[2], n[3]), ramp, 1.0, {"flat": -1.0})
	for i in int(n[4]):
		_lay(_slab(n, n[2] * (i + 0.25) / n[4], 1, n[2] * 0.5 / n[4], n[3] - 2), ramp, 2.0, {"seam": false})


static func _belt(x0: float, x1: float, y: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 17:
		var a := -PI * 0.5 + PI * i / 8.0 if i < 9 else -PI * 0.5 + PI * (i - 1) / 8.0
		out.append(Vector2(x1 if i < 9 else x0, y) + Vector2.from_angle(a) * r)
	out.append(Vector2(x0, y - r))
	return out


func _track(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	var line := _belt(n[0], n[1], n[2], n[3] + 0.6)
	var all := 0.0
	for i in line.size():
		all += line[i].distance_to(line[(i + 1) % line.size()])
	var teeth := int(all / 4.5)
	var go: float = _words.get("phase", 0.0) * all / teeth * 2.0
	for k in teeth:                                # the teeth run round
		var left := fposmod(all * k / teeth + go, all)
		for i in line.size():
			var b := line[(i + 1) % line.size()]
			var long := line[i].distance_to(b)
			if left <= long and long > 0.0:
				_disc(line[i].lerp(b, left / long), 1.5, ramp, 1.5)
				break
			left -= long
	_lay(_to * _belt(n[0], n[1], n[2], n[3]), ramp, 2.4)
	_lay(_to * _belt(n[0], n[1], n[2], n[3] - 2.4), ramp, 1.0, {"flat": -1.0, "seam": false})
	var many := maxi(int((n[1] - n[0] + 2.0) / (n[3] * 1.75)) + 1, 2)
	for i in many:
		_wheel(ramp, [lerpf(n[0], n[1], float(i) / (many - 1)), n[2] + n[3] * 0.12, n[3] - 3.0], [])


func _leg(ramp: PackedInt32Array, n: Array, _s: Array) -> void:
	var t := fposmod(_words.get("phase", 0.0) + n[8], 1.0)
	var stride: float = n[9] if _words.has("phase") else 0.0
	var hip := Vector2(n[0], n[1])
	var foot := Vector2(n[2] + stride * (1.0 - 4.0 * t if t < 0.5 else 4.0 * t - 3.0), n[3] - (0.0 if t < 0.5 else sin((t - 0.5) * TAU) * stride * 0.9))
	var knee := DrwInk.knee(hip, foot, n[4], n[5], n[6])
	var r: float = n[7]
	_lay(DrwInk.limb(_to * knee, _to * foot, r * 0.95 * _k, r * 0.35 * _k, r * 0.3 * _k), ramp, r)
	_lay(DrwInk.limb(_to * hip, _to * knee, r * 0.8 * _k, r * _k), ramp, r)
	_disc(knee, r * 1.15, ramp, r * 1.15)
	_disc(knee, r * 0.4, ramp, 1.0, {"flat": -1.0, "seam": false})
