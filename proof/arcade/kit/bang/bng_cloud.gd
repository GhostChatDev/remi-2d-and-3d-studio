class_name BngCloud
extends RefCounted
## One throw of a blast: a crowd of balls with bumps on their skin. They roll outward, are lit from inside, cool down from white to smoke.
## The smoke is one cloud: its balls do not shrink, the whole of it gets thin from its edge and tears.
##   var cloud := BngCloud.throw(BngKinds.ALL.fuel, 64, 1)      size: px from the middle to the edge of the picture; the last number: which throw
##   cloud.look(0.4)                                            0..1 of its life: fills cover, heat, light, of for every pixel; BngInk paints them
## Nothing here knows a colour.

const N: int = 128                     # the noise repeats after so many px, a power of 2
const FAR: float = 1.9                 # how far beyond its skin a ball still holds the cloud together, square of its radii
const SUN: Vector3 = Vector3(-0.42, -0.74, 0.53)
const WHOLE: float = 0.66              # so long the smoke is one piece; later it may fall apart
const NONE: float = -1000.0

var kind: Dictionary
var size: int                          # half of the side of the picture
var side: int
var middle: Vector2                    # where it goes off
var ground: int                        # the last row that may be painted
var balls: Array[Dictionary] = []
var cover: PackedByteArray             # 1: something is here
var heat: PackedFloat32Array           # 1 and more white, 0 no fire any more
var light: PackedFloat32Array          # -1..1, of the sun on its skin
var warm: PackedFloat32Array           # heat of the place around, also a little outside of the cloud
var of: PackedByteArray                # 1: earth or dust, that never burned
var free: PackedByteArray              # 1: a streak that flies ahead, it need not hang together with the cloud
var thick: PackedFloat32Array          # how much cloud is behind a pixel
var skin: PackedFloat32Array           # px from the skin of the nearest streak, above 0 inside: for its soft edge
var least: float                       # and how much of it must be there to be seen
var _high: PackedFloat32Array          # the skin, px towards the eye
var _low: PackedFloat32Array           # the same without its bumps
var _soft: float = 0.0                 # how much of the bumps the light does not see

static var _bumps: PackedByteArray     # round bumps, 255 on top of each
static var _tears: PackedByteArray     # soft patches
static var _grain: Texture2D


static func throw(of_kind: Dictionary, size_: int, number: int) -> BngCloud:
	var c := BngCloud.new()
	c.kind = of_kind
	c.size = size_
	c.side = size_ * 2
	c.middle = Vector2(size_, size_ * float(of_kind.get("at", 1.0)))
	c.ground = int(size_ * float(of_kind.floor)) if of_kind.has("floor") else c.side - 2
	_noise()
	var dice := RandomNumberGenerator.new()
	dice.seed = 1000 + number * 77
	for crowd: Dictionary in of_kind.crowds:
		c._crowd(crowd, dice)
	return c


## The same throw again, with room of its own: one for each thread.
func own() -> BngCloud:
	var c := BngCloud.new()
	for word: String in ["kind", "size", "side", "middle", "ground", "balls"]:
		c.set(word, get(word))
	return c


static func _noise() -> void:
	if not _bumps.is_empty():
		return
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.frequency = 0.045
	f.fractal_octaves = 3
	var tears := f.get_seamless_image(N, N)
	tears.convert(Image.FORMAT_L8)
	_tears = tears.get_data()
	f = FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_CELLULAR
	f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	f.cellular_jitter = 0.9
	f.frequency = 0.07
	f.fractal_type = FastNoiseLite.FRACTAL_NONE
	var bumps := f.get_seamless_image(N, N, true)          # turned round: the middle of a cell is high
	bumps.convert(Image.FORMAT_L8)
	_bumps = bumps.get_data()


## The same noise as a picture, for the painted look: red round bumps, green soft patches.
static func grain() -> Texture2D:
	if _grain == null:
		_noise()
		var both := PackedByteArray()
		both.resize(N * N * 2)
		for i in N * N:
			both[i * 2] = _bumps[i]
			both[i * 2 + 1] = _tears[i]
		_grain = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RG8, both))
	return _grain


func _crowd(w: Dictionary, dice: RandomNumberGenerator) -> void:
	var n: int = w.n
	var round_: bool = kind.get("loop", false)
	for i in n:
		var place := i if not round_ else i * 7 % n
		var u := (place + dice.randf()) / n       # spread evenly, or a throw has a hole
		var a := deg_to_rad(lerpf(w.fan[0], w.fan[1], u))
		var way := Vector2(cos(a), sin(a) * w.get("tall", 1.0))
		var born: float = w.get("from", 0.0) + dice.randf_range(0.0, w.get("late", 0.0)) if not round_ else (i + dice.randf()) / n
		balls.append({"way": way * dice.randf_range(w.far[0], w.far[1]) * (1.0 - w.get("peak", 0.0) * absf(2.0 * u - 1.0)) * size, "r": dice.randf_range(w.r[0], w.r[1]) * size, "born": born,
			"grow": w.get("grow", 0.12), "small": w.get("small", 0.35), "rise": dice.randf_range(0.7, 1.1) * w.get("rise", 0.0) * size,
			"fall": w.get("fall", 0.0) * size, "wide": w.get("wide", 0.0), "z": (dice.randf_range(-1.0, 1.0) * w.get("deep", 0.15) + w.get("z", 0.0)) * size,
			"hot": w.hot + dice.randf_range(-0.12, 0.12), "cool": w.cool * dice.randf_range(0.8, 1.25), "gone": w.get("gone", 9.0),
			"tail": w.get("tail", 0), "step": w.get("step", 0.0045), "breaks": w.get("breaks", 9.0), "tongue": w.get("tongue", false), "root": w.get("root", 0.85 if w.get("tongue", false) else 0.4), "of": w.get("of", 0), "free": int(w.get("free", false)), "fade": w.get("fade", false), "off": Vector2(dice.randf(), dice.randf()) * N, "roll": dice.randf_range(0.35, 0.65)})


## Where a ball is at time k: x, y, radius, age. No radius: not there.
func _place(b: Dictionary, k: float) -> Vector4:
	var t: float = k - b.born
	if kind.get("loop", false):
		t = fposmod(t, 1.0)
	if t < 0.0 or t >= b.gone:
		return Vector4.ZERO
	var g := 0.86 * (1.0 - pow(1.0 - minf(t / b.grow, 1.0), 3.0)) + 0.14 * sqrt(t)
	var at: Vector2 = middle + b.way * g * Vector2(1.0 + b.wide * t, 1.0) + Vector2(0, t * t * b.fall - pow(t, 1.3) * b.rise)
	at.x += sin((k - t * 1.3) * TAU) * t * kind.get("sway", 0.0) * size          # a column bends, and the bend climbs up it
	var r: float = b.r * lerpf(b.small, 1.0, g) * (1.0 + 0.25 * t)
	if b.gone < 9.0 and not b.fade:
		r *= pow(1.0 - t / b.gone, 0.9 if b.tongue else 0.5)
	return Vector4(at.x, at.y, r, t)


func look(k: float) -> void:
	_high = _fresh(NONE)
	heat = _fresh(0.0)
	thick = _fresh(0.0)
	skin = _fresh(NONE)
	light = _fresh(0.0)
	of = PackedByteArray()
	of.resize(side * side)
	free = of.duplicate()
	for b in balls:
		var p := _place(b, k)
		var age: float = p.w if p.z > 0.0 else k - b.born          # its head may be gone already
		var tip := lerpf(0.3, 1.0, minf(age / 0.2, 1.0)) if b.free and b.root > 1.0 else 1.0          # a streak is a pointed spike first, and a comet then
		p.z *= tip
		if p.z > 0.6:
			_ball(p, b, 1.0)
		var broken := maxf((age - b.breaks) / (1.0 - minf(b.breaks, 0.99)), 0.0)          # 0 a whole finger, 1 only drops
		var last := p
		var root: float = b.root if b.root <= 1.0 or b.tongue else lerpf(b.root, 0.5, minf(age / (b.breaks if b.breaks < 9.0 else 0.16), 1.0))          # a jet stands on a wide foot until it leaves the ground
		for j: int in b.tail:                     # a finger: smaller ones on the way it came
			var q := _place(b, k - (j + 1) * b.step)
			q.z *= lerpf(tip, root, (j + 1.0) / b.tail)
			if broken > 0.0:                      # holes come into it and grow, each drop goes its own way
				var own := fposmod(j * 0.618 + b.off.x, 1.0)
				q.z *= 1.0 - 0.4 * broken if own > broken * 1.5 + 0.15 else 0.0
				q.x += (own - 0.6) * broken * size * 0.3
			if q.z > 0.6:
				last = last if last.z > 0.0 else q
				var gap := Vector2(q.x - last.x, q.y - last.y).length()
				var more := 1 if broken > 0.0 else clampi(ceili(gap / maxf(q.z * 0.8, 1.0)), 1, 8)          # a fast one leaves no gaps in its streak
				for m in more:
					_ball(last.lerp(q, (m + 1.0) / more), b, 1.0 + 0.04 * j)
			last = q
	_cut(k)
	_shade(k)


func _fresh(value: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(side * side)
	a.fill(value)
	return a


func _ball(p: Vector4, b: Dictionary, older: float) -> void:
	var r := p.z
	var reach := r * sqrt(FAR) + 2.0 * float(b.free)
	var now: float = b.hot - pow(p.w * older, 0.66) * b.cool
	var mine: int = b.of
	var alone: int = b.free
	var much: float = 1.0 if not b.fade else 1.6 * (1.0 - p.w / b.gone)
	var fine := minf(r * 1.7, 24.0)               # px of the noise from its middle to its edge: a small ball has fewer bumps
	var roll: Vector2 = b.off - (b.way as Vector2).normalized() * b.roll * p.w * N + Vector2(4096, 4096)
	var ou := roll.x
	var ov := roll.y
	var z0: float = b.z
	var inv := 1.0 / r
	var flows: bool = kind.get("flows", false)
	var x0 := maxi(ceili(p.x - reach), 1)
	var x1 := mini(floori(p.x + reach), side - 2)
	for y in range(maxi(ceili(p.y - reach), 1), mini(floori(p.y + reach), ground) + 1):
		var dy := (y - p.y) * inv
		var i := y * side + x0
		for x in range(x0, x1 + 1):
			var dx := (x - p.x) * inv
			var rr := dx * dx + dy * dy
			if alone:
				skin[i] = maxf(skin[i], (0.96 - sqrt(rr)) * r)
			if rr < FAR:
				var soft := 1.0 - rr / FAR
				if alone == 0:
					thick[i] += soft * soft * much
				var bend := 1.0 + 0.35 * rr       # the skin runs away at the edge of a ball
				var n := _bumps[(int(dy * bend * fine + ov) & 127) << 7 | (int(dx * bend * fine + ou) & 127)] * 0.00392
				if flows:                         # water: long folds that run down, no knobs
					n = clampf(_tears[(int(y * 0.35 + ov) & 127) << 7 | (int(x * 1.9 + ou) & 127)] * 0.0062 - 0.3, 0.0, 1.0)
				else:
					n = n * (2.0 - n) * (0.5 + 0.0045 * _tears[(int(dy * 9.0 + ov * 0.5) & 127) << 7 | (int(dx * 9.0 + ou * 0.5) & 127)])
				var edge := 0.52 + 0.6 * n
				if rr < edge:
					var h := sqrt(1.0 - rr / edge)
					var z := z0 + (h * 0.8 + n * 0.45) * r
					if z > _high[i]:
						_high[i] = z
						heat[i] = now + 0.55 * (h - 0.6) + (n - 0.7) * 0.5
						of[i] = mine
						free[i] = alone
			i += 1


## Which pixels are cloud: where it is thick enough, less and less from its edge inward. Until WHOLE it is the largest piece alone, without small holes.
func _cut(k: float) -> void:
	var from: float = kind.get("thin", 2.0)
	var t := clampf((k - from) / maxf(1.0 - from, 0.01), 0.0, 1.0)
	least = lerpf(0.5, 2.6, t * t)
	var tear := lerpf(0.25, 4.5, t)
	var up := int(k * (N if kind.get("loop", false) else 40))          # the holes climb with the smoke
	cover = PackedByteArray()
	cover.resize(side * side)
	var column: float = kind.get("column", 0.0)
	var foot: float = kind.get("foot", 0.0)
	for i in side * side:
		if thick[i] > 0.3:
			if column > 0.0:                      # the higher the more torn
				var high := maxf(1.0 - i / side / middle.y, 0.0)
				tear = lerpf(0.25, 6.0, high * high)
				thick[i] -= high * high * high * 1.6
			thick[i] -= (_tears[((i / side + up) & 127) << 7 | (i % side) & 127] * 0.00392 - 0.42) * tear
			if foot > 0.0 and i / side > ground + 0.5 - foot * pow((i % side - middle.x) / size * 3.0, 2.0) * size:
				thick[i] = 0.0                    # below it is round, for it burns on anything
			cover[i] = int(thick[i] > least)
	if k < kind.get("whole", WHOLE) and not kind.get("loop", false):
		_one_piece()
	for i in side * side:
		if free[i]:
			cover[i] = 1


func _one_piece() -> void:
	var piece := PackedInt32Array()               # number of the piece a pixel belongs to
	piece.resize(side * side)
	var best := 0
	var most := 0
	var number := 0
	for start in side * side:
		if cover[start] == 0 or piece[start] > 0:
			continue
		number += 1
		piece[start] = number
		var way := PackedInt32Array([start])
		var i := 0
		while i < way.size():
			for to: int in [way[i] - 1, way[i] + 1, way[i] - side, way[i] + side]:
				if cover[to] and piece[to] == 0:
					piece[to] = number
					way.append(to)
			i += 1
		if way.size() > most:
			most = way.size()
			best = number
	for i in side * side:
		if cover[i] and piece[i] != best:
			cover[i] = 0


func _shade(k: float) -> void:
	var late := clampf(k * 2.2 - 0.35, 0.0, 1.0) if not kind.get("loop", false) else 0.2
	var low := _blur(_high, 3)
	warm = _blur(heat, 4)
	var sun := SUN.normalized()
	var column: float = kind.get("column", 0.0)
	_soft = column
	_low = low
	for y in range(1, side - 1):
		for i in range(y * side + 1, y * side + side - 1):
			if cover[i] == 0:
				continue
			var z := _high[i]
			if z == NONE:                          # between two balls: one looks deep into it, or it is only its edge
				z = low[i] - 5.0
				heat[i] = warm[i] + 0.25 * late * clampf(thick[i] - least - 0.6, -0.6, 1.0)
			var deep := clampf((low[i] - z) * 0.16, -0.6, 1.0)
			heat[i] += deep * lerpf(-0.45, 0.55, late)          # first the skin is hot, later what lies under it
			var gx := clampf((_skin(i - 1, z) - _skin(i + 1, z)) * 0.5, -2.5, 2.5)
			var gy := clampf((_skin(i - side, z) - _skin(i + side, z)) * 0.5, -2.5, 2.5)
			light[i] = (gx * sun.x + gy * sun.y + sun.z) / sqrt(gx * gx + gy * gy + 1.0) - deep * 0.75 + clampf(warm[i], 0.0, 0.4) * 0.35 + column * ((middle.y - y) / side - 0.4)


func _skin(i: int, z: float) -> float:
	var h := _high[i] if _high[i] != NONE else z - 2.0
	return h if _soft == 0.0 else lerpf(h, maxf(_low[i], z - 6.0), _soft)


## The mean of what is there within r px. Two passes of running sums.
func _blur(a: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var sum := _fresh(0.0)
	var n := _fresh(0.0)
	for y in side:
		var s := 0.0
		var c := 0
		for x in side + r:
			var i := y * side + x
			if x < side and cover[i] and _high[i] != NONE:
				s += a[i]
				c += 1
			i -= 2 * r + 1
			if x > 2 * r and cover[i] and _high[i] != NONE:
				s -= a[i]
				c -= 1
			if x >= r:
				sum[i + r + 1] = s
				n[i + r + 1] = c
	var out := _fresh(0.0)
	for x in side:
		var s := 0.0
		var c := 0.0
		for y in side + r:
			if y < side:
				s += sum[y * side + x]
				c += n[y * side + x]
			if y > 2 * r:
				s -= sum[(y - 2 * r - 1) * side + x]
				c -= n[(y - 2 * r - 1) * side + x]
			if y >= r:
				out[(y - r) * side + x] = s / maxf(c, 1.0)
	return out
