class_name RigDress
extends RefCounted
## Clothes that lie on the body or hang from it: lapels, belts, coat tails, scarf, capelet, armour plates.

const B := preload("res://kit/rig/rig_bones.gd")

var s: RigSkin
var look: Dictionary
var m: RigMesh
var k: float


static func build(skin: RigSkin) -> void:
	var d := RigDress.new()
	d.s = skin
	d.look = skin.look
	d.m = skin.mesh
	d.k = skin.bones.size
	d._front()
	d._belt()
	d._capelet()
	d._plates()
	for c: RigTails.Chain in RigTails.plan(skin.look, skin.bones):
		if c.name.begins_with("belt"):
			d._ribbon(c, 0.021, d.s.col("belt_color"))
		elif c.name.begins_with("scarf"):
			d._ribbon(c, 0.048, d.s.col("scarf_color"))
		elif c.name == "hair":
			d._hair(c)
	d._coat()


## Open front with a collar band, crossed front, or straps.
func _front() -> void:
	var trim: Color = s.col("top_trim", s.col("top_color").darkened(0.25))
	var loose: float = float(look.get("loose", 0.0)) + 0.010
	var vee: float = look.get("vee", 0.0)
	var top: String = look.get("top", "shirt")
	if vee > 0.0:
		var waist: float = float(look.get("waist_y", 1.02)) + 0.015
		for side: float in [-1.0, 1.0]:
			var pts: Array = [[-PI / 2.0 - side * 0.05, 1.475], [-0.5 if side > 0.0 else PI + 0.5, 1.468], [0.25 if side > 0.0 else PI - 0.25, 1.452]]
			var low: float = 1.44 - vee
			for i in 7:
				var y: float = lerpf(1.42, low, i / 6.0)
				var x: float = clampf((y - low) * 0.36 / 0.17, 0.0, 0.7)
				pts.append([PI / 2.0 - side * (asin(x) + 0.02), y])
			if low > waist + 0.03:
				pts.append([PI / 2.0 + side * 0.10, lerpf(low, waist, 0.5)])
				pts.append([PI / 2.0 + side * 0.22, waist])
			s.band(pts, 0.019 * float(look.get("collar", 1.0)), 0.0055, trim, loose + (0.003 if side > 0.0 else 0.0))
	elif top == "shirt" or top == "hoodie":
		var pts: Array = []
		for i in 17:
			pts.append([TAU * i / 16.0, float(look.get("neckline", 1.45)) - 0.014 * sin(TAU * i / 16.0) + 0.002])
		s.band(pts, 0.012 if top == "shirt" else 0.030, 0.007 if top == "shirt" else 0.017, trim, 0.006)
	if top == "tank":                                         # straps over the shoulders
		var high: float = float(look.get("neckline", 1.40)) - 0.012
		for side: float in [-1.0, 1.0]:
			s.band([[PI / 2.0 - side * 0.62, high], [PI / 2.0 - side * 0.66, 1.415], [PI / 2.0 - side * 1.05, 1.450], [PI / 2.0 - side * 1.9, 1.455], [PI / 2.0 - side * 2.45, 1.42], [PI / 2.0 - side * 2.55, high]], 0.021, 0.004, s.col("top_color"), 0.004)
	if top == "hoodie":                                       # the hood lies on the back, a pocket and two cords in front
		m.ball(s.on_torso(-PI / 2.0, 1.415, 0.020), Vector3(0.105, 0.062, 0.052) * k, s.col("top_color").darkened(0.08), B.CHEST, 12, 7, 0.0, Basis(Vector3.RIGHT, -0.35))
		for side: float in [-1.0, 1.0]:
			s.band([[PI / 2.0 - side * 0.32, 1.43], [PI / 2.0 - side * 0.30, 1.38], [PI / 2.0 - side * 0.30, 1.32]], 0.0045, 0.0045, Color(0.92, 0.90, 0.85), loose + 0.004)
		s.band([[PI / 2.0 - 0.55, 1.13], [PI / 2.0, 1.13], [PI / 2.0 + 0.55, 1.13]], 0.045, 0.010, s.col("top_color").darkened(0.12), loose)
	if look.has("sash"):                                      # one strap across the chest
		s.band([[-0.45, 1.36], [0.35, 1.42], [0.95, 1.36], [1.45, 1.26], [2.1, 1.15], [2.8, 1.07]], 0.022, 0.006, look["sash"], loose)
		s.band([[-0.45, 1.36], [-1.1, 1.32], [-1.7, 1.22], [-2.3, 1.13], [-3.3, 1.07]], 0.022, 0.006, look["sash"], loose)


func _belt() -> void:
	if not look.has("belt_color"):
		return
	var y: float = float(look.get("waist_y", 1.02)) + 0.012
	var high: float = look.get("belt_high", 0.021)
	s.belt(y, high, 0.009, look["belt_color"], float(look.get("loose", 0.0)) + 0.012)
	var p: Vector3 = s.on_torso(PI / 2.0, y, float(look.get("loose", 0.0)) + 0.016)
	if look.get("belt_ends", 0.0) > 0.0:
		m.ball(p, Vector3(0.030, 0.021, 0.020) * k, (look["belt_color"] as Color).lightened(0.05), B.HIPS, 8, 5)
	elif look.has("buckle"):
		m.box(p, Vector3(0.036, high / k * 1.15 * k, 0.010) * Vector3(k, 1, k), look["buckle"], B.HIPS)


## A flat band of cloth along a chain.
func _ribbon(c: RigTails.Chain, half: float, color: Color) -> void:
	var rings: Array[RigMesh.Ring] = []
	var n: int = c.points.size() - 1
	for i in n * 3 + 1:
		var x: float = i / 3.0
		var j: int = mini(int(x), n - 1)
		var r: RigMesh.Ring = RigMesh.ring(c.points[j].lerp(c.points[j + 1], x - j), half * k * (0.75 + 0.25 * x), 0.005 * k, 0.005 * k, color, 4.0)
		var way: Vector3 = (c.points[j + 1] - c.points[j]).normalized()
		r.side = Vector3.RIGHT
		r.front = way.cross(Vector3.RIGHT)
		var b: int = c.first + j
		var f: float = x - j
		if f < 0.5 and j > 0:
			r.bones = PackedInt32Array([b - 1, b, 0, 0])
			r.weights = PackedFloat32Array([0.5 - f, 0.5 + f, 0, 0])
		elif f > 0.5 and j < n - 1:
			r.bones = PackedInt32Array([b, b + 1, 0, 0])
			r.weights = PackedFloat32Array([1.5 - f, f - 0.5, 0, 0])
		else:
			r.bones = PackedInt32Array([b, 0, 0, 0])
		rings.append(r)
	m.tube(rings, 6, true, true)


func _hair(c: RigTails.Chain) -> void:
	var color: Color = s.col("hair_color")
	var braid: bool = look.get("hair", "") == "braid"
	var fat: float = look.get("hair_fat", 1.0)
	var rings: Array[RigMesh.Ring] = []
	var n: int = c.points.size() - 1
	var total: int = 16
	for i in total + 1:
		var x: float = float(i) / total * n
		var j: int = mini(int(x), n - 1)
		var share: float = float(i) / total
		var w: float = (0.012 + 0.030 * sin(PI * pow(share, 0.6)) * (1.0 - share * 0.4)) * fat
		if braid:
			w = (0.026 - 0.010 * share) * (1.0 + 0.24 * (1.0 if i % 2 == 0 else -1.0)) * fat
		if i == total:
			w = 0.004
		var r: RigMesh.Ring = RigMesh.ring(c.points[j].lerp(c.points[j + 1], x - j), w * k, w * k * 0.8, w * k * 0.8, color.lightened(0.05 * (i % 2)))
		r.front = Vector3.RIGHT.cross((c.points[1] - c.points[0]).normalized())
		var f: float = x - j
		if j < n - 1:
			r.bones = PackedInt32Array([c.first + j, c.first + j + 1, 0, 0])
			var t: float = smoothstep(0.4, 1.0, f) * 0.6
			r.weights = PackedFloat32Array([1.0 - t, t, 0, 0])
		else:
			r.bones = PackedInt32Array([c.first + j, 0, 0, 0])
		rings.append(r)
	m.tube(rings, 8, true, true)


## Coat tails: a sheet around the back and the sides, open in front, hung on four chains.
func _coat() -> void:
	var chains: Array[RigTails.Chain] = []
	for c: RigTails.Chain in RigTails.plan(look, s.bones):
		if c.name.begins_with("coat"):
			chains.append(c)
	if chains.is_empty():
		return
	var color: Color = s.col("coat_color", s.col("top_color"))
	var angles: Array[float] = [-2.05, -0.55, 0.55, 2.05]
	var wide: float = look.get("coat_wide", 2.75)
	var cols: int = 21
	var rows: int = 9
	var first: int = m.verts.size()
	var long: float = float(look["coat"]) * s.bones.leg
	var top_y: float = s.bones.hip_y + 0.075 * k
	var knot: float = s.bones.hip_y + 0.03 * k                # where the chains start
	var g: Vector3 = s.girth(1.02, float(look.get("loose", 0.0)) + 0.012)
	var low: Vector3 = s.girth(0.94, float(look.get("loose", 0.0)) + 0.022)
	for r in rows:
		var t: float = float(r) / (rows - 1)
		var y: float = lerpf(top_y, knot - long, t)
		for c in cols:
			var a: float = lerpf(-wide, wide, float(c) / (cols - 1))
			var e: float = smoothstep(0.0, 0.25, t)
			var rx: float = lerpf(g.x, low.x, e) + 0.11 * k * t
			var back: float = lerpf(g.z, low.z, e) + 0.11 * k * t
			var ahead: float = lerpf(g.y, low.y, e) + 0.03 * k * t
			var wave: float = 1.0 + 0.045 * t * sin(a * 6.0)
			var p := Vector3(sin(a) * rx * wave, y, cos(a) * (back if cos(a) > 0.0 else ahead) * wave)
			var q: int = 0
			while q < 2 and a > angles[q + 1]:
				q += 1
			var across: float = smoothstep(angles[q], angles[q + 1], a)
			var down: float = maxf(0.0, (knot - y) / long)
			var b := PackedInt32Array([B.HIPS, 0, 0, 0])
			var w := PackedFloat32Array([1, 0, 0, 0])
			if down > 0.0:
				var far: float = smoothstep(0.35, 0.65, down)
				b = PackedInt32Array([chains[q].first, chains[q + 1].first, chains[q].first + 1, chains[q + 1].first + 1])
				w = PackedFloat32Array([(1.0 - across) * (1.0 - far), across * (1.0 - far), (1.0 - across) * far, across * far])
			var edge: bool = r == rows - 1 or c == 0 or c == cols - 1
			m.vertex(p, s.col("coat_trim", color.darkened(0.2)) if edge else color, b, w, 0.0, 1.0 - 0.18 * absf(sin(a * 3.0)) * t, Vector2(a, t))
	for r in rows - 1:
		for c in cols - 1:
			var a0: int = first + r * cols + c
			m.tri(a0, a0 + 1, a0 + cols)
			m.tri(a0 + 1, a0 + cols + 1, a0 + cols)


## A short cape over the shoulders, or a scarf wound around the neck.
func _capelet() -> void:
	if look.get("scarf", 0.0) > 0.0:
		var c: Color = s.col("scarf_color")
		for i in 2:
			var rings: Array[RigMesh.Ring] = []
			for r: Array in [[-0.026, 0.066], [-0.018, 0.092], [0.006, 0.100], [0.024, 0.088], [0.030, 0.064]]:
				var wide: float = r[1] * (1.12 if i == 0 else 1.0) * float(look.get("neck_wide", 1.0))
				rings.append(RigMesh.ring(Vector3(0, s.up(1.455 + 0.040 * i) + r[0] * k, 0.004 * k), wide * k, wide * k * 1.02, wide * k, c.darkened(0.08 * i)))
				rings[-1].bones = PackedInt32Array([B.CHEST, B.NECK, 0, 0])
				rings[-1].weights = PackedFloat32Array([0.7 - 0.4 * i, 0.3 + 0.4 * i, 0, 0])
				rings[-1].side = Basis(Vector3.BACK, 0.10 - 0.2 * i) * Vector3.RIGHT
			m.tube(rings, 16, false, false)
	var long: float = look.get("cape", 0.0)
	if long <= 0.0:
		return
	var color: Color = s.col("cape_color")
	var rings: Array[RigMesh.Ring] = []
	for i in 9:
		var t: float = i / 8.0
		var y: float = lerpf(1.465, 1.465 - long, t)
		var g: Vector3 = s.girth(maxf(y, 1.2), 0.02)
		var w: float = lerpf(0.085 * k, 0.285 * s.bones.wide, sin(minf(t * 1.9, 1.0) * PI / 2.0))
		var r: RigMesh.Ring = RigMesh.ring(Vector3(0, s.up(y), 0.006 * k), w, lerpf(0.075 * k, maxf(g.y, 0.13 * k) + 0.03 * k * t, minf(t * 2.0, 1.0)), lerpf(0.080 * k, maxf(g.z, 0.13 * k) + 0.05 * k * t, minf(t * 2.0, 1.0)),
			color if i < 7 else s.col("cape_trim", color.darkened(0.35)), 2.2)
		rings.append(r)
	var fold := func(a: float, n: int, _p: Vector3) -> float: return 0.010 * k * sin(a * 7.0) * n / 8.0
	m.tube(rings, 28, false, false, fold, Callable(), func(p: Vector3, _r: RigMesh.Ring) -> Array:
		var x: float = clampf((absf(p.x) / s.bones.wide - 0.08) / 0.2, 0.0, 1.0) * 0.55
		return [PackedInt32Array([B.CHEST, B.UARM_L if p.x < 0.0 else B.UARM_R, 0, 0]), PackedFloat32Array([1.0 - x, x, 0, 0])])


func _plates() -> void:
	var c: Color = s.col("plate_color", Color(0.6, 0.62, 0.65))
	var dark: Color = s.col("plate_trim", c.darkened(0.45))
	var b: RigBones = s.bones
	for side: float in [-1.0, 1.0]:
		var a: int = B.UARM_L if side < 0.0 else B.UARM_R
		var d: Vector3 = B.arm_dir(side)
		var t: int = B.THIGH_L if side < 0.0 else B.THIGH_R
		if look.has("pads"):                                  # shoulder caps, 1.0 = usual size
			var big: float = look["pads"]
			m.ball(b.rest[a] + Vector3(side * 0.018, 0.012, 0) * k * big, Vector3(0.090, 0.070, 0.094) * k * big, c, a, 12, 8, 0.0, Basis(Vector3.BACK, -side * 0.55))
			m.box(b.rest[a] + d * 0.075 * k * big + Vector3(side * 0.03, 0.02, 0) * k * big, Vector3(0.012, 0.055, 0.070) * k * big, dark, a, Basis(Vector3.BACK, side * 0.70))
		if look.has("knee_pads"):
			m.ball(b.rest[t + 1] + Vector3(0, 0, -0.052) * b.leg, Vector3(0.050, 0.066, 0.034) * b.leg, look["knee_pads"], t + 1, 9, 6)
		if look.get("machine", false):
			var arm: Basis = Basis(d.cross(Vector3.BACK) * -side, -d, Vector3.BACK).orthonormalized()
			m.box(b.rest[a + 1] + d * 0.135 * b.arm, Vector3(0.050, 0.100, 0.052) * k, c, a + 1, arm)
			m.box(b.rest[a + 1] + d * 0.05 * b.arm + Vector3(0, 0, 0.050) * k, Vector3(0.020, 0.045, 0.030) * k, dark, a + 1, arm)
			m.box(b.rest[t] + Vector3(side * 0.030, -0.20, -0.012) * b.leg, Vector3(0.070, 0.120, 0.080) * k, c, t)
			m.box(b.rest[t + 1] + Vector3(0, -0.20, -0.012) * b.leg, Vector3(0.062, 0.150, 0.074) * k, c, t + 1)
			m.box(b.rest[t + 1] + Vector3(0, 0.0, -0.058) * b.leg, Vector3(0.044, 0.052, 0.030) * k, dark, t + 1)
	if look.get("machine", false):
		var glow: Color = s.col("glow", Color(0.3, 0.9, 1.0))
		m.box(Vector3(0, s.up(1.315), -0.045 * k), Vector3(0.160 * b.wide, 0.095 * k, 0.110 * k), c, B.CHEST)
		m.box(Vector3(0, s.up(1.33), 0.085 * k), Vector3(0.125 * b.wide, 0.110 * k, 0.075 * k), dark, B.CHEST)
		m.box(Vector3(0, s.up(1.32), -0.158 * k), Vector3(0.030, 0.030, 0.008) * k, glow, B.CHEST, Basis(Vector3.BACK, PI / 4.0), 1.0, 1.0)
		m.box(Vector3(0, s.up(1.10), -0.050 * k), Vector3(0.095, 0.050, 0.075) * k, dark, B.SPINE)
		m.box(Vector3(0, s.up(0.95), -0.01 * k), Vector3(0.150, 0.055, 0.125) * k, c, B.HIPS)
