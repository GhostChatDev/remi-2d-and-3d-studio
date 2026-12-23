class_name BngInk
extends RefCounted
## Makes pictures of a BngCloud.
##   BngInk.picture(cloud, 7, BngKinds.ramps_of("fuel"))     hard pixels in the colours of the ramps, with a dark line where the fire is out
##   BngInk.data(cloud, 7)                                   for painted games: red is heat, green light, blue earth, and how thick it is in
##                                                           alpha. bng_paint.gdshaderinc gives it colours and a soft edge, at any size


## 0..1 of its life in the middle of a picture. The first is the flash.
static func time_of(kind: Dictionary, frame: int) -> float:
	var all := 0.0
	var at := 0.0
	for i: int in kind.steps.size():
		if i == frame:
			at = all + kind.steps[i] * 0.5
		all += kind.steps[i]
	return at / all if kind.get("loop", false) else (maxf(at - 1.0, 0.3) if kind.has("flash") else at + 1.5) / (all + 1.5)


static func picture(c: BngCloud, frame: int, ramps: Array) -> Image:
	c.look(time_of(c.kind, frame))
	var tones := tones_of(c)
	if frame < 2 and c.kind.has("flash"):
		var star := _flash(c, frame == 0)
		for i in tones.size():
			if star[i] > 0.0:
				tones[i] = (1 if star[i] > 0.4 else (3 if star[i] > 0.14 else 4)) if frame == 0 else (3 if star[i] > 0.5 else 4)
			elif frame == 0:
				tones[i] = 0
	return paint(tones, c.side, ramps)


## Tones to colours. 0 nothing, 1-8 fire, 9-13 smoke, 14-18 earth, 19-21 the lines: round fire, smoke, earth.
static func paint(tones: PackedByteArray, side: int, ramps: Array) -> Image:
	var all := PackedInt32Array([0])
	for colour: String in ramps[0] + ramps[1] + ramps[2].slice(0, 5) + [ramps[0][7], ramps[1][4], ramps[2][4]]:
		all.append(Color(colour).to_abgr32())
	var out := PackedInt32Array()
	out.resize(tones.size())
	for i in tones.size():
		out[i] = all[tones[i]]
	return Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func tones_of(c: BngCloud) -> PackedByteArray:
	var tones := PackedByteArray()
	tones.resize(c.side * c.side)
	for i in tones.size():
		if c.cover[i] == 0:
			continue
		var lit := c.light[i]
		if c.of[i] == 1:
			tones[i] = 14 + clampi(int(2.9 - lit * 2.6), 0, 4)
		elif c.heat[i] > 0.1:
			tones[i] = 1 + clampi(int((1.12 - c.heat[i]) * 7.6 - (lit - 0.4)), 0, 7)
		else:
			tones[i] = 9 + clampi(int(2.9 - lit * 2.6), 0, 4)
	_calm(tones, c.side)
	if not c.kind.has("column") and not c.kind.has("bare"):                   # thin smoke has no line round it, it would be a stone
		_line(tones, c)
	return tones


## A pixel that is like none of its four neighbours takes what most of them are.
static func _calm(tones: PackedByteArray, side: int) -> void:
	for turn in 2:
		for y in range(1, side - 1):
			for i in range(y * side + 1, y * side + side - 1):
				var own := tones[i]
				var a := tones[i - 1]
				var b := tones[i + 1]
				var c := tones[i - side]
				var d := tones[i + side]
				if own != a and own != b and own != c and own != d:
					tones[i] = a if a == b or a == c or a == d else (b if b == c or b == d else (c if c == d else (maxi(a, b) if own else 0)))


## The dark line round it, in the colour of what it goes round. What is white hot has none.
static func _line(tones: PackedByteArray, c: BngCloud) -> void:
	var side := c.side
	var old := tones.duplicate()
	for y in range(1, c.ground + 1):
		for i in range(y * side + 1, y * side + side - 1):
			if old[i] == 0:
				var next := maxi(maxi(old[i - 1], old[i + 1]), maxi(old[i - side], old[i + side]))
				if next > 2:
					tones[i] = 19 if next < 9 else (20 if next < 14 else 21)


## The flash: spikes of uneven length out of a white middle. In the second picture only their ends fly round the young ball. 1 in the middle of
## a spike, 0 at its edge and outside.
static func _flash(c: BngCloud, first: bool) -> PackedFloat32Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(c.balls[0].off.x * 1000.0)
	var fan: Array = c.kind.flash
	var many := 9 if fan[1] - fan[0] < 300 else 13
	var spikes: Array[Vector3] = []               # its end, and half its width
	for i in many:
		var way := Vector2.from_angle(deg_to_rad(lerpf(fan[0], fan[1], (i + dice.randf_range(0.2, 0.8)) / many))) * c.size * dice.randf_range(0.5, 0.92)
		spikes.append(Vector3(way.x, way.y, c.size * dice.randf_range(0.09, 0.15) * (1.0 if first else 0.55)))
	var core := c.size * 0.36
	var star := PackedFloat32Array()
	star.resize(c.side * c.side)
	for y in range(1, c.ground + 1):
		for x in range(1, c.side - 1):
			var v := Vector2(x, y) - c.middle
			var best := maxf(core - v.length(), 0.0) / core if first else 0.0
			for s in spikes:
				var way := Vector2(s.x, s.y)
				var along := v.dot(way) / way.length_squared()
				if along > (0.0 if first else 0.5) and along < 1.0:
					best = maxf(best, 1.0 - absf(v.cross(way)) / way.length() / (s.z * (1.0 - along) + 0.001))
			star[y * c.side + x] = best
	return star


static func data(c: BngCloud, frame: int) -> Image:
	c.look(time_of(c.kind, frame))
	var star := _flash(c, frame == 0) if frame < 2 and c.kind.has("flash") else PackedFloat32Array()
	var ring := _grow(c)
	var out := PackedByteArray()
	out.resize(c.side * c.side * 4)
	for i in c.side * c.side:
		var warm := c.heat[i]
		var there := clampf((c.thick[i] - c.least) * 0.25 + 0.5, 0.0, 1.0) if c.cover[i] else 0.0
		if ring[i] > 0:                            # the edge ends three px beyond the cloud, also where a loose piece of it was taken away
			there = clampf((c.thick[i] - c.least) * 0.25 + 0.5, 0.0, 0.5 - 0.09 * ring[i]) if c.thick[i] > 0.0 else 0.0
		if c.skin[i] > -2.0:
			there = maxf(there if c.free[i] == 0 else 0.0, clampf(0.5 + c.skin[i] * 0.3, 0.0, 1.0))
		if frame == 0 and not star.is_empty():
			there = 0.0
		if not star.is_empty() and star[i] > 0.0:
			there = maxf(there, 0.5 + star[i])
			warm = maxf(warm, 0.8 + star[i])
		out[i * 4] = int(clampf((warm + 0.4) / 1.8, 0.0, 1.0) * 255.0)
		out[i * 4 + 1] = int(clampf(c.light[i] * 0.5 + 0.5, 0.0, 1.0) * 255.0)
		out[i * 4 + 2] = c.of[i] * 255
		out[i * 4 + 3] = int(minf(there, 1.0) * 15.0) * 17          # few steps: a small file
	return Image.create_from_data(c.side, c.side, false, Image.FORMAT_RGBA8, out)


## Carries heat, light and earth three px beyond the cloud, so that its soft edge has the colour of what it is the edge of. Which ring a pixel is in.
static func _grow(c: BngCloud) -> PackedByteArray:
	var ring := PackedByteArray()
	ring.resize(c.side * c.side)
	for i in ring.size():
		c.of[i] = c.of[i] if c.cover[i] else 0
	var known := c.cover.duplicate()
	for turn: int in [1, 2, 3]:
		var next := known.duplicate()
		for y in range(1, c.side - 1):
			for i in range(y * c.side + 1, y * c.side + c.side - 1):
				if known[i]:
					continue
				var n := 0
				var heat := 0.0
				var light := 0.0
				for to: int in [i - 1, i + 1, i - c.side, i + c.side]:
					if known[to]:
						n += 1
						heat += c.heat[to]
						light += c.light[to]
						c.of[i] = maxi(c.of[i], c.of[to])
				if n > 0:
					next[i] = 1
					ring[i] = turn
					c.heat[i] = heat / n
					c.light[i] = light / n
		known = next
	return ring
