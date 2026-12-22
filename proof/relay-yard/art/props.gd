class_name Props
extends RefCounted
## Scenery built from code: a ruined tower, trees, rocks, ground and hills. Metres, base at y = 0.

const STONE: Color = Color("#8d8a94")
const MOSS: Color = Color("#6f8052")


## Rings of stones with gaps. The top is broken: the wall is lower on one side.
static func tower(g: Geo, glow: Geo, radius: float, height: float) -> void:
	var ring_h := 0.5
	var rings := int(height / ring_h)
	var count := maxi(10, int(TAU * radius / 0.75))
	for r in rings:
		for i in count:
			var a := TAU * (i + 0.5 * (r % 2)) / count
			var top := height * (0.72 + 0.28 * cos(a - 0.9)) + g.rng.randf_range(-0.5, 0.3)
			var y := (r + 0.5) * ring_h
			var door := absf(angle_difference(a, PI * 0.5)) < 0.65 / radius and y < 2.3
			var window := absf(angle_difference(a, PI * 0.42)) < 0.36 / radius and absf(y - height * 0.58) < 0.55
			if y > top or door or window:
				continue
			var lean := radius * (1.0 - 0.012 * r) + g.rng.randf_range(-0.05, 0.05)
			var basis := Basis(Vector3.UP, -a + PI * 0.5)
			var color := STONE.lerp(MOSS, clampf(0.55 - y / height * 1.3 + g.rng.randf() * 0.35, 0.0, 0.8))
			g.box(Transform3D(basis, Vector3(cos(a) * lean, y, sin(a) * lean)),
				Vector3(TAU * lean / count * 1.02, ring_h * 0.98, 0.5), color, 0.97)
	g.box(Transform3D(Basis(), Vector3(0, 2.55, radius)), Vector3(1.9, 0.4, 0.7), STONE.darkened(0.15))
	var a_window := PI * 0.42
	glow.box(Transform3D(Basis(Vector3.UP, -a_window + PI * 0.5), Vector3(cos(a_window), 0, sin(a_window)) * (radius - 0.3) + Vector3(0, height * 0.58, 0)),
		Vector3(0.85, 1.2, 0.1), Color("#ffb347"))
	# The doorway: firelight low, dark above. Twelve strips of one colour each.
	glow.jitter = 0.0
	for y in 12:
		var c := Color("#ffb45a").lerp(Color("#2a1512"), smoothstep(0.0, 11.0, y))
		glow.box(Transform3D(Basis(), Vector3(0, 0.1 + y * 0.2, radius - 0.5)), Vector3(1.6, 0.2, 0.1), c)
	for i in 14:   # fallen stones
		var a := g.rng.randf_range(0.2, PI - 0.1)
		var d := radius + g.rng.randf_range(0.6, 3.0)
		rock(g, Vector3(cos(a) * d, 0.1, sin(a) * d), g.rng.randf_range(0.18, 0.45), STONE)


static func pine(g: Geo, at: Vector3, height: float, color: Color) -> void:
	var lean := Basis(Vector3(g.rng.randf() - 0.5, 0, g.rng.randf() - 0.5).normalized(), g.rng.randf() * 0.06)
	var t := Transform3D(lean, at)
	g.stick(t * Vector3.ZERO, t * Vector3(0, height * 0.35, 0), height * 0.035, height * 0.025, Color("#4a3730"), 6)
	var layers := 5
	for i in layers:
		var k := float(i) / layers
		var r := height * 0.24 * (1.0 - k * 0.8)
		var turn := t * Transform3D(Basis(Vector3.UP, g.rng.randf() * TAU), Vector3(0, height * (0.18 + 0.66 * k), 0))
		var droop := func(p: Vector3) -> Vector3: return p - Vector3(0, 0.12 * r * absf(sin(atan2(p.z, p.x) * 4.0)) * (p.length() / r), 0)
		g.lathe(turn, [Vector2(r * 0.2, height * 0.03), Vector2(r, 0), Vector2(r * 0.45, height * 0.12), Vector2(0, height * 0.24)], 9, color.lightened(k * 0.18), droop)


static func rock(g: Geo, at: Vector3, r: float, color: Color) -> void:
	var o := Vector3(g.rng.randf(), g.rng.randf(), g.rng.randf()) * 9.0
	var lump := func(p: Vector3) -> Vector3: return p * (0.85 + 0.3 * sin(p.x * 3.1 + o.x) * sin(p.y * 2.7 + o.y) + 0.15 * sin(p.z * 5.0 + o.z))
	g.ball(Transform3D(Basis(Vector3.UP, o.x), at), Vector3(r, r * 0.7, r * 0.9), color, 8, lump)


## Ground from a height function. `paint` gives the colour at (x, z).
static func ground(g: Geo, from: Vector2, to: Vector2, step: float, height: Callable, paint: Callable) -> void:
	var nx := int((to.x - from.x) / step)
	var nz := int((to.y - from.y) / step)
	var at := func(i: int, j: int) -> Vector3:
		var x := from.x + i * step
		var z := from.y + j * step
		return Vector3(x, height.call(x, z), z)
	var normal := func(p: Vector3) -> Vector3:
		return Vector3(height.call(p.x - 0.2, p.z) - height.call(p.x + 0.2, p.z), 0.4, height.call(p.x, p.z - 0.2) - height.call(p.x, p.z + 0.2)).normalized()
	for i in nx:
		for j in nz:
			var p: Array = [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			var n: Array = p.map(normal)
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var mid: Vector3 = (p[t[0]] + p[t[1]] + p[t[2]]) / 3.0
				g.tri(p[t[0]], p[t[1]], p[t[2]], Vector3.UP, g.vary(paint.call(mid.x, mid.z)), [n[t[0]], n[t[1]], n[t[2]]])
				if not g.facet:   # soft colour edges: one colour per corner
					for k in 3:
						var v := g.verts[g.verts.size() - 3 + k]
						g.colors[g.colors.size() - 3 + k] = paint.call(v.x, v.z)


static func grass(g: Geo, at: Vector3, size: float, color: Color) -> void:
	for i in 4:
		var a := g.rng.randf() * TAU
		var side := Vector3(cos(a), 0, sin(a)) * size * 0.09
		var tip := at + Vector3(g.rng.randf_range(-0.4, 0.4), 1.0, g.rng.randf_range(-0.4, 0.4)) * size
		var base := at + Vector3(g.rng.randf_range(-0.15, 0.15), 0, g.rng.randf_range(-0.15, 0.15)) * size
		g.tri(base - side, base + side, tip, Vector3(-side.z, 0.2, side.x), color)
		g.tri(base - side, base + side, tip, Vector3(side.z, 0.2, -side.x), color)
