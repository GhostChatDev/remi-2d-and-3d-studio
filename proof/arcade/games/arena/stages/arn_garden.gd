class_name ArnGarden
extends ArnStage
## A roof garden in the rain: a glass house with warm light, trellises with vines, strings of paper lanterns, the wet city below.

const STONE := Color("#7d8a94")
const IRON := Color("#26343a")
const LEAF: Array[Color] = [Color("#2f6b3f"), Color("#3f8447"), Color("#24573f"), Color("#5c9348")]
const WARM := Color("#ffb45c")

var _strings: Array[Node3D] = []
var _tram: Node3D
var _chance := RandomNumberGenerator.new()


func build() -> void:
	id = "garden"
	title = name_of(id)
	tune = "fight_1"
	wet = true
	crack_height = 0.42                                # above it is only wire
	dust = Color(0.62, 0.74, 0.84)
	rim = Color(0.62, 0.82, 1.0)
	shade = Color(0.20, 0.27, 0.40)
	_chance.seed = 11
	make_air(Color("#1d2f40"), 14.0, 78.0, [Color("#5f86b4"), 0.75], [Color("#33465a"), 0.8], {"white": 6.0, "glow": 0.55, "bright": 1.5, "steep": 1.35, "colourful": 1.1})
	make_sky(0, Color("#2a4052"), Color("#0a1220"), Color("#46606e"))
	make_sun([-46, -32], Color("#b4d2ff"), 0.95)
	lamp(Vector3(-1.5, 2.2, -5.6), WARM, 2.6, 7.5)
	lamp(Vector3(6.2, 2.4, 1.0), Color("#ff4f7a"), 1.6, 6.5)
	lamp(Vector3(-6.0, 2.2, 3.0), Color("#3fd8d0"), 1.2, 6.5)
	make_floor(0)
	var solid := material(0.75)
	var leaves := material(0.35)
	leaves.set_shader_parameter("sway", 0.02)
	for i in 4:
		_side(i, solid, leaves)
	_glass_house(sides[0], solid)
	_stair_house(sides[1], solid)
	_tank(sides[3], solid)
	_city(solid)
	make_drops(1100, {"color": Color(0.60, 0.74, 0.92, 0.30)})


func _side(i: int, solid: Material, leaves: Material) -> void:
	var turn := Basis(Vector3.UP, -PI / 2.0 * i)
	var b := ArnBuild.new()
	var green := ArnBuild.new()
	b.place = Transform3D(turn, Vector3.ZERO)
	green.place = b.place
	b.box(Vector3(0, 0.36, -HALF - 0.22), Vector3(HALF * 2 + 0.9, 0.72, 0.44), STONE, ArnBuild.SLAB)
	b.box(Vector3(0, 0.77, -HALF - 0.22), Vector3(HALF * 2 + 1.0, 0.10, 0.58), STONE.lightened(0.15), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.03)
	for x in range(-2, 3):
		var px: float = x * 2.62
		b.box(Vector3(px, 1.62, -HALF - 0.16), Vector3(0.12, 1.75, 0.12), IRON, ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.015)
		b.ball(Vector3(px, 2.56, -HALF - 0.16), Vector3.ONE * 0.085, IRON.lightened(0.2), ArnBuild.PLAIN, 0.0, 8, 5)
	for y: float in [1.0, 2.42]:
		b.box(Vector3(0, y, -HALF - 0.16), Vector3(HALF * 2 + 0.2, 0.06, 0.05), IRON)
	for x in range(-13, 14):                      # the lattice
		for way: float in [-1.0, 1.0]:
			var px: float = x * 0.40
			b.box(Vector3(px, 1.71, -HALF - 0.17 + way * 0.01), Vector3(0.028, 1.95, 0.018), IRON.lightened(0.08), ArnBuild.PLAIN, 0.0, Basis(Vector3.BACK, way * 0.75))
	for n in 34:                                   # vines, thick at the foot and at the posts
		var px: float = _chance.randf_range(-HALF, HALF)
		var up: float = pow(_chance.randf(), 1.6) * 1.75
		green.ball(Vector3(px, 0.92 + up, -HALF - 0.14 + _chance.randf_range(-0.06, 0.10)), Vector3(_chance.randf_range(0.12, 0.30), _chance.randf_range(0.10, 0.24), 0.12), LEAF[n % 4], ArnBuild.LEAF, 0.0, 7, 5, 0.35)
	for n in 5:                                    # flowers that shine a little
		green.ball(Vector3(_chance.randf_range(-4.8, 4.8), _chance.randf_range(1.1, 2.2), -HALF - 0.02), Vector3.ONE * 0.055, Color("#ff7f9e"), ArnBuild.PLAIN, 0.7, 6, 4)
	for px: float in [-4.6, 4.5]:                  # planters in the corners, outside
		b.box(Vector3(px, 1.0, -HALF - 1.0), Vector3(1.3, 0.6, 0.8), Color("#6e4a36"), ArnBuild.PLANKS)
		for n in 7:
			green.ball(Vector3(px + _chance.randf_range(-0.5, 0.5), 1.6 + _chance.randf_range(0.0, 1.6), -HALF - 1.0 + _chance.randf_range(-0.3, 0.3)), Vector3.ONE * _chance.randf_range(0.28, 0.52), LEAF[(n + 1) % 4], ArnBuild.LEAF, 0.0, 8, 6, 0.4)
	sides[i].add_child(b.node(solid))
	sides[i].add_child(green.node(leaves))
	_lanterns(sides[i], turn, solid)


## Two bows of cord with paper lanterns that swing.
func _lanterns(side: Node3D, turn: Basis, solid: Material) -> void:
	for half: float in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.transform = Transform3D(turn, turn * Vector3(half * 2.62, 3.05, -HALF - 0.16))
		side.add_child(holder)
		_strings.append(holder)
		var b := ArnBuild.new()
		var last := Vector3.ZERO
		for n in 9:
			var u: float = n / 8.0 * 2.0 - 1.0
			var at := Vector3(u * 2.62, -0.62 * (1.0 - u * u), 0)
			if n > 0:
				b.bar(last, at, 0.008, 0.008, 4, Color("#101418"), ArnBuild.PLAIN, 0.0, false)
			last = at
			if n in [1, 3, 5, 7]:
				var out: bool = night
				var c: Color = [WARM, Color("#ff7a4a"), WARM, Color("#ffd37a")][n / 2]
				b.ball(at - Vector3(0, 0.17, 0), Vector3(0.105, 0.135, 0.105), c if not out else Color("#5a4a3a"), ArnBuild.PLAIN, 1.5 if not out else 0.0, 9, 6)
				b.bar(at - Vector3(0, 0.33, 0), at - Vector3(0, 0.29, 0), 0.05, 0.05, 8, Color("#2a1c14"))
				b.bar(at - Vector3(0, 0.05, 0), at, 0.05, 0.03, 8, Color("#2a1c14"))
		holder.add_child(b.node(solid, false))


func _glass_house(side: Node3D, solid: Material) -> void:
	var b := ArnBuild.new()
	var pane := Color("#ffcf86")
	for x in 7:                                   # panes with light behind
		for y in 3:
			var strong: float = 0.34 + 0.12 * sin(x * 2.1 + y * 1.3)
			b.box(Vector3(-4.6 + x * 0.98, 0.95 + y * 0.92, -8.6), Vector3(0.90, 0.84, 0.03), pane.darkened(0.12 * ((x + y) % 3)), ArnBuild.PLAIN, strong)
	for x in 8:
		b.box(Vector3(-5.09 + x * 0.98, 1.75, -8.56), Vector3(0.06, 3.0, 0.08), IRON)
	b.box(Vector3(-1.66, 3.32, -8.56), Vector3(7.0, 0.10, 0.14), IRON)
	for x in 7:                                   # the roof leans back
		b.quad(Vector3(-5.05 + x * 0.98, 3.35, -8.6), Vector3(-5.05 + x * 0.98, 4.6, -10.6), Vector3(-4.13 + x * 0.98, 4.6, -10.6), Vector3(-4.13 + x * 0.98, 3.35, -8.6), pane.darkened(0.45), ArnBuild.PLAIN, 0.22)
	for n in 11:                                  # dark plants in front of the light
		var px: float = -4.6 + n * 0.62
		b.ball(Vector3(px, 0.9 + 0.5 * absf(sin(n * 2.3)), -8.45), Vector3(0.24, 0.5 + 0.35 * absf(sin(n * 1.7)), 0.05), Color("#0d1f16"), ArnBuild.LEAF, 0.0, 7, 5, 0.5)
	b.box(Vector3(5.2, 2.0, -9.5), Vector3(3.0, 4.6, 3.0), Color("#3d4a55"), ArnBuild.BRICK)
	b.box(Vector3(5.2, 4.4, -9.5), Vector3(3.3, 0.25, 3.3), Color("#2c363e"))
	b.bar(Vector3(4.5, 4.4, -9.2), Vector3(4.5, 6.6, -9.2), 0.05, 0.03, 6, IRON)
	b.ball(Vector3(4.5, 6.65, -9.2), Vector3.ONE * 0.09, Color("#ff3b30"), ArnBuild.PLAIN, 2.4, 6, 4)
	side.add_child(b.node(solid))


func _stair_house(side: Node3D, solid: Material) -> void:
	var b := ArnBuild.new()
	b.box(Vector3(9.4, 1.7, -1.4), Vector3(3.4, 4.2, 4.6), Color("#4a525c"), ArnBuild.BRICK)
	b.box(Vector3(9.4, 3.95, -1.4), Vector3(3.9, 0.30, 5.1), Color("#2e363d"), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.05)
	b.box(Vector3(7.66, 1.3, -2.6), Vector3(0.08, 2.3, 1.1), Color("#7c2f33"), ArnBuild.PLANKS)
	# our own sign: a lantern in a ring, drawn with light tubes
	var pink := Color("#ff4d7e")
	var mid := Vector3(7.6, 2.35, 0.1)
	for n in 20:
		var a0: float = TAU * n / 20.0
		var a1: float = TAU * (n + 1) / 20.0
		b.bar(mid + Vector3(0, sin(a0), cos(a0)) * 0.85, mid + Vector3(0, sin(a1), cos(a1)) * 0.85, 0.035, 0.035, 5, pink, ArnBuild.PLAIN, 2.0, false)
	for row: Array in [[Vector2(-0.25, -0.4), Vector2(0.25, -0.4)], [Vector2(-0.25, -0.4), Vector2(-0.36, 0.25)], [Vector2(0.25, -0.4), Vector2(0.36, 0.25)], [Vector2(-0.36, 0.25), Vector2(0, 0.52)], [Vector2(0.36, 0.25), Vector2(0, 0.52)]]:
		b.bar(mid + Vector3(0, row[0].y, row[0].x), mid + Vector3(0, row[1].y, row[1].x), 0.03, 0.03, 5, Color("#ffd27a"), ArnBuild.PLAIN, 1.9, false)
	side.add_child(b.node(solid))


func _tank(side: Node3D, solid: Material) -> void:
	var b := ArnBuild.new()
	for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		b.bar(Vector3(-9.2 + leg.x, 0, -1.8 + leg.y), Vector3(-9.2 + leg.x * 0.9, 2.3, -1.8 + leg.y * 0.9), 0.09, 0.08, 6, IRON)
	b.bar(Vector3(-9.2, 2.3, -1.8), Vector3(-9.2, 4.6, -1.8), 1.45, 1.40, 14, Color("#6a4b39"), ArnBuild.PLANKS)
	b.bar(Vector3(-9.2, 4.6, -1.8), Vector3(-9.2, 5.5, -1.8), 1.65, 0.05, 14, Color("#33404a"))
	for y: float in [2.7, 3.5, 4.3]:
		b.bar(Vector3(-9.2, y, -1.8), Vector3(-9.2, y + 0.07, -1.8), 1.48, 1.48, 14, IRON)
	for z: float in [1.6, 3.2]:                    # chimneys that steam
		b.bar(Vector3(-8.2, 0, z), Vector3(-8.2, 2.5, z), 0.24, 0.24, 9, Color("#55626b"))
		b.bar(Vector3(-8.2, 2.5, z), Vector3(-8.2, 2.62, z), 0.36, 0.30, 9, Color("#3a464e"))
	side.add_child(b.node(solid))
	for z: float in [1.6, 3.2]:
		var steam := flowing(3, card(Vector2(1.8, 3.4)), Vector3(-8.2, 4.1, z), {"light": Color(0.35, 0.44, 0.52)})
		steam.rotation_degrees.y = 90.0
		remove_child(steam)
		side.add_child(steam)


func _city(solid: Material) -> void:
	var b := ArnBuild.new()
	b.quad(Vector3(-90, -26, 90), Vector3(-90, -26, -90), Vector3(90, -26, -90), Vector3(90, -26, 90), Color("#0b1218"))
	b.box(Vector3(0, -3.2, 0), Vector3(24, 6.3, 24), Color("#39434c"), ArnBuild.BRICK)
	for ring in 3:
		var count: int = [12, 17, 22][ring]
		for n in count:
			var a: float = TAU * (n + 0.35 * _chance.randf()) / count + ring
			var far: float = [24.0, 38.0, 56.0][ring] + _chance.randf_range(-3, 4)
			var wide: float = _chance.randf_range(5.0, 9.5)
			var high: float = _chance.randf_range(14.0, 27.0) + ring * 7.0
			var at := Vector3(cos(a) * far, -26 + high * 0.5, sin(a) * far)
			var c := Color("#2b3947").lerp(Color("#3c3448"), _chance.randf())
			b.box(at, Vector3(wide, high, _chance.randf_range(5.0, 9.5)), c, ArnBuild.WINDOWS, 0.0, Basis(Vector3.UP, roundf(a / 0.4) * 0.4))
			if n % 3 == 0:
				b.bar(at + Vector3(0, high * 0.5, 0), at + Vector3(0, high * 0.5 + 4.0, 0), 0.10, 0.04, 5, IRON)
				b.ball(at + Vector3(0, high * 0.5 + 4.1, 0), Vector3.ONE * 0.28, Color("#ff3b30"), ArnBuild.PLAIN, 1.6, 5, 4)
			elif n % 3 == 1:                       # big shapes of light on some fronts
				var front: Vector3 = -Vector3(cos(a), 0, sin(a))
				var way := Basis.looking_at(-front, Vector3.UP)
				var tint: Color = [Color("#38d5e0"), Color("#ff5e8a"), Color("#ffc05a"), Color("#8f7bff")][_chance.randi() % 4]
				b.box(at + front * (wide * 0.62) + Vector3(0, high * 0.5 - 4.0, 0), Vector3(0.7, 4.6, 0.2), tint, ArnBuild.PLAIN, 0.9, way)
				b.box(at + front * (wide * 0.62) + Vector3(0, high * 0.5 - 1.0, 0) + way.x * 0.9, Vector3(1.6, 0.35, 0.2), tint, ArnBuild.PLAIN, 0.9, way)
	add_child(b.node(solid, false))
	# a lit tram on a high rail
	var t := ArnBuild.new()
	for n in 4:
		t.box(Vector3(n * 4.3, 0, 0), Vector3(4.0, 1.3, 1.4), Color("#4d5d6b"))
		t.box(Vector3(n * 4.3, 0.15, 0), Vector3(3.6, 0.5, 1.5), Color("#ffd9a0"), ArnBuild.PLAIN, 1.1)
	_tram = Node3D.new()
	_tram.add_child(t.node(solid, false))
	add_child(_tram)
	var rail := ArnBuild.new()
	rail.box(Vector3(0, -1.1, -20.0), Vector3(150, 0.35, 0.8), Color("#28323a"))
	for x in range(-7, 8):
		rail.box(Vector3(x * 10.0, -13, -20.0), Vector3(0.9, 24, 0.9), Color("#28323a"))
	add_child(rail.node(solid, false))


func moving() -> void:
	for i in _strings.size():
		_strings[i].rotation.z = 0.035 * sin(clock * 1.3 + i * 1.9)
		_strings[i].rotation.x = 0.10 * sin(clock * 0.9 + i * 0.7)
	_tram.position = Vector3(fmod(clock * 9.0, 190.0) - 95.0, -0.25, -20.0)
