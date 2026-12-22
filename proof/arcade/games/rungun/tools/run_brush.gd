extends SprCanvas
## The brush for machines, fire and things of this game: SprCanvas plus shaded plates, balls, bolts and explosions.
## Colours are places in PAL. A ramp is a list of places from light to dark.

const PAL: Array[String] = [
	"15121c", "ffffff", "fff6c8", "ffe06a", "ffb038", "f87828", "d84a24", "982c28", "5a2030",      # 0 line, 1..8 fire
	"e4ecec", "b4c4cc", "8498a8", "5c6e84", "3e4a62", "282e44",                                   # 9..14 steel
	"d4dc90", "a0ac64", "708048", "4c5a3a", "303a30",                                             # 15..19 olive
	"ffe890", "f0b840", "c08030", "8a5028", "583028",                                             # 20..24 brass
	"ff8c70", "e44440", "a82c3c", "681e34",                                                       # 25..28 red
	"d0c4c0", "9c9090", "6c6470", "484454", "302c3c",                                             # 29..33 smoke
	"e0b078", "b07c4c", "7c5038", "50322c",                                                       # 34..37 wood
	"e8fcff", "a0dcf0", "58a8d0", "34709c", "24446c",                                             # 38..42 water
	"f8f0e0", "d8c8b0", "e8a0c0", "a05890", "70e0b0", "2c8c78"]                                   # 43 cloth, 44, 45 pink, 46, 47 green, 48

const STEEL: Array = [9, 10, 11, 12, 13, 14]
const OLIVE: Array = [15, 16, 17, 18, 19]
const BRASS: Array = [20, 21, 22, 23, 24]
const RED: Array = [25, 26, 27, 28]
const WOOD: Array = [34, 35, 36, 37]
const DARK: Array = [12, 13, 14, 0]
const WATER: Array = [38, 39, 40, 41, 42]


static func palette() -> PackedColorArray:
	return SprPalette.colors(PAL)


static func make(width: int, height: int, p_seed: int = 1) -> SprCanvas:
	var c: SprCanvas = (load("res://games/rungun/tools/run_brush.gd") as GDScript).new(width, height, p_seed)
	c.solid_sides = true
	return c


## A sheet of armour: light upper edge, dark lower edge, dots between the tones, bolts in the corners.
func plate(x: int, y: int, wide: int, high: int, ramp: Array, bolts: bool = true) -> void:
	var mid: int = ramp[ramp.size() / 2 - (1 if ramp.size() > 4 else 0)]
	var low: int = ramp[mini(ramp.find(mid) + 1, ramp.size() - 1)]
	rect(x, y, wide, high, mid)
	dots(x, y + high / 2, wide, high - high / 2, low, 0.5)
	rect(x, y + high - maxi(high / 5, 1), wide, maxi(high / 5, 1), low)
	rect(x, y, wide, 1, ramp[0])
	rect(x, y, 1, high, ramp[maxi(ramp.find(mid) - 1, 0)])
	rect(x + wide - 1, y, 1, high, ramp[-1])
	rect(x, y + high - 1, wide, 1, ramp[-1])
	if bolts and wide > 8 and high > 7:
		for p: Vector2i in [Vector2i(2, 2), Vector2i(wide - 4, 2), Vector2i(2, high - 4), Vector2i(wide - 4, high - 4)]:
			put(x + p.x, y + p.y, ramp[0])
			put(x + p.x + 1, y + p.y + 1, ramp[-1])


## A ball or a dome with its light at the upper left. cut: only what is above this y.
func ball(cx: float, cy: float, r: float, ramp: Array, squash: float = 1.0, cut: float = 9999.0) -> void:
	for y in range(floori(cy - r * squash), mini(ceili(cy + r * squash), ceili(cut)) + 1):
		for x in range(floori(cx - r), ceili(cx + r) + 1):
			var v := Vector2((x + 0.5 - cx) / r, (y + 0.5 - cy) / (r * squash))
			if v.length_squared() < 1.0 and y < cut:
				var z := sqrt(1.0 - v.length_squared())
				var lit := clampf(0.5 - (v.x * 0.45 + v.y * 0.75 - z * 0.45) * 0.62, 0.0, 0.999)
				var place := (1.0 - lit) * ramp.size()
				var band := mini(int(place), ramp.size() - 1)
				put(x, y, ramp[mini(band + 1, ramp.size() - 1)] if dot(x, y, clampf((place - band - 0.45) * 1.8, 0.0, 1.0)) else ramp[band])


## A dark line round everything painted so far.
func outline(c: int = 0) -> void:
	var old := px.duplicate()
	for y in h:
		for x in w:
			if old[y * w + x] == 0:
				if (x > 0 and old[y * w + x - 1] > 0) or (x < w - 1 and old[y * w + x + 1] > 0) or (y > 0 and old[(y - 1) * w + x] > 0) or (y < h - 1 and old[(y + 1) * w + x] > 0):
					put(x, y, c)


## Holes, soot and bare metal: what a machine looks like after many hits.
func wreck(amount: float, bare: int = 24) -> void:
	for i in int(w * h * 0.0026 * amount) + 2:
		var p := Vector2i(rng.randi() % w, rng.randi() % h)
		if at(p.x, p.y) == NONE:
			continue
		var r := rng.randf_range(1.5, 4.0 + 2.0 * amount)
		for y in range(int(p.y - r), int(p.y + r) + 1):
			for x in range(int(p.x - r), int(p.x + r) + 1):
				var d := Vector2(x - p.x, y - p.y).length() / r
				if d < 1.0 and x >= 0 and x < w and at(x, y) != NONE:
					if d < 0.45:
						put(x, y, 0)
					elif dot(x, y, 1.1 - d):
						put(x, y, bare if d < 0.7 else 33)


## A lamp or a hole with light in it.
func lamp(cx: float, cy: float, r: float, on: bool = true, ramp: Array = [2, 3, 4, 6]) -> void:
	disc(cx, cy, r + 1.0, 0)
	if on:
		ball(cx, cy, r, ramp)
		put(int(cx - r * 0.4), int(cy - r * 0.4), 1)
	else:
		disc(cx, cy, r, 32)
		put(int(cx - r * 0.4), int(cy - r * 0.4), 31)


## One frame of an explosion, k 0..1. many = clouds in it, r = its radius in px when it is biggest.
## White flash, then yellow and orange clouds that swell, get a red and dark edge, turn to smoke, rise and fall apart.
func blast(cx: float, cy: float, r: float, k: float, many: int = 13) -> void:
	if k < 0.07:
		disc(cx, cy, r * 0.62, 3)
		disc(cx, cy, r * 0.5, 1)
		return
	var grow := 1.0 - pow(1.0 - minf(k / 0.45, 1.0), 2.4)
	var clouds: Array[Dictionary] = []
	for i in many:
		var a := TAU * i / many + rng.randf_range(-0.3, 0.3)
		var far := (0.25 + 0.75 * rng.randf()) if i % 3 else 0.12
		var own := clampf(k * rng.randf_range(0.85, 1.25), 0.0, 1.0)
		clouds.append({"at": Vector2(cx, cy) + Vector2(cos(a), sin(a) * 0.86) * r * 0.66 * far * grow + Vector2(0, -own * own * r * 0.42), "k": own,
			"r": r * rng.randf_range(0.30, 0.46) * (0.35 + 0.75 * grow) * (1.0 - 0.45 * clampf((own - 0.6) / 0.4, 0.0, 1.0))})
	clouds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.k > b.k)
	for c in clouds:
		_cloud(c.at.x, c.at.y, c.r + 1.2, c.k, 0)
	for c in clouds:
		_cloud(c.at.x, c.at.y, c.r, c.k, 1)
	for c in clouds:
		_cloud(c.at.x - c.r * 0.16, c.at.y - c.r * 0.2, c.r * 0.72, c.k, 2)
	for c in clouds:
		_cloud(c.at.x - c.r * 0.28, c.at.y - c.r * 0.34, c.r * 0.42, c.k, 3)
	if k > 0.62:                 # the smoke falls apart in dots
		for y in h:
			for x in w:
				if not dot(x, y, 1.0 - (k - 0.62) / 0.42):
					put(x, y, NONE)


## The four tones of a cloud at its age: edge, body, light, core.
const AGES: Array = [[5, 4, 3, 1], [6, 5, 4, 2], [7, 6, 5, 3], [8, 7, 6, 4], [33, 8, 7, 5], [33, 32, 31, 7], [33, 32, 31, 30], [32, 31, 30, 29]]


func _cloud(x: float, y: float, r: float, k: float, tone: int) -> void:
	disc(x, y, maxf(r, 0.6), AGES[mini(int(k * AGES.size()), AGES.size() - 1)][tone])
