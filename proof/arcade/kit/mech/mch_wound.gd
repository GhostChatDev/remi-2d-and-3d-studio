class_name MchWound
extends RefCounted
## What a machine has been through, on its finished picture: bites torn out of the plates, open holes with broken ribs in them, plates bent in and up, soot; at
## last burnt all over. The same number gives the same wounds, and more wounds are the old ones and new ones.
##   var places := MchWound.places(image, middle, 7, 6)         where the plates give way, first to last; 7: which part
##   MchWound.tear(image, middle, places.slice(0, 3), ramps)     the first three; `angle`: when the picture is a turned one
##   MchWound.burn(image, 7)                                     black and rusty

const HOLLOW: int = 0xff1a1014                     # colours as abgr: the dark inside,
const RIB: Array[int] = [0xff382c34, 0xff685660, 0xffa09488]                      # its ribs from dark to light,
const LINE: int = 0xff200b17                       # the line round everything, as in DrwInk
const EMBER: Array[int] = [0xff2838a8, 0xff2878f8, 0xff60d0ff]
const BURNT: Array[String] = ["0e0a12", "1a151c", "29222a", "3b3238", "57494a", "7a6660"]
const RUST: Array[String] = ["1c1014", "321a18", "4e281e", "713c26", "945636", "b07848"]


## Every wound: x and y from the joint, how large. Two of three at the edge, the third in the middle of the plates; rather high up, far from each other.
## `seen`: the same piece of the whole machine; then only places that other parts do not hide count. `grain`: how many times larger than px art it is drawn.
static func places(im: Image, middle: Vector2, number: int, many: int, seen: Image = null, grain: int = 1) -> Array[Vector3]:
	var w := im.get_width()
	var own := im.get_data().to_int32_array()
	var all := own if seen == null else seen.get_data().to_int32_array()
	var deep := _depth(own, w)
	var rim := deep if seen == null else _depth(all, w)
	var area := deep.size() - deep.count(0)
	var edge := PackedInt32Array()
	var inner := PackedInt32Array()
	for i in deep.size():
		if own[i] != 0 and own[i] == all[i]:
			if rim[i] == 2:
				edge.append(i)
			elif deep[i] > 7 and rim[i] > 7:
				inner.append(i)
	var out: Array[Vector3] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 131
	for n in many if not edge.is_empty() else 0:
		var from := inner if n % 3 == 2 and not inner.is_empty() else edge
		var at := Vector2.ZERO
		var best := -INF
		for turn in 9:
			var i := from[dice.randi() % from.size()]
			var p := Vector2(i % w, i / w)
			var far := 40.0
			for t in out:
				far = minf(far, Vector2(t.x, t.y).distance_to(p - middle))
			if far - p.y * 0.3 > best:
				best = far - p.y * 0.3
				at = p - middle
		out.append(Vector3(at.x, at.y, clampf(sqrt(area) * dice.randf_range(0.17, 0.24), 2.6, 32.0 * grain) * (0.75 if from == inner else 1.0)))
	return out


static func tear(im: Image, middle: Vector2, wounds: Array[Vector3], ramps: Array, angle: float = 0.0, hot: bool = false, grain: int = 1) -> void:
	var w := im.get_width()
	var px := im.get_data().to_int32_array()
	var deep := _depth(px, w)
	var area := deep.size() - deep.count(0)
	var tones := {}                                # colour -> [darker, darkest, lightest]
	for r: PackedInt32Array in ramps:
		for i in r.size():
			tones[r[i]] = [r[maxi(i - 1, 0)], r[0], r[-1]]
	for p in wounds:
		var dice := RandomNumberGenerator.new()
		dice.seed = int(p.x * 71.0 + p.y * 13.0)
		_bite(px, w, deep, middle + Vector2(p.x, p.y).rotated(angle), p.z, dice, tones, hot, grain)
	_crumbs(px, w, area / 12)
	_line(px, w, deep)
	im.set_data(w, im.get_height(), false, Image.FORMAT_RGBA8, px.to_byte_array())


## How many px a pixel is away from the outside.
static func _depth(px: PackedInt32Array, w: int) -> PackedInt32Array:
	var deep := PackedInt32Array()
	deep.resize(px.size())
	for i in px.size():
		deep[i] = 0 if px[i] == 0 else (1 if i < w or i % w == 0 else mini(deep[i - 1], deep[i - w]) + 1)
	for i in range(px.size() - 1, -1, -1):
		if deep[i] > 0:
			deep[i] = 1 if i + w >= px.size() or i % w == w - 1 else mini(deep[i], mini(deep[i + 1], deep[i + w]) + 1)
	return deep


static func _bite(px: PackedInt32Array, w: int, deep: PackedInt32Array, at: Vector2, r: float, dice: RandomNumberGenerator, tones: Dictionary, hot: bool, grain: int) -> void:
	var torn: Array[float] = []                    # how far it goes to each side
	for i in 11:
		torn.append(r * (dice.randf_range(0.95, 1.3) if i % 2 else dice.randf_range(0.6, 0.95)))
	var thick := maxi(grain, roundi(r / 9.0))      # px of a third of a rib: the larger the hole, the thicker what stands in it
	var ribs := dice.randi_range(0, 6)
	var stumps: Array[float] = []                  # how far each rib still reaches: they broke at different heights
	for i in 32:
		stumps.append(dice.randf_range(0.25, 1.0))
	var h := px.size() / w
	var out := Vector2.ZERO                        # where the outside is, from here
	for i in 16:
		var p := (at + Vector2.from_angle(TAU * i / 16.0) * r).round()
		if p.x < 0.0 or p.y < 0.0 or p.x >= w or p.y >= h or deep[int(p.y) * w + int(p.x)] == 0:
			out += Vector2.from_angle(TAU * i / 16.0)
	var plate: Array = tones.get(px[clampi(int(at.y), 0, h - 1) * w + clampi(int(at.x), 0, w - 1)], [RIB[1], RIB[0], RIB[2]])
	for y in range(maxi(int(at.y - r * 2.4), 0), mini(int(at.y + r * 2.4), h - 1) + 1):
		for x in range(maxi(int(at.x - r * 2.4), 0), mini(int(at.x + r * 2.4), w - 1) + 1):
			var i := y * w + x
			if px[i] == 0:
				continue
			var v := Vector2(x, y) - at
			var a := fposmod(v.angle(), TAU) / TAU * 11.0
			var d := v.length() / lerpf(torn[int(a) % 11], torn[(int(a) + 1) % 11], fposmod(a, 1.0))
			var own: Array = tones.get(px[i], [px[i], LINE, RIB[2]])
			if d < 0.86:
				var rib := posmod(x / thick + ribs, 8)
				if deep[i] < r * (stumps[(x / thick + ribs) / 8 % 32] if rib < 3 else 0.92):
					px[i] = 0
				elif rib < 3 and deep[i] < r * 1.05:                   # a rib stands out of the hole
					px[i] = [RIB[0], RIB[2], RIB[1]][rib]
				elif rib == 0 or posmod(y / thick + ribs, 9) == 0:
					px[i] = RIB[0]
				else:
					var spark := hash(Vector2i(x / grain, y / grain)) & 31          # as large as the grain
					px[i] = HOLLOW if not hot or spark > 2 else EMBER[spark]
			elif d < 1.06:                                    # the torn edge: below the hole it catches the light
				px[i] = own[2] if v.y > 0.1 * r else own[1]
			elif d < 1.35:
				px[i] = (tones.get(own[0], own) as Array)[0]
			elif d < 1.55 or d < 1.9 and (x + y) % 2 == 0:
				px[i] = own[0]
	if out.length() > 1.0:                         # on one side the plate is bent in over the hole, on the other a little up
		out = out.normalized()
		var up := [-1.0, 1.0][dice.randi() % 2] as float
		for side: float in [-1.0, 1.0]:
			var way := out.rotated(side * PI * 0.5)
			var root := r * 0.7
			while root < r * 1.6 and _empty(px, w, at + way * root - out * 2.0):
				root += 1.0
			if root < r * 1.6:
				var long := minf(r * 0.42, 6.0 * grain) if side == up else r * 0.6
				_flap(px, w, at + way * (root + r * 0.12) - out * (1.0 + r * 0.1), (out * 0.8 - way * 0.6 if side == up else -way * 0.75 - out * 0.65) * long, r * 0.26, plate)


static func _empty(px: PackedInt32Array, w: int, at: Vector2) -> bool:
	var i := int(at.y) * w + int(at.x)
	return at.x < 0.0 or at.x >= w or i < 0 or i >= px.size() or px[i] == 0


## A strip of plate that was bent outward: it gets thin, and one edge of it shines.
static func _flap(px: PackedInt32Array, w: int, from: Vector2, way: Vector2, wide: float, plate: Array) -> void:
	var long := way.length()
	var dir := way / long
	var reach := int(long + wide) + 1
	for y in range(maxi(int(from.y) - reach, 0), mini(int(from.y) + reach, px.size() / w - 1) + 1):
		for x in range(maxi(int(from.x) - reach, 0), mini(int(from.x) + reach, w - 1) + 1):
			var v := Vector2(x, y) - from
			var along := v.dot(dir)
			var across := v.cross(dir)
			var half := wide * (1.0 - along / long)
			if along > -1.0 and along < long and absf(across) < half + 1.0 and (px[y * w + x] == 0 or absf(across) < half):
				px[y * w + x] = LINE if absf(across) >= half or along > long - 1.5 else (plate[2] if across * signf(dir.x + 0.01) > half * 0.45 else plate[0])


## What hangs on nothing any more falls off, if it is small.
static func _crumbs(px: PackedInt32Array, w: int, small: int) -> void:
	var seen := PackedByteArray()
	seen.resize(px.size())
	for start in px.size():
		if px[start] == 0 or seen[start]:
			continue
		var piece := PackedInt32Array([start])
		seen[start] = 1
		var i := 0
		while i < piece.size():
			for to: int in [piece[i] - 1, piece[i] + 1, piece[i] - w, piece[i] + w]:
				if to >= 0 and to < px.size() and px[to] != 0 and seen[to] == 0:
					seen[to] = 1
					piece.append(to)
			i += 1
		if piece.size() < small:
			for at in piece:
				px[at] = 0


## Where something is gone, the rest gets its dark line again.
static func _line(px: PackedInt32Array, w: int, deep: PackedInt32Array) -> void:
	for i in range(w, px.size() - w):
		if px[i] != 0 and px[i] != RIB[1] and px[i] != RIB[2] and deep[i] > 1 and (px[i - 1] == 0 or px[i + 1] == 0 or px[i - w] == 0 or px[i + w] == 0):
			px[i] = LINE


static func burn(im: Image, number: int, grain: int = 1) -> void:
	var patches := FastNoiseLite.new()
	patches.seed = number
	patches.frequency = 0.07 / grain
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.0:
				var n := patches.get_noise_2d(x, y)
				var ramp := RUST if n > 0.22 else BURNT
				im.set_pixel(x, y, Color(ramp[clampi(int((c.get_luminance() * 1.1 + n * 0.12) * 6.5 + 0.2), 0, 5)]))


## What falls on its belly gets a flat foot: the rows below, where only a tip would touch the floor, are gone.
static func crush(im: Image) -> void:
	var used := im.get_used_rect()
	for y in range(used.end.y - 1, used.position.y, -1):
		var there := 0
		for x in range(used.position.x, used.end.x):
			there += int(im.get_pixel(x, y).a > 0.0)
		if there > used.size.x * 0.3:
			return
		im.fill_rect(Rect2i(0, y, im.get_width(), 1), Color.TRANSPARENT)


## Which part of the outline is another one: pixels that only one of them has, against those of the first.
static func changed(a: Image, b: Image) -> float:
	var one := a.get_data()
	var two := b.get_data()
	var there := 0
	var other := 0
	for i in range(3, one.size(), 4):
		there += int(one[i] > 0)
		other += int((one[i] > 0) != (two[i] > 0))
	return float(other) / maxi(there, 1)
