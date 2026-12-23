class_name ArnFoundry
extends ArnStage
## A hall of iron over a river of metal: a ladle that pours, wheels that turn, hooks on chains, embers that rise.

const IRON := Color("#75706e")
const DARK := Color("#3a3536")
const HOT := Color("#ff7a26")

var _wheels: Array[Node3D] = []
var _hooks: Array[Node3D] = []
var _ladle: Node3D
var _pour: LgtLamp


func build() -> void:
	id = "foundry"
	title = name_of(id)
	tune = "fight_2"
	dust = Color(0.42, 0.33, 0.28)
	rim = Color(1.0, 0.62, 0.32)
	shade = Color(0.34, 0.17, 0.16)
	make_air(Color("#4a2216"), 10.0, 58.0, [Color("#8f8494"), 0.55], [Color("#b0502a"), 0.6], {"white": 6.0, "glow": 0.5, "bright": 1.45, "steep": 1.35, "colourful": 1.08})
	make_sky(1, Color("#4a2014"), Color("#120a0c"), Color("#a04018"))
	make_sun([-58, -34], Color("#ffe2c0"), 1.15)
	_pour = lamp(Vector3(1.8, 2.2, -6.6), Color("#ff9a4e"), 2.6, 9.0)
	lamp(Vector3(-6.6, 0.6, 1.5), Color("#ff4a16"), 2.2, 7.5)
	lamp(Vector3(6.2, 3.2, 4.0), Color("#6f9fd8"), 1.4, 9.0)
	make_floor(1)
	var solid := material()
	solid.set_shader_parameter("bounce", Color("#c8501c"))
	solid.set_shader_parameter("bounce_high", 0.9)
	var deep := material()                         # what stands in the river is lit from below up to a man's height and more
	deep.set_shader_parameter("bounce", Color("#ff4a12"))
	deep.set_shader_parameter("bounce_high", 7.0)
	flowing(1, plane(Vector2(110, 110)), Vector3(0, -4.2, 0))
	for i in 4:
		_side(i, solid)
	_hall(deep)
	_make_ladle(sides[0], solid)
	_make_wheels(sides[3], solid)
	_mouths(sides[1], solid)
	make_drops(220, {"color": Color(1.0, 0.52, 0.16, 0.9), "fall": Vector3(0.25, 0.75, 0.1), "size": Vector2(0.018, 0.018), "wander": 0.5, "box": Vector3(18, 7, 18)})


func _side(i: int, solid: Material) -> void:
	var turn := Basis(Vector3.UP, -PI / 2.0 * i)
	var b := ArnBuild.new()
	b.place = Transform3D(turn, Vector3.ZERO)
	b.box(Vector3(0, 0.95, -HALF - 0.14), Vector3(HALF * 2 + 0.5, 1.9, 0.28), IRON, ArnBuild.PLATE)
	b.box(Vector3(0, 1.95, -HALF - 0.14), Vector3(HALF * 2 + 0.7, 0.16, 0.44), IRON.lightened(0.12), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.04)
	b.box(Vector3(0, 0.10, -HALF - 0.02), Vector3(HALF * 2 + 0.4, 0.20, 0.16), Color("#8a6a2e"), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.03)
	for x in range(-3, 4):
		b.box(Vector3(x * 1.72, 0.98, -HALF - 0.02), Vector3(0.20, 1.80, 0.14), DARK.lightened(0.15), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.03)
	for x in range(-2, 3):                          # narrow slits with fire behind
		b.box(Vector3(x * 1.72 + 0.86, 1.28, -HALF - 0.01), Vector3(0.95, 0.07, 0.05), HOT, ArnBuild.PLAIN, 1.5)
		b.box(Vector3(x * 1.72 + 0.86, 1.12, -HALF - 0.01), Vector3(0.95, 0.045, 0.05), HOT, ArnBuild.PLAIN, 1.1)
	for x: float in [-HALF - 0.1, HALF + 0.1]:      # corner towers with a lamp
		b.box(Vector3(x, 1.7, -HALF - 0.1), Vector3(0.62, 3.4, 0.62), DARK.lightened(0.06), ArnBuild.PLATE, 0.0, Basis.IDENTITY, 0.05)
		b.box(Vector3(x, 3.55, -HALF - 0.1), Vector3(0.40, 0.34, 0.40), Color("#ffb45c") if not night else Color("#3a2a20"), ArnBuild.PLAIN, 1.3 if not night else 0.0)
		b.box(Vector3(x, 3.78, -HALF - 0.1), Vector3(0.66, 0.12, 0.66), DARK, ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.04)
	sides[i].add_child(b.node(solid))


## Pillars, roof beams and pipes of the hall, far enough away to stay when the camera leaves the ring.
func _hall(solid: Material) -> void:
	var b := ArnBuild.new()
	for n in 14:
		var a: float = TAU * (n + 0.5) / 14.0
		var at := Vector3(cos(a), 0, sin(a)) * 19.0
		b.box(at + Vector3(0, 4.0, 0), Vector3(1.5, 17, 1.5), IRON.darkened(0.25), ArnBuild.PLATE, 0.0, Basis(Vector3.UP, -a), 0.12)
		b.box(at * 0.97 + Vector3(0, 6.6, 0), Vector3(2.3, 0.7, 2.3), DARK.lightened(0.1), ArnBuild.PLAIN, 0.0, Basis(Vector3.UP, -a), 0.1)
		var far := Vector3(cos(a + 0.2), 0, sin(a + 0.2)) * 32.0
		b.box(far + Vector3(0, 3, 0), Vector3(9.0, 15 + 4 * sin(n * 2.0), 5.0), DARK.lightened(0.06), ArnBuild.PLATE, 0.0, Basis(Vector3.UP, -a))
		for y in 3:                                  # lit openings in the far wall
			b.box(far * 0.93 + Vector3(0, -1.0 + y * 3.2, 0), Vector3(0.3, 0.9, 2.2), HOT.lerp(Color("#ffc27a"), 0.3 * y), ArnBuild.PLAIN, 1.0 - 0.25 * y, Basis(Vector3.UP, -a))
	for x in range(-3, 4):
		b.box(Vector3(x * 6.0, 11.0, 0), Vector3(0.7, 0.9, 40), DARK, ArnBuild.PLAIN)
		b.box(Vector3(0, 11.8, x * 6.0), Vector3(40, 0.6, 0.5), DARK, ArnBuild.PLAIN)
	for y: float in [6.4, 7.3]:
		b.bar(Vector3(-20, y, -14.5), Vector3(20, y, -14.5), 0.32, 0.32, 9, Color("#6e3f2c"))
		b.bar(Vector3(-14.5, y + 0.4, -20), Vector3(-14.5, y + 0.4, 20), 0.28, 0.28, 9, Color("#4c4a4e"))
	b.box(Vector3(0, -2.35, 0), Vector3(12.0, 3.7, 12.0), DARK.lightened(0.08), ArnBuild.PLATE)   # what the ring stands on
	add_child(b.node(solid, false))
	for n in 6:                                      # hooks on chains
		var holder := Node3D.new()
		var a: float = TAU * (n + 0.2) / 6.0
		holder.position = Vector3(cos(a) * 10.5, 11.0, sin(a) * 10.5)
		var h := ArnBuild.new()
		h.bar(Vector3.ZERO, Vector3(0, -5.6 - n % 3, 0), 0.05, 0.05, 5, Color("#4a4340"))
		h.place = Transform3D(Basis.IDENTITY, Vector3(0, -5.6 - n % 3, 0))
		h.box(Vector3(0, -0.2, 0), Vector3(0.34, 0.42, 0.22), Color("#8a6a2e"), ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.04)
		var last := Vector3(0, -0.4, 0)
		for k in 8:
			var u: float = k / 7.0 * PI * 1.35
			var at := Vector3(sin(u) * 0.24, -0.62 + cos(u) * 0.24, 0)
			h.bar(last, at, 0.055, 0.05, 6, Color("#3a3433"), ArnBuild.PLAIN, 0.0, false)
			last = at
		holder.add_child(h.node(solid, false))
		add_child(holder)
		_hooks.append(holder)


func _make_ladle(side: Node3D, solid: Material) -> void:
	_ladle = Node3D.new()
	_ladle.position = Vector3(1.8, 4.4, -9.6)
	var b := ArnBuild.new()
	b.bar(Vector3(0, -1.0, 0), Vector3(0, 0.9, 0), 0.95, 1.35, 16, Color("#443836"), ArnBuild.PLATE)
	b.bar(Vector3(0, 0.9, 0), Vector3(0, 1.05, 0), 1.45, 1.45, 16, IRON.lightened(0.1))
	b.bar(Vector3(0, 1.0, 0), Vector3(0, 1.07, 0), 1.2, 1.2, 16, Color("#ffb14a"), ArnBuild.PLAIN, 2.4)
	b.box(Vector3(-1.2, 0.95, 0.4), Vector3(0.6, 0.18, 0.5), IRON)
	for z: float in [-1.5, 1.5]:
		b.box(Vector3(0, 2.2, z), Vector3(0.16, 3.4, 0.16), Color("#8a6a2e"))
	b.box(Vector3(0, 3.9, 0), Vector3(0.35, 0.35, 3.4), Color("#8a6a2e"))
	_ladle.add_child(b.node(solid, false))
	_ladle.rotation.z = 0.22
	side.add_child(_ladle)
	var stream := flowing(2, card(Vector2(0.34, 8.6)), Vector3(0.45, 0.45, -9.5))
	remove_child(stream)
	side.add_child(stream)
	var back := ArnBuild.new()                        # a furnace with an open mouth behind it
	back.box(Vector3(-4.6, 2.2, -12.0), Vector3(5.4, 9.0, 3.4), Color("#4b3b36"), ArnBuild.BRICK, 0.0, Basis.IDENTITY, 0.15)
	back.box(Vector3(-4.6, 1.4, -10.26), Vector3(2.6, 2.1, 0.12), DARK, ArnBuild.PLATE)
	back.box(Vector3(-4.6, 1.35, -10.18), Vector3(2.0, 1.5, 0.10), Color("#ff9a3c"), ArnBuild.PLAIN, 1.7)
	for x in 5:
		back.box(Vector3(-5.4 + x * 0.4, 1.35, -10.10), Vector3(0.07, 1.6, 0.06), DARK)
	back.bar(Vector3(-6.2, 6.5, -12), Vector3(-6.2, 14, -12), 0.9, 0.6, 12, Color("#3b302e"), ArnBuild.BRICK)
	side.add_child(back.node(solid, false))


func _make_wheels(side: Node3D, solid: Material) -> void:
	for row: Array in [[Vector3(-8.4, 2.9, -1.8), 2.1, 18, 1.0], [Vector3(-8.4, 4.55, 1.35), 1.35, 12, -1.5], [Vector3(-8.7, 1.5, 3.0), 1.1, 10, 1.8]]:
		var w := Node3D.new()
		w.position = row[0]
		w.set_meta("speed", row[3])
		var b := ArnBuild.new()
		var r: float = row[1]
		var c := Color("#7a5a34") if r < 2.0 else Color("#57504e")
		for n in row[2]:
			var a: float = TAU * n / row[2]
			var d := Vector3(0, sin(a), cos(a))
			b.box(d * r * 1.02, Vector3(0.34, 0.24, 0.30 * r / 1.6), c.lightened(0.1), ArnBuild.PLAIN, 0.0, Basis(Vector3.RIGHT, -a), 0.03)
		b.bar(Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), r * 0.94, r * 0.94, 24, c, ArnBuild.PLAIN)
		b.bar(Vector3(0.16, 0, 0), Vector3(0.20, 0, 0), r * 0.74, r * 0.74, 24, c.darkened(0.55))
		for n in 5:
			var a: float = TAU * n / 5.0
			b.box(Vector3(0.20, sin(a) * r * 0.42, cos(a) * r * 0.42), Vector3(0.12, r * 0.86, 0.20), c, ArnBuild.PLAIN, 0.0, Basis(Vector3.RIGHT, -a + PI / 2.0), 0.03)
		b.bar(Vector3(-0.2, 0, 0), Vector3(0.36, 0, 0), r * 0.17, r * 0.15, 10, Color("#a2803f"))
		w.add_child(b.node(solid, false))
		side.add_child(w)
		_wheels.append(w)
	var b := ArnBuild.new()
	b.box(Vector3(-9.6, 2.0, 0), Vector3(0.5, 9.0, 13.0), DARK, ArnBuild.PLATE)
	side.add_child(b.node(solid, false))


func _mouths(side: Node3D, solid: Material) -> void:
	var b := ArnBuild.new()
	b.box(Vector3(10.4, 2.0, 0), Vector3(2.4, 8.0, 14.0), Color("#46342f"), ArnBuild.BRICK)
	for z: float in [-4.2, 0.0, 4.2]:
		b.box(Vector3(9.15, 2.3, z), Vector3(0.12, 1.5, 2.0), Color("#ff8a30"), ArnBuild.PLAIN, 1.5)
		b.bar(Vector3(9.18, 3.05, z), Vector3(9.12, 3.05, z), 1.0, 1.0, 18, Color("#ff8a30"), ArnBuild.PLAIN, 1.5)
		for x in 4:
			b.box(Vector3(9.06, 2.7, z - 0.75 + x * 0.5), Vector3(0.08, 2.3, 0.08), DARK)
		b.box(Vector3(9.0, 1.45, z), Vector3(0.5, 0.22, 2.7), IRON, ArnBuild.PLAIN, 0.0, Basis.IDENTITY, 0.04)
	b.box(Vector3(9.9, 6.2, 0), Vector3(1.4, 0.5, 14.4), IRON.darkened(0.2))
	side.add_child(b.node(solid, false))


func moving() -> void:
	for w in _wheels:
		w.rotation.x = clock * 0.45 * float(w.get_meta("speed"))
	for i in _hooks.size():
		_hooks[i].rotation = Vector3(0.05 * sin(clock * 0.8 + i), 0.3 * i, 0.06 * sin(clock * 0.7 + i * 2.0))
	_ladle.rotation.z = 0.22 + 0.02 * sin(clock * 0.6)
	_pour.power = 2.6 + 0.5 * sin(clock * 9.0) * sin(clock * 5.3)
